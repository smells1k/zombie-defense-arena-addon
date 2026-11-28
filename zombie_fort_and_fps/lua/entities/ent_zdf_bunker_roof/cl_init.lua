include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-58, -58, -2), Vector(58, 58, 108))
end

function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats
    -- Overhead reinforced concrete + steel roof slab
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 98), angle_zero, Vector(-54, -54, -4), Vector(54, 54, 4), M.Concrete, Color(182, 188, 196), 46)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 102.3), angle_zero, Vector(-52, -52, -0.5), Vector(52, 52, 0.5), M.ArmorPlate, Color(165, 176, 190), 42)
    -- 4 corner I-columns
    for _, cx in ipairs({ -50.5, 50.5 }) do
        for _, cy in ipairs({ -50.5, 50.5 }) do
            ZDF.Render.DrawPart(pos, ang, Vector(cx, cy, 47), angle_zero, Vector(-3.5, -3.5, -47), Vector(3.5, 3.5, 47), M.DarkSteel, Color(142, 152, 166), 34)
        end
    end
end
