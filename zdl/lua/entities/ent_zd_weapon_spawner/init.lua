AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:Initialize()
    self:SetModel("models/props_combine/combine_mine01.mdl")
    self:SetModelScale(0.65, 0)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
    self:SetUseType(SIMPLE_USE)
    self:SetTrigger(true)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(false)
    end

    if self:GetWeaponClass() == "" then
        self:ConfigureSpawner("weapon_smg1", 30, 2, false, 0, false, 0)
    end
end

function ENT:RerollPrice()
    if self:GetWeaponPrice() and self:GetWeaponPrice() > 0 then
        self:SetRolledPrice(self:GetWeaponPrice())
        return self:GetWeaponPrice()
    end
    local price = ZD.RollPriceForClass(self:GetWeaponClass())
    self:SetRolledPrice(price)
    return price
end

function ENT:ConfigureSpawner(weaponClass, respawnDelay, extraMags, touchPickup, padStyle, paidMode, weaponPrice, rerollEachCD)
    weaponClass = (isstring(weaponClass) and string.Trim(weaponClass) ~= "") and string.Trim(weaponClass) or "weapon_smg1"
    local entry = ZD.Catalog.GetEntry(weaponClass)

    self:SetWeaponClass(weaponClass)
    self:SetWeaponTitle((entry and entry.name) or weaponClass)
    self:SetPreviewModel((entry and entry.model) or "models/weapons/w_smg1.mdl")
    self:SetRespawnDelay(math.Clamp(tonumber(respawnDelay) or 30, 1, 600))
    self:SetExtraMags(math.Clamp(math.floor(tonumber(extraMags) or 2), 0, 30))
    self:SetTouchPickup(tobool(touchPickup))
    self:SetPadStyle(math.Clamp(math.floor(tonumber(padStyle) or 0), 0, 1))
    if paidMode ~= nil then
        self:SetPaidMode(tobool(paidMode))
    end
    if weaponPrice ~= nil then
        self:SetWeaponPrice(math.Clamp(math.floor(tonumber(weaponPrice) or 0), 0, 5000))
    end
    if rerollEachCD ~= nil then
        self:SetRerollEachCD(tobool(rerollEachCD))
    end
    -- v1.3: auto-classify + roll a random elevated price inside the category bracket
    local cat = ZD.GetCategoryForClass(weaponClass)
    self:SetCategoryLabel(cat.label)
    if self:GetWeaponPrice() > 0 then
        self:SetRolledPrice(self:GetWeaponPrice())
    else
        self:SetRolledPrice(ZD.RollPriceForClass(weaponClass))
    end
    self:SetIsReady(true)
    self:SetNextRespawnTime(0)

    self:DrawShadow(self:GetPadStyle() == 0)
end

function ENT:ForceReady()
    self:SetIsReady(true)
    self:SetNextRespawnTime(0)
    self:EmitSound("items/suitchargeok1.wav", 65, 100, 0.7)
end

function ENT:TryDispense(ply)
    if not self:GetIsReady() then return false end
    if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return false end

    local now = CurTime()
    if (ply._zdNextSpawnerUse or 0) > now then return false end
    ply._zdNextSpawnerUse = now + 0.35

    local cls = self:GetWeaponClass()
    if cls == "" then return false end

    local paid = self:IsPaidActive()
    local price = self:GetEffectivePrice()

    if paid and price > 0 then
        local cash = ZD.GetPlayerCash(ply)
        if cash < price then
            ply:EmitSound("buttons/button10.wav", 65, 100, 0.8)
            ZD.Notify(ply, string.format("Недостаточно денег! Нужно $%d (у вас $%d)", price, cash), 1)
            return false
        end
        local ok = ZD.Catalog.GiveEntryToPlayer(ply, cls, self:GetExtraMags())
        if not ok then return false end

        ZD.AddPlayerCash(ply, -price)
        ply:EmitSound("buttons/button14.wav", 70, 100, 0.85)
        ZD.Notify(ply, string.format("Куплено: [%s] %s за $%d (КД: %dс)", self:GetCategoryLabelSafe(), self:GetWeaponTitle(), price, math.Round(self:GetRespawnDelay())), 0)
    else
        local ok = ZD.Catalog.GiveEntryToPlayer(ply, cls, self:GetExtraMags())
        if not ok then return false end
    end

    local delay = math.max(1, self:GetRespawnDelay())
    self:SetIsReady(false)
    self:SetNextRespawnTime(now + delay)
    return true
end

function ENT:Use(activator)
    if IsValid(activator) and activator:IsPlayer() then
        if not self:GetIsReady() then
            local rem = math.max(0, self:GetNextRespawnTime() - CurTime())
            activator:EmitSound("buttons/button10.wav", 55, 100, 0.5)
            ZD.Notify(activator, string.format("Спавнер на перезарядке (КД): ещё %.1f сек.", rem), 1)
            return
        end
        self:TryDispense(activator)
    end
end

function ENT:StartTouch(ent)
    if self:IsPaidActive() then return end
    if self:GetTouchPickup() and IsValid(ent) and ent:IsPlayer() then
        self:TryDispense(ent)
    end
end

function ENT:Think()
    if not self:GetIsReady() and CurTime() >= self:GetNextRespawnTime() then
        if self:GetRerollEachCD() and self:GetWeaponPrice() <= 0 then
            self:RerollPrice()
        end
        self:ForceReady()
    end
    self:NextThink(CurTime() + 0.2)
    return true
end
