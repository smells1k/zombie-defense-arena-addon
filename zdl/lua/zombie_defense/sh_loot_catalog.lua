ZD = ZD or {}
ZD.Catalog = ZD.Catalog or {}

-- Built-in Half-Life 2 engine weapons (not always returned by weapons.GetList())
ZD.Catalog.HL2Weapons = {
    { class = "weapon_crowbar",    name = "Монтировка (Crowbar)",        model = "models/weapons/w_crowbar.mdl",        tier = 1, ammo = nil },
    { class = "weapon_stunstick",  name = "Электродубинка (Stunstick)",  model = "models/weapons/w_stunbaton.mdl",      tier = 1, ammo = nil },
    { class = "weapon_pistol",     name = "9мм Пистолет (Pistol)",       model = "models/weapons/w_pistol.mdl",         tier = 1, ammo = "Pistol",     clip = 18 },
    { class = "weapon_357",        name = "Револьвер .357 Magnum",       model = "models/weapons/w_357.mdl",            tier = 2, ammo = "357",        clip = 6  },
    { class = "weapon_smg1",       name = "Пистолет-пулемёт SMG1",       model = "models/weapons/w_smg1.mdl",           tier = 1, ammo = "SMG1",       clip = 45 },
    { class = "weapon_shotgun",    name = "Дробовик SPAS-12",            model = "models/weapons/w_shotgun.mdl",        tier = 2, ammo = "Buckshot",   clip = 6  },
    { class = "weapon_ar2",        name = "Импульсная винтовка AR2",     model = "models/weapons/w_irifle.mdl",         tier = 2, ammo = "AR2",        clip = 30 },
    { class = "weapon_crossbow",   name = "Арбалет Сопротивления",       model = "models/weapons/w_crossbow.mdl",       tier = 3, ammo = "XBowBolt",   clip = 4  },
    { class = "weapon_frag",       name = "Осколочная граната",          model = "models/weapons/w_grenade.mdl",        tier = 2, ammo = "Grenade",    clip = 2  },
    { class = "weapon_slam",       name = "Взрывчатка S.L.A.M.",         model = "models/weapons/w_slam.mdl",           tier = 3, ammo = "slam",       clip = 2  },
    { class = "weapon_rpg",        name = "РПГ Ракетомёт (RPG)",         model = "models/weapons/w_rocket_launcher.mdl",tier = 3, ammo = "RPG_Round",  clip = 2  },
}

ZD.Catalog.SupplyItems = {
    { class = "item_healthvial",      name = "Малая аптечка (+10 HP)",       model = "models/healthvial.mdl",                    tier = 1, kind = "entity" },
    { class = "item_healthkit",       name = "Аптечка (+25 HP)",             model = "models/items/healthkit.mdl",               tier = 2, kind = "entity" },
    { class = "item_battery",         name = "Батарея брони (+15 Брони)",    model = "models/items/battery.mdl",                 tier = 1, kind = "entity" },
    { class = "item_ammo_pistol",     name = "Патроны пистолета (9мм)",      model = "models/items/boxsrounds.mdl",              tier = 1, kind = "ammo", ammoType = "Pistol",   amount = 36 },
    { class = "item_ammo_smg1",       name = "Патроны ПП (SMG1)",            model = "models/items/boxmrounds.mdl",              tier = 1, kind = "ammo", ammoType = "SMG1",     amount = 90 },
    { class = "item_box_buckshot",    name = "Картечь для дробовика",        model = "models/items/boxbuckshot.mdl",             tier = 2, kind = "ammo", ammoType = "Buckshot", amount = 20 },
    { class = "item_ammo_ar2",        name = "Импульсные патроны AR2",       model = "models/items/combine_rifle_cartridge01.mdl", tier = 2, kind = "ammo", ammoType = "AR2",    amount = 60 },
    { class = "item_ammo_357",        name = "Патроны .357 Magnum",          model = "models/items/357ammo.mdl",                 tier = 2, kind = "ammo", ammoType = "357",      amount = 12 },
    { class = "item_ammo_crossbow",   name = "Раскалённые болты арбалета",   model = "models/items/crossbowrounds.mdl",          tier = 3, kind = "ammo", ammoType = "XBowBolt", amount = 6  },
    { class = "item_rpg_round",       name = "Ракета для РПГ",               model = "models/weapons/w_missile_closed.mdl",      tier = 3, kind = "ammo", ammoType = "RPG_Round",amount = 2  },
    { class = "zd_universal_ammo",    name = "Боекомплект к текущему оружию",model = "models/items/boxmrounds.mdl",              tier = 1, kind = "current_ammo", clips = 3 },
    -- ДЕНЬЖНЫЕ ПАЧКИ: лут ящиков и воздушных дропов (ZDF экономика)
    { class = "zd_money_small", name = "Пачка мелких денег ($150)",   model = "models/props_junk/cardboard_box004a.mdl",            tier = 1, kind = "money", amount = 150 },
    { class = "zd_money_mid",   name = "Пачка денег ($300)",          model = "models/props_junk/cardboard_box001a.mdl",            tier = 2, kind = "money", amount = 300 },
    { class = "zd_money_large", name = "Большая пачка денег ($550)",  model = "models/props_c17/suitCase_passenger_physics.mdl",    tier = 3, kind = "money", amount = 550 },
}

ZD.Catalog.ChestModels = {
    { label = "Ящик боеприпасов Альянса (аним. крышка)", model = "models/items/ammocrate_smg1.mdl" },
    { label = "Тяжёлый оружейный ящик AR2 (аним. крышка)", model = "models/items/ammocrate_ar2.mdl" },
    { label = "Ящик картечи / снаряжения (аним. крышка)", model = "models/items/ammocrate_buckshot.mdl" },
    { label = "Гранатный спец-ящик (аним. крышка)",       model = "models/items/ammocrate_grenade.mdl" },
    { label = "Деревянный ящик снабжения",                model = "models/items/item_item_crate.mdl" },
    { label = "Большой деревянный ящик",                  model = "models/props_junk/wood_crate001a.mdl" },
}

local BLACKLIST_CLASSES = {
    weapon_physgun = true,
    weapon_physcannon = true,
    gmod_tool = true,
    gmod_camera = true,
    weapon_medkit = false,
    weapon_fists = true,
    weapon_cu_medhands = true,
    manhack_welder = true,
    flechette_gun = true,
}

local function GuessWeaponTier(class, swep)
    local low = string.lower(class or "")
    local slot = tonumber(swep and swep.Slot) or 2
    if string.find(low, "rpg") or string.find(low, "sniper") or string.find(low, "awp") or string.find(low, "barrett")
        or string.find(low, "lmg") or string.find(low, "m249") or string.find(low, "minigun") or string.find(low, "gauss") then
        return 3
    end
    if slot <= 1 or string.find(low, "pistol") or string.find(low, "glock") or string.find(low, "usp")
        or string.find(low, "knife") or string.find(low, "melee") or string.find(low, "smg") or string.find(low, "mp5") then
        return 1
    end
    if slot >= 3 then
        return 3
    end
    return 2
end

function ZD.Catalog.GetAllSpawnables()
    local map = {}
    local listOut = {}

    local function AddEntry(entry)
        if not entry or not entry.class or entry.class == "" then return end
        if map[entry.class] then return end
        map[entry.class] = entry
        table.insert(listOut, entry)
    end

    for _, w in ipairs(ZD.Catalog.HL2Weapons) do
        AddEntry({
            class = w.class,
            name = w.name,
            category = "Half-Life 2",
            model = w.model,
            tier = w.tier or 1,
            kind = "weapon",
            ammoType = w.ammo,
            clipSize = w.clip or 30,
        })
    end

    for _, swep in ipairs(weapons.GetList() or {}) do
        local cls = swep.ClassName
        if cls and swep.Spawnable and not swep.AdminOnly and not BLACKLIST_CLASSES[cls] and not map[cls] then
            local wm = (swep.WorldModel and swep.WorldModel ~= "") and swep.WorldModel or "models/weapons/w_rif_ak47.mdl"
            local pAmmo = swep.Primary and swep.Primary.Ammo or nil
            if pAmmo == "none" or pAmmo == "" then pAmmo = nil end
            local clip = (swep.Primary and tonumber(swep.Primary.ClipSize)) or 30
            if clip <= 0 then clip = 1 end
            AddEntry({
                class = cls,
                name = (swep.PrintName and swep.PrintName ~= "" and language and CLIENT and language.GetPhrase(swep.PrintName)) or swep.PrintName or cls,
                category = swep.Category or "Оружие (SWEP)",
                model = wm,
                tier = GuessWeaponTier(cls, swep),
                kind = "weapon",
                ammoType = pAmmo,
                clipSize = clip,
            })
        end
    end

    for _, sup in ipairs(ZD.Catalog.SupplyItems) do
        AddEntry({
            class = sup.class,
            name = sup.name,
            category = "Патроны и Снабжение",
            model = sup.model,
            tier = sup.tier or 1,
            kind = sup.kind or "entity",
            ammoType = sup.ammoType,
            amount = sup.amount,
            clips = sup.clips,
        })
    end

    -- Optional Casualties: Source / Casualties: Unknown automatic integration!
    if WoundSystem and WoundSystem.Items and WoundSystem.Items.Stored then
        local cuPicks = {
            { id = "GAUZE",          tier = 1 },
            { id = "DISINFECTANT",   tier = 1 },
            { id = "TOURNIQUET",     tier = 1 },
            { id = "PAINKILLERS",    tier = 1 },
            { id = "SPLINT",         tier = 1 },
            { id = "MORPHINE",       tier = 2 },
            { id = "EPINEPHRINE",    tier = 2 },
            { id = "NALOXONE",       tier = 2 },
            { id = "BLOODCOAGULANT", tier = 2 },
            { id = "SURGICALKIT",    tier = 2 },
            { id = "BLOODBAG",       tier = 3 },
            { id = "AED",            tier = 3 },
            { id = "REGENERATOR",    tier = 3 },
        }
        for _, cp in ipairs(cuPicks) do
            local item = WoundSystem.Items.Get and WoundSystem.Items.Get(cp.id) or WoundSystem.Items.Stored[cp.id]
            if item then
                AddEntry({
                    class = "cu_med:" .. cp.id,
                    name = "[C:U] " .. (item.title or cp.id),
                    category = "Casualties: Unknown Медицина",
                    model = "models/healthvial.mdl",
                    icon = item.icon,
                    tier = cp.tier,
                    kind = "cu_med",
                    cuItemId = cp.id,
                    maxDur = item.max or 100,
                })
            end
        end
    end

    return listOut, map
end

function ZD.Catalog.GetEntry(class)
    if not class or class == "" then return nil end
    local _, map = ZD.Catalog.GetAllSpawnables()
    if map[class] then return map[class] end

    local swep = weapons.GetStored(class)
    if swep then
        return {
            class = class,
            name = swep.PrintName or class,
            category = swep.Category or "SWEP",
            model = (swep.WorldModel and swep.WorldModel ~= "") and swep.WorldModel or "models/weapons/w_smg1.mdl",
            tier = GuessWeaponTier(class, swep),
            kind = "weapon",
            ammoType = swep.Primary and swep.Primary.Ammo or nil,
            clipSize = (swep.Primary and tonumber(swep.Primary.ClipSize)) or 30,
        }
    end

    return {
        class = class,
        name = class,
        category = "Другое",
        model = "models/weapons/w_smg1.mdl",
        tier = 1,
        kind = "weapon",
        clipSize = 30,
    }
end

if SERVER then
    function ZD.Catalog.GiveEntryToPlayer(ply, class, extraMags)
        if not IsValid(ply) or not ply:Alive() then return false end
        extraMags = math.Clamp(tonumber(extraMags) or 2, 0, 30)

        local entry = ZD.Catalog.GetEntry(class)
        if not entry then return false end

        if entry.kind == "cu_med" and entry.cuItemId then
            if WoundSystem and WoundSystem.Health and WoundSystem.Health.ReturnAttachedMedicalItem then
                local maxD = (WoundSystem.Items and WoundSystem.Items.GetMax and WoundSystem.Items.GetMax(entry.cuItemId)) or entry.maxDur or 100
                WoundSystem.Health.ReturnAttachedMedicalItem(ply, entry.cuItemId, maxD)
                ply:EmitSound("items/medshot4.wav", 65, 100, 0.8)
                return true
            end
            return false
        elseif entry.kind == "current_ammo" then
            local wep = ply:GetActiveWeapon()
            local given = false
            if IsValid(wep) then
                local aType = wep:GetPrimaryAmmoType()
                if aType and aType >= 0 then
                    local clip = math.max(wep:GetMaxClip1() or 30, 6)
                    ply:GiveAmmo(clip * (entry.clips or 3), aType, false)
                    given = true
                end
            end
            if not given then
                ply:GiveAmmo(90, "SMG1", false)
                ply:GiveAmmo(36, "Pistol", false)
                ply:GiveAmmo(16, "Buckshot", false)
            end
            ply:EmitSound("items/ammo_pickup.wav", 65, 100, 0.85)
            return true
        elseif entry.kind == "ammo" and entry.ammoType then
            ply:GiveAmmo(entry.amount or 30, entry.ammoType, false)
            ply:EmitSound("items/ammo_pickup.wav", 65, 100, 0.85)
            return true
        elseif entry.kind == "money" then
            -- ДЕНЬГИ: в экономику ZDF (fallback: NW)
            local amt = math.max(0, math.floor(tonumber(entry.amount) or 150))
            if ZDF and ZDF.Economy and ZDF.Economy.AddCash then
                ZDF.Economy.AddCash(ply, amt)
            else
                ply:SetNWInt("ZDF_Cash", ply:GetNWInt("ZDF_Cash", 0) + amt)
            end
            ply:EmitSound("ambient/levels/labs/coinslot1.wav", 62, 110, 0.85)
            ply:ChatPrint("[Лут] +" .. amt .. "$ из пачки денег!")
            return true
        elseif entry.kind == "entity" then
            if entry.class == "item_healthvial" then
                ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + 15))
                ply:EmitSound("items/smallmedkit1.wav", 65, 100, 0.85)
                return true
            elseif entry.class == "item_healthkit" then
                ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + 35))
                ply:EmitSound("items/smallmedkit1.wav", 65, 100, 0.85)
                return true
            elseif entry.class == "item_battery" then
                ply:SetArmor(math.min(ply:GetMaxArmor() > 0 and ply:GetMaxArmor() or 100, ply:Armor() + 20))
                ply:EmitSound("items/battery_pickup.wav", 65, 100, 0.85)
                return true
            end
            local e = ents.Create(entry.class)
            if IsValid(e) then
                e:SetPos(ply:GetPos() + Vector(0, 0, 16))
                e:Spawn()
                return true
            end
            return false
        end

        -- Weapon handling: if player doesn't have it, give weapon + bonus mags; if already has it, give ammo mags!
        if ply:HasWeapon(entry.class) then
            local existing = ply:GetWeapon(entry.class)
            local aType = IsValid(existing) and existing:GetPrimaryAmmoType() or -1
            local clip = math.max((IsValid(existing) and existing:GetMaxClip1()) or entry.clipSize or 30, 2)
            if aType and aType >= 0 then
                ply:GiveAmmo(clip * math.max(1, extraMags), aType, false)
            elseif entry.ammoType then
                ply:GiveAmmo(clip * math.max(1, extraMags), entry.ammoType, false)
            end
            ply:EmitSound("items/ammo_pickup.wav", 68, 100, 0.9)
            return true
        else
            local givenWep = ply:Give(entry.class)
            if IsValid(givenWep) then
                local aType = givenWep:GetPrimaryAmmoType()
                local clip = math.max(givenWep:GetMaxClip1() or entry.clipSize or 30, 2)
                if extraMags > 0 then
                    if aType and aType >= 0 then
                        ply:GiveAmmo(clip * extraMags, aType, false)
                    elseif entry.ammoType then
                        ply:GiveAmmo(clip * extraMags, entry.ammoType, false)
                    end
                end
                ply:SelectWeapon(entry.class)
                ply:EmitSound("items/gunpickup2.wav", 70, 100, 0.9)
                return true
            end
        end

        return false
    end

    -- ZDF: гмодовское (HL2) оружие из лута ИСКЛЮЧЕНО — дефолт-пистолет и так
    -- выдаётся при респавне, остальное гмод-оружие не выдаём и не продаём.
    local HL2_NO_LOOT = {
        weapon_crowbar = true, weapon_stunstick = true, weapon_pistol = true,
        weapon_357 = true, weapon_smg1 = true, weapon_shotgun = true,
        weapon_ar2 = true, weapon_crossbow = true, weapon_frag = true,
        weapon_slam = true, weapon_rpg = true,
    }

    local function PickFrom(list)
        if not list or #list == 0 then return nil end
        return list[math.random(1, #list)]
    end

    local function ZDFPool(filterFn)
        local t = {}
        for _, e in ipairs(ZD.Catalog.GetAllSpawnables()) do
            if not HL2_NO_LOOT[e.class] and filterFn(e) then t[#t + 1] = e end
        end
        return t
    end

    local function MakeOut(e)
        if not e then return nil end
        return { class = e.class, name = e.name, model = e.model, icon = e.icon, tier = e.tier or 1, kind = e.kind or "weapon" }
    end

    function ZD.Catalog.GenerateChestLoot(mode, count, customCsv)
        -- ZDF-РЕЖИМЫ: жёсткий состав слотов, а НЕ рулетка по общему пулу
        -- (рулетка давала 3 пушки в наземном ящике вместо припасов).
        if mode == "ground" or mode == "airdrop" then
            local money = ZDFPool(function(e) return e.kind == "money" end)
            local ammo  = ZDFPool(function(e) return e.kind == "ammo" or e.kind == "current_ammo" end)
            local heals = ZDFPool(function(e) return e.kind == "cu_med" or e.class == "item_healthvial" or e.class == "item_healthkit" or e.class == "item_battery" end)
            local weps1 = ZDFPool(function(e) return e.kind == "weapon" and e.tier == 1 end)
            local weps2 = ZDFPool(function(e) return e.kind == "weapon" and e.tier == 2 end)
            local weps3 = ZDFPool(function(e) return e.kind == "weapon" and e.tier == 3 end)

            local out = {}
            local function add(e) local o = MakeOut(e) if o then out[#out + 1] = o end end

            if mode == "ground" then
                -- НАЗЕМНЫЙ ЯЩИК = ЛУТ: деньги ВСЕГДА, патроны/медицина обычно,
                -- ОРУЖИЕ ОЧЕНЬ РЕДКО (~8%, только дешёвый тир-1)
                add(PickFrom(money))
                if math.Rand(0, 1) < 0.75 then add(PickFrom(ammo)) end
                if math.Rand(0, 1) < 0.60 then add(PickFrom(heals)) end
                if math.Rand(0, 1) < 0.35 then add(PickFrom(ammo)) end
                if math.Rand(0, 1) < 0.25 then add(PickFrom(heals)) end
                if math.Rand(0, 1) < 0.08 then add(PickFrom(weps1)) end
            else
                -- ВОЗДУШНЫЙ ДРОП: ОРУЖИЕ ГАРАНТИРОВАНО (тир 1/2/3 = 50/35/15),
                -- + деньги, патроны, иногда медицина и второй ствол
                local r = math.Rand(0, 1)
                if r < 0.50 then add(PickFrom(weps1))
                elseif r < 0.85 then add(PickFrom(weps2))
                else add(PickFrom(weps3)) end
                add(PickFrom(money))
                add(PickFrom(ammo))
                if math.Rand(0, 1) < 0.45 then add(PickFrom(heals)) end
                if math.Rand(0, 1) < 0.30 then add(PickFrom(money)) end
                if math.Rand(0, 1) < 0.25 then add(PickFrom(math.random(2) == 1 and weps1 or weps2)) end
            end

            if #out == 0 then add(PickFrom(money)) end
            return out
        end

        -- ОСТАЛЬНЫЕ РЕЖИМЫ zdl (custom/med/ammo/tier1..3) — как раньше
        count = math.Clamp(tonumber(count) or 3, 1, 6)
        local all = ZD.Catalog.GetAllSpawnables()
        local pool = {}

        if mode == "custom" and isstring(customCsv) and string.Trim(customCsv) ~= "" then
            for token in string.gmatch(customCsv, "([^,;]+)") do
                local cls = string.Trim(token)
                if cls ~= "" then
                    table.insert(pool, ZD.Catalog.GetEntry(cls))
                end
            end
        elseif mode == "med" then
            for _, e in ipairs(all) do
                if e.kind == "cu_med" or e.class == "item_healthkit" or e.class == "item_healthvial" or e.class == "item_battery" then
                    table.insert(pool, e)
                end
            end
        elseif mode == "ammo" then
            for _, e in ipairs(all) do
                if e.kind == "ammo" or e.kind == "current_ammo" or e.class == "weapon_frag" then
                    table.insert(pool, e)
                end
            end
        else
            local targetTier = 1
            if mode == "tier2" then targetTier = 2
            elseif mode == "tier3" then targetTier = 3 end

            for _, e in ipairs(all) do
                if e.kind == "weapon" and e.tier == targetTier then
                    table.insert(pool, e)
                    table.insert(pool, e)
                elseif (e.kind == "ammo" or e.kind == "current_ammo" or e.kind == "entity" or e.kind == "cu_med") and e.tier <= targetTier then
                    table.insert(pool, e)
                end
            end
        end

        if #pool == 0 then
            pool = all
        end

        local result = {}
        for i = 1, count do
            local pick = pool[math.random(1, #pool)]
            if pick then
                table.insert(result, {
                    class = pick.class,
                    name = pick.name,
                    model = pick.model,
                    icon = pick.icon,
                    tier = pick.tier or 1,
                    kind = pick.kind or "weapon",
                })
            end
        end
        return result
    end
end
