-- Клиентский эффект вспышки дульного пламени и вылета гильзы CS:S (особенно важен для GDroid / Android,
-- где в движке отключены стандартные C++ коллбэки CS_MuzzleFlash и EjectBrass_*)

local MatMuzzle = Material("effects/muzzleflash" .. math.random(1, 4))

function EFFECT:Init(data)
	local wep = data:GetEntity()
	local origin = data:GetOrigin()
	local dir = data:GetStart()
	local flags = data:GetFlags() or 0
	local isSuppressed = (flags == 1)
	local scale = data:GetScale() or 1

	if not dir or dir:LengthSqr() < 0.01 then
		dir = Vector(1, 0, 0)
	else
		dir = dir:GetNormalized()
	end

	local muzzlePos = origin + dir * 22 - Vector(0, 0, 4)
	local ejectPos  = origin + dir * 14 - Vector(0, 0, 5)
	local rightDir  = dir:Angle():Right()

	if IsValid(wep) and wep:IsWeapon() then
		local owner = wep:GetOwner()
		if IsValid(owner) and owner == LocalPlayer() and not owner:ShouldDrawLocalPlayer() then
			local vm = owner:GetViewModel()
			if IsValid(vm) then
				local attMuz = vm:GetAttachment(1)
				if attMuz and attMuz.Pos then
					muzzlePos = attMuz.Pos
				end
				local attEj = vm:GetAttachment(2)
				if attEj and attEj.Pos then
					ejectPos = attEj.Pos
				end
			end
		else
			local attMuz = wep:GetAttachment(1)
			if attMuz and attMuz.Pos then
				muzzlePos = attMuz.Pos
			end
		end
	end

	self.DieTime = CurTime() + 0.06
	self.Pos = muzzlePos
	self.IsSuppressed = isSuppressed
	self.Size = (scale > 1.5) and 22 or 15
	self:SetRenderBoundsWS(muzzlePos - Vector(32, 32, 32), muzzlePos + Vector(32, 32, 32))

	local emitter = ParticleEmitter(muzzlePos, false)
	if not emitter then return end

	-- 1. Короткая вспышка и пороховой дымок на срезе ствола
	if not isSuppressed then
		local flash = emitter:Add("effects/muzzleflash" .. math.random(1, 4), muzzlePos)
		if flash then
			flash:SetVelocity(dir * 40)
			flash:SetDieTime(0.055)
			flash:SetStartAlpha(235)
			flash:SetEndAlpha(0)
			flash:SetStartSize(self.Size * 0.75)
			flash:SetEndSize(self.Size * 1.25)
			flash:SetRoll(math.Rand(0, 360))
			flash:SetColor(255, 220, 150)
		end
	end

	local puff = emitter:Add("particle/smokesprites_000" .. math.random(1, 9), muzzlePos)
	if puff then
		puff:SetVelocity(dir * math.Rand(35, 75) + Vector(0, 0, math.Rand(8, 22)))
		puff:SetAirResistance(140)
		puff:SetDieTime(math.Rand(0.22, 0.38))
		puff:SetStartAlpha(isSuppressed and 40 or 65)
		puff:SetEndAlpha(0)
		puff:SetStartSize(3)
		puff:SetEndSize(isSuppressed and 9 or 13)
		puff:SetRoll(math.Rand(0, 360))
		puff:SetColor(185, 185, 185)
	end

	-- 2. Вылетающая латунная гильза (или красная гильза дробовика) вправо-вверх
	local brass = emitter:Add("effects/spark", ejectPos)
	if brass then
		brass:SetVelocity(rightDir * math.Rand(95, 145) + Vector(0, 0, math.Rand(75, 120)) - dir * math.Rand(10, 30))
		brass:SetGravity(Vector(0, 0, -520))
		brass:SetAirResistance(20)
		brass:SetDieTime(math.Rand(0.55, 0.85))
		brass:SetStartAlpha(255)
		brass:SetEndAlpha(0)
		brass:SetStartSize(scale > 1.5 and 3.0 or 2.2)
		brass:SetEndSize(scale > 1.5 and 2.5 or 1.8)
		brass:SetRoll(math.Rand(0, 360))
		brass:SetRollDelta(math.Rand(-18, 18))
		if scale > 1.5 then
			brass:SetColor(215, 55, 45) -- Дробовик 12 калибра
		else
			brass:SetColor(255, 205, 95) -- Латунь 9mm / 5.56 / 7.62
		end
		brass:SetCollide(true)
		brass:SetBounce(0.45)
	end

	emitter:Finish()
end

function EFFECT:Think()
	return CurTime() < (self.DieTime or 0)
end

function EFFECT:Render()
	if self.IsSuppressed then return end
	if not MatMuzzle or MatMuzzle:IsError() then return end
	local frac = math.Clamp(((self.DieTime or 0) - CurTime()) / 0.06, 0, 1)
	if frac <= 0 then return end
	render.SetMaterial(MatMuzzle)
	render.DrawSprite(self.Pos, self.Size * frac, self.Size * frac, Color(255, 215, 140, math.floor(220 * frac)))
end
