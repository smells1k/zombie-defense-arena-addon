include("shared.lua")
local matGlow = Material("sprites/light_glow02_add")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-20, -20, -2), Vector(20, 20, 72))
end

function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 5),  angle_zero, Vector(-13, -13, -5), Vector(13, 13, 5), M.DarkSteel, Color(135, 145, 158), 24)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 30), angle_zero, Vector(-2.5, -2.5, -22), Vector(2.5, 2.5, 22), M.ArmorPlate, Color(170, 182, 196), 24)
    local spin = (self:GetRadarActive() and (not ZDF.Siege or ZDF.Siege.Powered(self))) and ((CurTime() * 110 + self:EntIndex() * 31) % 360) or 0
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 56), Angle(-16, spin, 0), Vector(-2.2, -14, -7), Vector(2.2, 14, 7), M.ArmorPlate, Color(195, 215, 232), 24)
end

function ENT:DrawTranslucent()
    if not (self:GetRadarActive() and (not ZDF.Siege or ZDF.Siege.Powered(self))) then return end
    render.SetMaterial(matGlow)
    render.DrawSprite(self:LocalToWorld(Vector(0, 0, 64)), 24, 24, Color(85, 245, 195, 210))
end
