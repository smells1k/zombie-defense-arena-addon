include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-20, -26, -4), Vector(20, 26, 36))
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
    local charges = self:GetChargesLeft()

    -- Heavy Military Olive Steel Crate Body
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 9.5), angle_zero,
        Vector(-12, -20, -9.5), Vector(12, 20, 9.5), M.OliveAmmo, Color(228, 236, 222), 28)
    ZDF.Render.DrawPart(pos, ang, Vector(12.2, 0, 9.5), angle_zero,
        Vector(-0.4, -18, -2.5), Vector(0.4, 18, 2.5), M.HazardTrim, Color(245, 245, 245), 18)

    -- Brass Shell Packs Visible Inside When Stocked
    for i = 1, charges do
        local bx = ((i <= 3) and -4.5 or 4.5)
        local by = ((i - 1) % 3 - 1) * 10.5
        ZDF.Render.DrawSolidPart(pos, ang, Vector(bx, by, 17.5), angle_zero,
            Vector(-3.4, -4.0, -2.8), Vector(3.4, 4.0, 2.8), Color(225, 185, 68))
    end

    -- Hinged Lid (open at -58 deg when stocked, closed flat when empty!)
    local lidPitch = (charges > 0) and -58 or 0
    local hingePos, hingeAng = LocalToWorld(Vector(-12, 0, 19), Angle(lidPitch, 0, 0), pos, ang)
    ZDF.Render.DrawPart(hingePos, hingeAng, Vector(12, 0, 1.2), angle_zero,
        Vector(-12.5, -20.8, -1.4), Vector(12.5, 20.8, 1.4), M.DarkSteel, Color(175, 186, 172), 24)
end
