AddCSLuaFile()

-- Универсальная база гранат CS:S (ЛКМ = дальний бросок, ПКМ = средний/навесной бросок как в CS:S + траектория прицеливания!)
SWEP.PrintName          = "Осколочная граната (HE)"
SWEP.Author             = "CS:S Sandbox Port"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Base               = "weapon_base"
SWEP.Spawnable          = true

SWEP.Slot               = 3
SWEP.SlotPos            = 1
SWEP.CSSSlot            = CSS_SLOT_GRENADE
SWEP.CSSMoveSpeed       = 250
SWEP.IconLetter         = "h"

SWEP.UseHands           = true
SWEP.ViewModelFOV       = 54
SWEP.ViewModelFlip      = false
SWEP.ViewModel          = "models/weapons/cstrike/c_eq_fraggrenade.mdl"
SWEP.WorldModel         = "models/weapons/w_eq_fraggrenade.mdl"
SWEP.HoldType           = "grenade"

SWEP.Primary.ClipSize    = -1
SWEP.Primary.DefaultClip = 1
SWEP.Primary.Automatic   = false
SWEP.Primary.Ammo        = "css_hegrenade"

SWEP.Secondary.ClipSize    = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic   = false
SWEP.Secondary.Ammo        = "none"

SWEP.GrenadeEntity      = "ent_css_hegrenade"

function SWEP:SetupDataTables()
	self:NetworkVar("Bool", 0, "PinPulled")
	self:NetworkVar("Bool", 1, "Underhand")
	self:NetworkVar("Float", 0, "ThrowReadyTime")
end

function SWEP:Initialize()
	if self.SetWeaponHoldType then self:SetWeaponHoldType(self.HoldType) end
	self:SetHoldType(self.HoldType)
	if CLIENT and self.IconLetter then
		killicon.AddFont(self:GetClass(), "CSS_KillIcons", self.IconLetter, Color(255, 140, 20, 255))
	end
end

function SWEP:GetMaxMoveSpeed()
	return 250
end

function SWEP:Deploy()
	self:SetPinPulled(false)
	self:SendWeaponAnim(ACT_VM_DRAW)
	self:SetNextPrimaryFire(CurTime() + 0.5)
	return true
end

function SWEP:Holster()
	if self:GetPinPulled() then return false end
	return true
end

function SWEP:StartPullPin(underhand)
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if GetGlobalInt("CSS_RoundState", ROUND_ACTIVE) == ROUND_FREEZE then return end
	if self:GetPinPulled() then return end
	if owner:GetAmmoCount(self.Primary.Ammo) <= 0 then return end

	self:SetPinPulled(true)
	self:SetUnderhand(underhand and true or false)
	self:SetThrowReadyTime(CurTime() + 0.32)
	self:SendWeaponAnim(ACT_VM_PULLPIN)
end

function SWEP:PrimaryAttack()
	self:StartPullPin(false)
end

function SWEP:SecondaryAttack()
	self:StartPullPin(true)
end

function SWEP:Think()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if not self:GetPinPulled() then return end
	if CurTime() < self:GetThrowReadyTime() then return end

	local holding = owner:KeyDown(IN_ATTACK) or owner:KeyDown(IN_ATTACK2)
	if not holding then
		-- Если зажаты обе или переключили на ПКМ во время замаха — навесной бросок
		self:ReleaseGrenade(owner)
	end
end

function SWEP:ReleaseGrenade(owner)
	self:SetPinPulled(false)
	self:SendWeaponAnim(ACT_VM_THROW)
	owner:SetAnimation(PLAYER_ATTACK1)
	self:EmitSound("Weapon_Crowbar.Single", 65, 115)

	if SERVER then
		owner:RemoveAmmo(1, self.Primary.Ammo)

		local nade = ents.Create(self.GrenadeEntity)
		if IsValid(nade) then
			local eye = owner:EyeAngles()
			local throwForce = self:GetUnderhand() and 520 or 1080
			local upBoost = self:GetUnderhand() and 80 or 165
			local src = owner:GetShootPos() + eye:Forward() * 14 + eye:Right() * 4 - Vector(0, 0, 4)

			nade:SetPos(src)
			nade:SetAngles(eye)
			nade:SetOwner(owner)
			nade.Thrower = owner
			nade:Spawn()
			nade:Activate()

			local phys = nade:GetPhysicsObject()
			if IsValid(phys) then
				local vel = owner:GetVelocity() * 0.5 + eye:Forward() * throwForce + Vector(0, 0, upBoost)
				phys:SetVelocity(vel)
				phys:AddAngleVelocity(Vector(400, math.random(-300, 300), 150))
			end
		end

		timer.Simple(0.35, function()
			if not IsValid(self) or not IsValid(owner) then return end
			if owner:GetAmmoCount(self.Primary.Ammo) > 0 then
				self:SendWeaponAnim(ACT_VM_DRAW)
			else
				local cls = self:GetClass()
				owner:StripWeapon(cls)
				owner:ConCommand("lastinv")
			end
		end)
	end

	self:SetNextPrimaryFire(CurTime() + 0.9)
	self:SetNextSecondaryFire(CurTime() + 0.9)
end
