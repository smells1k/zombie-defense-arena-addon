include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-18, -56, -4), Vector(18, 56, 50))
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

    -- 3 staggered tiers of heavy military burlap sandbags (Z = 0..34)
    local bagRows = {
        { z = 6.0,  halfZ = 6.0, halfX = 11.2, ys = { -38, -13, 13, 38 }, col = Color(220, 212, 185) },
        { z = 17.5, halfZ = 5.8, halfX = 10.4, ys = { -35, -9,  17, 40 }, col = Color(232, 224, 198) },
        { z = 28.5, halfZ = 5.5, halfX = 9.4,  ys = { -37, -12, 13, 37 }, col = Color(225, 218, 190) },
    }
    for _, r in ipairs(bagRows) do
        for _, by in ipairs(r.ys) do
            ZDF.Render.DrawPart(pos, ang, Vector(0, by, r.z), angle_zero,
                Vector(-r.halfX, -12.2, -r.halfZ), Vector(r.halfX, 12.2, r.halfZ), M.SandbagCanvas, r.col, 26)
        end
    end

    -- Top Angled Armored Shooting Shield Lip + Side Steel Braces (Z = 34..44)
    ZDF.Render.DrawPart(pos, ang, Vector(2.5, 0, 38.5), Angle(-18, 0, 0),
        Vector(-2.0, -51.5, -5.8), Vector(2.0, 51.5, 5.8), M.ArmorPlate, Color(200, 210, 224), 32)
    for _, sy in ipairs({ -49, 0, 49 }) do
        ZDF.Render.DrawPart(pos, ang, Vector(0, sy, 21), angle_zero,
            Vector(-11.8, -2.0, -21), Vector(11.8, 2.0, 21), M.DarkSteel, Color(165, 175, 188), 24)
    end
end
