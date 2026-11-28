include("shared.lua")

function ENT:Initialize()
    self._builtVariant = -1
    self:EnsureRampMesh()
end

function ENT:OnRestore()
    self._builtVariant = -1
    self:EnsureZDFCollisions(true)
end

function ENT:EnsureRampMesh()
    local v = self:GetRampVariant()
    self:EnsureZDFCollisions(false)
    if self._builtVariant == v and self.WedgeMesh then return end

    self._builtVariant = v
    if self.WedgeMesh then
        self.WedgeMesh:Destroy()
        self.WedgeMesh = nil
    end

    local len, wid, hgt, lip = self:GetRampDims()
    self.WedgeMesh = ZDF.Render.BuildWedgeMesh(len, wid, hgt, lip)
    self:SetRenderBounds(Vector(-len * 0.6, -wid * 0.6, -4), Vector(len * 0.6, wid * 0.6, hgt + 12))
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
    if self.WedgeMesh then
        self.WedgeMesh:Destroy()
        self.WedgeMesh = nil
    end
end

function ENT:Draw()
    self:EnsureRampMesh()
    local pos, ang = self:GetPos(), self:GetAngles()
    local len, wid, hgt, lip = self:GetRampDims()
    local M = ZDF.Render.Mats

    if self.WedgeMesh then
        local matMatrix = Matrix()
        matMatrix:Translate(pos)
        matMatrix:Rotate(ang)
        render.SetMaterial(M.RibbedMetal)
        cam.PushModelMatrix(matMatrix)
            self.WedgeMesh:Draw()
        cam.PopModelMatrix()
    end

    if self:GetRampVariant() ~= 2 then
        local hx = len * 0.5
        local hy = wid * 0.5
        local slopeRun = len - lip
        local slopeDeg = -math.deg(math.atan2(hgt, slopeRun))
        local ribAng = Angle(slopeDeg, 0, 0)

        local steps = (self:GetRampVariant() == 1) and 7 or 5
        for i = 1, steps do
            local t = i / (steps + 1)
            local rx = -hx + slopeRun * t
            local rz = hgt * t + 0.45
            ZDF.Render.DrawPart(pos, ang, Vector(rx, 0, rz), ribAng,
                Vector(-1.1, -(hy - 4), -0.4), Vector(1.1, hy - 4, 0.55), M.DarkSteel, Color(185, 195, 208), 24)
        end

        local midX = -hx + slopeRun * 0.5
        local midZ = hgt * 0.5 + 1.8
        local slopeHyp = math.sqrt(slopeRun * slopeRun + hgt * hgt) * 0.5
        for _, sy in ipairs({ -hy + 1.6, hy - 1.6 }) do
            ZDF.Render.DrawPart(pos, ang, Vector(midX, sy, midZ), ribAng,
                Vector(-slopeHyp, -1.6, -1.8), Vector(slopeHyp, 1.6, 1.8), M.HazardTrim, Color(245, 245, 245), 24)
            ZDF.Render.DrawPart(pos, ang, Vector(hx - lip * 0.5, sy, hgt + 1.8), angle_zero,
                Vector(-lip * 0.5, -1.6, -1.8), Vector(lip * 0.5, 1.6, 1.8), M.DarkSteel, Color(185, 195, 208), 24)
        end
    else
        ZDF.Render.DrawPart(pos, ang, Vector(-len * 0.42, 0, 0.8), angle_zero,
            Vector(-1.5, -wid * 0.48, -0.5), Vector(1.5, wid * 0.48, 0.6), M.HazardTrim, Color(245, 245, 245), 20)
    end
end
