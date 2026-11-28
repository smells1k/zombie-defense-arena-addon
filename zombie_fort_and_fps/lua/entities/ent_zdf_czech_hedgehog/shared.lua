ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Стальной Ёж с Шипами"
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

function ENT:SetupHedgehogCollisions()
    local hullBoxes = { { Vector(-28, -28, 0), Vector(28, 28, 52) } }
    local rayBoxes  = { { Vector(-8, -8, 16), Vector(8, 8, 34) } }
    ZDF.ApplyColliders(self, hullBoxes, rayBoxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupHedgehogCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
