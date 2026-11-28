AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:SpawnFunction(ply, tr, ClassName)
    local ent = ZDF.SpawnFortEntity(ply, tr, ClassName, 0)
    -- Bonus convenience: spawning while crouched places the slab directly at wall ceiling height (+102)!
    if IsValid(ent) and IsValid(ply) and ply:Crouching() then
        ent:SetPos(tr.HitPos + Vector(0, 0, 102))
    end
    return ent
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)

    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(3600)
        self:SetStructHP(3600)
    end
    self:SetupRoofSlabCollisions()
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
