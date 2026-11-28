AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Krieg 552 (SG 552)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 12
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "A"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 64
SWEP.ViewModel          = "models/weapons/cstrike/c_rif_sg552.mdl"
SWEP.WorldModel         = "models/weapons/w_rif_sg552.mdl"

SWEP.Primary.Sound      = Sound("Weapon_SG552.Single")
SWEP.Primary.Damage     = 33
SWEP.Primary.ClipSize   = 30
SWEP.Primary.DefaultClip = 120
SWEP.Primary.Delay      = 0.090
SWEP.ZoomedDelay        = 0.135 -- В CS:S стрельба в зуме SG552 медленнее и точнее
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_556mm"
SWEP.Primary.Cone       = 0.010
SWEP.Primary.MoveCone   = 0.072
SWEP.Primary.AirCone    = 0.19
SWEP.Primary.Recoil     = 1.30
SWEP.Primary.SideRecoil = 0.52

SWEP.CSSMoveSpeed       = 235
SWEP.ArmorRatio         = 0.70
SWEP.PenetrationPower   = 2

SWEP.ScopeType          = "tactical"
SWEP.HoloStyle          = "sg552"
SWEP.IronSightsPos      = Vector(-7.28, -5.0, 2.15)
SWEP.IronSightsAng      = Vector(0.0, 0.0, 0.0)
SWEP.IronFOV            = 50
