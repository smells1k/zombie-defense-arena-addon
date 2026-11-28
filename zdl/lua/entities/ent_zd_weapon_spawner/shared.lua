ENT.Type            = "anim"
ENT.Base            = "base_gmodentity"
ENT.PrintName       = "Спавнер оружия (SMG1)"
ENT.Author          = "Zombie Defense"
ENT.Category        = "Zombie Defense"
ENT.Spawnable       = true
ENT.AdminOnly       = false
ENT.RenderGroup     = RENDERGROUP_BOTH

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "WeaponClass")
    self:NetworkVar("String", 1, "WeaponTitle")
    self:NetworkVar("String", 2, "PreviewModel")
    self:NetworkVar("Float",  0, "RespawnDelay")
    self:NetworkVar("Float",  1, "NextRespawnTime")
    self:NetworkVar("Int",    0, "ExtraMags")
    self:NetworkVar("Int",    1, "PadStyle")
    self:NetworkVar("Bool",   0, "IsReady")
    self:NetworkVar("Bool",   1, "TouchPickup")
    self:NetworkVar("Bool",   2, "PaidMode")
    self:NetworkVar("Int",    2, "WeaponPrice")
    self:NetworkVar("Int",    3, "RolledPrice")
    self:NetworkVar("String", 3, "CategoryLabel")
    self:NetworkVar("Bool",   3, "RerollEachCD")
end

function ENT:IsPaidActive()
    if self:GetPaidMode() then return true end
    local cv = GetConVar("zd_spawners_paid_all")
    return cv and cv:GetBool() or false
end

function ENT:GetEffectivePrice()
    local p = self:GetWeaponPrice()
    if p and p > 0 then return p end
    local rp = self:GetRolledPrice()
    if rp and rp > 0 then return rp end
    return ZD.GetAutoPriceForClass(self:GetWeaponClass())
end

function ENT:GetCategoryLabelSafe()
    local lbl = self:GetCategoryLabel()
    if lbl and lbl ~= "" then return lbl end
    if ZD.GetCategoryForClass then
        return ZD.GetCategoryForClass(self:GetWeaponClass()).label
    end
    return "Оружие"
end
