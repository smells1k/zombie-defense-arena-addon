ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Станция Зарядки Брони (HEV)"
ENT.Author            = "Zombie Defense"
ENT.Category          = "Zombie Fortifications"
ENT.Spawnable         = true
ENT.AdminOnly         = false
ENT.RenderGroup       = RENDERGROUP_OPAQUE
ENT.IsZDFortification = true

function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "StructHP")
    self:NetworkVar("Float", 1, "MaxStructHP")
    self:NetworkVar("Int",   0, "ChargesLeft")
    self:NetworkVar("Int",   1, "MaxCharges")
end

function ENT:SetupArmorCollisions()
    local boxes = { { Vector(-14, -22, 0), Vector(14, 22, 62) } }
    ZDF.ApplyColliders(self, boxes, boxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupArmorCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
