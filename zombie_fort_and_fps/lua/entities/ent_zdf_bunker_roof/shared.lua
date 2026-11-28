ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Бронеплита Крыши Бункера"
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

function ENT:SetupRoofCollisions()
    local boxes = {
        -- Overhead armored ceiling slab (walkable from above at Z = 102!)
        { Vector(-54, -54, 94), Vector(54, 54, 102) },
        -- 4 slim steel corner columns so players walk freely underneath in all 4 directions!
        { Vector(-54, -54, 0), Vector(-47, -47, 94) },
        { Vector( 47, -54, 0), Vector( 54, -47, 94) },
        { Vector(-54,  47, 0), Vector(-47,  54, 94) },
        { Vector( 47,  47, 0), Vector( 54,  54, 94) },
    }
    ZDF.ApplyColliders(self, boxes, boxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupRoofCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
