include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-72, -52, -4), Vector(44, 52, 92))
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
    for _, lx in ipairs({ -34, 34 }) do
        for _, ly in ipairs({ -42, 42 }) do
            ZDF.Render.DrawPart(pos, ang, Vector(lx, ly, 22), angle_zero, Vector(-4, -4, -22), Vector(4, 4, 22), M.DarkSteel, Color(145, 156, 170), 28)
        end
    end
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 47), angle_zero, Vector(-38, -46, -3), Vector(38, 46, 3), M.ArmorPlate, Color(182, 192, 205), 42)
    ZDF.Render.DrawPart(pos, ang, Vector(-59, 0, 7.5),  angle_zero, Vector(-7, -25, -7.5), Vector(7, 25, 7.5), M.DarkSteel, Color(160, 170, 184), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(-47, 0, 22.5), angle_zero, Vector(-7, -25, -7.5), Vector(7, 25, 7.5), M.DarkSteel, Color(168, 178, 192), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(-39, 0, 37.0), angle_zero, Vector(-5, -25, -7.0), Vector(5, 25, 7.0), M.DarkSteel, Color(175, 185, 198), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(35, 0, 67), angle_zero, Vector(-3, -46, -17), Vector(3, 46, 17), M.ArmorPlate, Color(195, 206, 220), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(35.5, 0, 82.5), angle_zero, Vector(-3.4, -46, -2), Vector(3.4, 46, 2), M.Hazard, Color(235, 195, 70), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(-3, -43, 65), angle_zero, Vector(-35, -3, -15), Vector(35, 3, 15), M.Concrete, Color(185, 190, 198), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(-3,  43, 65), angle_zero, Vector(-35, -3, -15), Vector(35, 3, 15), M.Concrete, Color(185, 190, 198), 36)
end
