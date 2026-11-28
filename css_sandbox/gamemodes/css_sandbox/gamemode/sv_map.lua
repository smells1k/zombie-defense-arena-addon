-- Поддержка как оригинальных карт CS:S (de_dust2, cs_office...), так и любых Sandbox-карт с кастомной разметкой!
-- Включает точное чтение границ .bsp брашей (func_bomb_target / func_buyzone / func_hostage_rescue) через OBBMins/OBBMaxs
-- и строгий поиск укрытых точек закладки C4 рядом с ящиками внутри реального плента!

local LAYOUT_DIR = "css_sandbox"

local function GetBrushWorldBounds(brushEnt)
	if not IsValid(brushEnt) then return nil, nil end
	if brushEnt.CSS_BrushMins and brushEnt.CSS_BrushMaxs and (brushEnt.CSS_BrushMaxs - brushEnt.CSS_BrushMins):LengthSqr() > 1 then
		return brushEnt.CSS_BrushMins, brushEnt.CSS_BrushMaxs
	end
	if brushEnt.OBBMins and brushEnt.OBBMaxs and brushEnt.LocalToWorld then
		local p1 = brushEnt:LocalToWorld(brushEnt:OBBMins())
		local p2 = brushEnt:LocalToWorld(brushEnt:OBBMaxs())
		local mins = Vector(math.min(p1.x, p2.x), math.min(p1.y, p2.y), math.min(p1.z, p2.z))
		local maxs = Vector(math.max(p1.x, p2.x), math.max(p1.y, p2.y), math.max(p1.z, p2.z))
		if (maxs - mins):LengthSqr() > 1 then
			brushEnt.CSS_BrushMins = mins
			brushEnt.CSS_BrushMaxs = maxs
			return mins, maxs
		end
	end
	if brushEnt.GetModelBounds and brushEnt.LocalToWorld then
		local m1, m2 = brushEnt:GetModelBounds()
		if m1 and m2 and (m2 - m1):LengthSqr() > 1 then
			local p1 = brushEnt:LocalToWorld(m1)
			local p2 = brushEnt:LocalToWorld(m2)
			local mins = Vector(math.min(p1.x, p2.x), math.min(p1.y, p2.y), math.min(p1.z, p2.z))
			local maxs = Vector(math.max(p1.x, p2.x), math.max(p1.y, p2.y), math.max(p1.z, p2.z))
			brushEnt.CSS_BrushMins = mins
			brushEnt.CSS_BrushMaxs = maxs
			return mins, maxs
		end
	end
	if brushEnt.WorldSpaceAABB then
		local mins, maxs = brushEnt:WorldSpaceAABB()
		if mins and maxs and (maxs - mins):LengthSqr() > 1 then
			brushEnt.CSS_BrushMins = mins
			brushEnt.CSS_BrushMaxs = maxs
			return mins, maxs
		end
	end
	return nil, nil
end

local function PointInsideBrush(pos, brushEnt, padXY, padZTop)
	local mins, maxs = GetBrushWorldBounds(brushEnt)
	if not mins or not maxs then return false end
	padXY = padXY or 16
	padZTop = padZTop or 36
	return pos.x >= (mins.x - padXY) and pos.x <= (maxs.x + padXY)
		and pos.y >= (mins.y - padXY) and pos.y <= (maxs.y + padXY)
		and pos.z >= (mins.z - 28) and pos.z <= (maxs.z + padZTop)
end

local function IsBombsiteNavPlace(placeName)
	if not isstring(placeName) or placeName == "" then return nil end
	local low = string.lower(placeName)
	if low == "bombsitea" then return "A" end
	if low == "bombsiteb" then return "B" end
	if low == "bombsitec" then return "C" end
	if string.find(low, "bombsite", 1, true) then return "A" end
	return nil
end

function GM:SaveCustomMapLayout()
	if not file.IsDir(LAYOUT_DIR, "DATA") then
		file.CreateDir(LAYOUT_DIR)
	end

	local data = {}
	local classes = { "ent_css_spawn_t", "ent_css_spawn_ct", "ent_css_bombsite", "ent_css_hostage" }
	for _, cls in ipairs(classes) do
		for _, ent in ipairs(ents.FindByClass(cls)) do
			if IsValid(ent) then
				local entry = {
					class = cls,
					pos = { x = ent:GetPos().x, y = ent:GetPos().y, z = ent:GetPos().z },
					ang = { p = ent:GetAngles().p, y = ent:GetAngles().y, r = ent:GetAngles().r },
				}
				if cls == "ent_css_bombsite" then
					entry.site = ent:GetSiteName()
					entry.radius = ent:GetSiteRadius()
				end
				table.insert(data, entry)
			end
		end
	end

	local path = LAYOUT_DIR .. "/" .. string.lower(game.GetMap()) .. ".json"
	file.Write(path, util.TableToJSON(data, true))
	self:BroadcastBombsitePositions()
	return #data
end

function GM:LoadCustomMapLayout()
	local path = LAYOUT_DIR .. "/" .. string.lower(game.GetMap()) .. ".json"
	if not file.Exists(path, "DATA") then return 0 end

	local raw = file.Read(path, "DATA")
	local list = util.JSONToTable(raw or "")
	if not istable(list) then return 0 end

	for _, cls in ipairs({ "ent_css_spawn_t", "ent_css_spawn_ct", "ent_css_bombsite", "ent_css_hostage" }) do
		for _, e in ipairs(ents.FindByClass(cls)) do
			e:Remove()
		end
	end

	for _, item in ipairs(list) do
		local ent = ents.Create(item.class)
		if IsValid(ent) then
			ent:SetPos(Vector(item.pos.x, item.pos.y, item.pos.z))
			ent:SetAngles(Angle(item.ang.p, item.ang.y, item.ang.r))
			ent:Spawn()
			ent:Activate()
			if item.class == "ent_css_bombsite" then
				ent:SetSiteName(item.site or "A")
				ent:SetSiteRadius(item.radius or 200)
			end
		end
	end

	self:BroadcastBombsitePositions()
	return #list
end

-- Кэш статических брашевых и точечных зон карты (убирает сотни вызовов ents.FindByClass в секунду на GDroid!)
function GM:GetCachedMapZones()
	local now = CurTime()
	if self.CSS_ZoneCache and self.CSS_ZoneCacheMap == game.GetMap() and now < (self.CSS_ZoneCacheUntil or 0) then
		return self.CSS_ZoneCache
	end

	local z = {
		bombBrushes = ents.FindByClass("func_bomb_target") or {},
		infoTargets = ents.FindByClass("info_bomb_target") or {},
		customSites = ents.FindByClass("ent_css_bombsite") or {},
		buyZones    = ents.FindByClass("func_buyzone") or {},
		rescueZones = ents.FindByClass("func_hostage_rescue") or {},
		spawnsT     = {},
		spawnsCT    = {},
	}
	for _, cls in ipairs({ "ent_css_spawn_t", "info_player_terrorist", "info_player_start" }) do
		for _, sp in ipairs(ents.FindByClass(cls)) do
			if IsValid(sp) then z.spawnsT[#z.spawnsT + 1] = sp:GetPos() end
		end
	end
	for _, cls in ipairs({ "ent_css_spawn_ct", "info_player_counterterrorist", "info_player_start" }) do
		for _, sp in ipairs(ents.FindByClass(cls)) do
			if IsValid(sp) then z.spawnsCT[#z.spawnsCT + 1] = sp:GetPos() end
		end
	end

	self.CSS_ZoneCache      = z
	self.CSS_ZoneCacheMap   = game.GetMap()
	self.CSS_ZoneCacheUntil = now + 2.0
	return z
end

function GM:MapHasBombTargets()
	local z = self:GetCachedMapZones()
	if #z.bombBrushes > 0 or #z.infoTargets > 0 or #z.customSites > 0 then return true end
	local sites = self:GetBombsiteFloorLocations()
	return #sites > 0
end

function GM:MapHasHostages()
	return (#ents.FindByClass("hostage_entity") > 0) or (#ents.FindByClass("ent_css_hostage") > 0)
end

function GM:CanPlayerPlantC4(ply)
	if not IsValid(ply) then return false end

	local pos   = ply:GetPos()
	local isBot = ply:IsBot()
	local z     = self:GetCachedMapZones()

	local bombBrushes = z.bombBrushes
	local infoTargets = z.infoTargets
	local customSites = z.customSites

	if #bombBrushes > 0 or #infoTargets > 0 or #customSites > 0 then
		local brushPad = isBot and 2 or 16
		for i = 1, #bombBrushes do
			local b = bombBrushes[i]
			if IsValid(b) and PointInsideBrush(pos, b, brushPad, 36) then
				return true
			end
		end
		local ptRadius = isBot and 165 or 195
		for i = 1, #infoTargets do
			local ib = infoTargets[i]
			if IsValid(ib) then
				local ip = ib:GetPos()
				local dx, dy = pos.x - ip.x, pos.y - ip.y
				if (dx * dx + dy * dy) <= (ptRadius * ptRadius) and math.abs(pos.z - ip.z) <= 68 then
					return true
				end
			end
		end
		for i = 1, #customSites do
			local s = customSites[i]
			if IsValid(s) then
				local r = s:GetSiteRadius()
				if r <= 0 then r = 200 end
				if isBot then r = math.max(80, r - 18) end
				local sp = s:GetPos()
				local dx, dy = pos.x - sp.x, pos.y - sp.y
				if (dx * dx + dy * dy) <= (r * r) and math.abs(pos.z - sp.z) <= 76 then
					return true
				end
			end
		end
	end

	-- Также всегда проверяем точные напольные позиции плентов A / B (на случай неровного наклона браша func_bomb_target на Android!)
	local navSites = self:GetBombsiteFloorLocations()
	if #navSites > 0 then
		local allowR = isBot and 165 or 190
		for i = 1, #navSites do
			local st = navSites[i]
			if st.pos then
				local dx, dy = pos.x - st.pos.x, pos.y - st.pos.y
				if (dx * dx + dy * dy) <= (allowR * allowR) and math.abs(pos.z - st.pos.z) <= 72 then
					return true
				end
			end
		end
		return false
	end

	if #bombBrushes > 0 or #infoTargets > 0 or #customSites > 0 then
		return false
	end

	if isBot then return false end

	local mapName = string.lower(game.GetMap() or "")
	if string.StartWith(mapName, "de_") then return false end

	if not GetConVar("css_rounds_enabled"):GetBool() then
		return true
	end

	return false
end

function GM:IsPlayerInBuyZone(ply)
	if not IsValid(ply) or not ply:Alive() then return false end
	if GetConVar("css_buy_anywhere"):GetBool() then return true end
	if not GetConVar("css_rounds_enabled"):GetBool() then return true end

	local pos = ply:GetPos()
	local z   = self:GetCachedMapZones()

	local buyZones = z.buyZones
	for i = 1, #buyZones do
		local bz = buyZones[i]
		if IsValid(bz) then
			local tn = bz.BuyTeamNum or 0
			local teamOk = (tn == 0 or tn == 1)
				or (tn == 2 and ply:Team() == TEAM_TERRORIST)
				or (tn == 3 and ply:Team() == TEAM_CT)
			if teamOk and PointInsideBrush(pos, bz, 28, 48) then
				return true
			end
		end
	end

	local spawnPts = (ply:Team() == TEAM_TERRORIST) and z.spawnsT or z.spawnsCT
	for i = 1, #spawnPts do
		if pos:DistToSqr(spawnPts[i]) <= (420 * 420) then
			return true
		end
	end

	if ply.CSSSpawnPos and pos:DistToSqr(ply.CSSSpawnPos) <= (420 * 420) then
		return true
	end

	return false
end

function GM:IsInRescueZone(pos)
	local z = self:GetCachedMapZones()
	for i = 1, #z.rescueZones do
		local rz = z.rescueZones[i]
		if IsValid(rz) and PointInsideBrush(pos, rz, 36, 48) then return true end
	end
	for i = 1, #z.spawnsCT do
		if pos:DistToSqr(z.spawnsCT[i]) <= (260 * 260) then
			return true
		end
	end
	return false
end

util.AddNetworkString("CSS_SyncBombsites")

-- Проверка, что точка пола на пленте реально проходима для стоящего игрока (не внутри ящика и не на крыше высокого ящика!)
local function IsWalkableSiteFloor(pos)
	local trHull = util.TraceHull({
		start  = pos + Vector(0, 0, 6),
		endpos = pos + Vector(0, 0, 12),
		mins   = Vector(-16, -16, 0),
		maxs   = Vector(16, 16, 66),
		mask   = MASK_PLAYERSOLID
	})
	return (not trHull.StartSolid) and (not trHull.Hit)
end

-- Оценка укрытия точки закладки бомбы рядом с ящиками / стенами плента (чтобы боты ставили C4 под прикрытием ящиков, а не посреди прохода!)
local CardinalDirs = {
	Vector(1, 0, 0),
	Vector(-1, 0, 0),
	Vector(0, 1, 0),
	Vector(0, -1, 0),
}

local function ScorePlantSpotCover(pos)
	local score = 0
	local chest = pos + Vector(0, 0, 34)
	for i = 1, 4 do
		local tr = util.TraceLine({
			start  = chest,
			endpos = chest + CardinalDirs[i] * 76,
			mask   = MASK_PLAYERSOLID
		})
		if tr.Hit and tr.HitNormal.z < 0.65 then
			-- Идеальная дистанция вплотную к ящику/стене плента (22..68 юнитов)
			local dist = tr.Fraction * 76
			if dist >= 18 then
				score = score + (1.3 - tr.Fraction * 0.6)
			end
		end
	end
	return score
end

local function CollectBrushWalkableSpots(brushEnt)
	local mins, maxs = GetBrushWorldBounds(brushEnt)
	if not mins or not maxs then
		-- НИКОГДА не возвращаем brushEnt:GetPos(), т.к. у .bsp брашей GetPos() всегда равен мировому нулю Vector(0,0,0)!
		return nil, nil, nil
	end

	local center = (mins + maxs) * 0.5
	local spots  = {}

	-- 1. Центры navmesh-зон строго внутри браша плента (навмеш может быть и сгенерирован в рантайме!)
	if navmesh and navmesh.GetNavAreaCount and (navmesh.GetNavAreaCount() or 0) > 0 and navmesh.GetAllNavAreas then
		for _, area in ipairs(navmesh.GetAllNavAreas()) do
			if IsValid(area) then
				local c = area:GetCenter()
				if PointInsideBrush(c, brushEnt, -8, 24) and c.z <= (mins.z + 76) then
					local floorPt = c + Vector(0, 0, 4)
					if IsWalkableSiteFloor(floorPt) then
						table.insert(spots, floorPt)
					end
				end
			end
		end
	end

	-- 2. Плотная сетка 7x7 лучей внутри реального браша func_bomb_target (с отступом внутрь от краёв браша!)
	local insetX = math.min(22, math.max(6, (maxs.x - mins.x) * 0.14))
	local insetY = math.min(22, math.max(6, (maxs.y - mins.y) * 0.14))
	local startZ = math.min(maxs.z + 12, mins.z + 72)

	for gx = 0, 6 do
		for gy = 0, 6 do
			local fx = Lerp((gx + 0.5) / 7, mins.x + insetX, maxs.x - insetX)
			local fy = Lerp((gy + 0.5) / 7, mins.y + insetY, maxs.y - insetY)
			local tr = util.TraceLine({
				start  = Vector(fx, fy, startZ),
				endpos = Vector(fx, fy, mins.z - 96),
				mask   = MASK_PLAYERSOLID
			})
			if tr.Hit and not tr.StartSolid and tr.HitNormal.z >= 0.7 then
				local candidate = tr.HitPos + Vector(0, 0, 4)
				-- Строго внутри браша плента (padXY = -6), чтобы бот гарантированно стоял внутри func_bomb_target!
				if PointInsideBrush(candidate, brushEnt, -6, 28) and IsWalkableSiteFloor(candidate) then
					local tooClose = false
					for _, ex in ipairs(spots) do
						if ex:DistToSqr(candidate) < (40 * 40) then
							tooClose = true
							break
						end
					end
					if not tooClose then
						table.insert(spots, candidate)
					end
				end
			end
		end
	end

	-- Главная точка иконки плента A / B на радаре и HUD — ближайшая проходимая точка к геометрическому центру браша
	local bestMain = nil
	local bestDist = 1e18
	for _, pt in ipairs(spots) do
		local d = Vector(pt.x - center.x, pt.y - center.y, 0):LengthSqr()
		if d < bestDist then
			bestDist = d
			bestMain = pt
		end
	end

	if not bestMain then
		local tr = util.TraceLine({
			start  = Vector(center.x, center.y, maxs.z + 16),
			endpos = Vector(center.x, center.y, mins.z - 256),
			mask   = MASK_PLAYERSOLID_BRUSHONLY
		})
		bestMain = tr.Hit and (tr.HitPos + Vector(0, 0, 4)) or center
		spots = { bestMain }
	end

	-- Сортируем лучшие точки закладки C4 (plantSpots): в приоритете места вплотную к ящикам/стенам внутри браша!
	local scored = {}
	for _, pt in ipairs(spots) do
		if PointInsideBrush(pt, brushEnt, -4, 28) then
			scored[#scored + 1] = {
				pt    = pt,
				score = ScorePlantSpotCover(pt) - (Vector(pt.x - center.x, pt.y - center.y, 0):Length() * 0.0015)
			}
		end
	end
	table.sort(scored, function(a, b) return a.score > b.score end)

	local plantSpots = {}
	for i = 1, math.min(#scored, 8) do
		plantSpots[#plantSpots + 1] = scored[i].pt
	end
	if #plantSpots == 0 then
		plantSpots = { bestMain }
	end

	return bestMain, spots, plantSpots
end

function GM:GetBombsiteFloorLocations(forceRefresh)
	local z = self:GetCachedMapZones()
	local customCount = #z.customSites
	-- navReady: навмеш считается готовым и при .nav с диска, и при навмеше, сгенерированном в рантайме!
	local navReady = (navmesh and navmesh.GetNavAreaCount and (navmesh.GetNavAreaCount() or 0) > 0) and true or false
	if not forceRefresh and self.CachedBombsiteLocations
		and self.CachedBombsiteMap == game.GetMap()
		and self.CachedBombsiteCustomCount == customCount
		and self.CachedBombsiteNavReady == navReady then
		return self.CachedBombsiteLocations
	end

	local sites = {}
	local idx = 1
	for _, b in ipairs(ents.FindByClass("func_bomb_target")) do
		if IsValid(b) then
			local mainPos, spots, plantSpots = CollectBrushWalkableSpots(b)
			if mainPos and spots and #spots > 0 then
				-- Узнаём точное имя точки A или B из ближайшей .nav области CS:S, если доступно!
				local siteName = (idx == 1) and "A" or "B"
				if navReady and navmesh.GetNearestNavArea then
					local na = navmesh.GetNearestNavArea(mainPos, true, 300, false, false)
					local navLetter = IsValid(na) and na.GetPlace and IsBombsiteNavPlace(na:GetPlace()) or nil
					if navLetter then
						siteName = navLetter
					end
				end
				table.insert(sites, {
					name       = siteName,
					pos        = mainPos,
					spots      = spots,
					plantSpots = plantSpots,
					ent        = b
				})
				idx = idx + 1
			end
		end
	end
	-- Гарантируем уникальные имена A и B, если на карте два браша
	if #sites == 2 and sites[1].name == sites[2].name then
		sites[1].name = "A"
		sites[2].name = "B"
	end

	for _, ib in ipairs(ents.FindByClass("info_bomb_target")) do
		if IsValid(ib) then
			local basePos = ib:GetPos() + Vector(0, 0, 4)
			local spots = { basePos }
			for a = 0, 5 do
				local rad = (a / 6) * math.pi * 2
				local test = basePos + Vector(math.cos(rad) * 95, math.sin(rad) * 95, 0)
				if IsWalkableSiteFloor(test) then
					table.insert(spots, test)
				end
			end
			table.insert(sites, {
				name       = (idx == 1) and "A" or "B",
				pos        = basePos,
				spots      = spots,
				plantSpots = spots,
				ent        = ib
			})
			idx = idx + 1
		end
	end

	for _, s in ipairs(ents.FindByClass("ent_css_bombsite")) do
		if IsValid(s) then
			local basePos = s:GetPos() + Vector(0, 0, 4)
			local spots = { basePos }
			local r = math.max(75, (s:GetSiteRadius() or 200) * 0.5)
			for a = 0, 5 do
				local rad = (a / 6) * math.pi * 2
				local test = basePos + Vector(math.cos(rad) * r, math.sin(rad) * r, 0)
				if IsWalkableSiteFloor(test) then
					table.insert(spots, test)
				end
			end
			table.insert(sites, {
				name       = s:GetSiteName() ~= "" and s:GetSiteName() or "A",
				pos        = basePos,
				spots      = spots,
				plantSpots = spots,
				ent        = s
			})
		end
	end

	-- Резервный сбор точек A и B из .nav сетки CS:S ТОЛЬКО если на карте вообще нет func_bomb_target / info_bomb_target / ent_css_bombsite!
	if #sites == 0 and navReady and navmesh.GetAllNavAreas then
		local grouped = {}
		for _, area in ipairs(navmesh.GetAllNavAreas()) do
			if IsValid(area) and area.GetPlace then
				local siteLetter = IsBombsiteNavPlace(area:GetPlace())
				if siteLetter then
					grouped[siteLetter] = grouped[siteLetter] or {}
					local pt = area:GetCenter() + Vector(0, 0, 4)
					if IsWalkableSiteFloor(pt) then
						table.insert(grouped[siteLetter], pt)
					end
				end
			end
		end
		for _, letter in ipairs({ "A", "B", "C" }) do
			local pts = grouped[letter]
			if pts and #pts > 0 then
				local sum = Vector(0, 0, 0)
				for _, p in ipairs(pts) do sum = sum + p end
				local avg = sum / #pts
				local bestPt, bestD = pts[1], 1e18
				for _, p in ipairs(pts) do
					local d = p:DistToSqr(avg)
					if d < bestD then bestD = d; bestPt = p end
				end
				-- Для закладки в .nav-режиме оставляем только компактное ядро вокруг центра (<= 130 юнитов)!
				local corePts = {}
				for _, p in ipairs(pts) do
					local dx, dy = p.x - bestPt.x, p.y - bestPt.y
					if (dx * dx + dy * dy) <= (130 * 130) and math.abs(p.z - bestPt.z) <= 56 then
						corePts[#corePts + 1] = p
					end
				end
				if #corePts == 0 then corePts = { bestPt } end
				table.insert(sites, {
					name       = letter,
					pos        = bestPt,
					spots      = pts,
					plantSpots = corePts,
					ent        = nil
				})
			end
		end
	end

	-- ЖЁСТКИЙ ПОРЯДОК ТОЧЕК: sites[1] — ВСЕГДА точка с именем "A", sites[2] — "B", sites[3] — "C"!
	-- Раньше имя назначалось по ПОРЯДКУ ПЕРЕЧИСЛЕНИЯ брашей из BSP (этот порядок не гарантирован и
	-- у многих карт первой находилась настоящая точка B), а боты и приказы «site_a» идут по индексу
	-- списка — в итоге «боты считали A точкой B и наоборот»! Теперь индекс всегда совпадает с буквой.
	local function BombsiteLetterRank(n)
		if n == "A" then return 1 end
		if n == "B" then return 2 end
		if n == "C" then return 3 end
		return 9
	end
	table.sort(sites, function(a, b)
		return BombsiteLetterRank(a.name) < BombsiteLetterRank(b.name)
	end)

	self.CachedBombsiteLocations   = sites
	self.CachedBombsiteMap         = game.GetMap()
	self.CachedBombsiteCustomCount = customCount
	self.CachedBombsiteNavReady    = navReady
	return sites
end

function GM:BroadcastBombsitePositions(targetPly)
	-- Используем уже готовый кэш без тяжёлого пересчёта на старте каждого раунда (0 микрофризов!)
	local sites = self:GetBombsiteFloorLocations(false)

	net.Start("CSS_SyncBombsites")
		net.WriteUInt(math.min(#sites, 8), 4)
		for i = 1, math.min(#sites, 8) do
			net.WriteString(sites[i].name)
			net.WriteVector(sites[i].pos)
		end
	if IsValid(targetPly) then
		net.Send(targetPly)
	else
		net.Broadcast()
	end
end

-- Обновляем флаг зоны закупки ТОЛЬКО для живых игроков (не ботов!) и только при изменении состояния
timer.Create("CSS_UpdateBuyZoneFlags", 0.35, 0, function()
	if not GAMEMODE or not GAMEMODE.IsPlayerInBuyZone then return end
	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and not ply:IsBot() then
			local inZone = GAMEMODE:IsPlayerInBuyZone(ply)
			if ply:GetNWBool("CSS_InBuyZone", false) ~= inZone then
				ply:SetNWBool("CSS_InBuyZone", inZone)
			end
		end
	end
end)
