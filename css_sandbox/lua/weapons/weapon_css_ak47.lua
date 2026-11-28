AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "CV-47 (AK-47)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 10
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "b"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_rif_ak47.mdl"
SWEP.WorldModel         = "models/weapons/w_rif_ak47.mdl"

SWEP.Primary.Sound      = Sound("Weapon_AK47.Single")
SWEP.Primary.Damage     = 36
SWEP.Primary.ClipSize   = 30
SWEP.Primary.DefaultClip = 120
SWEP.Primary.Delay      = 0.10
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_762mm"
SWEP.Primary.Cone       = 0.008
SWEP.Primary.MoveCone   = 0.085
SWEP.Primary.AirCone    = 0.22
SWEP.Primary.Recoil     = 1.55
SWEP.Primary.SideRecoil = 0.65

SWEP.CSSMoveSpeed       = 221
SWEP.ArmorRatio         = 0.775
SWEP.PenetrationPower   = 2

SWEP.IronSightsPos      = Vector(-6.60, -11.5, 2.60)
SWEP.IronSightsAng      = Vector(2.45, 0.02, 0.0)
SWEP.IronFOV            = 64
