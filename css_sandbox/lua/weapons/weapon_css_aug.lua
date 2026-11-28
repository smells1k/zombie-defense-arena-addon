AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Bullpup (Steyr AUG)"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 13
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "e"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_rif_aug.mdl"
SWEP.WorldModel         = "models/weapons/w_rif_aug.mdl"

SWEP.Primary.Sound      = Sound("Weapon_AUG.Single")
SWEP.Primary.Damage     = 32
SWEP.Primary.ClipSize   = 30
SWEP.Primary.DefaultClip = 120
SWEP.Primary.Delay      = 0.090
SWEP.ZoomedDelay        = 0.135
SWEP.Primary.Automatic  = true
SWEP.Primary.Ammo       = "css_556mm"
SWEP.Primary.Cone       = 0.009
SWEP.Primary.MoveCone   = 0.068
SWEP.Primary.AirCone    = 0.18
SWEP.Primary.Recoil     = 1.18
SWEP.Primary.SideRecoil = 0.46

SWEP.CSSMoveSpeed       = 240
SWEP.ArmorRatio         = 0.70
SWEP.PenetrationPower   = 2

SWEP.ScopeType          = "tactical"
SWEP.HoloStyle          = "aug"
SWEP.IronSightsPos      = Vector(-7.65, -8.5, 2.05)
SWEP.IronSightsAng      = Vector(1.5, -1.8, -6.0)
SWEP.IronFOV            = 50
