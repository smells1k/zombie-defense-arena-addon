AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Clarion 5.56 (FAMAS)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 9
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "t"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 64
SWEP.ViewModel          = "models/weapons/cstrike/c_rif_famas.mdl"
SWEP.WorldModel         = "models/weapons/w_rif_famas.mdl"

SWEP.Primary.Sound      = Sound("Weapon_FAMAS.Single")
SWEP.Primary.Damage     = 30
SWEP.Primary.ClipSize   = 25
SWEP.Primary.DefaultClip = 115
SWEP.Primary.Delay      = 0.090
SWEP.Primary.Automatic  = true
SWEP.DefaultAutomatic   = true
SWEP.Primary.Ammo       = "css_556mm"
SWEP.Primary.Cone       = 0.011
SWEP.Primary.MoveCone   = 0.062
SWEP.Primary.AirCone    = 0.17
SWEP.Primary.Recoil     = 1.10
SWEP.Primary.SideRecoil = 0.48

SWEP.CSSMoveSpeed       = 240
SWEP.ArmorRatio         = 0.70
SWEP.PenetrationPower   = 2

-- Переключение очереди по 3 патрона (E + R или E + ПКМ)
SWEP.HasBurst           = true
SWEP.BurstShots         = 3
SWEP.BurstDelay         = 0.055
SWEP.BurstCooldown      = 0.40

SWEP.IronSightsPos      = Vector(-6.24, -2.76, 1.36)
SWEP.IronSightsAng      = Vector(0.2, 0.0, 0.0)
SWEP.IronFOV            = 64
