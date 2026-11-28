AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local cvMaster     = GetConVar("zns_spawners_master")
local cvAlwaysKnow = GetConVar("zns_always_know_player")

function ENT:SpawnFunction(ply, tr, ClassName)
    if not tr.Hit then return end
    local ent = ents.Create(ClassName)
    if not IsValid(ent) then return end

    ent:SetPos(tr.HitPos + tr.HitNormal * 2)
    ent:SetAngles(Angle(0, ply:EyeAngles().y, 0))
    ent:Spawn()
    ent:Activate()

    -- If player copied a template with Auto-Apply enabled, apply it automatically on spawn!
    if IsValid(ply) and istable(ply._znsAutoTemplate) then
        ent:ApplyConfig(ply._znsAutoTemplate)
        ZNS.Notify(ply, "Применён скопированный шаблон: " .. ZNS.GetPresetDisplayName(ply._znsAutoTemplate.npcSpec), 0)
    end

    undo.Create("ZNSSpawner")
        undo.AddEntity(ent)
        undo.SetPlayer(ply)
    undo.Finish()
    ply:AddCleanup("sents", ent)

    return ent
end

function ENT:ExportConfigTable()
    return {
        enabled        = self:GetSpawnerEnabled(),
        npcSpec        = self:GetNPCSpec(),
        spawnInterval  = self:GetSpawnInterval(),
        activeDuration = self:GetActiveDuration(),
        waveCooldown   = self:GetWaveCooldown(),
        startDelay     = self:GetStartDelay(),
        batchCount     = self:GetBatchCount(),
        maxAlive       = self:GetMaxAlive(),
        spawnRadius    = self:GetSpawnRadius(),
        padVisible     = self:GetPadVisible(),
    }
end

function ENT:Initialize()
    self:SetModel("models/props_combine/combine_mine01.mdl")
    self:SetModelScale(0.9, 0)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON) -- Players & NPCs never snag on the pad, while Physgun/Toolgun/[E] hit cleanly!
    self:SetUseType(SIMPLE_USE)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(false)
        phys:Sleep()
    end

    self.SpawnedNPCs = {}

    if self:GetNPCSpec() == "" then
        self:ApplyConfig({
            enabled        = true,
            npcSpec        = "zombies_mix",
            spawnInterval  = 6,
            activeDuration = 0,   -- 0 = endless spawning while ON
            waveCooldown   = 25,  -- pause between waves if activeDuration > 0
            startDelay     = 2,
            batchCount     = 1,
            maxAlive       = 6,
            spawnRadius    = 65,
            padVisible     = true,
        })
    end
end

hook.Add("PhysgunDrop", "ZNS_FreezeSpawnerOnDrop", function(_, ent)
    if IsValid(ent) and ent.IsZNSSpawner then
        local phys = ent:GetPhysicsObject()
        if IsValid(phys) then
            phys:EnableMotion(false)
            phys:Sleep()
        end
    end
end)

function ENT:ApplyConfig(cfg)
    cfg = cfg or {}
    local spec = string.Trim(tostring(cfg.npcSpec or self:GetNPCSpec() or "zombies_mix"))
    if spec == "" then spec = "zombies_mix" end

    self:SetNPCSpec(spec)
    self:SetSpawnInterval(math.Clamp(tonumber(cfg.spawnInterval) or 6, 0.5, 180))
    self:SetActiveDuration(math.Clamp(tonumber(cfg.activeDuration) or 0, 0, 600))
    self:SetWaveCooldown(math.Clamp(tonumber(cfg.waveCooldown) or 0, 0, 300))
    self:SetStartDelay(math.Clamp(math.floor(tonumber(cfg.startDelay) or 2), 0, 120))
    self:SetBatchCount(math.Clamp(math.floor(tonumber(cfg.batchCount) or 1), 1, 6))
    self:SetMaxAlive(math.Clamp(math.floor(tonumber(cfg.maxAlive) or 6), 1, 40))
    self:SetSpawnRadius(math.Clamp(math.floor(tonumber(cfg.spawnRadius) or 65), 15, 350))
    if cfg.padVisible ~= nil then
        self:SetPadVisible(tobool(cfg.padVisible))
    else
        self:SetPadVisible(true)
    end
    self:DrawShadow(self:GetPadVisible())

    local wantEnabled = (cfg.enabled == nil) and true or tobool(cfg.enabled)
    self:SetSpawnerState(wantEnabled)
end

function ENT:SetSpawnerState(enable)
    local now = CurTime()
    self:SetSpawnerEnabled(enable)
    if not enable then
        self:SetWavePhase(0)
        self:SetPhaseEndTime(0)
        self:SetNextSpawnAt(0)
        return
    end

    local sDelay = self:GetStartDelay()
    if sDelay > 0 then
        self:SetWavePhase(1)
        self:SetPhaseEndTime(now + sDelay)
        self:SetNextSpawnAt(now + sDelay)
    else
        self:StartActiveWave(now)
    end
end

function ENT:StartActiveWave(now)
    self:SetWavePhase(2)
    local dur = self:GetActiveDuration()
    if dur > 0 then
        self:SetPhaseEndTime(now + dur)
    else
        self:SetPhaseEndTime(0)
    end
    self:SetNextSpawnAt(now + 0.25)
end

function ENT:CleanDeadRefs()
    local alive = {}
    for _, npc in ipairs(self.SpawnedNPCs or {}) do
        if IsValid(npc) and npc:Health() > 0 then
            alive[#alive + 1] = npc
        end
    end
    self.SpawnedNPCs = alive
    self:SetAliveCount(#alive)
    return #alive
end

function ENT:PickClassAndWeapon()
    local spec = string.Trim(self:GetNPCSpec() or "zombies_mix")
    local preset = ZNS.PresetById[spec]
    if preset then
        local cls = preset.classes[math.random(#preset.classes)]
        local wep = (#preset.weapons > 0) and preset.weapons[math.random(#preset.weapons)] or nil
        return cls, wep
    end

    -- Support comma-separated custom NPC classes too!
    local parts = {}
    for token in string.gmatch(spec, "[^,%s;]+") do
        parts[#parts + 1] = token
    end
    local chosen = (#parts > 0) and parts[math.random(#parts)] or "npc_zombie"

    -- Check list.Get("NPC") for default weapons of installed custom NPCs!
    local npcTbl = list.Get("NPC") and list.Get("NPC")[chosen]
    if npcTbl then
        local actualClass = npcTbl.Class or chosen
        local wep = nil
        if istable(npcTbl.Weapons) and #npcTbl.Weapons > 0 then
            wep = npcTbl.Weapons[math.random(#npcTbl.Weapons)]
        end
        return actualClass, wep, npcTbl
    end

    if chosen == "npc_combine_s" then
        return chosen, "weapon_smg1"
    elseif chosen == "npc_metropolice" then
        return chosen, "weapon_pistol"
    end
    return chosen, nil
end

function ENT:FindSafeSpawnPos()
    local base = self:GetPos()
    local rad = self:GetSpawnRadius()

    for attempt = 1, 10 do
        local dist = (attempt == 1 and rad <= 25) and 0 or math.Rand(18, math.max(24, rad))
        local yaw = math.Rand(0, 360)
        local offset = Angle(0, yaw, 0):Forward() * dist
        local testTop = base + offset + Vector(0, 0, 48)

        local downTr = util.TraceLine({
            start  = testTop,
            endpos = base + offset - Vector(0, 0, 96),
            filter = self,
            mask   = MASK_NPCSOLID_BRUSHONLY
        })
        local floorPos = (downTr.Hit and downTr.HitPos or base) + Vector(0, 0, 4)

        local hullTr = util.TraceHull({
            start  = floorPos,
            endpos = floorPos + Vector(0, 0, 2),
            mins   = Vector(-17, -17, 0),
            maxs   = Vector( 17,  17, 74),
            filter = self,
            mask   = MASK_NPCSOLID
        })
        if not hullTr.Hit then
            return floorPos
        end
    end

    return base + Vector(0, 0, 8)
end

function ENT:SpawnSingleNPC()
    if not ZNS.AI.CanSpawnMoreGlobal() then return false end
    if self:CleanDeadRefs() >= self:GetMaxAlive() then return false end

    local cls, wepClass, npcTable = self:PickClassAndWeapon()
    local npc = ents.Create(cls)
    if not IsValid(npc) then return false end

    local spawnPos = self:FindSafeSpawnPos()
    npc:SetPos(spawnPos)
    npc:SetAngles(Angle(0, math.random(0, 359), 0))

    if npcTable then
        if npcTable.Model then npc:SetModel(npcTable.Model) end
        if npcTable.Skin then npc:SetSkin(npcTable.Skin) end
        if npcTable.SpawnFlags then npc:SetKeyValue("spawnflags", tostring(npcTable.SpawnFlags)) end
        if istable(npcTable.KeyValues) then
            for k, v in pairs(npcTable.KeyValues) do
                npc:SetKeyValue(tostring(k), tostring(v))
            end
        end
    end

    if wepClass and wepClass ~= "" then
        npc:SetKeyValue("additionalequipment", wepClass)
    end

    npc:Spawn()
    npc:Activate()

    if wepClass and wepClass ~= "" and npc.Give and not IsValid(npc:GetActiveWeapon()) then
        pcall(function() npc:Give(wepClass) end)
    end

    if npc.CapabilitiesAdd then
        npc:CapabilitiesAdd(CAP_MOVE_GROUND)
        npc:CapabilitiesAdd(CAP_OPEN_DOORS)
    end

    npc._znsSpawned = true
    npc._znsSpawner = self
    table.insert(self.SpawnedNPCs, npc)
    self:SetAliveCount(#self.SpawnedNPCs)

    -- Subtle spawn sound + effect
    self:EmitSound("beams/beamstart5.wav", 66, math.random(96, 108), 0.55)

    -- If "Always Know Where I Am" toggle is ON, immediately lock onto nearest player!
    if cvAlwaysKnow and cvAlwaysKnow:GetBool() then
        for _, ply in ipairs(player.GetAll()) do
            if IsValid(ply) and ply:Alive() and not ply:IsFlagSet(FL_NOTARGET) then
                if npc.SetEnemy then npc:SetEnemy(ply) end
                if npc.UpdateEnemyMemory then npc:UpdateEnemyMemory(ply, ply:GetPos()) end
                if npc:IsNextBot() then npc.Enemy = ply end
                if npc.SetLastPosition and npc.SetSchedule then
                    npc:SetLastPosition(ply:GetPos())
                    npc:SetSchedule(SCHED_FORCED_GO_RUN)
                end
                break
            end
        end
    end

    return true
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end
    if not ZNS.CanManage(activator) then
        ZNS.Notify(activator, "Настройка спавнера доступна администратору!", 1)
        return
    end

    -- Crouch + [E]: Open full Per-Spawner Configuration UI!
    if activator:Crouching() then
        net.Start("ZNS_OpenSpawnerConfig")
            net.WriteEntity(self)
        net.Send(activator)
        return
    end

    -- Normal [E]: Instant ON / OFF toggle right on the spawner!
    local nextState = not self:GetSpawnerEnabled()
    self:SetSpawnerState(nextState)
    self:EmitSound(nextState and "buttons/button14.wav" or "buttons/button10.wav", 70, 100, 0.85)
    ZNS.Notify(activator, nextState
        and ("Спавнер ВКЛЮЧЁН (" .. ZNS.GetPresetDisplayName(self:GetNPCSpec()) .. ")")
        or  "Спавнер ВЫКЛЮЧЕН! (Присесть + E — настройки)", 0)
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    if self:GetSpawnerEnabled() then
        self:SetSpawnerState(true)
    end
    self:NextThink(CurTime())
end

function ENT:Think()
    local now = CurTime()
    self:CleanDeadRefs()

    if not self:GetSpawnerEnabled() or (cvMaster and not cvMaster:GetBool()) then
        self:NextThink(now + 0.4)
        return true
    end

    -- Save/Load CurTime jump recovery: if saved at higher CurTime(), reset phase timers cleanly!
    local maxReasonableFuture = now + math.max(self:GetSpawnInterval(), self:GetActiveDuration(), self:GetWaveCooldown(), self:GetStartDelay()) + 5
    if self:GetNextSpawnAt() > maxReasonableFuture or self:GetPhaseEndTime() > maxReasonableFuture then
        self:SetSpawnerState(true)
    end

    local phase = self:GetWavePhase()
    if phase == 0 then
        self:SetSpawnerState(true)
        phase = self:GetWavePhase()
    end

    -- Phase 1: Initial Start Delay countdown
    if phase == 1 then
        if now >= self:GetPhaseEndTime() then
            self:StartActiveWave(now)
        end
        self:NextThink(now + 0.2)
        return true
    end

    -- Phase 3: Cooldown Pause between waves
    if phase == 3 then
        if now >= self:GetPhaseEndTime() then
            self:StartActiveWave(now)
        end
        self:NextThink(now + 0.25)
        return true
    end

    -- Phase 2: Active Spawning!
    if phase == 2 then
        local dur = self:GetActiveDuration()
        if dur > 0 and self:GetPhaseEndTime() > 0 and now >= self:GetPhaseEndTime() then
            -- Active wave duration just finished!
            local cd = self:GetWaveCooldown()
            if cd > 0 then
                self:SetWavePhase(3)
                self:SetPhaseEndTime(now + cd)
                self:SetNextSpawnAt(now + cd)
            else
                -- Single finite wave -> auto-switch OFF when timer finishes!
                self:SetSpawnerState(false)
            end
            self:NextThink(now + 0.25)
            return true
        end

        if now >= self:GetNextSpawnAt() then
            self:SetNextSpawnAt(now + math.max(0.5, self:GetSpawnInterval()))
            local batch = self:GetBatchCount()
            for i = 1, batch do
                self:SpawnSingleNPC()
            end
        end
    end

    self:NextThink(now + 0.2)
    return true
end

function ENT:OnRemove()
    -- Leaving existing NPCs or cleaning? Keep alive NPCs unless cleared via button so accidental undo doesn't nuke a wave, or clean safely.
end
