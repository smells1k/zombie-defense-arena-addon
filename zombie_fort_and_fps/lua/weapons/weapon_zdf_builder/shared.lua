if SERVER then
    AddCSLuaFile()
end

SWEP.PrintName          = "Инженерный Планшет Стройки ($)"
SWEP.Author             = "Zombie Defense"
SWEP.Instructions       = "ЛКМ: Построить за $  |  ПКМ или [F3]: Каталог построек  |  [R]: Повернуть на 45°"
SWEP.Category           = "Zombie Fortifications"
SWEP.Spawnable          = true
SWEP.AdminOnly          = false

SWEP.ViewModel          = "models/weapons/c_slam.mdl"
SWEP.WorldModel         = "models/weapons/w_slam.mdl"
SWEP.UseHands           = true
SWEP.Slot               = 5
SWEP.SlotPos            = 1
SWEP.DrawAmmo           = false
SWEP.DrawCrosshair      = true

SWEP.Primary.ClipSize       = -1
SWEP.Primary.DefaultClip    = -1
SWEP.Primary.Automatic      = false
SWEP.Primary.Ammo           = "none"

SWEP.Secondary.ClipSize     = -1
SWEP.Secondary.DefaultClip  = -1
SWEP.Secondary.Automatic    = false
SWEP.Secondary.Ammo         = "none"

function SWEP:Initialize()
    self:SetHoldType("slam")
end

function SWEP:GetSelectedBlueprint()
    local owner = self:GetOwner()
    local idx = IsValid(owner) and owner:GetNWInt("ZDF_SelectedBP", 1) or 1
    return ZDF.Builder.Catalog[idx] or ZDF.Builder.Catalog[1]
end

function SWEP:PrimaryAttack()
    self:SetNextPrimaryFire(CurTime() + 0.35)
    if CLIENT then return end
    local ply = self:GetOwner()
    if not IsValid(ply) then return end
    local bp = self:GetSelectedBlueprint()
    if not bp then return end
    local rot = ply:GetNWInt("ZDF_BuildRot", 0)
    ZDF.Builder.PlacePaidStructure(ply, bp.cls, rot)
end

function SWEP:SecondaryAttack()
    self:SetNextSecondaryFire(CurTime() + 0.35)
    if SERVER then
        local ply = self:GetOwner()
        if IsValid(ply) then
            net.Start("ZDF_OpenBuildCatalog")
            net.Send(ply)
        end
    end
end

function SWEP:Reload()
    local now = CurTime()
    if (self._nextRotAt or 0) > now then return end
    self._nextRotAt = now + 0.25
    if SERVER then
        local ply = self:GetOwner()
        if not IsValid(ply) then return end
        local nxt = ((ply:GetNWInt("ZDF_BuildRot", 0) + 45) % 360)
        ply:SetNWInt("ZDF_BuildRot", nxt)
        ply:EmitSound("buttons/blip1.wav", 62, 108, 0.7)
    end
end

if CLIENT then
    local matWire = Material("models/wireframe")

    function SWEP:DrawHUD()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local bp = self:GetSelectedBlueprint()
        if not bp then return end
        local cost = ZDF.Builder.GetDiscountedCost(ply, bp.cost)
        local cash = ZDF.Economy and ZDF.Economy.GetCash(ply) or 0
        local rot  = ply:GetNWInt("ZDF_BuildRot", 0)

        local sw, sh = ScrW(), ScrH()
        local w, h = 500, 68
        local x, y = math.floor((sw - w) * 0.5), sh - 135
        surface.SetDrawColor(12, 17, 24, 232)
        surface.DrawRect(x, y, w, h)
        local col = (cash >= cost) and Color(86, 235, 145) or Color(255, 90, 80)
        surface.SetDrawColor(col)
        surface.DrawOutlinedRect(x, y, w, h, 2)

        draw.SimpleText(string.format("СТРОЙКА: %s  —  $%d  (Поворот: %d°)", bp.name, cost, rot), "ZDF_UI_Bold", sw * 0.5, y + 20, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("ЛКМ: Поставить  •  ПКМ / [F3]: Выбрать постройку  •  [R] в воздух: Повернуть 45°", "ZDF_UI_Small", sw * 0.5, y + 46, Color(205, 220, 235), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end
