AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "ES Five-SeveN"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 1
SWEP.SlotPos            = 6
SWEP.CSSSlot            = CSS_SLOT_SECONDARY
SWEP.IconLetter         = "u"

SWEP.HoldType           = "revolver" -- Двуручный тактический хват пистолета как в CS:S!
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_pist_fiveseven.mdl"
SWEP.WorldModel         = "models/weapons/w_pist_fiveseven.mdl"

SWEP.Primary.Sound      = Sound("Weapon_FiveSeven.Single")
SWEP.Primary.EmptySound = Sound("Default.ClipEmpty_Pistol")
SWEP.Primary.Damage     = 26
SWEP.Primary.ClipSize   = 20
SWEP.Primary.DefaultClip = 100
SWEP.Primary.Delay      = 0.15
SWEP.Primary.Automatic  = false
SWEP.Primary.Ammo       = "css_57mm"
SWEP.Primary.Cone       = 0.009
SWEP.Primary.MoveCone   = 0.030
SWEP.Primary.AirCone    = 0.11
SWEP.Primary.Recoil     = 0.85
SWEP.Primary.SideRecoil = 0.30

SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.75
SWEP.PenetrationPower   = 1

SWEP.IronSightsPos      = Vector(-5.95, -4.0, 2.80)
SWEP.IronSightsAng      = Vector(-0.4, 0, 0)
SWEP.IronFOV            = 72
