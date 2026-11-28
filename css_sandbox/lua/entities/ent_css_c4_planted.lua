AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_anim"
ENT.PrintName   = "Заложенная C4"
ENT.Author      = "CS:S Sandbox Port"
ENT.Spawnable   = false

function ENT:SetupDataTables()
	self:NetworkVar("Float", 0, "ExplodeTime")
	self:NetworkVar("Float", 1, "DefuseStart")
	self:NetworkVar("Float", 2, "DefuseDuration")
	self:NetworkVar("Bool", 0, "Defused")
	self:NetworkVar("Entity", 0, "Defuser")
	self:NetworkVar("Entity", 1, "Planter")
end

function ENT:Initialize()
	local mdl = "models/weapons/w_c4_planted.mdl"
	if not (CSS_CFG and CSS_CFG.IsModelAvailable(mdl)) then
		mdl = "models/weapons/w_c4.mdl"
	end
	self:SetModel(mdl)

	if SERVER then
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_BBOX)
		self:SetCollisionBounds(Vector(-8, -8, 0), Vector(8, 8, 10))
		-- COLLISION_GROUP_WEAPON не блокирует ноги игроков (нельзя застрять в бомбе при закладке!), но сохраняет взаимодействие
		self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
		self:SetUseType(SIMPLE_USE)

		local c4Timer = GetConVar("css_c4timer") and GetConVar("css_c4timer"):GetFloat() or 45
		self:SetExplodeTime(CurTime() + math.max(10, c4Timer))
		self:SetDefused(false)
		self:EmitSound("weapons/c4/c4_plant.wav", 85, 100)
		self.NextBeep = CurTime() + 1.0
	end
end

if SERVER then
	local function IsPlayerAimingAtC4(ply, c4Pos)
		if ply:GetPos():DistToSqr(c4Pos) <= (64 * 64) then
			return true
		end
		local eyePos = ply:EyePos()
		if eyePos:DistToSqr(c4Pos) <= (68 * 68) then
			return true
		end
		local dir = (c4Pos + Vector(0, 0, 5) - eyePos):GetNormalized()
		return ply:GetAimVector():Dot(dir) >= 0.42
	end

	function ENT:StartDefuse(ply)
		if self:GetDefused() or self.Detonated then return end
		if IsValid(self:GetDefuser()) then return end

		-- Террористы не могут разминировать свою бомбу в раундовом режиме
		if GetConVar("css_rounds_enabled"):GetBool() and ply:Team() == TEAM_TERRORIST then
			return
		end

		local hasKit = ply:GetNWBool("CSS_HasDefuser", false)
		local dur = hasKit and 5.0 or 10.0

		self:SetDefuser(ply)
		self:SetDefuseStart(CurTime())
		self:SetDefuseDuration(dur)
		ply:SetNWBool("CSS_IsDefusing", true)
		if ply.AnimRestartGesture and ACT_GMOD_GESTURE_ITEM_DROP then
			ply:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, ACT_GMOD_GESTURE_ITEM_DROP, true)
		end
		self:EmitSound("weapons/c4/c4_disarm.wav", 80, 100)
	end

	function ENT:CancelDefuse()
		local old = self:GetDefuser()
		if IsValid(old) then
			old:SetNWBool("CSS_IsDefusing", false)
		end
		self:SetDefuser(NULL)
		self:SetDefuseStart(0)
		self:SetDefuseDuration(0)
	end

	function ENT:OnRemove()
		local old = self:GetDefuser()
		if IsValid(old) then
			old:SetNWBool("CSS_IsDefusing", false)
		end
	end

	function ENT:Use(activator)
		if IsValid(activator) and activator:IsPlayer() and activator:Alive() then
			self:StartDefuse(activator)
		end
	end

	function ENT:Think()
		if self:GetDefused() or self.Detonated then return end

		local now = CurTime()
		local timeLeft = self:GetExplodeTime() - now
		local myPos = self:GetPos()

		-- Проверка активного разминирования
		local defuser = self:GetDefuser()
		if IsValid(defuser) then
			local validHold = defuser:Alive()
				and defuser:KeyDown(IN_USE)
				and defuser:GetPos():DistToSqr(myPos) <= (118 * 118)
				and IsPlayerAimingAtC4(defuser, myPos)

			if not validHold then
				self:CancelDefuse()
			elseif now - self:GetDefuseStart() >= self:GetDefuseDuration() then
				self:SetDefused(true)
				self:CancelDefuse()
				self:EmitSound("weapons/c4/c4_disarmed.wav", 95, 100)
				if GAMEMODE and GAMEMODE.OnBombDefused then
					GAMEMODE:OnBombDefused(defuser, self)
				end
				SafeRemoveEntityDelayed(self, 8)
				return
			end
		else
			-- Позволяем начать разминирование просто подойдя к бомбе и зажав E (работает и для игроков, и для ботов CT!)
			for _, ply in ipairs(player.GetAll()) do
				if ply:Alive() and ply:KeyDown(IN_USE) and ply:GetPos():DistToSqr(myPos) <= (105 * 105) then
					if IsPlayerAimingAtC4(ply, myPos) then
						self:StartDefuse(ply)
						break
					end
				end
			end
		end

		if timeLeft <= 0 then
			self:Detonate()
			return
		end

		if now >= (self.NextBeep or 0) then
			self:EmitSound("weapons/c4/c4_beep1.wav", 92, 100)
			self:SetNWFloat("CSS_LastBeep", now)
			local interval = math.Clamp(timeLeft * 0.042, 0.13, 1.35)
			self.NextBeep = now + interval
		end

		self:NextThink(now + 0.05)
		return true
	end

	function ENT:Detonate()
		if self.Detonated then return end
		self.Detonated = true
		self:CancelDefuse()

		local pos = self:GetPos()
		local attacker = IsValid(self:GetPlanter()) and self:GetPlanter() or self

		-- Мощные мировые звуки взрыва и обрушения обломков CS:S (не обрываются при удалении энтити!)
		sound.Play("weapons/c4/c4_explode1.wav", pos, 150, 100, 1.0)
		sound.Play("weapons/c4/c4_exp_deb1.wav", pos, 140, 100, 1.0)
		timer.Simple(0.35, function()
			sound.Play("weapons/c4/c4_exp_deb2.wav", pos + Vector(0, 0, 24), 135, 100, 0.95)
		end)

		-- Гарантируем слышимость грома взрыва даже на дальнем конце больших карт (de_dust2 Long A <-> B)
		for _, ply in ipairs(player.GetAll()) do
			if IsValid(ply) and ply:GetPos():DistToSqr(pos) > (1800 * 1800) then
				ply:SendLua([[surface.PlaySound("weapons/c4/c4_explode1.wav")]])
			end
		end

		-- Кастомный масштабный эффект огненного купола, гриба дыма, ударной волны и искр + всплеск ядра
		local eff = EffectData()
		eff:SetOrigin(pos + Vector(0, 0, 8))
		eff:SetNormal(Vector(0, 0, 1))
		eff:SetScale(4)
		eff:SetMagnitude(8)
		eff:SetRadius(900)
		util.Effect("css_c4_explosion", eff, true, true)
		util.Effect("HelicopterMegaBomb", eff, true, true)
		util.Effect("Explosion", eff, true, true)

		util.BlastDamage(self, attacker, pos + Vector(0, 0, 20), 1750, 500)
		util.ScreenShake(pos, 22, 140, 3.2, 3500)

		if GAMEMODE and GAMEMODE.OnBombExploded then
			GAMEMODE:OnBombExploded(self)
		end

		self:SetNoDraw(true)
		self:SetSolid(SOLID_NONE)
		SafeRemoveEntityDelayed(self, 0.35)
	end
end

if CLIENT then
	local glowMat = Material("sprites/redglow1")

	function ENT:Draw()
		self:DrawModel()

		if self:GetDefused() then return end

		local lastBeep = self:GetNWFloat("CSS_LastBeep", 0)
		if CurTime() - lastBeep < 0.14 and glowMat and not glowMat:IsError() then
			render.SetMaterial(glowMat)
			render.DrawSprite(self:GetPos() + self:GetUp() * 9, 22, 22, Color(255, 40, 40, 255))
		end
	end
end
