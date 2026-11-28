AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "IDF Defender (Galil)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 8
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "v"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 58
SWEP.ViewModel          = "models/weapons/cstrike/c_rif_galil.mdl"
SWEP.WorldModel         = "models/weapons/w_rif_galil.mdl"

SWEP.Primary.Sound      = Sound("Weapon_Galil.Single")
SWEP.Primary.Damage     = 30
SWEP.Primary.ClipSize   = 35
SWEP.Primary.DefaultClip = 125
SWEP.Primary.Delay      = 0.090
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_556mm"
SWEP.Primary.Cone       = 0.012
SWEP.Primary.MoveCone   = 0.068
SWEP.Primary.AirCone    = 0.18
SWEP.Primary.Recoil     = 1.25
SWEP.Primary.SideRecoil = 0.55

SWEP.CSSMoveSpeed       = 240
SWEP.ArmorRatio         = 0.775
SWEP.PenetrationPower   = 2

SWEP.IronSightsPos      = Vector(-6.36, -11.10, 2.52)
SWEP.IronSightsAng      = Vector(0.0, 0.0, 0.0)
SWEP.IronFOV            = 64
