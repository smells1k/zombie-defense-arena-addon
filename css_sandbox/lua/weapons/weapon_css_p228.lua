AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "P228 Compact"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 1
SWEP.SlotPos            = 3
SWEP.CSSSlot            = CSS_SLOT_SECONDARY
SWEP.IconLetter         = "y"

SWEP.HoldType           = "revolver" -- Двуручный тактический хват пистолета как в CS:S!
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_pist_p228.mdl"
SWEP.WorldModel         = "models/weapons/w_pist_p228.mdl"

SWEP.Primary.Sound      = Sound("Weapon_P228.Single")
SWEP.Primary.EmptySound = Sound("Default.ClipEmpty_Pistol")
SWEP.Primary.Damage     = 32
SWEP.Primary.ClipSize   = 13
SWEP.Primary.DefaultClip = 65
SWEP.Primary.Delay      = 0.15
SWEP.Primary.Automatic  = false
SWEP.Primary.Ammo       = "css_357sig"
SWEP.Primary.Cone       = 0.011
SWEP.Primary.MoveCone   = 0.036
SWEP.Primary.AirCone    = 0.12
SWEP.Primary.Recoil     = 1.0
SWEP.Primary.SideRecoil = 0.40

SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.625
SWEP.PenetrationPower   = 1

SWEP.IronSightsPos      = Vector(-5.98, -4.2, 2.87)
SWEP.IronSightsAng      = Vector(-0.3, -0.03, 0)
SWEP.IronFOV            = 72
