include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-62, -30, -2), Vector(62, 30, 118))
end

function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats
    -- Diagonal steel stringers + 7 armored treads
    for _, sy in ipairs({ -23, 23 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, sy, 48), Angle(-41, 0, 0), Vector(-74, -2.0, -3.5), Vector(74, 2.0, 3.5), M.DarkSteel, Color(145, 155, 170), 40)
        ZDF.Render.DrawPart(pos, ang, Vector(0, sy, 76), Angle(-41, 0, 0), Vector(-72, -1.2, -1.2), Vector(72, 1.2, 1.2), M.Hazard, Color(235, 195, 70), 36)
    end
    for i = 0, 6 do
        local cx = -47 + i * 16
        local cz = (i + 1) * 14 - 2
        ZDF.Render.DrawPart(pos, ang, Vector(cx, 0, cz), angle_zero, Vector(-9, -22, -2.2), Vector(9, 22, 2.2), M.ArmorPlate, Color(180, 190, 204), 28)
    end
end
