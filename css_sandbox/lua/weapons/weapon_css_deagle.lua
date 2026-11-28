AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Desert Eagle .50 AE"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 1
SWEP.SlotPos            = 4
SWEP.CSSSlot            = CSS_SLOT_SECONDARY
SWEP.IconLetter         = "f"

SWEP.HoldType           = "revolver"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_pist_deagle.mdl"
SWEP.WorldModel         = "models/weapons/w_pist_deagle.mdl"

SWEP.Primary.Sound      = Sound("Weapon_Deagle.Single")
SWEP.Primary.EmptySound = Sound("Default.ClipEmpty_Pistol")
SWEP.Primary.Damage     = 54
SWEP.Primary.ClipSize   = 7
SWEP.Primary.DefaultClip = 42
SWEP.Primary.Delay      = 0.225
SWEP.Primary.Automatic  = false
SWEP.Primary.Ammo       = "css_50ae"
SWEP.Primary.Cone       = 0.008
SWEP.Primary.MoveCone   = 0.075
SWEP.Primary.AirCone    = 0.22
SWEP.Primary.Recoil     = 2.6
SWEP.Primary.SideRecoil = 0.85

SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.75
SWEP.PenetrationPower   = 2

SWEP.IronSightsPos      = Vector(-6.36, -3.7, 2.15)
SWEP.IronSightsAng      = Vector(0.4, 0, 0)
SWEP.IronFOV            = 70
