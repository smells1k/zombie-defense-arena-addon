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
        self:SetMaxStructHP(2600)
        self:SetStructHP(2600)
        self:SetWindowOpen(true)
        self:SetShutterFrac(1)
    end

    self:RebuildWindowCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
    self:NextThink(CurTime())
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end

    local rt = ZDF.GetRT(self)
    local now = CurTime()
    if now - (rt.lastUseAt or -10) <= 0.20 then return end
    rt.lastUseAt = now

    if activator:Crouching() and ZDF.TryRepairFort(self, activator, 350) then
        return
    end

    local nextOpen = not self:GetWindowOpen()
    self:SetWindowOpen(nextOpen)
    self:RebuildWindowCollisions()
    self:EmitSound(nextOpen and "doors/door_metal_thin_open1.wav" or "doors/door_metal_thin_close2.wav", 72, nextOpen and 104 or 94, 0.9)
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end

function ENT:Think()
    self:EnsureZDFCollisions(false)

    local dt = 0.03
    local target = self:GetWindowOpen() and 1 or 0
    local cur = self:GetShutterFrac()
    if math.abs(cur - target) > 0.005 then
        self:SetShutterFrac(math.Approach(cur, target, dt * 3.8))
    end
    self:NextThink(CurTime() + dt)
    return true
end
