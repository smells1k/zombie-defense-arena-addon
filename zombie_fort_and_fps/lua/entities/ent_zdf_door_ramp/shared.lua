ENT.Type                = "anim"
ENT.Base                = "base_gmodentity"
ENT.PrintName           = "Рампа для Двери (Пандус)"
ENT.Author              = "Zombie Defense"
ENT.Category            = "Zombie Fortifications"
ENT.Spawnable           = true
ENT.AdminOnly           = false
ENT.RenderGroup         = RENDERGROUP_OPAQUE
ENT.IsZDFortification   = true

function ENT:SetupDataTables()
    self:NetworkVar("Float",0,"StructHP")
    self:NetworkVar("Float",1,"MaxStructHP")
    self:NetworkVar("Int", 0, "RampVariant") -- 0 = standard (76x68x20), 1 = tall (120x74x42), 2 = compact threshold
end

function ENT:GetRampDims()
    local v = self:GetRampVariant()
    if v == 1 then
        return 120, 74, 42, 18
    elseif v == 2 then
        return 34, 64, 3.2, 6
    end
    return 76, 68, 20, 14
end

function ENT:SetupRampPhysics()
    local v = self:GetRampVariant()
    local len, wid, hgt, lip = self:GetRampDims()
    local hx = len * 0.5
    local hy = wid * 0.5
    local slopeRun = len - lip
    local slopeEnd = hx - lip

    -- Exact 8-vertex convex wedge for server VPhysics
    local wedgeVerts = {
        Vector(-hx,      -hy, 0),
        Vector(-hx,       hy, 0),
        Vector( hx,      -hy, 0),
        Vector( hx,       hy, 0),
        Vector(slopeEnd, -hy, hgt),
        Vector(slopeEnd,  hy, hgt),
        Vector( hx,      -hy, hgt),
        Vector( hx,       hy, hgt),
    }

    -- Tilted sloped deck OBB + top flat docking lip OBB + back support box for PhysCollide:TraceBox!
    -- In Source Engine, Angle(-alpha, 0, 0):Forward() = (cos(alpha), 0, +sin(alpha)) -> climbs from (-hx, z=0) to (slopeEnd, z=hgt)!
    local slopeHyp = math.sqrt(slopeRun * slopeRun + hgt * hgt)
    local alphaDeg = math.deg(math.atan2(hgt, slopeRun))
    local midDeck  = Vector((-hx + slopeEnd) * 0.5, 0, hgt * 0.5)
    local deckThick = math.min(2.6, hgt * 0.6)

    local parts = {
        -- 1. Smoothly walkable sloped deck plate (top face sits flush on the exact wedge slope!)
        {
            mins = Vector(-slopeHyp * 0.5, -hy, -deckThick),
            maxs = Vector( slopeHyp * 0.5,  hy, 0),
            pos  = midDeck,
            ang  = Angle(-alphaDeg, 0, 0),
        },
        -- 2. Top flat docking lip + rear vertical support block (x = slopeEnd .. hx, z = 0 .. hgt)
        {
            mins = Vector(slopeEnd, -hy, 0),
            maxs = Vector(hx,        hy, hgt),
        },
    }

    ZDF.ApplyColliders(self, parts, parts, 10 + v, wedgeVerts)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    local wantKey = 10 + self:GetRampVariant()
    if force or rt.colKey ~= wantKey or not rt.hullColliders or #rt.hullColliders == 0 then
        self:SetupRampPhysics()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
