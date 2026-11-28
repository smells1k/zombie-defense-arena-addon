include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-66, -66, -4), Vector(66, 66, 12))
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

    -- Walkable non-slip steel treadplate top + bunker concrete ceiling underside (124 x 124 x 8)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 5.5), angle_zero,
        Vector(-60, -60, -2.5), Vector(60, 60, 2.5), M.RibbedMetal, Color(210, 218, 228), 40)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 1.8), angle_zero,
        Vector(-59, -59, -1.8), Vector(59, 59, 1.8), M.BunkerWall, Color(195, 202, 212), 48)

    -- Perimeter Dark-Steel Edge Frame & Underside Cross-Girders
    ZDF.Render.DrawPart(pos, ang, Vector( 60.5, 0, 4), angle_zero, Vector(-1.5, -62, -4), Vector(1.5, 62, 4), M.DarkSteel, Color(170, 180, 194), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(-60.5, 0, 4), angle_zero, Vector(-1.5, -62, -4), Vector(1.5, 62, 4), M.DarkSteel, Color(170, 180, 194), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(0,  60.5, 4), angle_zero, Vector(-59, -1.5, -4), Vector(59, 1.5, 4), M.DarkSteel, Color(170, 180, 194), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(0, -60.5, 4), angle_zero, Vector(-59, -1.5, -4), Vector(59, 1.5, 4), M.DarkSteel, Color(170, 180, 194), 32)
end
