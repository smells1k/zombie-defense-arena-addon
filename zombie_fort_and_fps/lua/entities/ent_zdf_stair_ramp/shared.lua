ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Штурмовая Лестница на Крышу"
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

function ENT:SetupStairCollisions()
    -- 7 smooth 14-unit steps (Source stepsize = 18u, so players sprint up effortlessly without jumping!)
    local boxes = {}
    for i = 0, 6 do
        local x0 = -56 + i * 16
        local zTop = (i + 1) * 14
        boxes[#boxes + 1] = { Vector(x0, -24, math.max(0, zTop - 16)), Vector(x0 + 18, 24, zTop) }
    end
    ZDF.ApplyColliders(self, boxes, boxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupStairCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
