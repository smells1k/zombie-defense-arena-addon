include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-10, -58, -4), Vector(10, 58, 102))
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
    ZDF.Render.DrawPart(pos, ang, Vector(0, -51, 48), angle_zero, Vector(-4.2, -3.2, -48), Vector(4.2, 3.2, 48), M.DarkSteel, Color(155, 165, 178), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(0,  51, 48), angle_zero, Vector(-4.2, -3.2, -48), Vector(4.2, 3.2, 48), M.DarkSteel, Color(155, 165, 178), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(0,   0,  6), angle_zero, Vector(-4.8, -48,  -6), Vector(4.8,  48,  6), M.Concrete,  Color(185, 190, 196), 40)
    ZDF.Render.DrawPart(pos, ang, Vector(0,   0, 93), angle_zero, Vector(-3.4, -48,  -3), Vector(3.4,  48,  3), M.Hazard,    Color(230, 195, 75),  36)
    for _, y in ipairs({ -36, -24, -12, 0, 12, 24, 36 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, y, 51), angle_zero, Vector(-0.7, -0.7, -39), Vector(0.7, 0.7, 39), M.ArmorPlate, Color(180, 192, 206), 24)
    end
    for _, z in ipairs({ 24, 38, 52, 66, 80 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, 0, z), angle_zero, Vector(-0.8, -48, -0.8), Vector(0.8, 48, 0.8), M.ArmorPlate, Color(175, 188, 202), 24)
    end
end
