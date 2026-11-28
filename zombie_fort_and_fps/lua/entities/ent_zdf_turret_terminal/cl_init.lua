include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-24, -26, -4), Vector(24, 26, 76))
end

function ENT:OnRestore()
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats

    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 2.5), angle_zero,
        Vector(-13.5, -18.5, -2.5), Vector(13.5, 18.5, 2.5), M.DarkSteel, Color(180, 190, 202), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(-1, 0, 21), angle_zero,
        Vector(-9, -15, -17), Vector(9, 15, 17), M.ArmorPlate, Color(210, 220, 232), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(8.2, 0, 12), angle_zero,
        Vector(-0.6, -13, -2), Vector(0.6, 13, 2), M.HazardTrim, Color(245, 245, 245), 18)

    ZDF.Render.DrawPart(pos, ang, Vector(4, 0, 38.5), Angle(18, 0, 0),
        Vector(-8, -16, -1.6), Vector(8, 16, 1.6), M.DarkSteel, Color(175, 185, 198), 24)
    ZDF.Render.DrawSolidPart(pos, ang, Vector(6.5, -5.5, 40.0), Angle(18, 0, 0),
        Vector(-3.2, -6.5, -0.4), Vector(3.2, 6.5, 0.4), Color(42, 52, 60))
    ZDF.Render.DrawPart(pos, ang, Vector(6.5, 9.5, 42), angle_zero,
        Vector(-0.8, -0.8, -3), Vector(0.8, 0.8, 3), M.DarkSteel, Color(140, 150, 160), 12)
    ZDF.Render.DrawSolidPart(pos, ang, Vector(6.5, 9.5, 45.2), angle_zero,
        Vector(-1.4, -1.4, -1.0), Vector(1.4, 1.4, 1.0), Color(235, 70, 70))

    ZDF.Render.DrawPart(pos, ang, Vector(-2.5, 0, 48.5), Angle(-16, 0, 0),
        Vector(-3.6, -16, -8.5), Vector(3.6, 16, 8.5), M.DarkSteel, Color(185, 195, 208), 28)
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1.2, 0, 48.8), Angle(-16, 0, 0),
        Vector(-0.4, -13.5, -6.5), Vector(0.4, 13.5, 6.5), Color(22, 78, 66))
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1.45, 0, 48.8), Angle(-16, 0, 0),
        Vector(-0.3, -10.5, -0.4), Vector(0.3, 10.5, 0.4), Color(85, 245, 175))
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1.45, 0, 48.8), Angle(-16, 0, 0),
        Vector(-0.3, -0.4, -4.8), Vector(0.3, 0.4, 4.8), Color(85, 245, 175))

    ZDF.Render.DrawPart(pos, ang, Vector(-5.5, 13.5, 63), angle_zero,
        Vector(-0.6, -0.6, -10), Vector(0.6, 0.6, 10), M.DarkSteel, Color(200, 210, 222), 16)
end

function ENT:DrawTranslucent()
    local pos, ang = self:GetPos(), self:GetAngles()
    ZDF.Render.DrawLED(pos, ang, Vector(-5.5, 13.5, 73.5), Color(85, 225, 255, 235), 14)
end
