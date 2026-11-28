include("shared.lua")

function ENT:Initialize()
    self:EnsureZDFCollisions(true)
    self:SetRenderBounds(Vector(-44, -44, -4), Vector(44, 44, 72))
    self.SmoothYaw = 0
    self.SmoothPitch = 0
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
    local heavy = self.IsHeavyTwin

    local ply = LocalPlayer()
    local isLocalControlling = IsValid(ply) and self:GetController() == ply
    local dt = RealFrameTime and RealFrameTime() or FrameTime()

    if isLocalControlling then
        local localAim = self:WorldToLocalAngles(ply:EyeAngles())
        self.SmoothYaw   = math.NormalizeAngle(localAim.y)
        self.SmoothPitch = math.Clamp(math.NormalizeAngle(localAim.p), -42, 42)
    else
        local step = math.Clamp(dt * 20, 0, 1)
        self.SmoothYaw   = math.NormalizeAngle((self.SmoothYaw or 0) + math.AngleDifference(self:GetAimYaw(), self.SmoothYaw or 0) * step)
        self.SmoothPitch = Lerp(step, self.SmoothPitch or 0, self:GetAimPitch())
    end

    -- 1. Heavy Gunmetal Tripod Stabilizer Base + Caution Anchor Pads
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 3), angle_zero,
        Vector(-8, -8, -3), Vector(8, 8, 3), M.DarkSteel, Color(185, 195, 208), 24)
    for _, legYaw in ipairs({ 0, 120, 240 }) do
        local lPos, lAng = LocalToWorld(vector_origin, Angle(0, legYaw, 0), pos, ang)
        ZDF.Render.DrawPart(lPos, lAng, Vector(11, 0, 10), Angle(38, 0, 0),
            Vector(-12, -2.2, -1.8), Vector(12, 2.2, 1.8), M.DarkSteel, Color(190, 200, 214), 24)
        ZDF.Render.DrawPart(lPos, lAng, Vector(19.5, 0, 1.2), angle_zero,
            Vector(-3.6, -3.6, -1.2), Vector(3.6, 3.6, 1.2), M.HazardTrim, Color(245, 245, 245), 16)
    end

    -- Central armored vertical mast + azimuth servo ring
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 19), angle_zero,
        Vector(-4.2, -4.2, -14), Vector(4.2, 4.2, 14), M.DarkSteel, Color(175, 185, 198), 24)
    ZDF.Render.DrawPart(pos, ang, Vector(0, 0, 31), angle_zero,
        Vector(-6.8, -6.8, -1.8), Vector(6.8, 6.8, 1.8), M.ArmorPlate, Color(210, 220, 232), 24)

    -- 2. Rotating Azimuth Yoke Cradle (Z = 38)
    local yokePos, yokeAng = LocalToWorld(Vector(0, 0, 38), Angle(0, self.SmoothYaw, 0), pos, ang)
    ZDF.Render.DrawPart(yokePos, yokeAng, Vector(0, 0, -4.5), angle_zero,
        Vector(-6, -8.5, -1.5), Vector(6, 8.5, 1.5), M.DarkSteel, Color(185, 195, 208), 24)
    ZDF.Render.DrawPart(yokePos, yokeAng, Vector(0, -7.4, 0), angle_zero,
        Vector(-4.2, -1.4, -5), Vector(4.2, 1.4, 5), M.DarkSteel, Color(190, 200, 214), 20)
    ZDF.Render.DrawPart(yokePos, yokeAng, Vector(0,  7.4, 0), angle_zero,
        Vector(-4.2, -1.4, -5), Vector(4.2, 1.4, 5), M.DarkSteel, Color(190, 200, 214), 20)

    -- 3. Elevating Gun Receiver, Ballistic Shield, Olive Ammo Drum(s), Optics & Recoiling Barrels!
    local headPos, headAng = LocalToWorld(vector_origin, Angle(self.SmoothPitch, 0, 0), yokePos, yokeAng)
    local sinceShot = CurTime() - (self:GetLastFireTime() or 0)
    local recoilKick = (sinceShot >= 0 and sinceShot < 0.08) and ((1 - sinceShot / 0.08) * 3.2) or 0

    local bodyCol = heavy and Color(205, 218, 232) or Color(215, 225, 238)
    ZDF.Render.DrawPart(headPos, headAng, Vector(-2, 0, 0), angle_zero,
        Vector(-9, -5.6, -4.4), Vector(9, 5.6, 4.4), M.ArmorPlate, bodyCol, 28)
    ZDF.Render.DrawPart(headPos, headAng, Vector(-12.5, 0, 0.5), angle_zero,
        Vector(-3.5, -4.5, -3.5), Vector(3.5, 4.5, 3.5), M.DarkSteel, Color(170, 180, 194), 20)

    ZDF.Render.DrawPart(headPos, headAng, Vector(-16.2, -3.5, -0.5), Angle(18, 0, 0),
        Vector(-0.8, -0.8, -3.2), Vector(0.8, 0.8, 3.2), M.DarkSteel, Color(130, 140, 150), 16)
    ZDF.Render.DrawPart(headPos, headAng, Vector(-16.2,  3.5, -0.5), Angle(18, 0, 0),
        Vector(-0.8, -0.8, -3.2), Vector(0.8, 0.8, 3.2), M.DarkSteel, Color(130, 140, 150), 16)

    if not isLocalControlling then
        ZDF.Render.DrawPart(headPos, headAng, Vector(2, 0, 6.4), angle_zero,
            Vector(-4.8, -2.6, -2.0), Vector(4.8, 2.6, 2.0), M.DarkSteel, Color(165, 175, 188), 18)
        local lensCol = IsValid(self:GetController()) and Color(95, 200, 255)
            or (self:GetHasTarget() and Color(255, 65, 65) or (self:GetTurretActive() and Color(75, 235, 135) or Color(235, 165, 55)))
        ZDF.Render.DrawSolidPart(headPos, headAng, Vector(6.9, 0, 6.4), angle_zero,
            Vector(-0.3, -1.6, -1.1), Vector(0.3, 1.6, 1.1), lensCol)
    end

    local shieldHalfY = heavy and 11.5 or 8.5
    ZDF.Render.DrawPart(headPos, headAng, Vector(8.2, 0, -0.5), Angle(-18, 0, 0),
        Vector(-1.0, -shieldHalfY, -5.5), Vector(1.0, shieldHalfY, 5.5), M.ArmorPlate, Color(220, 228, 238), 26)
    ZDF.Render.DrawPart(headPos, headAng, Vector(8.6, 0, -5.2), Angle(-18, 0, 0),
        Vector(-1.2, -shieldHalfY, -1.2), Vector(1.2, shieldHalfY, 1.2), M.HazardTrim, Color(245, 245, 245), 18)

    ZDF.Render.DrawPart(headPos, headAng, Vector(-1, -9.8, -1.2), angle_zero,
        Vector(-4.8, -3.2, -4.2), Vector(4.8, 3.2, 4.2), M.OliveAmmo, Color(235, 240, 235), 18)
    if heavy then
        ZDF.Render.DrawPart(headPos, headAng, Vector(-1, 9.8, -1.2), angle_zero,
            Vector(-4.8, -3.2, -4.2), Vector(4.8, 3.2, 4.2), M.OliveAmmo, Color(235, 240, 235), 18)
    end

    -- Red-hot glowing barrel tint as BarrelHeat climbs past 35%!
    local heatFrac = self.GetBarrelHeat and math.Clamp((self:GetBarrelHeat() - 35) / 65, 0, 1) or 0
    local brlCol = Color(
        math.Clamp(math.floor(Lerp(heatFrac, 160, 255)), 0, 255),
        math.Clamp(math.floor(Lerp(heatFrac, 170, 95)),  0, 255),
        math.Clamp(math.floor(Lerp(heatFrac, 182, 48)),  0, 255)
    )
    local muzCol = Color(
        math.Clamp(math.floor(Lerp(heatFrac, 145, 255)), 0, 255),
        math.Clamp(math.floor(Lerp(heatFrac, 155, 120)), 0, 255),
        math.Clamp(math.floor(Lerp(heatFrac, 168, 55)),  0, 255)
    )

    if heavy then
        for idx, sy in ipairs({ -4.4, 4.4 }) do
            local altKick = ((idx == 1) and recoilKick or (recoilKick * 0.4))
            ZDF.Render.DrawPart(headPos, headAng, Vector(13.5 - altKick * 0.4, sy, 0), angle_zero,
                Vector(-6.5, -1.5, -1.5), Vector(6.5, 1.5, 1.5), M.RibbedMetal, Color(200, 208, 220), 16)
            ZDF.Render.DrawPart(headPos, headAng, Vector(21.5 - altKick, sy, 0), angle_zero,
                Vector(-8.0, -0.95, -0.95), Vector(8.0, 0.95, 0.95), M.DarkSteel, brlCol, 16)
            ZDF.Render.DrawPart(headPos, headAng, Vector(29.0 - altKick, sy, 0), angle_zero,
                Vector(-1.8, -1.4, -1.4), Vector(1.8, 1.4, 1.4), M.DarkSteel, muzCol, 12)
        end
    else
        ZDF.Render.DrawPart(headPos, headAng, Vector(13.0 - recoilKick * 0.4, 0, 0), angle_zero,
            Vector(-6.0, -1.7, -1.7), Vector(6.0, 1.7, 1.7), M.RibbedMetal, Color(200, 208, 220), 16)
        ZDF.Render.DrawPart(headPos, headAng, Vector(21.0 - recoilKick, 0, 0), angle_zero,
            Vector(-7.5, -0.95, -0.95), Vector(7.5, 0.95, 0.95), M.DarkSteel, brlCol, 16)
        ZDF.Render.DrawPart(headPos, headAng, Vector(28.0 - recoilKick, 0, 0), angle_zero,
            Vector(-1.6, -1.35, -1.35), Vector(1.6, 1.35, 1.35), M.DarkSteel, muzCol, 12)
    end
end

function ENT:DrawTranslucent()
    local pos, ang = self:GetPos(), self:GetAngles()
    local ply = LocalPlayer()
    if not IsValid(ply) or self:GetController() == ply then return end
    if ply:GetPos():DistToSqr(pos) > (1600 * 1600) then return end

    local active = self:GetTurretActive() and self:GetAmmoCount() > 0
    local lockedOn = self:GetHasTarget()
    local manned = IsValid(self:GetController())

    local yokePos, yokeAng = LocalToWorld(Vector(0, 0, 38), Angle(0, self.SmoothYaw or 0, 0), pos, ang)
    local headPos, headAng = LocalToWorld(vector_origin, Angle(self.SmoothPitch or 0, 0, 0), yokePos, yokeAng)
    local sensorWorld = LocalToWorld(Vector(7.2, 0, 6.4), angle_zero, headPos, headAng)

    local ledCol = manned and Color(95, 195, 255, 235)
        or (not active and Color(255, 165, 45, 220))
        or (lockedOn and Color(255, 55, 55, 245))
        or (self.IsHeavyTwin and Color(75, 245, 175, 210) or Color(85, 235, 125, 210))

    render.SetMaterial(ZDF.Render.Mats.Glow)
    render.DrawSprite(sensorWorld, 16, 16, ledCol)

    if active or manned then
        local hitPos = self:GetLaserHitPos()
        if hitPos and hitPos ~= vector_origin then
            render.SetMaterial(ZDF.Render.Mats.Laser)
            render.DrawBeam(sensorWorld, hitPos, lockedOn and 2.4 or 1.4, 0, 1, ledCol)
            render.SetMaterial(ZDF.Render.Mats.Glow)
            render.DrawSprite(hitPos, lockedOn and 14 or 8, lockedOn and 14 or 8, ledCol)
        end
    end
end
