include("shared.lua")
local matGlow = Material("sprites/light_glow02_add")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-36, -36, -2), Vector(36, 36, 18))
end

function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats
    local live = self:GetTrapActive() and self:GetChargesLeft() > 0
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 2.0), angle_zero, Vector(-32, -32, -2.0), Vector(32, 32, 2.0), M.DarkSteel, Color(125, 130, 138), 34)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 3.8), angle_zero, Vector(-10, -10, -1.5), Vector(10, 10, 1.5), M.Hazard, Color(240, 175, 55), 24)
    for _, r in ipairs({ -18, 0, 18 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(r, 0, 3.6), angle_zero, Vector(-2.2, -26, -0.8), Vector(2.2, 26, 0.8), M.ArmorPlate, live and Color(255, 135, 55) or Color(145, 150, 158), 26)
    end
end

function ENT:DrawTranslucent()
    if not self:GetTrapActive() or self:GetChargesLeft() <= 0 then return end
    local p = 0.7 + 0.3 * math.sin(CurTime() * 8 + self:EntIndex())
    render.SetMaterial(matGlow)
    render.DrawSprite(self:LocalToWorld(Vector(0, 0, 6)), 30 * p, 30 * p, Color(255, 130, 40, 210))
end
