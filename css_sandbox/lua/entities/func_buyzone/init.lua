-- Серверная брашевая зона закупки CS:S (func_buyzone).
-- ВАЖНО: НЕ вызываем SetSolid(SOLID_NONE), чтобы сохранить точные границы .bsp браша; EF_NODRAW убирает жёлтый куб TRIGGER!

ENT.Base = "base_brush"
ENT.Type = "brush"

function ENT:Initialize()
	if self.OBBMins and self.OBBMaxs and self.LocalToWorld then
		local p1 = self:LocalToWorld(self:OBBMins())
		local p2 = self:LocalToWorld(self:OBBMaxs())
		if (p2 - p1):LengthSqr() > 1 then
			self.CSS_BrushMins = Vector(math.min(p1.x, p2.x), math.min(p1.y, p2.y), math.min(p1.z, p2.z))
			self.CSS_BrushMaxs = Vector(math.max(p1.x, p2.x), math.max(p1.y, p2.y), math.max(p1.z, p2.z))
		end
	end
	if (not self.CSS_BrushMins) and self.GetModelBounds and self.LocalToWorld then
		local m1, m2 = self:GetModelBounds()
		if m1 and m2 and (m2 - m1):LengthSqr() > 1 then
			local p1 = self:LocalToWorld(m1)
			local p2 = self:LocalToWorld(m2)
			self.CSS_BrushMins = Vector(math.min(p1.x, p2.x), math.min(p1.y, p2.y), math.min(p1.z, p2.z))
			self.CSS_BrushMaxs = Vector(math.max(p1.x, p2.x), math.max(p1.y, p2.y), math.max(p1.z, p2.z))
		end
	end

	if self.SetNoDraw then self:SetNoDraw(true) end
	if self.DrawShadow then self:DrawShadow(false) end
	if EF_NODRAW and self.AddEffects then
		self:AddEffects(EF_NODRAW)
	end
end

function ENT:KeyValue(key, value)
	local k = string.lower(tostring(key or ""))
	if k == "teamnum" then
		self.BuyTeamNum = tonumber(value) or 0
	end
end

function ENT:AcceptInput(name, activator, caller, data)
	return false
end
