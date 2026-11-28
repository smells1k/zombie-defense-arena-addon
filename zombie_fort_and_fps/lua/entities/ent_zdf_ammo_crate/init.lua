AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 180)
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)

    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(900)
        self:SetStructHP(900)
        self:SetMaxCharges(6)
        self:SetChargesLeft(6)
    end
    self:SetupAmmoCrateCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end

    local rt = ZDF.GetRT(self)
    local now = CurTime()
    if now - (rt.lastUseAt or -10) <= 0.30 then return end
    rt.lastUseAt = now

    if activator:Crouching() and ZDF.TryRepairFort(self, activator, 300) then
        return
    end

    local left = self:GetChargesLeft()
    if left <= 0 then
        self:EmitSound("buttons/button10.wav", 68, 95, 0.85)
        activator:ChatPrint("[Ящик Припасов] Ящик пуст! Купите новый «Полевой Ящик Боеприпасов» ($480) в Компьютере Снабжения.")
        return
    end

    local wep = activator:GetActiveWeapon()
    if IsValid(wep) and wep:GetPrimaryAmmoType() >= 0 then
        local clip = math.max(12, wep:GetMaxClip1() > 0 and wep:GetMaxClip1() or 30)
        activator:GiveAmmo(clip * 3, wep:GetPrimaryAmmoType(), false)
    else
        activator:GiveAmmo(90, "SMG1", false)
        activator:GiveAmmo(36, "Pistol", false)
        activator:GiveAmmo(18, "Buckshot", false)
    end
    activator:SetArmor(math.min(activator.GetMaxArmor and activator:GetMaxArmor() or 100, activator:Armor() + 15))

    self:SetChargesLeft(left - 1)
    self:EmitSound("items/ammo_pickup.wav", 74, 100, 0.95)
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
