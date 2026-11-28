AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Magnum Sniper Rifle (AWP)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 15
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "r"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_snip_awp.mdl"
SWEP.WorldModel         = "models/weapons/w_snip_awp.mdl"

SWEP.Primary.Sound      = Sound("Weapon_AWP.Single")
SWEP.Primary.Damage     = 115
SWEP.Primary.ClipSize   = 10
SWEP.Primary.DefaultClip = 40
SWEP.Primary.Delay      = 1.45
SWEP.Primary.Automatic  = false
SWEP.Primary.Ammo       = "css_338mag"
SWEP.Primary.Cone       = 0.001
SWEP.UnscopedCone       = 0.095
SWEP.Primary.MoveCone   = 0.14
SWEP.Primary.AirCone    = 0.28
SWEP.Primary.Recoil     = 4.2
SWEP.Primary.SideRecoil = 0.35

SWEP.CSSMoveSpeed       = 210
SWEP.ArmorRatio         = 0.975
SWEP.PenetrationPower   = 3

SWEP.ScopeType          = "sniper"
SWEP.ScopeZoomFOVs      = { 40, 12 }
SWEP.BoltAction         = true

SWEP.IronSightsPos      = Vector(-7.44, -12.0, 2.30)
SWEP.IronSightsAng      = Vector(0.0, 0.0, 0.0)
