include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-14, -56, -4), Vector(14, 56, 92))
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
    local wood = M.WoodPlank or M.SandbagCanvas
    for _, py in ipairs({ -44, 0, 44 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(-2.5, py, 42), angle_zero, Vector(-3.0, -3.2, -42), Vector(3.0, 3.2, 42), wood, Color(165, 130, 92), 36)
    end
    for _, py in ipairs({ -44, 44 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(-8.0, py, 24), Angle(-22, 0, 0), Vector(-2.4, -2.6, -26), Vector(2.4, 2.6, 26), wood, Color(150, 118, 84), 32)
    end
    local planks = {
        { z = 8,  r = 1.2,  c = Color(215, 180, 135) },
        { z = 21, r = -1.5, c = Color(198, 162, 118) },
        { z = 34, r = 0.8,  c = Color(222, 188, 142) },
        { z = 45, r = -1.0, c = Color(205, 170, 125) },
        { z = 70, r = 1.4,  c = Color(212, 176, 130) },
        { z = 81, r = -0.9, c = Color(195, 158, 115) },
    }
    for _, p in ipairs(planks) do
        ZDF.Render.DrawPart(pos, ang, Vector(2.2, 0, p.z), Angle(0, 0, p.r), Vector(-1.8, -51, -5.4), Vector(1.8, 51, 5.4), wood, p.c, 42)
    end
    ZDF.Render.DrawPart(pos, ang, Vector(3.2, -44, 57), angle_zero, Vector(-1.2, -4.5, -10), Vector(1.2, 4.5, 10), M.DarkSteel, Color(155, 165, 178), 20)
    ZDF.Render.DrawPart(pos, ang, Vector(3.2,  44, 57), angle_zero, Vector(-1.2, -4.5, -10), Vector(1.2, 4.5, 10), M.DarkSteel, Color(155, 165, 178), 20)
end
