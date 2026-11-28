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
        self:SetMaxStructHP(1300)
        self:SetStructHP(1300)
        self:SetLightActive(true)
        self:SetBeamPitch(10)
    end
    self:SetupFloodlightCollisions()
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
    if now - (rt.lastUseAt or -10) <= 0.22 then return end
    rt.lastUseAt = now

    if activator:Crouching() and ZDF.TryRepairFort(self, activator, 300) then
        return
    end

    local nextOn = not self:GetLightActive()
    self:SetLightActive(nextOn)
    self:EmitSound(nextOn and "buttons/lightswitch2.wav" or "buttons/button10.wav", 70, nextOn and 105 or 92, 0.9)
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
