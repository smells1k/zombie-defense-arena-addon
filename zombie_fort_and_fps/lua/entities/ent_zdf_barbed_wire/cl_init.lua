include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-18, -56, -2), Vector(18, 56, 40))
end

function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats
    local wood = M.WoodPlank or M.SandbagCanvas
    -- X-shaped timber stakes + longitudinal razor wire coils
    for _, y in ipairs({ -48, 0, 48 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, y, 17), Angle(28, 0, 0),  Vector(-2.0, -2.0, -20), Vector(2.0, 2.0, 20), wood, Color(165, 130, 90), 24)
        ZDF.Render.DrawPart(pos, ang, Vector(0, y, 17), Angle(-28, 0, 0), Vector(-2.0, -2.0, -20), Vector(2.0, 2.0, 20), wood, Color(165, 130, 90), 24)
    end
    for _, y in ipairs({ -38, -22, -8, 8, 22, 38 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, y, 18), Angle(45, 0, 12),  Vector(-11, -1.0, -11), Vector(11, 1.0, 11), M.ArmorPlate, Color(185, 198, 212), 20)
    end
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 28), angle_zero, Vector(-1.0, -50, -1.0), Vector(1.0, 50, 1.0), M.DarkSteel, Color(175, 185, 198), 28)
end
