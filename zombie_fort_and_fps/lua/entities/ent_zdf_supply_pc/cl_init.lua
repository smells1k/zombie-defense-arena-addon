include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-24, -30, -4), Vector(24, 30, 62))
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

    -- 1. Heavy Armored Desk Legs & Tabletop (Z = 0..33)
    for _, ly in ipairs({ -20, 20 }) do
        for _, lx in ipairs({ -11, 11 }) do
            ZDF.Render.DrawPart(pos, ang, Vector(lx, ly, 16), angle_zero,
                Vector(-1.8, -1.8, -16), Vector(1.8, 1.8, 16), M.DarkSteel, Color(165, 175, 188), 24)
        end
    end
    -- Under-desk Olive Ammo Stockpile Box
    ZDF.Render.DrawPart(pos, ang, Vector(-1, -4, 9), angle_zero,
        Vector(-9, -12, -8), Vector(9, 12, 8), M.OliveAmmo, Color(225, 232, 220), 24)

    -- Tabletop Slab + Hazard Front Trim
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 32), angle_zero,
        Vector(-14, -23.5, -1.8), Vector(14, 23.5, 1.8), M.ArmorPlate, Color(205, 214, 226), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(14.1, 0, 32), angle_zero,
        Vector(-0.5, -23.5, -1.6), Vector(0.5, 23.5, 1.6), M.HazardTrim, Color(245, 245, 245), 20)

    -- 2. Ruggedized Military Supply PC Monitor (Y = -6, Z = 34..52)
    ZDF.Render.DrawPart(pos, ang, Vector(-4, -5, 35.5), angle_zero,
        Vector(-3.5, -5.5, -1.8), Vector(3.5, 5.5, 1.8), M.DarkSteel, Color(155, 165, 178), 20)
    ZDF.Render.DrawPart(pos, ang, Vector(-2, -5, 44.5), Angle(-8, 0, 0),
        Vector(-2.8, -11.5, -8.0), Vector(2.8, 11.5, 8.0), M.DarkSteel, Color(175, 185, 198), 24)

    -- Glowing Emerald Shop Screen + UI Bars
    ZDF.Render.DrawSolidPart(pos, ang, Vector(0.7, -5, 44.5), Angle(-8, 0, 0),
        Vector(-0.4, -9.8, -6.4), Vector(0.4, 9.8, 6.4), Color(16, 58, 38))
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1.0, -5, 48.2), Angle(-8, 0, 0),
        Vector(-0.3, -8.4, -1.0), Vector(0.3, 8.4, 1.0), Color(85, 245, 145))
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1.0, -7, 44.5), Angle(-8, 0, 0),
        Vector(-0.3, -6.4, -0.8), Vector(0.3, 6.4, 0.8), Color(75, 215, 130))
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1.0, -6, 41.2), Angle(-8, 0, 0),
        Vector(-0.3, -7.4, -0.8), Vector(0.3, 7.4, 0.8), Color(245, 205, 75))

    -- Keyboard Pad
    ZDF.Render.DrawPart(pos, ang, Vector(7.5, -5, 34.3), Angle(5, 0, 0),
        Vector(-3.6, -8.5, -0.6), Vector(3.6, 8.5, 0.6), M.DarkSteel, Color(130, 140, 152), 16)

    -- 3. Red Emergency Medkit Case with White Cross on right side of desk (Y = +14)
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1, 14.5, 37.2), Angle(0, -14, 0),
        Vector(-5.2, -5.8, -3.4), Vector(5.2, 5.8, 3.4), Color(196, 48, 48))
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1, 14.5, 40.7), Angle(0, -14, 0),
        Vector(-3.0, -0.9, -0.3), Vector(3.0, 0.9, 0.3), Color(248, 248, 248))
    ZDF.Render.DrawSolidPart(pos, ang, Vector(1, 14.5, 40.7), Angle(0, -14, 0),
        Vector(-0.9, -3.0, -0.3), Vector(0.9, 3.0, 0.3), Color(248, 248, 248))
end

function ENT:DrawTranslucent()
    local pos, ang = self:GetPos(), self:GetAngles()
    if LocalPlayer():GetPos():DistToSqr(pos) > (1200 * 1200) then return end
    local pulse = 185 + math.sin(CurTime() * 4.0) * 60
    ZDF.Render.DrawLED(pos, ang, Vector(2.4, -5, 44.5), Color(75, 245, 145, pulse), 18)
end
