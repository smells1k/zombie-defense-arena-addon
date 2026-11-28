-- Серверная брашевая зона закладки бомбы CS:S (func_bomb_target).
-- ВАЖНО: НЕ вызываем SetSolid(SOLID_NONE), т.к. в Source/GMod это обнуляет OBBMins/OBBMaxs браша в (0,0,0)!
-- base_brush по умолчанию уже прозрачен для движения игроков (как в официальном TTT),
-- а SetNoDraw(true) + EF_NODRAW полностью скрывает жёлтую текстуру TRIGGER в 3D-мире!

ENT.Base = "base_brush"
ENT.Type = "brush"

function ENT:Initialize()
	-- Сохраняем реальные мировые границы скомпилированного .bsp браша до любых изменений флагов рендера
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
	if k == "heistbomb" then
		self.HeistBomb = (tonumber(value) == 1)
	elseif k == "bomb_mount_target" then
		self.BombMountTarget = tostring(value)
	end
end

function ENT:AcceptInput(name, activator, caller, data)
	return false
end
