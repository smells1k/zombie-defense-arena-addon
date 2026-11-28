ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Прожектор Базы (Свет)"
ENT.Author            = "Zombie Defense"
ENT.Category          = "Zombie Fortifications"
ENT.Spawnable         = true
ENT.AdminOnly         = false
ENT.RenderGroup       = RENDERGROUP_BOTH
ENT.IsZDFortification = true

function ENT:SetupDataTables()
    self:NetworkVar("Bool",  0, "LightActive")
    self:NetworkVar("Float", 0, "StructHP")
    self:NetworkVar("Float", 1, "MaxStructHP")
    self:NetworkVar("Float", 2, "BeamPitch")
end

function ENT:SetupFloodlightCollisions()
    local boxes = {
        { Vector(-13, -13, 0), Vector(13, 13, 62) }
    }
    ZDF.ApplyColliders(self, boxes, boxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupFloodlightCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
