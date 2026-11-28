ENT.Type                = "anim"
ENT.Base                = "base_gmodentity"
ENT.PrintName           = "Авто-Турель МК-1 (Скорострельная)"
ENT.Author              = "Zombie Defense"
ENT.Category            = "Zombie Fortifications"
ENT.Spawnable           = true
ENT.AdminOnly           = false
ENT.RenderGroup         = RENDERGROUP_BOTH
ENT.IsZDFortification   = true
ENT.IsZDFTurret         = true

ENT.IsHeavyTwin         = false
ENT.DefaultMaxAmmo      = 250
ENT.DefaultTurretHP     = 1400
ENT.FireInterval        = 0.095
ENT.BulletDamage        = 14
ENT.MaxRange            = 1550
ENT.ReloadDuration      = 6.5
ENT.HeatPerShot         = 1.25

function ENT:SetupDataTables()
    self:NetworkVar("Bool",   0, "TurretActive")
    self:NetworkVar("Bool",   1, "HasTarget")
    self:NetworkVar("Bool",   2, "Overheated")
    self:NetworkVar("Bool",   3, "IsBroken")
    self:NetworkVar("Float",  0, "AimYaw")
    self:NetworkVar("Float",  1, "AimPitch")
    self:NetworkVar("Float",  2, "LastFireTime")
    self:NetworkVar("Float",  3, "ReloadEndTime")
    self:NetworkVar("Float",  4, "BarrelHeat")
    self:NetworkVar("Float",  5, "StructHP")
    self:NetworkVar("Float",  6, "MaxStructHP")
    self:NetworkVar("Int",    0, "AmmoCount")
    self:NetworkVar("Int",    1, "MaxAmmoCount")
    self:NetworkVar("Int",    2, "KillCount")
    self:NetworkVar("Int",    3, "TargetMode")
    self:NetworkVar("Entity", 0, "TurretOwner")
    self:NetworkVar("Entity", 1, "Controller")
    self:NetworkVar("Vector", 0, "LaserHitPos")
end

function ENT:SetupTurretCollisions()
    local boxes = {
        { Vector(-18, -18, 0), Vector(18, 18, 48) }
    }
    ZDF.ApplyColliders(self, boxes, boxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupTurretCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
