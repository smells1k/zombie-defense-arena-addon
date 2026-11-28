AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "XM1014 Auto Shotgun"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 2
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "B"

SWEP.HoldType           = "shotgun"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_shot_xm1014.mdl"
SWEP.WorldModel         = "models/weapons/w_shot_xm1014.mdl"

SWEP.Primary.Sound      = Sound("Weapon_XM1014.Single")
SWEP.Primary.EmptySound = Sound("Weapon_Shotgun.Empty")
SWEP.Primary.Damage     = 22
SWEP.Primary.NumShots   = 6
SWEP.Primary.ClipSize   = 7
SWEP.Primary.DefaultClip = 39
SWEP.Primary.Delay      = 0.25
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_buckshot"
SWEP.Primary.Cone       = 0.068
SWEP.Primary.MoveCone   = 0.024
SWEP.Primary.AirCone    = 0.065
SWEP.Primary.Recoil     = 2.3
SWEP.Primary.SideRecoil = 0.65

SWEP.CSSMoveSpeed       = 240
SWEP.ArmorRatio         = 0.50
SWEP.PenetrationPower   = 0
SWEP.ShotgunReload      = true
SWEP.ShellReloadTime    = 0.38
SWEP.ADSSpreadMul       = 0.78

SWEP.IronSightsPos      = Vector(-6.88, -9.21, 2.66)
SWEP.IronSightsAng      = Vector(-0.1, -0.7, -0.2)
SWEP.IronFOV            = 68
