AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Krieg 550 Commando (SG 550)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 17
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "o"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_snip_sg550.mdl"
SWEP.WorldModel         = "models/weapons/w_snip_sg550.mdl"

SWEP.Primary.Sound      = Sound("Weapon_SG550.Single")
SWEP.Primary.Damage     = 70
SWEP.Primary.ClipSize   = 30
SWEP.Primary.DefaultClip = 120
SWEP.Primary.Delay      = 0.25
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_556mm"
SWEP.Primary.Cone       = 0.003
SWEP.UnscopedCone       = 0.060
SWEP.Primary.MoveCone   = 0.10
SWEP.Primary.AirCone    = 0.22
SWEP.Primary.Recoil     = 1.85
SWEP.Primary.SideRecoil = 0.40

SWEP.CSSMoveSpeed       = 210
SWEP.ArmorRatio         = 0.725
SWEP.PenetrationPower   = 3

SWEP.ScopeType          = "sniper"
SWEP.ScopeZoomFOVs      = { 40, 15 }
SWEP.BoltAction         = false

SWEP.IronSightsPos      = Vector(-6.80, -10.0, 1.95)
SWEP.IronSightsAng      = Vector(0.0, 0.0, 0.0)
