include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-24, -24, -4), Vector(64, 24, 72))
end

function ENT:OnRestore()
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Think()
    if (self:GetLightActive() and (not ZDF.Siege or ZDF.Siege.Powered(self))) and DynamicLight then
        local ply = LocalPlayer()
        if IsValid(ply) and ply:GetPos():DistToSqr(self:GetPos()) < (1800 * 1800) then
            local dlight = DynamicLight(self:EntIndex())
            if dlight then
                dlight.pos        = self:LocalToWorld(Vector(34, 0, 54))
                dlight.r          = 255
                dlight.g          = 242
                dlight.b          = 205
                dlight.brightness = 2.8
                dlight.decay      = 1200
                dlight.size       = 560
                dlight.dietime    = CurTime() + 0.15
            end
        end
    end
end

function ENT:Draw()
    local pos, ang = self:GetPos(), self:GetAngles()
    local M = ZDF.Render.Mats
    local on = (self:GetLightActive() and (not ZDF.Siege or ZDF.Siege.Powered(self)))

    -- Tripod Base + Generator Battery Box + Telescopic Mast (Z = 0..54)
    for _, yaw in ipairs({ 0, 120, 240 }) do
        local lp, la = LocalToWorld(vector_origin, Angle(0, yaw, 0), pos, ang)
        ZDF.Render.DrawPart(lp, la, Vector(8, 0, 8), Angle(36, 0, 0),
            Vector(-10, -1.5, -1.3), Vector(10, 1.5, 1.3), M.DarkSteel, Color(175, 185, 198), 20)
    end
    ZDF.Render.DrawPart(pos, ang, Vector(-3, 0, 6), angle_zero,
        Vector(-5.5, -6.5, -5.5), Vector(5.5, 6.5, 5.5), M.HazardTrim, Color(240, 240, 240), 18)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 30), angle_zero,
        Vector(-2.0, -2.0, -24), Vector(2.0, 2.0, 24), M.DarkSteel, Color(185, 195, 208), 24)

    -- Twin Halogen Lamp Head Housing (tilted by BeamPitch)
    local bp = (self.GetBeamPitch and self:GetBeamPitch() ~= 0) and self:GetBeamPitch() or 10
    ZDF.Render.DrawPart(pos, ang, Vector(2, 0, 56), Angle(bp, 0, 0),
        Vector(-4.5, -11.5, -5.5), Vector(4.5, 11.5, 5.5), M.ArmorPlate, Color(195, 205, 218), 24)
    ZDF.Render.DrawSolidPart(pos, ang, Vector(6.4, 0, 56), Angle(bp, 0, 0),
        Vector(-0.4, -10.0, -4.2), Vector(0.4, 10.0, 4.2),
        on and Color(255, 248, 205) or Color(70, 78, 88))
end

function ENT:DrawTranslucent()
    if not (self:GetLightActive() and (not ZDF.Siege or ZDF.Siege.Powered(self))) then return end
    local pos, ang = self:GetPos(), self:GetAngles()
    if LocalPlayer():GetPos():DistToSqr(pos) > (1800 * 1800) then return end
    ZDF.Render.DrawLED(pos, ang, Vector(8.5, -4.5, 55.5), Color(255, 245, 195, 240), 34)
    ZDF.Render.DrawLED(pos, ang, Vector(8.5,  4.5, 55.5), Color(255, 245, 195, 240), 34)
end
