AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local nextRegen = setmetatable({}, { __mode = "k" })

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 180)
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)
    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(2800)
        self:SetStructHP(2800)
        self:SetMaxCharges(8)
        self:SetChargesLeft(8)
    end
    self:SetupArmorCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Use(activator)
    if ZDF.Siege and not ZDF.Siege.Powered(self) then
        if IsValid(activator) then activator:ChatPrint("[Питание] Нужен работающий генератор в радиусе 600.") end
        return
    end

    if not IsValid(activator) or not activator:IsPlayer() or not activator:Alive() then return end
    if activator:Crouching() and ZDF.Repair then
        ZDF.Repair.StartQualityRepair(activator, self)
        return
    end
    if self:GetChargesLeft() <= 0 then
        self:EmitSound("items/suitchargeno1.wav", 68, 100, 0.85)
        activator:ChatPrint("[Станция Брони] Конденсатор разряжен! Пополните через [R] или дождитесь заряда.")
        return
    end
    local maxA = activator:GetMaxArmor() > 0 and activator:GetMaxArmor() or 100
    if activator:Armor() >= maxA then
        activator:ChatPrint("[Станция Брони] Ваша броня уже заряжена на 100%!")
        return
    end
    activator:SetArmor(math.min(maxA, activator:Armor() + 35))
    self:SetChargesLeft(math.max(0, self:GetChargesLeft() - 1))
    self:EmitSound("items/battery_pickup.wav", 74, 100, 0.95)
end

function ENT:Think()
    if ZDF.Siege and not ZDF.Siege.Powered(self) then self:NextThink(CurTime()+2) return true end
    local now = CurTime()
    if (nextRegen[self] or 0) <= now then
        nextRegen[self] = now + 25
        if self:GetChargesLeft() < self:GetMaxCharges() then
            self:SetChargesLeft(self:GetChargesLeft() + 1)
        end
    end
    self:NextThink(now + 2)
    return true
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
