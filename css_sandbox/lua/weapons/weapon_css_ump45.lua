AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "KM UMP45"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 6
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "q"

SWEP.HoldType           = "smg"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_smg_ump45.mdl"
SWEP.WorldModel         = "models/weapons/w_smg_ump45.mdl"

SWEP.Primary.Sound      = Sound("Weapon_UMP45.Single")
SWEP.Primary.Damage     = 30
SWEP.Primary.ClipSize   = 25
SWEP.Primary.DefaultClip = 125
SWEP.Primary.Delay      = 0.105
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_45acp"
SWEP.Primary.Cone       = 0.015
SWEP.Primary.MoveCone   = 0.026
SWEP.Primary.AirCone    = 0.095
SWEP.Primary.Recoil     = 1.05
SWEP.Primary.SideRecoil = 0.45

SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.50
SWEP.PenetrationPower   = 1

SWEP.IronSightsPos      = Vector(-8.74, -10.0, 4.04)
SWEP.IronSightsAng      = Vector(-1.20, -0.20, -2.00)
SWEP.IronFOV            = 68
