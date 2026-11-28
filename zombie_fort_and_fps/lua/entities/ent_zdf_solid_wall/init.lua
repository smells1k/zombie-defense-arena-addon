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
        self:SetMaxStructHP(3400)
        self:SetStructHP(3400)
    end
    self:SetupSolidWallCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Use(activator)
    if IsValid(activator) and activator:IsPlayer() and activator:Crouching() then
        ZDF.TryRepairFort(self, activator, 400)
    end
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
