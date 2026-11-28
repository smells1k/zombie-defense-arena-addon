include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-12, -60, -4), Vector(12, 60, 106))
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
    local hpFrac = math.Clamp(self:GetStructHP() / math.max(1, self:GetMaxStructHP()), 0.35, 1.0)
    local wallCol = Color(math.floor(215 * hpFrac), math.floor(220 * hpFrac), math.floor(228 * hpFrac))

    -- Core Reinforced Concrete Wall (112 wide x 102 tall)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 51), angle_zero,
        Vector(-5.2, -55.5, -51), Vector(5.2, 55.5, 51), M.BunkerWall, wallCol, 48)

    -- Left, Center & Right Heavy Steel I-Beam Columns
    for _, py in ipairs({ -52.5, 0, 52.5 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, py, 51), angle_zero,
            Vector(-6.2, -3.5, -51), Vector(6.2, 3.5, 51), M.DarkSteel, Color(175, 185, 198), 32)
    end

    -- Top Crown Girder & Mid Ballistic Armor Belt
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 99), angle_zero,
        Vector(-6.2, -56, -3), Vector(6.2, 56, 3), M.DarkSteel, Color(180, 190, 204), 36)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 50), angle_zero,
        Vector(-5.9, -54, -9), Vector(5.9, 54, 9), M.ArmorPlate, Color(200, 210, 224), 40)

    -- Bottom Caution Hazard Baseboard
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 4.5), angle_zero,
        Vector(-6.0, -55.5, -4.5), Vector(6.0, 55.5, 4.5), M.HazardTrim, Color(245, 245, 245), 28)
end
