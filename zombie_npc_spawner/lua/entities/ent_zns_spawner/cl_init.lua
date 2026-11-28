include("shared.lua")

local matGlow = Material("sprites/light_glow02_add")
local cvMaster = GetConVar("zns_spawners_master")

local function HoldingEditWeapon()
    local ply = LocalPlayer()
    if not IsValid(ply) then return false end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return false end
    local c = wep:GetClass()
    return c == "gmod_tool" or c == "weapon_physgun"
end

function ENT:Draw()
    if self:GetPadVisible() or HoldingEditWeapon() then
        if not self:GetPadVisible() then
            render.SetBlend(0.35)
            self:DrawModel()
            render.SetBlend(1)
        else
            self:DrawModel()
        end
    end
end

function ENT:DrawTranslucent()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    if ply:GetPos():DistToSqr(self:GetPos()) > (1600 * 1600) then return end

    local masterOn = (not cvMaster) or cvMaster:GetBool()
    local enabled  = self:GetSpawnerEnabled() and masterOn
    local phase    = self:GetWavePhase()

    local col = (not enabled) and Color(255, 70, 70, 175)
        or (phase == 3 and Color(255, 185, 60, 185))
        or (phase == 1 and Color(95, 195, 255, 185))
        or Color(195, 75, 255, 210)

    if self:GetPadVisible() or HoldingEditWeapon() then
        local pulse = 36 + math.sin(CurTime() * 4 + self:EntIndex()) * 6
        render.SetMaterial(matGlow)
        render.DrawSprite(self:GetPos() + Vector(0, 0, 8), pulse, pulse, col)
    end
end
