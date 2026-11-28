include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-32, -32, -4), Vector(32, 32, 104))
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
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 48), angle_zero, Vector(-23, -23, -48), Vector(23, 23, 48), M.SandbagCanvas, Color(215, 206, 182), 38)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0,  8), angle_zero, Vector(-26, -26,  -8), Vector(26, 26,  8), M.Concrete, Color(180, 186, 194), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 94), angle_zero, Vector(-26, -26,  -4), Vector(26, 26,  4), M.ArmorPlate, Color(195, 205, 218), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 50), angle_zero, Vector(-25.2, -25.2, -3), Vector(25.2, 25.2, 3), M.Hazard, Color(235, 195, 70), 32)
    for _, cx in ipairs({ -23, 23 }) do
        for _, cy in ipairs({ -23, 23 }) do
            ZDF.Render.DrawPart(pos, ang, Vector(cx, cy, 49), angle_zero, Vector(-3.2, -3.2, -49), Vector(3.2, 3.2, 49), M.DarkSteel, Color(148, 158, 172), 28)
        end
    end
end
