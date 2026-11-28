ENT.Type                = "anim"
ENT.Base                = "base_gmodentity"
ENT.PrintName           = "Укреплённое Окно (Открывающееся)"
ENT.Author              = "Zombie Defense"
ENT.Category            = "Zombie Fortifications"
ENT.Spawnable           = true
ENT.AdminOnly           = false
ENT.RenderGroup         = RENDERGROUP_BOTH
ENT.IsZDFortification   = true

function ENT:SetupDataTables()
    self:NetworkVar("Bool",  0, "WindowOpen")
    self:NetworkVar("Float", 0, "ShutterFrac")
    self:NetworkVar("Float", 1, "StructHP")
    self:NetworkVar("Float", 2, "MaxStructHP")
end

function ENT:GetColStateKey()
    return self:GetWindowOpen() and 2 or 1
end

function ENT:RebuildWindowCollisions()
    local isOpen = self:GetWindowOpen()
    local key = self:GetColStateKey()

    -- Hull traces (Zombies, Fast Zombies, Headcrabs, NextBots, Players) ALWAYS collide with the full 112x102 wall
    -- so NO NPC can EVER walk or leap through the bunker window!
    local hullBoxes = {
        { Vector(-5.8, -56, 0), Vector(5.8, 56, 102) }
    }

    local rayBoxes
    if isOpen then
        -- Ray traces (Bullets, Turret shots, Crosshair, Physgun): wide 68x32 shooting port open at Y = -34..+34, Z = 45..77!
        rayBoxes = {
            { Vector(-5.8, -56,  0), Vector(5.8,  56,  45) }, -- Bottom armored breastwork + gun sill
            { Vector(-5.8, -56, 77), Vector(5.8,  56, 102) }, -- Overhead armored header
            { Vector(-5.8, -56, 45), Vector(5.8, -34,  77) }, -- Left armored pillar
            { Vector(-5.8,  34, 45), Vector(5.8,  56,  77) }, -- Right armored pillar
        }
    else
        rayBoxes = hullBoxes
    end

    ZDF.ApplyColliders(self, hullBoxes, rayBoxes, key)
end

function ENT:EnsureZDFCollisions(force)
    local rt = ZDF.GetRT(self)
    local wantKey = self:GetColStateKey()
    if force or rt.colKey ~= wantKey or not rt.hullColliders or #rt.hullColliders == 0 then
        self:RebuildWindowCollisions()
    end
end

function ENT:TestCollision(startpos, delta, isbox, extents, mask)
    return ZDF.PerformTestCollision(self, startpos, delta, isbox, extents, mask)
end
