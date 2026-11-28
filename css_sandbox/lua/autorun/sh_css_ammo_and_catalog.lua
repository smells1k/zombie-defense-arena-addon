AddCSLuaFile()

CSS_CFG = CSS_CFG or {}

-- Идентификаторы команд (совместимо с базовым Sandbox)
TEAM_TERRORIST = 2
TEAM_CT        = 3
TEAM_BUILD     = 4

-- Состояния раунда
ROUND_WAITING  = 0
ROUND_FREEZE   = 1
ROUND_ACTIVE   = 2
ROUND_POST     = 3

-- Победители раунда
WIN_NONE       = 0
WIN_TERRORIST  = TEAM_TERRORIST
WIN_CT         = TEAM_CT
WIN_DRAW       = 99

-- Слоты инвентаря CS:S
CSS_SLOT_PRIMARY   = 1
CSS_SLOT_SECONDARY = 2
CSS_SLOT_KNIFE     = 3
CSS_SLOT_GRENADE   = 4
CSS_SLOT_C4        = 5

-- Серверные/общие ConVar'ы с репликацией
local flags = bit.bor(FCVAR_ARCHIVE, FCVAR_REPLICATED, FCVAR_NOTIFY)
CreateConVar("css_rounds_enabled", "1", flags, "Включить систему раундов CS:S (1/0)")
CreateConVar("css_sandbox_mode", "1", flags, "0 = Sandbox только Строителям/в разминке, 1 = Всегда всем, 2 = Чистый CS:S")
CreateConVar("css_startmoney", "800", flags, "Стартовые деньги ($800)")
CreateConVar("css_maxmoney", "16000", flags, "Максимум денег ($16000)")
CreateConVar("css_roundtime", "115", flags, "Длительность раунда в секундах")
CreateConVar("css_freezetime", "5", flags, "Длительность фризтайма в секундах")
CreateConVar("css_buytime", "45", flags, "Время закупки в секундах")
CreateConVar("css_c4timer", "45", flags, "Таймер взрыва C4 в секундах")
CreateConVar("css_buy_anywhere", "0", flags, "Разрешить закупку в любом месте карты")
CreateConVar("css_friendlyfire", "0", flags, "Урон по союзникам")
CreateConVar("css_autoteambalance", "1", flags, "Автобаланс команд")
CreateConVar("css_bhop_uncurbed", "0", flags, "Отключить штраф стамины при прыжках (Bhop)")
CreateConVar("css_airaccelerate", "100", flags, "Коэффициент стрейфов в воздухе в стиле Source")
CreateConVar("css_bot_difficulty", "1", flags, "Сложность ИИ ботов CS:S: 1 = Новичок (без стрейфов), 2 = Опытный, 3 = Эксперт")
CreateConVar("css_bot_quota", "0", flags, "Автозаполнение ботами до указанного числа (0 = добавлять вручную)")
CreateConVar("css_scavenge_same_slot", "0", flags, "Подбор патронов с земли: 0 = одинаковое оружие или общий калибр CS:S, 1 = любое оружие того же слота")
CreateConVar("css_muzzle_fx", "1", flags, "Клиентские вспышки выстрела и вылет гильз CS:S (особенно для GDroid / Android)")

-- Регистрация аутентичных калибров CS:S
CSS_CFG.AmmoTypes = {
	css_9mm      = { name = "9x19mm Parabellum", max = 120, price = 20, box = 30 },
	css_45acp    = { name = ".45 ACP",           max = 100, price = 25, box = 12 },
	css_50ae     = { name = ".50 Action Express",max = 35,  price = 40, box = 7  },
	css_357sig   = { name = ".357 SIG",          max = 52,  price = 50, box = 13 },
	css_57mm     = { name = "5.7x28mm FN",       max = 100, price = 50, box = 50 },
	css_buckshot = { name = "12 Gauge",          max = 32,  price = 65, box = 8  },
	css_556mm    = { name = "5.56x45mm NATO",    max = 90,  price = 60, box = 30 },
	css_556box   = { name = "5.56x45mm Belt",    max = 200, price = 60, box = 30 },
	css_762mm    = { name = "7.62x51mm NATO",    max = 90,  price = 80, box = 30 },
	css_338mag   = { name = ".338 Lapua Magnum", max = 30,  price = 125, box = 10 },
	css_hegrenade    = { name = "HE Grenade",    max = 1,   price = 300, box = 1 },
	css_flashbang    = { name = "Flashbang",     max = 2,   price = 200, box = 1 },
	css_smokegrenade = { name = "Smoke Grenade", max = 1,   price = 300, box = 1 },
}

for ammoClass, data in pairs(CSS_CFG.AmmoTypes) do
	game.AddAmmoType({
		name = ammoClass,
		dmgtype = DMG_BULLET,
		tracer = TRACER_LINE_AND_WHIZ,
		plydmg = 0,
		npcdmg = 0,
		force = 1500,
		minsplash = 4,
		maxsplash = 8,
		maxcarry = data.max
	})
	if CLIENT then
		language.Add(ammoClass .. "_ammo", data.name)
	end
end

-- Модели игроков CS:S (точные пути адаптированных моделей Garry's Mod!)
CSS_CFG.TeamModels = {
	[TEAM_TERRORIST] = {
		{ id = "phoenix",  name = "Подразделение «Феникс»", model = "models/player/phoenix.mdl" },
		{ id = "leet",     name = "Элитное подразделение",  model = "models/player/leet.mdl" },
		{ id = "arctic",   name = "Арктические мстители",   model = "models/player/arctic.mdl" },
		{ id = "guerilla", name = "Партизаны",              model = "models/player/guerilla.mdl" },
	},
	[TEAM_CT] = {
		{ id = "urban",    name = "SEAL Team 6 (США)",      model = "models/player/urban.mdl" },
		{ id = "riot",     name = "GSG-9 (Германия)",       model = "models/player/riot.mdl" },
		{ id = "gasmask",  name = "SAS (Великобритания)",   model = "models/player/gasmask.mdl" },
		{ id = "swat",     name = "GIGN (Франция)",         model = "models/player/swat.mdl" },
	}
}

-- Категории меню закупки B (1..8 как в классической CS:S)
CSS_CFG.BuyCategories = {
	{ id = 1, key = "pistols",   name = "1. Пистолеты" },
	{ id = 2, key = "shotguns",  name = "2. Дробовики" },
	{ id = 3, key = "smgs",      name = "3. Пистолеты-пулемёты" },
	{ id = 4, key = "rifles",    name = "4. Винтовки" },
	{ id = 5, key = "mg",        name = "5. Пулемёты" },
	{ id = 6, key = "primammo",  name = "6. Патроны (основное)" },
	{ id = 7, key = "secammo",   name = "7. Патроны (пистолет)" },
	{ id = 8, key = "equipment", name = "8. Снаряжение" },
}

-- Полный каталог оружия и снаряжения с точными характеристиками CS:S (.ctx скрипты Source)
-- ArmorRatio в CS:S: множитель урона сквозь броню (например 0.775 у AK-47 = 77.5% пробития -> ваншот в голову со шлемом!)
CSS_CFG.Items = {
	-- 1. ПИСТОЛЕТЫ
	glock = {
		class = "weapon_css_glock", name = "9x19mm Sidearm (Glock-18)", short = "Glock-18",
		category = "pistols", order = 1, price = 400, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_SECONDARY, ammo = "css_9mm", clip = 20,
		damage = 25, rpm = 400, armorRatio = 0.525, moveSpeed = 250,
		model = "models/weapons/w_pist_glock18.mdl", iconLetter = "c"
	},
	usp = {
		class = "weapon_css_usp", name = "KM .45 Tactical (USP)", short = "USP .45",
		category = "pistols", order = 2, price = 500, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_SECONDARY, ammo = "css_45acp", clip = 12,
		damage = 34, rpm = 400, armorRatio = 0.50, moveSpeed = 250,
		model = "models/weapons/w_pist_usp.mdl", iconLetter = "a"
	},
	p228 = {
		class = "weapon_css_p228", name = "228 Compact (P228)", short = "P228",
		category = "pistols", order = 3, price = 600, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_SECONDARY, ammo = "css_357sig", clip = 13,
		damage = 32, rpm = 400, armorRatio = 0.625, moveSpeed = 250,
		model = "models/weapons/w_pist_p228.mdl", iconLetter = "y"
	},
	deagle = {
		class = "weapon_css_deagle", name = "Night Hawk .50C (Deagle)", short = "Desert Eagle",
		category = "pistols", order = 4, price = 650, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_SECONDARY, ammo = "css_50ae", clip = 7,
		damage = 54, rpm = 267, armorRatio = 0.75, moveSpeed = 250,
		model = "models/weapons/w_pist_deagle.mdl", iconLetter = "f"
	},
	elite = {
		class = "weapon_css_elite", name = ".40 Dual Elites", short = "Dual Elites",
		category = "pistols", order = 5, price = 800, killAward = 300,
		teams = { [TEAM_TERRORIST] = true },
		slot = CSS_SLOT_SECONDARY, ammo = "css_9mm", clip = 30,
		damage = 36, rpm = 500, armorRatio = 0.525, moveSpeed = 250,
		model = "models/weapons/w_pist_elite_dropped.mdl", fallbackModel = "models/weapons/w_pist_elite.mdl", iconLetter = "s"
	},
	fiveseven = {
		class = "weapon_css_fiveseven", name = "ES Five-SeveN", short = "Five-SeveN",
		category = "pistols", order = 6, price = 750, killAward = 300,
		teams = { [TEAM_CT] = true },
		slot = CSS_SLOT_SECONDARY, ammo = "css_57mm", clip = 20,
		damage = 26, rpm = 400, armorRatio = 0.75, moveSpeed = 250,
		model = "models/weapons/w_pist_fiveseven.mdl", iconLetter = "u"
	},

	-- 2. ДРОБОВИКИ
	m3 = {
		class = "weapon_css_m3", name = "Leone 12 Gauge Super (M3)", short = "M3 Super 90",
		category = "shotguns", order = 1, price = 1700, killAward = 900,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_buckshot", clip = 8,
		damage = 26, pellets = 9, rpm = 68, armorRatio = 0.50, moveSpeed = 220,
		model = "models/weapons/w_shot_m3super90.mdl", iconLetter = "k"
	},
	xm1014 = {
		class = "weapon_css_xm1014", name = "Leone YG1265 Auto (XM1014)", short = "XM1014",
		category = "shotguns", order = 2, price = 3000, killAward = 900,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_buckshot", clip = 7,
		damage = 22, pellets = 6, rpm = 240, armorRatio = 0.50, moveSpeed = 240,
		model = "models/weapons/w_shot_xm1014.mdl", iconLetter = "B"
	},

	-- 3. ПИСТОЛЕТЫ-ПУЛЕМЁТЫ
	mac10 = {
		class = "weapon_css_mac10", name = "Ingram MAC-10", short = "MAC-10",
		category = "smgs", order = 1, price = 1400, killAward = 600,
		teams = { [TEAM_TERRORIST] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_45acp", clip = 30,
		damage = 29, rpm = 800, armorRatio = 0.475, moveSpeed = 250,
		model = "models/weapons/w_smg_mac10.mdl", iconLetter = "l"
	},
	tmp = {
		class = "weapon_css_tmp", name = "Schmidt Machine Pistol (TMP)", short = "TMP",
		category = "smgs", order = 2, price = 1250, killAward = 600,
		teams = { [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_9mm", clip = 30,
		damage = 26, rpm = 857, armorRatio = 0.50, moveSpeed = 250,
		model = "models/weapons/w_smg_tmp.mdl", iconLetter = "d"
	},
	mp5 = {
		class = "weapon_css_mp5", name = "KM Sub-Machine Gun (MP5)", short = "MP5-Navy",
		category = "smgs", order = 3, price = 1500, killAward = 600,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_9mm", clip = 30,
		damage = 26, rpm = 750, armorRatio = 0.50, moveSpeed = 250,
		model = "models/weapons/w_smg_mp5.mdl", iconLetter = "x"
	},
	ump45 = {
		class = "weapon_css_ump45", name = "KM UMP45", short = "UMP-45",
		category = "smgs", order = 4, price = 1700, killAward = 600,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_45acp", clip = 25,
		damage = 30, rpm = 571, armorRatio = 0.50, moveSpeed = 250,
		model = "models/weapons/w_smg_ump45.mdl", iconLetter = "q"
	},
	p90 = {
		class = "weapon_css_p90", name = "ES C90 (FN P90)", short = "P90",
		category = "smgs", order = 5, price = 2350, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_57mm", clip = 50,
		damage = 26, rpm = 857, armorRatio = 0.75, moveSpeed = 245,
		model = "models/weapons/w_smg_p90.mdl", iconLetter = "m"
	},

	-- 4. ВИНТОВКИ И СНАЙПЕРКИ
	galil = {
		class = "weapon_css_galil", name = "IDF Defender (Galil)", short = "Galil",
		category = "rifles", order = 1, price = 2000, killAward = 300,
		teams = { [TEAM_TERRORIST] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_556mm", clip = 35,
		damage = 30, rpm = 666, armorRatio = 0.775, moveSpeed = 240,
		model = "models/weapons/w_rif_galil.mdl", iconLetter = "v"
	},
	famas = {
		class = "weapon_css_famas", name = "Clarion 5.56 (FAMAS)", short = "FAMAS",
		category = "rifles", order = 2, price = 2250, killAward = 300,
		teams = { [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_556mm", clip = 25,
		damage = 30, rpm = 666, armorRatio = 0.70, moveSpeed = 240,
		model = "models/weapons/w_rif_famas.mdl", iconLetter = "t"
	},
	ak47 = {
		class = "weapon_css_ak47", name = "CV-47 (AK-47)", short = "AK-47",
		category = "rifles", order = 3, price = 2500, killAward = 300,
		teams = { [TEAM_TERRORIST] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_762mm", clip = 30,
		damage = 36, rpm = 600, armorRatio = 0.775, moveSpeed = 221,
		model = "models/weapons/w_rif_ak47.mdl", iconLetter = "b"
	},
	m4a1 = {
		class = "weapon_css_m4a1", name = "Maverick M4A1 Carbine", short = "M4A1",
		category = "rifles", order = 4, price = 3100, killAward = 300,
		teams = { [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_556mm", clip = 30,
		damage = 33, rpm = 666, armorRatio = 0.70, moveSpeed = 230,
		model = "models/weapons/w_rif_m4a1.mdl", iconLetter = "w"
	},
	scout = {
		class = "weapon_css_scout", name = "Schmidt Scout", short = "Scout",
		category = "rifles", order = 5, price = 2750, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_762mm", clip = 10,
		damage = 75, rpm = 48, armorRatio = 0.85, moveSpeed = 260,
		model = "models/weapons/w_snip_scout.mdl", iconLetter = "n"
	},
	sg552 = {
		class = "weapon_css_sg552", name = "Krieg 552", short = "SG 552",
		category = "rifles", order = 6, price = 3500, killAward = 300,
		teams = { [TEAM_TERRORIST] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_556mm", clip = 30,
		damage = 33, rpm = 666, armorRatio = 0.70, moveSpeed = 235,
		model = "models/weapons/w_rif_sg552.mdl", iconLetter = "A"
	},
	aug = {
		class = "weapon_css_aug", name = "Bullpup (Steyr AUG)", short = "AUG",
		category = "rifles", order = 7, price = 3500, killAward = 300,
		teams = { [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_556mm", clip = 30,
		damage = 32, rpm = 666, armorRatio = 0.70, moveSpeed = 240,
		model = "models/weapons/w_rif_aug.mdl", iconLetter = "e"
	},
	awp = {
		class = "weapon_css_awp", name = "Magnum Sniper Rifle (AWP)", short = "AWP",
		category = "rifles", order = 8, price = 4750, killAward = 100,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_338mag", clip = 10,
		damage = 115, rpm = 41, armorRatio = 0.975, moveSpeed = 210,
		model = "models/weapons/w_snip_awp.mdl", iconLetter = "r"
	},
	g3sg1 = {
		class = "weapon_css_g3sg1", name = "D3/AU-1 (G3SG1)", short = "G3SG1",
		category = "rifles", order = 9, price = 5000, killAward = 300,
		teams = { [TEAM_TERRORIST] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_762mm", clip = 20,
		damage = 80, rpm = 240, armorRatio = 0.825, moveSpeed = 210,
		model = "models/weapons/w_snip_g3sg1.mdl", iconLetter = "i"
	},
	sg550 = {
		class = "weapon_css_sg550", name = "Krieg 550 Commando", short = "SG 550",
		category = "rifles", order = 10, price = 4200, killAward = 300,
		teams = { [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_556mm", clip = 30,
		damage = 70, rpm = 240, armorRatio = 0.725, moveSpeed = 210,
		model = "models/weapons/w_snip_sg550.mdl", iconLetter = "o"
	},

	-- 5. ПУЛЕМЁТЫ
	m249 = {
		class = "weapon_css_m249", name = "M249 Para", short = "M249",
		category = "mg", order = 1, price = 5750, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_PRIMARY, ammo = "css_556box", clip = 100,
		damage = 32, rpm = 750, armorRatio = 0.75, moveSpeed = 220,
		model = "models/weapons/w_mach_m249para.mdl", iconLetter = "z"
	},

	-- 8. СНАРЯЖЕНИЕ И ГРАНАТЫ
	kevlar = {
		id = "kevlar", isEquipment = true, name = "Бронежилет (Kevlar)", short = "Kevlar",
		category = "equipment", order = 1, price = 650,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		model = "models/Items/battery.mdl"
	},
	assaultsuit = {
		id = "assaultsuit", isEquipment = true, name = "Бронежилет + Шлем", short = "Kevlar + Helmet",
		category = "equipment", order = 2, price = 1000,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		model = "models/Items/battery.mdl"
	},
	flashbang = {
		class = "weapon_css_flashbang", name = "Светошумовая (Flashbang)", short = "Flashbang",
		category = "equipment", order = 3, price = 200, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_GRENADE, ammo = "css_flashbang", maxCarry = 2,
		moveSpeed = 250, model = "models/weapons/w_eq_flashbang.mdl", iconLetter = "g"
	},
	hegrenade = {
		class = "weapon_css_hegrenade", name = "Осколочная граната (HE)", short = "HE Grenade",
		category = "equipment", order = 4, price = 300, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_GRENADE, ammo = "css_hegrenade", maxCarry = 1,
		moveSpeed = 250, model = "models/weapons/w_eq_fraggrenade.mdl", iconLetter = "h"
	},
	smokegrenade = {
		class = "weapon_css_smokegrenade", name = "Дымовая граната (Smoke)", short = "Smoke Grenade",
		category = "equipment", order = 5, price = 300, killAward = 300,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		slot = CSS_SLOT_GRENADE, ammo = "css_smokegrenade", maxCarry = 1,
		moveSpeed = 250, model = "models/weapons/w_eq_smokegrenade.mdl", iconLetter = "Q"
	},
	defuser = {
		id = "defuser", isEquipment = true, name = "Набор сапёра (Defuse Kit)", short = "Defuse Kit",
		category = "equipment", order = 6, price = 200,
		teams = { [TEAM_CT] = true },
		model = "models/weapons/w_defuser.mdl"
	},
	nvg = {
		id = "nvg", isEquipment = true, name = "ПНВ (Nightvision — клавиша N)", short = "Nightvision",
		category = "equipment", order = 7, price = 1250,
		teams = { [TEAM_TERRORIST] = true, [TEAM_CT] = true },
		model = "models/Items/combine_rifle_cartridge01.mdl"
	}
}

-- Быстрый индекс по классу SWEP
CSS_CFG.ClassLookup = {}
for key, item in pairs(CSS_CFG.Items) do
	item.key = key
	if item.class then
		CSS_CFG.ClassLookup[item.class] = item
	end
end

CSS_CFG.ClassLookup["weapon_css_knife"] = {
	key = "knife", class = "weapon_css_knife", name = "Нож CS:S", short = "Knife",
	slot = CSS_SLOT_KNIFE, killAward = 1500, armorRatio = 0.85, moveSpeed = 250, iconLetter = "j"
}

CSS_CFG.ClassLookup["weapon_css_c4"] = {
	key = "c4", class = "weapon_css_c4", name = "Взрывчатка C4", short = "C4",
	slot = CSS_SLOT_C4, moveSpeed = 250, iconLetter = "I"
}

function CSS_CFG.IsModelAvailable(mdl)
	if not mdl or mdl == "" then return false end
	if file and file.Exists and file.Exists(mdl, "GAME") then
		return true
	end
	return util.IsValidModel(mdl)
end

-- Защита от битых кастомных замен моделей игроков (например, на GDroid модель swat.mdl от стороннего аддона
-- может ссылаться на отсутствующий models/player/ani_am4/ani_base_m.mdl и спамить ошибку в консоль)
function CSS_CFG.IsPlayerModelHealthy(mdl)
	if not CSS_CFG.IsModelAvailable(mdl) then return false end
	if file and file.Read then
		local raw = file.Read(mdl, "GAME")
		if isstring(raw) and #raw > 64 then
			for dep in string.gmatch(raw, "(models/[%w_%-/]+%.mdl)") do
				local norm = string.lower(dep)
				if norm ~= string.lower(mdl) and not file.Exists(norm, "GAME") then
					return false
				end
			end
		end
	end
	return true
end

function CSS_CFG.SanitizeTeamModels()
	local fallbacks = {
		[TEAM_TERRORIST] = "models/player/phoenix.mdl",
		[TEAM_CT]        = "models/player/urban.mdl",
	}
	for teamID, list in pairs(CSS_CFG.TeamModels) do
		local safeDefault = fallbacks[teamID] or "models/player/kleiner.mdl"
		for _, entry in ipairs(list) do
			if CSS_CFG.IsPlayerModelHealthy(entry.model) then
				safeDefault = entry.model
				break
			end
		end
		for _, entry in ipairs(list) do
			if not CSS_CFG.IsPlayerModelHealthy(entry.model) then
				entry.model = safeDefault
			end
		end
	end
end

function CSS_CFG.ResolveItemModel(item)
	if not item then return nil end
	if item.model and CSS_CFG.IsModelAvailable(item.model) then
		return item.model
	end
	if item.fallbackModel and CSS_CFG.IsModelAvailable(item.fallbackModel) then
		return item.fallbackModel
	end
	return item.model
end

function CSS_CFG.PrecacheAllModels()
	CSS_CFG.SanitizeTeamModels()
	local extra = {
		"models/weapons/c_arms_cstrike.mdl",
		"models/weapons/w_c4.mdl",
		"models/weapons/w_c4_planted.mdl",
		"models/weapons/w_defuser.mdl",
		"models/weapons/w_knife_t.mdl",
		"models/weapons/w_pist_elite.mdl",
		"models/weapons/w_pist_elite_dropped.mdl",
		"models/weapons/w_pist_usp_silencer.mdl",
		"models/weapons/w_rif_m4a1_silencer.mdl",
		"models/weapons/w_eq_fraggrenade_thrown.mdl",
		"models/weapons/w_eq_flashbang_thrown.mdl",
		"models/weapons/w_eq_smokegrenade_thrown.mdl",
		"models/Characters/Hostage_01.mdl",
		"models/Characters/Hostage_02.mdl",
		"models/Characters/Hostage_03.mdl",
		"models/Characters/Hostage_04.mdl",
	}
	for _, m in ipairs(extra) do
		if CSS_CFG.IsModelAvailable(m) then util.PrecacheModel(m) end
	end
	for _, list in pairs(CSS_CFG.TeamModels) do
		for _, entry in ipairs(list) do
			if CSS_CFG.IsModelAvailable(entry.model) then
				util.PrecacheModel(entry.model)
			end
		end
	end
	for _, item in pairs(CSS_CFG.Items) do
		if item.model and CSS_CFG.IsModelAvailable(item.model) then
			util.PrecacheModel(item.model)
		end
		if item.fallbackModel and CSS_CFG.IsModelAvailable(item.fallbackModel) then
			util.PrecacheModel(item.fallbackModel)
		end
	end
end

function CSS_CFG.GetItemsForCategory(catKey, plyTeam)
	local out = {}
	for _, item in pairs(CSS_CFG.Items) do
		if item.category == catKey then
			local allowed = true
			if plyTeam == TEAM_TERRORIST or plyTeam == TEAM_CT then
				allowed = item.teams and item.teams[plyTeam] or false
			end
			local copy = table.Copy(item)
			copy.allowedForTeam = allowed
			table.insert(out, copy)
		end
	end
	table.sort(out, function(a, b) return (a.order or 99) < (b.order or 99) end)
	return out
end
