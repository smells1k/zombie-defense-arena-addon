ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Снайперский Помост / Вышка"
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

function ENT:SetupTowerCollisions()
    local boxes = {
        { Vector(-38, -46, 44), Vector(38, 46, 50) },
        { Vector(-38, -46, 0),  Vector(-30, -38, 44) },
        { Vector( 30, -46, 0),  Vector( 38, -38, 44) },
        { Vector(-38,  38, 0),  Vector(-30,  46, 44) },
        { Vector( 30,  38, 0),  Vector( 38,  46, 44) },
        { Vector(-66, -26, 0),  Vector(-52, 26, 15) },
        { Vector(-54, -26, 15), Vector(-40, 26, 30) },
        { Vector(-44, -26, 30), Vector(-34, 26, 44) },
        { Vector( 32, -46, 50), Vector( 38,  46, 84) },
        { Vector(-38, -46, 50), Vector( 32, -40, 80) },
        { Vector(-38,  40, 50), Vector( 32,  46, 80) },
    }
    ZDF.ApplyColliders(self, boxes, boxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupTowerCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
