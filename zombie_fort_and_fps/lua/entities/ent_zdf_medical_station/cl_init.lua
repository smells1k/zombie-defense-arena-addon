include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-18, -26, -2), Vector(18, 26, 68))
end

function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats
    -- Armored pedestal + white medical cabinet + red cross + charge indicator bar
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 14), angle_zero, Vector(-12, -20, -14), Vector(12, 20, 14), M.DarkSteel, Color(145, 155, 168), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 44), angle_zero, Vector(-10, -19, -17), Vector(10, 19, 17), M.ArmorPlate, Color(230, 238, 245), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(10.5, 0, 45), angle_zero, Vector(-0.8, -3.2, -9.5), Vector(0.8, 3.2, 9.5), M.ArmorPlate, Color(225, 50, 58), 16)
    ZDF.Render.DrawPart(pos, ang, Vector(10.5, 0, 45), angle_zero, Vector(-0.8, -9.5, -3.2), Vector(0.8, 9.5, 3.2), M.ArmorPlate, Color(225, 50, 58), 16)
    local has = self:GetChargesLeft() > 0
    ZDF.Render.DrawPart(pos, ang, Vector(10.5, 0, 31), angle_zero, Vector(-0.8, -14, -1.8), Vector(0.8, 14, 1.8), M.ArmorPlate, has and Color(80, 235, 140) or Color(235, 85, 70), 16)
end
