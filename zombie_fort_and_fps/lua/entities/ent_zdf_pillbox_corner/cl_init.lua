include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-24, -60, -2), Vector(24, 60, 104))
end

function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats
    -- Sloped heavy concrete lower wall + upper overhang + side cheeks + inner gun rest shelf
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 25), angle_zero, Vector(-15, -55, -25), Vector(15, 55, 25), M.Concrete, Color(175, 182, 190), 42)
    ZDF.Render.DrawPart(pos, ang, Vector(2, 0, 82), angle_zero, Vector(-16, -55, -16), Vector(16, 55, 16), M.Concrete, Color(182, 188, 196), 42)
    ZDF.Render.DrawPart(pos, ang, Vector(0, -45, 58), angle_zero, Vector(-14, -10, -8), Vector(14, 10, 8), M.ArmorPlate, Color(160, 172, 186), 24)
    ZDF.Render.DrawPart(pos, ang, Vector(0,  45, 58), angle_zero, Vector(-14, -10, -8), Vector(14, 10, 8), M.ArmorPlate, Color(160, 172, 186), 24)
    ZDF.Render.DrawPart(pos, ang, Vector(-6, 0, 49.5), angle_zero, Vector(-12, -36, -1.8), Vector(12, 36, 1.8), M.DarkSteel, Color(145, 155, 168), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(16.5, 0, 68), Angle(14, 0, 0), Vector(-2, -55, -3), Vector(2, 55, 3), M.Hazard, Color(235, 195, 70), 36)
end
