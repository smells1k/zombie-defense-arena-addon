ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Деревянная Баррикада с Бойницей"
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

function ENT:SetupWoodCollisions()
    local hullBoxes = { { Vector(-7, -52, 0), Vector(7, 52, 86) } }
    local rayBoxes = {
        { Vector(-7, -52, 0),  Vector(7, 52, 50) },
        { Vector(-7, -52, 64), Vector(7, 52, 86) },
        { Vector(-7, -52, 50), Vector(7, -38, 64) },
        { Vector(-7,  38, 50), Vector(7,  52, 64) },
    }
    ZDF.ApplyColliders(self, hullBoxes, rayBoxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupWoodCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
