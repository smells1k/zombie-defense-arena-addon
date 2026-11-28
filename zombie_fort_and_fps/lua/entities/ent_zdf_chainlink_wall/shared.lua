ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Сетчатая Стена (Простреливаемая)"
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

function ENT:SetupFenceCollisions()
    local hullBoxes = { { Vector(-5, -54, 0), Vector(5, 54, 96) } }
    local rayBoxes = {
        { Vector(-5, -54, 0),  Vector(5, -48, 96) },
        { Vector(-5,  48, 0),  Vector(5,  54, 96) },
        { Vector(-5, -48, 0),  Vector(5,  48, 12) },
        { Vector(-5, -48, 90), Vector(5,  48, 96) },
    }
    ZDF.ApplyColliders(self, hullBoxes, rayBoxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupFenceCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
