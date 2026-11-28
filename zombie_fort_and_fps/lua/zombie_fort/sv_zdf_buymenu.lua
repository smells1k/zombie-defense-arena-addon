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
util.AddNetworkString("ZDF_BuyPricesRequest")
util.AddNetworkString("ZDF_BuyPrices")
util.AddNetworkString("ZDF_BuyPriceFix")

-- БЛОК-ЛИСТ: классы через запятую — скрыть из B-меню и лута (мусорные
-- свепы типа флешшет-пушки). Пример: zdf_buymenu_block weapon_flashpunch,weapon_xyz
local cvBlock = CreateConVar("zdf_buymenu_block", "", { FCVAR_ARCHIVE, FCVAR_REPLICATED },
    "Классы оружия через запятую, скрытые из B-меню и лута")
local function Blocked(cls)
    local s = cvBlock:GetString()
    if s == "" then return false end
    for w in string.gmatch(string.lower(s), "[^,%s]+") do
        if w == string.lower(cls) then return true end
    end
    return false
end
ZDF = ZDF or {}
ZDF.BuyBlocked = Blocked

-- ГМОДОВСКОЕ (HL2) ОРУЖИЕ У ТОРГОВЦА НЕ ПРОДАЁТСЯ
local HL2_EXCLUDE = {
    weapon_pistol = true, weapon_357 = true, weapon_smg1 = true, weapon_ar2 = true,
    weapon_shotgun = true, weapon_crossbow = true, weapon_rpg = true, weapon_frag = true,
    weapon_slam = true, weapon_crowbar = true, weapon_physcannon = true, weapon_physgun = true,
    gmod_tool = true, gmod_camera = true, weapon_zdf_builder = true, weapon_zdf_pistol = true,
}
ZDF_HL2_EXCLUDE = HL2_EXCLUDE

-- КАТЕГОРИИ, ТРЕБУЮЩИЕ ТОРГОВЦА: любое боевое оружие/гранаты/ножи.
-- Патроны и снаряжение (equipment) — всегда доступны.
local TRADER_ONLY_TIER = { pistol = true, smg = true, shotgun = true, rifle = true, mg = true, sniper = true, nade = true, melee = true }

local function NeedTrader(tierOrCat)
    return TRADER_ONLY_TIER[tierOrCat] or false
end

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

-- Выдать оружие. Патроны пачкой — ТОЛЬКО стрелковому оружию: у гранат/ножей/
-- припасов «ClipSize*5» превращался в свал (251 граната за один фраг!).
local GUN_TIERS = { pistol = true, smg = true, shotgun = true, rifle = true, mg = true, sniper = true }

local function GiveWeaponWithAmmo(ply, class)
    ply:Give(class)
    local _, tier
    if ZDF.BuyPrice then _, tier = ZDF.BuyPrice(weapons.GetStored(class), class) end
    if tier and not GUN_TIERS[tier] then return end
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
    -- Цена ПО КАТЕГОРИИ оружия (sh_zdf_buymenu_pricing.lua), а не одна на всё
    local price, tier
    if ZDF.BuyPrice then price, tier = ZDF.BuyPrice(sw, class) end
    price = price or cvSbPrice:GetInt()

    -- ТОРГОВЕЦ: боевое оружие покупается ТОЛЬКО пока торговец на карте
    if NeedTrader(tier) and not GetGlobalBool("ZDF_TraderHere", false) then
        ply:PrintMessage(HUD_PRINTCENTER, "Оружие продаёт ТОРГОВЕЦ — он приезжает после волны!")
        ply:EmitSound("buttons/button10.wav", 55, 120, 0.7)
        return
    end

    if ply:HasWeapon(class) then
        local w = ply:GetWeapon(class)
        if IsValid(w) and w:GetPrimaryAmmoType() and w:GetPrimaryAmmoType() >= 0 then
            ply:GiveAmmo(Clip1(w) * 3, w:GetPrimaryAmmoType(), true)
        end
        ply:ChatPrint("[Магазин] Это оружие уже есть — докинуты патроны.")
        return
    end

    if Cash(ply) < price then
        ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств! Нужно $" .. price)
        PriceFix(ply, "sb_" .. class, price, tier)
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

    -- ТОРГОВЕЦ: снаряжение (броня и пр.) доступно всегда, оружие — у торговца
    if item.category ~= "equipment" and not GetGlobalBool("ZDF_TraderHere", false) then
        ply:PrintMessage(HUD_PRINTCENTER, "Оружие продаёт ТОРГОВЕЦ — он приезжает после волны!")
        ply:EmitSound("buttons/button10.wav", 55, 120, 0.7)
        return
    end

    local price = item.price or 0
    if Cash(ply) < price then
        ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!")
        PriceFix(ply, key, price, "css")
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

-- ---------------------------------------------------------------------------
-- ЕДИНЫЙ ИСТОЧНИК ЦЕН = СЕРВЕР: клиент запрашивает прайс при открытии меню
-- и показывает РОВНО то, что сервер спишет. При «недостатке средств» сервер
-- дополнительно проталкивает реальную цену (ZDF_BuyPriceFix) — меню
-- самоисправляется, даже если локальные файлы клиента старше серверных.
-- ---------------------------------------------------------------------------
local function PriceFix(ply, key, price, tier)
    net.Start("ZDF_BuyPriceFix")
        net.WriteString(key)
        net.WriteUInt(math.min(price or 0, 65535), 16)
        net.WriteString(tier or "")
    net.Send(ply)
end

local function CollectPriceList()
    local out = {}
    if ZDF.BuyPrice then
        for _, w in ipairs(weapons.GetList()) do
            local cls = w.ClassName
            if cls and w.Spawnable ~= false
                and cls ~= "weapon_base"
                and not string.find(cls, "^gmod_")
                and not string.find(cls, "^weapon_css_")
                and not string.find(cls, "_base$")
                and not HL2_EXCLUDE[cls] then
                local sw = weapons.GetStored(cls)
                if sw and not Blocked(cls) then
                    local price, tier = ZDF.BuyPrice(sw, cls)
                    out[#out + 1] = { k = "sb_" .. cls, p = price or 0, t = tier or "" }
                end
            end
        end
    end
    if CSS_CFG and CSS_CFG.Items then
        for key, item in pairs(CSS_CFG.Items) do
            if item.class and weapons.GetStored(item.class) then
                out[#out + 1] = { k = key, p = item.price or 0, t = "css" }
            end
        end
    end
    return out
end

net.Receive("ZDF_BuyPricesRequest", function(_, ply)
    if not IsValid(ply) then return end
    local list = CollectPriceList()
    net.Start("ZDF_BuyPrices")
        net.WriteUInt(#list, 16)
        for _, it in ipairs(list) do
            net.WriteString(it.k)
            net.WriteUInt(math.min(it.p, 65535), 16)
            net.WriteString(it.t)
        end
    net.Send(ply)
end)

print("[ZDF] sv_zdf_buymenu.lua загружен: магазин на [B] (каталог CS:S + всё оружие Sandbox)")
