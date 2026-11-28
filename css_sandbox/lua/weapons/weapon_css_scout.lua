AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Schmidt Scout"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 14
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "n"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_snip_scout.mdl"
SWEP.WorldModel         = "models/weapons/w_snip_scout.mdl"

SWEP.Primary.Sound      = Sound("Weapon_Scout.Single")
SWEP.Primary.Damage     = 75
SWEP.Primary.ClipSize   = 10
SWEP.Primary.DefaultClip = 90
SWEP.Primary.Delay      = 1.25
SWEP.Primary.Automatic  = false
SWEP.Primary.Ammo       = "css_762mm"
SWEP.Primary.Cone       = 0.002
SWEP.UnscopedCone       = 0.038
SWEP.Primary.MoveCone   = 0.085
SWEP.Primary.AirCone    = 0.14
SWEP.Primary.Recoil     = 2.6
SWEP.Primary.SideRecoil = 0.25

SWEP.CSSMoveSpeed       = 260
SWEP.ArmorRatio         = 0.85
SWEP.PenetrationPower   = 3

SWEP.ScopeType          = "sniper"
SWEP.ScopeZoomFOVs      = { 40, 15 }
SWEP.BoltAction         = true
SWEP.JumpAccurate       = true

SWEP.IronSightsPos      = Vector(5.0, -15.0, -2.0)
SWEP.IronSightsAng      = Vector(2.6, 1.37, 3.5)
