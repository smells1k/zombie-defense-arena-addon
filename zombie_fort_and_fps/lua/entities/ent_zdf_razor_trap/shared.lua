ENT.Type              = "anim"
ENT.Base              = "base_gmodentity"
ENT.PrintName         = "Колючая Спираль (Ловушка)"
ENT.Author            = "Zombie Defense"
ENT.Category          = "Zombie Fortifications"
ENT.Spawnable         = true
ENT.AdminOnly         = false
ENT.RenderGroup       = RENDERGROUP_OPAQUE
ENT.IsZDFortification = true
-- Players walk smoothly through razor wire while Physgun/rays hit it AND zombies get slowed + sliced!
ENT.ZDFPassThroughPlayerHull = true

function ENT:SetupDataTables()
    self:NetworkVar("Float", 0, "StructHP")
    self:NetworkVar("Float", 1, "MaxStructHP")
end

function ENT:SetupRazorCollisions()
    local hullBoxes = {
        { Vector(-14, -48, 0), Vector(14, 48, 4) } -- Low ground base frame
    }
    local rayBoxes = {
        { Vector(-15, -48, 0), Vector(15, 48, 28) } -- Full Physgun / Crowbar repair / trace box
    }
    ZDF.ApplyColliders(self, hullBoxes, rayBoxes, 1)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    if force or rt.colKey ~= 1 or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupRazorCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
