-- Раундовая машина состояний CS:S: Фризтайм -> Активный раунд -> Закладка бомбы -> Итоги раунда

util.AddNetworkString("CSS_RoundBanner")
util.AddNetworkString("CSS_RadioSound")

function GM:PlayGlobalRadio(sndPath)
	net.Start("CSS_RadioSound")
		net.WriteString(sndPath)
	net.Broadcast()
end

function GM:SendRoundBanner(title, subtitle, winnerTeam)
	net.Start("CSS_RoundBanner")
		net.WriteString(title or "")
		net.WriteString(subtitle or "")
		net.WriteUInt(winnerTeam or WIN_NONE, 8)
	net.Broadcast()
end

function GM:GetAliveFighters(teamID)
	local count = 0
	for _, ply in ipairs(team.GetPlayers(teamID)) do
		if IsValid(ply) and ply:Alive() then
			count = count + 1
		end
	end
	return count
end

function GM:CleanupRoundEntities()
	-- Бережно удаляем выброшенное оружие, гранаты, C4 и трупы, НО СОХРАНЯЕМ пропы и постройки игроков из Sandbox!
	local tempClasses = {
		"ent_css_c4_planted",
		"ent_css_hegrenade",
		"ent_css_flashbang",
		"ent_css_smokegrenade",
		"ent_css_defusekit",
	}
	for _, cls in ipairs(tempClasses) do
		for _, ent in ipairs(ents.FindByClass(cls)) do
			if IsValid(ent) then ent:Remove() end
		end
	end

	-- Удаляем лежащее на земле оружие без владельца
	for _, ent in ipairs(ents.GetAll()) do
		if IsValid(ent) and ent:IsWeapon() and not IsValid(ent:GetOwner()) then
			ent:Remove()
		end
	end

	-- Сбрасываем спасённых кастомных заложников на их исходные места
	for _, h in ipairs(ents.FindByClass("ent_css_hostage")) do
		if IsValid(h) then
			h:SetRescued(false)
			h:SetLeader(NULL)
			h:SetNoDraw(false)
			h:SetSolid(SOLID_BBOX)
			h.TouchedBonusGiven = nil
		end
	end
end

function GM:StartNewRound()
	if not GetConVar("css_rounds_enabled"):GetBool() then
		SetGlobalInt("CSS_RoundState", ROUND_WAITING)
		return
	end

	self:CleanupRoundEntities()

	-- Автобаланс при разнице больше 2 игроков
	if GetConVar("css_autoteambalance"):GetBool() then
		local ts = team.GetPlayers(TEAM_TERRORIST)
		local cts = team.GetPlayers(TEAM_CT)
		while math.abs(#ts - #cts) >= 2 do
			if #ts > #cts then
				local movePly = ts[#ts]
				if IsValid(movePly) then
					movePly:SetTeam(TEAM_CT)
					movePly:PrintMessage(HUD_PRINTTALK, "[CS:S] Автобаланс перевёл вас за Спецназ (CT).")
				end
			else
				local movePly = cts[#cts]
				if IsValid(movePly) then
					movePly:SetTeam(TEAM_TERRORIST)
					movePly:PrintMessage(HUD_PRINTTALK, "[CS:S] Автобаланс перевёл вас за Террористов (T).")
				end
			end
			ts = team.GetPlayers(TEAM_TERRORIST)
			cts = team.GetPlayers(TEAM_CT)
		end
	end

	local roundNum = GetGlobalInt("CSS_RoundNumber", 0) + 1
	SetGlobalInt("CSS_RoundNumber", roundNum)
	SetGlobalBool("CSS_BombPlanted", false)
	SetGlobalFloat("CSS_BombExplodeAt", 0)

	local freeze = math.max(0, GetConVar("css_freezetime"):GetFloat())
	SetGlobalInt("CSS_RoundState", freeze > 0 and ROUND_FREEZE or ROUND_ACTIVE)
	SetGlobalFloat("CSS_RoundEndTime", CurTime() + (freeze > 0 and freeze or GetConVar("css_roundtime"):GetFloat()))
	if freeze <= 0 then
		SetGlobalFloat("CSS_RoundActiveStart", CurTime())
	end

	-- Возрождаем всех бойцов T и CT (выжившие в своём собственном теле сохраняют оружие и броню!)
	local aliveTs = {}
	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and self:IsCSSFighter(ply) then
			ply.SpawnAsDeadMidRound = nil
			ply.BotTakeoverSnapshot = nil
			if ply:Alive() and ply:GetNWString("CSS_ControlledBot", "") == "" then
				ply.KeepGearOnRoundRespawn = true
			end
			ply:SetNWString("CSS_ControlledBot", "")
			ply:UnSpectate()
			-- Снимаем старую C4 перед новой раздачей
			if ply:HasWeapon("weapon_css_c4") then
				ply:StripWeapon("weapon_css_c4")
			end
			ply:Spawn()
			if ply:Team() == TEAM_TERRORIST then
				table.insert(aliveTs, ply)
			end
		end
	end

	-- Выдаём C4 случайному Террористу (ТОЛЬКО если на карте есть точки закладки бомбы A/B)!
	if #aliveTs > 0 and self:MapHasBombTargets() then
		local carrier = aliveTs[math.random(#aliveTs)]
		if IsValid(carrier) then
			carrier:Give("weapon_css_c4")
			if not carrier:IsBot() then
				carrier:PrintMessage(HUD_PRINTCENTER, "У вас взрывчатка C4! Заложите её на точке A или B.")
			end
		end
	end

	if self.BroadcastBombsitePositions then
		self:BroadcastBombsitePositions()
	end

	if self.OnBotRoundStart then
		self:OnBotRoundStart()
	end

	-- Закупка для ботов в начале раунда
	timer.Simple(0.4, function()
		if not GAMEMODE then return end
		for _, bot in ipairs(player.GetBots()) do
			if IsValid(bot) and bot:Alive() and GAMEMODE:IsCSSFighter(bot) then
				GAMEMODE:PerformAutoBuy(bot)
				if GAMEMODE.EquipBestBotWeapon then
					GAMEMODE:EquipBestBotWeapon(bot)
				end
			end
		end
	end)

	self:BroadcastBombsitePositions()
	self:SendRoundBanner("РАУНД " .. roundNum, freeze > 0 and "Приготовьтесь и закупите снаряжение [B]" or "В БОЙ!", WIN_NONE)
end

function GM:EndRound(winnerTeam, reasonCode, title, subtitle, radioSnd)
	if GetGlobalInt("CSS_RoundState", ROUND_WAITING) == ROUND_POST then return end

	SetGlobalInt("CSS_RoundState", ROUND_POST)
	SetGlobalFloat("CSS_RoundEndTime", CurTime() + 5.0)

	if winnerTeam == TEAM_TERRORIST or winnerTeam == TEAM_CT then
		team.AddScore(winnerTeam, 1)
		self:PayRoundEndEconomy(winnerTeam, reasonCode)
	end

	self:SendRoundBanner(title, subtitle, winnerTeam)
	if radioSnd then
		self:PlayGlobalRadio(radioSnd)
	end
end

function GM:OnBombPlanted(planter, c4Ent)
	SetGlobalBool("CSS_BombPlanted", true)
	SetGlobalFloat("CSS_BombExplodeAt", c4Ent:GetExplodeTime())
	-- Таймер раунда переключается на отсчёт C4!
	SetGlobalFloat("CSS_RoundEndTime", c4Ent:GetExplodeTime())

	if IsValid(planter) and planter:IsPlayer() then
		self:AddPlayerMoney(planter, 300, "Закладка C4")
	end

	self:SendRoundBanner("БОМБА ЗАЛОЖЕНА!", "У спецназа есть " .. math.floor(GetConVar("css_c4timer"):GetFloat()) .. " сек. на разминирование!", TEAM_TERRORIST)
	self:PlayGlobalRadio("radio/bombpl.wav")

	if self.OnBotBombPlanted then
		self:OnBotBombPlanted(c4Ent)
	end
end

function GM:OnBombDefused(defuser, c4Ent)
	SetGlobalBool("CSS_BombPlanted", false)
	if IsValid(defuser) and defuser:IsPlayer() then
		self:AddPlayerMoney(defuser, 300, "Разминирование C4")
	end

	if GetConVar("css_rounds_enabled"):GetBool() then
		self:EndRound(TEAM_CT, "bomb_defused", "СПЕЦНАЗ ПОБЕДИЛ!", "Бомба C4 успешно обезврежена!", "radio/bombdef.wav")
	else
		self:SendRoundBanner("БОМБА ОБЕЗВРЕЖЕНА!", IsValid(defuser) and ("Сапёр: " .. defuser:Nick()) or "", TEAM_CT)
		self:PlayGlobalRadio("radio/bombdef.wav")
	end
end

function GM:OnBombExploded(c4Ent)
	SetGlobalBool("CSS_BombPlanted", false)
	if GetConVar("css_rounds_enabled"):GetBool() then
		self:EndRound(TEAM_TERRORIST, "bomb_exploded", "ТЕРРОРИСТЫ ПОБЕДИЛИ!", "Цель уничтожена взрывом C4!", "radio/terwin.wav")
	end
end

function GM:OnHostageRescued(rescuer, hostageEnt)
	if IsValid(rescuer) and rescuer:IsPlayer() then
		self:AddPlayerMoney(rescuer, 1000, "Спасение заложника")
	end
	self:PlayGlobalRadio("radio/rescued.wav")

	-- Проверяем, остались ли ещё не спасённые заложники
	local remaining = 0
	for _, h in ipairs(ents.FindByClass("ent_css_hostage")) do
		if IsValid(h) and not h:GetRescued() then
			remaining = remaining + 1
		end
	end

	if remaining == 0 and GetConVar("css_rounds_enabled"):GetBool() then
		self:EndRound(TEAM_CT, "hostages_rescued", "СПЕЦНАЗ ПОБЕДИЛ!", "Все заложники спасены!", "radio/ctwin.wav")
	end
end

function GM:CheckRoundWinConditions()
	if not GetConVar("css_rounds_enabled"):GetBool() then return end

	local state = GetGlobalInt("CSS_RoundState", ROUND_WAITING)
	if state ~= ROUND_ACTIVE and state ~= ROUND_FREEZE then return end

	-- Если живой человек только что погиб (< 4.5 сек назад) и сейчас кликает ЛКМ для респавна,
	-- не обрываем раунд мгновенно за 0.1 сек, чтобы игрок мог спокойно возродиться по клику!
	local now = CurTime()
	local humanPendingT, humanPendingCT = false, false
	for _, p in ipairs(player.GetHumans()) do
		if IsValid(p) and not p:Alive() and (now - (p.DeathTime or 0)) < 4.5 then
			if p:Team() == TEAM_TERRORIST then humanPendingT = true end
			if p:Team() == TEAM_CT then humanPendingCT = true end
		end
	end

	local totalT  = #team.GetPlayers(TEAM_TERRORIST)
	local totalCT = #team.GetPlayers(TEAM_CT)

	-- Если оба состава укомплектованы (хотя бы 1v1), проверяем элиминацию!
	if totalT >= 1 and totalCT >= 1 then
		local aliveT  = self:GetAliveFighters(TEAM_TERRORIST)
		local aliveCT = self:GetAliveFighters(TEAM_CT)
		local bombPlanted = GetGlobalBool("CSS_BombPlanted", false)

		if aliveT == 0 and aliveCT == 0 and not bombPlanted and not humanPendingT and not humanPendingCT then
			self:EndRound(WIN_DRAW, "draw", "НИЧЬЯ В РАУНДЕ!", "Обе команды уничтожены одновременно.", "radio/rounddraw.wav")
			return
		end

		if aliveCT == 0 and not humanPendingCT then
			self:EndRound(TEAM_TERRORIST, "elimination", "ТЕРРОРИСТЫ ПОБЕДИЛИ!", "Весь отряд спецназа уничтожен.", "radio/terwin.wav")
			return
		end

		-- Внимание: как в настоящей CS:S, если бомба УЖЕ заложена, гибель всех Т НЕ приносит победу CT — надо обезвредить C4!
		if aliveT == 0 and not bombPlanted and not humanPendingT then
			self:EndRound(TEAM_CT, "elimination", "СПЕЦНАЗ ПОБЕДИЛ!", "Все террористы нейтрализованы.", "radio/ctwin.wav")
			return
		end
	elseif (totalT + totalCT) >= 1 then
		local aliveAny = self:GetAliveFighters(TEAM_TERRORIST) + self:GetAliveFighters(TEAM_CT)
		if aliveAny == 0 and not GetGlobalBool("CSS_BombPlanted", false) and not humanPendingT and not humanPendingCT then
			self:EndRound(WIN_DRAW, "solo_reset", "ПЕРЕЗАПУСК РАУНДА", "Тренировочный режим", nil)
		end
	end
end

-- Главный тик таймера раундов (раз в 0.25 сек)
timer.Create("CSS_RoundStateTicker", 0.25, 0, function()
	local gm = GAMEMODE
	if not gm or not gm.StartNewRound then return end

	if not GetConVar("css_rounds_enabled"):GetBool() then
		if GetGlobalInt("CSS_RoundState", ROUND_WAITING) ~= ROUND_WAITING then
			SetGlobalInt("CSS_RoundState", ROUND_WAITING)
		end
		return
	end

	local fighters = #team.GetPlayers(TEAM_TERRORIST) + #team.GetPlayers(TEAM_CT)
	local state = GetGlobalInt("CSS_RoundState", ROUND_WAITING)
	local now = CurTime()

	if fighters == 0 then
		if state ~= ROUND_WAITING then
			SetGlobalInt("CSS_RoundState", ROUND_WAITING)
		end
		return
	end

	if state == ROUND_WAITING then
		gm:StartNewRound()
		return
	end

	local endTime = GetGlobalFloat("CSS_RoundEndTime", 0)

	if state == ROUND_FREEZE and now >= endTime then
		SetGlobalInt("CSS_RoundState", ROUND_ACTIVE)
		SetGlobalFloat("CSS_RoundActiveStart", now)
		SetGlobalFloat("CSS_RoundEndTime", now + math.max(20, GetConVar("css_roundtime"):GetFloat()))

		local startLines = { "radio/letsgo.wav", "radio/locknload.wav", "radio/moveout.wav" }
		gm:PlayGlobalRadio(startLines[math.random(#startLines)])
		return
	end

	if state == ROUND_ACTIVE and not GetGlobalBool("CSS_BombPlanted", false) and now >= endTime then
		-- Истечение времени раунда: на картах заложников побеждают Т, на de_ / прочих — Спецназ (CT)
		if gm:MapHasHostages() and not gm:MapHasBombTargets() then
			gm:EndRound(TEAM_TERRORIST, "time_expired_cs", "ТЕРРОРИСТЫ ПОБЕДИЛИ!", "Спецназ не успел вывести заложников.", "radio/terwin.wav")
		else
			gm:EndRound(TEAM_CT, "time_expired_de", "СПЕЦНАЗ ПОБЕДИЛ!", "Время вышло — объекты защищены!", "radio/ctwin.wav")
		end
		return
	end

	if state == ROUND_POST and now >= endTime then
		gm:StartNewRound()
	end
end)

-- Блокировка респавна посреди раунда CS:S + Режим камеры наблюдения за живыми бойцами!
local function GetAliveSpectateTargets(ply)
	local sameTeam = {}
	local others   = {}
	for _, p in ipairs(player.GetAll()) do
		if IsValid(p) and p ~= ply and p:Alive() and GAMEMODE:IsCSSFighter(p) then
			if p:Team() == ply:Team() then
				table.insert(sameTeam, p)
			else
				table.insert(others, p)
			end
		end
	end
	if #sameTeam > 0 then return sameTeam end
	return others
end

local function CycleSpectateTarget(ply, step)
	local list = GetAliveSpectateTargets(ply)
	if #list == 0 then
		ply:Spectate(OBS_MODE_ROAMING)
		return
	end
	ply.SpecIdx = ((ply.SpecIdx or 1) - 1 + step) % #list + 1
	local target = list[ply.SpecIdx]
	if IsValid(target) then
		if ply:GetObserverMode() == OBS_MODE_NONE or ply:GetObserverMode() == OBS_MODE_ROAMING then
			ply:Spectate(OBS_MODE_CHASE)
		end
		ply:SpectateEntity(target)
	end
end

-- Поиск доступного живого бота для перехвата управления (работает и после смерти, и из меню TAB/C!)
function GM:FindControllableAlliedBot(ply)
	if not IsValid(ply) or ply:IsBot() then return nil end

	local myTeam = ply:Team()
	local obs = ply:GetObserverTarget()
	if IsValid(obs) and obs:IsPlayer() and obs:IsBot() and obs:Alive() then
		if obs:Team() == myTeam or not self:IsCSSFighter(ply) then
			return obs
		end
	end

	local bestBot, bestHP = nil, -1
	for _, b in ipairs(player.GetBots()) do
		if IsValid(b) and b:Alive() and b:Team() == myTeam then
			if b:Health() > bestHP then
				bestHP  = b:Health()
				bestBot = b
			end
		end
	end

	-- Бойцы T/CT перехватывают ТОЛЬКО ботов СВОЕЙ команды — раньше, если живых ботов своей команды
	-- не было, мёртвый боец вселялся в ЛЮБОГО бота и внезапно оказывался во ВРАЖЕСКОЙ команде
	-- («респавнюсь — и меня кидает в другую команду»)! Вселение в любого бота карты остаётся
	-- только у Строителей Sandbox / Наблюдателей — как и было задумано для Sandbox.
	if not IsValid(bestBot) and not self:IsCSSFighter(ply) then
		for _, b in ipairs(player.GetBots()) do
			if IsValid(b) and b:Alive() and self:IsCSSFighter(b) then
				if b:Health() > bestHP then
					bestHP  = b:Health()
					bestBot = b
				end
			end
		end
	end

	return bestBot
end

-- Бесшовный перехват управления ботом по [E] / «Рука» / кнопке в TAB и C (работает и мёртвым, и живым!)
function GM:TryTakeOverBot(ply, preferredBot)
	if not IsValid(ply) or ply:IsBot() then return false end

	if (ply.NextBotTakeoverTry or 0) > CurTime() then return false end
	ply.NextBotTakeoverTry = CurTime() + 0.45

	local bot = (IsValid(preferredBot) and preferredBot:IsBot() and preferredBot:Alive())
		and preferredBot or self:FindControllableAlliedBot(ply)

	if not IsValid(bot) then
		ply:PrintMessage(HUD_PRINTCENTER, "На карте сейчас нет живых ботов для перехвата управления!")
		return false
	end

	-- Если игрок был в Строителях / Наблюдателях или другой команде — автоматически переводим за команду этого бота
	if ply:Team() ~= bot:Team() then
		ply:SetTeam(bot:Team())
	end

	local wepSnap = {}
	local activeWep = bot:GetActiveWeapon()
	local activeCls = IsValid(activeWep) and activeWep:GetClass() or "weapon_css_knife"

	for _, w in ipairs(bot:GetWeapons()) do
		if IsValid(w) then
			local aType = w:GetPrimaryAmmoType()
			table.insert(wepSnap, {
				class     = w:GetClass(),
				clip1     = w:Clip1(),
				ammoType  = aType,
				ammoCount = (aType and aType >= 0) and bot:GetAmmoCount(aType) or 0,
				silenced  = (w.GetSilenced and w:GetSilenced()) or false,
				burst     = (w.GetBurstMode and w:GetBurstMode()) or false,
			})
		end
	end

	local botEye = bot.AI_ViewAngles or bot:EyeAngles()
	local snap = {
		botName     = bot:Nick(),
		pos         = bot:GetPos(),
		ang         = Angle(math.Clamp(botEye.p, -25, 25), botEye.y, 0),
		model       = bot:GetModel(),
		hp          = math.max(1, bot:Health()),
		armor       = self:GetPlayerKevlar(bot),
		helmet      = bot:GetNWBool("CSS_HasHelmet", false),
		defuser     = bot:GetNWBool("CSS_HasDefuser", false),
		nvg         = bot:GetNWBool("CSS_HasNVG", false),
		activeClass = activeCls,
		weps        = wepSnap,
		spawnPos    = bot.CSSSpawnPos or bot:GetPos(),
	}

	-- Если игрок нажал «Играть за бота» будучи живым — тихо освобождаем его прежнее тело без ложной записи в киллфид
	if ply:Alive() then
		ply.SuppressCSSDeathEvent = true
		ply:StripWeapons()
		ply:KillSilent()
	end

	-- Тихо переводим бота в наблюдение ДО спавна игрока, чтобы их хитбоксы не столкнулись на одной точке
	bot.SuppressCSSDeathEvent = true
	bot:SetNWBool("CSS_IsPlanting", false)
	bot:SetNWBool("CSS_IsDefusing", false)
	bot:StripWeapons()
	bot:KillSilent()
	bot.DeathTime = CurTime()

	ply.SpawnAsDeadMidRound = nil
	ply.KeepGearOnRoundRespawn = nil
	ply.BotTakeoverSnapshot = snap
	ply:UnSpectate()
	ply:Spawn()

	ply:EmitSound("buttons/blip1.wav", 65, 108)
	ply:PrintMessage(HUD_PRINTCENTER, "Вы взяли под управление бота «" .. snap.botName .. "»!")
	PrintMessage(HUD_PRINTTALK, string.format("[CS:S] %s взял под управление бота «%s».", ply:Nick(), snap.botName))
	return true
end

concommand.Add("css_takeover_bot", function(ply)
	if IsValid(ply) and GAMEMODE and GAMEMODE.TryTakeOverBot then
		GAMEMODE:TryTakeOverBot(ply)
	end
end)

-- Мгновенное возрождение по клику ЛКМ / Пробел.
-- НОВОЕ ПРАВИЛО (по просьбе игроков): возрождение по любой клавише доступно ТОЛЬКО команде
-- «Строители Sandbox» (TEAM_BUILD)! Бойцы T/CT в раундовом режиме ждут конца раунда;
-- мгновенный респавн бойцов остаётся только в Deathmatch (css_rounds_enabled 0).
function GM:RespawnHumanPlayerNow(ply)
	if not IsValid(ply) or ply:IsBot() or ply:Alive() then return false end
	if ply:Team() == TEAM_SPECTATOR then
		ply:PrintMessage(HUD_PRINTCENTER, "Выберите команду [M] / [TAB], чтобы вступить в игру!")
		return false
	end
	if (CurTime() - (ply.DeathTime or 0)) < 0.70 then return false end

	local roundsOn = GetConVar("css_rounds_enabled"):GetBool()
	if ply:Team() ~= TEAM_BUILD and roundsOn then
		if (ply.NextRespawnDenyMsg or 0) < CurTime() then
			ply.NextRespawnDenyMsg = CurTime() + 2.2
			ply:PrintMessage(HUD_PRINTCENTER, "В режиме раундов ждите конца раунда! [E] — играть за бота своей команды.")
			ply:PrintMessage(HUD_PRINTTALK, "[CS:S] Мгновенный респавн по клавише доступен только команде «Строители Sandbox»!")
		end
		return false
	end

	ply.SpawnAsDeadMidRound = nil
	ply.KeepGearOnRoundRespawn = nil
	ply.CSS_DeathCamDone = nil
	ply:UnSpectate()
	ply:Spawn()
	return true
end

concommand.Add("css_respawn", function(ply)
	if IsValid(ply) and GAMEMODE and GAMEMODE.RespawnHumanPlayerNow then
		GAMEMODE:RespawnHumanPlayerNow(ply)
	end
end)

function GM:PlayerDeathThink(ply)
	if not IsValid(ply) then return false end

	local roundsOn = GetConVar("css_rounds_enabled"):GetBool()
	local state = GetGlobalInt("CSS_RoundState", ROUND_WAITING)

	-- Боты в раундовом режиме ждут нового раунда, а ЖИВОЙ ИГРОК всегда может возродиться по клику ЛКМ / Пробел ИЛИ взять бота по [E]!
	if ply:IsBot() then
		if roundsOn and self:IsCSSFighter(ply) and state ~= ROUND_WAITING then
			return false
		end
		if (CurTime() - (ply.DeathTime or 0)) >= 2.0 then
			ply:UnSpectate()
			ply:Spawn()
		end
		return false
	end

	local deathTime = ply.DeathTime or 0
	local elapsed   = CurTime() - deathTime

	-- 1. Клавиша [E] / «Рука» (IN_USE) — перехват живого бота!
	if elapsed >= 0.45 and (ply:KeyPressed(IN_USE) or ply:KeyDown(IN_USE)) then
		if self:TryTakeOverBot(ply) then
			return false
		end
	end

	-- 2. Клик ЛКМ (IN_ATTACK) или ПРОБЕЛ (IN_JUMP) — обычное возрождение игрока как в стандартном GMod!
	if elapsed >= 0.75 and (ply:KeyPressed(IN_ATTACK) or ply:KeyPressed(IN_JUMP)) then
		if self:RespawnHumanPlayerNow(ply) then
			return false
		end
	end

	-- 3. Пока игрок не нажал ЛКМ — плавная камера смерти от 3-го лица и переключение наблюдения по ПКМ (IN_ATTACK2)
	if not ply.CSS_DeathCamDone then
		if elapsed < 2.2 then
			local rag = ply:GetRagdollEntity()
			if ply:GetObserverMode() == OBS_MODE_NONE then
				ply:Spectate(OBS_MODE_CHASE)
				if IsValid(rag) then
					ply:SpectateEntity(rag)
				end
			end
			return false
		end

		ply.CSS_DeathCamDone = true
		local list = GetAliveSpectateTargets(ply)
		if #list > 0 then
			local refPos = ply.CSS_DeathPos or ply:GetPos()
			local bestIdx, bestDist = 1, 1e18
			for i, cand in ipairs(list) do
				if IsValid(cand) then
					local d = cand:GetPos():DistToSqr(refPos)
					if d < bestDist then
						bestDist = d
						bestIdx = i
					end
				end
			end
			ply.SpecIdx = bestIdx
			ply:Spectate(OBS_MODE_CHASE)
			ply:SpectateEntity(list[bestIdx])
		else
			ply:Spectate(OBS_MODE_ROAMING)
		end
		return false
	end

	if ply:GetObserverMode() == OBS_MODE_NONE then
		ply.SpecIdx = 1
		ply:Spectate(OBS_MODE_CHASE)
		CycleSpectateTarget(ply, 0)
	else
		local curTarget = ply:GetObserverTarget()
		if ply:GetObserverMode() ~= OBS_MODE_ROAMING and (not IsValid(curTarget) or not curTarget:IsPlayer() or not curTarget:Alive()) then
			CycleSpectateTarget(ply, 1)
		end

		if ply:KeyPressed(IN_ATTACK2) then
			CycleSpectateTarget(ply, 1)
		end
	end

	return false
end

concommand.Add("css_restart_round", function(ply)
	if IsValid(ply) and not ply:IsAdmin() then return end
	for _, p in ipairs(player.GetAll()) do
		p.KeepGearOnRoundRespawn = nil
		GAMEMODE:SetPlayerMoney(p, GetConVar("css_startmoney"):GetInt())
		GAMEMODE:SetPlayerKevlar(p, 0)
		p:SetNWBool("CSS_HasHelmet", false)
		p:SetNWBool("CSS_HasDefuser", false)
	end
	SetGlobalInt("CSS_RoundNumber", 0)
	team.SetScore(TEAM_TERRORIST, 0)
	team.SetScore(TEAM_CT, 0)
	GAMEMODE.LossStreak[TEAM_TERRORIST] = 0
	GAMEMODE.LossStreak[TEAM_CT] = 0
	GAMEMODE:StartNewRound()
end)
