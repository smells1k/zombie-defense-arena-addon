include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-68, -90, -4), Vector(68, 90, 114))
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

    -- 1. Left & Right Heavy Gunmetal Steel I-Beam Jambs (Y = -35..-29 and +29..+35, Z = 0..102)
    ZDF.Render.DrawPart(pos, ang, Vector(0, -32, 51), angle_zero,
        Vector(-5.4, -3.2, -51), Vector(5.4, 3.2, 51), M.DarkSteel, Color(195, 205, 218), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(0,  32, 51), angle_zero,
        Vector(-5.4, -3.2, -51), Vector(5.4, 3.2, 51), M.DarkSteel, Color(195, 205, 218), 36)

    -- Overhead Armored Lintel Girder (Z = 94..102) + Caution Hazard Stripe Header
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 98), angle_zero,
        Vector(-6.0, -35.5, -4.2), Vector(6.0, 35.5, 4.2), M.DarkSteel, Color(190, 200, 214), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 94.6), angle_zero,
        Vector(-6.4, -29.5, -1.2), Vector(6.4, 29.5, 1.2), M.HazardTrim, Color(245, 245, 245), 24)

    -- Flush Floor Threshold Plate (visual floor plate so players glide cleanly with zero snag)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 0.5), angle_zero,
        Vector(-6.5, -35.5, -0.5), Vector(6.5, 35.5, 0.5), M.RibbedMetal, Color(200, 208, 218), 28)

    -- Lock Bolt Control Unit on Right Jamb (Y = 32, Z = 46, both sides)
    local locked = self:GetDoorLocked()
    local lockCol = locked and Color(235, 65, 65) or Color(70, 235, 120)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 32, 46), angle_zero,
        Vector(-6.6, -2.9, -6.2), Vector(6.6, 2.9, 6.2), M.DarkSteel, Color(165, 175, 188), 20)
    ZDF.Render.DrawSolidPart(pos, ang, Vector(6.9, 32, 46), angle_zero,
        Vector(-0.4, -1.8, -2.5), Vector(0.4, 1.8, 2.5), lockCol)
    ZDF.Render.DrawSolidPart(pos, ang, Vector(-6.9, 32, 46), angle_zero,
        Vector(-0.4, -1.8, -2.5), Vector(0.4, 1.8, 2.5), lockCol)

    -- 2. Animated 58-Unit Armored Door Leaf + Sliding Peephole Shutter (hinged at Y = -29)
    local hingePos, leafAng = LocalToWorld(Vector(0, -29, 0), Angle(0, self:GetDoorAngle(), 0), pos, ang)
    ZDF.Render.DrawArmoredDoorLeaf(hingePos, leafAng, self:GetHatchFraction(), locked)

    -- 3. Integrated Bunker Side Walls + Sloped Threshold Plates (for ent_zdf_doorway_module: Y = -82..-35 & +35..+82)
    if self.HasIntegratedWalls then
        ZDF.Render.DrawPart(pos, ang, Vector(0, -58.5, 51), angle_zero,
            Vector(-5.2, -23.5, -51), Vector(5.2, 23.5, 51), M.BunkerWall, Color(215, 222, 230), 48)
        ZDF.Render.DrawPart(pos, ang, Vector(0,  58.5, 51), angle_zero,
            Vector(-5.2, -23.5, -51), Vector(5.2, 23.5, 51), M.BunkerWall, Color(215, 222, 230), 48)

        ZDF.Render.DrawPart(pos, ang, Vector(0, -80.5, 51), angle_zero,
            Vector(-5.8, -2.2, -51), Vector(5.8, 2.2, 51), M.DarkSteel, Color(185, 195, 208), 36)
        ZDF.Render.DrawPart(pos, ang, Vector(0,  80.5, 51), angle_zero,
            Vector(-5.8, -2.2, -51), Vector(5.8, 2.2, 51), M.DarkSteel, Color(185, 195, 208), 36)

        ZDF.Render.DrawPart(pos, ang, Vector(0, -58.5, 98), angle_zero,
            Vector(-5.8, -23.5, -4.2), Vector(5.8, 23.5, 4.2), M.DarkSteel, Color(190, 200, 214), 36)
        ZDF.Render.DrawPart(pos, ang, Vector(0,  58.5, 98), angle_zero,
            Vector(-5.8, -23.5, -4.2), Vector(5.8, 23.5, 4.2), M.DarkSteel, Color(190, 200, 214), 36)

        ZDF.Render.DrawPart(pos, ang, Vector(0, -58.5, 3), angle_zero,
            Vector(-5.8, -23.5, -3), Vector(5.8, 23.5, 3), M.DarkSteel, Color(185, 195, 208), 36)
        ZDF.Render.DrawPart(pos, ang, Vector(0,  58.5, 3), angle_zero,
            Vector(-5.8, -23.5, -3), Vector(5.8, 23.5, 3), M.DarkSteel, Color(185, 195, 208), 36)

        -- Integrated front & back sloped steel threshold plates across the 58-unit doorway
        ZDF.Render.DrawPart(pos, ang, Vector( 14, 0, 0.8), Angle( 5, 0, 0),
            Vector(-8, -33, -0.6), Vector(8, 33, 0.6), M.RibbedMetal, Color(205, 214, 224), 24)
        ZDF.Render.DrawPart(pos, ang, Vector(-14, 0, 0.8), Angle(-5, 0, 0),
            Vector(-8, -33, -0.6), Vector(8, 33, 0.6), M.RibbedMetal, Color(205, 214, 224), 24)
        ZDF.Render.DrawPart(pos, ang, Vector( 21.5, 0, 0.4), angle_zero,
            Vector(-1.2, -33, -0.35), Vector(1.2, 33, 0.35), M.HazardTrim, Color(245, 245, 245), 20)
        ZDF.Render.DrawPart(pos, ang, Vector(-21.5, 0, 0.4), angle_zero,
            Vector(-1.2, -33, -0.35), Vector(1.2, 33, 0.35), M.HazardTrim, Color(245, 245, 245), 20)
    end
end

function ENT:DrawTranslucent()
    local pos, ang = self:GetPos(), self:GetAngles()
    local locked = self:GetDoorLocked()
    local ledCol = locked and Color(255, 55, 55, 235) or Color(70, 245, 125, 225)
    ZDF.Render.DrawLED(pos, ang, Vector(7.0, 32, 50), ledCol, 14)
    ZDF.Render.DrawLED(pos, ang, Vector(-7.0, 32, 50), ledCol, 14)
end
