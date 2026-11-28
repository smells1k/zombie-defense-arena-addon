-- Масштабный визуальный эффект взрыва бомбы C4 в стиле Counter-Strike: Source:
-- Огненный купол, высокий гриб чёрно-серого дыма, ударная пылевая волна по земле, разлетающиеся искры и динамическая вспышка!

local SmokeSprites = {
	"particle/smokesprites_0001",
	"particle/smokesprites_0002",
	"particle/smokesprites_0003",
	"particle/smokesprites_0004",
	"particle/smokesprites_0005",
	"particle/smokesprites_0006",
	"particle/smokesprites_0007",
	"particle/smokesprites_0008",
	"particle/smokesprites_0009",
}

local FireSprites = {
	"effects/fire_cloud1",
	"effects/fire_cloud2",
}

local GlowMat = Material("sprites/light_glow02_add")

function EFFECT:Init(data)
	self.Origin = data:GetOrigin() or vector_origin
	self.StartTime = CurTime()
	self.LifeTime = 1.35

	self:SetRenderBoundsWS(self.Origin - Vector(900, 900, 200), self.Origin + Vector(900, 900, 900))

	-- Обугленная воронка на полу плента
	util.Decal("Scorch", self.Origin + Vector(0, 0, 24), self.Origin - Vector(0, 0, 96))

	-- Яркая оранжевая вспышка по всему пленту
	local dlight = DynamicLight(math.random(20000, 29999))
	if dlight then
		dlight.pos = self.Origin + Vector(0, 0, 48)
		dlight.r = 255
		dlight.g = 155
		dlight.b = 55
		dlight.brightness = 7
		dlight.Decay = 900
		dlight.Size = 1850
		dlight.DieTime = CurTime() + 1.25
	end

	local emitter = ParticleEmitter(self.Origin, false)
	if not emitter then return end

	-- 1. ОГНЕННЫЙ ШАР ДЕТОНАЦИИ C4 (крупные клубы пламени)
	for i = 1, 38 do
		local dir = VectorRand():GetNormalized()
		dir.z = math.abs(dir.z) * 0.85 + 0.15
		local p = emitter:Add(FireSprites[math.random(#FireSprites)], self.Origin + Vector(0, 0, 18) + dir * math.Rand(4, 36))
		if p then
			p:SetVelocity(dir * math.Rand(160, 680))
			p:SetAirResistance(95)
			p:SetGravity(Vector(0, 0, 85))
			p:SetDieTime(math.Rand(0.55, 1.25))
			p:SetStartAlpha(255)
			p:SetEndAlpha(0)
			p:SetStartSize(math.Rand(55, 110))
			p:SetEndSize(math.Rand(220, 390))
			p:SetRoll(math.Rand(0, 360))
			p:SetRollDelta(math.Rand(-2.5, 2.5))
			p:SetColor(255, math.random(165, 225), math.random(80, 140))
		end
	end

	-- 2. ВЫСОКИЙ СТОЛБ ЧЁРНО-СЕРОГО ДЫМА НАД ПЛЕНТОМ (видно с любой точки карты!)
	for i = 1, 48 do
		local spread = VectorRand()
		spread.z = math.abs(spread.z) + 0.45
		spread:Normalize()
		local p = emitter:Add(SmokeSprites[math.random(#SmokeSprites)], self.Origin + Vector(0, 0, 24) + spread * math.Rand(10, 65))
		if p then
			p:SetVelocity(Vector(spread.x * math.Rand(120, 460), spread.y * math.Rand(120, 460), math.Rand(180, 560)))
			p:SetAirResistance(68)
			p:SetGravity(Vector(math.Rand(-18, 18), math.Rand(-18, 18), 42))
			p:SetDieTime(math.Rand(4.5, 8.5))
			p:SetStartAlpha(215)
			p:SetEndAlpha(0)
			p:SetStartSize(math.Rand(85, 145))
			p:SetEndSize(math.Rand(290, 520))
			p:SetRoll(math.Rand(0, 360))
			p:SetRollDelta(math.Rand(-0.8, 0.8))
			local shade = math.random(28, 68)
			p:SetColor(shade, shade, shade)
		end
	end

	-- 3. ГОРИЗОНТАЛЬНАЯ ПЫЛЕВАЯ УДАРНАЯ ВОЛНА ПО ПОЛУ ПЛЕНТА
	for i = 1, 32 do
		local ang = (i / 32) * math.pi * 2 + math.Rand(-0.08, 0.08)
		local radial = Vector(math.cos(ang), math.sin(ang), 0.05)
		local p = emitter:Add(SmokeSprites[math.random(#SmokeSprites)], self.Origin + Vector(0, 0, 12))
		if p then
			p:SetVelocity(radial * math.Rand(520, 1050))
			p:SetAirResistance(115)
			p:SetGravity(Vector(0, 0, 15))
			p:SetDieTime(math.Rand(1.4, 2.8))
			p:SetStartAlpha(185)
			p:SetEndAlpha(0)
			p:SetStartSize(math.Rand(45, 75))
			p:SetEndSize(math.Rand(180, 290))
			p:SetRoll(math.Rand(0, 360))
			p:SetRollDelta(math.Rand(-1.5, 1.5))
			p:SetColor(155, 142, 120)
		end
	end

	-- 4. РАЗЛЕТАЮЩИЕСЯ ГОРЯЩИЕ ИСКРЫ И ОСКОЛКИ С ОТСКОКОМ ОТ СТЕН/ЯЩИКОВ
	for i = 1, 55 do
		local dir = VectorRand():GetNormalized()
		dir.z = math.abs(dir.z) * 0.9 + 0.2
		local p = emitter:Add("effects/yellowflare", self.Origin + Vector(0, 0, 16))
		if p then
			p:SetVelocity(dir * math.Rand(480, 1350))
			p:SetAirResistance(22)
			p:SetGravity(Vector(0, 0, -620))
			p:SetCollide(true)
			p:SetBounce(0.45)
			p:SetDieTime(math.Rand(1.1, 2.4))
			p:SetStartAlpha(255)
			p:SetEndAlpha(0)
			p:SetStartSize(math.Rand(8, 18))
			p:SetEndSize(0)
			p:SetColor(255, math.random(170, 230), 80)
		end
	end

	emitter:Finish()
end

function EFFECT:Think()
	return (CurTime() - self.StartTime) < self.LifeTime
end

function EFFECT:Render()
	local elapsed = CurTime() - self.StartTime
	if elapsed >= self.LifeTime then return end

	local frac = 1 - (elapsed / self.LifeTime)
	if GlowMat and not GlowMat:IsError() then
		render.SetMaterial(GlowMat)
		local size = 950 * (1 - (1 - frac) * 0.35)
		render.DrawSprite(self.Origin + Vector(0, 0, 42), size, size, Color(255, 175, 75, math.floor(255 * frac * frac)))
	end
end
