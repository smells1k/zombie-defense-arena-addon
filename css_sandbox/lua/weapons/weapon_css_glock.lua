AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Glock-18"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 1
SWEP.SlotPos            = 1
SWEP.CSSSlot            = CSS_SLOT_SECONDARY
SWEP.IconLetter         = "c"

SWEP.HoldType           = "revolver" -- Двуручный тактический хват пистолета как в CS:S!
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_pist_glock18.mdl"
SWEP.WorldModel         = "models/weapons/w_pist_glock18.mdl"

SWEP.Primary.Sound      = Sound("Weapon_Glock.Single")
SWEP.Primary.EmptySound = Sound("Default.ClipEmpty_Pistol")
SWEP.Primary.Damage     = 25
SWEP.Primary.ClipSize   = 20
SWEP.Primary.DefaultClip = 120
SWEP.Primary.Delay      = 0.15
SWEP.Primary.Automatic  = false
SWEP.DefaultAutomatic   = false
SWEP.Primary.Ammo       = "css_9mm"
SWEP.Primary.Cone       = 0.012
SWEP.Primary.MoveCone   = 0.032
SWEP.Primary.AirCone    = 0.11
SWEP.Primary.Recoil     = 0.85
SWEP.Primary.SideRecoil = 0.35

SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.525
SWEP.PenetrationPower   = 1

-- Переключение очереди по 3 патрона (E + R или E + ПКМ)
SWEP.HasBurst           = true
SWEP.BurstShots         = 3
SWEP.BurstDelay         = 0.055
SWEP.BurstCooldown      = 0.45

-- Прицеливание через мушку (ПКМ)
SWEP.IronSightsPos      = Vector(-5.79, -4.0, 2.83)
SWEP.IronSightsAng      = Vector(0.5, 0, 0)
SWEP.IronFOV            = 72
