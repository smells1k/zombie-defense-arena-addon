AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = ".40 Dual Elites"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 1
SWEP.SlotPos            = 5
SWEP.CSSSlot            = CSS_SLOT_SECONDARY
SWEP.IconLetter         = "s"

SWEP.HoldType           = "duel"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_pist_elite.mdl"
SWEP.WorldModel         = "models/weapons/w_pist_elite.mdl"

SWEP.Primary.Sound      = Sound("Weapon_ELITE.Single")
SWEP.Primary.EmptySound = Sound("Default.ClipEmpty_Pistol")
SWEP.Primary.Damage     = 36
SWEP.Primary.ClipSize   = 30
SWEP.Primary.DefaultClip = 120
SWEP.Primary.Delay      = 0.12
SWEP.Primary.Automatic  = false
SWEP.Primary.Ammo       = "css_9mm"
SWEP.Primary.Cone       = 0.015
SWEP.Primary.MoveCone   = 0.042
SWEP.Primary.AirCone    = 0.14
SWEP.Primary.Recoil     = 1.05
SWEP.Primary.SideRecoil = 0.55

SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.525
SWEP.PenetrationPower   = 1
SWEP.DualAlternating    = true

-- Парная центрированная стойка прицеливания (ПКМ сводит оба ствола к линии взгляда)
SWEP.IronSightsPos      = Vector(0.0, -3.8, 1.45)
SWEP.IronSightsAng      = Vector(-0.5, 0, 0)
SWEP.IronFOV            = 72
