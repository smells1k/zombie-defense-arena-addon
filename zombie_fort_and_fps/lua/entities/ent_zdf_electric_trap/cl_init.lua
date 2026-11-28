include("shared.lua")

local matGlow = Material("sprites/light_glow02_add")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-38, -38, -2), Vector(38, 38, 18))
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
    local live = self:GetTrapActive() and self:GetChargesLeft() > 0
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 1.8), angle_zero, Vector(-34, -34, -1.8), Vector(34, 34, 1.8), M.DarkSteel, Color(130, 142, 158), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(0, -32, 2.5), angle_zero, Vector(-34, -2, -1.2), Vector(34, 2, 1.2), M.Hazard, Color(230, 195, 70), 32)
    ZDF.Render.DrawPart(pos, ang, Vector(0,  32, 2.5), angle_zero, Vector(-34, -2, -1.2), Vector(34, 2, 1.2), M.Hazard, Color(230, 195, 70), 32)
    local electrodeCol = live and Color(120, 215, 255) or Color(155, 165, 175)
    for _, x in ipairs({ -22, -11, 0, 11, 22 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(x, 0, 3.6), angle_zero, Vector(-1.8, -28, -0.8), Vector(1.8, 28, 0.8), M.ArmorPlate, electrodeCol, 28)
    end
end

function ENT:DrawTranslucent()
    if not self:GetTrapActive() or self:GetChargesLeft() <= 0 then return end
    local pulse = 0.6 + 0.4 * math.sin(CurTime() * 10 + self:EntIndex())
    render.SetMaterial(matGlow)
    render.DrawSprite(self:LocalToWorld(Vector(-26, -26, 5)), 18 * pulse, 18 * pulse, Color(80, 200, 255, 210))
    render.DrawSprite(self:LocalToWorld(Vector( 26,  26, 5)), 18 * pulse, 18 * pulse, Color(80, 200, 255, 210))
end
