AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:PlayCrateAnim(seqName)
    local seq = self:LookupSequence(seqName)
    if seq and seq >= 0 then
        self:ResetSequence(seq)
        self:SetPlaybackRate(1.0)
        self:SetCycle(0)
    end
end

function ENT:Initialize()
    local mdl = self.InitialChestModel or self.PresetModel or "models/items/ammocrate_smg1.mdl"
    self:SetModel(mdl)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetUseType(SIMPLE_USE)
    self.AutomaticFrameAdvance = true

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:EnableMotion(false)
    end

    self.CustomPoolCSV = self.CustomPoolCSV or ""
    self.ChestItems = {}

    if self:GetLootMode() == "" then
        self:ConfigureChest(mdl, self.PresetLootMode or "tier1", self.PresetCount or 3, self.PresetRespawn or 45, false, "")
    else
        self:RefillChest()
    end
end

function ENT:ConfigureChest(modelPath, lootMode, itemCount, respawnDelay, worldDrop, customCsv)
    if isstring(modelPath) and modelPath ~= "" and util.IsValidModel(modelPath) and self:GetModel() ~= modelPath then
        self:SetModel(modelPath)
        self:PhysicsInit(SOLID_VPHYSICS)
        self:SetMoveType(MOVETYPE_VPHYSICS)
        self:SetSolid(SOLID_VPHYSICS)
        local phys = self:GetPhysicsObject()
        if IsValid(phys) then
            phys:EnableMotion(false)
        end
    end

    self:SetLootMode((isstring(lootMode) and lootMode ~= "") and lootMode or "tier1")
    self:SetItemCount(math.Clamp(math.floor(tonumber(itemCount) or 3), 1, 6))
    self:SetRespawnDelay(math.Clamp(tonumber(respawnDelay) or 45, 3, 180))
    self:SetWorldDropMode(tobool(worldDrop))
    self.CustomPoolCSV = tostring(customCsv or "")

    self:RefillChest()
end

function ENT:RefillChest()
    self.ChestItems = ZD.Catalog.GenerateChestLoot(self:GetLootMode(), self:GetItemCount(), self.CustomPoolCSV)
    self:SetIsReady(true)
    self:SetIsOpened(false)
    self:SetNextRespawnTime(0)
    self.AutoCloseAt = nil
    self:PlayCrateAnim("Close")
end

function ENT:BeginCooldown()
    self.ChestItems = {}
    self:SetIsReady(false)
    self:SetIsOpened(false)
    self:SetNextRespawnTime(CurTime() + math.max(3, self:GetRespawnDelay()))
    self.AutoCloseAt = nil
    self:PlayCrateAnim("Close")
    self:EmitSound("items/ammocrate_close.wav", 68, 100, 0.85)
end

function ENT:SendChestContents(ply)
    if not IsValid(ply) then return end
    local listItems = self.ChestItems or {}
    net.Start("ZD_OpenChestUI")
        net.WriteEntity(self)
        net.WriteUInt(math.min(#listItems, 16), 5)
        for i = 1, math.min(#listItems, 16) do
            local it = listItems[i]
            net.WriteString(it.class or "")
            net.WriteString(it.name or it.class or "")
            net.WriteString(it.model or "models/weapons/w_smg1.mdl")
            net.WriteString(it.icon or "")
            net.WriteUInt(math.Clamp(it.tier or 1, 1, 3), 3)
        end
    net.Send(ply)
end

function ENT:DropLootInWorld(activator)
    local items = self.ChestItems or {}
    local origin = self:WorldSpaceCenter() + self:GetUp() * 24 + self:GetForward() * 24

    for idx, it in ipairs(items) do
        local spread = (idx - (#items + 1) * 0.5) * 14
        local spawnPos = origin + self:GetRight() * spread

        if it.kind == "money" then
            -- ДЕНЬГИ не умеют лежать в мире: сразу открывшему/ближайшему игроку
            local target = IsValid(activator) and activator or nil
            if not target then
                for _, p2 in ipairs(player.GetAll()) do
                    if IsValid(p2) and p2:Alive() and p2:GetPos():DistToSqr(origin) < (450 * 450) then target = p2 break end
                end
            end
            if target then ZD.Catalog.GiveEntryToPlayer(target, it.class, 2) end
        elseif it.kind == "cu_med" and WoundSystem and WoundSystem.WorldItems and WoundSystem.WorldItems.SpawnAtPos then
            WoundSystem.WorldItems.SpawnAtPos(spawnPos, Angle(0, math.random(0, 360), 0), it.cuItemId or string.sub(it.class, 8), 100)
        elseif it.kind == "current_ammo" and IsValid(activator) then
            ZD.Catalog.GiveEntryToPlayer(activator, it.class, 2)
        else
            local ent = ents.Create(it.class)
            if IsValid(ent) then
                ent:SetPos(spawnPos)
                ent:SetAngles(Angle(0, math.random(0, 360), 0))
                ent:Spawn()
                local phys = ent:GetPhysicsObject()
                if IsValid(phys) then
                    phys:Wake()
                    phys:SetVelocity(self:GetForward() * 95 + self:GetUp() * 115 + self:GetRight() * (spread * 3))
                end
                -- Auto-clean uncollected dropped loot after 120s so map stays lag-free
                timer.Simple(120, function()
                    if IsValid(ent) and not IsValid(ent:GetOwner()) then
                        ent:Remove()
                    end
                end)
            elseif IsValid(activator) then
                ZD.Catalog.GiveEntryToPlayer(activator, it.class, 2)
            end
        end
    end

    timer.Simple(0.85, function()
        if IsValid(self) and self:GetIsReady() then
            self:BeginCooldown()
        end
    end)
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() or not activator:Alive() then return end

    if not self:GetIsReady() then
        local rem = math.max(0, self:GetNextRespawnTime() - CurTime())
        activator:EmitSound("buttons/button10.wav", 58, 100, 0.6)
        ZD.Notify(activator, string.format("Сундук перезарядится через %.0f сек.", rem), 1)
        return
    end

    if not self:GetIsOpened() then
        self:SetIsOpened(true)
        self.AutoCloseAt = CurTime() + 30
        self:PlayCrateAnim("Open")
        self:EmitSound("items/ammocrate_open.wav", 70, 100, 0.9)

        if self:GetWorldDropMode() then
            self:DropLootInWorld(activator)
            return
        end
    end

    self:SendChestContents(activator)
end

function ENT:Think()
    if not self:GetIsReady() and CurTime() >= self:GetNextRespawnTime() then
        self:RefillChest()
        self:EmitSound("items/suitchargeok1.wav", 66, 98, 0.7)
    elseif self:GetIsReady() and self:GetIsOpened() and self.AutoCloseAt and CurTime() >= self.AutoCloseAt then
        -- If opened and left partially looted for 30s, cycle into cooldown so fresh loot spawns
        self:BeginCooldown()
    end

    self:NextThink(CurTime() + 0.1)
    return true
end

net.Receive("ZD_TakeChestItem", function(_, ply)
    if not IsValid(ply) or not ply:Alive() then return end

    local chest = net.ReadEntity()
    local slotIdx = net.ReadUInt(5)
    local takeAll = net.ReadBool()

    if not IsValid(chest) or not chest.IsZDLootChest or not chest:GetIsReady() then return end
    if ply:GetPos():DistToSqr(chest:GetPos()) > (185 * 185) then return end

    local items = chest.ChestItems or {}
    if #items == 0 then
        chest:BeginCooldown()
        return
    end

    if takeAll then
        for _, it in ipairs(items) do
            ZD.Catalog.GiveEntryToPlayer(ply, it.class, 2)
        end
        chest.ChestItems = {}
        chest:SendChestContents(ply)
        chest:BeginCooldown()
    else
        local picked = items[slotIdx]
        if not picked then return end
        if ZD.Catalog.GiveEntryToPlayer(ply, picked.class, 2) then
            table.remove(items, slotIdx)
            chest.AutoCloseAt = CurTime() + 30
            chest:SendChestContents(ply)
            if #items == 0 then
                chest:BeginCooldown()
            end
        end
    end
end)
