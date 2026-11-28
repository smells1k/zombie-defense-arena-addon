AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 0)
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)
    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(2200)
        self:SetStructHP(2200)
        self:SetRadarActive(true)
    end
    self:SetupRadarCollisions()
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
    if activator:Crouching() and ZDF.Repair then
        ZDF.Repair.StartQualityRepair(activator, self)
        return
    end
    self:SetRadarActive(not self:GetRadarActive())
    self:EmitSound(self:GetRadarActive() and "buttons/blip1.wav" or "buttons/button10.wav", 68, 100, 0.85)
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
