AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "ES C90 (FN P90)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 7
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "m"

SWEP.HoldType           = "smg"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_smg_p90.mdl"
SWEP.WorldModel         = "models/weapons/w_smg_p90.mdl"

SWEP.Primary.Sound      = Sound("Weapon_P90.Single")
SWEP.Primary.Damage     = 26
SWEP.Primary.ClipSize   = 50
SWEP.Primary.DefaultClip = 150
SWEP.Primary.Delay      = 0.070
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_57mm"
SWEP.Primary.Cone       = 0.016
SWEP.Primary.MoveCone   = 0.025
SWEP.Primary.AirCone    = 0.10
SWEP.Primary.Recoil     = 0.95
SWEP.Primary.SideRecoil = 0.48

SWEP.CSSMoveSpeed       = 245
SWEP.ArmorRatio         = 0.75
SWEP.PenetrationPower   = 1

-- Верхний голографический коллиматор P90 (EOTech / Ring-Sight)
SWEP.ScopeType          = "tactical"
SWEP.HoloStyle          = "p90"
SWEP.IronSightsPos      = Vector(-5.72, -6.5, 1.88)
SWEP.IronSightsAng      = Vector(0.0, 0.0, 0.0)
SWEP.IronFOV            = 60
