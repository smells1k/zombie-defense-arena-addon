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
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 14), angle_zero, Vector(-12, -20, -14), Vector(12, 20, 14), M.DarkSteel, Color(125, 138, 155), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 44), angle_zero, Vector(-10, -19, -17), Vector(10, 19, 17), M.DarkSteel, Color(165, 185, 205), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(10.4, 0, 56), angle_zero, Vector(-0.8, -18, -2.5), Vector(0.8, 18, 2.5), M.Hazard, Color(235, 195, 70), 24)
    local has = self:GetChargesLeft() > 0
    for _, y in ipairs({ -10, 0, 10 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(10.5, y, 42), angle_zero, Vector(-1.0, -3.0, -9.0), Vector(1.0, 3.0, 9.0), M.ArmorPlate, has and Color(85, 195, 255) or Color(90, 100, 115), 18)
    end
end
