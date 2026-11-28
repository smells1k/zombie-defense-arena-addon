include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-20, -52, -4), Vector(20, 52, 34))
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

    -- Heavy Hazard Anchor Rail Base
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 2.0), angle_zero,
        Vector(-13, -48, -2.0), Vector(13, 48, 2.0), M.HazardTrim, Color(240, 240, 240), 24)

    -- X-Stakes on Left, Center & Right
    for _, sy in ipairs({ -44, 0, 44 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, sy, 14), Angle(32, 0, 0),
            Vector(-1.2, -1.2, -16), Vector(1.2, 1.2, 16), M.DarkSteel, Color(165, 175, 188), 16)
        ZDF.Render.DrawPart(pos, ang, Vector(0, sy, 14), Angle(-32, 0, 0),
            Vector(-1.2, -1.2, -16), Vector(1.2, 1.2, 16), M.DarkSteel, Color(165, 175, 188), 16)
    end

    -- Concertina Razor Coils & Spiked Spine Bars along Y = -42 .. +42
    for cy = -38, 38, 12.5 do
        for a = 0, 300, 60 do
            local rad = math.rad(a)
            local lx = math.cos(rad) * 10.5
            local lz = 15.0 + math.sin(rad) * 10.5
            ZDF.Render.DrawPart(pos, ang, Vector(lx, cy, lz), Angle(a, 14, 0),
                Vector(-1.8, -3.2, -0.7), Vector(1.8, 3.2, 0.7), M.ArmorPlate, Color(210, 220, 232), 12)
        end
    end
    -- Top & Side Barbed Spine Wires
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 25.5), angle_zero,
        Vector(-0.7, -46, -0.7), Vector(0.7, 46, 0.7), M.DarkSteel, Color(200, 95, 85), 16)
end
