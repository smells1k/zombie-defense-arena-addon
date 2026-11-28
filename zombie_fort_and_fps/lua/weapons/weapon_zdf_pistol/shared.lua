-- ============================================================================
-- ZDF — УСИЛЕННЫЙ 9mm ПИСТОЛЕТ «СТРАЖ» (стартовое оружие)
-- HL2-девятка была ужасна (крошечный урон, слабый темп). Это та же модель
-- (вид/мир модели HL2 — контент не нужен), но нормальные ТТХ:
-- урон 26, магазин 18, темп выше. Старт: только пистолет, остальное —
-- покупай в B-меню / подбирай лут с земли.
-- ============================================================================
SWEP.PrintName = "9mm «Страж»"
SWEP.Author = "ZDF"
SWEP.Purpose = "Стартовый пистолет выживания"
SWEP.Instructions = "ЛКМ — выстрел • R — перезарядка"
SWEP.Spawnable = true
SWEP.AdminOnly = false
SWEP.UseHands = true
SWEP.Category = "ZDF"

SWEP.ViewModel = "models/weapons/v_pistol.mdl"
SWEP.WorldModel = "models/weapons/w_pistol.mdl"
SWEP.HoldType = "pistol"

SWEP.Primary.ClipSize = 18
SWEP.Primary.DefaultClip = 36
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "Pistol"
SWEP.Primary.Damage = 26

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.Slot = 1
SWEP.SlotPos = 2

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
end

function SWEP:PrimaryAttack()
    self:SetNextPrimaryFire(CurTime() + 0.19)
    if not self:CanPrimaryAttack() then return end

    self:EmitSound("weapons/pistol/pistol_fire2.wav", 82, math.random(94, 106), 1, CHAN_WEAPON)
    self:ShootBullet(self.Primary.Damage, 1, 0.012)
    self:TakePrimaryAmmo(1)
    self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
    self:GetOwner():SetAnimation(PLAYER_ATTACK1)

    if SERVER then
        self:GetOwner():ViewPunch(Angle(-1.6, 0, 0))
    end
end

function SWEP:Reload()
    if self:GetOwner():GetAmmoCount(self.Primary.Ammo) <= 0 then return end
    if self:Clip1() >= self.Primary.ClipSize then return end
    self:SetNextPrimaryFire(CurTime() + 1.4)
    self:DefaultReload(ACT_VM_RELOAD)
end
