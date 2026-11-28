-- ============================================================================
-- ZDF — МАГАЗИН ОРУЖИЯ НА КЛАВИШУ [B] (серверная часть; порт из css_sandbox)
--
-- Каталог CS:S (CSS_CFG, цены как в CS:S) + вкладка «ВСЁ ОРУЖИЕ (Sandbox)»:
-- все загруженные SWEP из аддонов (M9K и др.) с ценой zdf_sb_weapon_price.
-- Деньги — экономика ZDF ($, NW ZDF_Cash). Закупка в любом месте, пока игрок
-- жив. Интерфейс — cl_zdf_buymenu.lua (клиентский файл).
-- ============================================================================
if not SERVER then return end

util.AddNetworkString("ZDF_OpenBuyMenu")
util.AddNetworkString("ZDF_BuyItem")
util.AddNetworkString("ZDF_BuyAmmo")

local cvSbPrice   = CreateConVar("zdf_sb_weapon_price", "600", { FCVAR_ARCHIVE, FCVAR_REPLICATED },
    "Цена любого оружия из вкладки «Всё оружие (Sandbox)»")
local cvAmmoPrice = CreateConVar("zdf_ammo_price", "50", { FCVAR_ARCHIVE },
    "Цена закупки боеприпасов в B-меню")

local function Cash(p) return (ZDF.Economy and ZDF.Economy.GetCash and ZDF.Economy.GetCash(p)) or p:GetNWInt("ZDF_Cash", 0) end
local function Pay(p, sum)
    if ZDF.Economy and ZDF.Economy.AddCash then
        ZDF.Economy.AddCash(p, -sum)
    else
        p:SetNWInt("ZDF_Cash", math.max(0, p:GetNWInt("ZDF_Cash", 0) - sum))
    end
end

-- [B] — открыть/закрыть меню закупки (работает и у друга на сервере)
hook.Add("PlayerButtonDown", "ZDF_BuyMenuKey", function(ply, btn)
    if btn ~= KEY_B then return end
    if not IsValid(ply) or ply:IsBot() or not ply:Alive() then return end
    net.Start("ZDF_OpenBuyMenu")
    net.Send(ply)
end)

local function Clip1(w)
    local c = (w.Primary and w.Primary.ClipSize) or (w.GetMaxClip1 and w:GetMaxClip1())
    c = tonumber(c)
    return (c and c > 0) and math.max(30, math.floor(c)) or 30
end

-- Выдать оружие + запас патронов (5 магазинов основной / 12 вторичный)
local function GiveWeaponWithAmmo(ply, class)
    ply:Give(class)
    timer.Simple(0.1, function()
        if not IsValid(ply) then return end
        local w = ply:GetWeapon(class)
        if not IsValid(w) then return end
        local t = w:GetPrimaryAmmoType()
        if t and t >= 0 then ply:GiveAmmo(Clip1(w) * 5, t, true) end
        local s = w:GetSecondaryAmmoType()
        if s and s >= 0 then ply:GiveAmmo(12, s, true) end
    end)
end

-- Закупка: ключ "sb_<класс>" = вкладка Sandbox, иначе — предмет каталога CS:S
net.Receive("ZDF_BuyItem", function(_, ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local key = net.ReadString()

    if string.sub(key, 1, 3) == "sb_" then
        local class = string.sub(key, 4)
    local sw = weapons.GetStored(class)
    if not sw then ply:ChatPrint("[Магазин] Оружие не найдено: " .. class) return end
    -- Цена ПО КАТЕГОРИИ оружия (ш_zdf_buymenu_pricing.lua), а не одна на всё
    local price = (ZDF.BuyPrice and select(1, ZDF.BuyPrice(sw, class))) or cvSbPrice:GetInt()

        if ply:HasWeapon(class) then
            local w = ply:GetWeapon(class)
            if IsValid(w) and w:GetPrimaryAmmoType() and w:GetPrimaryAmmoType() >= 0 then
                ply:GiveAmmo(Clip1(w) * 3, w:GetPrimaryAmmoType(), true)
            end
            ply:ChatPrint("[Магазин] Это оружие уже есть — докинуты патроны.")
            return
        end

        local price = cvSbPrice:GetInt()
        if Cash(ply) < price then
            ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств! Нужно $" .. price)
            return
        end
        Pay(ply, price)
        GiveWeaponWithAmmo(ply, class)
        ply:PrintMessage(HUD_PRINTCENTER, "Куплено: " .. (sw.PrintName or class) .. " за $" .. price)
        return
    end

    local item = CSS_CFG and CSS_CFG.Items and CSS_CFG.Items[key]
    if not item then ply:ChatPrint("[Магазин] Предмет не найден: " .. key) return end

    local class = item.class
    if not class or not weapons.GetStored(class) then
        ply:ChatPrint("[Магазин] Предмет недоступен в этом режиме: " .. (item.short or key))
        return
    end

    if ply:HasWeapon(class) then
        ply:ChatPrint("[Магазин] Это оружие уже есть.")
        return
    end

    local price = item.price or 0
    if Cash(ply) < price then
        ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!")
        return
    end
    Pay(ply, price)
    GiveWeaponWithAmmo(ply, class)
    ply:PrintMessage(HUD_PRINTCENTER, "Куплено: " .. (item.short or class) .. " за $" .. price)
end)

-- Боеприпасы: slot 0 = основное оружие, 1 = пистолет
net.Receive("ZDF_BuyAmmo", function(_, ply)
    if not IsValid(ply) or not ply:Alive() then return end
    local slot = net.ReadUInt(3)
    local want = (slot == 0) and 2 or 1
    local price = cvAmmoPrice:GetInt()

    for _, w in ipairs(ply:GetWeapons()) do
        if IsValid(w) and w.Slot == want and w:GetPrimaryAmmoType() and w:GetPrimaryAmmoType() >= 0 then
            if Cash(ply) < price then
                ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!")
                return
            end
            Pay(ply, price)
            ply:GiveAmmo(Clip1(w) * 3, w:GetPrimaryAmmoType(), true)
            ply:PrintMessage(HUD_PRINTCENTER, "Боеприпасы куплены за $" .. price)
            return
        end
    end
    ply:PrintMessage(HUD_PRINTCENTER, "Нет оружия в этом слоте!")
end)

print("[ZDF] sv_zdf_buymenu.lua загружен: магазин на [B] (каталог CS:S + всё оружие Sandbox)")
