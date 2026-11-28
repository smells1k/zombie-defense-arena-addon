AddCSLuaFile()

SWEP.Base               = "weapon_css_base"
SWEP.PrintName          = "Maverick M4A1 Carbine"
SWEP.Category           = "Counter-Strike: Source"
SWEP.Spawnable          = true

SWEP.Slot               = 2
SWEP.SlotPos            = 11
SWEP.CSSSlot            = CSS_SLOT_PRIMARY
SWEP.IconLetter         = "w"

SWEP.HoldType           = "ar2"
SWEP.ViewModelFOV       = 64
SWEP.ViewModel          = "models/weapons/cstrike/c_rif_m4a1.mdl"
SWEP.WorldModel         = "models/weapons/w_rif_m4a1.mdl"
SWEP.WorldModelUnsilenced = "models/weapons/w_rif_m4a1.mdl"
SWEP.WorldModelSilenced   = "models/weapons/w_rif_m4a1_silencer.mdl"

SWEP.Primary.Sound         = Sound("weapons/m4a1/m4a1_unsil-1.wav")
SWEP.Primary.SilencedSound = Sound("weapons/m4a1/m4a1-1.wav")
SWEP.SilencerAttachSound   = Sound("weapons/m4a1/m4a1_silencer_on.wav")
SWEP.SilencerDetachSound   = Sound("weapons/m4a1/m4a1_silencer_off.wav")
SWEP.SilencedSoundLevel    = 64
SWEP.ReloadDuration        = 3.05
SWEP.Primary.Damage        = 33
SWEP.SilencedDamage        = 32
SWEP.Primary.ClipSize      = 30
SWEP.Primary.DefaultClip   = 120
SWEP.Primary.Delay         = 0.090
SWEP.Primary.Automatic     = true
SWEP.Primary.Ammo          = "css_556mm"
SWEP.Primary.Cone          = 0.008
SWEP.Primary.MoveCone      = 0.072
SWEP.Primary.AirCone       = 0.19
SWEP.Primary.Recoil        = 1.25
SWEP.Primary.SideRecoil    = 0.50

SWEP.CSSMoveSpeed       = 230
SWEP.ArmorRatio         = 0.70
SWEP.PenetrationPower   = 2

-- Съёмный глушитель (E + R или E + ПКМ)
SWEP.HasSilencer        = true

SWEP.IronSightsPos      = Vector(-7.58, -9.2, 0.55)
SWEP.IronSightsAng      = Vector(2.60, -1.30, -3.60)
SWEP.IronFOV            = 64
