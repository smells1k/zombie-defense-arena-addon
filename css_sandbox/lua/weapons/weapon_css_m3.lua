AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Leone 12G M3 Super 90"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 1
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "k"

SWEP.HoldType           = "shotgun"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_shot_m3super90.mdl"
SWEP.WorldModel         = "models/weapons/w_shot_m3super90.mdl"

SWEP.Primary.Sound      = Sound("Weapon_M3.Single")
SWEP.Primary.EmptySound = Sound("Weapon_Shotgun.Empty")
SWEP.Primary.Damage     = 26
SWEP.Primary.NumShots   = 9
SWEP.Primary.ClipSize   = 8
SWEP.Primary.DefaultClip = 40
SWEP.Primary.Delay      = 0.88
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_buckshot"
SWEP.Primary.Cone       = 0.062
SWEP.Primary.MoveCone   = 0.020
SWEP.Primary.AirCone    = 0.055
SWEP.Primary.Recoil     = 3.4
SWEP.Primary.SideRecoil = 0.7

SWEP.CSSMoveSpeed       = 220
SWEP.ArmorRatio         = 0.50
SWEP.PenetrationPower   = 0
SWEP.ShotgunReload      = true
SWEP.ShellReloadTime    = 0.45
SWEP.ADSSpreadMul       = 0.78

SWEP.IronSightsPos      = Vector(-7.64, -8.0, 3.56)
SWEP.IronSightsAng      = Vector(-0.1, 0.02, 0)
SWEP.IronFOV            = 68
