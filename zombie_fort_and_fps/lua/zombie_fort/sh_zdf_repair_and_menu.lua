ZDF = ZDF or {}
ZDF.Repair = ZDF.Repair or {}

-- Shared helper: finds the ZDF Turret or Fortification directly in front of `ply` (even through open windows/mesh walls!)
function ZDF.FindFocusedFortification(ply, maxDist)
    if not IsValid(ply) then return nil end
    local dist = maxDist or 135
    local eyePos = ply:EyePos()
    local aimVec = ply:GetAimVector()

    local tr = util.TraceLine({
        start  = eyePos,
        endpos = eyePos + aimVec * dist,
        filter = ply,
        mask   = MASK_SHOT
    })
    if IsValid(tr.Entity) and tr.Entity.IsZDFortification then
        return tr.Entity
    end

    -- Check plane-based fortifications (open windows, open doors, shoot-through chainlink walls, wooden slit barricades)
    local bestEnt, bestT = nil, dist + 2
    for _, ent in ipairs(ents.FindInSphere(eyePos, dist + 15)) do
        if IsValid(ent) and ent.IsZDFortification then
            local cls = ent:GetClass()
            if cls == "ent_zdf_window_wall" or cls == "ent_zdf_chainlink_wall" or cls == "ent_zdf_wooden_barricade" then
                local lhit, t = ZDF.GetAimPlaneLocalHit(ply, ent, dist)
                if lhit and t < bestT and math.abs(lhit.y) <= 58 and lhit.z >= -4 and lhit.z <= 106 then
                    bestT = t
                    bestEnt = ent
                end
            elseif cls == "ent_zdf_bunker_door" or cls == "ent_zdf_doorway_module" then
                local maxY = (cls == "ent_zdf_doorway_module") and 84 or 38
                local lhit, t = ZDF.GetAimPlaneLocalHit(ply, ent, dist)
                if lhit and t < bestT and math.abs(lhit.y) <= maxY and lhit.z >= -4 and lhit.z <= 106 then
                    bestT = t
                    bestEnt = ent
                end
            end
        end
    end
    return bestEnt
end

if SERVER then
    util.AddNetworkString("ZDF_OpenContextMenu")
    util.AddNetworkString("ZDF_ContextAction")
    util.AddNetworkString("ZDF_RepairSync")

    local function SyncRepairHUD(ply, active, ent, stage, progress, label)
        if not IsValid(ply) then return end
        net.Start("ZDF_RepairSync")
            net.WriteBool(active and true or false)
            if active then
                net.WriteEntity(IsValid(ent) and ent or NULL)
                net.WriteUInt(stage or 1, 3)
                net.WriteFloat(progress or 0)
                net.WriteString(label or "")
            end
        net.Send(ply)
    end

    -- Start High-Quality Multi-Stage Engineer Repair (3 stages: Alignment -> Arc Welding w/ Sparks -> Calibration & Cooling!)
    function ZDF.Repair.StartQualityRepair(ply, ent)
        if not IsValid(ply) or not ply:Alive() or not IsValid(ent) or not ent.IsZDFortification then return false end

        local needsHP   = ent.GetStructHP and ent.GetMaxStructHP and (ent:GetStructHP() < ent:GetMaxStructHP())
        local needsCool = ent.IsZDFTurret and ent.GetBarrelHeat and (ent:GetBarrelHeat() > 5 or ent:GetOverheated() or ent:GetIsBroken())
        if not needsHP and not needsCool then
            ply:ChatPrint("[Инженер] Постройка в идеальном состоянии (100% прочности, перегрева нет)!")
            ply:EmitSound("buttons/button14.wav", 65, 108, 0.8)
            return false
        end

        if ply._zdfActiveRepair then return false end
        if ZDF.Siege and ZDF.Siege.Active() and not ZDF.Siege.BeginQualityRepair(ply,ent) then return false end
        local hasWelder = ply:GetNWBool("ZDF_HasWelderKit", false) or (ply:GetNWString("ZDF_SurvClass", "") == "engineer")
        local duration  = hasWelder and 5.0 or 9.0

        ply._zdfActiveRepair = {
            ent       = ent,
            startTime = CurTime(),
            duration  = duration,
            stage     = 0,
            hasWelder = hasWelder,
        }
        SyncRepairHUD(ply, true, ent, 1, 0.02, "Этап 1/3: Выправление бронелистов и диагностика узлов...")
        ent:EmitSound("physics/metal/metal_box_impact_soft2.wav", 72, 104, 0.9)
        return true
    end

    function ZDF.Repair.CancelRepair(ply, msg)
        if not IsValid(ply) or not ply._zdfActiveRepair then return end
        ply._zdfActiveRepair = nil
        SyncRepairHUD(ply, false)
        if msg then ply:ChatPrint(msg) end
    end

    timer.Create("ZDF_QualityRepairServerTick", 0.15, 0, function()
        local now = CurTime()
        for _, ply in ipairs(player.GetAll()) do
            local rep = IsValid(ply) and ply._zdfActiveRepair or nil
            if rep then
                local ent = rep.ent
                if not ply:Alive() or not IsValid(ent) or ply:GetPos():DistToSqr(ent:GetPos()) > (165 * 165) then
                    ZDF.Repair.CancelRepair(ply, "[Ремонт] Прервано: вы отошли слишком далеко от постройки.")
                else
                    local frac = math.Clamp((now - rep.startTime) / rep.duration, 0, 1)
                    local newStage = (frac < 0.35) and 1 or ((frac < 0.76) and 2 or 3)
                    local stageText = (newStage == 1) and "Этап 1/3: Выправление бронелистов и зачистка..."
                        or ((newStage == 2) and "Этап 2/3: Электродуговая сварка швов и приводов..."
                        or "Этап 3/3: Затяжка болтов, калибровка и продувка...")

                    if newStage ~= rep.stage then
                        rep.stage = newStage
                        if newStage == 2 then
                            ent:EmitSound("ambient/energy/spark" .. math.random(1, 6) .. ".wav", 72, 100, 0.85)
                        elseif newStage == 3 then
                            ent:EmitSound("weapons/shotgun/shotgun_cock.wav", 72, 108, 0.85)
                        end
                    end

                    -- Emit real welding sparks during Stage 2 + gradual HP & cooling recovery!
                    if newStage == 2 then
                        local sparkPos = ent:WorldSpaceCenter() + Vector(math.Rand(-12, 12), math.Rand(-12, 12), math.Rand(-6, 10))
                        local ef = EffectData()
                        ef:SetOrigin(sparkPos)
                        ef:SetNormal((ply:EyePos() - sparkPos):GetNormalized())
                        ef:SetMagnitude(1.4)
                        ef:SetScale(1.0)
                        ef:SetRadius(2.2)
                        util.Effect("MetalSpark", ef, true, true)
                    end

                    -- Incremental smooth HP restoration & barrel cooling every 0.15s tick!
                    if ent.GetStructHP and ent.GetMaxStructHP then
                        local mx = ent:GetMaxStructHP()
                        local healRate = (rep.hasWelder and (mx * 0.95) or math.max(650, mx * 0.65)) * (0.15 / rep.duration)
                        ent:SetStructHP(math.min(mx, ent:GetStructHP() + healRate))
                    end
                    if ent.IsZDFTurret and ent.GetBarrelHeat then
                        ent:SetBarrelHeat(math.max(0, ent:GetBarrelHeat() - (110 * 0.15 / rep.duration)))
                        if ent:GetBarrelHeat() <= 5 then
                            ent:SetOverheated(false)
                        end
                        if ent:GetStructHP() > 50 and ent:GetIsBroken() then
                            ent:SetIsBroken(false)
                        end
                    end

                    if frac >= 1.0 then
                        if ent.SetStructHP then ent:SetStructHP(ent:GetMaxStructHP()) end
                        if ent.IsZDFTurret then
                            ent:SetOverheated(false)
                            ent:SetBarrelHeat(0)
                            if ent:GetStructHP() > 0 then ent:SetIsBroken(false) end
                        end
                        ent:EmitSound("weapons/ar2/ar2_reload_push.wav", 75, 105, 0.95)
                        ply._zdfActiveRepair = nil
                        SyncRepairHUD(ply, false)
                        local pct = (ent.GetStructHP and ent.GetMaxStructHP) and math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100) or 100
                        ply:ChatPrint(string.format("[Инженер] Ремонт завершён! Состояние постройки: %d%%", pct))
                    else
                        SyncRepairHUD(ply, true, ent, newStage, frac, stageText)
                    end
                end
            end
        end
    end)

    -- МЕНЮ ПОСТРОЙКИ открывается ТОЛЬКО через Ctrl+R!
    -- Раньше меню выскакивало при ОБЫЧНОЙ перезарядке (R), если рядом была дверь/окно/постройка —
    -- во время боя это бесило. Теперь: просто [R] = тихая перезарядка оружия, [Ctrl+R] = меню.
    hook.Add("KeyPress", "ZDF_UniversalReloadContextMenu", function(ply, key)
        if key ~= IN_RELOAD then return end
        if not IsValid(ply) or not ply:Alive() or ply:GetNWBool("ZDF_Downed") then return end
        if not ply:KeyDown(IN_DUCK) then return end -- Ctrl не зажат -> это обычная перезарядка, меню не открываем
        if ZDF.TurretControl and IsValid(ZDF.TurretControl.GetActiveTurret(ply)) then return end

        local now = CurTime()
        if now - (ply._zdfLastMenuOpenAt or 0) < 0.25 then return end

        local w=ply:GetActiveWeapon()
        if IsValid(w) and w:GetClass()=="weapon_zdf_builder" then return end
        local target = ZDF.FindFocusedFortification(ply, 130)
        if IsValid(target) then
            ply._zdfLastMenuOpenAt = now
            net.Start("ZDF_OpenContextMenu")
                net.WriteEntity(target)
            net.Send(ply)
        end
    end)

    net.Receive("ZDF_ContextAction", function(_, ply)
        if not IsValid(ply) or not ply:Alive() or ply:GetNWBool("ZDF_Downed") then return end
        local ent = net.ReadEntity()
        local act = net.ReadString()
        if not IsValid(ent) or not ent.IsZDFortification then return end
        if ply:GetPos():DistToSqr(ent:GetPos()) > (185 * 185) then
            ply:ChatPrint("[Меню] Подойдите ближе к постройке!")
            return
        end

        -- ПРАВА НА ПОСТРОЙКУ (исправлено «почему я могу всё чинить и улучшать»):
        -- обслуживать (ремонт/апгрейд/разбор/заправка) может ТОЛЬКО владелец, админ
        -- или союзник при включённом zdf_team_manage 1. Бесхозяйные (Q-меню) — только админ.
        if not (ZDF.Siege and ZDF.Siege.CanManage and ZDF.Siege.CanManage(ply, ent)) then
            ply:ChatPrint("[База] Обслуживать постройку может только её владелец (или админ).")
            return
        end
        if ZDF.Siege and ZDF.Siege.Active() then
            if CurTime() < (ply._zdfActionAt or 0) then return end
            ply._zdfActionAt = CurTime() + 0.35
            if ZDF.Siege.ContextAction(ply, ent, act) then return end
        end
        if act == "repair" then
            ZDF.Repair.StartQualityRepair(ply, ent)

        elseif act == "turret_toggle" and ent.IsZDFTurret then
            local nextState = not ent:GetTurretActive()
            ent:SetTurretActive(nextState)
            if not nextState then ent:SetHasTarget(false) end
            ent:EmitSound(nextState and "buttons/button14.wav" or "buttons/button10.wav", 72, 100, 0.9)
            ply:ChatPrint(nextState and "[Турель] Авто-стрельба ВКЛЮЧЕНА" or "[Турель] Авто-стрельба ВЫКЛЮЧЕНА (короба лент НЕ потрачены)")

        elseif act == "turret_reload" and ent.IsZDFTurret and ent.ManualReload then
            ent:ManualReload(ply, true)

        elseif act == "turret_unload" and ent.IsZDFTurret then
            if ent:GetReloadEndTime() > CurTime() then return end
            if ent:GetAmmoCount() >= ent:GetMaxAmmoCount() and ent:GetMaxAmmoCount() > 0 then
                ent:SetAmmoCount(0)
                if ZDF.Economy and ZDF.Economy.AddBelts then
                    ZDF.Economy.AddBelts(ply, 1)
                end
                ent:EmitSound("items/ammo_pickup.wav", 72, 95, 0.9)
                ply:ChatPrint("[Турель] Полный короб ленты снят и возвращён в ваш инвентарь (+1 короб)!")
            else
                ply:ChatPrint("[Турель] Вернуть в короб можно только полную неизрасходованную ленту.")
            end

        elseif act == "turret_target_mode" and ent.IsZDFTurret and ent.SetTargetMode then
            local nextM = ((ent:GetTargetMode() or 0) + 1) % 3
            ent:SetTargetMode(nextM)
            local names = { [0] = "Ближайшие цели", [1] = "Боссы / Жирные цели", [2] = "Добивание раненых" }
            ent:EmitSound("buttons/blip1.wav", 68, 105, 0.85)
            ply:ChatPrint("[Турель] Приоритет наведения: " .. (names[nextM] or ""))

        elseif act == "turret_camera" and ent.IsZDFTurret and ZDF.TurretControl then
            ZDF.TurretControl.Enter(ply, ent)

        elseif act == "use_primary" and ent.Use then
            ent:Use(ply, ply, USE_ON, 1)

        elseif act == "door_hatch" and ent.SetHatchOpen then
            local nh = not ent:GetHatchOpen()
            ent:SetHatchOpen(nh)
            if ent.RebuildDoorCollisions then ent:RebuildDoorCollisions() end
            ent:EmitSound("doors/door_metal_thin_open1.wav", 70, nh and 112 or 96, 0.85)

        elseif act == "door_lock" and ent.SetDoorLocked then
            local nl = not ent:GetDoorLocked()
            ent:SetDoorLocked(nl)
            ent:EmitSound("doors/latchlocked2.wav", 72, nl and 95 or 112, 0.9)

        elseif act == "light_tilt" and ent:GetClass() == "ent_zdf_floodlight" and ent.SetBeamPitch then
            local cur = ent:GetBeamPitch()
            local nxt = (cur == 10) and 24 or ((cur == 24) and -6 or 10)
            ent:SetBeamPitch(nxt)
            ent:EmitSound("weapons/shotgun/shotgun_cock.wav", 68, 112, 0.8)

        elseif act == "upgrade_tier" and ZDF.Builder and ZDF.Builder.TryUpgradeEntity then
            ZDF.Builder.TryUpgradeEntity(ply, ent)

        elseif act == "trap_toggle" and ent.SetTrapActive then
            local nxt = not ent:GetTrapActive()
            ent:SetTrapActive(nxt)
            ent:EmitSound(nxt and "buttons/button14.wav" or "buttons/button10.wav", 70, 100, 0.85)

        elseif act == "trap_recharge" and ent.GetChargesLeft and ent.GetMaxCharges then
            local maxC = ent:GetMaxCharges()
            if ent:GetChargesLeft() >= maxC then
                ply:ChatPrint("[Обслуживание] Запас зарядов уже на 100%!")
                return
            end
            local refillCost = math.max(35,(maxC-ent:GetChargesLeft())*35)
            if ZDF.Economy and ZDF.Economy.GetCash(ply) < refillCost then
                ply:ChatPrint("[Обслуживание] Нужно $" .. refillCost .. " для полной перезарядки!")
                return
            end
            if ZDF.Economy then ZDF.Economy.AddCash(ply, -refillCost) end
            ent:SetChargesLeft(maxC)
            ent:EmitSound("items/suitchargeok1.wav", 74, 100, 0.95)

        elseif act == "crate_refill" and ent:GetClass() == "ent_zdf_ammo_crate" then
            if ent:GetChargesLeft() >= ent:GetMaxCharges() then
                ply:ChatPrint("[Ящик припасов] Ящик уже полон!")
                return
            end
            local refillCost = 220
            if ZDF.Economy and ZDF.Economy.GetCash(ply) < refillCost then
                ply:ChatPrint("[Ящик припасов] Нужно $" .. refillCost .. " для пополнения ящика!")
                return
            end
            if ZDF.Economy then ZDF.Economy.AddCash(ply, -refillCost) end
            ent:SetChargesLeft(ent:GetMaxCharges())
            ent:EmitSound("items/ammo_pickup.wav", 74, 100, 0.95)

        elseif act == "dismantle" then
            local refund = ZDF.Siege and ZDF.Siege.Active() and ZDF.Siege.GetRefund(ent) or math.floor((ent._zdfInvestedCash or 0) * 0.5)
            if refund > 0 and ZDF.Economy then
                ZDF.Economy.AddCash(ply, refund)
            end
            ent:EmitSound("physics/metal/metal_box_break1.wav", 72, 100, 0.85)
            ent:Remove()
            ply:ChatPrint(refund > 0 and string.format("[Инженер] Постройка разобрана (возврат +$%d).", refund) or "[Инженер] Постройка аккуратно разобрана.")
        end
    end)
else
    -- =========================================================================
    -- CLIENT: [R] Tactical Context Menu + Welding Arc Light & Progress Bar HUD!
    -- =========================================================================
    local activeCtxMenu = nil
    local repState = { active = false, ent = NULL, stage = 1, frac = 0, label = "" }

    net.Receive("ZDF_RepairSync", function()
        repState.active = net.ReadBool()
        if repState.active then
            repState.ent   = net.ReadEntity()
            repState.stage = net.ReadUInt(3)
            repState.frac  = net.ReadFloat()
            repState.label = net.ReadString()
        end
    end)

    -- Welding Arc DynamicLight during Stage 2 of High-Quality Repair!
    hook.Add("Think", "ZDF_WeldingArcLight", function()
        if repState.active and repState.stage == 2 and IsValid(repState.ent) and DynamicLight then
            local dl = DynamicLight(repState.ent:EntIndex() + 9000)
            if dl then
                dl.pos        = repState.ent:WorldSpaceCenter()
                dl.r          = 255
                dl.g          = 175
                dl.b          = 85
                dl.brightness = 2.6 + math.sin(RealTime() * 45) * 0.9
                dl.decay      = 1500
                dl.size       = 190
                dl.dietime    = CurTime() + 0.1
            end
        end
    end)

    hook.Add("HUDPaint", "ZDF_QualityRepairProgressHUD", function()
        if not repState.active then return end
        local sw, sh = ScrW(), ScrH()
        local bw, bh = 430, 58
        local bx, by = math.floor((sw - bw) * 0.5), sh - 148

        surface.SetDrawColor(12, 17, 24, 238)
        surface.DrawRect(bx, by, bw, bh)
        local col = (repState.stage == 2) and Color(255, 185, 65) or Color(92, 238, 145)
        surface.SetDrawColor(col)
        surface.DrawOutlinedRect(bx, by, bw, bh, 2)

        draw.SimpleText(repState.label, "ZDF_UI_Small", bx + bw * 0.5, by + 16, Color(235, 244, 252), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        local px, py, pw, ph = bx + 14, by + 32, bw - 28, 16
        surface.SetDrawColor(28, 36, 46, 255)
        surface.DrawRect(px, py, pw, ph)
        surface.SetDrawColor(col)
        surface.DrawRect(px + 2, py + 2, math.floor((pw - 4) * math.Clamp(repState.frac, 0, 1)), ph - 4)
        draw.SimpleText(string.format("%d%%", math.Round(repState.frac * 100)), "ZDF_UI_Small", bx + bw * 0.5, py + ph * 0.5,
            Color(15, 20, 25), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end)

    local function SendCtxAction(ent, act)
        if not IsValid(ent) then return end
        net.Start("ZDF_ContextAction")
            net.WriteEntity(ent)
            net.WriteString(act)
        net.SendToServer()
    end

    function ZDF.OpenContextMenu(ent)
        if not IsValid(ent) then return end
        if IsValid(activeCtxMenu) then
            activeCtxMenu:Remove()
            activeCtxMenu = nil
        end

        local cls = ent:GetClass()
        local isTurret = ent.IsZDFTurret

        local actions = {}
        local function AddBtn(title, sub, act, col, keepOpen, customClick)
            actions[#actions + 1] = {
                title = title, sub = sub, act = act, col = col or Color(85, 225, 140),
                keepOpen = keepOpen, customClick = customClick
            }
        end

        if isTurret then
            local on = ent:GetTurretActive()
            AddBtn(
                on and "ВЫКЛЮЧИТЬ АВТО-ОГОНЬ ТУРЕЛИ" or "ВКЛЮЧИТЬ АВТО-ОГОНЬ ТУРЕЛИ",
                "Мгновенное переключение питания — короба лент НЕ тратятся!",
                "turret_toggle",
                on and Color(255, 105, 85) or Color(85, 240, 140),
                false
            )

            local ammo, maxA = ent:GetAmmoCount(), math.max(1, ent:GetMaxAmmoCount())
            local belts = ZDF.Economy and ZDF.Economy.GetBelts(LocalPlayer()) or 0
            local confirmHighAmmo = false
            AddBtn(
                string.format("ПЕРЕЗАРЯДИТЬ ЛЕНТУ (%d / %d патр.)", ammo, maxA),
                string.format("Долгая зарядка %.1f сек  •  Потратит 1 короб (у вас: %d)", ent.ReloadDuration or 6.5, belts),
                "turret_reload",
                Color(250, 200, 75),
                false,
                function(btnSelf)
                    if ammo >= maxA then
                        notification.AddLegacy("[Турель] Лента уже полностью заряжена!", NOTIFY_HINT, 2)
                        return true
                    end
                    if ammo >= maxA * 0.85 and not confirmHighAmmo then
                        confirmHighAmmo = true
                        btnSelf._warnTitle = "ТОЧНО ПОТРАТИТЬ КОРОБ? НАЖМИТЕ ЕЩЁ РАЗ!"
                        surface.PlaySound("buttons/blip1.wav")
                        return true -- keep menu open until confirmed!
                    end
                    SendCtxAction(ent, "turret_reload")
                    return false
                end
            )

            if ammo >= maxA then
                AddBtn(
                    "СНЯТЬ ПОЛНЫЙ КОРОБ ОБРАТНО (+1 короб вам)",
                    "Разрядить полную турель и забрать короб ленты в инвентарь",
                    "turret_unload",
                    Color(115, 210, 250),
                    false
                )
            end

            AddBtn(
                "КАПРЕМОНТ — $"..(ZDF.Siege and ZDF.Siege.RepairCost(LocalPlayer(),ent) or 0),
                "3-этапная сварка, снятие клина и сброс перегрева турели",
                "repair",
                Color(95, 245, 165),
                false
            )

            local tModes = { [0] = "Ближайшие зомби", [1] = "Боссы / Макс. HP", [2] = "Раненые цели" }
            local curM = ent.GetTargetMode and ent:GetTargetMode() or 0
            AddBtn(
                "РЕЖИМ ЦЕЛЕЙ: " .. (tModes[curM] or "Ближайшие"),
                "Переключить приоритет авто-наведения турели",
                "turret_target_mode",
                Color(165, 205, 255),
                false
            )

            AddBtn(
                "РУЧНОЕ УПРАВЛЕНИЕ (ВОЙТИ В КАМЕРУ)",
                "Стрельба от первого лица через оптику турели",
                "turret_camera",
                Color(125, 235, 195),
                false
            )
        else
            -- Non-turret Fortifications & Barricades
            AddBtn(
                "КАПРЕМОНТ — $"..(ZDF.Siege and ZDF.Siege.RepairCost(LocalPlayer(),ent) or 0),
                "Сварка бронелистов с искрами и восстановление прочности",
                "repair",
                Color(95, 245, 155),
                false
            )

            -- ИСПРАВЛЕНО: из меню убраны кнопки «ОТКРЫТЬ/ЗАКРЫТЬ» окна, двери, бойницы, засова и
            -- «ВКЛЮЧИТЬ/ВЫКЛЮЧИТЬ ПРОЖЕКТОР» — всё это дублировало клавишу [E]:
            -- окно: [E] открыть/закрыть • дверь: [E] полотно, [E] по косяку — засов, [E] по бойнице — окошко,
            -- прожектор: [E] вкл/выкл. Меню (Ctrl+R) теперь только для обслуживания: ремонт/заряд/апгрейд/разбор.
            if cls == "ent_zdf_floodlight" then
                AddBtn("ИЗМЕНИТЬ НАКЛОН ЛУЧА (ПРЯМО / НИЖЕ / ВЫШЕ)",
                    "Настроить угол подсветки подходов и луж", "light_tilt", Color(155, 215, 255))
            elseif cls == "ent_zdf_electric_trap" then
                AddBtn(ent:GetTrapActive() and "ОТКЛЮЧИТЬ ПИТАНИЕ ЛОВУШКИ" or "ВКЛЮЧИТЬ ЭЛЕКТРОШОК",
                    "Безопасно для игроков, бьёт током и замедляет зомби", "trap_toggle", Color(95, 210, 255))
                AddBtn(string.format("ЗАРЯДИТЬ БАТАРЕЮ ДО 100%% (от $35/заряд)  [%d/%d]", ent:GetChargesLeft(), ent:GetMaxCharges()),
                    "Восстановить полный запас разрядов конденсатора", "trap_recharge", Color(250, 205, 80))
            elseif cls == "ent_zdf_ammo_crate" then
                AddBtn("ВЗЯТЬ БОЕКОМПЛЕКТ И БРОНЮ", "Пополнить патроны к текущему оружию (+3 магазина)", "use_primary", Color(165, 235, 95))
                AddBtn("ПОПОЛНИТЬ ЯЩИК ДО 6/6 ЗАРЯДОВ ($220)", "Заказать полную укладку патронов в этот ящик", "crate_refill", Color(250, 205, 80))
            elseif cls == "ent_zdf_supply_pc" or cls == "ent_zdf_turret_terminal" then
                AddBtn("ОТКРЫТЬ ТЕРМИНАЛ", "Открыть интерфейс устройства", "use_primary", Color(95, 240, 155))
            end
        end

        hook.Run("ZDF_ExtraContextButtons", ent, AddBtn)
        local cls = ent:GetClass()
        local curTier = ent:GetNWInt("ZDF_UpgradeTier", 0)
        if curTier < 2 and ZDF.Builder and ZDF.Builder.GetUpgradeCost then
            local plyRef = LocalPlayer()
            local upCost = ZDF.Builder.GetUpgradeCost(ent, plyRef)
            AddBtn(
                string.format("УСИЛИТЬ ДО [Mk.%d]  —  $%d", curTier + 2, upCost),
                curTier == 0 and "+45% прочности HP (+боезапас турели / заряды станций)" or "Титановый контур Mk.III: x2.0 прочности и боезапаса!",
                "upgrade_tier",
                Color(85, 195, 255),
                false
            )
        end

        if cls == "ent_zdf_incendiary_mine" then
            AddBtn(
                ent:GetTrapActive() and "ОТКЛЮЧИТЬ ПОДАЧУ НАПАЛМА" or "ВКЛЮЧИТЬ ОГНЕННУЮ ЛОВУШКУ",
                "Переключить автоматический поджиг зомби",
                "trap_toggle",
                Color(255, 155, 60),
                false
            )
        end

        if (cls == "ent_zdf_medical_station" or cls == "ent_zdf_armor_station" or cls == "ent_zdf_incendiary_mine") and ent.GetChargesLeft then
            AddBtn(
                string.format("ПОПОЛНИТЬ ЗАПАС ЗАРЯДОВ (от $35/заряд)  [%d / %d]", ent:GetChargesLeft(), ent:GetMaxCharges()),
                "Мгновенно зарядить станцию или ловушку на 100%",
                "trap_recharge",
                Color(85, 235, 165),
                false
            )
        end

        AddBtn(
            "РАЗОБРАТЬ — ДО 30% $ ПО СОСТОЯНИЮ",
            "Возврат 30% вложений × доля оставшейся прочности",
            "dismantle",
            Color(215, 85, 85),
            false
        )

        local fw = math.min(480, ScrW() - 24)
        local headerH = isTurret and 86 or 66
        local fh = math.min(ScrH() - 24, headerH + #actions * 56 + 18)

        local frame = vgui.Create("DFrame")
        activeCtxMenu = frame
        frame:SetSize(fw, fh)
        frame:Center()
        frame:SetTitle("")
        frame:MakePopup()
        frame.OnKeyCodePressed = function(self, code)
            if code == KEY_R or code == KEY_E then
                self:Close()
            end
        end
        frame.Paint = function(self, w, h)
            if not IsValid(ent) then self:Close() return end
            draw.RoundedBox(6, 0, 0, w, h, Color(13, 18, 25, 248))
            surface.SetDrawColor(20, 30, 42, 255)
            surface.DrawRect(0, 0, w, headerH)
            surface.SetDrawColor(85, 235, 145, 225)
            surface.DrawOutlinedRect(0, 0, w, h, 2)
            surface.DrawRect(0, headerH - 1, w, 2)

            local title = (ent.PrintName or ent:GetClass()) .. string.format("  [Mk.%d]", ent:GetNWInt("ZDF_UpgradeTier", 0) + 1)
            draw.SimpleText("МЕНЮ ПОСТРОЙКИ [Ctrl+R]:  " .. title, "ZDF_UI_Bold", 14, 18, Color(95, 245, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

            if ent.GetStructHP and ent.GetMaxStructHP then
                local hp, mx = ent:GetStructHP(), math.max(1, ent:GetMaxStructHP())
                local pct = math.Clamp(hp / mx, 0, 1)
                surface.SetDrawColor(32, 40, 50, 255)
                surface.DrawRect(14, 34, w - 28, 16)
                surface.SetDrawColor(pct > 0.45 and Color(72, 205, 120) or Color(235, 85, 75))
                surface.DrawRect(16, 36, math.floor((w - 32) * pct), 12)
                local brokenTxt = (isTurret and ent.GetIsBroken and ent:GetIsBroken()) and "  [СЛОМАНА — НУЖЕН РЕМОНТ!]" or ""
                draw.SimpleText(string.format("Прочность: %d / %d HP (%d%%)%s", math.Round(hp), math.Round(mx), math.Round(pct * 100), brokenTxt),
                    "ZDF_UI_Small", w * 0.5, 42, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            if isTurret and ent.GetBarrelHeat then
                local heat = math.Clamp(ent:GetBarrelHeat() / 100, 0, 1)
                local over = ent:GetOverheated()
                surface.SetDrawColor(32, 36, 44, 255)
                surface.DrawRect(14, 56, w - 28, 16)
                surface.SetDrawColor(over and Color(255, 65, 55) or Color(math.floor(85 + 170 * heat), math.floor(215 - 135 * heat), 75))
                surface.DrawRect(16, 58, math.floor((w - 32) * heat), 12)
                draw.SimpleText(over and "⚠ ПЕРЕГРЕВ СТВОЛА! ОСТЫВАЕТ ИЛИ НУЖЕН РЕМОНТ" or string.format("Нагрев ствола: %d%%", math.Round(heat * 100)),
                    "ZDF_UI_Small", w * 0.5, 64, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        local scroll = vgui.Create("DScrollPanel", frame)
        scroll:SetPos(10, headerH + 8)
        scroll:SetSize(fw - 20, fh - headerH - 14)

        for _, a in ipairs(actions) do
            local b = scroll:Add("DButton")
            b:Dock(TOP)
            b:DockMargin(0, 0, 4, 6)
            b:SetTall(48)
            b:SetText("")
            b.Paint = function(self, w, h)
                local hov = self:IsHovered()
                draw.RoundedBox(4, 0, 0, w, h, hov and Color(30, 44, 58, 255) or Color(21, 29, 39, 245))
                surface.SetDrawColor(a.col.r, a.col.g, a.col.b, hov and 245 or 170)
                surface.DrawOutlinedRect(0, 0, w, h, hov and 2 or 1)
                surface.DrawRect(0, 0, 5, h)
                draw.SimpleText(self._warnTitle or a.title, "ZDF_UI_Bold", 14, 15, self._warnTitle and Color(255, 195, 75) or a.col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(a.sub or "", "ZDF_UI_Small", 14, 34, Color(175, 192, 208), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            b.DoClick = function(self)
                surface.PlaySound("UI/buttonclick.wav")
                if a.customClick then
                    local stay = a.customClick(self)
                    if not stay and IsValid(frame) then frame:Close() end
                    return
                end
                SendCtxAction(ent, a.act)
                if not a.keepOpen and IsValid(frame) then
                    frame:Close()
                end
            end
        end
    end

    net.Receive("ZDF_OpenContextMenu", function()
        local ent = net.ReadEntity()
        if IsValid(ent) then
            ZDF.OpenContextMenu(ent)
        end
    end)
end
