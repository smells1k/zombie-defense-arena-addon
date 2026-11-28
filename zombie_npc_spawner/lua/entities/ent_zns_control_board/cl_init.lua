include("shared.lua")

local matGlow = Material("sprites/light_glow02_add")

function ENT:Draw()
    self:DrawModel()
end

function ENT:DrawTranslucent()
    local ply = LocalPlayer()
    if not IsValid(ply) or ply:GetPos():DistToSqr(self:GetPos()) > (900 * 900) then return end

    local _, maxs = self:GetModelBounds()
    local topZ = (maxs and maxs.z or 48) + 4
    local huntOn = GetConVar("zns_always_know_player") and GetConVar("zns_always_know_player"):GetBool()
    render.SetMaterial(matGlow)
    render.DrawSprite(self:GetPos() + Vector(0, 0, topZ), 18, 18,
        huntOn and Color(255, 85, 85, 220) or Color(85, 235, 145, 220))
end
