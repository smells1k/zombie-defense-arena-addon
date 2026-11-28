AddCSLuaFile()

SWEP.PrintName          = "Взрывчатка C4"
SWEP.Author             = "CS:S Sandbox Port"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Base               = "weapon_base"
SWEP.Spawnable          = true

SWEP.Slot               = 4
SWEP.SlotPos            = 1
SWEP.CSSSlot            = CSS_SLOT_C4
SWEP.CSSMoveSpeed       = 250
SWEP.IconLetter         = "I"

SWEP.UseHands           = true
SWEP.ViewModelFOV       = 54
SWEP.ViewModelFlip      = false
SWEP.ViewModel          = "models/weapons/cstrike/c_c4.mdl"
SWEP.WorldModel         = "models/weapons/w_c4.mdl"
SWEP.HoldType           = "slam"

SWEP.DrawAmmo           = false
SWEP.DrawCrosshair      = false

SWEP.Primary.ClipSize    = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic   = true
SWEP.Primary.Ammo        = "none"

SWEP.Secondary.ClipSize    = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic   = false
SWEP.Secondary.Ammo        = "none"

SWEP.PlantDuration      = 3.2

function SWEP:SetupDataTables()
	self:NetworkVar("Bool", 0, "Arming")
	self:NetworkVar("Float", 0, "ArmStartTime")
end

function SWEP:Initialize()
	self:SetWeaponHoldType(self.HoldType)
	self:SetHoldType(self.HoldType)
	self:SetArming(false)
end

function SWEP:GetMaxMoveSpeed()
	return self:GetArming() and 10 or 250
end

function SWEP:Deploy()
	self:SetWeaponHoldType(self.HoldType)
	self:SetHoldType(self.HoldType)
	self:SetArming(false)
	local owner = self:GetOwner()
	if SERVER and IsValid(owner) then
		owner:SetNWBool("CSS_IsPlanting", false)
	end
	self:SendWeaponAnim(ACT_VM_DRAW)
	self:SetNextPrimaryFire(CurTime() + 0.35)
	return true
end

function SWEP:Holster()
	self:SetArming(false)
	local owner = self:GetOwner()
	if SERVER and IsValid(owner) then
		owner:SetNWBool("CSS_IsPlanting", false)
	end
	return true
end

function SWEP:OnDrop()
	self:SetArming(false)
end

function SWEP:CanPlantHere(ply)
	if not IsValid(ply) or not ply:OnGround() then return false end
	if GetGlobalInt("CSS_RoundState", ROUND_ACTIVE) == ROUND_FREEZE then return false end

	-- Если включён режим раундов и на карте размечены зоны бомбы — проверяем зону, иначе разрешаем везде (для Sandbox!)
	if GAMEMODE and GAMEMODE.CanPlayerPlantC4 then
		return GAMEMODE:CanPlayerPlantC4(ply)
	end
	return true
end

function SWEP:PrimaryAttack()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if self:GetArming() then return end

	if not self:CanPlantHere(owner) then
		if SERVER and not owner:IsBot() then
			owner:PrintMessage(HUD_PRINTCENTER, "C4 можно закладывать только на точке закладки бомбы (A или B)!")
		end
		self:SetNextPrimaryFire(CurTime() + 0.35)
		return
	end

	self:SetArming(true)
	self:SetArmStartTime(CurTime())
	if SERVER then
		owner:SetNWBool("CSS_IsPlanting", true)
	end
	if owner.AnimRestartGesture and ACT_GMOD_GESTURE_ITEM_PLACE then
		owner:AnimRestartGesture(GESTURE_SLOT_ATTACK_AND_RELOAD, ACT_GMOD_GESTURE_ITEM_PLACE, true)
	end
	self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
	self:EmitSound("weapons/c4/c4_click.wav")
end

function SWEP:SecondaryAttack()
end

function SWEP:Think()
	if self.CurrentAppliedHoldType ~= self.HoldType then
		self:SetWeaponHoldType(self.HoldType)
		self.CurrentAppliedHoldType = self.HoldType
	end

	if not self:GetArming() then return end

	local owner = self:GetOwner()
	if not IsValid(owner) or not owner:KeyDown(IN_ATTACK) or not self:CanPlantHere(owner) then
		self:SetArming(false)
		if SERVER and IsValid(owner) then
			owner:SetNWBool("CSS_IsPlanting", false)
		end
		self:SendWeaponAnim(ACT_VM_IDLE)
		return
	end

	local elapsed = CurTime() - self:GetArmStartTime()
	if elapsed >= self.PlantDuration then
		self:SetArming(false)
		if SERVER then
			if IsValid(owner) then
				owner:SetNWBool("CSS_IsPlanting", false)
			end
			self:CompletePlant(owner)
		end
	end
end

if SERVER then
	function SWEP:CompletePlant(owner)
		if not IsValid(owner) then return end

		local tr = util.TraceLine({
			start = owner:GetPos() + Vector(0, 0, 16),
			endpos = owner:GetPos() - Vector(0, 0, 64),
			filter = owner,
			mask = MASK_PLAYERSOLID
		})

		local c4 = ents.Create("ent_css_c4_planted")
		if not IsValid(c4) then return end

		c4:SetPos((tr.Hit and tr.HitPos or owner:GetPos()) + Vector(0, 0, 1))
		c4:SetAngles(Angle(0, owner:EyeAngles().y, 0))
		c4:Spawn()
		c4:Activate()
		if c4.SetPlanter then
			c4:SetPlanter(owner)
		end

		if GAMEMODE and GAMEMODE.OnBombPlanted then
			GAMEMODE:OnBombPlanted(owner, c4)
		end

		owner:StripWeapon("weapon_css_c4")

		-- Сразу переключаем бойца на основное или вторичное оружие!
		if GAMEMODE and GAMEMODE.FindWeaponInCSSSlot then
			local prim = GAMEMODE:FindWeaponInCSSSlot(owner, CSS_SLOT_PRIMARY)
			local sec  = GAMEMODE:FindWeaponInCSSSlot(owner, CSS_SLOT_SECONDARY)
			if IsValid(prim) then
				owner:SelectWeapon(prim:GetClass())
			elseif IsValid(sec) then
				owner:SelectWeapon(sec:GetClass())
			else
				owner:SelectWeapon("weapon_css_knife")
			end
		else
			owner:SelectWeapon("weapon_css_knife")
		end
	end
end

if CLIENT then
	function SWEP:DrawHUD()
		local w, h = ScrW(), ScrH()
		if not self:GetArming() then return end

		local frac = math.Clamp((CurTime() - self:GetArmStartTime()) / self.PlantDuration, 0, 1)
		local codeDigits = math.floor(frac * 7)
		local codeStr = string.sub("7355608", 1, codeDigits) .. string.rep("*", 7 - codeDigits)

		local bw, bh = 280, 38
		local bx, by = math.floor((w - bw) * 0.5), math.floor(h * 0.62)

		draw.RoundedBox(6, bx, by, bw, bh, Color(15, 15, 15, 210))
		draw.RoundedBox(4, bx + 4, by + 4, math.floor((bw - 8) * frac), bh - 8, Color(235, 140, 20, 220))
		draw.SimpleText("ВВОД КОДА C4: " .. codeStr, "DermaDefaultBold", w * 0.5, by + bh * 0.5, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end
