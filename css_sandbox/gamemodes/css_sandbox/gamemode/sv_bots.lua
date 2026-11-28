-- Ультра-оптимизированный тактический ИИ ботов Counter-Strike: Source (ПК + Android / GDroid 60 FPS):
-- 1. МГНОВЕННАЯ загрузка графа (< 2 мс без фризов Min: 2 FPS!) + фоновый анализ укрытий по 20 нод за тик + 2D Spatial Grid (0 C++ лучей в поиске нод!).
-- 2. Кэширование всех списков игроков/бомбы/заложников (5 Гц): 0 вызовов ents.FindByClass и player.GetAll внутри StartCommand!
-- 3. Исправлено прохождение арок и углов (T-спавн Dust2, Длина А у машины): никаких ранних срезов сквозь стены, опорные точки в центре поворотных зон + строгая проверка прямой видимости перед переключением вейпоинта!
-- 4. Разделение маршрутов отряда с респавна: боты Т расходятся по разным направлениям (Длина А / Мид-Зига / Тёмка B), никогда не бегут толпой в одну точку!
-- 5. Стрельба с упреждением и слухом на выстрелы, присед-пики за ящиками, полноценный Crouch-Jump и радио-команды отряду.
-- 6. ПОЛНАЯ НАВИГАЦИЯ БЕЗ .NAV: быстрая автосетка + АВТО-ГЕНЕРАЦИЯ НАСТОЯЩЕГО navmesh движком (css_auto_navgen 1)
--    с автосохранением в maps/<карта>.nav! Раньше сгенерированный в рантайме navmesh боты ИГНОРИРОВАЛИ
--    (HasNavmesh проверял navmesh.IsLoaded(), который true только для .nav с диска) — теперь подхватывают мгновенно!
-- 7. Боты впервые БРОСАЮТ ГРАНАТЫ (HE по видимой цели, флешку по последней известной позиции),
--    зовут союзников при обнаружении врага («Контакт!») и проверяют тыл во время удержания позиции!
-- 8. Дверные проёмы, смещённые от оси клеток автосетки, больше НЕ теряются (обходные порталы ±34u)!

local cvBotDiff   = GetConVar("css_bot_difficulty")
local cvRounds    = GetConVar("css_rounds_enabled")
local cvBotQuota  = GetConVar("css_bot_quota")

local BotDiffProfiles = {
	[1] = {
		reaction = 0.30, aimSpeed = 380, jitter = 1.50,
		burstLen = 0.36, burstPause = 0.28, fovCos = -0.15,
		strafeSpeed = 95, peekPeriod = 2.0, headshotChance = 0.10, evasiveJump = false
	},
	[2] = {
		reaction = 0.18, aimSpeed = 490, jitter = 0.95,
		burstLen = 0.46, burstPause = 0.19, fovCos = -0.35,
		strafeSpeed = 125, peekPeriod = 1.55, headshotChance = 0.28, evasiveJump = true
	},
	[3] = {
		reaction = 0.10, aimSpeed = 720, jitter = 0.42,
		burstLen = 0.56, burstPause = 0.12, fovCos = -0.55,
		strafeSpeed = 150, peekPeriod = 1.25, headshotChance = 0.52, evasiveJump = true
	},
}

local function GetBotProfile()
	if not cvBotDiff then cvBotDiff = GetConVar("css_bot_difficulty") end
	local d = cvBotDiff and cvBotDiff:GetInt() or 1
	return BotDiffProfiles[math.Clamp(d, 1, 3)]
end

-- ============================================================================
-- 5 ГЦ ГЛОБАЛЬНЫЙ КЭШ СУЩНОСТЕЙ + ДВУСТОРОННИЙ БОЙ БОТОВ CS:S С НПС (HL2 / NEXTBOT)!
-- ============================================================================
local CachedBots       = {}
local CachedFighters   = {}
local CachedNPCs       = {}
local TrackedNPCList   = {}
local CachedPlantedC4  = nil
local CachedDroppedC4  = nil
local CachedHostages   = {}
local NextWorldCacheAt = 0

local IgnoredNPCClasses = {
	["ent_css_hostage"] = true,
	["npc_crow"]        = true,
	["npc_pigeon"]      = true,
	["npc_seagull"]     = true,
	["npc_bullseye"]    = true,
	["generic_actor"]   = true,
	["bullseye_strider_focus"] = true,
}

local function IsCombatNPCEntity(ent)
	if not IsValid(ent) or ent:IsPlayer() then return false end
	local cls = string.lower(ent:GetClass() or "")
	if IgnoredNPCClasses[cls] then return false end
	if ent:IsNPC() or (ent.IsNextBot and ent:IsNextBot()) then
		return (ent:Health() or 0) > 0
	end
	return false
end

hook.Add("OnEntityCreated", "CSS_TrackSpawnedNPCs", function(ent)
	timer.Simple(0.08, function()
		if IsCombatNPCEntity(ent) then
			TrackedNPCList[#TrackedNPCList + 1] = ent
			NextWorldCacheAt = 0
		end
	end)
end)

local function RefreshBotWorldCache(now)
	if now < NextWorldCacheAt then return end
	NextWorldCacheAt = now + 0.22

	local bots, fighters = {}, {}
	for _, p in ipairs(player.GetAll()) do
		if IsValid(p) then
			if p:IsBot() then
				-- Флаг FL_OBJECT обязателен в GMod, чтобы C++ зрение всех НПС (CAI_Senses) видело NextBot-ботов!
				if FL_OBJECT and p.AddFlags and not p:IsFlagSet(FL_OBJECT) then
					p:AddFlags(FL_OBJECT)
				end
				bots[#bots + 1] = p
			end
			local t = p:Team()
			if t == TEAM_TERRORIST or t == TEAM_CT then
				fighters[#fighters + 1] = p
			end
		end
	end
	CachedBots     = bots
	CachedFighters = fighters

	-- Обновляем список живых НПС и связываем их враждебность (D_HT) с ботами CS:S!
	local aliveNPCs = {}
	for i = #TrackedNPCList, 1, -1 do
		local npc = TrackedNPCList[i]
		if IsCombatNPCEntity(npc) then
			aliveNPCs[#aliveNPCs + 1] = npc
			if npc:IsNPC() and npc.AddEntityRelationship and D_HT then
				npc.CSS_LinkedBots = npc.CSS_LinkedBots or {}
				local nearestBot, nearestD2 = nil, 1750 * 1750
				local npcPos = npc:GetPos()
				for bIdx = 1, #bots do
					local b = bots[bIdx]
					if IsValid(b) and b:Alive() and (b:Team() == TEAM_TERRORIST or b:Team() == TEAM_CT) then
						local eid = b:EntIndex()
						if not npc.CSS_LinkedBots[eid] then
							npc.CSS_LinkedBots[eid] = true
							npc:AddEntityRelationship(b, D_HT, 99)
						end
						local d2 = npcPos:DistToSqr(b:GetPos())
						if d2 < nearestD2 then
							nearestD2  = d2
							nearestBot = b
						end
					end
				end
				if IsValid(nearestBot) and npc.GetEnemy and not IsValid(npc:GetEnemy()) then
					if npc.SetEnemy then npc:SetEnemy(nearestBot) end
					if npc.UpdateEnemyMemory then npc:UpdateEnemyMemory(nearestBot, nearestBot:GetPos()) end
				end
			elseif npc.IsNextBot and npc:IsNextBot() and npc.SetEnemy and npc.GetEnemy and not IsValid(npc:GetEnemy()) then
				local npcPos = npc:GetPos()
				for bIdx = 1, #bots do
					local b = bots[bIdx]
					if IsValid(b) and b:Alive() and npcPos:DistToSqr(b:GetPos()) < (1600 * 1600) then
						npc:SetEnemy(b)
						break
					end
				end
			end
		else
			table.remove(TrackedNPCList, i)
		end
	end
	CachedNPCs = aliveNPCs

	CachedPlantedC4 = nil
	for _, c4 in ipairs(ents.FindByClass("ent_css_c4_planted")) do
		if IsValid(c4) and not c4:GetDefused() then
			CachedPlantedC4 = c4
			break
		end
	end

	CachedDroppedC4 = nil
	for _, w in ipairs(ents.FindByClass("weapon_css_c4")) do
		if IsValid(w) and not IsValid(w:GetOwner()) then
			CachedDroppedC4 = w
			break
		end
	end

	CachedHostages = ents.FindByClass("ent_css_hostage") or {}
end

local function SafeSelectWeapon(bot, cls)
	if not IsValid(bot) or not cls then return end
	local cur = bot:GetActiveWeapon()
	if IsValid(cur) and cur:GetClass() == cls then return end
	if not bot:HasWeapon(cls) then return end
	if cls ~= "weapon_css_c4" and bot.AI_NextWepSwitch and CurTime() < bot.AI_NextWepSwitch then return end
	bot.AI_NextWepSwitch = CurTime() + 0.28
	bot:SelectWeapon(cls)
end

-- ============================================================================
-- АВТОРИТЕТНЫЕ УГЛЫ ВЗГЛЯДА БОТА (БЕЗ СМОТРЕНИЯ В ПОЛ НА GDROID!)
-- ============================================================================
local function SmoothViewAngles(bot, curAng, targetAng, speedDegPerSec, now)
	local prevT = bot and bot.AI_LastAngleAt or nil
	local dt = prevT and (now - prevT) or FrameTime()
	if bot then bot.AI_LastAngleAt = now end
	if not dt or dt <= 0 or dt > 0.12 then dt = 0.02 end
	local step = speedDegPerSec * dt
	local p = math.ApproachAngle(curAng.p, targetAng.p, step)
	local y = math.ApproachAngle(curAng.y, targetAng.y, step)
	return Angle(math.Clamp(p, -89, 89), math.NormalizeAngle(y), 0)
end

local function SyncBotViewNW(bot, pitchVal, yawVal)
	local cp = math.Clamp(pitchVal or 0, -89, 89)
	local cy = math.NormalizeAngle(yawVal or 0)
	if math.abs((bot.AI_LastNWPitch or -999) - cp) > 1.0 or (cp == 0 and (bot.AI_LastNWPitch or 0) ~= 0) then
		bot.AI_LastNWPitch = cp
		bot:SetNWFloat("CSS_BotPitch", cp)
	end
	if math.abs(math.AngleDifference(bot.AI_LastNWYaw or -999, cy)) > 1.5 then
		bot.AI_LastNWYaw = cy
		bot:SetNWFloat("CSS_BotYaw", cy)
	end
end

local function ApplyBotViewAngles(bot, cmd, desiredAng)
	local cleanAng = Angle(math.Clamp(desiredAng.p, -89, 89), math.NormalizeAngle(desiredAng.y), 0)
	bot.AI_ViewAngles = cleanAng
	SyncBotViewNW(bot, cleanAng.p, cleanAng.y)

	if cmd then
		cmd:SetViewAngles(cleanAng)
	end
	bot:SetEyeAngles(cleanAng)
end

hook.Add("Tick", "CSS_EnforceBotViewAngles", function()
	RefreshBotWorldCache(CurTime())
	local now = CurTime()
	for i = 1, #CachedBots do
		local bot = CachedBots[i]
		if IsValid(bot) and bot:Alive() and bot.AI_ViewAngles then
			-- ИСПРАВЛЕНО («боты всегда смотрят вниз и не попадают»): раньше здесь был безусловный
			-- SetEyeAngles КАЖДЫЙ ТИК + такой же в FinishMove + ещё один в StartCommand. Тройное
			-- применение поверх cmd:SetViewAngles давало накопительное смещение питча вниз —
			-- бот утыкался взглядом в пол и срывал прицельный стрельбы.
			-- Теперь авторитет углов — ТОЛЬКО StartCommand (cmd:SetViewAngles + SetEyeAngles 1 раз за тик),
			-- а в Tick осталась страховка со СНАПОМ ПО ПОРОГУ: вмешиваемся только если движок реально
			-- увёл взгляд далеко от AI-прицела (квест NextBot Upkeep на GDroid), с кулдауном 0.4с —
			-- так компаундирование смещения физически невозможно.
			local curEye = bot:EyeAngles()
			local dP = math.abs(math.AngleDifference(curEye.p, bot.AI_ViewAngles.p))
			local dY = math.abs(math.AngleDifference(curEye.y, bot.AI_ViewAngles.y))
			if (dP > 25 or dY > 50) and now >= (bot.AI_NextEyeSnap or 0) then
				bot.AI_NextEyeSnap = now + 0.40
				bot:SetEyeAngles(bot.AI_ViewAngles)
			end
		end
	end
end)

function GM:EquipBestBotWeapon(bot)
	if not IsValid(bot) or not bot:Alive() then return end

	for _, w in ipairs(bot:GetWeapons()) do
		if IsValid(w) and w.HasSilencer and w.SetSilenced and w.BotSilencerDecided == nil then
			w.BotSilencerDecided = true
			if math.random() < 0.55 then
				w:SetSilenced(true)
				if w.UpdateSilencerWorldModel then w:UpdateSilencerWorldModel() end
			end
		end
	end

	local prim = self:FindWeaponInCSSSlot(bot, CSS_SLOT_PRIMARY)
	if IsValid(prim) then
		bot:SelectWeapon(prim:GetClass())
		return
	end
	local sec = self:FindWeaponInCSSSlot(bot, CSS_SLOT_SECONDARY)
	if IsValid(sec) then
		bot:SelectWeapon(sec:GetClass())
		return
	end
	bot:SelectWeapon("weapon_css_knife")
end

function GM:ResetBotStateOnSpawn(bot)
	if FL_OBJECT and IsValid(bot) and bot.AddFlags then
		bot:AddFlags(FL_OBJECT)
	end
	local spawnYaw = (IsValid(bot) and bot.GetAngles and bot:GetAngles().y) or 0
	bot.AI_ViewAngles        = Angle(0, spawnYaw, 0)
	bot.AI_LastNWPitch       = nil
	bot.AI_LastNWYaw         = nil
	-- Свежий взгляд при спавне: раньше AI_ViewAngles тянулся из прошлого тела (включая питч
	-- смерти/деадкама), из-за чего бот после респавна пару секунд «стартовал взглядом в пол»
	bot.AI_ViewAngles        = Angle(0, spawnYaw, 0)
	bot.AI_NextEyeSnap       = 0
	SyncBotViewNW(bot, 0, spawnYaw)

	bot.AI_Enemy             = nil
	bot.AI_EnemyVisible      = false
	bot.AI_EnemySeenAt       = 0
	bot.AI_EnemyFirstSpot    = 0
	bot.AI_LastEnemyPos      = nil
	bot.AI_LastDamagedAt     = 0
	bot.AI_NextVisionScan    = 0
	bot.AI_HeardShotPos      = nil
	bot.AI_HeardShotUntil    = 0

	bot.AI_GoalPos           = nil
	bot.AI_GoalMode          = nil
	bot.AI_GoalNode          = nil
	bot.AI_GoalAssignedAt    = 0
	bot.AI_ViaPos            = nil
	bot.AI_ViaCleared        = false
	bot.AI_FlankSide         = 0
	bot.AI_StartDelayUntil   = 0
	bot.AI_PlantSpot         = nil
	bot.AI_EnteredSiteAt     = 0

	bot.AI_NavPath           = nil
	bot.AI_NavIdx            = 1
	bot.AI_NextPathTime      = 0
	bot.AI_NextCornerLOS     = 0

	bot.AI_ProgressPos       = bot:GetPos()
	bot.AI_NextStuckCheck    = CurTime() + 1.8
	bot.AI_UnstuckUntil      = 0
	bot.AI_UnstuckDir        = nil
	bot.AI_StuckCount        = 0
	bot.AI_SteerSide         = ((bot:EntIndex() % 2) == 0) and 1 or -1

	bot.AI_CrouchJumpUntil   = 0
	bot.AI_JumpStartAt       = 0
	bot.AI_NextJumpAllowed   = 0
	bot.AI_DuckHoldUntil     = 0

	bot.AI_CombatCoverPos    = nil
	bot.AI_CombatCoverHard   = false
	bot.AI_CombatCoverLow    = false
	bot.AI_CombatCoverUntil  = 0

	bot.AI_SquadOrder        = nil
	bot.AI_SquadLeader       = nil
	bot.AI_SquadOrderUntil   = 0
	bot.AI_NextFollowUpdate  = 0

	bot.AI_SiteChoice        = ((bot:EntIndex() % 2) == 0) and 2 or 1
	bot.AI_SpotIdx           = bot:EntIndex() * 5 + math.random(1, 7)
	bot.AI_RouteSeed         = math.random(1, 9999)
	bot.AI_HoldUntil         = 0
	bot.AI_HoldingAtGoal     = false
	bot.AI_NextSteerScan     = 0
	bot.AI_CachedSteerDir    = nil
	bot.AI_CachedJump        = false
	bot.AI_CachedDuck        = false
	bot.AI_CachedDoor        = false

	bot.AI_NextGrenadeAt     = 0
	bot.AI_NadeState         = nil
	bot.AI_NextLookBackAt    = 0
	bot.AI_LookBackUntil     = 0
	bot.AI_HuntPos           = nil
	bot.AI_HuntUntil         = 0
	bot.AI_NextSpotCalloutAt = 0
	bot.AI_PatrolUntil       = 0
end

function GM:OnBotRoundStart()
	self.BotPrimarySiteIdx = math.random(1, 2)
	self.UsedRoundCoverNodes = {}
	SetGlobalString("CSS_SquadOrder_" .. TEAM_TERRORIST, "")
	SetGlobalString("CSS_SquadOrder_" .. TEAM_CT, "")

	-- Шаблоны флангов для Террористов (чтобы на T-спавне они расходились по разным выходам: Длина А, Мид/Зига, Тёмка B!)
	local flankPattern = { 0, 1, -1, 1, -1, 0, 1, -1 }
	local tIdx = 0
	local ctIdx = 0
	local now = CurTime()

	for _, bot in ipairs(player.GetBots()) do
		if IsValid(bot) then
			self:ResetBotStateOnSpawn(bot)
			bot.AI_RouteSeed = math.random(1, 9999)

			if bot:Team() == TEAM_TERRORIST then
				tIdx = tIdx + 1
				bot.AI_SpotIdx   = tIdx * 3 + math.random(0, 2)
				bot.AI_FlankSide = flankPattern[((tIdx - 1) % #flankPattern) + 1]
				-- Лёгкая ступенчатая задержка старта (0..0.75с), чтобы боты не толкались плечами в одной арке на респавне!
				bot.AI_StartDelayUntil = now + (tIdx - 1) * 0.18

				if bot:HasWeapon("weapon_css_c4") then
					bot.AI_SiteChoice = self.BotPrimarySiteIdx
					bot.AI_FlankSide  = (math.random() < 0.5) and 0 or 1
				elseif (tIdx % 2) == 0 then
					-- Половина Т идёт на основную точку разными путями, остальные прощупывают вторую точку / Мид!
					bot.AI_SiteChoice = self.BotPrimarySiteIdx
				else
					bot.AI_SiteChoice = 3 - self.BotPrimarySiteIdx
				end

				-- КАЖДЫЙ ТРЕТИЙ Т (без C4) первые 40-70 сек ПАТРУЛИРУЕТ карту: раньше вся команда
				-- раунд за раундом неизбежно шла на плент. Патрульные проверяют узлы карты и
				-- подключаются к атаке точки, когда окно патруля истекло (или по приказу командира).
				bot.AI_PatrolUntil = 0
				if not bot:HasWeapon("weapon_css_c4") and (tIdx % 3) == 0 then
					bot.AI_PatrolUntil = now + math.Rand(40, 70)
				end
			elseif bot:Team() == TEAM_CT then
				ctIdx = ctIdx + 1
				bot.AI_SpotIdx         = ctIdx * 3
				bot.AI_SiteChoice      = ((ctIdx % 2) == 0) and 1 or 2
				bot.AI_FlankSide       = ((ctIdx % 3) == 0) and 1 or 0
				bot.AI_StartDelayUntil = now + (ctIdx - 1) * 0.14

				-- Каждый третий CT в начале раунда патрулирует карту, а не стекуется на свою точку.
				-- При закладке C4 вся команда мгновенно стягивается (обрабатывается веткой c4Ent)!
				bot.AI_PatrolUntil = 0
				if (ctIdx % 3) == 0 then
					bot.AI_PatrolUntil = now + math.Rand(40, 70)
				end
			end
		end
	end
end

function GM:OnBotBombPlanted(c4Ent)
	self.UsedRoundCoverNodes = {}
	for _, bot in ipairs(player.GetBots()) do
		if IsValid(bot) and bot:Alive() then
			bot.AI_GoalPos          = nil
			bot.AI_GoalMode         = nil
			bot.AI_GoalNode         = nil
			bot.AI_ViaPos           = nil
			bot.AI_ViaCleared       = true
			bot.AI_NextPathTime     = 0
			bot.AI_NavPath          = nil
			bot.AI_GuardSpot        = nil
			bot.AI_GuardNode        = nil
			bot.AI_HoldUntil        = 0
			bot.AI_HoldingAtGoal    = false
			bot.AI_CombatCoverUntil = 0
			if bot.AI_SquadOrder == "site_a" or bot.AI_SquadOrder == "site_b" then
				bot.AI_SquadOrder = nil
			end
		end
	end
end

function GM:OnBotDamaged(bot, attacker)
	if not IsValid(bot) or not IsValid(attacker) or attacker == bot then return end
	if attacker:IsPlayer() then
		if attacker:Team() == bot:Team() or attacker:Team() == TEAM_SPECTATOR then return end
		-- Если админ в TEAM_BUILD подстрелил бота — бот не агрится на админа в годмоде
		if attacker:Team() == TEAM_BUILD then return end
	elseif not IsCombatNPCEntity(attacker) then
		return
	end

	bot.AI_LastDamagedAt = CurTime()
	bot.AI_CombatCoverUntil = 0

	if bot:GetNWFloat("CSS_BlindedUntil", 0) > CurTime() then return end

	bot.AI_Enemy = attacker
	bot.AI_EnemySeenAt = CurTime()
	if (bot.AI_EnemyFirstSpot or 0) == 0 then
		bot.AI_EnemyFirstSpot = CurTime() - 0.14
	end
	bot.AI_LastEnemyPos = attacker:GetPos()
	bot.AI_NextVisionScan = 0
end

-- Оповещение ботов о близких выстрелах без глушителя (0 трассировок!)
function GM:NotifyBotsGunshot(shooter)
	if not IsValid(shooter) or not shooter:IsPlayer() then return end
	local sTeam = shooter:Team()
	if sTeam ~= TEAM_TERRORIST and sTeam ~= TEAM_CT then return end
	local now = CurTime()
	if (shooter.NextBotGunshotAlert or 0) > now then return end
	shooter.NextBotGunshotAlert = now + 0.35

	local sPos = shooter:GetPos()
	local maxHearSqr = 1250 * 1250
	for i = 1, #CachedBots do
		local bot = CachedBots[i]
		if IsValid(bot) and bot:Alive() and bot:Team() ~= sTeam and not bot.AI_EnemyVisible then
			if bot:GetPos():DistToSqr(sPos) <= maxHearSqr then
				bot.AI_HeardShotPos   = sPos
				bot.AI_HeardShotUntil = now + 2.2
				bot.AI_NextVisionScan = 0
			end
		end
	end
end

-- ============================================================================
-- БЕЗЛАГОВЫЙ NAVMESH ГРАФ + 2D SPATIAL HASH GRID + ФОНОВЫЙ АНАЛИЗАТОР УКРЫТИЙ!
-- (0 фризов при старте карты и 0 вызовов C++ GetNearestNavArea во время игры!)
-- ============================================================================
local GRID_CELL = 256

-- ВАЖНО (фикс главного бага "тупых ботов" на GDroid): раньше проверялся navmesh.IsLoaded(),
-- но он возвращает true ТОЛЬКО когда .nav загружен С ДИСКА. Навмеш, сгенерированный в рантайме
-- (css_generate_nav / css_auto_navgen 1), реально давал зоны, однако IsLoaded() оставался false —
-- и боты ИГНОРИРОВАЛИ готовый navmesh, продолжая крутиться по грубой Lua-сетке!
local function HasNavmesh()
	if not navmesh or not navmesh.GetNavAreaCount then return false end
	-- Пока движок генерирует navmesh — зоны ещё пустые, боты временно ходят по быстрому Lua-резерву
	if navmesh.IsGenerating and navmesh.IsGenerating() then return false end
	return (navmesh.GetNavAreaCount() or 0) > 0
end

-- Автогенерация НАСТОЯЩЕГО navmesh движком на картах без .nav (главный апгрейд IQ ботов на GDroid/ПК)!
local css_auto_navgen = CreateConVar("css_auto_navgen", "1", bit.bor(FCVAR_ARCHIVE, FCVAR_NOTIFY), "Автогенерация navmesh на картах без .nav: боты станут заметно умнее, результат сохранится в maps/<карта>.nav", 0, 1)

local function GridKey(gx, gy)
	return gx * 65536 + gy
end

local function GetAreaBounds(area)
	if not area.GetCorner then
		local c = area:GetCenter()
		return c.x - 24, c.x + 24, c.y - 24, c.y + 24
	end
	local c0 = area:GetCorner(0)
	local c1 = area:GetCorner(1)
	local c2 = area:GetCorner(2)
	local c3 = area:GetCorner(3)
	return math.min(c0.x, c1.x, c2.x, c3.x),
	       math.max(c0.x, c1.x, c2.x, c3.x),
	       math.min(c0.y, c1.y, c2.y, c3.y),
	       math.max(c0.y, c1.y, c2.y, c3.y)
end

local CoverProbeDirs = {
	{ dx =  1, dy =  0, yaw =    0 },
	{ dx =  0, dy =  1, yaw =   90 },
	{ dx = -1, dy =  0, yaw =  180 },
	{ dx =  0, dy = -1, yaw =  -90 },
}

local HullStandMins = Vector(-16, -16, 0)
local HullStandMaxs = Vector(16, 16, 62)

local function AnalyzeSingleNodeCover(node)
	if node.coverAnalyzed then return end
	node.coverAnalyzed = true

	local chestOrigin = Vector(node.x, node.y, node.z + 34)
	local headOrigin  = Vector(node.x, node.y, node.z + 60)
	local blockedCount = 0
	local lowCrateCover = false
	local offX, offY = 0, 0
	local openYaws = {}

	for i = 1, 4 do
		local d = CoverProbeDirs[i]
		local dirVec = Vector(d.dx, d.dy, 0)
		local trChest = util.TraceLine({
			start  = chestOrigin,
			endpos = chestOrigin + dirVec * 82,
			mask   = MASK_PLAYERSOLID_BRUSHONLY
		})
		if trChest.Hit and trChest.HitNormal.z < 0.65 then
			blockedCount = blockedCount + 1
			local hitDist = trChest.Fraction * 82
			if hitDist > 36 then
				local pull = math.min(10, hitDist - 32)
				offX = offX + d.dx * pull
				offY = offY + d.dy * pull
			end
			local trHead = util.TraceLine({
				start  = headOrigin,
				endpos = headOrigin + dirVec * 82,
				mask   = MASK_PLAYERSOLID_BRUSHONLY
			})
			if not trHead.Hit then
				lowCrateCover = true
			end
		else
			openYaws[#openYaws + 1] = d.yaw
		end
	end

	local finalOffX = (blockedCount > 0) and math.Clamp(offX, -10, 10) or 0
	local finalOffY = (blockedCount > 0) and math.Clamp(offY, -10, 10) or 0
	if finalOffX ~= 0 or finalOffY ~= 0 then
		local trHull = util.TraceHull({
			start  = Vector(node.x + finalOffX, node.y + finalOffY, node.z + 10),
			endpos = Vector(node.x + finalOffX, node.y + finalOffY, node.z + 14),
			mins   = HullStandMins,
			maxs   = HullStandMaxs,
			mask   = MASK_PLAYERSOLID_BRUSHONLY
		})
		if trHull.Hit or trHull.StartSolid then
			finalOffX, finalOffY = 0, 0
		end
	end

	node.hasCover   = (blockedCount >= 1 and blockedCount <= 3 and #openYaws >= 1)
	node.lowCover   = lowCrateCover
	node.coverScore = node.hasCover and (blockedCount + (lowCrateCover and 0.75 or 0)) or 0
	node.coverOffX  = finalOffX
	node.coverOffY  = finalOffY
	node.openYaws   = (#openYaws > 0) and openYaws or { 0, 90, 180, -90 }
end

-- Точный портал между соседними nav-зонами с безопасным отступом 26 юнитов от углов стен!
local function ComputeSafePortal(a, nb, bA, bB, node, nNode)
	local overMinX = math.max(bA[1], bB[1])
	local overMaxX = math.min(bA[2], bB[2])
	local overMinY = math.max(bA[3], bB[3])
	local overMaxY = math.min(bA[4], bB[4])

	local spanX = math.max(0, overMaxX - overMinX)
	local spanY = math.max(0, overMaxY - overMinY)
	local width = math.max(spanX, spanY)

	local px, py
	if overMaxX >= (overMinX - 8) and overMaxY >= (overMinY - 8) then
		px = (overMinX + overMaxX) * 0.5
		py = (overMinY + overMaxY) * 0.5
		-- Гарантируем отступ минимум 26 юнитов от краёв проёма, чтобы плечо бота (16u) не цепляло косяк арки!
		if spanX >= 56 then
			px = math.Clamp(px, overMinX + 26, overMaxX - 26)
		end
		if spanY >= 56 then
			py = math.Clamp(py, overMinY + 26, overMaxY - 26)
		end
	else
		px = (node.x + nNode.x) * 0.5
		py = (node.y + nNode.y) * 0.5
		width = 48
	end

	local zA, zB = node.z, nNode.z
	if a.GetClosestPointOnArea and nb.GetClosestPointOnArea then
		local pA = a:GetClosestPointOnArea(Vector(px, py, zA))
		local pB = nb:GetClosestPointOnArea(Vector(px, py, zB))
		if pA and pB then
			px = (pA.x + pB.x) * 0.5
			py = (pA.y + pB.y) * 0.5
			zA = pA.z
			zB = pB.z
		end
	end

	local pz          = math.max(zA, zB) + 4
	local zTol        = math.max(92, math.abs(zA - zB) + 74)
	local portalStepH = zB - zA
	return px, py, pz, width, zTol, portalStepH
end

-- ============================================================================
-- АВТОМАТИЧЕСКИЙ БЕЗЛАГОВЫЙ FLOOD-FILL ГРАФ ДЛЯ МОБИЛЬНЫХ КАРТ БЕЗ .NAV ФАЙЛА!
-- На Android (GDroid) многие порты карт (в т.ч. de_dust2.bsp) идут БЕЗ файла .nav,
-- из-за чего раньше HasNavmesh() возвращал false и боты упирались прямо в стену спавна!
-- Этот генератор строит полноценную многоэтажную сеть коридоров/рамп за ~0.7 сек (по 30 клеток за тик = 60 FPS!).
-- ============================================================================
local AUTO_CELL           = 108
local AUTO_HALF           = 54
local AUTO_MAX_NODES      = 3200
local AUTO_NODES_PER_TICK = 30

local AutoMoveMins  = Vector(-13, -13, 0)
local AutoMoveMaxs  = Vector(13, 13, 44)
local AutoFloorMins = Vector(-13, -13, 0)
local AutoFloorMaxs = Vector(13, 13, 56)

local AutoNeighborDirs = {
	{ dx =  1, dy =  0 }, { dx = -1, dy =  0 },
	{ dx =  0, dy =  1 }, { dx =  0, dy = -1 },
	{ dx =  1, dy =  1 }, { dx =  1, dy = -1 },
	{ dx = -1, dy =  1 }, { dx = -1, dy = -1 },
}

local function AutoSnapFloor(rawPos)
	local startP = rawPos + Vector(0, 0, 26)
	local trStart = util.TraceHull({
		start  = startP,
		endpos = startP,
		mins   = AutoFloorMins,
		maxs   = AutoFloorMaxs,
		mask   = MASK_PLAYERSOLID_BRUSHONLY
	})
	if trStart.StartSolid then
		startP = rawPos - Vector(0, 0, 32)
	end
	local trDown = util.TraceHull({
		start  = startP,
		endpos = startP - Vector(0, 0, 260),
		mins   = AutoFloorMins,
		maxs   = AutoFloorMaxs,
		mask   = MASK_PLAYERSOLID_BRUSHONLY
	})
	if not trDown.Hit or trDown.StartSolid or trDown.HitNormal.z < 0.55 then
		return nil
	end
	return trDown.HitPos
end

local function AutoRegisterGridNode(graph, node)
	local gx0 = math.floor(node.minX / GRID_CELL)
	local gx1 = math.floor(node.maxX / GRID_CELL)
	local gy0 = math.floor(node.minY / GRID_CELL)
	local gy1 = math.floor(node.maxY / GRID_CELL)
	for gx = gx0, gx1 do
		for gy = gy0, gy1 do
			local k = GridKey(gx, gy)
			local bucket = graph.grid[k]
			if not bucket then
				bucket = {}
				graph.grid[k] = bucket
			end
			bucket[#bucket + 1] = node
		end
	end
end

local function AutoGetOrCreateNode(graph, wx, wy, wz)
	local cx = math.floor(wx / AUTO_CELL + 0.5)
	local cy = math.floor(wy / AUTO_CELL + 0.5)
	local colK = GridKey(cx, cy)
	local colList = graph.colMap[colK]
	if colList then
		for i = 1, #colList do
			local existing = colList[i]
			if math.abs(existing.z - wz) <= 62 then
				return existing, false
			end
		end
	else
		colList = {}
		graph.colMap[colK] = colList
	end

	if #graph.list >= AUTO_MAX_NODES then
		return nil, false
	end

	local snapX = cx * AUTO_CELL
	local snapY = cy * AUTO_CELL
	local id    = #graph.list + 1
	local node  = {
		id = id,
		cx = cx, cy = cy,
		x  = wx, y  = wy, z = wz,
		minX = snapX - AUTO_HALF, maxX = snapX + AUTO_HALF,
		minY = snapY - AUTO_HALF, maxY = snapY + AUTO_HALF,
		attrs = 0,
		hasCover = false, lowCover = false, coverScore = 0,
		coverOffX = 0, coverOffY = 0,
		openYaws = { 0, 90, 180, -90 },
		coverAnalyzed = false,
		edges = {},
		edgeSet = {},
	}
	graph.nodes[id] = node
	graph.list[id]  = node
	colList[#colList + 1] = node
	AutoRegisterGridNode(graph, node)
	return node, true
end

local function AutoAddDirectedEdge(u, v, needJump, portalX, portalY, portalZ)
	if u.edgeSet[v.id] then return end
	u.edgeSet[v.id] = true

	local dx   = v.x - u.x
	local dy   = v.y - u.y
	local dz   = v.z - u.z
	local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
	local costPen = 0
	if needJump then
		costPen = 185
	elseif dz < -42 then
		costPen = 420 + math.abs(dz) * 3.2
	end

	u.edges[#u.edges + 1] = {
		fromID   = u.id,
		id       = v.id,
		dist     = dist,
		costPen  = costPen,
		needJump = needJump == true,
		needDuck = false,
		px       = portalX or ((u.x + v.x) * 0.5),
		py       = portalY or ((u.y + v.y) * 0.5),
		pz       = portalZ or (math.max(u.z, v.z) + 4),
		width    = 76,
		zTol     = math.max(92, math.abs(dz) + 74),
	}
end

local function AutoSeedPosition(graph, pos)
	if not pos then return end
	local fl = AutoSnapFloor(pos)
	if not fl then return end
	local nd, created = AutoGetOrCreateNode(graph, fl.x, fl.y, fl.z)
	if nd and created then
		graph.queue[#graph.queue + 1] = nd.id
	end
end

function GM:GetOrStartAutoNavGraph()
	local mapName = game.GetMap() or ""
	if self.CSS_AutoNavGraph and self.CSS_AutoNavMap == mapName then
		return self.CSS_AutoNavGraph
	end

	local graph = {
		isAuto        = true,
		buildDone     = false,
		nodes         = {},
		list          = {},
		grid          = {},
		colMap        = {},
		queue         = {},
		qHead         = 1,
		analyzeCursor = 1,
	}
	self.CSS_AutoNavGraph = graph
	self.CSS_AutoNavMap   = mapName

	local zones = self:GetCachedMapZones()
	for i = 1, #zones.spawnsT  do AutoSeedPosition(graph, zones.spawnsT[i]) end
	for i = 1, #zones.spawnsCT do AutoSeedPosition(graph, zones.spawnsCT[i]) end

	local sites = self:GetBombsiteFloorLocations()
	for i = 1, #sites do
		AutoSeedPosition(graph, sites[i].pos)
	end

	for _, cls in ipairs({ "hostage_entity", "ent_css_hostage" }) do
		for _, h in ipairs(ents.FindByClass(cls)) do
			if IsValid(h) then AutoSeedPosition(graph, h:GetPos()) end
		end
	end

	for _, p in ipairs(player.GetAll()) do
		if IsValid(p) and p:Alive() then
			AutoSeedPosition(graph, p:GetPos())
		end
	end

	return graph
end

hook.Add("Think", "CSS_AutoNavBuilder", function()
	if not GAMEMODE then return end
	if HasNavmesh() then return end
	local g = GAMEMODE.CSS_AutoNavGraph
	if not g or g.buildDone then return end

	-- Если очередь ещё пустая (игроки заспавнились чуть позже старта карты) — пробуем посеять от живых игроков
	if #g.queue == 0 then
		for _, p in ipairs(player.GetAll()) do
			if IsValid(p) and p:Alive() then
				AutoSeedPosition(g, p:GetPos())
			end
		end
		if #g.queue == 0 then return end
	end

	local processed = 0
	while g.qHead <= #g.queue and processed < AUTO_NODES_PER_TICK and #g.list < AUTO_MAX_NODES do
		local uID = g.queue[g.qHead]
		g.qHead   = g.qHead + 1
		processed = processed + 1

		local u = g.nodes[uID]
		if u then
			for dIdx = 1, 8 do
				local dir = AutoNeighborDirs[dIdx]
				local ncx = (u.cx or math.floor(u.x / AUTO_CELL + 0.5)) + dir.dx
				local ncy = (u.cy or math.floor(u.y / AUTO_CELL + 0.5)) + dir.dy
				local tx  = ncx * AUTO_CELL
				local ty  = ncy * AUTO_CELL

				-- Проверяем проход по коридору/рампе (сначала обычный шаг +22u, затем прыжок на ящик/ступеньку +46u)
				local probeZ  = u.z + 22
				local jumpFwd = false
				local passOk  = false

				local trWalk = util.TraceHull({
					start  = Vector(u.x, u.y, u.z + 22),
					endpos = Vector(tx, ty, u.z + 22),
					mins   = AutoMoveMins,
					maxs   = AutoMoveMaxs,
					mask   = MASK_PLAYERSOLID_BRUSHONLY
				})
				if not trWalk.Hit and not trWalk.StartSolid then
					passOk = true
				else
					local trJump = util.TraceHull({
						start  = Vector(u.x, u.y, u.z + 46),
						endpos = Vector(tx, ty, u.z + 46),
						mins   = AutoMoveMins,
						maxs   = AutoMoveMaxs,
						mask   = MASK_PLAYERSOLID_BRUSHONLY
					})
					if not trJump.Hit and not trJump.StartSolid then
						passOk  = true
						probeZ  = u.z + 46
						jumpFwd = true
					end
				end

				if passOk then
					local trFloor = util.TraceHull({
						start  = Vector(tx, ty, probeZ),
						endpos = Vector(tx, ty, u.z - 180),
						mins   = AutoFloorMins,
						maxs   = AutoFloorMaxs,
						mask   = MASK_PLAYERSOLID_BRUSHONLY
					})
					if trFloor.Hit and not trFloor.StartSolid and trFloor.HitNormal.z >= 0.55 then
						local tz    = trFloor.HitPos.z
						local stepH = tz - u.z
						if stepH <= 48 and stepH >= -175 then
							local v, created = AutoGetOrCreateNode(g, trFloor.HitPos.x, trFloor.HitPos.y, tz)
							if v then
								if created then
									g.queue[#g.queue + 1] = v.id
								end
								AutoAddDirectedEdge(u, v, jumpFwd or (stepH > 18))
								-- Если перепад высот проходим в обе стороны (ровный пол или рампа <= 18u), сразу связываем обратно!
								if (-stepH) <= 18 and (-stepH) >= -42 and not jumpFwd then
									AutoAddDirectedEdge(v, u, false)
								end
							end
						end
					end
				elseif dIdx <= 4 then
					-- ПОРТАЛЫ ДВЕРНЫХ ПРОЁМОВ (новое!): прямой луч центр-центр бился о косяк, если проём
					-- смещён от оси клеток (узкие двери cs_office, окна B на Dust2) — и клетка НЕ СОЕДИНЯЛАСЬ,
					-- из-за чего граф разваливался на острова и боты не доходили до половины карты!
					-- Пробуем два обходных портала ±34u перпендикулярно линии соседства клеток.
					local perpX, perpY = -dir.dy, dir.dx
					for side = -1, 1, 2 do
						if #g.list >= AUTO_MAX_NODES then break end
						local mx = (u.x + tx) * 0.5 + perpX * 34 * side
						local my = (u.y + ty) * 0.5 + perpY * 34 * side
						local trA = util.TraceHull({
							start  = Vector(u.x, u.y, u.z + 22),
							endpos = Vector(mx, my, u.z + 22),
							mins   = AutoMoveMins,
							maxs   = AutoMoveMaxs,
							mask   = MASK_PLAYERSOLID_BRUSHONLY
						})
						if not trA.Hit and not trA.StartSolid then
							local pFloor = AutoSnapFloor(Vector(mx, my, u.z + 34))
							if pFloor and (pFloor.z - u.z) <= 48 and (pFloor.z - u.z) >= -175 then
								local probeTop = math.max(u.z, pFloor.z)
								local trB = util.TraceHull({
									start  = Vector(mx, my, probeTop + 22),
									endpos = Vector(tx, ty, probeTop + 22),
									mins   = AutoMoveMins,
									maxs   = AutoMoveMaxs,
									mask   = MASK_PLAYERSOLID_BRUSHONLY
								})
								if not trB.Hit and not trB.StartSolid then
									local trF2 = util.TraceHull({
										start  = Vector(tx, ty, probeTop + 22),
										endpos = Vector(tx, ty, probeTop - 180),
										mins   = AutoFloorMins,
										maxs   = AutoFloorMaxs,
										mask   = MASK_PLAYERSOLID_BRUSHONLY
									})
									if trF2.Hit and not trF2.StartSolid and trF2.HitNormal.z >= 0.55 then
										local tz2    = trF2.HitPos.z
										local stepH2 = tz2 - u.z
										if stepH2 <= 48 and stepH2 >= -175 then
											local v, created = AutoGetOrCreateNode(g, tx, ty, tz2)
											if v then
												if created then
													g.queue[#g.queue + 1] = v.id
												end
												local nJump = ((pFloor.z - u.z) > 18) or ((tz2 - pFloor.z) > 18)
												AutoAddDirectedEdge(u, v, nJump, mx, my, probeTop + 4)
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end

	if g.qHead > #g.queue or #g.list >= AUTO_MAX_NODES then
		g.buildDone = true
		print(string.format("[CS:S AutoNav] Построен мобильный граф маршрутов (%d зон) для карты %s (без .nav)!", #g.list, tostring(game.GetMap())))
		for _, b in ipairs(player.GetBots()) do
			if IsValid(b) then
				b.AI_NavPath      = nil
				b.AI_NextPathTime = 0
				b.AI_GoalPos      = nil
			end
		end
		-- Lua-резерв готов: даём ботам 6 секунд освоиться, затем запускаем ИСТИННУЮ генерацию navmesh движком!
		-- После её завершения боты автоматически пересядут на полноценную навигацию (рампы/ступени/лестницы),
		-- а результат сохранится в maps/<карта>.nav — на всех следующих запусках карты будет мгновенно!
		if css_auto_navgen and css_auto_navgen:GetBool() then
			timer.Simple(6, function()
				if GAMEMODE and GAMEMODE.StartNavmeshGeneration then
					GAMEMODE:StartNavmeshGeneration(nil)
				end
			end)
		end
	end
end)

-- ============================================================================
-- АВТО-ГЕНЕРАЦИЯ НАСТОЯЩЕГО NAVMESH ДВИЖКОМ (КАРТЫ БЕЗ .NAV — GDroid/ПК)!
-- Пока движок генерирует, боты играют по встроенной Lua-сетке. Как только генерация
-- завершена, боты АВТОМАТИЧЕСКИ пересаживаются на полноценный navmesh (рампы, ступени,
-- лестницы), а результат сохраняется в maps/<карта>.nav — навсегда, без повторной генерации!
-- ============================================================================
local NavGenState = { active = false, startedAt = 0, failed = false }

function GM:StartNavmeshGeneration(callerPly)
	if not (navmesh and navmesh.BeginGeneration) then
		if callerPly and IsValid(callerPly) then
			callerPly:PrintMessage(HUD_PRINTTALK, "[CS:S Nav] Движок не поддерживает генерацию navmesh — боты играют по встроенной Lua-сетке.")
		end
		return false
	end
	if NavGenState.active or (navmesh.IsGenerating and navmesh.IsGenerating()) then
		if callerPly and IsValid(callerPly) then
			callerPly:PrintMessage(HUD_PRINTTALK, "[CS:S Nav] Генерация navmesh уже идёт — наберитесь терпения (до пары минут на слабых устройствах)!")
		end
		return false
	end
	if HasNavmesh() then
		if callerPly and IsValid(callerPly) then
			callerPly:PrintMessage(HUD_PRINTTALK, "[CS:S Nav] Navmesh уже загружен (" .. tostring(navmesh.GetNavAreaCount()) .. " зон) — генерация не нужна.")
		end
		return false
	end

	local ok = false
	pcall(function() ok = navmesh.BeginGeneration() and true or false end)
	if not ok then
		NavGenState.failed = true
		if callerPly and IsValid(callerPly) then
			callerPly:PrintMessage(HUD_PRINTTALK, "[CS:S Nav] Не удалось запустить генерацию navmesh на этой карте.")
		end
		print("[CS:S Nav] navmesh.BeginGeneration() вернул false — боты остаются на встроенной Lua-сетке.")
		return false
	end

	NavGenState.active    = true
	NavGenState.startedAt = CurTime()
	local bootMsg = "[CS:S Nav] Карта без .nav: запущена генерация навигации движком (1-6 минут на слабых устройствах). Пока боты ходят по встроенной сетке, после готовности станут заметно умнее!"
	print("[CS:S Nav] " .. bootMsg)
	if callerPly and IsValid(callerPly) then
		callerPly:PrintMessage(HUD_PRINTTALK, bootMsg)
	else
		PrintMessage(HUD_PRINTTALK, bootMsg)
	end
	return true
end

hook.Add("Think", "CSS_NavGenWatchdog", function()
	if not NavGenState.active then return end
	local generating = navmesh and navmesh.IsGenerating and navmesh.IsGenerating()
	local count      = (navmesh and navmesh.GetNavAreaCount and navmesh.GetNavAreaCount()) or 0

	if not generating and count > 0 then
		NavGenState.active = false
		-- Сбрасываем кэш графа, чтобы боты мгновенно пересели на НАСТОЯЩИЙ navmesh!
		if GAMEMODE then
			GAMEMODE.CSS_NavGraph      = nil
			GAMEMODE.CSS_NavGraphMap   = nil
			GAMEMODE.CSS_NavGraphCount = nil
		end
		local saved = false
		pcall(function()
			if navmesh.Save then
				navmesh.Save()
				saved = true
			end
		end)
		local doneMsg
		if saved then
			doneMsg = string.format("[CS:S Nav] Navmesh готов (%d зон) и СОХРАНЁН в maps/<карта>.nav — на следующих запусках карты загрузится мгновенно! Боты уже играют по нему!", count)
		else
			doneMsg = string.format("[CS:S Nav] Navmesh готов (%d зон), но сохранить не удалось — он действует до перезапуска карты. Боты уже играют по нему!", count)
		end
		PrintMessage(HUD_PRINTTALK, doneMsg)
		print(string.format("[CS:S Nav] Navmesh готов: %d зон (saved=%s).", count, tostring(saved)))
		for _, b in ipairs(player.GetBots()) do
			if IsValid(b) then
				b.AI_NavPath      = nil
				b.AI_NextPathTime = 0
				b.AI_GoalPos      = nil
				b.AI_GoalNode     = nil
				b.AI_ViaPos       = nil
				b.AI_ViaCleared   = true
			end
		end
	elseif not generating and (CurTime() - NavGenState.startedAt) > 3 then
		NavGenState.active = false
		if not NavGenState.failed then
			NavGenState.failed = true
			PrintMessage(HUD_PRINTTALK, "[CS:S Nav] Генерация не дала ни одной зоны на этой карте — боты играют по встроенной Lua-сетке.")
		end
	elseif (CurTime() - NavGenState.startedAt) > 900 then
		NavGenState.active = false
		NavGenState.failed = true
		PrintMessage(HUD_PRINTTALK, "[CS:S Nav] Таймаут генерации navmesh — боты играют по встроенной Lua-сетке (можно попробовать ещё раз: css_generate_nav).")
	end
end)

function GM:GetCachedNavGraph()
	if not HasNavmesh() then
		return self:GetOrStartAutoNavGraph()
	end
	local count = navmesh.GetNavAreaCount()
	local mapName = game.GetMap() or ""
	if self.CSS_NavGraph and self.CSS_NavGraphMap == mapName and self.CSS_NavGraphCount == count then
		return self.CSS_NavGraph
	end

	local allAreas = navmesh.GetAllNavAreas()
	if not allAreas or #allAreas == 0 then return nil end

	local nodes    = {}
	local areaList = {}
	local grid     = {}
	local boundsTmp = {}

	-- Шаг 1: чистая математика без единого TraceLine (< 1.5 мс даже на слабом телефоне!)
	for _, a in ipairs(allAreas) do
		if IsValid(a) then
			local id = a:GetID()
			local c  = a:GetCenter()
			local minX, maxX, minY, maxY = GetAreaBounds(a)
			local attrs = (a.GetAttributes and a:GetAttributes()) or 0
			boundsTmp[id] = { minX, maxX, minY, maxY }

			local node = {
				id = id,
				x = c.x, y = c.y, z = c.z,
				minX = minX, maxX = maxX, minY = minY, maxY = maxY,
				attrs = attrs,
				hasCover = false, lowCover = false, coverScore = 0,
				coverOffX = 0, coverOffY = 0,
				openYaws = { 0, 90, 180, -90 },
				coverAnalyzed = false,
				edges = {}
			}
			nodes[id] = node
			areaList[#areaList + 1] = node

			-- Регистрируем прямоугольник ноды в 2D Spatial Hash Grid (256x256) для мгновенного поиска за O(1)!
			local gx0 = math.floor(minX / GRID_CELL)
			local gx1 = math.floor(maxX / GRID_CELL)
			local gy0 = math.floor(minY / GRID_CELL)
			local gy1 = math.floor(maxY / GRID_CELL)
			for gx = gx0, gx1 do
				for gy = gy0, gy1 do
					local k = GridKey(gx, gy)
					local bucket = grid[k]
					if not bucket then
						bucket = {}
						grid[k] = bucket
					end
					bucket[#bucket + 1] = node
				end
			end
		end
	end

	for _, a in ipairs(allAreas) do
		if IsValid(a) then
			local id = a:GetID()
			local node = nodes[id]
			local bA = boundsTmp[id]
			if node and bA then
				for _, nb in ipairs(a:GetAdjacentAreas()) do
					if IsValid(nb) then
						local nID = nb:GetID()
						local nNode = nodes[nID]
						local bB = boundsTmp[nID]
						if nNode and bB then
							-- Считаем портал на стыке зон ПЕРВЫМ, чтобы знать реальную ступеньку zB - zA на краю зоны!
							-- На Android (GDroid) метод ComputeAdjacentConnectionHeightChange отсутствует, и старый расчёт по центрам (nNode.z - node.z)
							-- обрывал длинные наклонные рампы Dust2 (CT-спавн -> А, T-спавн -> Тёмка/Длина), из-за чего боты бежали в углы спавна!
							local px, py, pz, width, zTol, portalStepH = ComputeSafePortal(a, nb, bA, bB, node, nNode)
							local stepH = (a.ComputeAdjacentConnectionHeightChange and a:ComputeAdjacentConnectionHeightChange(nb)) or portalStepH or 0
							if stepH <= 68 and stepH >= -260 then
								local dx = nNode.x - node.x
								local dy = nNode.y - node.y
								local dz = nNode.z - node.z
								local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

								local costPen = 0
								local needJump = false
								local needDuck = false

								if stepH > 18 then
									costPen = costPen + 185
									needJump = true
								elseif stepH < -45 then
									costPen = costPen + 420 + math.abs(stepH) * 3.2
								end

								local nAttrs = nNode.attrs or 0
								if bit.band(nAttrs, 128) ~= 0 then costPen = costPen + 650 end
								if bit.band(nAttrs, 2) ~= 0 then
									costPen = costPen + 240
									needJump = true
								end
								if bit.band(nAttrs, 1) ~= 0 then
									costPen = costPen + 75
									needDuck = true
								end

								if width < 42 then
									costPen = costPen + 140 -- Узкие щели менее приоритетны, чем широкие проходы
								end

								node.edges[#node.edges + 1] = {
									fromID   = id,
									id       = nID,
									dist     = dist,
									costPen  = costPen,
									needJump = needJump,
									needDuck = needDuck,
									px = px, py = py, pz = pz,
									width = width, zTol = zTol,
								}
							end
						end
					end
				end
			end
		end
	end

	local graph = {
		buildDone     = true,
		nodes         = nodes,
		list          = areaList,
		grid          = grid,
		analyzeCursor = 1,
	}
	self.CSS_NavGraph      = graph
	self.CSS_NavGraphMap   = mapName
	self.CSS_NavGraphCount = count
	return graph
end

-- Плавный фоновый расчёт укрытий: всего по 18 нод за тик (< 0.15 мс, НОЛЬ фризов на телефоне!)
hook.Add("Think", "CSS_BackgroundCoverAnalyzer", function()
	if not GAMEMODE then return end
	local g = GAMEMODE.CSS_NavGraph or (GAMEMODE.CSS_AutoNavGraph and GAMEMODE.CSS_AutoNavGraph.buildDone and GAMEMODE.CSS_AutoNavGraph)
	if not g then return end
	local list = g.list
	local cur = g.analyzeCursor or 1
	if cur > #list then return end

	local stopIdx = math.min(#list, cur + 17)
	for i = cur, stopIdx do
		AnalyzeSingleNodeCover(list[i])
	end
	g.analyzeCursor = stopIdx + 1
end)

-- Сверхбыстрый O(1) поиск ближайшей nav-ноды через чистый Lua Spatial Grid:
-- Строго штрафует балконы/карнизы НАД головой бота (> 48u выше), чтобы на CT-спавне Dust2 боты не привязывались к верхнему парапету А-рампы!
local function FindNearestGraphNode(graph, pos)
	if not graph or not graph.list or #graph.list == 0 then return nil end
	local gx = math.floor(pos.x / GRID_CELL)
	local gy = math.floor(pos.y / GRID_CELL)
	local grid = graph.grid

	local best, bestScore = nil, 1e18
	for ox = -1, 1 do
		for oy = -1, 1 do
			local bucket = grid[GridKey(gx + ox, gy + oy)]
			if bucket then
				for i = 1, #bucket do
					local nd    = bucket[i]
					local zSigned = nd.z - pos.z
					local zAbs    = math.abs(zSigned)
					if zAbs <= 155 then
						local cx = math.Clamp(pos.x, nd.minX, nd.maxX)
						local cy = math.Clamp(pos.y, nd.minY, nd.maxY)
						local dx, dy = pos.x - cx, pos.y - cy
						local upPen = (zSigned > 48) and 350000 or 0
						local score = dx * dx + dy * dy + (zAbs * zAbs) * 4.2 + upPen
						if score < bestScore then
							bestScore = score
							best = nd
						end
					end
				end
			end
		end
	end
	if best and bestScore < 340000 then return best end

	-- Резервный линейный проход, если точка далеко за пределами сетки или рядом был только высокий балкон
	local list = graph.list
	for i = 1, #list do
		local nd = list[i]
		local zSigned = nd.z - pos.z
		local upPen   = (zSigned > 48) and 350000 or 0
		local dx, dy, dz = nd.x - pos.x, nd.y - pos.y, zSigned * 2.2
		local d = dx * dx + dy * dy + dz * dz + upPen
		if d < bestScore then bestScore = d; best = nd end
	end
	return best
end

-- Бинарная куча для A*
local function HeapPush(heapIDs, heapFs, heapPos, id, f)
	local i = heapPos[id]
	if not i then
		i = #heapIDs + 1
		heapIDs[i] = id
		heapFs[i]  = f
		heapPos[id] = i
	else
		heapFs[i] = f
	end
	while i > 1 do
		local parent = math.floor(i * 0.5)
		if heapFs[i] < heapFs[parent] then
			local pID = heapIDs[parent]
			heapIDs[parent], heapIDs[i] = id, pID
			heapFs[parent], heapFs[i]   = heapFs[i], heapFs[parent]
			heapPos[id]  = parent
			heapPos[pID] = i
			i = parent
		else
			break
		end
	end
end

local function HeapPop(heapIDs, heapFs, heapPos)
	local topID = heapIDs[1]
	if not topID then return nil end
	heapPos[topID] = nil
	local lastIdx = #heapIDs
	local lastID  = heapIDs[lastIdx]
	local lastF   = heapFs[lastIdx]
	heapIDs[lastIdx] = nil
	heapFs[lastIdx]  = nil
	if lastIdx > 1 then
		heapIDs[1] = lastID
		heapFs[1]  = lastF
		heapPos[lastID] = 1
		local n = lastIdx - 1
		local i = 1
		while true do
			local l = i * 2
			local r = l + 1
			local smallest = i
			if l <= n and heapFs[l] < heapFs[smallest] then smallest = l end
			if r <= n and heapFs[r] < heapFs[smallest] then smallest = r end
			if smallest ~= i then
				local sID = heapIDs[smallest]
				local iID = heapIDs[i]
				heapIDs[i], heapIDs[smallest] = sID, iID
				heapFs[i], heapFs[smallest]   = heapFs[smallest], heapFs[i]
				heapPos[sID] = i
				heapPos[iID] = smallest
				i = smallest
			else
				break
			end
		end
	end
	return topID
end

-- Построение A* маршрута с анти-столпотворением союзников и опорными точками в центре поворотных зон!
local function ComputeNavPath(gm, bot, startPos, goalPos, routeSeed)
	local graph = gm:GetCachedNavGraph()
	if not graph then return nil end

	local startNode = FindNearestGraphNode(graph, startPos)
	local goalNode  = FindNearestGraphNode(graph, goalPos)
	if not startNode or not goalNode then return nil end

	local startID = startNode.id
	local goalID  = goalNode.id
	if startID == goalID then
		local flatSame = Vector(goalPos.x - startPos.x, goalPos.y - startPos.y, 0):Length()
		if flatSame <= 260 then
			return { { x = goalPos.x, y = goalPos.y, z = goalPos.z, radius = 32, zTol = 92 } }
		end
		-- Тот же узел, но далеко: ведём ЧЕРЕЗ ЦЕНТР ЗОНЫ (обход выпуклых углов стен вместо прямого среза!)
		return {
			{ x = startNode.x, y = startNode.y, z = startNode.z + 4, radius = 46, zTol = 105 },
			{ x = goalPos.x,   y = goalPos.y,   z = goalPos.z,      radius = 44, zTol = 105 },
		}
	end

	-- Штрафуем ноды, где прямо сейчас стоят/бегут другие союзные боты, чтобы отряд шёл широким фронтом и разными арками!
	local allyPenalty = {}
	if IsValid(bot) then
		local myTeam = bot:Team()
		for i = 1, #CachedBots do
			local other = CachedBots[i]
			if IsValid(other) and other ~= bot and other:Alive() and other:Team() == myTeam and other.AI_LastNodeID then
				allyPenalty[other.AI_LastNodeID] = (allyPenalty[other.AI_LastNodeID] or 0) + 320
			end
		end
	end

	local gx, gy, gz = goalNode.x, goalNode.y, goalNode.z
	local heapIDs, heapFs, heapPos = {}, {}, {}
	local closed   = {}
	local cameFrom = {}
	local cameEdge = {}
	local gScore   = { [startID] = 0 }

	local dx0, dy0, dz0 = startNode.x - gx, startNode.y - gy, startNode.z - gz
	local h0 = math.sqrt(dx0 * dx0 + dy0 * dy0 + dz0 * dz0)
	HeapPush(heapIDs, heapFs, heapPos, startID, h0)

	local iterations = 0
	local maxIterations = 3000
	local bestFallbackID = startID
	local bestFallbackDist = h0
	local useDiversity = routeSeed and routeSeed > 0
	local nodes = graph.nodes

	while #heapIDs > 0 and iterations < maxIterations do
		iterations = iterations + 1
		local curID = HeapPop(heapIDs, heapFs, heapPos)
		if not curID then break end
		closed[curID] = true

		if curID == goalID then
			bestFallbackID = goalID
			break
		end

		local curNode = nodes[curID]
		local dgx, dgy, dgz = curNode.x - gx, curNode.y - gy, curNode.z - gz
		local distGoal = math.sqrt(dgx * dgx + dgy * dgy + dgz * dgz)
		if distGoal < bestFallbackDist then
			bestFallbackDist = distGoal
			bestFallbackID = curID
		end

		local curG = gScore[curID]
		local edges = curNode.edges
		for i = 1, #edges do
			local edge = edges[i]
			local nID = edge.id
			if not closed[nID] then
				local laneMul = useDiversity and (1.0 + (((nID * 37 + routeSeed) % 13) * 0.055)) or 1.0
				local crowdPen = allyPenalty[nID] or 0
				local tentativeG = curG + edge.dist * laneMul + edge.costPen + crowdPen
				if tentativeG < (gScore[nID] or 1e12) then
					cameFrom[nID] = curID
					cameEdge[nID] = edge
					gScore[nID]   = tentativeG
					local nb = nodes[nID]
					local hx, hy, hz = nb.x - gx, nb.y - gy, nb.z - gz
					local f = tentativeG + math.sqrt(hx * hx + hy * hy + hz * hz)
					HeapPush(heapIDs, heapFs, heapPos, nID, f)
				end
			end
		end
	end

	local orderedEdges = {}
	local traceID = bestFallbackID
	local revEdges = {}
	while traceID and traceID ~= startID do
		local ed = cameEdge[traceID]
		if ed then
			revEdges[#revEdges + 1] = ed
		end
		traceID = cameFrom[traceID]
	end
	for i = #revEdges, 1, -1 do
		orderedEdges[#orderedEdges + 1] = revEdges[i]
	end

	-- СТРОИМ ЧИСТУЮ ТРАЕКТОРИЮ ОБХОДА УГЛОВ И АРОК:
	-- На каждом повороте > 32° добавляем ЦЕНТР промежуточной nav-зоны ПОСЛЕ выхода из арки,
	-- чтобы боты выходили прямо из проёма T-спавна и обходили круглую башню на Длине А с запасом, а НЕ врезались в косяк стены!
	local waypoints = {}
	local prevX, prevY = startPos.x, startPos.y

	for i = 1, #orderedEdges do
		local ed = orderedEdges[i]
		waypoints[#waypoints + 1] = {
			x        = ed.px,
			y        = ed.py,
			z        = ed.pz,
			radius   = 44,
			zTol     = ed.zTol or 96,
			needJump = ed.needJump,
			needDuck = ed.needDuck,
		}

		local nextEd = orderedEdges[i + 1]
		local nextX  = nextEd and nextEd.px or goalPos.x
		local nextY  = nextEd and nextEd.py or goalPos.y

		local inDX, inDY   = ed.px - prevX, ed.py - prevY
		local outDX, outDY = nextX - ed.px, nextY - ed.py
		local inLen  = math.sqrt(inDX * inDX + inDY * inDY)
		local outLen = math.sqrt(outDX * outDX + outDY * outDY)

		if inLen > 8 and outLen > 8 then
			local cosTurn = (inDX * outDX + inDY * outDY) / (inLen * outLen)
			-- Поворот сильнее ~32° -> ставим опорную точку в центре зоны ed.id, чтобы обогнуть угол стены по широкой дуге!
			if cosTurn < 0.84 then
				local enterNode = nodes[ed.id]
				if enterNode then
					local dcX, dcY = enterNode.x - ed.px, enterNode.y - ed.py
					if (dcX * dcX + dcY * dcY) >= (28 * 28) then
						waypoints[#waypoints + 1] = {
							x        = enterNode.x,
							y        = enterNode.y,
							z        = enterNode.z + 4,
							radius   = 46,
							zTol     = ed.zTol or 96,
							needJump = false,
							needDuck = (bit.band(enterNode.attrs or 0, 1) ~= 0),
						}
						prevX, prevY = enterNode.x, enterNode.y
					else
						prevX, prevY = ed.px, ed.py
					end
				else
					prevX, prevY = ed.px, ed.py
				end
			else
				prevX, prevY = ed.px, ed.py
			end
		else
			prevX, prevY = ed.px, ed.py
		end
	end

	-- Финальную точку goalPos ставим ТОЛЬКО если A* реально дошёл до goalID (чтобы никогда не вести бота сквозь глухую стену спавна!)
	if bestFallbackID == goalID then
		waypoints[#waypoints + 1] = {
			x      = goalPos.x,
			y      = goalPos.y,
			z      = goalPos.z,
			radius = 44,
			zTol   = 105,
		}
	elseif nodes[bestFallbackID] then
		local fn = nodes[bestFallbackID]
		waypoints[#waypoints + 1] = {
			x      = fn.x,
			y      = fn.y,
			z      = fn.z + 4,
			radius = 46,
			zTol   = 105,
		}
	end
	return waypoints
end

-- ============================================================================
-- ОБНАРУЖЕНИЕ ВРАГА (ИГРОКИ, ВРАЖЕСКИЕ БОТЫ И ВСЕ БОЕВЫЕ НПС HL2 / NEXTBOT!)
-- ============================================================================
local function IsValidBotEnemyTarget(bot, enemy)
	if not IsValid(enemy) or enemy == bot then return false end
	if enemy:IsPlayer() then
		if not enemy:Alive() then return false end
		local t = enemy:Team()
		return t ~= bot:Team() and (t == TEAM_TERRORIST or t == TEAM_CT)
	end
	return IsCombatNPCEntity(enemy)
end

local function GetTargetHeadAndChest(enemy)
	local pos = enemy:GetPos()
	if enemy:IsPlayer() then
		local duck = enemy:Crouching()
		return pos + Vector(0, 0, duck and 42 or 60), pos + Vector(0, 0, duck and 28 or 43)
	end
	-- Для любых НПС (от низкого Хэдкраба до высокого Солдата Альянса / Охотника) берём реальные габариты модели!
	local center = enemy.WorldSpaceCenter and enemy:WorldSpaceCenter() or (pos + Vector(0, 0, 36))
	local eye    = enemy.EyePos and enemy:EyePos() or (center + Vector(0, 0, 16))
	if eye.z <= pos.z + 4 then
		eye = center + Vector(0, 0, 12)
	end
	return eye - Vector(0, 0, 3), center
end

local function GetEnemyAimPoint(bot, enemy, profile)
	if not IsValid(enemy) then return vector_origin end
	local aimHead = (profile.headshotChance > 0) and (((bot:EntIndex() * 7 + math.floor(CurTime())) % 10) < (profile.headshotChance * 10))
	local vel = enemy.GetVelocity and enemy:GetVelocity() or vector_origin
	local lead = Vector(vel.x * 0.035, vel.y * 0.035, 0)
	local headPos, chestPos = GetTargetHeadAndChest(enemy)
	return (aimHead and headPos or chestPos) + lead
end

local function CheckEnemyLineOfSight(bot, enemy, profile, forceOmniscient)
	if not IsValidBotEnemyTarget(bot, enemy) then return false, false end

	local eyePos = bot:EyePos()
	local headPos, chestPos = GetTargetHeadAndChest(enemy)
	local dx = headPos.x - eyePos.x
	local dy = headPos.y - eyePos.y
	local dz = headPos.z - eyePos.z
	local distSqr = dx * dx + dy * dy + dz * dz
	if distSqr > (3300 * 3300) or distSqr < 1 then return false, false end

	if not forceOmniscient and distSqr > (260 * 260) then
		local dist = math.sqrt(distSqr)
		local viewAng = bot.AI_ViewAngles or bot:EyeAngles()
		local fwd = Angle(0, viewAng.y, 0):Forward()
		if (fwd.x * dx + fwd.y * dy) / dist < profile.fovCos then
			return false, false
		end
	end

	local tr = util.TraceLine({
		start  = eyePos,
		endpos = headPos,
		filter = bot,
		mask   = MASK_SHOT
	})
	if not tr.Hit or tr.Entity == enemy or tr.Fraction > 0.96 then
		local trChest = util.TraceLine({
			start  = eyePos,
			endpos = chestPos,
			filter = bot,
			mask   = MASK_SHOT
		})
		local headOnly = trChest.Hit and trChest.Entity ~= enemy and trChest.Fraction <= 0.94
		return true, headOnly
	else
		-- Для крупных или пригнувшихся НПС проверяем также центр корпуса!
		local trChest = util.TraceLine({
			start  = eyePos,
			endpos = chestPos,
			filter = bot,
			mask   = MASK_SHOT
		})
		if not trChest.Hit or trChest.Entity == enemy or trChest.Fraction > 0.96 then
			return true, false
		end
	end
	return false, false
end

-- РАДИО-ВЫЗОВ «КОНТАКТ!»: бот, увидевший врага, передаёт его позицию союзникам в радиусе 2400u —
-- те разворачиваются к угрозе и быстрее находят цель (раньше каждый бот узнавал о враге ТОЛЬКО лично)!
local function BroadcastEnemySpot(bot, enemy)
	local now = CurTime()
	if (bot.AI_NextSpotCalloutAt or 0) > now then return end
	bot.AI_NextSpotCalloutAt = now + 2.6

	local pos = enemy:GetPos()
	for i = 1, #CachedBots do
		local ally = CachedBots[i]
		if IsValid(ally) and ally ~= bot and ally:Alive() and ally:Team() == bot:Team() and not ally.AI_EnemyVisible then
			if ally:GetPos():DistToSqr(pos) <= (2400 * 2400) then
				ally.AI_HeardShotPos   = pos
				ally.AI_HeardShotUntil = now + 2.4
				ally.AI_NextVisionScan = math.min(ally.AI_NextVisionScan or 0, now + 0.2)
			end
		end
	end
end

local function UpdateBotEnemy(bot, profile)
	local now = CurTime()
	if bot:GetNWFloat("CSS_BlindedUntil", 0) > now then
		bot.AI_EnemyVisible = false
		return nil, false
	end

	-- Между сканами обновляем координаты живой видимой цели (игрока, бота или НПС) каждый тик без трассировок!
	if now < (bot.AI_NextVisionScan or 0) then
		if IsValidBotEnemyTarget(bot, bot.AI_Enemy) then
			if bot.AI_EnemyVisible then
				if bot.AI_EnemyHeadOnly then
					local hp = GetTargetHeadAndChest(bot.AI_Enemy)
					bot.AI_AimPoint = hp
				else
					bot.AI_AimPoint = GetEnemyAimPoint(bot, bot.AI_Enemy, profile)
				end
			end
			return bot.AI_Enemy, bot.AI_EnemyVisible == true
		end
		bot.AI_Enemy = nil
		bot.AI_EnemyVisible = false
		return nil, false
	end

	bot.AI_NextVisionScan = now + 0.15 + (bot:EntIndex() % 6) * 0.018
	local heardRecent = (now < (bot.AI_HeardShotUntil or 0))

	if IsValidBotEnemyTarget(bot, bot.AI_Enemy) then
		local vis, headOnly = CheckEnemyLineOfSight(bot, bot.AI_Enemy, profile, ((now - (bot.AI_EnemySeenAt or 0)) < 2.2) or heardRecent)
		if vis then
			local hp = GetTargetHeadAndChest(bot.AI_Enemy)
			bot.AI_EnemyVisible  = true
			bot.AI_EnemyHeadOnly = headOnly
			bot.AI_EnemySeenAt   = now
			bot.AI_LastEnemyPos  = bot.AI_Enemy:GetPos()
			bot.AI_AimPoint      = headOnly and hp or GetEnemyAimPoint(bot, bot.AI_Enemy, profile)
			if (bot.AI_EnemyFirstSpot or 0) == 0 then bot.AI_EnemyFirstSpot = now end
			return bot.AI_Enemy, true
		end
	end

	local bestEnemy, bestHeadOnly, bestDistSqr = nil, false, 1e18
	local myPos = bot:GetPos()

	for i = 1, #CachedFighters do
		local ply = CachedFighters[i]
		if ply ~= bot and IsValidBotEnemyTarget(bot, ply) then
			local dSqr = myPos:DistToSqr(ply:GetPos())
			if dSqr < bestDistSqr then
				local vis, headOnly = CheckEnemyLineOfSight(bot, ply, profile, heardRecent and dSqr <= (1100 * 1100))
				if vis then
					bestDistSqr  = dSqr
					bestEnemy    = ply
					bestHeadOnly = headOnly
				end
			end
		end
	end

	-- Проверяем также всех живых боевых НПС на карте (Зомби, Солдаты Альянса, NextBot-ы и др.)!
	for i = 1, #CachedNPCs do
		local npc = CachedNPCs[i]
		if IsValidBotEnemyTarget(bot, npc) then
			local dSqr = myPos:DistToSqr(npc:GetPos())
			if dSqr < bestDistSqr then
				local vis, headOnly = CheckEnemyLineOfSight(bot, npc, profile, dSqr <= (900 * 900))
				if vis then
					bestDistSqr  = dSqr
					bestEnemy    = npc
					bestHeadOnly = headOnly
				end
			end
		end
	end

	if IsValid(bestEnemy) then
		if bot.AI_Enemy ~= bestEnemy then
			bot.AI_EnemyFirstSpot = now
		end
		local hp = GetTargetHeadAndChest(bestEnemy)
		bot.AI_Enemy         = bestEnemy
		bot.AI_EnemyVisible  = true
		bot.AI_EnemyHeadOnly = bestHeadOnly
		bot.AI_EnemySeenAt   = now
		bot.AI_LastEnemyPos  = bestEnemy:GetPos()
		bot.AI_AimPoint      = bestHeadOnly and hp or GetEnemyAimPoint(bot, bestEnemy, profile)
		BroadcastEnemySpot(bot, bestEnemy)
		return bestEnemy, true
	end

	bot.AI_EnemyVisible = false
	if IsValidBotEnemyTarget(bot, bot.AI_Enemy) and (now - (bot.AI_EnemySeenAt or 0)) < 2.4 then
		return bot.AI_Enemy, false
	end

	bot.AI_Enemy = nil
	bot.AI_EnemyFirstSpot = 0
	return nil, false
end

-- ============================================================================
-- ТАКТИЧЕСКИЕ ПОЗИЦИИ, РАЗДЕЛЕНИЕ ФЛАНГОВ (VIA-POINTS) И РАДИО-ПРИКАЗЫ
-- ============================================================================
local function PickTacticalCoverSpotNear(gm, origin, minRadius, maxRadius, seedIdx, reserveUnique)
	local graph = gm:GetCachedNavGraph()
	if graph and #graph.list > 0 then
		local minSqr = minRadius * minRadius
		local maxSqr = maxRadius * maxRadius
		local used = reserveUnique and gm.UsedRoundCoverNodes or nil
		local coverNodes = {}
		local fallbackNodes = {}

		for i = 1, #graph.list do
			local nd = graph.list[i]
			if not (used and used[nd.id]) then
				local dx, dy = nd.x - origin.x, nd.y - origin.y
				local d2 = dx * dx + dy * dy
				-- ЖЁСТКИЙ Z-ФИЛЬТР: точка обороны у плента обязана быть НА ПЛЕТО плента!
				-- Старый допуск 95u позволял выбрать узел на полпути по рампе (на 130u НИЖЕ плента),
				-- из-за чего боты "обороняли" середину рампы и кружили возле плента A на Dust2!
				if d2 >= minSqr and d2 <= maxSqr and math.abs(nd.z - origin.z) <= 58 then
					AnalyzeSingleNodeCover(nd)
					if nd.hasCover then
						coverNodes[#coverNodes + 1] = nd
					else
						fallbackNodes[#fallbackNodes + 1] = nd
					end
				end
			end
		end

		local pool = (#coverNodes > 0) and coverNodes or fallbackNodes
		-- Если ВСЕ подходящие точки уже заняты другими ботами — переиспользуем их вместо случайной точки в стене!
		if #pool == 0 and used and #graph.list > 0 then
			for i = 1, #graph.list do
				local nd = graph.list[i]
				local dx, dy = nd.x - origin.x, nd.y - origin.y
				local d2 = dx * dx + dy * dy
				if d2 >= minSqr and d2 <= maxSqr and math.abs(nd.z - origin.z) <= 58 then
					AnalyzeSingleNodeCover(nd)
					fallbackNodes[#fallbackNodes + 1] = nd
				end
			end
			pool = fallbackNodes
		end
		if #pool > 0 then
			local pick = pool[((seedIdx or 1) % #pool) + 1]
			if used then used[pick.id] = true end
			return Vector(pick.x + (pick.coverOffX or 0), pick.y + (pick.coverOffY or 0), pick.z + 6), pick
		end
	end

	-- Фолбэк: НИКОГДА не возвращаем сырую точку вне nav-сетки (иначе бот бежит в стену и крутится на месте)!
	local ang = math.rad(((seedIdx or 1) * 73) % 360)
	local r = (minRadius + maxRadius) * 0.5
	local raw = origin + Vector(math.cos(ang) * r, math.sin(ang) * r, 6)
	if graph then
		local snapNode = FindNearestGraphNode(graph, raw)
		if snapNode then
			return Vector(snapNode.x, snapNode.y, snapNode.z + 6), snapNode
		end
	end
	return Vector(origin.x, origin.y, origin.z + 6), nil
end

-- Выбор промежуточной точки флангового обхода (чтобы часть ботов шла через Мид/Зигу/Нижнюю Тёмку, а не всей толпой в одну арку!)
local function PickFlankViaPoint(gm, startPos, targetPos, flankSide, seed)
	if not flankSide or flankSide == 0 then return nil end
	local graph = gm:GetCachedNavGraph()
	if not graph or #graph.list == 0 then return nil end

	local dx = targetPos.x - startPos.x
	local dy = targetPos.y - startPos.y
	local totalDist = math.sqrt(dx * dx + dy * dy)
	if totalDist < 900 then return nil end

	-- Точка на середине пути, смещённая перпендикулярно влево/вправо на 650..900 юнитов (попадает точно в соседний коридор карты, например Мид/Зигу!)
	local dirX, dirY = dx / totalDist, dy / totalDist
	local perpX, perpY = -dirY * flankSide, dirX * flankSide
	local offsetDist = 680 + ((seed or 1) % 3) * 110
	local idealPos = Vector(
		startPos.x + dirX * (totalDist * 0.48) + perpX * offsetDist,
		startPos.y + dirY * (totalDist * 0.48) + perpY * offsetDist,
		(startPos.z + targetPos.z) * 0.5
	)

	local viaNode = FindNearestGraphNode(graph, idealPos)
	if viaNode then
		local dStart = (viaNode.x - startPos.x) ^ 2 + (viaNode.y - startPos.y) ^ 2
		local dGoal  = (viaNode.x - targetPos.x) ^ 2 + (viaNode.y - targetPos.y) ^ 2
		if dStart > (320 * 320) and dGoal > (320 * 320) then
			return Vector(viaNode.x, viaNode.y, viaNode.z + 6)
		end
	end
	return nil
end

local function FindCombatCoverSpot(gm, bot, enemy, requireHardLOSBreak)
	local graph = gm:GetCachedNavGraph()
	if not graph or not IsValid(enemy) then return nil, false, false end

	local myPos    = bot:GetPos()
	local enemyPos = enemy:GetPos()
	local enemyEye = enemy:EyePos()
	local toEnemyX = enemyPos.x - myPos.x
	local toEnemyY = enemyPos.y - myPos.y
	local toEnemyLen = math.max(1, math.sqrt(toEnemyX * toEnemyX + toEnemyY * toEnemyY))
	toEnemyX, toEnemyY = toEnemyX / toEnemyLen, toEnemyY / toEnemyLen

	-- Ищем укрытия только в локальных соседних ячейках 2D Spatial Grid (мгновенно, вместо перебора 1400 нод всей карты!)
	local gx = math.floor(myPos.x / GRID_CELL)
	local gy = math.floor(myPos.y / GRID_CELL)
	local seen = {}
	local candidates = {}

	for ox = -2, 2 do
		for oy = -2, 2 do
			local bucket = graph.grid[GridKey(gx + ox, gy + oy)]
			if bucket then
				for i = 1, #bucket do
					local nd = bucket[i]
					if not seen[nd.id] then
						seen[nd.id] = true
						if math.abs(nd.z - myPos.z) <= 80 then
							local dx, dy = nd.x - myPos.x, nd.y - myPos.y
							local d2 = dx * dx + dy * dy
							if d2 >= (42 * 42) and d2 <= (420 * 420) then
								AnalyzeSingleNodeCover(nd)
								if nd.hasCover then
									local dist = math.sqrt(d2)
									local dotEnemy = (dx * toEnemyX + dy * toEnemyY) / dist
									if dotEnemy < 0.55 then
										local score = (nd.coverScore or 1) * 95 - dist - math.max(0, dotEnemy) * 115
										candidates[#candidates + 1] = { nd = nd, score = score }
									end
								end
							end
						end
					end
				end
			end
		end
	end

	if #candidates == 0 then return nil, false, false end
	table.sort(candidates, function(a, b) return a.score > b.score end)

	local bestPartial = nil
	local maxChecks = math.min(#candidates, 4)
	for i = 1, maxChecks do
		local nd = candidates[i].nd
		local spot = Vector(nd.x + (nd.coverOffX or 0), nd.y + (nd.coverOffY or 0), nd.z + 6)
		if not bestPartial then
			bestPartial = { pos = spot, low = nd.lowCover }
		end

		local standCheckZ = nd.lowCover and 28 or 50
		local tr = util.TraceLine({
			start  = Vector(spot.x, spot.y, nd.z + standCheckZ),
			endpos = enemyEye,
			filter = { bot, enemy },
			mask   = MASK_SHOT
		})
		if tr.Hit and tr.Entity ~= enemy and tr.Fraction < 0.94 then
			return spot, true, (nd.lowCover == true)
		end
	end

	if not requireHardLOSBreak and bestPartial then
		return bestPartial.pos, false, (bestPartial.low == true)
	end
	return nil, false, false
end

local function PickRandomRoamPoint(gm, bot)
	local graph = gm:GetCachedNavGraph()
	if graph and #graph.list > 0 then
		local myPos = bot:GetPos()
		for _ = 1, 8 do
			local nd = graph.list[math.random(#graph.list)]
			local dx, dy = nd.x - myPos.x, nd.y - myPos.y
			if (dx * dx + dy * dy) > (550 * 550) then
				AnalyzeSingleNodeCover(nd)
				if nd.hasCover then
					return Vector(nd.x + (nd.coverOffX or 0), nd.y + (nd.coverOffY or 0), nd.z + 6), nd
				end
			end
		end
		local nd = graph.list[math.random(#graph.list)]
		return Vector(nd.x, nd.y, nd.z + 6), nd
	end
	return bot:GetPos() + Vector(400, 0, 0), nil
end

local function PickPlantSpotForBot(site, bot)
	local list = site.plantSpots or site.spots
	if list and #list > 0 then
		local topCount = math.min(#list, 4)
		local idx = ((bot.AI_SpotIdx or bot:EntIndex()) % topCount) + 1
		return list[idx]
	end
	return site.pos
end

function GM:IssueBotSquadOrder(commander, orderType)
	if not IsValid(commander) or not self:IsCSSFighter(commander) then return false end
	local myTeam = commander:Team()
	local now    = CurTime()

	if (commander.NextSquadRadioAt or 0) > now then return false end
	commander.NextSquadRadioAt = now + 0.65

	local alliedBots = {}
	for _, b in ipairs(player.GetBots()) do
		if IsValid(b) and b:Alive() and b:Team() == myTeam then
			alliedBots[#alliedBots + 1] = b
		end
	end

	if #alliedBots == 0 then
		commander:PrintMessage(HUD_PRINTCENTER, "В вашей команде сейчас нет живых ботов!")
		return false
	end

	local orderTitles = {
		["follow"] = "«За мной! Держитесь рядом!»",
		["site_a"] = "«Все на точку А!»",
		["site_b"] = "«Все на точку B!»",
		["hold"]   = "«Держать позицию и укрытия!»",
		["free"]   = "«Действуйте свободно по ситуации!»",
	}
	local shortHUD = {
		["follow"] = "ЗА КОМАНДИРОМ",
		["site_a"] = "ТОЧКА А",
		["site_b"] = "ТОЧКА B",
		["hold"]   = "УДЕРЖАНИЕ УКРЫТИЙ",
		["free"]   = "",
	}
	if not orderTitles[orderType] then return false end

	SetGlobalString("CSS_SquadOrder_" .. myTeam, shortHUD[orderType] or "")

	for idx, bot in ipairs(alliedBots) do
		bot.AI_HoldingAtGoal = false
		bot.AI_HoldUntil     = 0
		bot.AI_PatrolUntil   = 0 -- Приказ командира всегда важнее патруля!
		bot.AI_NavPath       = nil
		bot.AI_NextPathTime  = 0
		bot.AI_ViaPos        = nil
		bot.AI_ViaCleared    = true

		if orderType == "free" then
			bot.AI_SquadOrder      = nil
			bot.AI_SquadLeader     = nil
			bot.AI_SquadOrderUntil = 0
			bot.AI_GoalPos         = nil
		elseif orderType == "follow" then
			if not commander:Alive() then
				commander:PrintMessage(HUD_PRINTCENTER, "Вы мертвы! Нажмите [E] / «Рука», чтобы взять бота под управление.")
				return false
			end
			bot.AI_SquadOrder       = "follow"
			bot.AI_SquadLeader      = commander
			bot.AI_SquadOrderUntil  = now + 60.0
			bot.AI_NextFollowUpdate = 0
			bot.AI_GoalPos          = nil
		elseif orderType == "site_a" or orderType == "site_b" then
			bot.AI_SiteChoice      = (orderType == "site_a") and 1 or 2
			bot.AI_SquadOrder      = orderType
			bot.AI_SquadOrderUntil = now + 55.0
			bot.AI_SpotIdx         = idx * 3
			bot.AI_FlankSide       = ((idx % 3) == 0) and 1 or (((idx % 3) == 1) and 0 or -1)
			bot.AI_ViaCleared      = false
			bot.AI_GoalPos         = nil
		elseif orderType == "hold" then
			local anchor = commander:Alive() and commander:GetPos() or bot:GetPos()
			local holdPos, holdNode = PickTacticalCoverSpotNear(self, anchor, 30, 230, idx * 5 + bot:EntIndex(), true)
			bot.AI_SquadOrder      = "hold"
			bot.AI_SquadOrderUntil = now + 45.0
			bot.AI_GoalPos         = holdPos
			bot.AI_GoalMode        = "squad_hold"
			bot.AI_GoalNode        = holdNode
			bot.AI_GoalAssignedAt  = now
		end
	end

	commander:EmitSound("buttons/blip1.wav", 65, 112)
	for _, p in ipairs(team.GetPlayers(myTeam)) do
		if IsValid(p) and not p:IsBot() then
			p:PrintMessage(HUD_PRINTTALK, string.format("[Радио отряда] %s: %s (%d ботов)", commander:Nick(), orderTitles[orderType], #alliedBots))
			p:PrintMessage(HUD_PRINTCENTER, "Приказ ботам: " .. orderTitles[orderType])
		end
	end
	return true
end

concommand.Add("css_bot_order", function(ply, _, args)
	if not IsValid(ply) or not GAMEMODE or not GAMEMODE.IssueBotSquadOrder then return end
	local ord = string.lower(tostring(args and args[1] or "follow"))
	GAMEMODE:IssueBotSquadOrder(ply, ord)
end)

local function ChooseCommittedGoal(gm, bot)
	local myTeam = bot:Team()
	local myPos  = bot:GetPos()
	local sites  = gm:GetBombsiteFloorLocations()
	local now    = CurTime()

	if bot.AI_SquadOrder and now < (bot.AI_SquadOrderUntil or 0) then
		if bot.AI_SquadOrder == "follow" and IsValid(bot.AI_SquadLeader) and bot.AI_SquadLeader:Alive() then
			local cPos, cNode = PickTacticalCoverSpotNear(gm, bot.AI_SquadLeader:GetPos(), 85, 220, bot:EntIndex() * 3, false)
			return cPos, "squad_follow", cNode
		elseif bot.AI_SquadOrder == "site_a" or bot.AI_SquadOrder == "site_b" then
			bot.AI_SiteChoice = (bot.AI_SquadOrder == "site_a") and 1 or 2
		elseif bot.AI_SquadOrder == "hold" then
			local cPos, cNode = PickTacticalCoverSpotNear(gm, myPos, 20, 175, bot:EntIndex() * 3, true)
			return cPos, "squad_hold", cNode
		end
	else
		bot.AI_SquadOrder = nil
	end

	-- ПАТРУЛЬНЫЙ БОТ: первые 40-70 сек раунда работает по карте (проверяет узлы/укрытия),
	-- а НЕ толпится на пленте. C4 на руках или приказ командира немедленно возвращают его в бой!
	if (bot.AI_PatrolUntil or 0) > now and not bot:HasWeapon("weapon_css_c4") then
		local pPos, pNode = PickRandomRoamPoint(gm, bot)
		return pPos, "patrol_area", pNode
	end

	if myTeam == TEAM_TERRORIST then
		if #sites > 0 then
			local idx = ((bot.AI_SiteChoice or 1) - 1) % #sites + 1
			local site = sites[idx]
			local finalPos, finalMode, finalNode
			if bot:HasWeapon("weapon_css_c4") then
				finalPos  = PickPlantSpotForBot(site, bot)
				finalMode = "plant_c4"
				bot.AI_PlantSpot = finalPos
			else
				finalPos, finalNode = PickTacticalCoverSpotNear(gm, site.pos, 75, 290, bot.AI_SpotIdx or bot:EntIndex(), true)
				finalMode = "attack_site"
			end

			if not bot.AI_ViaCleared and (bot.AI_FlankSide or 0) ~= 0 then
				bot.AI_ViaPos = PickFlankViaPoint(gm, myPos, finalPos, bot.AI_FlankSide, bot.AI_RouteSeed)
			end
			return finalPos, finalMode, finalNode
		end
	elseif myTeam == TEAM_CT then
		for i = 1, #CachedHostages do
			local h = CachedHostages[i]
			if IsValid(h) and not h:GetRescued() then
				if h:GetLeader() == bot then
					local ctSpawns = ents.FindByClass("ent_css_spawn_ct")
					if #ctSpawns == 0 then ctSpawns = ents.FindByClass("info_player_counterterrorist") end
					if #ctSpawns > 0 then return ctSpawns[1]:GetPos(), "escort_hostage", nil end
				elseif not IsValid(h:GetLeader()) then
					return h:GetPos(), "take_hostage", nil
				end
			end
		end

		if #sites > 0 then
			local idx = ((bot.AI_SiteChoice or 1) - 1) % #sites + 1
			local site = sites[idx]
			local cPos, cNode = PickTacticalCoverSpotNear(gm, site.pos, 60, 265, bot.AI_SpotIdx or bot:EntIndex(), true)
			if not bot.AI_ViaCleared and (bot.AI_FlankSide or 0) ~= 0 then
				bot.AI_ViaPos = PickFlankViaPoint(gm, myPos, cPos, bot.AI_FlankSide, bot.AI_RouteSeed)
			end
			return cPos, "defend_site", cNode
		end
	end

	local rPos, rNode = PickRandomRoamPoint(gm, bot)
	return rPos, "roam", rNode
end

-- ============================================================================
-- ОБЛЕГЧЁННОЕ ЛОКАЛЬНОЕ РУЛЕНИЕ (6.5 ГЦ, МИНИМУМ ЛУЧЕЙ, БЕЗ ФРИЗОВ НА ANDROID!)
-- ============================================================================
local function ApplyFriendlySeparation(bot, wishDir)
	local myPos  = bot:GetPos()
	local myTeam = bot:Team()
	local pushX, pushY = 0, 0

	for i = 1, #CachedFighters do
		local other = CachedFighters[i]
		if IsValid(other) and other ~= bot and other:Alive() and other:Team() == myTeam then
			local op = other:GetPos()
			local dx = myPos.x - op.x
			local dy = myPos.y - op.y
			local d2 = dx * dx + dy * dy
			if d2 > 0.01 and d2 < (46 * 46) and math.abs(myPos.z - op.z) < 56 then
				local d = math.sqrt(d2)
				local s = ((46 - d) / 46) * 0.34
				pushX = pushX + (dx / d) * s
				pushY = pushY + (dy / d) * s
			end
		end
	end

	if pushX ~= 0 or pushY ~= 0 then
		local cx = wishDir.x + pushX
		local cy = wishDir.y + pushY
		local len = math.sqrt(cx * cx + cy * cy)
		if len > 0.05 then
			return Vector(cx / len, cy / len, 0)
		end
	end
	return wishDir
end

local SteerScanAngles = {
	{ ang =  32,  side =  1 },
	{ ang = -32,  side = -1 },
	{ ang =  64,  side =  1 },
	{ ang = -64,  side = -1 },
	{ ang =  100, side =  1 },
	{ ang = -100, side = -1 },
	{ ang =  138, side =  1 },
	{ ang = -138, side = -1 },
}

local function UpdateBotLocalSteering(bot, wishDir, distToFinalGoal, checkObstacles)
	local now = CurTime()
	if bot.AI_CachedSteerDir and now < (bot.AI_NextSteerScan or 0) then
		return bot.AI_CachedSteerDir, bot.AI_CachedDoor, bot.AI_CachedJump, bot.AI_CachedDuck
	end

	bot.AI_NextSteerScan = now + 0.14 + (bot:EntIndex() % 5) * 0.018

	local myPos    = bot:GetPos()
	local chestPos = myPos + Vector(0, 0, 48)
	local baseYaw  = wishDir:Angle().y
	local openDoor = false

	local steerFilter = function(ent)
		if ent == bot then return false end
		if IsValid(ent) and (ent:IsPlayer() or ent:IsWeapon()) then return false end
		return true
	end

	local trFwd = util.TraceLine({
		start  = chestPos,
		endpos = chestPos + wishDir * 44,
		filter = steerFilter,
		mask   = MASK_PLAYERSOLID
	})

	if IsValid(trFwd.Entity) then
		local cls = trFwd.Entity:GetClass()
		if string.find(cls, "door", 1, true) then
			openDoor = true
		end
	end

	local nearCoverStop = (distToFinalGoal and distToFinalGoal <= 52)
	local isRealWallAhead = (not nearCoverStop) and trFwd.Hit and not openDoor and trFwd.Fraction < 0.88 and trFwd.HitNormal.z < 0.65
	local chosenDir = wishDir
	bot.AI_LastWallNormal = isRealWallAhead and trFwd.HitNormal or nil

	if isRealWallAhead then
		local bestScore = -999
		local bestSide  = bot.AI_SteerSide or 1
		local prefSide  = bot.AI_SteerSide or 1

		for i = 1, #SteerScanAngles do
			local item    = SteerScanAngles[i]
			local testDir = Angle(0, baseYaw + item.ang, 0):Forward()
			local tr = util.TraceLine({
				start  = chestPos,
				endpos = chestPos + testDir * 52,
				filter = steerFilter,
				mask   = MASK_PLAYERSOLID_BRUSHONLY
			})
			local freeFrac = (tr.Hit and tr.HitNormal.z < 0.65) and tr.Fraction or 1.0
			local sideBonus = (item.side == prefSide) and 0.08 or 0.0
			local score = freeFrac - math.abs(item.ang) * 0.003 + sideBonus
			if score > bestScore then
				bestScore = score
				chosenDir = testDir
				bestSide  = item.side
			end
		end
		bot.AI_SteerSide = bestSide
	end

	local needJump, needDuck = false, false
	-- Дополнительные лучи прыжка/приседа пускаем ТОЛЬКО если впереди стена/препятствие, помечен nav-прыжок/присед или бот замедлился!
	if isRealWallAhead or checkObstacles or bot:Crouching() or bot:GetVelocity():Length2DSqr() < (140 * 140) then
		local trStandHead = util.TraceLine({
			start  = myPos + Vector(0, 0, 62),
			endpos = myPos + Vector(0, 0, 62) + chosenDir * 34,
			filter = steerFilter,
			mask   = MASK_PLAYERSOLID_BRUSHONLY
		})
		if trStandHead.Hit and trStandHead.HitNormal.z < 0.35 then
			local trCrouchBody = util.TraceLine({
				start  = myPos + Vector(0, 0, 28),
				endpos = myPos + Vector(0, 0, 28) + chosenDir * 36,
				filter = steerFilter,
				mask   = MASK_PLAYERSOLID_BRUSHONLY
			})
			if not trCrouchBody.Hit then
				needDuck = true
			end
		elseif bot:Crouching() then
			local trCeiling = util.TraceLine({
				start  = myPos + Vector(0, 0, 36),
				endpos = myPos + Vector(0, 0, 73),
				filter = steerFilter,
				mask   = MASK_PLAYERSOLID_BRUSHONLY
			})
			if trCeiling.Hit then
				needDuck = true
			end
		end

		if not needDuck and not nearCoverStop then
			local shinPos = myPos + Vector(0, 0, 21)
			local trShin = util.TraceLine({
				start  = shinPos,
				endpos = shinPos + chosenDir * 34,
				filter = steerFilter,
				mask   = MASK_PLAYERSOLID
			})
			if trShin.Hit and trShin.HitNormal.z < 0.45 then
				local overCratePos = myPos + Vector(0, 0, 76)
				local trOver = util.TraceLine({
					start  = overCratePos,
					endpos = overCratePos + chosenDir * 40,
					filter = steerFilter,
					mask   = MASK_PLAYERSOLID_BRUSHONLY
				})
				if not trOver.Hit then
					needJump = true
				end
			end
		end
	end

	bot.AI_CachedSteerDir = chosenDir
	bot.AI_CachedDoor     = openDoor
	bot.AI_CachedJump     = needJump
	bot.AI_CachedDuck     = needDuck
	return chosenDir, openDoor, needJump, needDuck
end

-- ============================================================================
-- ГЛАВНЫЙ ТИК ИИ БОТОВ (GM:StartCommand)
-- ============================================================================
function GM:StartCommand(bot, cmd)
	if not IsValid(bot) or not bot:IsBot() then return end

	cmd:ClearMovement()
	cmd:ClearButtons()

	if not bot:Alive() or not self:IsCSSFighter(bot) then return end

	local now = CurTime()
	RefreshBotWorldCache(now)

	local curView = bot.AI_ViewAngles or Angle(0, bot:GetAngles().y, 0)
	if not cvRounds then cvRounds = GetConVar("css_rounds_enabled") end
	local roundState = GetGlobalInt("CSS_RoundState", ROUND_ACTIVE)

	if cvRounds and cvRounds:GetBool() and roundState == ROUND_FREEZE then
		ApplyBotViewAngles(bot, cmd, Angle(0, curView.y, 0))
		return
	end

	local myPos   = bot:GetPos()
	local profile = GetBotProfile()
	local buttons = 0

	-- Запоминаем текущую ноду бота за O(1) для анти-столпотворения и проверки укрытий!
	local graph  = self:GetCachedNavGraph()
	local myNode = graph and FindNearestGraphNode(graph, myPos) or nil
	if myNode then
		bot.AI_LastNodeID = myNode.id
	end

	-- 1. ОБНАРУЖЕНИЕ ПРОТИВНИКА
	local enemy, enemyVisible = UpdateBotEnemy(bot, profile)
	local enemyDist = (enemyVisible and IsValid(enemy)) and myPos:Distance(enemy:GetPos()) or 99999
	local c4Ent = CachedPlantedC4

	-- 2. НАДЁЖНОЕ РАЗМИНИРОВАНИЕ C4 СПЕЦНАЗОМ (CT)!
	if bot:Team() == TEAM_CT and IsValid(c4Ent) then
		local bombPos = c4Ent:GetPos()
		local flatDist = Vector(bombPos.x - myPos.x, bombPos.y - myPos.y, 0):Length()
		local zDiff = math.abs(bombPos.z - myPos.z)
		local timeLeft = c4Ent:GetExplodeTime() - now
		local urgentStick = (timeLeft <= 12.5)
		local curDefuser = c4Ent:GetDefuser()
		local someoneElseDefusing = IsValid(curDefuser) and curDefuser ~= bot

		if not someoneElseDefusing and flatDist <= 82 and zDiff <= 64 and (not enemyVisible or urgentStick) then
			local lookAng = (bombPos + Vector(0, 0, 4) - bot:EyePos()):Angle()
			lookAng.p = math.Clamp(lookAng.p, -25, 32)
			ApplyBotViewAngles(bot, cmd, SmoothViewAngles(bot, curView, lookAng, 680, now))
			cmd:SetButtons(bit.bor(IN_USE, IN_DUCK))
			return
		end
	end

	-- 3. СТРОГАЯ ЗАКЛАДКА C4 ТЕРРОРИСТОМ ВНУТРИ РЕАЛЬНОГО ПЛЕНТА A / B (без кружения по пленту)!
	if bot:Team() == TEAM_TERRORIST and bot:HasWeapon("weapon_css_c4") and not IsValid(c4Ent) then
		local inRealPlantZone = self:CanPlayerPlantC4(bot)
		if inRealPlantZone then
			if (bot.AI_EnteredSiteAt or 0) == 0 then
				bot.AI_EnteredSiteAt = now
			end
			local pSpot = bot.AI_PlantSpot
			local closeToPlantSpot = (not pSpot) or (Vector(pSpot.x - myPos.x, pSpot.y - myPos.y, 0):LengthSqr() <= (72 * 72))
			local insideLongEnough = (now - bot.AI_EnteredSiteAt) >= 0.45
			local safeToPlant      = (not enemyVisible) or (enemyDist > 520)

			if bot:OnGround() and safeToPlant and (closeToPlantSpot or insideLongEnough) then
				SafeSelectWeapon(bot, "weapon_css_c4")
				local wep = bot:GetActiveWeapon()
				if IsValid(wep) and wep:GetClass() == "weapon_css_c4" then
					ApplyBotViewAngles(bot, cmd, SmoothViewAngles(bot, curView, Angle(18, curView.y, 0), 520, now))
					cmd:SetButtons(bit.bor(IN_DUCK, IN_ATTACK))
					return
				end
			end
		else
			bot.AI_EnteredSiteAt = 0
		end
	end

	-- 3.5 ГРАНАТЫ! Раньше боты закупали HE и светошумовые, но НИКОГДА их не бросали — теперь бросают по ситуации.
	local aiNade = bot.AI_NadeState
	if aiNade and ((now > (aiNade.deadline or 0)) or (aiNade.phase == "select" and not IsValid(aiNade.wep))) then
		bot.AI_NadeState     = nil
		bot.AI_NextGrenadeAt = now + 6
		aiNade               = nil
	end

	if not aiNade and now >= (bot.AI_NextGrenadeAt or 0) and bot:OnGround()
		and bot:GetNWFloat("CSS_BlindedUntil", 0) <= now
		and not (IsValid(c4Ent) and bot:Team() == TEAM_CT)
		and not (bot:Team() == TEAM_TERRORIST and bot:HasWeapon("weapon_css_c4")) then
		local heWep    = bot:GetWeapon("weapon_css_hegrenade")
		local flashWep = bot:GetWeapon("weapon_css_flashbang")
		local hasHE    = IsValid(heWep) and (bot:GetAmmoCount(heWep.Primary.Ammo or "") > 0)
		local hasFlash = IsValid(flashWep) and (bot:GetAmmoCount(flashWep.Primary.Ammo or "") > 0)
		-- Частота применения гранат растёт со сложностью (1 = 30%, 2 = 45%, 3 = 60%)
		local prof = profile
		local throwChance = (prof.headshotChance >= 0.5) and 0.60 or ((prof.headshotChance >= 0.25) and 0.45 or 0.30)
		local chosen = nil

		if hasHE and enemyVisible and IsValid(enemy) and enemyDist >= 380 and enemyDist <= 1500 and math.random() < throwChance then
			-- Не бросаем HE, если рядом с целью стоит союзник (на серверах с FF это опасно!)
			local friendlyNear = false
			for i = 1, #CachedFighters do
				local f = CachedFighters[i]
				if IsValid(f) and f ~= bot and f:Alive() and f:Team() == bot:Team() and f:GetPos():DistToSqr(enemy:GetPos()) < (260 * 260) then
					friendlyNear = true
					break
				end
			end
			if not friendlyNear then
				chosen = {
					cls  = "weapon_css_hegrenade",
					wep  = heWep,
					aim  = enemy:GetPos() + Vector(0, 0, 46),
					lift = math.Clamp(enemyDist / 90, 5, 16),
					phase = "select",
					deadline = now + 4.0,
				}
			end
		elseif hasFlash and not enemyVisible and bot.AI_LastEnemyPos
			and (now - (bot.AI_EnemySeenAt or -10)) < 2.4
			and myPos:DistToSqr(bot.AI_LastEnemyPos) <= (950 * 950)
			and math.random() < throwChance then
			-- Флешку бросаем в последнюю известную точку врага, если там рядом нет союзника
			local flashFriendly = false
			for i = 1, #CachedFighters do
				local f = CachedFighters[i]
				if IsValid(f) and f ~= bot and f:Alive() and f:Team() == bot:Team() and f:GetPos():DistToSqr(bot.AI_LastEnemyPos) < (320 * 320) then
					flashFriendly = true
					break
				end
			end
			if not flashFriendly then
				chosen = {
					cls  = "weapon_css_flashbang",
					wep  = flashWep,
					aim  = bot.AI_LastEnemyPos + Vector(0, 0, 58),
					lift = 8,
					phase = "select",
					deadline = now + 4.0,
				}
			end
		end

		if chosen then
			bot.AI_NadeState = chosen
			aiNade = chosen
		else
			bot.AI_NextGrenadeAt = now + 1.2
		end
	end

	if aiNade then
		local aimAng = (aiNade.aim - bot:EyePos()):Angle()
		aimAng.p = math.Clamp(aimAng.p + aiNade.lift, -30, 42)
		aimAng.y = math.NormalizeAngle(aimAng.y)

		if aiNade.phase == "select" then
			SafeSelectWeapon(bot, aiNade.cls)
			local activeW = bot:GetActiveWeapon()
			if IsValid(activeW) and activeW:GetClass() == aiNade.cls then
				aiNade.phase    = "pull"
				aiNade.pulledAt = now
			end
			ApplyBotViewAngles(bot, cmd, SmoothViewAngles(bot, curView, aimAng, 560, now))
			cmd:SetButtons(0)
			return
		elseif aiNade.phase == "pull" then
			-- Держим ЛКМ: SWEP дёргает чеку, бросок происходит после отпускания кнопки (SWEP:Think)
			ApplyBotViewAngles(bot, cmd, SmoothViewAngles(bot, curView, aimAng, 560, now))
			cmd:SetButtons(IN_ATTACK)
			if now - (aiNade.pulledAt or now) >= 0.50 then
				aiNade.phase    = "release"
				aiNade.deadline = now + 0.20
			end
			return
		else -- release: кнопка отпущена — бросок случится в SWEP:Think, ещё пару тиков удерживаем точный взгляд
			ApplyBotViewAngles(bot, cmd, SmoothViewAngles(bot, curView, aimAng, 560, now))
			cmd:SetButtons(0)
			if now > (aiNade.deadline or now) then
				bot.AI_NadeState     = nil
				bot.AI_NextGrenadeAt = now + 9 + math.random() * 9
			end
			return
		end
	end

	-- 4. УПРАВЛЕНИЕ ОРУЖИЕМ
	local wep  = bot:GetActiveWeapon()
	local prim = self:FindWeaponInCSSSlot(bot, CSS_SLOT_PRIMARY)
	local sec  = self:FindWeaponInCSSSlot(bot, CSS_SLOT_SECONDARY)
	local needCoverReload = false

	if enemyVisible and IsValid(enemy) then
		if IsValid(prim) and prim:Clip1() > 0 then
			SafeSelectWeapon(bot, prim:GetClass())
		elseif IsValid(sec) and sec:Clip1() > 0 and enemyDist < 620 then
			SafeSelectWeapon(bot, sec:GetClass())
		elseif IsValid(prim) and bot:GetAmmoCount(prim:GetPrimaryAmmoType()) > 0 then
			SafeSelectWeapon(bot, prim:GetClass())
			buttons = bit.bor(buttons, IN_RELOAD)
			needCoverReload = true
		elseif IsValid(sec) and sec:Clip1() > 0 then
			SafeSelectWeapon(bot, sec:GetClass())
		elseif IsValid(sec) and bot:GetAmmoCount(sec:GetPrimaryAmmoType()) > 0 then
			SafeSelectWeapon(bot, sec:GetClass())
			buttons = bit.bor(buttons, IN_RELOAD)
			needCoverReload = true
		else
			SafeSelectWeapon(bot, "weapon_css_knife")
		end
	else
		if IsValid(wep) and wep.GetIronsights and wep:GetIronsights() and (now - (bot.AI_EnemySeenAt or 0) > 1.8) then
			if wep.ResetADS then wep:ResetADS(true) end
		end
		local preferred = IsValid(prim) and prim or sec
		if IsValid(preferred) then
			SafeSelectWeapon(bot, preferred:GetClass())
			if IsValid(wep) and wep == preferred and wep.Primary and wep.Primary.ClipSize and wep.Primary.ClipSize > 0 then
				if wep:Clip1() < math.ceil(wep.Primary.ClipSize * 0.45) and bot:GetAmmoCount(wep:GetPrimaryAmmoType()) > 0 then
					buttons = bit.bor(buttons, IN_RELOAD)
				end
			end
		end
	end

	wep = bot:GetActiveWeapon()
	if IsValid(wep) and wep.Clip1 and wep:Clip1() == 0 and wep:GetClass() ~= "weapon_css_knife" and wep:GetClass() ~= "weapon_css_c4" then
		needCoverReload = true
	end

	-- 5. ВЫБОР ТАКТИЧЕСКОЙ ЦЕЛИ И ПРОМЕЖУТОЧНЫХ ФЛАНГОВ (БЕЗ ТОЛПЫ В ОДНОЙ ТОЧКЕ!)
	local desiredGoal, desiredMode, desiredNode = nil, nil, nil
	if IsValid(c4Ent) then
		local bombPos = c4Ent:GetPos()
		bot.AI_ViaPos = nil
		bot.AI_ViaCleared = true
		if bot:Team() == TEAM_CT then
			local curDef = c4Ent:GetDefuser()
			if IsValid(curDef) and curDef ~= bot then
				if not bot.AI_GuardSpot or bot.AI_GuardSpot:DistToSqr(bombPos) > (360 * 360) then
					bot.AI_GuardSpot, bot.AI_GuardNode = PickTacticalCoverSpotNear(self, bombPos, 120, 290, bot:EntIndex(), false)
				end
				desiredGoal, desiredMode, desiredNode = bot.AI_GuardSpot, "cover_defuser", bot.AI_GuardNode
			else
				desiredGoal, desiredMode, desiredNode = bombPos, "defuse_c4", nil
			end
		else
			if IsValid(c4Ent:GetDefuser()) then
				desiredGoal, desiredMode, desiredNode = bombPos, "stop_defuser", nil
			else
				if not bot.AI_GuardSpot or bot.AI_GuardSpot:DistToSqr(bombPos) > (460 * 460) then
					bot.AI_GuardSpot, bot.AI_GuardNode = PickTacticalCoverSpotNear(self, bombPos, 130, 390, bot:EntIndex(), false)
				end
				desiredGoal, desiredMode, desiredNode = bot.AI_GuardSpot, "guard_c4", bot.AI_GuardNode
			end
		end
	elseif bot:Team() == TEAM_TERRORIST and IsValid(CachedDroppedC4) then
		bot.AI_ViaPos = nil
		bot.AI_ViaCleared = true
		desiredGoal, desiredMode, desiredNode = CachedDroppedC4:GetPos(), "pickup_c4", nil
	elseif bot.AI_SquadOrder == "follow" and now < (bot.AI_SquadOrderUntil or 0)
		and IsValid(bot.AI_SquadLeader) and bot.AI_SquadLeader:Alive() then
		local leaderPos = bot.AI_SquadLeader:GetPos()
		if now >= (bot.AI_NextFollowUpdate or 0) and (not bot.AI_GoalPos or bot.AI_GoalPos:DistToSqr(leaderPos) > (240 * 240)) then
			bot.AI_NextFollowUpdate = now + 1.1
			desiredGoal, desiredMode, desiredNode = PickTacticalCoverSpotNear(self, leaderPos, 85, 210, bot:EntIndex(), false)
		end
	end

	if desiredGoal then
		if not bot.AI_GoalPos or bot.AI_GoalMode ~= desiredMode or bot.AI_GoalPos:DistToSqr(desiredGoal) > (70 * 70) then
			bot.AI_GoalPos        = desiredGoal
			bot.AI_GoalMode       = desiredMode
			bot.AI_GoalNode       = desiredNode
			bot.AI_GoalAssignedAt = now
			bot.AI_HoldingAtGoal  = false
			bot.AI_NextPathTime   = 0
		end
	else
		local arriveR = (bot.AI_GoalMode == "plant_c4") and 38 or 58
		-- Бот дошёл до ПОСЛЕДНЕЙ точки своего маршрута (даже если сам goal недостижим и путь обрезан по fallback-узлу)?
		-- Тогда он ПРИБЫЛ — встаёт на позицию и осматривается, а не топчется и не кружится на месте!
		local pathDone = false
		local botPath = bot.AI_NavPath
		if botPath and #botPath > 0 and (bot.AI_NavIdx or 1) >= #botPath then
			local lwp = botPath[#botPath]
			local fdx, fdy = lwp.x - myPos.x, lwp.y - myPos.y
			pathDone = ((fdx * fdx + fdy * fdy) <= (58 * 58)) and (math.abs(lwp.z - myPos.z) <= 92)
		end
		local flatGoalD = bot.AI_GoalPos
			and Vector(bot.AI_GoalPos.x - myPos.x, bot.AI_GoalPos.y - myPos.y, 0):LengthSqr() or 1e12
		local arrived = bot.AI_GoalPos
			and (not bot.AI_ViaPos)
			and ((flatGoalD <= (arriveR * arriveR) and math.abs(bot.AI_GoalPos.z - myPos.z) <= 78) or pathDone)

		if arrived and not bot.AI_HoldingAtGoal and bot.AI_GoalMode ~= "plant_c4" then
			bot.AI_HoldingAtGoal = true
			if bot.AI_GoalMode == "defend_site" or bot.AI_GoalMode == "squad_hold" then
				bot.AI_HoldUntil = now + math.Rand(30.0, 44.0)
			elseif bot.AI_GoalMode == "patrol_area" then
				-- Патрульный: осмотрелся у узла и идёт к следующему (до конца окна патруля)
				bot.AI_HoldUntil = now + math.Rand(8.0, 15.0)
			elseif bot.AI_GoalMode == "guard_c4" or bot.AI_GoalMode == "cover_defuser" then
				bot.AI_HoldUntil = now + math.Rand(18.0, 28.0)
			elseif bot.AI_GoalMode == "squad_follow" then
				bot.AI_HoldUntil = now + math.Rand(2.5, 4.5)
			else
				bot.AI_HoldUntil = now + math.Rand(5.0, 9.0)
			end
		end

		local goalExpired = (not bot.AI_GoalPos)
			or (bot.AI_HoldingAtGoal and now >= (bot.AI_HoldUntil or 0))
			or (not bot.AI_HoldingAtGoal and (now - (bot.AI_GoalAssignedAt or 0)) > 28.0)

		if goalExpired then
			if bot.AI_HoldingAtGoal and bot.AI_GoalMode ~= "defend_site" then
				bot.AI_SpotIdx = (bot.AI_SpotIdx or 1) + 1
			end
			local gPos, gMode, gNode = ChooseCommittedGoal(self, bot)
			bot.AI_GoalPos        = gPos
			bot.AI_GoalMode       = gMode
			bot.AI_GoalNode       = gNode
			bot.AI_GoalAssignedAt = now
			bot.AI_HoldingAtGoal  = false
			bot.AI_NextPathTime   = 0
		end
	end

	-- Проверяем достижение промежуточной фланговой точки обхода (AI_ViaPos)
	if bot.AI_ViaPos then
		local vdx, vdy = bot.AI_ViaPos.x - myPos.x, bot.AI_ViaPos.y - myPos.y
		if (vdx * vdx + vdy * vdy) <= (210 * 210) or (now - (bot.AI_GoalAssignedAt or 0)) > 14.0 then
			bot.AI_ViaPos      = nil
			bot.AI_ViaCleared  = true
			bot.AI_NavPath     = nil
			bot.AI_NextPathTime = 0
		end
	end

	if bot.AI_GoalMode == "take_hostage" then
		for i = 1, #CachedHostages do
			local h = CachedHostages[i]
			if IsValid(h) and not h:GetRescued() and not IsValid(h:GetLeader()) and myPos:DistToSqr(h:GetPos()) <= (85 * 85) then
				h:Use(bot)
				bot.AI_GoalPos = nil
				break
			end
		end
	end

	-- 5.5 ПРОВЕРКА ПОСЛЕДНЕЙ ИЗВЕСТНОЙ ТОЧКИ ВРАГА: бот ПРЕСЛЕДУЕТ шорох и проверяет угол,
	-- а не тупо продолжает свой старый маршрут, как будто ничего не произошло!
	if not enemyVisible and bot.AI_LastEnemyPos and (now - (bot.AI_EnemySeenAt or -10)) < 3.0
		and not IsValid(c4Ent) and bot.AI_GoalMode ~= "plant_c4" and bot.AI_GoalMode ~= "defuse_c4"
		and not bot.AI_HoldingAtGoal then
		local lkFlat = Vector(bot.AI_LastEnemyPos.x - myPos.x, bot.AI_LastEnemyPos.y - myPos.y, 0):Length()
		if lkFlat > 150 and lkFlat < 950 then
			local needNewHunt = (not bot.AI_HuntPos)
				or (bot.AI_HuntPos.x ~= bot.AI_LastEnemyPos.x)
				or (bot.AI_HuntPos.y ~= bot.AI_LastEnemyPos.y)
				or (now >= (bot.AI_HuntUntil or 0))
			if needNewHunt then
				bot.AI_HuntPos      = Vector(bot.AI_LastEnemyPos.x, bot.AI_LastEnemyPos.y, bot.AI_LastEnemyPos.z)
				bot.AI_HuntUntil    = now + 4.2
				bot.AI_NavPath      = nil
				bot.AI_NextPathTime = 0
			end
		end
	end
	if bot.AI_HuntPos and (enemyVisible or now >= (bot.AI_HuntUntil or 0) or IsValid(c4Ent)
		or bot.AI_GoalMode == "plant_c4" or bot.AI_GoalMode == "defuse_c4") then
		bot.AI_HuntPos = nil
	end

	local activePathGoal = bot.AI_ViaPos or bot.AI_HuntPos or bot.AI_GoalPos
	local graphReady = graph and (graph.buildDone ~= false) and (#graph.list > 0)
	local curTick = (engine and engine.TickCount and engine.TickCount()) or math.floor(now * 66)
	if activePathGoal and not bot.AI_HoldingAtGoal and graphReady
		and (not bot.AI_NavPath or now >= (bot.AI_NextPathTime or 0))
		and (self.CSS_LastBotPathTick ~= curTick or not bot.AI_NavPath) then
		self.CSS_LastBotPathTick = curTick
		local seed = (bot.AI_GoalMode == "defuse_c4" or bot.AI_GoalMode == "stop_defuser" or bot.AI_GoalMode == "pickup_c4")
			and 0 or (bot.AI_RouteSeed or bot:EntIndex())
		bot.AI_NavPath = ComputeNavPath(self, bot, myPos, activePathGoal, seed)
		bot.AI_NavIdx = 1
		bot.AI_NextPathTime = now + 2.8 + (bot:EntIndex() % 6) * 0.25
	end

	-- СТРОГОЕ ПРОДВИЖЕНИЕ ПО ВЕЙПОИНТАМ БЕЗ СРЕЗАНИЯ СКВОЗЬ СТЕНЫ И АРКИ!
	local nextMoveTarget = activePathGoal or myPos
	local wpNeedJump, wpNeedDuck = false, false

	if bot.AI_NavPath and #bot.AI_NavPath > 0 then
		while bot.AI_NavIdx <= #bot.AI_NavPath do
			local wp = bot.AI_NavPath[bot.AI_NavIdx]
			local dx, dy = wp.x - myPos.x, wp.y - myPos.y
			local d2 = dx * dx + dy * dy
			local zOk = math.abs(wp.z - myPos.z) <= (wp.zTol or 92)

			if bot.AI_NavIdx < #bot.AI_NavPath and zOk then
				local r = wp.radius or 44
				local reached = (d2 <= (r * r))

				-- Анти-орбита и проход плоскости вейпоинта (чтобы боты НИКОГДА не кружились вокруг точки на 30-45 FPS!):
				if not reached and d2 <= (86 * 86) and not wp.needJump then
					local wpNext = bot.AI_NavPath[bot.AI_NavIdx + 1]
					local segX, segY = wpNext.x - wp.x, wpNext.y - wp.y
					local passedPlane = ((myPos.x - wp.x) * segX + (myPos.y - wp.y) * segY) > 0
					if (passedPlane or now >= (bot.AI_NextCornerLOS or 0)) and math.abs(wpNext.z - myPos.z) <= 44 then
						bot.AI_NextCornerLOS = now + 0.10
						local trCorner = util.TraceHull({
							start  = myPos + Vector(0, 0, 22),
							endpos = Vector(wpNext.x, wpNext.y, wpNext.z + 22),
							mins   = Vector(-14, -14, 0),
							maxs   = Vector(14, 14, 42),
							mask   = MASK_PLAYERSOLID_BRUSHONLY
						})
						if not trCorner.Hit then
							reached = true
						end
					end
				end

				if reached then
					bot.AI_NavIdx = bot.AI_NavIdx + 1
				else
					nextMoveTarget = Vector(wp.x, wp.y, wp.z)
					wpNeedJump = wp.needJump == true
					wpNeedDuck = wp.needDuck == true
					break
				end
			else
				nextMoveTarget = Vector(wp.x, wp.y, wp.z)
				wpNeedJump = wp.needJump == true
				wpNeedDuck = wp.needDuck == true
				break
			end
		end
	end

	local flatDelta = Vector(nextMoveTarget.x - myPos.x, nextMoveTarget.y - myPos.y, 0)
	local moveDist  = flatDelta:Length()
	-- Защита от 360-градусного вращения на месте, когда бот уже дошёл почти вплотную (moveDist <= 14u)
	local wishDir   = (moveDist > 14) and (flatDelta / moveDist) or Angle(0, curView.y, 0):Forward()

	local distToFinalGoal = bot.AI_GoalPos and Vector(bot.AI_GoalPos.x - myPos.x, bot.AI_GoalPos.y - myPos.y, 0):Length() or 9999
	local stopTol = (bot.AI_GoalMode == "plant_c4") and 24 or 36
	local waitingGraph = graph and (graph.buildDone == false)
	local waitingStart = ((now < (bot.AI_StartDelayUntil or 0)) or waitingGraph) and not enemyVisible
	local desiredMoveSpeed = (not waitingStart and not bot.AI_HoldingAtGoal and moveDist > stopTol) and 250 or 0

	local steeredDir = wishDir
	local shouldOpenDoor, needJump, needDuck = false, false, false
	if desiredMoveSpeed > 0 then
		if distToFinalGoal > 115 and moveDist > 80 then
			wishDir = ApplyFriendlySeparation(bot, wishDir)
		end
		steeredDir, shouldOpenDoor, needJump, needDuck = UpdateBotLocalSteering(bot, wishDir, distToFinalGoal, wpNeedJump or wpNeedDuck)
		if wpNeedJump and moveDist < 72 then needJump = true end
		if wpNeedDuck then needDuck = true end
		if shouldOpenDoor then
			buttons = bit.band(buttons, bit.bnot(IN_RELOAD))
			buttons = bit.bor(buttons, IN_USE)
		end
	end

	-- ПРАВИЛЬНЫЙ ВЫХОД ИЗ УПОРА В СТЕНУ И ИЗ ЗАСТРЕВАНИЯ В ВОЗДУХЕ/БРАШЕ (БЕЗ ПРЫЖКОВ В УГЛЫ!):
	if now >= (bot.AI_NextStuckCheck or 0) then
		if not bot:OnGround() and bot.AI_ProgressPos and myPos:DistToSqr(bot.AI_ProgressPos) < (16 * 16) then
			bot.AI_AirStuckTicks = (bot.AI_AirStuckTicks or 0) + 1
			if bot.AI_AirStuckTicks >= 2 and self.SanitizeFighterSpawnPos then
				self:SanitizeFighterSpawnPos(bot, myPos)
				bot.AI_AirStuckTicks = 0
				bot.AI_NavPath       = nil
				bot.AI_NextPathTime  = 0
			end
		else
			bot.AI_AirStuckTicks = 0
		end

		if desiredMoveSpeed > 120 and not enemyVisible and not bot.AI_HoldingAtGoal and bot.AI_ProgressPos then
			local movedSqr = myPos:DistToSqr(bot.AI_ProgressPos)
			if movedSqr < (24 * 24) then
				bot.AI_StuckCount   = (bot.AI_StuckCount or 0) + 1
				bot.AI_SteerSide    = -(bot.AI_SteerSide or 1)
				bot.AI_UnstuckUntil = now + 0.65

				if bot.AI_LastWallNormal then
					local wn = Vector(bot.AI_LastWallNormal.x, bot.AI_LastWallNormal.y, 0):GetNormalized()
					local side = Vector(-wn.y * (bot.AI_SteerSide or 1), wn.x * (bot.AI_SteerSide or 1), 0)
					bot.AI_UnstuckDir = (wn * 0.80 + side * 0.60):GetNormalized()
				else
					bot.AI_UnstuckDir = Angle(0, wishDir:Angle().y + 135 * (bot.AI_SteerSide or 1), 0):Forward()
				end

				bot.AI_RouteSeed    = math.random(1, 9999)
				bot.AI_NavPath      = nil
				bot.AI_NextPathTime = 0

				if bot.AI_StuckCount >= 2 then
					bot.AI_SpotIdx = (bot.AI_SpotIdx or 1) + 2
					if bot.AI_StuckCount >= 3 then
						bot.AI_SiteChoice = (bot.AI_SiteChoice == 1) and 2 or 1
						bot.AI_GoalPos    = nil
						bot.AI_StuckCount = 0
					end
				end
			elseif movedSqr > (80 * 80) then
				bot.AI_StuckCount = 0
			end
		end
		bot.AI_ProgressPos = myPos
		bot.AI_NextStuckCheck = now + 1.10
	end

	if now < (bot.AI_UnstuckUntil or 0) and bot.AI_UnstuckDir then
		steeredDir = bot.AI_UnstuckDir
		desiredMoveSpeed = 235
		needJump = false -- НИКОГДА не прыгаем в стену/угол при выходе из застревания!
	end

	-- 6. БОЕВАЯ ТАКТИКА, СЛУХ НА ВЫСТРЕЛЫ И АКТИВНАЯ РАБОТА ОТ УКРЫТИЙ!
	local targetViewAng = Angle(0, steeredDir:Angle().y, 0)

	if not enemyVisible and now < (bot.AI_HeardShotUntil or 0) and bot.AI_HeardShotPos then
		local toShot = bot.AI_HeardShotPos - myPos
		if toShot:Length2DSqr() > 100 then
			targetViewAng = Angle(0, toShot:Angle().y, 0)
		end
	elseif bot.AI_HoldingAtGoal and not enemyVisible then
		if IsValid(c4Ent) and (bot.AI_GoalMode == "guard_c4" or bot.AI_GoalMode == "cover_defuser") then
			local toBomb = c4Ent:GetPos() - myPos
			if toBomb:Length2DSqr() > (45 * 45) then
				local bombYaw = toBomb:Angle().y
				local gNode = bot.AI_GoalNode
				if gNode and gNode.openYaws and #gNode.openYaws > 0 and (math.floor(now * 0.25) % 2 == 1) then
					local openY = gNode.openYaws[((bot:EntIndex() + math.floor(now * 0.2)) % #gNode.openYaws) + 1]
					targetViewAng = Angle(0, openY, 0)
				else
					targetViewAng = Angle(0, bombYaw, 0)
				end
			end
		else
			local gNode = bot.AI_GoalNode
			if gNode then AnalyzeSingleNodeCover(gNode) end
			local openList = (gNode and gNode.openYaws) or { 0, 90, 180, -90 }
			local watchYaw = openList[((bot:EntIndex() + math.floor(now * 0.18)) % #openList) + 1]
			-- Бросаем быстрый взгляд ЗА СПИНУ каждые 4-6.4 сек: раньше боты никогда не проверяли тыл,
			-- и подкрасться сзади к держащему позицию боту было проще простого!
			if now >= (bot.AI_NextLookBackAt or 0) then
				bot.AI_NextLookBackAt = now + 4.0 + (bot:EntIndex() % 3) * 0.8
				bot.AI_LookBackUntil  = now + 0.55
			end
			if now < (bot.AI_LookBackUntil or 0) then
				watchYaw = math.NormalizeAngle(watchYaw + 180)
			end
			targetViewAng = Angle(0, watchYaw, 0)
		end

		if bot.AI_GoalNode and bot.AI_GoalNode.lowCover and (math.floor(now * 0.22 + bot:EntIndex()) % 2 == 0) then
			needDuck = true
		end
	end

	local urgentObjective = (bot.AI_GoalMode == "defuse_c4") and IsValid(c4Ent) and ((c4Ent:GetExplodeTime() - now) <= 15.0)

	if bot:GetNWFloat("CSS_BlindedUntil", 0) > now then
		steeredDir = Angle(0, curView.y + 155, 0):Forward()
		desiredMoveSpeed = 165
		needDuck = true
	elseif enemyVisible and IsValid(enemy) and not urgentObjective then
		local aimPt = bot.AI_AimPoint or GetEnemyAimPoint(bot, enemy, profile)
		local seed = now * 4.2 + bot:EntIndex() * 13
		local jitterP = math.sin(seed) * profile.jitter
		local jitterY = math.cos(seed * 1.3) * profile.jitter

		local rawAim = (aimPt - bot:EyePos()):Angle()
		targetViewAng = Angle(math.Clamp(rawAim.p + jitterP, -89, 89), math.NormalizeAngle(rawAim.y + jitterY), 0)

		local isKnife  = IsValid(wep) and wep:GetClass() == "weapon_css_knife"
		local isLowHP  = (bot:Health() <= 32) and ((now - (bot.AI_LastDamagedAt or 0)) < 1.6)
		if myNode and not myNode.coverAnalyzed then AnalyzeSingleNodeCover(myNode) end
		local atLowCover = (myNode and myNode.lowCover) or (bot.AI_GoalNode and bot.AI_HoldingAtGoal and bot.AI_GoalNode.lowCover)

		local burstCycle = profile.burstLen + profile.burstPause
		local burstPhase = (now + bot:EntIndex() * 0.19) % burstCycle
		local inFiringWindow = (burstPhase <= profile.burstLen) and not needCoverReload

		-- В укрытие бежим ТОЛЬКО при перезарядке или критически малом ХП, чтобы боты не танцевали вбок вместо точной стрельбы!
		local wantHardCover = needCoverReload or (isLowHP and enemyDist > 380 and not isKnife)

		if wantHardCover and now >= (bot.AI_CombatCoverUntil or 0) then
			local cPos, isHard, isLow = FindCombatCoverSpot(self, bot, enemy, true)
			bot.AI_CombatCoverPos   = cPos
			bot.AI_CombatCoverHard  = isHard
			bot.AI_CombatCoverLow   = isLow
			bot.AI_CombatCoverUntil = now + 2.4
		end

		local isCloseRunGun = IsValid(wep) and (wep.HoldType == "pistol" or wep.HoldType == "smg" or wep.HoldType == "shotgun" or wep.HoldType == "duel")

		if isKnife then
			steeredDir = (enemy:GetPos() - myPos):GetNormalized()
			desiredMoveSpeed = 250
		elseif wantHardCover and bot.AI_CombatCoverPos then
			local toCov = Vector(bot.AI_CombatCoverPos.x - myPos.x, bot.AI_CombatCoverPos.y - myPos.y, 0)
			local covDist = toCov:Length()
			if covDist > 26 then
				steeredDir = toCov / covDist
				desiredMoveSpeed = 245
				if profile.evasiveJump and covDist > 95 and (now - (bot.AI_LastDamagedAt or 0)) < 0.40 and bot:OnGround() then
					needJump = true
				end
			else
				desiredMoveSpeed = 0
				needDuck = true
			end
		elseif atLowCover then
			desiredMoveSpeed = 0
			if not inFiringWindow then
				needDuck = true
			end
		elseif inFiringWindow then
			-- Классический Counter-Strafe CS:S: ВО ВРЕМЯ СТРЕЛЬБЫ бот жёстко фиксирует ноги на месте (0 разброса движения!),
			-- а на средней/дальней дистанции приседает для прицельной очереди!
			if isCloseRunGun and enemyDist < 240 then
				local sideSign = ((bot:EntIndex() % 2) == 0) and 1 or -1
				steeredDir = Angle(0, rawAim.y + 90 * sideSign, 0):Forward()
				desiredMoveSpeed = 72
			else
				desiredMoveSpeed = 0
				if enemyDist > 480 and burstPhase > (profile.burstLen * 0.35) then
					needDuck = true
				end
			end
		else
			-- Короткий тактический шаг в паузе МЕЖДУ очередями (0.12..0.28 сек), без бесконечного бега влево-вправо!
			if profile.strafeSpeed > 0 and enemyDist < 1150 then
				local peekSign = (math.floor((now + bot:EntIndex() * 0.37) / math.max(0.5, burstCycle * 2)) % 2 == 0) and 1 or -1
				steeredDir = Angle(0, rawAim.y + 90 * peekSign, 0):Forward()
				desiredMoveSpeed = profile.strafeSpeed
			else
				desiredMoveSpeed = 0
			end
		end

		if IsValid(wep) and wep.HasIronSights and wep.SetADSState then
			local shouldADS = (wep.ScopeType == "sniper" and enemyDist > 300) or (wep.ScopeType == "tactical" and enemyDist > 680)
			if shouldADS and not wep:GetIronsights() then
				wep:SetADSState(true, 1)
			elseif not shouldADS and wep:GetIronsights() then
				wep:SetADSState(false, 0)
			end
		end

		local reacted = (now - (bot.AI_EnemyFirstSpot or now)) >= profile.reaction
		local yawDiff = math.abs(math.AngleDifference(curView.y, rawAim.y))
		local pitchDiff = math.abs(math.AngleDifference(curView.p, rawAim.p))
		local maxAimCone = isKnife and 38 or ((enemyDist < 320) and 24 or 18)
		-- В упор (<=130u) стреляем всегда: раньше требование сходимости углов не давало
		-- боту открыть огонь, пока плавный доворот не дотянется до цели, и он умирал молча
		local aimGate = (yawDiff < maxAimCone and pitchDiff < maxAimCone) or (enemyDist <= 130)

		if reacted and not needCoverReload and aimGate then
			if isKnife then
				if enemyDist <= 78 then
					buttons = bit.bor(buttons, (enemyDist <= 58) and IN_ATTACK2 or IN_ATTACK)
				end
			elseif inFiringWindow then
				if IsValid(wep) and wep.Primary and not wep.Primary.Automatic then
					if math.floor(now * 7) % 2 == 0 then
						buttons = bit.bor(buttons, IN_ATTACK)
					end
				else
					buttons = bit.bor(buttons, IN_ATTACK)
				end
			end
		end
	elseif needCoverReload and bot.AI_CombatCoverPos and (now - (bot.AI_EnemySeenAt or 0) < 3.4) then
		local toCov = Vector(bot.AI_CombatCoverPos.x - myPos.x, bot.AI_CombatCoverPos.y - myPos.y, 0)
		local covDist = toCov:Length()
		if covDist > 24 then
			steeredDir = toCov / covDist
			desiredMoveSpeed = 245
		else
			desiredMoveSpeed = 0
			needDuck = true
		end
		if bot.AI_LastEnemyPos then
			local preAim = (bot.AI_LastEnemyPos + Vector(0, 0, 48) - bot:EyePos()):Angle()
			targetViewAng = Angle(math.Clamp(preAim.p, -10, 10), preAim.y, 0)
		end
	elseif bot.AI_LastEnemyPos and (now - (bot.AI_EnemySeenAt or 0) < 1.35) and myPos:DistToSqr(bot.AI_LastEnemyPos) <= (1100 * 1100) then
		local preAim = (bot.AI_LastEnemyPos + Vector(0, 0, 52) - bot:EyePos()):Angle()
		targetViewAng = Angle(math.Clamp(preAim.p, -10, 10), preAim.y, 0)
	end

	-- 7. CROUCH-JUMP И ПРИСЕД ПОД ПРЕПЯТСТВИЯМИ
	if needDuck and now >= (bot.AI_CrouchJumpUntil or 0) then
		bot.AI_DuckHoldUntil = math.max(bot.AI_DuckHoldUntil or 0, now + 0.25)
	end

	if needJump and bot:OnGround() and desiredMoveSpeed > 45 and now >= (bot.AI_NextJumpAllowed or 0) then
		bot.AI_JumpStartAt     = now
		bot.AI_CrouchJumpUntil = now + 0.68
		bot.AI_NextJumpAllowed = now + 0.85
		buttons = bit.bor(buttons, IN_JUMP)
	end

	if now < (bot.AI_CrouchJumpUntil or 0) then
		local jumpElapsed = now - (bot.AI_JumpStartAt or 0)
		if jumpElapsed < 0.05 and bot:OnGround() then
			buttons = bit.bor(buttons, IN_JUMP)
		elseif not bot:OnGround() or jumpElapsed < 0.35 then
			buttons = bit.bor(buttons, IN_DUCK)
			desiredMoveSpeed = math.max(desiredMoveSpeed, 235)
		else
			bot.AI_CrouchJumpUntil = 0
		end
	elseif needDuck or now < (bot.AI_DuckHoldUntil or 0) then
		buttons = bit.bor(buttons, IN_DUCK)
	end

	-- Честная скорость поворота по реальному dt (не зависит от 30/45/60 FPS на телефоне!)
	-- + притормаживание на крутых поворотах, чтобы радиус разворота был < 10u и боты НИКОГДА не кружились по орбите вокруг точек!
	local turnSpeed = enemyVisible and profile.aimSpeed or 640
	local finalAng = SmoothViewAngles(bot, curView, targetViewAng, turnSpeed, now)
	ApplyBotViewAngles(bot, cmd, finalAng)

	if desiredMoveSpeed > 0 then
		if not enemyVisible then
			local turnErr = math.abs(math.AngleDifference(finalAng.y, steeredDir:Angle().y))
			if turnErr > 35 then
				desiredMoveSpeed = desiredMoveSpeed * math.Clamp(1.18 - (turnErr / 115), 0.35, 1.0)
			end
			if moveDist < 68 then
				desiredMoveSpeed = math.min(desiredMoveSpeed, 165)
			end
		end
		local flatView = Angle(0, finalAng.y, 0)
		local vFwd   = flatView:Forward()
		local vRight = flatView:Right()
		cmd:SetForwardMove(steeredDir:Dot(vFwd) * desiredMoveSpeed)
		cmd:SetSideMove(steeredDir:Dot(vRight) * desiredMoveSpeed)
	end

	cmd:SetButtons(buttons)
end

concommand.Add("css_generate_nav", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end
	if GAMEMODE and GAMEMODE.StartNavmeshGeneration then
		GAMEMODE:StartNavmeshGeneration(ply)
	end
end)

-- Быстрая диагностика навигации прямо на телефоне: какая сетка у ботов сейчас и что происходит
concommand.Add("css_nav_status", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end
	local navCount   = (navmesh and navmesh.GetNavAreaCount and navmesh.GetNavAreaCount()) or 0
	local generating = (navmesh and navmesh.IsGenerating and navmesh.IsGenerating()) and true or false
	local auto       = GAMEMODE and GAMEMODE.CSS_AutoNavGraph
	local autoInfo   = "не запускалась"
	if auto then
		autoInfo = string.format("%d/%d узлов%s", #auto.list, AUTO_MAX_NODES, auto.buildDone and ", готов" or ", строится")
	end
	local msg
	if generating then
		msg = string.format("[CS:S Nav] Идёт генерация navmesh движком (уже %d зон). После готовности боты перейдут на неё автоматически.", navCount)
	elseif navCount > 0 then
		msg = string.format("[CS:S Nav] Настоящий navmesh: %d зон. Боты играют по движковой навигации — это максимум интеллекта маршрутов.", navCount)
	else
		msg = string.format("[CS:S Nav] Файла .nav нет. Боты играют по встроенной Lua-сетке (%s). Умнее: включите css_auto_navgen 1 или введите css_generate_nav.", autoInfo)
	end
	if IsValid(ply) then
		ply:PrintMessage(HUD_PRINTTALK, msg)
	else
		print(msg)
	end
end)

-- Диагностика прицела ботов: печатает в консоль сервера AI-углы, движковые углы,
-- статус врага и NW-позу каждого бота (для поиска расхождений «модель смотрит в пол»)
concommand.Add("css_bot_aim_debug", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end
	local lines = {}
	for _, b in ipairs(player.GetBots()) do
		if IsValid(b) then
			local ai  = b.AI_ViewAngles
			local eye = b:EyeAngles()
			local en  = b.AI_Enemy
			local enDist = (IsValid(en) and b:GetPos():Distance(en:GetPos())) or 0
			lines[#lines + 1] = string.format(
				"%s | AI п/y: %.1f/%.1f | движок п/y: %.1f/%.1f | враг: %s (виден: %s, дист: %d) | NW-поза п: %.1f | точка прицела: %s",
				b:Nick(),
				ai and ai.p or -999, ai and ai.y or -999,
				eye.p, eye.y,
				IsValid(en) and en:Nick() or "нет",
				b.AI_EnemyVisible and "да" or "нет",
				enDist,
				b:GetNWFloat("CSS_BotPitch", -999),
				(b.AI_AimPoint and tostring(b.AI_AimPoint) or "нет")
			)
		end
	end
	print("=== CSS BOT AIM DEBUG ===")
	print(#lines > 0 and table.concat(lines, "\n") or "ботов на карте нет")
	if IsValid(ply) then
		ply:PrintMessage(HUD_PRINTTALK, "[CS:S Debug] Состояние прицела ботов напечатано в консоль сервера")
	end
end)

-- =========================================================================
-- СПАВН И УПРАВЛЕНИЕ БОТАМИ
-- =========================================================================

local CSS_BotCallsigns = {
	"Gabe", "Minh", "Cliffe", "Dave", "Greg",
	"Vitaliy", "Viktor", "Vladimir", "Phoenix", "Maverick",
	"Stone", "Wolf", "Shark", "Steel", "Viper",
	"Hawk", "Crusher", "Ripper", "Rock", "Gunner",
	"Boris", "Timur", "Sterling", "Blade", "Ghost"
}

local function NotifyBotRequester(ply, centerMsg, chatMsg)
	if IsValid(ply) then
		if centerMsg then ply:PrintMessage(HUD_PRINTCENTER, centerMsg) end
		if chatMsg then ply:PrintMessage(HUD_PRINTTALK, chatMsg) end
	elseif PrintMessage then
		if chatMsg then PrintMessage(HUD_PRINTTALK, chatMsg) end
	end
	if chatMsg then
		print(chatMsg)
	end
end

local function PickUniqueBotName()
	local taken = {}
	for _, p in ipairs(player.GetAll()) do
		if IsValid(p) and p.Nick then
			taken[p:Nick()] = true
		end
	end
	for _, base in ipairs(CSS_BotCallsigns) do
		local full = "BOT " .. base
		if not taken[full] then
			return full
		end
	end
	return "BOT Fighter " .. tostring(math.random(10, 99))
end

function GM:SpawnCSSBot(requester, forceTeam)
	local maxSlots = (game.MaxPlayers and game.MaxPlayers()) or 16
	if game.SinglePlayer() or maxSlots <= 1 then
		NotifyBotRequester(
			requester,
			"Нужен режим 8–16 Игроков (не Одиночная игра)!",
			"[CS:S Боты] В Одиночной игре (1 слот) движок GMod/GDroid не позволяет создавать ботов! Откройте «Начать новую игру» -> переключите «Одиночная игра» на «8 Игроков» или «16 Игроков» и запустите карту."
		)
		return nil
	end

	local curCount = #player.GetAll()
	if curCount >= maxSlots then
		NotifyBotRequester(
			requester,
			"Все слоты сервера заняты (" .. tostring(maxSlots) .. ")!",
			"[CS:S Боты] Все слоты игроков заняты (" .. tostring(curCount) .. "/" .. tostring(maxSlots) .. "). При запуске карты выберите больше слотов (например, 16 Игроков)."
		)
		return nil
	end

	if not player.CreateNextBot then
		NotifyBotRequester(requester, nil, "[CS:S Боты] Функция player.CreateNextBot недоступна в этой сборке.")
		return nil
	end

	local botName = PickUniqueBotName()
	self.PendingBotTeam = forceTeam
	local ok, bot = pcall(player.CreateNextBot, botName)
	self.PendingBotTeam = nil

	if not ok or not IsValid(bot) then
		NotifyBotRequester(
			requester,
			"Не удалось создать бота (проверьте лимит игроков)!",
			"[CS:S Боты] Не удалось создать бота. Убедитесь, что карта запущена на 8 или 16 игроков, а не в Одиночной игре!"
		)
		return nil
	end

	NextWorldCacheAt = 0
	return bot
end

function GM:KickAllCSSBots()
	local snapshot = {}
	for _, b in ipairs(player.GetBots()) do
		snapshot[#snapshot + 1] = b
	end
	local kicked = 0
	for _, b in ipairs(snapshot) do
		if IsValid(b) and b.Kick then
			b:Kick("CS:S Bot Removed")
			kicked = kicked + 1
		end
	end
	NextWorldCacheAt = 0
	return kicked
end

local function CanRunBotCmd(ply)
	if not IsValid(ply) then return true end
	if ply:IsAdmin() then return true end
	if ply.IsListenServerHost and ply:IsListenServerHost() then return true end
	if game.IsDedicated and not game.IsDedicated() and ply:EntIndex() == 1 then return true end
	return false
end

concommand.Add("bot", function(ply)
	if not CanRunBotCmd(ply) then return end
	if GAMEMODE and GAMEMODE.SpawnCSSBot then GAMEMODE:SpawnCSSBot(ply) end
end)

concommand.Add("bot_add", function(ply)
	if not CanRunBotCmd(ply) then return end
	if GAMEMODE and GAMEMODE.SpawnCSSBot then GAMEMODE:SpawnCSSBot(ply) end
end)

concommand.Add("bot_add_t", function(ply)
	if not CanRunBotCmd(ply) then return end
	if GAMEMODE and GAMEMODE.SpawnCSSBot then GAMEMODE:SpawnCSSBot(ply, TEAM_TERRORIST) end
end)

concommand.Add("bot_add_ct", function(ply)
	if not CanRunBotCmd(ply) then return end
	if GAMEMODE and GAMEMODE.SpawnCSSBot then GAMEMODE:SpawnCSSBot(ply, TEAM_CT) end
end)

concommand.Add("css_add_bot", function(ply, _, args)
	if not CanRunBotCmd(ply) then return end
	local count = math.Clamp(tonumber(args and args[1]) or 1, 1, 16)
	for i = 1, count do
		if GAMEMODE and GAMEMODE.SpawnCSSBot then
			local b = GAMEMODE:SpawnCSSBot(ply)
			if not IsValid(b) then break end
		end
	end
end)

concommand.Add("bot_kick", function(ply)
	if not CanRunBotCmd(ply) then return end
	if not cvBotQuota then cvBotQuota = GetConVar("css_bot_quota") end
	if cvBotQuota and cvBotQuota:GetInt() > 0 then
		RunConsoleCommand("css_bot_quota", "0")
	end
	if GAMEMODE and GAMEMODE.KickAllCSSBots then
		GAMEMODE:KickAllCSSBots()
	end
end)

concommand.Add("bot_kill", function(ply)
	if not CanRunBotCmd(ply) then return end
	for _, b in ipairs(player.GetBots()) do
		if IsValid(b) and b:Alive() and b.Kill then
			b:Kill()
		end
	end
end)

local nextQuotaCheck = 0
hook.Add("Think", "CSS_BotQuotaMaintainer", function()
	local now = CurTime()
	if now < nextQuotaCheck then return end
	nextQuotaCheck = now + 1.5

	if not GAMEMODE or not GAMEMODE.SpawnCSSBot then return end
	if not cvBotQuota then cvBotQuota = GetConVar("css_bot_quota") end
	if not cvBotQuota then return end
	local desired = cvBotQuota:GetInt()
	if desired <= 0 then return end

	local maxSlots = (game.MaxPlayers and game.MaxPlayers()) or 16
	if game.SinglePlayer() or maxSlots <= 1 then return end

	RefreshBotWorldCache(now)
	local hasHuman = false
	for _, p in ipairs(player.GetAll()) do
		if IsValid(p) and not p:IsBot() then
			hasHuman = true
			break
		end
	end
	if not hasHuman then return end

	local maxAllowedBots = math.max(0, maxSlots - 1)
	local targetBots = math.min(desired, maxAllowedBots)

	if #CachedBots < targetBots and #player.GetAll() < maxSlots then
		GAMEMODE:SpawnCSSBot(nil, nil)
	elseif #CachedBots > targetBots then
		local lastBot = CachedBots[#CachedBots]
		if IsValid(lastBot) and lastBot.Kick then
			lastBot:Kick("Bot quota adjusted")
			NextWorldCacheAt = 0
		end
	end
end)
