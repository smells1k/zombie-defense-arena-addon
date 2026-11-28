-- ============================================================================
-- ZDF — ЦЕНООБРАЗОВАНИЕ МАГАЗИНА [B] ДЛЯ ОРУЖИЯ SANDBOX (shared: сервер+клиент)
-- Цена определяется по КАТЕГОРИИ оружия (у M9K это Category, у остальных —
-- имя/класс и характеристики), а не одной цифрой на всё:
--   припасы/медицина $100 • ножи $150 • гранаты $250 • пистолеты $300
--   ПП $500 • дробовики $600 • винтовки $700 • пулемёты $800 • снайперки $1000
-- Сервер списывает ЭТУ ЖЕ цену, что показывает меню (один общий код).
-- ============================================================================
ZDF = ZDF or {}

ZDF.BuyTiers = {
    utility = 100,  -- припасы/аптечки/стимы/ящики/инструменты
    melee   = 150,  -- ближний бой
    nade    = 250,  -- гранаты/взрывчатка
    pistol  = 300,
    smg     = 500,
    shotgun = 600,
    rifle   = 700,
    mg      = 800,
    sniper  = 1000,
}

ZDF.BuyTierNames = {
    utility = "Припасы/снаряжение",
    melee   = "Ближний бой",
    nade    = "Гранаты/взрывчатка",
    pistol  = "Пистолеты",
    smg     = "Пистолеты-пулемёты",
    shotgun = "Дробовики",
    rifle   = "Винтовки/штурмовые",
    mg      = "Пулемёты",
    sniper  = "Снайперские",
}

local function L(s) return string.lower(tostring(s or "")) end

local function NameTier(tag)
    if string.find(tag,"sniper") or string.find(tag,"awp") or string.find(tag,"scout")
       or string.find(tag,"ssg") or string.find(tag,"barrett") or string.find(tag,"intervention")
       or string.find(tag,"svd") or string.find(tag,"m110") or string.find(tag,"remington 700")
       or string.find(tag,"снайпер") then return "sniper" end
    if string.find(tag,"shotgun") or string.find(tag,"дробов") or string.find(tag,"sawed")
       or string.find(tag,"xm1014") or string.find(tag,"super90") or string.find(tag,"aa12")
       or string.find(tag,"uts-15") or string.find(tag,"uts15") or string.find(tag,"serbu")
       or string.find(tag,"1887") or string.find(tag,"trench") or string.find(tag,"nova")
       or string.find(tag,"pump") then return "shotgun" end
    if string.find(tag,"pistol") or string.find(tag,"deagle") or string.find(tag,"glock")
       or string.find(tag,"usp") or string.find(tag,"1911") or string.find(tag,"colt")
       or string.find(tag,"beretta") or string.find(tag,"p228") or string.find(tag,"p250")
       or string.find(tag,"fn57") or string.find(tag,"five seven") or string.find(tag,"mp412")
       or string.find(tag,"python") or string.find(tag,"revolver") or string.find(tag,"пистол") then return "pistol" end
    if string.find(tag,"smg") or string.find(tag,"mp5") or string.find(tag,"mp7") or string.find(tag,"mp9")
       or string.find(tag,"uzi") or string.find(tag,"mac10") or string.find(tag,"mac-10")
       or string.find(tag,"p90") or string.find(tag,"ump") or string.find(tag,"vector")
       or string.find(tag,"bizon") or string.find(tag,"kriss") or string.find(tag,"tec9")
       or string.find(tag,"tec-9") or string.find(tag,"tmp") or string.find(tag,"stirling") then return "smg" end
    if string.find(tag,"lmg") or string.find(tag,"minigun") or string.find(tag,"m249")
       or string.find(tag,"rpd") or string.find(tag,"rpk") or string.find(tag,"mg36")
       or string.find(tag,"pkm") or string.find(tag,"browning") or string.find(tag,"пулем") then return "mg" end
    if string.find(tag,"grenade") or string.find(tag,"гранат") or string.find(tag,"flash")
       or string.find(tag,"smoke") or string.find(tag,"c4") or string.find(tag,"sticky")
       or string.find(tag,"m79") or string.find(tag,"thumper") or string.find(tag,"rpg")
       or string.find(tag,"rocket") or string.find(tag,"bazooka") or string.find(tag,"nade") then return "nade" end
    if string.find(tag,"knife") or string.find(tag,"нож") or string.find(tag,"machete")
       or string.find(tag,"katana") or string.find(tag,"sword") or string.find(tag,"меч")
       or string.find(tag,"axe") or string.find(tag,"топор") or string.find(tag,"hammer")
       or string.find(tag,"молот") or string.find(tag,"crowbar") or string.find(tag,"melee") then return "melee" end
    if string.find(tag,"rifle") or string.find(tag,"ak47") or string.find(tag,"ak-47")
       or string.find(tag,"ak74") or string.find(tag,"m4") or string.find(tag,"m16")
       or string.find(tag,"ar15") or string.find(tag,"ar-15") or string.find(tag,"famas")
       or string.find(tag,"aug") or string.find(tag,"g36") or string.find(tag,"scar")
       or string.find(tag,"galil") or string.find(tag,"hk416") or string.find(tag,"винтов") then return "rifle" end
    return nil
end

function ZDF.BuyTierOf(sw, cls)
    -- утилитарные припасы (медкиты/стимы/ящики патронов/броня/инструменты) —
    -- ищем ДО всего остального, чтобы не попадали под цену пушек
    local tag = L(cls) .. " " .. L(sw and sw.PrintName)
    if string.find(tag,"medkit") or string.find(tag,"medic") or string.find(tag,"medical")
       or string.find(tag,"stim") or string.find(tag,"ammo") or string.find(tag,"supply")
       or string.find(tag,"припас") or string.find(tag,"аптеч") or string.find(tag,"бандаж")
       or string.find(tag,"armor") or string.find(tag,"plate") or string.find(tag,"bandage")
       or string.find(tag,"health") or string.find(tag,"tool") or string.find(tag,"lantern")
       or string.find(tag,"flashlight") or string.find(tag,"комплект") then return "utility" end

    -- 1) Категория аддона (самая надёжная — у M9K и подобных)
    local cat = L(sw and sw.Category)
    if cat ~= "" then
        if string.find(cat,"sniper") then return "sniper" end
        if string.find(cat,"shotgun") then return "shotgun" end
        if string.find(cat,"pistol") then return "pistol" end
        if string.find(cat,"sub") or string.find(cat,"smg") then return "smg" end
        if string.find(cat,"assault") or string.find(cat,"rifle") then return "rifle" end
        if string.find(cat,"heavy") or string.find(cat,"machine") then return "mg" end
        if string.find(cat,"special") then return "rifle" end
        if string.find(cat,"melee") or string.find(cat,"knife") then return "melee" end
    end

    -- 2) Имя/класс
    local t = NameTier(L(cls) .. " " .. L(sw and sw.PrintName))
    if t then return t end

    -- 3) Характеристики как последний шанс
    local prim = sw and sw.Primary or nil
    local dmg  = tonumber(prim and prim.Damage) or 0
    local clip = tonumber(prim and prim.ClipSize) or 0
    if dmg >= 65 and clip <= 12 then return "sniper" end
    if clip >= 80 then return "mg" end
    if clip >= 45 then return "smg" end
    if dmg >= 40 then return "rifle" end
    if clip <= 20 then return "pistol" end
    if dmg > 0 then return "smg" end
    return "utility" -- урона нет => не боевое оружие (припасы/инструменты)
end

function ZDF.BuyPrice(sw, cls)
    local t = ZDF.BuyTierOf(sw, cls)
    return ZDF.BuyTiers[t] or 400, t
end
