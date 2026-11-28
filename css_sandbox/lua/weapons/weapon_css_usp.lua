AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "USP .45 Tactical"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 1
SWEP.SlotPos            = 2
SWEP.CSSSlot            = CSS_SLOT_SECONDARY
SWEP.IconLetter         = "a"

SWEP.HoldType           = "revolver" -- Двуручный тактический хват пистолета как в CS:S!
SWEP.ViewModelFOV       = 54
SWEP.ViewModel          = "models/weapons/cstrike/c_pist_usp.mdl"
SWEP.WorldModel         = "models/weapons/w_pist_usp.mdl"
SWEP.WorldModelUnsilenced = "models/weapons/w_pist_usp.mdl"
SWEP.WorldModelSilenced   = "models/weapons/w_pist_usp_silencer.mdl"

SWEP.Primary.Sound         = Sound("weapons/usp/usp_unsil-1.wav")
SWEP.Primary.SilencedSound = Sound("weapons/usp/usp1.wav")
SWEP.Primary.EmptySound    = Sound("Default.ClipEmpty_Pistol")
SWEP.SilencerAttachSound   = Sound("weapons/usp/usp_silencer_on.wav")
SWEP.SilencerDetachSound   = Sound("weapons/usp/usp_silencer_off.wav")
SWEP.SilencedSoundLevel    = 62
SWEP.ReloadDuration        = 2.70
SWEP.Primary.Damage        = 34
SWEP.SilencedDamage        = 30
SWEP.Primary.ClipSize      = 12
SWEP.Primary.DefaultClip   = 100
SWEP.Primary.Delay         = 0.15
SWEP.Primary.Automatic     = false
SWEP.Primary.Ammo          = "css_45acp"
SWEP.Primary.Cone          = 0.010
SWEP.Primary.MoveCone      = 0.034
SWEP.Primary.AirCone       = 0.12
SWEP.Primary.Recoil        = 0.95
SWEP.Primary.SideRecoil    = 0.35

SWEP.CSSMoveSpeed       = 250
SWEP.ArmorRatio         = 0.50
SWEP.PenetrationPower   = 1

-- Съёмный глушитель (E + R или E + ПКМ)
SWEP.HasSilencer        = true

-- Прицеливание через мушку (ПКМ)
SWEP.IronSightsPos      = Vector(-5.91, -4.0, 2.84)
SWEP.IronSightsAng      = Vector(-0.5, 0, 0)
SWEP.IronFOV            = 72
