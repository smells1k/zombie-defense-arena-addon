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
        self:SetMaxStructHP(2400)
        self:SetStructHP(2400)
    end
    if self:GetOpenSign() == 0 then
        self:SetOpenSign(-1)
    end

    self:RebuildDoorStructureCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
    self:NextThink(CurTime())
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:ToggleMainDoor(activator)
    if self:GetDoorLocked() then
        self:EmitSound("doors/latchlocked2.wav", 70, 100, 0.9)
        return
    end
    local nextOpen = not self:GetDoorOpen()
    if nextOpen then
        local localPly = IsValid(activator) and self:WorldToLocal(activator:GetPos()) or Vector(10, 0, 0)
        local sign = (localPly.x >= 0) and 1 or -1
        self:SetOpenSign(sign)
        self:SetDoorOpen(true)
        self:EmitSound("doors/door_metal_medium_open1.wav", 72, 98, 0.9)
    else
        self:SetDoorOpen(false)
        self:EmitSound("doors/door_metal_medium_close1.wav", 72, 98, 0.9)
    end
    self:RebuildDoorStructureCollisions()
end

function ENT:ToggleHatch()
    local nextH = not self:GetHatchOpen()
    self:SetHatchOpen(nextH)
    self:RebuildDoorStructureCollisions()
    self:EmitSound(nextH and "doors/vent_open1.wav" or "doors/vent_open3.wav", 70, nextH and 108 or 95, 0.9)
end

function ENT:ToggleLock()
    if self:GetDoorOpen() then
        self:SetDoorOpen(false)
    end
    local nextLock = not self:GetDoorLocked()
    self:SetDoorLocked(nextLock)
    self:RebuildDoorStructureCollisions()
    self:EmitSound(nextLock and "doors/latchlocked2.wav" or "doors/default_move.wav", 70, nextLock and 92 or 112, 0.9)
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end

    local rt = ZDF.GetRT(self)
    local now = CurTime()
    if now - (rt.lastUseAt or -10) <= 0.18 then return end
    rt.lastUseAt = now

    if activator:Crouching() and ZDF.TryRepairFort(self, activator, 350) then
        return
    end

    -- Exact ray-plane intersection on local X=0 (works even if aiming right at the open peephole!)
    local lpos = ZDF.GetAimPlaneLocalHit(activator, self, 135)
    if not lpos then
        local tr = activator:GetEyeTrace()
        lpos = self:WorldToLocal(tr.HitPos)
    end

    -- 1. Right-jamb Lock Control Box (Y = 23..40, Z = 32..62)
    if lpos.y >= 23 and lpos.y <= 40 and lpos.z >= 32 and lpos.z <= 62 then
        self:ToggleLock()
        return
    end

    -- 2. Eye-level Peephole / Firing Hatch inside closed door (Y = -20..20, Z = 48..76)
    if not self:GetDoorOpen() and lpos.y >= -20 and lpos.y <= 20 and lpos.z >= 48 and lpos.z <= 76 then
        self:ToggleHatch()
        return
    end

    -- 3. Otherwise open/close main armored door!
    self:ToggleMainDoor(activator)
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end

function ENT:Think()
    self:EnsureZDFCollisions(false)

    local dt = 0.03
    local sign = (self:GetOpenSign() < 0) and -1 or 1
    local targetYaw = self:GetDoorOpen() and ((sign < 0) and -94 or 94) or 0
    local curYaw = self:GetDoorAngle()
    if math.abs(curYaw - targetYaw) > 0.1 then
        self:SetDoorAngle(math.Approach(curYaw, targetYaw, dt * 250))
    end

    local targetH = self:GetHatchOpen() and 1 or 0
    local curH = self:GetHatchFraction()
    if math.abs(curH - targetH) > 0.005 then
        self:SetHatchFraction(math.Approach(curH, targetH, dt * 4.5))
    end

    self:NextThink(CurTime() + dt)
    return true
end
