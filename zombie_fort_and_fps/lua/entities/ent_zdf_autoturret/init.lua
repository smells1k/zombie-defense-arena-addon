AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local cvInfiniteAmmo = CreateConVar("zdf_turret_infinite_ammo", "0", { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Бесконечный боезапас авто-турелей", 0, 1)
local cvNeedBelts    = CreateConVar("zdf_turret_need_belts",    "1", { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Требовать короба лент из инвентаря для перезарядки турели", 0, 1)
local cvFriendlySafe = CreateConVar("zdf_turret_ignore_allies", "1", { FCVAR_ARCHIVE, FCVAR_REPLICATED }, "Не стрелять по мирным NPC/союзникам", 0, 1)

local HOSTILE_PATTERNS = {
    "zombie", "headcrab", "zombine", "antlion", "combine_s",
    "metropolice", "hunter", "fastzombie", "poisonzombie", "nextbot",
    "drg_", "vj_", "nb_", "infected", "ghoul", "monster"
}

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 0)
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)

    self:SetupTurretCollisions()

    if self:GetMaxAmmoCount() <= 0 then
        self:SetTurretActive(true)
        self:SetMaxAmmoCount(self.DefaultMaxAmmo or 250)
        self:SetAmmoCount(self.DefaultMaxAmmo or 250)
        self:SetAimYaw(0)
        self:SetAimPitch(0)
    end
    if self:GetMaxStructHP() <= 0 then
        local mhp = self.DefaultTurretHP or 1400
        self:SetMaxStructHP(mhp)
        self:SetStructHP(mhp)
        self:SetBarrelHeat(0)
        self:SetOverheated(false)
        self:SetIsBroken(false)
    end
end

function ENT:OnRestore()
    local rt = ZDF.GetRT(self)
    rt.nextShotAt = 0
    rt.nextScanAt = 0
    rt.lastThinkAt = nil
    rt.nextDamageSparkAt = nil
    -- ИСПРАВЛЕНО: если сохранение сделано ВО ВРЕМЯ перезарядки, старый код
    -- сбрасывал таймер перезарядки, но НЕ досыпал патроны -> турель навсегда
    -- оставалась «пустой» и не стреляла после загрузки сохранения.
    -- Корректно завершаем начатую перезарядку (лента/склад уже оплачены
    -- в момент её старта).
    if self:GetReloadEndTime() > 0 then
        if not self:GetIsBroken() then
            rt.pendingReloadFill = false
            rt.reloadStage = 0
            self:SetAmmoCount(self:GetMaxAmmoCount())
            self:EmitSound("weapons/ar2/ar2_reload_push.wav", 76, 100, 0.95)
        end
        self:SetReloadEndTime(0)
    end
    if rt.pendingReloadFill == nil then rt.pendingReloadFill = false end
    self:SetLastFireTime(0)
    -- При загрузке сохранения GMod не восстанавливает Lua-таймеры:
    -- перезапускаем серверные циклы (склады/энергосеть/ревайв/ИИ зомби).
    if ZDF and ZDF.Siege and ZDF.Siege.EnsureTimers then
        ZDF.Siege.EnsureTimers()
    end
    if self:GetMaxStructHP() <= 0 then
        local mhp = self.DefaultTurretHP or 1400
        self:SetMaxStructHP(mhp)
        self:SetStructHP(mhp)
    end
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
    self:NextThink(CurTime())
end

function ENT:OnRemove()
    if ZDF.TurretControl and IsValid(self:GetController()) then
        ZDF.TurretControl.ExitTurret(self:GetController())
    end
    ZDF.DestroyColliders(self)
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end

function ENT:GetMuzzleTransform()
    local headAng = self:LocalToWorldAngles(Angle(self:GetAimPitch(), self:GetAimYaw(), 0))
    local pivotPos = self:LocalToWorld(Vector(0, 0, 38))
    local muzzlePos = pivotPos + headAng:Forward() * 34 + headAng:Up() * 2
    return muzzlePos, headAng, pivotPos
end

-- ONLY called explicitly via [R] Context Menu or confirmed [R] inside camera — NEVER automatically or on Crouch+[E]!
function ENT:ManualReload(ply, confirmed)
    local now = CurTime()
    local rt = ZDF.GetRT(self)
    if self:GetIsBroken() then
        if IsValid(ply) then ply:ChatPrint("[Турель] Турель сломана! Сначала выберите «Качественный ремонт» в меню [R].") end
        return false
    end
    if self:GetReloadEndTime() > now then return false end
    if self:GetAmmoCount() >= self:GetMaxAmmoCount() then
        if IsValid(ply) then
            ply:ChatPrint("[Турель] Короба уже полные (" .. self:GetAmmoCount() .. "/" .. self:GetMaxAmmoCount() .. ")!")
        end
        return false
    end

    if not cvInfiniteAmmo:GetBool() and cvNeedBelts:GetBool() and ZDF.Economy then
        local loader = IsValid(ply) and ply or self:GetController()
        if IsValid(loader) and loader:IsPlayer() then
            if ZDF.Economy.GetBelts(loader) <= 0 then
                self:EmitSound("buttons/button10.wav", 70, 95, 0.9)
                loader:ChatPrint("[Турель] Нет запасных коробов ленты! Купите «Короб ленты для Турели» ($280) в Компьютере Снабжения.")
                return false
            end
            ZDF.Economy.AddBelts(loader, -1)
            loader:ChatPrint("[Турель] Заряжаем новую ленту... Осталось коробов: " .. ZDF.Economy.GetBelts(loader))
        end
    end

    local dur = self.ReloadDuration or 6.5
    rt.pendingReloadFill = true
    rt.reloadStage = 1
    self:SetReloadEndTime(now + dur)
    self:SetHasTarget(false)

    self:EmitSound("doors/door_metal_thin_open1.wav", 75, 108, 0.9)
    self:EmitSound("weapons/smg1/smg1_reload.wav", 74, 88, 0.85)
    return true
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end

    local rt = ZDF.GetRT(self)
    local now = CurTime()
    if now - (rt.lastUseAt or -10) <= 0.25 then return end
    rt.lastUseAt = now

    if IsValid(self:GetController()) and self:GetController() ~= activator then
        activator:ChatPrint("[Турель] Сейчас занята другим стрелком!")
        return
    end

    -- Crouch + [E]: ONLY toggles Turret ON/OFF! NEVER reloads or eats belt boxes!
    if activator:Crouching() then
        local newState = not self:GetTurretActive()
        self:SetTurretActive(newState)
        if not newState then self:SetHasTarget(false) end
        self:EmitSound(newState and "buttons/button14.wav" or "buttons/button10.wav", 70, 100, 0.9)
        activator:ChatPrint(newState and "[Турель] Авто-огонь ВКЛЮЧЁН (нажмите [R] для меню турели)" or "[Турель] Авто-огонь ВЫКЛЮЧЕН")
        return
    end

    if self:GetIsBroken() then
        activator:ChatPrint("[Турель] Механизм заклинило (0% HP)! Нажмите [R] перед турелью -> «Качественный ремонт».")
        self:EmitSound("buttons/button10.wav", 70, 92, 0.9)
        return
    end

    if ZDF.TurretControl then
        ZDF.TurretControl.EnterTurret(activator, self)
    end
end

function ENT:IsValidEnemy(ent)
    if not IsValid(ent) then return false end
    if ent == self or ent:IsPlayer() then return false end
    if not (ent:IsNPC() or ent:IsNextBot()) then return false end
    if ent:Health() <= 0 then return false end

    local cls = string.lower(ent:GetClass() or "")
    if cls == "npc_citizen" or cls == "npc_alyx" or cls == "npc_barney" or cls == "npc_kleiner" or cls == "npc_eli" or cls == "npc_vortigaunt" then
        if cvFriendlySafe:GetBool() then return false end
    end

    local owner = self:GetTurretOwner()
    if IsValid(owner) and ent.Disposition then
        local disp = ent:Disposition(owner)
        if disp == D_HT or disp == D_FR then return true end
        if cvFriendlySafe:GetBool() and disp == D_LI then return false end
    end

    for _, pat in ipairs(HOSTILE_PATTERNS) do
        if string.find(cls, pat, 1, true) then return true end
    end

    return ent:IsNextBot()
end

function ENT:GetEnemyAimPoint(ent)
    local center = ent:WorldSpaceCenter()
    local obbMax = ent:OBBMaxs()
    if obbMax and obbMax.z > 40 then
        return ent:GetPos() + Vector(0, 0, obbMax.z * 0.68)
    end
    return center
end

function ENT:HasClearShot(muzzlePos, aimPos, target)
    local tr = util.TraceLine({
        start  = muzzlePos,
        endpos = aimPos,
        filter = { self, self:GetController() },
        mask   = MASK_SHOT
    })
    if not tr.Hit then return true end
    if tr.Entity == target then return true end
    if tr.HitPos:DistToSqr(aimPos) < (28 * 28) then return true end
    return false
end

function ENT:FindBestTarget()
    local _, _, pivotPos = self:GetMuzzleTransform()
    local profile = ZDF.Siege and ZDF.Siege.Profile(self)
    local maxRange = (self.MaxRange or 1550) * (profile and profile.range or 1)
    local mode = self:GetTargetMode() or 0
    local best, bestScore = nil, nil

    for _, ent in ipairs(ents.FindInSphere(pivotPos, maxRange)) do
        if self:IsValidEnemy(ent) then
            local aimPos = self:GetEnemyAimPoint(ent)
            local d2 = pivotPos:DistToSqr(aimPos)
            if d2 < (maxRange * maxRange) and self:HasClearShot(pivotPos, aimPos, ent) then
                local score
                if mode == 1 then
                    score = ent:Health() * 100 - math.sqrt(d2) * 0.05 -- Bosses / Highest HP
                elseif mode == 2 then
                    score = -ent:Health() * 100 - math.sqrt(d2) * 0.05 -- Lowest HP finish-off
                else
                    score = -d2 -- Closest
                end
                if bestScore == nil or score > bestScore then
                    best = ent
                    bestScore = score
                end
            end
        end
    end
    return best
end

function ENT:FireTurretDirection(muzzlePos, dir, targetEnt, shooter)
    if ZDF.Siege and not ZDF.Siege.Powered(self) then return end
    local now = CurTime()
    local profile = ZDF.Siege and ZDF.Siege.Profile(self)
    if now < (self._zdfProfileShotAt or 0) then return end
    self._zdfProfileShotAt=now+(self.FireInterval or 0.095)*(profile and profile.rate or 1)*0.8
    if self:GetStructHP()/math.max(1,self:GetMaxStructHP())<0.25 and math.random()<0.15 then return end
    local rt = ZDF.GetRT(self)
    if self:GetReloadEndTime() > now then return end
    if self:GetIsBroken() or self:GetOverheated() then
        if now >= (rt.nextEmptyClickAt or 0) then
            rt.nextEmptyClickAt = now + 0.50
            self:EmitSound("weapons/pistol/pistol_empty.wav", 70, 88, 0.85)
        end
        return
    end

    if not cvInfiniteAmmo:GetBool() and self:GetAmmoCount() <= 0 then
        if now >= (rt.nextEmptyClickAt or 0) then
            rt.nextEmptyClickAt = now + 0.48
            self:EmitSound("weapons/pistol/pistol_empty.wav", 70, 95, 0.85)
        end
        return
    end

    if not cvInfiniteAmmo:GetBool() then
        self:SetAmmoCount(math.max(0, self:GetAmmoCount() - (self.IsHeavyTwin and 2 or 1)))
    end

    -- Add Barrel Heat & Mechanical Wear per shot!
    local newHeat = math.min(100, self:GetBarrelHeat() + (self.HeatPerShot or 1.25) * (profile and profile.heat or 1))
    self:SetBarrelHeat(newHeat)

    local wear = (newHeat > 75) and 0.85 or 0.35
    local newHP = math.max(0, self:GetStructHP() - wear)
    self:SetStructHP(newHP)
    if newHP <= 0 then
        self:SetIsBroken(true)
        self:SetHasTarget(false)
        self:EmitSound("ambient/energy/zap7.wav", 78, 95, 1.0)
        return
    end

    -- Trigger OVERHEAT Lockout at 100% Heat!
    if newHeat >= 100 then
        self:SetOverheated(true)
        self:SetHasTarget(false)
        self:SetStructHP(math.max(0, self:GetStructHP() - 35))
        if self:GetStructHP() <= 0 then self:SetIsBroken(true) end
        self:EmitSound("weapons/physcannon/superphys_small_zap1.wav", 78, 92, 0.95)
        local ef = EffectData()
        ef:SetOrigin(muzzlePos)
        ef:SetNormal(dir)
        ef:SetMagnitude(1.2)
        ef:SetScale(1.0)
        util.Effect("MetalSpark", ef, true, true)
    end

    -- Degrade spread slightly when worn (<45% HP) or hot (>75% heat)
    local hpFrac = self:GetStructHP() / math.max(1, self:GetMaxStructHP())
    local baseSpread = self.IsHeavyTwin and 0.022 or 0.015
    local spread = baseSpread * (profile and profile.spread or 1) * ((hpFrac < 0.45) and 1.75 or 1.0) * ((newHeat > 75) and 1.35 or 1.0)

    local attacker = IsValid(shooter) and shooter or (IsValid(self:GetTurretOwner()) and self:GetTurretOwner() or self)
    local turretSelf = self

    local bullet = {
        Num          = self.IsHeavyTwin and 2 or 1,
        Src          = muzzlePos,
        Dir          = dir,
        Spread       = Vector(spread, spread, 0),
        Tracer       = 1,
        TracerName   = "AR2Tracer",
        Force        = self.IsHeavyTwin and 10 or 5,
        Damage       = (self.BulletDamage or 14) * (profile and profile.damage or 1),
        Attacker     = attacker,
        IgnoreEntity = self,
        Callback     = function(att, tr, dmginfo)
            if IsValid(turretSelf) and dmginfo then
                dmginfo:SetInflictor(turretSelf)
            end
            if IsValid(tr.Entity) then
                tr.Entity._zdfLastTurretHit   = CurTime()
                tr.Entity._zdfLastTurretEnt   = turretSelf
                tr.Entity._zdfLastTurretOwner = attacker
                if IsValid(turretSelf) and IsValid(turretSelf:GetController()) and (tr.Entity:IsNPC() or tr.Entity:IsNextBot()) then
                    local willKill = (tr.Entity:Health() - (turretSelf.BulletDamage or 14)) <= 0
                    net.Start("ZDF_TurretHitmarker")
                        net.WriteBool(willKill)
                    net.Send(turretSelf:GetController())
                end
            end
        end
    }

    self:FireBullets(bullet)
    self:SetLastFireTime(now)

    if self.IsHeavyTwin then
        self:EmitSound("weapons/ar2/fire1.wav", 80, math.random(86, 94), 0.85)
    else
        self:EmitSound("weapons/smg1/smg1_fire1.wav", 78, math.random(95, 104), 0.80)
    end
end

function ENT:Think()
    self:EnsureZDFCollisions(false)

    local now = CurTime()
    local dt  = 0.05
    local rt  = ZDF.GetRT(self)
    rt.lastThinkAt = now

    -- Passive Barrel Cooling when not actively shooting
    local sinceFire = now - (self:GetLastFireTime() or 0)
    local curHeat   = self:GetBarrelHeat()
    if curHeat > 0 and (sinceFire > 0.22 or self:GetOverheated()) then
        local coolSpeed = self:GetOverheated() and 13.5 or 10.0
        local nextH = math.max(0, curHeat - coolSpeed * dt)
        self:SetBarrelHeat(nextH)
        if self:GetOverheated() and nextH <= 0 then
            self:SetOverheated(false)
            self:EmitSound("buttons/button14.wav", 70, 112, 0.8)
        end
    end

    -- Periodic sparks when turret is Broken or severely damaged (<35% HP)
    local hpFrac = self:GetStructHP() / math.max(1, self:GetMaxStructHP())
    if (self:GetIsBroken() or hpFrac < 0.35) and now >= (rt.nextDamageSparkAt or 0) then
        rt.nextDamageSparkAt = now + (self:GetIsBroken() and 1.8 or 3.4)
        local ef = EffectData()
        ef:SetOrigin(self:LocalToWorld(Vector(0, 0, 39)))
        ef:SetNormal(Vector(0, 0, 1))
        ef:SetMagnitude(1.0)
        ef:SetScale(0.8)
        util.Effect("MetalSpark", ef, true, true)
    end

    -- Broken state: barrel droops down (+22 pitch) until repaired!
    if self:GetIsBroken() then
        self:SetHasTarget(false)
        self:SetAimPitch(math.ApproachAngle(self:GetAimPitch(), 22, 60 * dt))
        self:NextThink(now + 0.15)
        return true
    end

    -- Multi-stage Long Manual Reload
    local relEnd = self:GetReloadEndTime()
    if relEnd > 0 then
        local rem = relEnd - now
        if rem > 0 then
            if rt.reloadStage == 1 and rem <= (self.ReloadDuration or 6.5) * 0.58 then
                rt.reloadStage = 2
                self:EmitSound("items/ammo_pickup.wav", 74, 92, 0.9)
            elseif rt.reloadStage == 2 and rem <= 1.2 then
                rt.reloadStage = 3
                self:EmitSound("weapons/shotgun/shotgun_cock.wav", 75, 90, 0.9)
            end
            self:SetAimPitch(math.ApproachAngle(self:GetAimPitch(), 14, 70 * dt))
            self:NextThink(now + dt)
            return true
        else
            self:SetReloadEndTime(0)
            if rt.pendingReloadFill then
                rt.pendingReloadFill = false
                rt.reloadStage = 0
                self:SetAmmoCount(self:GetMaxAmmoCount())
                self:EmitSound("weapons/ar2/ar2_reload_push.wav", 76, 100, 0.95)
            end
        end
    end

    if ZDF.Siege and not ZDF.Siege.Powered(self) then
        self:SetHasTarget(false)
        self:NextThink(now+0.2)
        return true
    end

    -- Manual First-Person Gunner Mode
    local controller = self:GetController()
    if IsValid(controller) then
        if not controller:Alive() then
            ZDF.TurretControl.ExitTurret(controller)
        else
            self:SetHasTarget(not self:GetOverheated())

            local muzzlePos, headAng = self:GetMuzzleTransform()
            local aimTr = util.TraceLine({
                start  = muzzlePos,
                endpos = muzzlePos + headAng:Forward() * (self.MaxRange or 1650),
                filter = { self, controller },
                mask   = MASK_SHOT
            })
            self:SetLaserHitPos(aimTr.HitPos)

            local heatSlow = (curHeat > 75) and 1.25 or 1.0
            if (self.ManualTriggerHeld or controller:KeyDown(IN_ATTACK)) and now >= (rt.nextShotAt or 0) then
                rt.nextShotAt = now + (self.FireInterval or 0.095) * (ZDF.Siege and ZDF.Siege.Profile(self) and ZDF.Siege.Profile(self).rate or 1) * 0.88 * heatSlow
                self:FireTurretDirection(muzzlePos, headAng:Forward(), aimTr.Entity, controller)
            end

            self:NextThink(now + 0.025)
            return true
        end
    end

    if not self:GetTurretActive() or self:GetOverheated() then
        self:SetHasTarget(false)
        if self:GetOverheated() then
            self:SetAimPitch(math.ApproachAngle(self:GetAimPitch(), 12, 55 * dt))
        end
        self:NextThink(now + 0.12)
        return true
    end

    if not cvInfiniteAmmo:GetBool() and self:GetAmmoCount() <= 0 then
        self:SetHasTarget(false)
        self:SetAimPitch(math.ApproachAngle(self:GetAimPitch(), 10, 50 * dt))
        self:NextThink(now + 0.20)
        return true
    end

    if now >= (rt.nextScanAt or 0) or not self:IsValidEnemy(rt.currentTarget) then
        rt.currentTarget = self:FindBestTarget()
        rt.nextScanAt    = now + 0.18
    end

    local tgt = rt.currentTarget
    if IsValid(tgt) then
        local muzzlePos, _, pivotPos = self:GetMuzzleTransform()
        local aimPos = self:GetEnemyAimPoint(tgt)

        if not self:HasClearShot(pivotPos, aimPos, tgt) then
            rt.currentTarget = nil
            self:SetHasTarget(false)
        else
            self:SetHasTarget(true)
            self:SetLaserHitPos(aimPos)

            local dir = (aimPos - pivotPos):GetNormalized()
            local localTargetAng = self:WorldToLocalAngles(dir:Angle())
            local desiredYaw   = math.NormalizeAngle(localTargetAng.y)
            local desiredPitch = math.Clamp(math.NormalizeAngle(localTargetAng.p), -42, 42)

            local curYaw   = self:GetAimYaw()
            local curPitch = self:GetAimPitch()
            local servoMult = (hpFrac < 0.45) and 0.55 or 1.0
            local turnSpeed = 250 * servoMult * dt

            local newYaw   = math.ApproachAngle(curYaw, desiredYaw, turnSpeed)
            local newPitch = math.ApproachAngle(curPitch, desiredPitch, turnSpeed)
            self:SetAimYaw(newYaw)
            self:SetAimPitch(newPitch)

            local heatSlow = (curHeat > 75) and 1.28 or 1.0
            local angErr = math.abs(math.AngleDifference(newYaw, desiredYaw)) + math.abs(newPitch - desiredPitch)
            if angErr < 9 and now >= (rt.nextShotAt or 0) then
                rt.nextShotAt = now + (self.FireInterval or 0.095) * (ZDF.Siege and ZDF.Siege.Profile(self) and ZDF.Siege.Profile(self).rate or 1) * heatSlow
                local fireMuzzle, fireAng = self:GetMuzzleTransform()
                local shotDir = (aimPos - fireMuzzle):GetNormalized()
                if shotDir:Dot(fireAng:Forward()) > 0.85 then
                    self:FireTurretDirection(fireMuzzle, shotDir, tgt, self:GetTurretOwner())
                end
            end
        end
    else
        self:SetHasTarget(false)
        local sweepYaw = math.sin(now * 0.85 + self:EntIndex()) * 52
        self:SetAimYaw(math.ApproachAngle(self:GetAimYaw(), sweepYaw, 55 * dt))
        self:SetAimPitch(math.ApproachAngle(self:GetAimPitch(), 0, 55 * dt))
    end

    self:NextThink(now + dt)
    return true
end
