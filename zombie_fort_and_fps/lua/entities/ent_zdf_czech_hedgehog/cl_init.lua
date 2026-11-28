include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-36, -36, -4), Vector(36, 36, 58))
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
    local c = Vector(0, 0, 25)
    for _, ba in ipairs({ Angle(38, 0, 0), Angle(38, 120, 0), Angle(38, 240, 0) }) do
        ZDF.Render.DrawPart(pos, ang, c, ba, Vector(-3.2, -3.2, -34), Vector(3.2, 3.2, 34), M.DarkSteel, Color(150, 160, 172), 28)
        ZDF.Render.DrawPart(pos, ang, c, ba, Vector(-3.6, -3.6, 27), Vector(3.6, 3.6, 35), M.Hazard, Color(235, 195, 70), 22)
    end
    ZDF.Render.DrawPart(pos, ang, c, angle_zero, Vector(-6.5, -6.5, -6.5), Vector(6.5, 6.5, 6.5), M.ArmorPlate, Color(185, 195, 210), 24)
end
