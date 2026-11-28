ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Тяжёлый ДОТ с Амбразурой"
ENT.Author            = "Zombie Defense"
ENT.Category          = "Zombie Fortifications"
ENT.Spawnable         = true
ENT.AdminOnly         = false
ENT.RenderGroup       = RENDERGROUP_OPAQUE
ENT.IsZDFortification = true

function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "StructHP")
    self:NetworkVar("Float", 1, "MaxStructHP")
end

function ENT:SetupPillboxCollisions()
    local hullBoxes = {
        { Vector(-16, -56, 0), Vector(16, 56, 98) }
    }
    -- Wide armored horizontal machinegun embrasure at Z = 50..66!
    local rayBoxes = {
        { Vector(-16, -56, 0),  Vector(16, 56, 50) },
        { Vector(-16, -56, 66), Vector(16, 56, 98) },
        { Vector(-16, -56, 50), Vector(16, -34, 66) },
        { Vector(-16,  34, 50), Vector(16,  56, 66) },
    }
    ZDF.ApplyColliders(self, hullBoxes, rayBoxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupPillboxCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
