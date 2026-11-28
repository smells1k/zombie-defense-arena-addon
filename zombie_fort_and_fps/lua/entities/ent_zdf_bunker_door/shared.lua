ENT.Type                = "anim"
ENT.Base                = "base_gmodentity"
ENT.PrintName           = "Бункерная Дверь (с бойницей)"
ENT.Author              = "Zombie Defense"
ENT.Category            = "Zombie Fortifications"
ENT.Spawnable           = true
ENT.AdminOnly           = false
ENT.RenderGroup         = RENDERGROUP_BOTH
ENT.IsZDFortification   = true
ENT.HasIntegratedWalls  = false

function ENT:SetupDataTables()
    self:NetworkVar("Bool",  0, "DoorOpen")
    self:NetworkVar("Bool",  1, "DoorLocked")
    self:NetworkVar("Bool",  2, "HatchOpen")
    self:NetworkVar("Int",   0, "OpenSign") -- -1 or +1 swing direction
    self:NetworkVar("Float", 0, "DoorAngle")
    self:NetworkVar("Float", 1, "HatchFraction")
    self:NetworkVar("Float", 2, "StructHP")
    self:NetworkVar("Float", 3, "MaxStructHP")
end

function ENT:GetColStateKey()
    local dOpen = self:GetDoorOpen() and 1 or 0
    local hOpen = self:GetHatchOpen() and 1 or 0
    local sgn   = (self:GetOpenSign() >= 0) and 2 or 1
    local walls = self.HasIntegratedWalls and 1000 or 0
    return walls + dOpen * 100 + hOpen * 10 + sgn
end

function ENT:RebuildDoorStructureCollisions()
    local key = self:GetColStateKey()

    -- Structural Steel Frame around a wide 58-unit (Y = -29..+29) x 94-unit (Z = 0..94) clear doorway!
    -- Zero floor sill box at Z=0 so players & zombies walk cleanly without ever snagging toes.
    local frameBoxes = {
        -- Left Steel Jamb (Y = -35 .. -29)
        { Vector(-5.5, -35, 0),  Vector(5.5, -29, 102) },
        -- Right Steel Jamb (Y = 29 .. 35)
        { Vector(-5.5,  29, 0),  Vector(5.5,  35, 102) },
        -- Overhead Armored Lintel Beam (Z = 94 .. 102)
        { Vector(-6.0, -35, 94), Vector(6.0,  35, 102) },
    }

    if self.HasIntegratedWalls then
        -- Left & Right Heavy Reinforced Bunker Side Walls (Y = -82..-35 and +35..+82)
        frameBoxes[#frameBoxes + 1] = { Vector(-5.5, -82, 0),  Vector(5.5, -35, 102) }
        frameBoxes[#frameBoxes + 1] = { Vector(-5.5,  35, 0),  Vector(5.5,  82, 102) }
    end

    local hullBoxes = {}
    local rayBoxes  = {}
    for _, b in ipairs(frameBoxes) do
        hullBoxes[#hullBoxes + 1] = b
        rayBoxes[#rayBoxes + 1]   = b
    end

    if self:GetDoorOpen() then
        -- Door swung ~94 deg around hinge at (0, -29, 0): sits flush along Y = -32..-26.8,
        -- leaving 55.8 units (Y = -26.8 .. +29) completely open for walking through!
        local sgn = (self:GetOpenSign() < 0) and -1 or 1
        local leafBox = (sgn < 0)
            and { Vector(-58, -32.0, 1), Vector(0,  -26.8, 94) }
            or  { Vector(0,   -32.0, 1), Vector(58, -26.8, 94) }
        hullBoxes[#hullBoxes + 1] = leafBox
        rayBoxes[#rayBoxes + 1]   = leafBox
    else
        -- Closed door across Y = -29 .. +29, Z = 0 .. 94:
        -- Hull traces (Players, Zombies, Headcrabs, NextBots) ALWAYS hit the full sealed door!
        local fullClosedDoor = { Vector(-3.2, -29, 0), Vector(3.2, 29, 94) }
        hullBoxes[#hullBoxes + 1] = fullClosedDoor

        if self:GetHatchOpen() then
            -- Ray traces (Bullets, Turret shots, Crosshair): real 24x18 firing window open at Y = -12..+12, Z = 53..71!
            rayBoxes[#rayBoxes + 1] = { Vector(-3.2, -29,  0), Vector(3.2,  29, 53) } -- Bottom armor
            rayBoxes[#rayBoxes + 1] = { Vector(-3.2, -29, 71), Vector(3.2,  29, 94) } -- Top armor
            rayBoxes[#rayBoxes + 1] = { Vector(-3.2, -29, 53), Vector(3.2, -12, 71) } -- Left of peephole
            rayBoxes[#rayBoxes + 1] = { Vector(-3.2,  12, 53), Vector(3.2,  29, 71) } -- Right of peephole
        else
            rayBoxes[#rayBoxes + 1] = fullClosedDoor
        end
    end

    ZDF.ApplyColliders(self, hullBoxes, rayBoxes, key)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    local wantKey = self:GetColStateKey()
    if force or rt.colKey ~= wantKey or not rt.hullColliders or #rt.hullColliders == 0 then
        self:RebuildDoorStructureCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
