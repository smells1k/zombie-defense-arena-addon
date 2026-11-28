AddCSLuaFile()

SWEP.PrintName          = "CS:S Weapon Base"
SWEP.Author             = "CS:S Sandbox Port"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Base               = "weapon_base"

SWEP.Spawnable          = false
SWEP.AdminOnly          = false

SWEP.UseHands           = true
SWEP.ViewModelFOV       = 54
SWEP.ViewModelFlip      = false
SWEP.CSMuzzleFlashes    = true

SWEP.Weight             = 5
SWEP.AutoSwitchTo       = false
SWEP.AutoSwitchFrom     = false

SWEP.HoldType           = "ar2"
SWEP.CSSSlot            = CSS_SLOT_PRIMARY or 1
SWEP.CSSMoveSpeed       = 240
SWEP.ArmorRatio         = 0.70
SWEP.PenetrationPower   = 1     -- 0 = нет, 1 = двери/ящики, 2 = винтовки/дигл, 3 = AWP/снайперки

SWEP.Primary.Sound       = Sound("Weapon_AK47.Single")
SWEP.Primary.SilencedSound = nil
SWEP.Primary.EmptySound  = Sound("Default.ClipEmpty_Rifle")
SWEP.Primary.Damage      = 30
SWEP.Primary.NumShots    = 1
SWEP.Primary.Cone        = 0.015
SWEP.Primary.MoveCone    = 0.065
SWEP.Primary.AirCone     = 0.18
SWEP.Primary.ClipSize    = 30
SWEP.Primary.DefaultClip = 120
SWEP.Primary.Delay       = 0.10
SWEP.Primary.Automatic   = true
SWEP.Primary.Ammo        = "css_556mm"
SWEP.Primary.Recoil      = 1.2
SWEP.Primary.SideRecoil  = 0.55

SWEP.Secondary.ClipSize    = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic   = false
SWEP.Secondary.Ammo        = "none"

-- Прицеливание (ADS / Iron Sights / Оптика) на ПКМ у ВСЕХ пушек!
SWEP.HasIronSights      = true
SWEP.IronSightsPos      = Vector(-6.6, -10, 2.6)
SWEP.IronSightsAng      = Vector(0, 0, 0)
SWEP.IronSightTime      = 0.18
SWEP.IronFOV            = 68
SWEP.ADSSpreadMul       = 0.60
SWEP.ADSRecoilMul       = 0.78
SWEP.ADSMoveMul         = 0.78

-- Оптика: nil (мушка), "tactical" (AUG/SG552), "sniper" (Scout/AWP/G3SG1/SG550)
SWEP.ScopeType          = nil
SWEP.ScopeZoomFOVs      = { 40, 15 }
SWEP.BoltAction         = false
SWEP.JumpAccurate       = false

-- Спецрежимы на E + R или E + ПКМ
SWEP.HasSilencer          = false
SWEP.IsIntegrallySilenced = false
SWEP.WorldModelUnsilenced = nil
SWEP.WorldModelSilenced   = nil
SWEP.SilencerAttachSound  = nil
SWEP.SilencerDetachSound  = nil
SWEP.SilencedSoundLevel   = 64
SWEP.ReloadDuration       = nil
SWEP.HasBurst             = false
SWEP.BurstShots           = 3
SWEP.BurstDelay           = 0.065
SWEP.BurstCooldown        = 0.42
SWEP.ShotgunReload        = false
SWEP.DualAlternating      = false

SWEP.IconLetter         = "b"

if CLIENT then
	CreateClientConVar("css_ads_hold", "0", true, false, "1 = Удерживать ПКМ для прицела, 0 = Переключение по клику")
	CreateClientConVar("css_ads_dot", "0", true, false, "Показывать аккуратную точку по центру мушки в прицеле (1/0)")
	CreateClientConVar("css_ironsights_lowered", "0", true, false, "Чуть опустить мушку для лучшего обзора (1/0)")
	CreateClientConVar("css_crosshair_r", "50", true, false, "Цвет прицела CS:S (R)")
	CreateClientConVar("css_crosshair_g", "250", true, false, "Цвет прицела CS:S (G)")
	CreateClientConVar("css_crosshair_b", "50", true, false, "Цвет прицела CS:S (B)")
	CreateClientConVar("css_crosshair_size", "7", true, false, "Длина рисок прицела CS:S")

	local uiS = math.Clamp(ScrH() / 1080, 0.72, 1.55)
	surface.CreateFont("CSS_KillIcons", {
		font = "csd",
		size = math.floor(42 * uiS),
		weight = 500,
		antialias = true,
		additive = true
	})

	surface.CreateFont("CSS_SelectIcons", {
		font = "csd",
		size = math.floor(78 * uiS),
		weight = 500,
		antialias = true,
		additive = true
	})
end

function SWEP:SetupDataTables()
	self:NetworkVar("Bool", 0, "Ironsights")
	self:NetworkVar("Bool", 1, "Silenced")
	self:NetworkVar("Bool", 2, "BurstMode")
	self:NetworkVar("Bool", 3, "ShotgunReloading")
	self:NetworkVar("Bool", 4, "CSSReloading")

	self:NetworkVar("Int", 0, "ZoomStage")
	self:NetworkVar("Int", 1, "ShotsFired")
	self:NetworkVar("Int", 2, "BurstRemaining")
	self:NetworkVar("Int", 3, "PendingSilencer") -- 0 = нет, 1 = накручивается, 2 = скручивается

	self:NetworkVar("Float", 0, "IronsightsTime")
	self:NetworkVar("Float", 1, "LastFireTime")
	self:NetworkVar("Float", 2, "NextBurstShot")
	self:NetworkVar("Float", 3, "ActionFinishTime")
	self:NetworkVar("Float", 4, "NextIdleTime")
end

function SWEP:Initialize()
	if self.SetWeaponHoldType then
		self:SetWeaponHoldType(self.HoldType)
		self.CurrentAppliedHoldType = self.HoldType
	end
	self:SetHoldType(self.HoldType)
	self:SetIronsights(false)
	self:SetZoomStage(0)
	self:SetShotsFired(0)
	self:SetBurstMode(false)
	self:SetCSSReloading(false)
	self:SetPendingSilencer(0)

	if CLIENT and self.IconLetter then
		killicon.AddFont(self:GetClass(), "CSS_KillIcons", self.IconLetter, Color(255, 140, 20, 255))
	end
end

function SWEP:GetActiveWorldModel()
	if self.HasSilencer and self:GetSilenced() and self.WorldModelSilenced then
		return self.WorldModelSilenced
	end
	return self.WorldModelUnsilenced or self.WorldModel
end

-- ВАЖНО: Никогда не вызываем self:SetModel(w_model) на SWEP!
-- В Source / GMod вызов SetModel с w_моделью затирает studiohdr c_модели рук и полностью ломает
-- ACT_VM_RELOAD_SILENCED, ACT_VM_ATTACH_SILENCER и звуковые QC-события перезарядки!
-- Вместо этого 3D-модель с глушителем от 3-го лица рисуется через ClientsideModel в DrawWorldModel().
function SWEP:UpdateSilencerWorldModel()
	if not self.HasSilencer then return end
	local mdl = self:GetActiveWorldModel()
	if mdl and mdl ~= "" then
		self.WorldModel = mdl
	end
end

function SWEP:GetVMAnimDuration(fallback)
	local owner = self:GetOwner()
	if IsValid(owner) and owner:IsPlayer() and owner.GetViewModel then
		local vm = owner:GetViewModel()
		if IsValid(vm) then
			local d = vm:SequenceDuration()
			if d and d > 0.05 then return d end
		end
	end
	local d2 = self:SequenceDuration()
	if d2 and d2 > 0.05 then return d2 end
	return fallback or 1.0
end

function SWEP:PlayCSSViewModelAnim(act, fallbackDur)
	self:SendWeaponAnim(act)
	local dur = self:GetVMAnimDuration(fallbackDur or 1.0)
	-- Перехватываем idle чуть раньше C++ WeaponIdle, чтобы на c_rif_m4a1 / c_pist_usp не сбрасывался глушитель в idle_unsil!
	self:SetNextIdleTime(CurTime() + math.max(0.08, dur - 0.04))
	return dur
end

function SWEP:Deploy()
	self:SetIronsights(false)
	self:SetZoomStage(0)
	self:SetBurstRemaining(0)
	self:SetShotgunReloading(false)
	self:SetCSSReloading(false)
	self:SetPendingSilencer(0)
	self:SetActionFinishTime(0)
	self.SavedZoomAfterBolt = nil

	local owner = self:GetOwner()
	if IsValid(owner) and owner:IsPlayer() and SERVER then
		owner:SetFOV(0, 0.1)
	end

	self:UpdateSilencerWorldModel()
	if self.SetWeaponHoldType then
		self:SetWeaponHoldType(self.HoldType)
		self.CurrentAppliedHoldType = self.HoldType
	end
	self:SetHoldType(self.HoldType)

	local drawAct = (self.HasSilencer and self:GetSilenced()) and ACT_VM_DRAW_SILENCED or ACT_VM_DRAW
	local dur = self:PlayCSSViewModelAnim(drawAct, 0.85)

	local deployDelay = math.Clamp(dur * 0.85, 0.45, 1.15)
	self:SetNextPrimaryFire(CurTime() + deployDelay)
	self:SetNextSecondaryFire(CurTime() + deployDelay * 0.7)
	return true
end

function SWEP:Holster()
	self:ResetADS(true)
	self:SetBurstRemaining(0)
	self:SetShotgunReloading(false)
	self:SetCSSReloading(false)
	self:SetPendingSilencer(0)
	self:SetActionFinishTime(0)
	self:SetNextIdleTime(0)
	self.SavedZoomAfterBolt = nil
	return true
end

function SWEP:OnDrop()
	self:ResetADS(true)
	self:SetBurstRemaining(0)
	self:SetShotgunReloading(false)
	self:SetCSSReloading(false)
	self:SetPendingSilencer(0)
	self:SetActionFinishTime(0)
	self:SetNextIdleTime(0)
end

function SWEP:OnRemove()
	if CLIENT and IsValid(self.CLSilencedWM) then
		self.CLSilencedWM:Remove()
		self.CLSilencedWM = nil
	end
end

function SWEP:ResetADS(instant)
	self:SetIronsights(false)
	self:SetZoomStage(0)
	self:SetIronsightsTime(CurTime())
	local owner = self:GetOwner()
	if SERVER and IsValid(owner) and owner:IsPlayer() then
		owner:SetFOV(0, instant and 0.05 or 0.15)
	end
end

function SWEP:SetADSState(enable, zoomStage)
	local wasIron = self:GetIronsights()
	local oldStage = self:GetZoomStage()
	zoomStage = zoomStage or (enable and 1 or 0)

	if wasIron == enable and oldStage == zoomStage then return end

	self:SetIronsights(enable)
	self:SetZoomStage(zoomStage)
	self:SetIronsightsTime(CurTime())

	local owner = self:GetOwner()
	if SERVER and IsValid(owner) and owner:IsPlayer() then
		if not enable or zoomStage == 0 then
			owner:SetFOV(0, 0.16)
		elseif self.ScopeType == "sniper" then
			local fov = self.ScopeZoomFOVs[zoomStage] or 40
			owner:SetFOV(fov, 0.12)
		elseif self.ScopeType == "tactical" then
			owner:SetFOV(self.IronFOV or 50, 0.16)
		else
			owner:SetFOV(self.IronFOV or 68, 0.16)
		end
	end

	if self.ScopeType and (IsFirstTimePredicted() or game.SinglePlayer()) then
		self:EmitSound("Default.Zoom")
	end
end

function SWEP:GetMaxMoveSpeed()
	local base = self.CSSMoveSpeed or 240
	if self:GetIronsights() then
		if self.ScopeType == "sniper" then
			return math.min(base, 150)
		end
		return base * (self.ADSMoveMul or 0.78)
	end
	return base
end

-- Спецдействие оружия: Глушитель (M4A1 / USP) или Смена режима огня (Glock / FAMAS)
function SWEP:TriggerSpecialMode()
	if CurTime() < self:GetNextPrimaryFire() then return false end
	if CurTime() < self:GetActionFinishTime() then return false end
	if self:GetShotgunReloading() or self:GetCSSReloading() or self:GetPendingSilencer() ~= 0 then return false end

	local owner = self:GetOwner()
	if not IsValid(owner) then return false end

	if self.HasSilencer then
		self:ResetADS(false)
		local attach = not self:GetSilenced()
		local dur = self:PlayCSSViewModelAnim(attach and ACT_VM_ATTACH_SILENCER or ACT_VM_DETACH_SILENCER, 2.05)

		local screwSnd = attach and self.SilencerAttachSound or self.SilencerDetachSound
		if screwSnd and (IsFirstTimePredicted() or game.SinglePlayer()) then
			self:EmitSound(screwSnd, 65, 100, 0.9, CHAN_ITEM)
		end

		self:SetPendingSilencer(attach and 1 or 2)
		self:SetActionFinishTime(CurTime() + dur)
		self:SetNextPrimaryFire(CurTime() + dur)
		self:SetNextSecondaryFire(CurTime() + dur)
		return true
	elseif self.HasBurst then
		local newBurst = not self:GetBurstMode()
		self:SetBurstMode(newBurst)
		self.Primary.Automatic = not newBurst and self.DefaultAutomatic or false
		if IsFirstTimePredicted() then
			self:EmitSound("Weapon_SMG1.Special1")
		end
		if SERVER and owner:IsPlayer() then
			local msg = newBurst and "Переключено на очередь по 3 патрона" or (self.DefaultAutomatic and "Переключено на автоматический огонь" or "Переключено на полуавтоматический огонь")
			owner:PrintMessage(HUD_PRINTCENTER, msg)
		end
		self:SetNextPrimaryFire(CurTime() + 0.25)
		self:SetNextSecondaryFire(CurTime() + 0.25)
		return true
	end

	return false
end

function SWEP:SecondaryAttack()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if CurTime() < self:GetActionFinishTime() then return end
	if self:GetShotgunReloading() or self:GetCSSReloading() or self:GetPendingSilencer() ~= 0 then return end

	-- E + ПКМ активирует глушитель или смену режима огня
	if owner:KeyDown(IN_USE) and (self.HasSilencer or self.HasBurst) then
		self:TriggerSpecialMode()
		return
	end

	if not self.HasIronSights then return end

	if self.ScopeType == "sniper" then
		local st = self:GetZoomStage()
		local nextStage = st + 1
		if nextStage > #self.ScopeZoomFOVs then
			self:SetADSState(false, 0)
		else
			self:SetADSState(true, nextStage)
		end
		self:SetNextSecondaryFire(CurTime() + 0.25)
	else
		-- В режиме удержания (css_ads_hold 1) обработает Think; в режиме клика переключаем здесь
		local holdMode = owner:GetInfoNum("css_ads_hold", 0) == 1
		if not holdMode then
			local nextState = not self:GetIronsights()
			self:SetADSState(nextState, nextState and 1 or 0)
			self:SetNextSecondaryFire(CurTime() + 0.22)
		end
	end
end

function SWEP:CalculateDynamicCone()
	local owner = self:GetOwner()
	local cone = self.Primary.Cone or 0.015

	if not IsValid(owner) then return cone end

	-- Бонус точности в прицеле
	if self:GetIronsights() then
		if self.ScopeType == "sniper" then
			cone = cone * 0.08
		elseif self.ScopeType == "tactical" then
			cone = cone * 0.50
		else
			cone = cone * (self.ADSSpreadMul or 0.60)
		end
	elseif self.ScopeType == "sniper" then
		-- Стрельба без прицела (ноускоп) со снайперок в CS:S имеет ощутимый разброс (кроме Scout вблизи)
		cone = math.max(cone, self.UnscopedCone or 0.075)
	end

	-- Присед уменьшает разброс как в CS:S
	if owner:Crouching() and owner:OnGround() then
		cone = cone * 0.68
	end

	-- Штраф за движение
	local vel = owner:GetVelocity()
	local speed2D = vel:Length2D()
	if speed2D > 15 then
		local moveFrac = math.Clamp((speed2D - 15) / 220, 0, 1.35)
		cone = cone + (self.Primary.MoveCone or 0.06) * moveFrac
	end

	-- Штраф в воздухе (у Scout точность сохраняется около верхней точки прыжка!)
	if not owner:OnGround() and owner:GetMoveType() ~= MOVETYPE_NOCLIP then
		if self.JumpAccurate and math.abs(vel.z) < 75 then
			cone = cone + 0.004
		else
			cone = cone + (self.Primary.AirCone or 0.16)
		end
	end

	-- Накопление разброса от зажима (спрея)
	local shots = self:GetShotsFired()
	if shots > 0 then
		cone = cone + math.min(shots * 0.0038, 0.055)
	end

	-- С глушителем на USP/M4A1 кучность первого выстрела чуть выше
	if self.HasSilencer and self:GetSilenced() then
		cone = cone * 0.90
	end

	return math.Clamp(cone, 0.0002, 0.35)
end

-- Система прострелов CS:S (Wallbang сквозь двери, ящики и тонкие преграды)
local PenetrableMats = {
	[MAT_WOOD]      = 1.0,
	[MAT_PLASTIC]   = 1.0,
	[MAT_GLASS]     = 1.2,
	[MAT_GRATE]     = 1.1,
	[MAT_VENT]      = 0.9,
	[MAT_FLESH]     = 0.9,
	[MAT_TILE]      = 0.65,
	[MAT_COMPUTER]  = 0.85,
	[MAT_METAL]     = 0.50,
	[MAT_CONCRETE]  = 0.42,
	[MAT_DIRT]      = 0.55,
}

function SWEP:TryWallbang(attacker, tr, dmginfo, penLeft, baseDamage)
	if penLeft <= 0 then return end
	if tr.HitSky or not tr.HitPos then return end

	local matMul = PenetrableMats[tr.MatType] or 0.35
	local maxDist = (22 + self.PenetrationPower * 22) * matMul
	local dir = tr.Normal

	-- Ищем точку выхода пули с обратной стороны преграды
	local exitPos = nil
	for step = 6, maxDist, 6 do
		local checkPos = tr.HitPos + dir * step
		local contents = util.PointContents(checkPos)
		if bit.band(contents, MASK_SOLID) == 0 then
			local backTr = util.TraceLine({
				start = checkPos,
				endpos = tr.HitPos,
				mask = MASK_SHOT,
				filter = attacker
			})
			exitPos = backTr.HitPos
			break
		end
	end

	if not exitPos then return end

	local thickness = tr.HitPos:Distance(exitPos)
	local dmgKeep = math.Clamp(1 - (thickness / (maxDist * 1.45)), 0.30, 0.82)
	local newDmg = baseDamage * dmgKeep
	if newDmg < 4 then return end

	-- Эффект выходного отверстия
	local eff = EffectData()
	eff:SetOrigin(exitPos)
	eff:SetNormal(-dir)
	util.Effect("Impact", eff)

	local penBullet = {
		Num = 1,
		Src = exitPos + dir * 2,
		Dir = dir,
		Spread = vector_origin,
		Tracer = 0,
		Force = 3,
		Damage = newDmg,
		Attacker = attacker,
		AmmoType = self.Primary.Ammo,
		Callback = function(att, tr2, dmg2)
			dmg2:SetInflictor(self)
			self:TryWallbang(att, tr2, dmg2, penLeft - 1, newDmg)
		end
	}
	attacker:FireBullets(penBullet, true)
end

function SWEP:ShootCSSBullet(coneOverride)
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	local isSuppressed = (self.HasSilencer and self:GetSilenced()) or self.IsIntegrallySilenced
	if SERVER and not isSuppressed and GAMEMODE and GAMEMODE.NotifyBotsGunshot then
		GAMEMODE:NotifyBotsGunshot(owner)
	end
	local cone = coneOverride or self:CalculateDynamicCone()
	local numShots = self.Primary.NumShots or 1
	local dmg = self.Primary.Damage or 30
	if self.HasSilencer and self:GetSilenced() and self.SilencedDamage then
		dmg = self.SilencedDamage
	end

	-- Защита от C++ NextBotPlayerBody::Upkeep: боты ВСЕГДА стреляют строго по своему AI_ViewAngles, а не в пол!
	local punch = owner:IsPlayer() and owner:GetViewPunchAngles() or angle_zero
	local baseEye = (SERVER and owner:IsBot() and owner.AI_ViewAngles) and owner.AI_ViewAngles or owner:EyeAngles()
	local punchMul = owner:IsBot() and 0.60 or 1.65
	local shootAng = baseEye + punch * punchMul
	local dir = shootAng:Forward()

	local bullet = {
		Num = numShots,
		Src = owner:GetShootPos(),
		Dir = dir,
		Spread = Vector(cone, cone, 0),
		Tracer = isSuppressed and 0 or 3,
		Force = math.max(4, dmg * 0.2),
		Damage = dmg,
		AmmoType = self.Primary.Ammo,
		Callback = function(att, tr, dmginfo)
			dmginfo:SetInflictor(self)
			if self.PenetrationPower and self.PenetrationPower > 0 and numShots == 1 then
				self:TryWallbang(att, tr, dmginfo, self.PenetrationPower, dmg)
			end
		end
	}

	owner:FireBullets(bullet)

	-- Анимация выстрела (с поддержкой глушителя и парных пистолетов Dual Elites)
	if self.HasSilencer and self:GetSilenced() then
		self:PlayCSSViewModelAnim(ACT_VM_PRIMARYATTACK_SILENCED, 0.35)
	elseif self.DualAlternating then
		self.LeftGunNext = not self.LeftGunNext
		self:PlayCSSViewModelAnim(self.LeftGunNext and ACT_VM_PRIMARYATTACK or ACT_VM_SECONDARYATTACK, 0.35)
	else
		self:PlayCSSViewModelAnim(ACT_VM_PRIMARYATTACK, 0.35)
	end

	if not isSuppressed then
		owner:MuzzleFlash()
	end
	if IsFirstTimePredicted() then
		local fxCvar = GetConVar("css_muzzle_fx")
		if not fxCvar or fxCvar:GetBool() then
			local fx = EffectData()
			fx:SetEntity(self)
			fx:SetOrigin(owner:GetShootPos())
			fx:SetStart(dir)
			fx:SetFlags(isSuppressed and 1 or 0)
			fx:SetScale(numShots > 1 and 2 or 1)
			util.Effect("css_muzzle_brass", fx)
		end
	end
	owner:SetAnimation(PLAYER_ATTACK1)
	if owner.DoAttackEvent then
		owner:DoAttackEvent()
	end
end

function SWEP:ApplyCSSRecoil()
	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:IsPlayer() then return end

	local shots = self:GetShotsFired()
	local rec = self.Primary.Recoil or 1.2
	local side = self.Primary.SideRecoil or 0.5

	if self:GetIronsights() then
		rec = rec * (self.ADSRecoilMul or 0.78)
		side = side * (self.ADSRecoilMul or 0.78)
	end
	if owner:Crouching() then
		rec = rec * 0.82
		side = side * 0.82
	end
	if self.HasSilencer and self:GetSilenced() then
		rec = rec * 0.88
	end

	-- Классический Т-образный паттерн CS:S: первые пули идут вверх, затем увод влево-вправо
	local upKick = rec * math.Clamp(0.75 + shots * 0.14, 0.75, 1.85)
	local yawSign = 0
	if shots >= 5 then
		local phase = math.floor((shots - 5) / 4) % 2
		yawSign = (phase == 0) and 1 or -1
	end
	local randYaw = util.SharedRandom("css_recoil_" .. self:EntIndex(), -0.35, 0.35, shots + math.floor(CurTime() * 10))
	local sideKick = side * (yawSign * 0.85 + randYaw)

	if owner:IsBot() then
		owner:ViewPunch(Angle(-upKick * 0.35, sideKick * 0.30, 0))
		return
	end

	owner:ViewPunch(Angle(-upKick * 0.75, sideKick * 0.65, 0))

	if (game.SinglePlayer() and SERVER) or (not game.SinglePlayer() and CLIENT and IsFirstTimePredicted()) then
		local eye = owner:EyeAngles()
		eye.p = math.Clamp(eye.p - upKick * 0.55, -89, 89)
		eye.y = eye.y + sideKick * 0.45
		owner:SetEyeAngles(eye)
	end
end

function SWEP:CanFireCSS()
	if CurTime() < self:GetActionFinishTime() then return false end
	if self:GetCSSReloading() or self:GetPendingSilencer() ~= 0 then return false end

	-- Во время фризтайма CS:S стрелять нельзя
	if GetGlobalInt("CSS_RoundState", ROUND_ACTIVE) == ROUND_FREEZE then
		return false
	end

	if self:Clip1() <= 0 then
		self:EmitSound(self.Primary.EmptySound)
		self:SetNextPrimaryFire(CurTime() + 0.25)
		return false
	end

	return true
end

function SWEP:GetFireDelay()
	if self:GetIronsights() and self.ZoomedDelay then
		return self.ZoomedDelay
	end
	return self.Primary.Delay
end

function SWEP:PrimaryAttack()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	-- Прерывание поштучной зарядки дробовика выстрелом!
	if self:GetShotgunReloading() and self:Clip1() > 0 then
		self:SetShotgunReloading(false)
		self:SetActionFinishTime(0)
	end

	if not self:CanFireCSS() then return end

	-- Если включён режим очереди по 3 патрона (Glock / FAMAS)
	if self.HasBurst and self:GetBurstMode() then
		self:FireSingleRound(self:CalculateDynamicCone() * 0.8)
		local toQueue = math.min((self.BurstShots or 3) - 1, self:Clip1())
		self:SetBurstRemaining(toQueue)
		self:SetNextBurstShot(CurTime() + (self.BurstDelay or 0.065))
		self:SetNextPrimaryFire(CurTime() + (self.BurstCooldown or 0.42))
		return
	end

	self:FireSingleRound()
	self:SetNextPrimaryFire(CurTime() + self:GetFireDelay())

	-- Болтовки (AWP / Scout): выход из зума на время передёргивания затвора и возврат зума как в CS:S!
	if self.BoltAction and self:GetIronsights() then
		local prevStage = self:GetZoomStage()
		self:SetADSState(false, 0)
		self.SavedZoomAfterBolt = prevStage
		self.RestoreBoltZoomAt = CurTime() + math.max(0.4, self:GetFireDelay() - 0.12)
	end
end

function SWEP:FireSingleRound(coneOverride)
	if self:Clip1() <= 0 then return end

	local isSuppressed = (self.HasSilencer and self:GetSilenced()) or self.IsIntegrallySilenced
	local snd = self.Primary.Sound
	if self.HasSilencer and self:GetSilenced() and self.Primary.SilencedSound then
		snd = self.Primary.SilencedSound
	end
	local sndLvl = isSuppressed and (self.SilencedSoundLevel or 64) or 85
	self:EmitSound(snd, sndLvl, 100, 1.0, CHAN_WEAPON)

	if CurTime() - self:GetLastFireTime() > 0.42 then
		self:SetShotsFired(0)
	end

	self:ShootCSSBullet(coneOverride)
	self:TakePrimaryAmmo(1)
	self:SetShotsFired(self:GetShotsFired() + 1)
	self:SetLastFireTime(CurTime())
	self:ApplyCSSRecoil()
end

function SWEP:Reload()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if CurTime() < self:GetActionFinishTime() then return end
	if self:GetCSSReloading() or self:GetPendingSilencer() ~= 0 then return end

	-- E + R переключает глушитель / режим стрельбы!
	if owner:KeyDown(IN_USE) and (self.HasSilencer or self.HasBurst) then
		if not self.NextSpecialCombo or CurTime() >= self.NextSpecialCombo then
			self.NextSpecialCombo = CurTime() + 0.45
			self:TriggerSpecialMode()
		end
		return
	end

	if self:Clip1() >= self.Primary.ClipSize then return end
	if owner:GetAmmoCount(self.Primary.Ammo) <= 0 then return end

	-- Поштучная дозарядка помповых и полуавтоматических дробовиков (M3 / XM1014)
	if self.ShotgunReload then
		if self:GetShotgunReloading() then return end
		self:ResetADS(false)
		local dur = self:PlayCSSViewModelAnim(ACT_SHOTGUN_RELOAD_START, 0.45)
		owner:SetAnimation(PLAYER_RELOAD)
		self:SetShotgunReloading(true)
		self:SetActionFinishTime(CurTime() + dur)
		self:SetNextPrimaryFire(CurTime() + 0.35)
		return
	end

	-- Полноценная сетевая перезарядка магазинов с точной поддержкой глушителя (ACT_VM_RELOAD_SILENCED / ACT_VM_RELOAD)!
	self:ResetADS(false)
	self.SavedZoomAfterBolt = nil
	self:SetBurstRemaining(0)
	self:SetShotsFired(0)

	local reloadAct = (self.HasSilencer and self:GetSilenced()) and ACT_VM_RELOAD_SILENCED or ACT_VM_RELOAD
	local reloadDur = self:PlayCSSViewModelAnim(reloadAct, self.ReloadDuration or 2.55)
	owner:SetAnimation(PLAYER_RELOAD)
	if owner.DoReloadEvent then
		owner:DoReloadEvent()
	end

	self:SetCSSReloading(true)
	self:SetActionFinishTime(CurTime() + reloadDur)
	self:SetNextPrimaryFire(CurTime() + reloadDur)
	self:SetNextSecondaryFire(CurTime() + reloadDur)
end

function SWEP:Think()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	local now = CurTime()

	-- 1. Завершение накручивания / скручивания глушителя (M4A1 / USP)
	if self:GetPendingSilencer() ~= 0 and now >= self:GetActionFinishTime() then
		local attach = (self:GetPendingSilencer() == 1)
		self:SetSilenced(attach)
		self:SetPendingSilencer(0)
		self:SetActionFinishTime(0)
		self:UpdateSilencerWorldModel()
		self:PlayCSSViewModelAnim(attach and ACT_VM_IDLE_SILENCED or ACT_VM_IDLE, 3.0)
	end

	-- 2. Завершение магазинной перезарядки
	if self:GetCSSReloading() and now >= self:GetActionFinishTime() then
		self:SetCSSReloading(false)
		self:SetActionFinishTime(0)

		local needed = self.Primary.ClipSize - self:Clip1()
		local avail  = owner:GetAmmoCount(self.Primary.Ammo)
		local take   = math.min(needed, avail)
		if take > 0 then
			owner:RemoveAmmo(take, self.Primary.Ammo, false)
			self:SetClip1(self:Clip1() + take)
		end

		self:PlayCSSViewModelAnim((self.HasSilencer and self:GetSilenced()) and ACT_VM_IDLE_SILENCED or ACT_VM_IDLE, 3.0)
	end

	-- 3. Удержание правильной стойки покоя с глушителем (ACT_VM_IDLE_SILENCED), чтобы C++ не сбрасывал в idle_unsil!
	if self.HasSilencer and self:GetSilenced()
		and self:GetPendingSilencer() == 0
		and not self:GetCSSReloading()
		and not self:GetShotgunReloading()
		and now >= self:GetActionFinishTime()
		and self:GetNextIdleTime() > 0
		and now >= self:GetNextIdleTime() then
		self:SendWeaponAnim(ACT_VM_IDLE_SILENCED)
		self:SetNextIdleTime(now + 3.2)
	end

	-- 4. Поштучная дозарядка дробовика
	if self.ShotgunReload and self:GetShotgunReloading() and now >= self:GetActionFinishTime() then
		if self:Clip1() >= self.Primary.ClipSize or owner:GetAmmoCount(self.Primary.Ammo) <= 0 then
			self:SetShotgunReloading(false)
			self:SetActionFinishTime(0)
			local fin = self:PlayCSSViewModelAnim(ACT_SHOTGUN_RELOAD_FINISH, 0.45)
			self:SetNextPrimaryFire(now + fin * 0.7)
		else
			owner:RemoveAmmo(1, self.Primary.Ammo, false)
			self:SetClip1(self:Clip1() + 1)
			local shellDur = self.ShellReloadTime or self:PlayCSSViewModelAnim(ACT_VM_RELOAD, 0.45)
			if self.ShellReloadTime then
				self:PlayCSSViewModelAnim(ACT_VM_RELOAD, self.ShellReloadTime)
			end
			self:SetActionFinishTime(now + shellDur)
		end
	end

	-- 5. Дострел очереди по 3 патрона (Glock-18 / FAMAS)
	if self:GetBurstRemaining() > 0 and now >= self:GetNextBurstShot() then
		if self:Clip1() > 0 then
			self:FireSingleRound(self:CalculateDynamicCone() * 0.9)
			self:SetBurstRemaining(self:GetBurstRemaining() - 1)
			self:SetNextBurstShot(now + (self.BurstDelay or 0.065))
		else
			self:SetBurstRemaining(0)
		end
	end

	-- 6. Возврат зума болтовки после перезарядки затвора
	if self.SavedZoomAfterBolt and self.RestoreBoltZoomAt and now >= self.RestoreBoltZoomAt then
		local stage = self.SavedZoomAfterBolt
		self.SavedZoomAfterBolt = nil
		self.RestoreBoltZoomAt = nil
		if self:Clip1() > 0 then
			self:SetADSState(true, stage)
		end
	end

	-- 7. Спад счётчика спрея при паузе в стрельбе
	if self:GetShotsFired() > 0 and now - self:GetLastFireTime() > 0.28 then
		if not self.NextDecayTick or now >= self.NextDecayTick then
			self.NextDecayTick = now + 0.09
			self:SetShotsFired(math.max(0, self:GetShotsFired() - 1))
		end
	end

	-- 8. Поддержка прицеливания по удержанию ПКМ (css_ads_hold 1) только для живых игроков (не тратим CPU на GetInfoNum у ботов!)
	if self.HasIronSights and self.ScopeType ~= "sniper" and owner:IsPlayer() and not owner:IsBot() then
		if (owner.NextADSHoldPoll or 0) <= now then
			owner.NextADSHoldPoll = now + 0.5
			owner.CachedADSHold = (owner:GetInfoNum("css_ads_hold", 0) == 1)
		end
		if owner.CachedADSHold
			and now >= self:GetActionFinishTime()
			and not self:GetShotgunReloading()
			and not self:GetCSSReloading()
			and self:GetPendingSilencer() == 0 then
			local wantsADS = owner:KeyDown(IN_ATTACK2) and not owner:KeyDown(IN_USE)
			if wantsADS ~= self:GetIronsights() then
				self:SetADSState(wantsADS, wantsADS and 1 or 0)
			end
		end
	end
end

if CLIENT then
	SWEP.ADSBlend = 0

	-- Отрисовка 3D-модели с глушителем от 3-го лица и на земле (без пересброса SetParent на каждом кадре!)
	function SWEP:DrawWorldModel()
		if self.HasSilencer and self:GetSilenced() and self.WorldModelSilenced then
			if not IsValid(self.CLSilencedWM) then
				self.CLSilencedWM = ClientsideModel(self.WorldModelSilenced, RENDERGROUP_OPAQUE)
				if IsValid(self.CLSilencedWM) then
					self.CLSilencedWM:SetNoDraw(true)
				end
			end
			local wm = self.CLSilencedWM
			if IsValid(wm) then
				local owner = self:GetOwner()
				if IsValid(owner) then
					if wm:GetParent() ~= owner then
						wm:SetParent(owner)
						wm:AddEffects(EF_BONEMERGE)
					end
					wm:DrawModel()
					return
				else
					if IsValid(wm:GetParent()) then
						wm:SetParent(NULL)
						wm:RemoveEffects(EF_BONEMERGE)
					end
					wm:SetPos(self:GetPos())
					wm:SetAngles(self:GetAngles())
					wm:SetupBones()
					wm:DrawModel()
					return
				end
			end
		end
		self:DrawModel()
	end

	function SWEP:AdjustMouseSensitivity()
		if not self:GetIronsights() then return nil end
		if self.ScopeType == "sniper" then
			local st = self:GetZoomStage()
			return (st >= 2) and 0.22 or 0.48
		elseif self.ScopeType == "tactical" then
			return 0.62
		end
		return 0.78
	end

	function SWEP:PreDrawViewModel(vm, wep, ply)
		local lp = LocalPlayer()
		if not IsValid(lp) or (not lp:Alive() and lp:GetObserverMode() ~= OBS_MODE_IN_EYE) then
			return true
		end
		-- Скрываем 3D-модель оружия в снайперской и голографической оптике (AUG / SG552 / P90), чтобы глухой меш 2004 года не закрывал линзу!
		if self:GetIronsights() then
			if self.ScopeType == "sniper" or (self.ScopeType == "tactical" and (self.ADSBlend or 0) >= 0.52) then
				render.SetBlend(0)
				return true
			end
		end
	end

	function SWEP:PostDrawViewModel(vm, wep, ply)
		if self:GetIronsights() then
			if self.ScopeType == "sniper" or (self.ScopeType == "tactical" and (self.ADSBlend or 0) >= 0.52) then
				render.SetBlend(1)
			end
		end
	end

	function SWEP:GetViewModelPosition(pos, ang)
		local target = (self:GetIronsights() and self.HasIronSights) and 1 or 0
		local speed = 1 / math.max(0.05, self.IronSightTime or 0.18)
		self.ADSBlend = math.Approach(self.ADSBlend or 0, target, FrameTime() * speed)

		local t = self.ADSBlend
		-- Плавная S-кривая (SmoothStep)
		local mul = t * t * (3 - 2 * t)

		self.SwayScale = Lerp(mul, 1.0, 0.20)
		self.BobScale  = Lerp(mul, 1.0, 0.12)

		if mul <= 0.001 then
			return pos, ang
		end

		local offset = self.TunerPosOverride or self.IronSightsPos or vector_origin
		local rot    = self.TunerAngOverride or self.IronSightsAng or vector_origin

		local lowered = GetConVar("css_ironsights_lowered")
		if lowered and lowered:GetBool() and not self.ScopeType then
			offset = offset + Vector(0, 0, -1.35)
		end

		ang = Angle(ang.p, ang.y, ang.r)
		ang:RotateAroundAxis(ang:Right(),   rot.x * mul)
		ang:RotateAroundAxis(ang:Up(),      rot.y * mul)
		ang:RotateAroundAxis(ang:Forward(), rot.z * mul)

		pos = pos + offset.x * ang:Right()   * mul
		pos = pos + offset.y * ang:Forward() * mul
		pos = pos + offset.z * ang:Up()      * mul

		return pos, ang
	end

	-- Отрисовка гладкого векторного кольца/дуги без внешних текстур (никогда не белеет на Android GLES и ПК!)
	local function DrawRingArc(cx, cy, rInner, rOuter, degStart, degEnd, segs, r, g, b, a)
		draw.NoTexture()
		surface.SetDrawColor(r, g, b, a)
		local aStart = math.rad(degStart)
		local aEnd   = math.rad(degEnd)
		local step   = (aEnd - aStart) / segs
		for i = 0, segs - 1 do
			local a1 = aStart + i * step
			local a2 = a1 + step
			local c1, s1 = math.cos(a1), math.sin(a1)
			local c2, s2 = math.cos(a2), math.sin(a2)
			surface.DrawPoly({
				{ x = cx + c1 * rInner, y = cy + s1 * rInner },
				{ x = cx + c1 * rOuter, y = cy + s1 * rOuter },
				{ x = cx + c2 * rOuter, y = cy + s2 * rOuter },
				{ x = cx + c2 * rInner, y = cy + s2 * rInner },
			})
		end
	end

	local function DrawScopeMaskCircle(cx, cy, radius, screenW, screenH)
		-- 100% глухая чёрная маска вокруг круглой линзы (БЕЗ материала gmod/scope, который давал белые квадраты по углам!)
		draw.NoTexture()
		surface.SetDrawColor(0, 0, 0, 255)

		-- Боковые и верхние/нижние поля экрана (включая ультраширокие экраны смартфонов 20:9 / 21:9)
		local leftEdge  = cx - radius
		local rightEdge = cx + radius
		local topEdge   = cy - radius
		local botEdge   = cy + radius

		if leftEdge > 0 then surface.DrawRect(0, 0, leftEdge + 2, screenH) end
		if rightEdge < screenW then surface.DrawRect(rightEdge - 2, 0, screenW - rightEdge + 4, screenH) end
		if topEdge > 0 then surface.DrawRect(0, 0, screenW, topEdge + 2) end
		if botEdge < screenH then surface.DrawRect(0, botEdge - 2, screenW, screenH - botEdge + 4) end

		local outerR = math.ceil(radius * 1.48)
		DrawRingArc(cx, cy, radius, outerR, 0, 360, 72, 0, 0, 0, 255)

		-- Плавное оптическое затемнение по внутреннему краю линзы (чистая геометрия, 0 белых артефактов!)
		DrawRingArc(cx, cy, radius - 5,  radius + 1, 0, 360, 64, 0, 0, 0, 220)
		DrawRingArc(cx, cy, radius - 12, radius - 5, 0, 360, 64, 0, 0, 0, 130)
		DrawRingArc(cx, cy, radius - 22, radius - 12, 0, 360, 64, 0, 0, 0, 60)
		DrawRingArc(cx, cy, radius - 34, radius - 22, 0, 360, 64, 0, 0, 0, 22)
	end

	function SWEP:DrawSniperOverlay(w, h)
		local cx, cy = math.floor(w * 0.5), math.floor(h * 0.5)
		local size = math.floor(h * 0.90)
		local radius = math.floor(size * 0.5)

		-- Перекрестие снайперского прицела CS:S (с динамическим размытием при движении!)
		local owner = self:GetOwner()
		local vel = IsValid(owner) and owner:GetVelocity():Length2D() or 0
		local blur = math.Clamp(vel / 180, 0, 1)

		draw.NoTexture()
		if blur > 0.15 then
			local spreadPx = math.max(2, math.floor(blur * 12))
			surface.SetDrawColor(0, 0, 0, 155)
			surface.DrawRect(cx - spreadPx, cy - radius, spreadPx * 2, radius * 2)
			surface.DrawRect(cx - radius, cy - spreadPx, radius * 2, spreadPx * 2)
		else
			-- Тонкие прицельные нити CS:S
			surface.SetDrawColor(0, 0, 0, 255)
			surface.DrawRect(cx - radius, cy, radius * 2, 1)
			surface.DrawRect(cx, cy - radius, 1, radius * 2)

			-- Толстые внешние направляющие (Mil-Dot стиль AWP / Scout CS:S)
			local outerBar = math.floor(radius * 0.44)
			local innerStart = math.floor(radius * 0.56)
			surface.DrawRect(cx - radius, cy - 2, outerBar, 5)
			surface.DrawRect(cx + innerStart, cy - 2, outerBar, 5)
			surface.DrawRect(cx - 2, cy - radius, 5, outerBar)
			surface.DrawRect(cx - 2, cy + innerStart, 5, outerBar)

			-- Деления Mil-Dot вдоль центральной части сетки
			for step = 1, 4 do
				local d = math.floor(radius * 0.11 * step)
				surface.DrawRect(cx - d, cy - 2, 2, 5)
				surface.DrawRect(cx + d, cy - 2, 2, 5)
				surface.DrawRect(cx - 2, cy + d, 5, 2)
			end

			-- Чёткая рубиновая точка в центре перекрестия
			surface.SetDrawColor(255, 42, 42, 235)
			surface.DrawRect(cx - 1, cy - 1, 3, 3)
		end

		-- Чисто чёрная круглая бленда вокруг прицела + матовый металлический обод
		DrawScopeMaskCircle(cx, cy, radius, w, h)
		surface.DrawCircle(cx, cy, radius, 26, 28, 32, 255)
		surface.DrawCircle(cx, cy, radius + 1, 12, 13, 16, 255)
	end

	-- Полноценные голографические прицелы для P90 (EOTech), Steyr AUG и Krieg SG 552!
	function SWEP:DrawTacticalOverlay(w, h)
		local cx, cy = math.floor(w * 0.5), math.floor(h * 0.5)
		local blend = math.Clamp(((self.ADSBlend or 1) - 0.50) / 0.50, 0, 1)
		if blend <= 0.02 then return end

		local owner = self:GetOwner()
		local swayX, swayY = 0, 0
		if IsValid(owner) then
			local vel = owner:GetVelocity()
			local right = owner:EyeAngles():Right()
			local sideVel = vel:Dot(right)
			swayX = math.Clamp(-sideVel * 0.022, -7, 7)
			swayY = math.Clamp(vel.z * 0.018, -6, 6)
		end

		local rx = math.floor(cx + swayX)
		local ry = math.floor(cy + swayY)
		local style = self.HoloStyle or "aug"
		local aMul = blend

		draw.NoTexture()

		-- Мягкое периферийное затемнение по краям экрана при фокусировке взгляда в голограф
		local vig = math.floor(58 * aMul)
		local edgeW = math.floor(w * 0.09)
		local edgeH = math.floor(h * 0.09)
		surface.SetDrawColor(0, 0, 0, vig)
		surface.DrawRect(0, 0, edgeW, h)
		surface.DrawRect(w - edgeW, 0, edgeW, h)
		surface.DrawRect(edgeW, 0, w - edgeW * 2, edgeH)
		surface.DrawRect(edgeW, h - edgeH, w - edgeW * 2, edgeH)

		if style == "p90" then
			-- ====================================================================
			-- P90: Прямоугольный тактический голограф (EOTech / Ring-Sight)
			-- ====================================================================
			local winW  = math.floor(h * 0.44)
			local winH  = math.floor(h * 0.31)
			local frameT = math.max(12, math.floor(h * 0.026))
			local x0 = cx - math.floor(winW * 0.5)
			local y0 = cy - math.floor(winH * 0.5)

			-- Антибликовое голубоватое стекло голографа
			surface.SetDrawColor(95, 205, 255, math.floor(11 * aMul))
			surface.DrawRect(x0, y0, winW, winH)
			-- Лёгкая внутренняя тень под козырьком корпуса
			surface.SetDrawColor(0, 0, 0, math.floor(95 * aMul))
			surface.DrawRect(x0, y0, winW, math.max(4, math.floor(frameT * 0.35)))
			surface.DrawRect(x0, y0 + winH - math.max(3, math.floor(frameT * 0.25)), winW, math.max(3, math.floor(frameT * 0.25)))

			-- Бронированный матово-чёрный кожух EOTech с защитными «ушами» и нижним креплением на планку Пикатинни
			local bodyA = math.floor(248 * aMul)
			draw.RoundedBox(12, x0 - frameT - 6, y0 - frameT - 4, winW + (frameT + 6) * 2, frameT + 6, Color(16, 18, 22, bodyA))
			draw.RoundedBox(10, x0 - frameT - 6, y0 + winH - 2, winW + (frameT + 6) * 2, frameT + 14, Color(14, 16, 20, bodyA))
			surface.SetDrawColor(16, 18, 22, bodyA)
			surface.DrawRect(x0 - frameT - 6, y0 - 2, frameT + 6, winH + 4)
			surface.DrawRect(x0 + winW, y0 - 2, frameT + 6, winH + 4)

			-- Нижняя база крепления к ресиверу P90
			local mountW = math.floor(winW * 0.78)
			draw.RoundedBox(8, cx - math.floor(mountW * 0.5), y0 + winH + frameT + 6, mountW, math.floor(h * 0.16), Color(11, 13, 16, bodyA))

			-- Тонкий металлический внутренний кант окна
			surface.SetDrawColor(46, 52, 60, math.floor(220 * aMul))
			surface.DrawOutlinedRect(x0 - 1, y0 - 1, winW + 2, winH + 2, 2)
			surface.SetDrawColor(28, 32, 38, math.floor(200 * aMul))
			surface.DrawOutlinedRect(x0 - frameT - 6, y0 - frameT - 4, winW + (frameT + 6) * 2, winH + frameT * 2 + 16, 2)

			-- ГОЛОГРАФИЧЕСКАЯ СЕТКА EOTech (кольцо 68 MOA + 4 засечки + центральная лазерная точка 1 MOA!)
			local ringR = math.max(24, math.floor(h * 0.048))
			-- Тёмная контрастная подложка (чтобы лазер идеально читался даже на белом песке de_dust2!)
			DrawRingArc(rx, ry, ringR - 2, ringR + 3, 0, 360, 48, 0, 0, 0, math.floor(145 * aMul))
			-- Мягкий ореол свечения красного лазера
			DrawRingArc(rx, ry, ringR - 4, ringR + 5, 0, 360, 48, 255, 30, 45, math.floor(52 * aMul))
			-- Яркое ядро голографического кольца
			DrawRingArc(rx, ry, ringR - 1, ringR + 1.4, 0, 360, 48, 255, 58, 68, math.floor(245 * aMul))

			-- 4 внешние засечки EOTech (12, 3, 6, 9 часов)
			local tickLen = math.max(7, math.floor(h * 0.012))
			surface.SetDrawColor(0, 0, 0, math.floor(155 * aMul))
			surface.DrawRect(rx - ringR - tickLen - 1, ry - 2, tickLen + 3, 4)
			surface.DrawRect(rx + ringR - 1, ry - 2, tickLen + 3, 4)
			surface.DrawRect(rx - 2, ry - ringR - tickLen - 1, 4, tickLen + 3)
			surface.DrawRect(rx - 2, ry + ringR - 1, 4, tickLen + 3)

			surface.SetDrawColor(255, 62, 72, math.floor(245 * aMul))
			surface.DrawRect(rx - ringR - tickLen, ry - 1, tickLen + 1, 2)
			surface.DrawRect(rx + ringR, ry - 1, tickLen + 1, 2)
			surface.DrawRect(rx - 1, ry - ringR - tickLen, 2, tickLen + 1)
			surface.DrawRect(rx - 1, ry + ringR, 2, tickLen + 1)

			-- Центральная точка 1 MOA
			surface.SetDrawColor(0, 0, 0, math.floor(170 * aMul))
			surface.DrawRect(rx - 3, ry - 3, 6, 6)
			surface.SetDrawColor(255, 35, 45, math.floor(95 * aMul))
			surface.DrawRect(rx - 4, ry - 4, 8, 8)
			surface.SetDrawColor(255, 70, 80, math.floor(250 * aMul))
			surface.DrawRect(rx - 2, ry - 2, 4, 4)
			surface.SetDrawColor(255, 225, 225, math.floor(255 * aMul))
			surface.DrawRect(rx - 1, ry - 1, 2, 2)

		elseif style == "sg552" then
			-- ====================================================================
			-- SG 552: Тактический штурмовой голограф Krieg (Красно-янтарный шеврон + сегментное кольцо)
			-- ====================================================================
			local lensR  = math.floor(h * 0.235)
			local rimOut = lensR + math.max(16, math.floor(h * 0.032))

			-- Рубиново-янтарное просветление линзы
			DrawRingArc(cx, cy, 0, lensR, 0, 360, 48, 255, 130, 60, math.floor(8 * aMul))
			DrawRingArc(cx, cy, lensR - 12, lensR, 0, 360, 56, 0, 0, 0, math.floor(110 * aMul))

			-- Круглый бронированный тубус прицела SG 552 + боковые зажимы и нижняя стойка
			local bodyA = math.floor(248 * aMul)
			surface.SetDrawColor(13, 15, 19, bodyA)
			surface.DrawRect(cx - math.floor(lensR * 0.36), cy + lensR + 4, math.floor(lensR * 0.72), math.floor(h * 0.24))
			draw.RoundedBox(8, cx - rimOut - 12, cy - 22, 18, 44, Color(20, 23, 28, bodyA))
			draw.RoundedBox(8, cx + rimOut - 6,  cy - 22, 18, 44, Color(20, 23, 28, bodyA))
			draw.RoundedBox(6, cx - 20, cy - rimOut - 10, 40, 16, Color(22, 25, 30, bodyA))

			DrawRingArc(cx, cy, lensR, rimOut, 0, 360, 64, 16, 18, 22, bodyA)
			DrawRingArc(cx, cy, rimOut - 3, rimOut, 0, 360, 64, 42, 46, 54, math.floor(220 * aMul))
			DrawRingArc(cx, cy, lensR - 2, lensR + 1, 0, 360, 64, 38, 42, 48, math.floor(235 * aMul))

			-- СЕТКА SG 552: 4 дуги голографического кольца + острый центральный шеврон (^) точно на точке попадания!
			local retR = math.max(28, math.floor(h * 0.054))
			local arcs = { { -68, -22 }, { 22, 68 }, { 112, 158 }, { 202, 248 } }
			for _, ar in ipairs(arcs) do
				DrawRingArc(rx, ry, retR - 2, retR + 3, ar[1] - 1, ar[2] + 1, 14, 0, 0, 0, math.floor(150 * aMul))
				DrawRingArc(rx, ry, retR - 4, retR + 5, ar[1], ar[2], 14, 255, 70, 20, math.floor(55 * aMul))
				DrawRingArc(rx, ry, retR - 1, retR + 1.5, ar[1], ar[2], 14, 255, 95, 35, math.floor(245 * aMul))
			end

			-- Горизонтальные дальномерные штрихи
			local barGap = retR + 6
			local barLen = math.max(14, math.floor(h * 0.022))
			surface.SetDrawColor(0, 0, 0, math.floor(155 * aMul))
			surface.DrawRect(rx - barGap - barLen - 1, ry - 2, barLen + 2, 4)
			surface.DrawRect(rx + barGap - 1, ry - 2, barLen + 2, 4)
			surface.SetDrawColor(255, 95, 35, math.floor(235 * aMul))
			surface.DrawRect(rx - barGap - barLen, ry - 1, barLen, 2)
			surface.DrawRect(rx + barGap, ry - 1, barLen, 2)

			-- Центральный шеврон ACOG/Holo (вершина шеврона строго в rx, ry!)
			local chevLen = math.max(9, math.floor(h * 0.013))
			for s = 0, chevLen do
				surface.SetDrawColor(0, 0, 0, math.floor(170 * aMul))
				surface.DrawRect(rx - s - 2, ry + s - 1, 4, 4)
				surface.DrawRect(rx + s - 1, ry + s - 1, 4, 4)
			end
			for s = 0, chevLen do
				surface.SetDrawColor(255, 85, 30, math.floor(250 * aMul))
				surface.DrawRect(rx - s - 1, ry + s, 2, 2)
				surface.DrawRect(rx + s,     ry + s, 2, 2)
			end
			-- Сверхъяркая вершина шеврона + нижние баллистические риски
			surface.SetDrawColor(255, 230, 195, math.floor(255 * aMul))
			surface.DrawRect(rx - 1, ry - 1, 2, 2)

			surface.SetDrawColor(255, 95, 35, math.floor(215 * aMul))
			surface.DrawRect(rx - 4, ry + chevLen + 9, 8, 2)
			surface.DrawRect(rx - 3, ry + chevLen + 17, 6, 2)

		else
			-- ====================================================================
			-- Steyr AUG: Интегрированный круговой голограф Bullpup (Изумрудно-зелёный лазер!)
			-- ====================================================================
			local lensR  = math.floor(h * 0.24)
			local rimOut = lensR + math.max(15, math.floor(h * 0.030))

			-- Изумрудное антибликовое покрытие линзы
			DrawRingArc(cx, cy, 0, lensR, 0, 360, 48, 70, 255, 130, math.floor(8 * aMul))
			DrawRingArc(cx, cy, lensR - 12, lensR, 0, 360, 56, 0, 0, 0, math.floor(110 * aMul))

			-- Интегрированный тубус прицела Steyr AUG + верхний целик резервного прицела на корпусе
			local bodyA = math.floor(248 * aMul)
			surface.SetDrawColor(13, 15, 18, bodyA)
			surface.DrawRect(cx - math.floor(lensR * 0.42), cy + lensR + 4, math.floor(lensR * 0.84), math.floor(h * 0.24))
			draw.RoundedBox(6, cx - 16, cy - rimOut - 9, 32, 14, Color(20, 24, 28, bodyA))

			DrawRingArc(cx, cy, lensR, rimOut, 0, 360, 64, 17, 20, 24, bodyA)
			DrawRingArc(cx, cy, rimOut - 3, rimOut, 0, 360, 64, 44, 50, 58, math.floor(220 * aMul))
			DrawRingArc(cx, cy, lensR - 2, lensR + 1, 0, 360, 64, 36, 42, 48, math.floor(235 * aMul))

			-- ГОЛОГРАФИЧЕСКАЯ СЕТКА Steyr AUG (изумрудно-зелёное кольцо Bullpup + направляющие + центральная лазерная точка!)
			local ringR = math.max(24, math.floor(h * 0.046))
			DrawRingArc(rx, ry, ringR - 2, ringR + 3, 0, 360, 48, 0, 0, 0, math.floor(150 * aMul))
			DrawRingArc(rx, ry, ringR - 4, ringR + 5, 0, 360, 48, 40, 255, 95, math.floor(52 * aMul))
			DrawRingArc(rx, ry, ringR - 1, ringR + 1.4, 0, 360, 48, 65, 255, 115, math.floor(245 * aMul))

			-- Боковые и нижняя направляющие нити AUG
			local lineGap = ringR + 5
			local lineLen = math.max(16, math.floor(h * 0.028))
			surface.SetDrawColor(0, 0, 0, math.floor(155 * aMul))
			surface.DrawRect(rx - lineGap - lineLen - 1, ry - 2, lineLen + 2, 4)
			surface.DrawRect(rx + lineGap - 1, ry - 2, lineLen + 2, 4)
			surface.DrawRect(rx - 2, ry + lineGap - 1, 4, lineLen + 2)

			surface.SetDrawColor(65, 255, 115, math.floor(235 * aMul))
			surface.DrawRect(rx - lineGap - lineLen, ry - 1, lineLen, 2)
			surface.DrawRect(rx + lineGap, ry - 1, lineLen, 2)
			surface.DrawRect(rx - 1, ry + lineGap, 2, lineLen)

			-- Центральная лазерная точка AUG
			surface.SetDrawColor(0, 0, 0, math.floor(175 * aMul))
			surface.DrawRect(rx - 3, ry - 3, 6, 6)
			surface.SetDrawColor(40, 255, 95, math.floor(90 * aMul))
			surface.DrawRect(rx - 4, ry - 4, 8, 8)
			surface.SetDrawColor(75, 255, 120, math.floor(250 * aMul))
			surface.DrawRect(rx - 2, ry - 2, 4, 4)
			surface.SetDrawColor(220, 255, 230, math.floor(255 * aMul))
			surface.DrawRect(rx - 1, ry - 1, 2, 2)
		end
	end

	function SWEP:DrawHUD()
		local w, h = ScrW(), ScrH()
		local cx, cy = math.floor(w * 0.5), math.floor(h * 0.5)

		if self:GetIronsights() then
			if self.ScopeType == "sniper" then
				self:DrawSniperOverlay(w, h)
				return
			elseif self.ScopeType == "tactical" and (self.ADSBlend or 0) >= 0.52 then
				self:DrawTacticalOverlay(w, h)
				return
			end

			-- Опциональная микро-точка поверх мушки, если включена игроком
			local dotCvar = GetConVar("css_ads_dot")
			if dotCvar and dotCvar:GetBool() and (self.ADSBlend or 0) > 0.75 then
				surface.SetDrawColor(0, 0, 0, 180)
				surface.DrawRect(cx - 2, cy - 2, 4, 4)
				surface.SetDrawColor(80, 255, 80, 220)
				surface.DrawRect(cx - 1, cy - 1, 2, 2)
			end
		end

		-- В CS:S у снайперок (AWP/Scout/G3SG1/SG550) нет прицела от бедра!
		if self.ScopeType == "sniper" then return end

		local fade = 1 - math.Clamp((self.ADSBlend or 0) * 1.35, 0, 1)
		if fade <= 0.02 then return end

		local cone = self:CalculateDynamicCone()
		local gap = math.Clamp(math.floor(4 + cone * 420), 4, 68)
		local len = math.Clamp(GetConVar("css_crosshair_size"):GetInt(), 3, 24)

		local r = GetConVar("css_crosshair_r"):GetInt()
		local g = GetConVar("css_crosshair_g"):GetInt()
		local b = GetConVar("css_crosshair_b"):GetInt()
		local alpha = math.floor(235 * fade)

		-- Контур для читаемости на светлых стенах de_dust2
		surface.SetDrawColor(0, 0, 0, math.floor(alpha * 0.75))
		surface.DrawRect(cx - gap - len - 1, cy - 1, len + 2, 3)
		surface.DrawRect(cx + gap, cy - 1, len + 2, 3)
		surface.DrawRect(cx - 1, cy - gap - len - 1, 3, len + 2)
		surface.DrawRect(cx - 1, cy + gap, 3, len + 2)

		surface.SetDrawColor(r, g, b, alpha)
		surface.DrawRect(cx - gap - len, cy, len, 1)
		surface.DrawRect(cx + gap + 1, cy, len, 1)
		surface.DrawRect(cx, cy - gap - len, 1, len)
		surface.DrawRect(cx, cy + gap + 1, 1, len)
	end

	function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
		if self.IconLetter then
			draw.SimpleText(self.IconLetter, "CSS_SelectIcons", x + wide * 0.5, y + tall * 0.16, Color(255, 176, 0, alpha), TEXT_ALIGN_CENTER)
		end
		draw.SimpleText(self.PrintName, "DermaDefaultBold", x + wide * 0.5, y + tall * 0.78, Color(255, 220, 150, alpha), TEXT_ALIGN_CENTER)
	end

	-- Встроенный визуальный калибратор мушки: консольная команда css_ironsights_tuner
	concommand.Add("css_ironsights_tuner", function()
		local ply = LocalPlayer()
		if not IsValid(ply) then return end
		local wep = ply:GetActiveWeapon()
		if not IsValid(wep) or not wep.IronSightsPos then
			chat.AddText(Color(255, 100, 80), "[CS:S] Возьмите в руки оружие CS:S перед запуском калибратора!")
			return
		end

		wep:SetIronsights(true)
		local p = Vector(wep.IronSightsPos.x, wep.IronSightsPos.y, wep.IronSightsPos.z)
		local a = Vector(wep.IronSightsAng.x, wep.IronSightsAng.y, wep.IronSightsAng.z)
		wep.TunerPosOverride = p
		wep.TunerAngOverride = a

		local frame = vgui.Create("DFrame")
		frame:SetSize(320, 310)
		frame:SetPos(ScrW() - 340, 80)
		frame:SetTitle("Калибровка мушки: " .. wep:GetClass())
		frame:MakePopup()
		frame:SetKeyboardInputEnabled(false)

		local function addSlider(label, minV, maxV, val, cb)
			local s = vgui.Create("DNumSlider", frame)
			s:Dock(TOP)
			s:DockMargin(8, 2, 8, 0)
			s:SetText(label)
			s:SetMin(minV)
			s:SetMax(maxV)
			s:SetDecimals(2)
			s:SetValue(val)
			s.OnValueChanged = function(_, v) cb(v) end
		end

		addSlider("Pos X (Влево/Вправо)", -15, 15, p.x, function(v) p.x = v end)
		addSlider("Pos Y (Вперёд/Назад)", -25, 10, p.y, function(v) p.y = v end)
		addSlider("Pos Z (Вверх/Вниз)",   -10, 10, p.z, function(v) p.z = v end)
		addSlider("Ang Pitch", -15, 15, a.x, function(v) a.x = v end)
		addSlider("Ang Yaw",   -15, 15, a.y, function(v) a.y = v end)
		addSlider("Ang Roll",  -15, 15, a.z, function(v) a.z = v end)

		local btn = vgui.Create("DButton", frame)
		btn:Dock(BOTTOM)
		btn:DockMargin(8, 6, 8, 6)
		btn:SetTall(30)
		btn:SetText("Скопировать Lua-код в буфер обмена")
		btn.DoClick = function()
			local code = string.format(
				"SWEP.IronSightsPos = Vector(%.2f, %.2f, %.2f)\nSWEP.IronSightsAng = Vector(%.2f, %.2f, %.2f)",
				p.x, p.y, p.z, a.x, a.y, a.z
			)
			SetClipboardText(code)
			chat.AddText(Color(120, 255, 120), "[CS:S] Скопировано:\n" .. code)
		end
	end)
end
