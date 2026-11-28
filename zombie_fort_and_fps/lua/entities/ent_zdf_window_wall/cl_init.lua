include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-48, -64, -4), Vector(48, 64, 116))
end

function ENT:OnRestore()
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Think()
    self:EnsureZDFCollisions(false)
end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats

    -- 1. Solid Reinforced Bunker Breastwork Wall (Z = 0..45, Y = -55..55)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 22.5), angle_zero,
        Vector(-5.0, -55, -22.5), Vector(5.0, 55, 22.5), M.BunkerWall, Color(215, 222, 230), 48)
    -- Bottom Heavy Steel Kickplate + Floor Anchor Flange
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 3), angle_zero,
        Vector(-5.8, -56, -3), Vector(5.8, 56, 3), M.DarkSteel, Color(185, 195, 206), 36)
    -- Wide Armored Gun-Rest Firing Sill (Z = 45)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 45), angle_zero,
        Vector(-8.2, -38, -1.6), Vector(8.2, 38, 1.6), M.DarkSteel, Color(200, 210, 222), 32)

    -- 2. Left & Right Reinforced Bunker Wall Columns (Z = 45..77) + Outer Full-Height Steel Pillars!
    ZDF.Render.DrawPart(pos, ang, Vector(0, -45, 61), angle_zero,
        Vector(-5.0, -10.5, -16), Vector(5.0, 10.5, 16), M.BunkerWall, Color(210, 218, 226), 48)
    ZDF.Render.DrawPart(pos, ang, Vector(0,  45, 61), angle_zero,
        Vector(-5.0, -10.5, -16), Vector(5.0, 10.5, 16), M.BunkerWall, Color(210, 218, 226), 48)

    ZDF.Render.DrawPart(pos, ang, Vector(0, -54.5, 51), angle_zero,
        Vector(-5.8, -2.2, -51), Vector(5.8, 2.2, 51), M.DarkSteel, Color(180, 190, 202), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(0,  54.5, 51), angle_zero,
        Vector(-5.8, -2.2, -51), Vector(5.8, 2.2, 51), M.DarkSteel, Color(180, 190, 202), 36)

    -- Steel Inner Window Jambs (Y = -34 and +34) + Twin Anti-Zombie Gun-Port Bars (Y = -12 and +12)
    ZDF.Render.DrawPart(pos, ang, Vector(0, -34, 61), angle_zero,
        Vector(-5.6, -1.6, -16), Vector(5.6, 1.6, 16), M.DarkSteel, Color(185, 195, 208), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(0,  34, 61), angle_zero,
        Vector(-5.6, -1.6, -16), Vector(5.6, 1.6, 16), M.DarkSteel, Color(185, 195, 208), 28)

    for _, by in ipairs({ -13, 13 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, by, 61), angle_zero,
            Vector(-0.7, -0.7, -15.5), Vector(0.7, 0.7, 15.5), M.DarkSteel, Color(155, 168, 182), 16)
    end

    -- 3. Overhead Armored Lintel Wall (Z = 77..102) + Top Steel Girder + Hazard Stripe Header
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 89.5), angle_zero,
        Vector(-5.0, -55, -12.5), Vector(5.0, 55, 12.5), M.BunkerWall, Color(215, 222, 230), 48)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 99.5), angle_zero,
        Vector(-6.0, -56.5, -2.5), Vector(6.0, 56.5, 2.5), M.DarkSteel, Color(185, 195, 208), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 78.6), angle_zero,
        Vector(-5.6, -36, -1.4), Vector(5.6, 36, 1.4), M.HazardTrim, Color(245, 245, 245), 24)

    -- 4. Hinged Upward-Swinging Ribbed Armored Window Shutter (hinged at X = -5.2, Z = 77)
    local frac = self:GetShutterFrac()
    local shutterPitch = Lerp(frac, 0, -76)
    local hingeWorldPos, hingeWorldAng = LocalToWorld(Vector(-5.2, 0, 77), Angle(shutterPitch, 0, 0), pos, ang)

    ZDF.Render.DrawPart(hingeWorldPos, hingeWorldAng, Vector(-1.2, 0, -16.5), angle_zero,
        Vector(-1.5, -35, -17.0), Vector(1.5, 35, 17.0), M.Shutter, Color(215, 224, 235), 32)
    ZDF.Render.DrawPart(hingeWorldPos, hingeWorldAng, Vector(-1.4, 0, -31.5), angle_zero,
        Vector(-1.8, -34.5, -2.0), Vector(1.8, 34.5, 2.0), M.HazardTrim, Color(245, 245, 245), 22)
    -- Interior & Exterior Grab Handles on shutter
    ZDF.Render.DrawSolidPart(hingeWorldPos, hingeWorldAng, Vector(1.8, 0, -27.5), angle_zero,
        Vector(-1.1, -7.5, -1.0), Vector(1.1, 7.5, 1.0), Color(245, 200, 60))
    ZDF.Render.DrawSolidPart(hingeWorldPos, hingeWorldAng, Vector(-3.8, 0, -27.5), angle_zero,
        Vector(-1.1, -7.5, -1.0), Vector(1.1, 7.5, 1.0), Color(245, 200, 60))

    -- Twin Hydraulic Support Struts when open
    if frac > 0.06 then
        for _, sy in ipairs({ -31, 31 }) do
            ZDF.Render.DrawPart(pos, ang, Vector(-5 - 8 * frac, sy, 64 + 6 * frac), Angle(-38 * frac, 0, 0),
                Vector(-0.9, -0.9, -11), Vector(0.9, 0.9, 11), M.ArmorPlate, Color(225, 232, 242), 18)
        end
    end
end

function ENT:DrawTranslucent()
    local pos, ang = self:GetPos(), self:GetAngles()
    local col = self:GetWindowOpen() and Color(75, 245, 130, 220) or Color(255, 190, 60, 220)
    ZDF.Render.DrawLED(pos, ang, Vector(6.0, 0, 83), col, 12)
    ZDF.Render.DrawLED(pos, ang, Vector(-6.0, 0, 83), col, 12)
end
