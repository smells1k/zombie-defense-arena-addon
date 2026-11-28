AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "D3/AU-1 (G3SG1)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 16
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "i"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_snip_g3sg1.mdl"
SWEP.WorldModel         = "models/weapons/w_snip_g3sg1.mdl"

SWEP.Primary.Sound      = Sound("Weapon_G3SG1.Single")
SWEP.Primary.Damage     = 80
SWEP.Primary.ClipSize   = 20
SWEP.Primary.DefaultClip = 110
SWEP.Primary.Delay      = 0.25
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_762mm"
SWEP.Primary.Cone       = 0.003
SWEP.UnscopedCone       = 0.065
SWEP.Primary.MoveCone   = 0.11
SWEP.Primary.AirCone    = 0.24
SWEP.Primary.Recoil     = 2.1
SWEP.Primary.SideRecoil = 0.45

SWEP.CSSMoveSpeed       = 210
SWEP.ArmorRatio         = 0.825
SWEP.PenetrationPower   = 3

SWEP.ScopeType          = "sniper"
SWEP.ScopeZoomFOVs      = { 40, 15 }
SWEP.BoltAction         = false

SWEP.IronSightsPos      = Vector(-6.75, -10.0, 1.95)
SWEP.IronSightsAng      = Vector(0.0, 0.0, 0.0)
