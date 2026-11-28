AddCSLuaFile()

SWEP.PrintName          = "Нож CS:S"
SWEP.Author             = "CS:S Sandbox Port"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Base               = "weapon_base"
SWEP.Spawnable          = true

SWEP.Slot               = 0
SWEP.SlotPos            = 1
SWEP.CSSSlot            = CSS_SLOT_KNIFE
SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.85
SWEP.IconLetter         = "j"

SWEP.UseHands           = true
SWEP.ViewModelFOV       = 54
SWEP.ViewModelFlip      = false
SWEP.ViewModel          = "models/weapons/cstrike/c_knife_t.mdl"
SWEP.WorldModel         = "models/weapons/w_knife_t.mdl"
SWEP.HoldType           = "knife"

SWEP.DrawAmmo           = false
SWEP.DrawCrosshair      = true

SWEP.Primary.ClipSize    = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic   = true
SWEP.Primary.Ammo        = "none"

SWEP.Secondary.ClipSize    = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic   = true
SWEP.Secondary.Ammo        = "none"

function SWEP:Initialize()
	if self.SetWeaponHoldType then self:SetWeaponHoldType(self.HoldType) end
	self:SetHoldType(self.HoldType)
	if CLIENT then
		killicon.AddFont("weapon_css_knife", "CSS_KillIcons", "j", Color(255, 140, 20, 255))
	end
end

function SWEP:GetMaxMoveSpeed()
	return 250
end

function SWEP:Deploy()
	self:SendWeaponAnim(ACT_VM_DRAW)
	self:EmitSound("Weapon_Knife.Deploy")
	self:SetNextPrimaryFire(CurTime() + 0.65)
	self:SetNextSecondaryFire(CurTime() + 0.65)
	return true
end

function SWEP:SwingKnife(heavy)
	local owner = self:GetOwner()
	if not IsValid(owner) then return end

	if GetGlobalInt("CSS_RoundState", ROUND_ACTIVE) == ROUND_FREEZE then return end

	owner:LagCompensation(true)

	local range = heavy and 48 or 60
	local src = owner:GetShootPos()
	local dir = owner:GetAimVector()

	local tr = util.TraceLine({
		start = src,
		endpos = src + dir * range,
		filter = owner,
		mask = MASK_SHOT_HULL
	})

	if not IsValid(tr.Entity) then
		tr = util.TraceHull({
			start = src,
			endpos = src + dir * range,
			mins = Vector(-10, -10, -8),
			maxs = Vector(10, 10, 8),
			filter = owner,
			mask = MASK_SHOT_HULL
		})
	end

	owner:LagCompensation(false)

	owner:SetAnimation(PLAYER_ATTACK1)

	if tr.Hit then
		local ent = tr.Entity
		local isFlesh = IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot())
		local isBackstab = false

		if heavy and isFlesh then
			local targetFwd = ent:GetForward()
			targetFwd.z = 0
			targetFwd:Normalize()
			local attDir = Vector(dir.x, dir.y, 0)
			attDir:Normalize()
			if targetFwd:Dot(attDir) > 0.45 then
				isBackstab = true
			end
		end

		self:SendWeaponAnim(heavy and ACT_VM_MISSCENTER or ACT_VM_HITCENTER)

		if isFlesh then
			self:EmitSound(heavy and "Weapon_Knife.Stab" or "Weapon_Knife.Hit")
		else
			self:EmitSound("Weapon_Knife.HitWall")
			util.Decal("ManhackCut", tr.HitPos + tr.HitNormal, tr.HitPos - tr.HitNormal, owner)
		end

		if SERVER and IsValid(ent) then
			local dmgAmt = heavy and (isBackstab and 195 or 65) or 20
			if not heavy and self.LastSlashTime and (CurTime() - self.LastSlashTime < 0.75) then
				dmgAmt = 15 -- Второй и последующие взмахи ЛКМ в CS:S наносят 15 урона
			end
			self.LastSlashTime = CurTime()

			local dmg = DamageInfo()
			dmg:SetAttacker(owner)
			dmg:SetInflictor(self)
			dmg:SetDamage(dmgAmt)
			dmg:SetDamageType(DMG_SLASH)
			dmg:SetDamagePosition(tr.HitPos)
			dmg:SetDamageForce(dir * 2500)
			ent:TakeDamageInfo(dmg)
		end

		local delay = heavy and 1.1 or 0.5
		self:SetNextPrimaryFire(CurTime() + delay)
		self:SetNextSecondaryFire(CurTime() + delay)
	else
		self:SendWeaponAnim(ACT_VM_MISSCENTER)
		self:EmitSound("Weapon_Knife.Slash")
		local delay = heavy and 1.0 or 0.4
		self:SetNextPrimaryFire(CurTime() + delay)
		self:SetNextSecondaryFire(CurTime() + delay)
	end
end

function SWEP:PrimaryAttack()
	self:SwingKnife(false)
end

function SWEP:SecondaryAttack()
	self:SwingKnife(true)
end

if CLIENT then
	function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
		draw.SimpleText("j", "CSS_SelectIcons", x + wide * 0.5, y + tall * 0.16, Color(255, 176, 0, alpha), TEXT_ALIGN_CENTER)
		draw.SimpleText(self.PrintName, "DermaDefaultBold", x + wide * 0.5, y + tall * 0.78, Color(255, 220, 150, alpha), TEXT_ALIGN_CENTER)
	end
end
