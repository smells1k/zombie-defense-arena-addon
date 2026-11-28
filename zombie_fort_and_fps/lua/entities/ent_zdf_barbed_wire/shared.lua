ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Спираль Бруно (Колючая Проволока)"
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

function ENT:SetupWireCollisions()
    -- Blocks walking hulls at knee/waist height, while rayBoxes cover ONLY end wooden stakes (100% shoot-through!)
    local hullBoxes = { { Vector(-14, -52, 0), Vector(14, 52, 34) } }
    local rayBoxes = {
        { Vector(-4, -52, 0), Vector(4, -46, 36) },
        { Vector(-4,  46, 0), Vector(4,  52, 36) },
    }
    ZDF.ApplyColliders(self, hullBoxes, rayBoxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupWireCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
