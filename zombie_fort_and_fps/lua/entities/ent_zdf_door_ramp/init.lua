AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 0)
end

function ENT:Initialize()
    if self:GetMaxStructHP()<=0 then self:SetMaxStructHP(1800);self:SetStructHP(1800) end
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)

    if self:GetRampVariant() == 0 then
        if self.CompactThresholdRamp then
            self:SetRampVariant(2)
        elseif self.DefaultVariant then
            self:SetRampVariant(self.DefaultVariant)
        end
    end

    self:SetupRampPhysics()
end

function ENT:OnRestore()
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:OnTakeDamage(d) ZDF.HandleStructDamage(self,d) end
