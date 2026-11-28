AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Ingram MAC-10"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 3
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "l"

SWEP.HoldType           = "smg"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_smg_mac10.mdl"
SWEP.WorldModel         = "models/weapons/w_smg_mac10.mdl"

SWEP.Primary.Sound      = Sound("Weapon_MAC10.Single")
SWEP.Primary.Damage     = 29
SWEP.Primary.ClipSize   = 30
SWEP.Primary.DefaultClip = 130
SWEP.Primary.Delay      = 0.075
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_45acp"
SWEP.Primary.Cone       = 0.022
SWEP.Primary.MoveCone   = 0.028
SWEP.Primary.AirCone    = 0.095
SWEP.Primary.Recoil     = 1.15
SWEP.Primary.SideRecoil = 0.65

SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.475
SWEP.PenetrationPower   = 1

SWEP.IronSightsPos      = Vector(-8.92, -9.53, 2.90)
SWEP.IronSightsAng      = Vector(0.70, -5.30, -7.00)
SWEP.IronFOV            = 70
