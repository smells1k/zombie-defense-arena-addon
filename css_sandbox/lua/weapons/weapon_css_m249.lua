AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "M249 Para"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 18
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "z"

SWEP.HoldType           = "shotgun" -- Двуручный плотный хват тяжёлого пулемёта M249 Para!
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_mach_m249para.mdl"
SWEP.WorldModel         = "models/weapons/w_mach_m249para.mdl"

SWEP.Primary.Sound      = Sound("Weapon_M249.Single")
SWEP.Primary.Damage     = 32
SWEP.Primary.ClipSize   = 100
SWEP.Primary.DefaultClip = 300
SWEP.Primary.Delay      = 0.080
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_556box"
SWEP.Primary.Cone       = 0.015
SWEP.Primary.MoveCone   = 0.090
SWEP.Primary.AirCone    = 0.24
SWEP.Primary.Recoil     = 1.45
SWEP.Primary.SideRecoil = 0.72

SWEP.CSSMoveSpeed       = 220
SWEP.ArmorRatio         = 0.75
SWEP.PenetrationPower   = 2

SWEP.IronSightsPos      = Vector(-5.96, -5.12, 2.35)
SWEP.IronSightsAng      = Vector(0.0, 0.0, 0.0)
SWEP.IronFOV            = 64
