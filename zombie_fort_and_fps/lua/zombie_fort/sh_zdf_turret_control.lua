ZDF = ZDF or {}
ZDF.TurretControl = ZDF.TurretControl or {}

if SERVER then
    util.AddNetworkString("ZDF_TurretHitmarker")
end

function ZDF.TurretControl.GetActiveTurret(ply)
    if not IsValid(ply) then return nil end
    local tur = ply:GetNWEntity("ZDF_ControlledTurret")
    if IsValid(tur) and tur.IsZDFTurret then
        return tur
    end
    return nil
end

if SERVER then
    function ZDF.TurretControl.GetAllTurrets()
        local out = {}
        for _, ent in ipairs(ents.GetAll()) do
            if IsValid(ent) and ent.IsZDFTurret then
                table.insert(out, ent)
            end
        end
        table.sort(out, function(a, b) return a:EntIndex() < b:EntIndex() end)
        return out
    end

    function ZDF.TurretControl.Exit(ply)
        if not IsValid(ply) then return end
        local cur = ply:GetNWEntity("ZDF_ControlledTurret")
        if IsValid(cur) and cur:GetController() == ply then
            cur:SetController(NULL)
        end
        ply:SetNWEntity("ZDF_ControlledTurret", NULL)
        ply:SetNWBool("ZDF_TurretZoom", false)
        if ply._zdfSavedEyeAngles then
            ply:SetEyeAngles(ply._zdfSavedEyeAngles)
            ply._zdfSavedEyeAngles = nil
        end
        ply:EmitSound("npc/turret_floor/retract.wav", 62, 108, 0.7)
    end

    function ZDF.TurretControl.Enter(ply, turret)
        if IsValid(ply) and ply:GetNWBool("ZDF_Downed") then return end
        if ZDF.Siege and IsValid(turret) and not ZDF.Siege.Powered(turret) then return end
        if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return false end
        if not IsValid(turret) or not turret.IsZDFTurret then return false end

        -- If someone else is already controlling this turret, refuse politely
        local existingCtrl = turret:GetController()
        if IsValid(existingCtrl) and existingCtrl ~= ply then
            ply:EmitSound("buttons/button10.wav", 60, 100, 0.7)
            return false
        end

        -- Detach from previous turret if switching turrets
        local prev = ply:GetNWEntity("ZDF_ControlledTurret")
        if IsValid(prev) and prev ~= turret and prev:GetController() == ply then
            prev:SetController(NULL)
        end

        if not IsValid(prev) then
            ply._zdfSavedEyeAngles = ply:EyeAngles()
        end

        turret:SetTurretActive(true)
        turret:SetController(ply)
        ply:SetNWEntity("ZDF_ControlledTurret", turret)
        ply:SetNWBool("ZDF_TurretZoom", false)

        -- Align player's view angles with the turret's current barrel direction
        local worldTurAng = turret:LocalToWorldAngles(Angle(turret:GetAimPitch(), turret:GetAimYaw(), 0))
        ply:SetEyeAngles(Angle(worldTurAng.p, worldTurAng.y, 0))

        ply._zdfEnterTurretTime = CurTime()
        ply._zdfWasExitDown = true
        ply._zdfWasZoomDown = false
        ply._zdfWasReloadDown = false

        ply:EmitSound("npc/turret_floor/active.wav", 65, 105, 0.8)
        return true
    end

    ZDF.TurretControl.ExitTurret  = ZDF.TurretControl.Exit
    ZDF.TurretControl.EnterTurret = ZDF.TurretControl.Enter

    function ZDF.TurretControl.CycleNextTurret(ply)
        local cur = ZDF.TurretControl.GetActiveTurret(ply)
        local all = ZDF.TurretControl.GetAllTurrets()
        if #all == 0 then return false end

        local nextTur = all[1]
        for idx, t in ipairs(all) do
            if t == cur then
                nextTur = all[(idx % #all) + 1]
                break
            end
        end

        if IsValid(nextTur) and nextTur ~= cur then
            ZDF.TurretControl.Enter(ply, nextTur)
            return true
        end
        return false
    end

    -- Ensure remote turrets render all zombies around them even when player is inside a closed bunker!
    hook.Add("SetupPlayerVisibility", "ZDF_TurretRemotePVS", function(ply)
        local tur = ZDF.TurretControl.GetActiveTurret(ply)
        if IsValid(tur) then
            AddOriginToPVS(tur:GetPos() + Vector(0, 0, 42))
        end
    end)

    hook.Add("PlayerDeath", "ZDF_ExitTurretOnDeath", function(ply)
        if IsValid(ZDF.TurretControl.GetActiveTurret(ply)) then
            ZDF.TurretControl.Exit(ply)
        end
    end)

    hook.Add("PlayerDisconnected", "ZDF_ExitTurretOnDisconnect", function(ply)
        if IsValid(ZDF.TurretControl.GetActiveTurret(ply)) then
            ZDF.TurretControl.Exit(ply)
        end
    end)

    -- Block standard "+use" world interactions while already inside turret view
    hook.Add("PlayerUse", "ZDF_BlockWorldUseInTurret", function(ply, ent)
        if IsValid(ZDF.TurretControl.GetActiveTurret(ply)) then
            if CurTime() - (ply._zdfEnterTurretTime or 0) > 0.15 then
                return false
            end
        end
    end)

    -- Intercept player buttons on server to drive turret & lock player body safely
    hook.Add("StartCommand", "ZDF_DriveTurretServer", function(ply, cmd)
        local tur = ZDF.TurretControl.GetActiveTurret(ply)
        if not IsValid(tur) then return end

        if not ply:Alive() or ply:GetNWBool("WoundSystemUnconscious", false) then
            ZDF.TurretControl.Exit(ply)
            return
        end

        local now = CurTime()
        local btns = cmd:GetButtons()
        local impulse = cmd:GetImpulse()

        local wantExit   = bit.band(btns, IN_USE) ~= 0 or bit.band(btns, IN_JUMP) ~= 0
        local wantShoot  = bit.band(btns, IN_ATTACK) ~= 0
        local wantZoom   = bit.band(btns, IN_ATTACK2) ~= 0 or bit.band(btns, IN_DUCK) ~= 0
        local wantReload = bit.band(btns, IN_RELOAD) ~= 0

        -- Grace period after pressing [E] to enter so it doesn't immediately exit
        if now - (ply._zdfEnterTurretTime or 0) > 0.35 then
            if wantExit and not ply._zdfWasExitDown then
                ZDF.TurretControl.Exit(ply)
                cmd:ClearButtons()
                cmd:ClearMovement()
                return
            end
        end
        ply._zdfWasExitDown = wantExit

        -- Flashlight button [F] (or GDroid Flashlight icon = impulse 100) switches between turrets!
        if impulse == 100 then
            cmd:SetImpulse(0)
            ZDF.TurretControl.CycleNextTurret(ply)
            tur = ZDF.TurretControl.GetActiveTurret(ply)
            if not IsValid(tur) then return end
        end

        -- Zoom toggle (RMB or Crouch button)
        if wantZoom and not ply._zdfWasZoomDown then
            ply:SetNWBool("ZDF_TurretZoom", not ply:GetNWBool("ZDF_TurretZoom", false))
            ply:EmitSound("weapons/sniper/sniper_zoomin.wav", 50, 115, 0.5)
        end
        ply._zdfWasZoomDown = wantZoom

        -- Reload button [R] inside camera (protects against wasting a belt box when >= 85% full!)
        if wantReload and not ply._zdfWasReloadDown then
            if tur.ManualReload then
                local ammo, maxA = tur:GetAmmoCount(), math.max(1, tur:GetMaxAmmoCount())
                if ammo >= maxA * 0.85 and ammo < maxA and (now - (ply._zdfConfirmCamReloadAt or 0)) > 2.5 then
                    ply._zdfConfirmCamReloadAt = now
                    ply:ChatPrint("[Турель] Лента почти полная (" .. ammo .. "/" .. maxA .. ")! Нажмите [R] ещё раз, если точно хотите потратить короб.")
                    ply:EmitSound("buttons/blip1.wav", 60, 105, 0.7)
                else
                    ply._zdfConfirmCamReloadAt = 0
                    tur:ManualReload(ply, true)
                end
            end
        end
        ply._zdfWasReloadDown = wantReload

        -- Update turret aim directly from player's mouse / GDroid touch swipe angles!
        local viewAng = cmd:GetViewAngles()
        local localAim = tur:WorldToLocalAngles(viewAng)
        tur:SetAimYaw(math.NormalizeAngle(localAim.y))
        tur:SetAimPitch(math.Clamp(math.NormalizeAngle(localAim.p), -42, 42))

        tur.ManualTriggerHeld = wantShoot

        -- Freeze player body movement & strip handheld weapon attacks while piloting turret
        local wep = ply:GetActiveWeapon()
        if IsValid(wep) then
            wep:SetNextPrimaryFire(now + 0.5)
            wep:SetNextSecondaryFire(now + 0.5)
        end
        cmd:ClearMovement()
        cmd:ClearButtons()
    end)
else
    -- CLIENT: Camera, Input Suppression, Hitmarker & Tactical Gunner HUD
    local lastHitmarkerAt = 0
    local lastKillHit = false

    net.Receive("ZDF_TurretHitmarker", function()
        lastKillHit = net.ReadBool()
        lastHitmarkerAt = RealTime()
        surface.PlaySound(lastKillHit and "buttons/blip1.wav" or "buttons/lightswitch2.wav")
    end)

    hook.Add("CreateMove", "ZDF_StopClientWalkPrediction", function(cmd)
        local ply = LocalPlayer()
        local tur = ZDF.TurretControl.GetActiveTurret(ply)
        if not IsValid(tur) then return end
        local wep = IsValid(ply) and ply:GetActiveWeapon() or nil
        if IsValid(wep) then
            wep:SetNextPrimaryFire(CurTime() + 0.5)
            wep:SetNextSecondaryFire(CurTime() + 0.5)
        end
        cmd:SetForwardMove(0)
        cmd:SetSideMove(0)
        cmd:SetUpMove(0)
    end)

    hook.Add("ShouldDrawLocalPlayer", "ZDF_DrawBodyWhileInTurret", function(ply)
        if IsValid(ZDF.TurretControl.GetActiveTurret(ply)) then
            return true
        end
    end)

    hook.Add("CalcView", "ZDF_TurretGunnerCamera", function(ply, origin, angles, fov)
        local tur = ZDF.TurretControl.GetActiveTurret(ply)
        if not IsValid(tur) then return end

        local localAim = tur:WorldToLocalAngles(angles)
        local clampedPitch = math.Clamp(math.NormalizeAngle(localAim.p), -42, 42)
        local camWorldAng = tur:LocalToWorldAngles(Angle(clampedPitch, localAim.y, 0))

        local headBase = tur:LocalToWorld(Vector(0, 0, 38))
        local sinceShot = CurTime() - (tur:GetLastFireTime() or 0)
        local kick = (sinceShot >= 0 and sinceShot < 0.07) and ((1 - sinceShot / 0.07) * 0.9) or 0

        -- Position camera right at the armored optical sensor pod above the barrel(s)!
        local camPos = headBase + camWorldAng:Up() * 9.5 + camWorldAng:Forward() * (8.5 - kick)
        local zoomed = ply:GetNWBool("ZDF_TurretZoom", false)

        return {
            origin = camPos,
            angles = Angle(camWorldAng.p - kick * 0.35, camWorldAng.y, 0),
            fov = zoomed and 34 or (fov or 85),
            drawviewer = true
        }
    end)

    hook.Add("HUDShouldDraw", "ZDF_HideCrosshairInTurret", function(name)
        if IsValid(ZDF.TurretControl.GetActiveTurret(LocalPlayer())) then
            if name == "CHudCrosshair" or name == "CHudAmmo" or name == "CHudSecondaryAmmo" then
                return false
            end
        end
    end)

    hook.Add("HUDPaint", "ZDF_TurretOpticsHUD", function()
        local ply = LocalPlayer()
        local tur = ZDF.TurretControl.GetActiveTurret(ply)
        if not IsValid(tur) then return end

        local sw, sh = ScrW(), ScrH()
        local cx, cy = sw * 0.5, sh * 0.5
        local zoomed = ply:GetNWBool("ZDF_TurretZoom", false)
        local heavy = tur.IsHeavyTwin
        local hudCol = heavy and Color(85, 245, 175, 225) or Color(95, 232, 135, 225)

        -- Subtle tactical visor scanlines / edge frame (no blur, 100% eye-safe!)
        surface.SetDrawColor(8, 22, 16, zoomed and 55 or 28)
        surface.DrawRect(0, 0, sw, 48)
        surface.DrawRect(0, sh - 54, sw, 54)

        -- Corner optical brackets
        local bw, bh = math.floor(sw * 0.34), math.floor(sh * 0.32)
        local arm = 32
        surface.SetDrawColor(hudCol)
        -- Top-Left
        surface.DrawRect(cx - bw, cy - bh, arm, 2)
        surface.DrawRect(cx - bw, cy - bh, 2, arm)
        -- Top-Right
        surface.DrawRect(cx + bw - arm, cy - bh, arm, 2)
        surface.DrawRect(cx + bw - 2, cy - bh, 2, arm)
        -- Bottom-Left
        surface.DrawRect(cx - bw, cy + bh - 2, arm, 2)
        surface.DrawRect(cx - bw, cy + bh - arm, 2, arm)
        -- Bottom-Right
        surface.DrawRect(cx + bw - arm, cy + bh - 2, arm, 2)
        surface.DrawRect(cx + bw - 2, cy + bh - arm, 2, arm)

        -- IFF Red Target Boxes around visible hostile NPCs / Zombies!
        local camOrigin = tur:LocalToWorld(Vector(0, 0, 47))
        for _, ent in ipairs(ents.FindInSphere(camOrigin, tur.MaxRange or 1600)) do
            if IsValid(ent) and (ent:IsNPC() or ent:IsNextBot()) and ent:Health() > 0 then
                local wCenter = ent:WorldSpaceCenter()
                local scr = wCenter:ToScreen()
                if scr.visible and scr.x > 40 and scr.x < sw - 40 and scr.y > 40 and scr.y < sh - 40 then
                    surface.SetDrawColor(255, 70, 70, 195)
                    surface.DrawOutlinedRect(scr.x - 18, scr.y - 24, 36, 48, 2)
                end
            end
        end

        -- Precision Turret Reticle
        local gap = zoomed and 8 or 12
        local len = 14
        surface.SetDrawColor(hudCol)
        surface.DrawRect(cx - gap - len, cy - 1, len, 2)
        surface.DrawRect(cx + gap, cy - 1, len, 2)
        surface.DrawRect(cx - 1, cy - gap - len, 2, len)
        surface.DrawRect(cx - 1, cy + gap, 2, len)
        surface.DrawRect(cx - 1, cy - 1, 2, 2)

        -- Hitmarker on zombie hit!
        local hmAge = RealTime() - lastHitmarkerAt
        if hmAge >= 0 and hmAge < 0.16 then
            local a = math.Clamp((1 - hmAge / 0.16) * 255, 0, 255)
            surface.SetDrawColor(lastKillHit and Color(255, 75, 75, a) or Color(255, 255, 255, a))
            surface.DrawLine(cx - 14, cy - 14, cx - 5, cy - 5)
            surface.DrawLine(cx + 14, cy - 14, cx + 5, cy - 5)
            surface.DrawLine(cx - 14, cy + 14, cx - 5, cy + 5)
            surface.DrawLine(cx + 14, cy + 14, cx + 5, cy + 5)
        end

        -- Top Status Bar
        local title = heavy and "ТЯЖЁЛАЯ ТУРЕЛЬ МК-2  //  РУЧНОЕ НАВЕДЕНИЕ" or "АВТО-ТУРЕЛЬ МК-1  //  РУЧНОЕ НАВЕДЕНИЕ"
        draw.SimpleTextOutlined(title, "ZDF_UI_Bold", cx, 22, hudCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))

        -- Bottom Ammo, Overheat & Durability Bars in Gunner HUD
        local ammo = tur:GetAmmoCount()
        local maxA = math.max(1, tur:GetMaxAmmoCount())
        local now  = CurTime()
        local relEnd = tur:GetReloadEndTime()
        local reloading = relEnd > now
        local relDur = tur.ReloadDuration or 6.5
        local frac = reloading and math.Clamp(1 - (relEnd - now) / relDur, 0, 1) or math.Clamp(ammo / maxA, 0, 1)
        local belts = ZDF.Economy and ZDF.Economy.GetBelts(ply) or 0
        local heat = tur.GetBarrelHeat and tur:GetBarrelHeat() or 0
        local overheated = tur.GetOverheated and tur:GetOverheated() or false
        local broken = tur.GetIsBroken and tur:GetIsBroken() or false
        local hpPct = (tur.GetStructHP and tur.GetMaxStructHP) and math.Round(tur:GetStructHP() / math.max(1, tur:GetMaxStructHP()) * 100) or 100

        if broken then
            draw.SimpleTextOutlined("⚠ ТУРЕЛЬ СЛОМАНА (0% HP)! ВЫЙДИТЕ [E] И НАЖМИТЕ [R] -> КАЧЕСТВЕННЫЙ РЕМОНТ!",
                "ZDF_UI_Bold", cx, cy + 56, Color(255, 75, 65), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 235))
        elseif overheated then
            draw.SimpleTextOutlined("⚠ ПЕРЕГРЕВ СТВОЛА! ОХЛАЖДЕНИЕ (" .. math.Round(heat) .. "%)...",
                "ZDF_UI_Bold", cx, cy + 56, Color(255, 145, 55), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 235))
        elseif ammo <= 0 and not reloading then
            local blink = math.abs(math.sin(RealTime() * 5.5))
            draw.SimpleTextOutlined("⚠ ЛЕНТА ПУСТА! НАЖМИТЕ [R] ДЛЯ ДОЛГОЙ ЗАРЯДКИ (Коробов: " .. belts .. ")",
                "ZDF_UI_Bold", cx, cy + 56, Color(255, math.floor(110 + 110 * blink), 70), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 230))
        end

        -- Barrel Heat Bar
        local barW, barH = 380, 16
        local bx, by = cx - barW * 0.5, sh - 80
        local hBy = by - 22
        surface.SetDrawColor(12, 18, 22, 220)
        surface.DrawRect(bx, hBy, barW, 12)
        surface.SetDrawColor(overheated and Color(255, 65, 55) or Color(math.floor(80 + 175 * (heat / 100)), math.floor(220 - 145 * (heat / 100)), 70))
        surface.DrawRect(bx + 2, hBy + 2, math.floor((barW - 4) * math.Clamp(heat / 100, 0, 1)), 8)
        surface.SetDrawColor(hudCol)
        surface.DrawOutlinedRect(bx, hBy, barW, 12, 1)

        surface.SetDrawColor(12, 18, 22, 220)
        surface.DrawRect(bx, by, barW, barH)
        surface.SetDrawColor(reloading and Color(255, 195, 70) or (ammo > 0 and (frac > 0.2 and hudCol or Color(255, 80, 80)) or Color(180, 50, 50)))
        surface.DrawRect(bx + 2, by + 2, math.floor((barW - 4) * frac), barH - 4)
        surface.SetDrawColor(hudCol)
        surface.DrawOutlinedRect(bx, by, barW, barH, 1)

        local ammoLabel = reloading
            and string.format("ДОЛГАЯ ПЕРЕЗАРЯДКА ЛЕНТЫ: осталось %.1f сек...", math.max(0, relEnd - now))
            or string.format("ПАТРОНЫ: %d/%d  |  КОРОБОВ: %d  |  НАГРЕВ: %d%%  |  ПРОЧНОСТЬ: %d%%",
                ammo, maxA, belts, math.Round(heat), hpPct)
        draw.SimpleTextOutlined(ammoLabel, "ZDF_UI_Small", cx, hBy - 11, Color(240, 248, 245), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))

        draw.SimpleTextOutlined("[ОГОНЬ] Стрелять   |   [R] Перезарядка   |   [ПКМ / Присед] Зум   |   [Фонарик] След. турель   |   [Прыжок / E] Выйти",
            "ZDF_UI_Bold", cx, sh - 26, Color(210, 230, 220), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))
    end)
end
