AddCSLuaFile("shared.lua")
AddCSLuaFile("sh_movement.lua")
AddCSLuaFile("sh_animations.lua")
AddCSLuaFile("cl_init.lua")
AddCSLuaFile("cl_hud.lua")
AddCSLuaFile("cl_buymenu.lua")
AddCSLuaFile("cl_teamselect.lua")
AddCSLuaFile("cl_scoreboard.lua")
AddCSLuaFile("cl_aimassist.lua")

include("shared.lua")
include("sv_economy.lua")
include("sv_map.lua")
include("sv_combat.lua")
include("sv_buy.lua")
include("sv_rounds.lua")
include("sv_sandbox.lua")
include("sv_bots.lua")

util.AddNetworkString("CSS_JoinTeam")
util.AddNetworkString("CSS_OpenTeamMenu")
util.AddNetworkString("CSS_AdminQuickCmd")
util.AddNetworkString("CSS_AmmoScavenged")

function GM:InitPostEntity()
	self:CallBase("InitPostEntity")
	if CSS_CFG and CSS_CFG.PrecacheAllModels then
		CSS_CFG.PrecacheAllModels()
	end
	SetGlobalInt("CSS_RoundState", ROUND_WAITING)
	SetGlobalInt("CSS_RoundNumber", 0)
	self:LoadCustomMapLayout()
end

function GM:PostCleanupMap()
	self:CallBase("PostCleanupMap")
	self:LoadCustomMapLayout()
end

function GM:PlayerInitialSpawn(ply)
	self:CallBase("PlayerInitialSpawn", ply)

	self:SetPlayerMoney(ply, GetConVar("css_startmoney"):GetInt())
	ply:SetNWBool("CSS_HasHelmet", false)
	ply:SetNWBool("CSS_HasDefuser", false)
	ply:SetNWBool("CSS_HasNVG", false)
	ply:SetNWBool("CSS_NVGActive", false)
	ply:SetNWFloat("CSS_Stamina", 100)

	local tCount = #team.GetPlayers(TEAM_TERRORIST)
	local ctCount = #team.GetPlayers(TEAM_CT)
	local assign = (tCount <= ctCount) and TEAM_TERRORIST or TEAM_CT

	if ply:IsBot() then
		if self.PendingBotTeam == TEAM_TERRORIST or self.PendingBotTeam == TEAM_CT then
			assign = self.PendingBotTeam
		end
		ply:SetTeam(assign)
		local models = CSS_CFG.TeamModels[assign]
		ply.CSSChosenModel = models[math.random(#models)].model

		-- Если раунд уже давно идёт и в обеих командах есть живые бойцы — бот ждёт следующего раунда, иначе сразу закупается!
		local st = GetGlobalInt("CSS_RoundState", ROUND_WAITING)
		local elapsed = CurTime() - GetGlobalFloat("CSS_RoundActiveStart", CurTime())
		if GetConVar("css_rounds_enabled"):GetBool()
			and (st == ROUND_POST or (st == ROUND_ACTIVE and elapsed > 12 and self:GetAliveFighters(TEAM_TERRORIST) > 0 and self:GetAliveFighters(TEAM_CT) > 0)) then
			ply.SpawnAsDeadMidRound = true
		else
			timer.Simple(0.35, function()
				if IsValid(ply) and ply:Alive() and GAMEMODE then
					GAMEMODE:PerformAutoBuy(ply)
					if GAMEMODE.EquipBestBotWeapon then
						GAMEMODE:EquipBestBotWeapon(ply)
					end
				end
			end)
		end
	else
		-- По умолчанию ставим в команду с меньшим числом игроков и открываем окно выбора стороны CS:S!
		ply:SetTeam(assign)
		local models = CSS_CFG.TeamModels[assign]
		ply.CSSChosenModel = models[math.random(#models)].model

		timer.Simple(0.5, function()
			if IsValid(ply) then
				GAMEMODE:BroadcastBombsitePositions(ply)
				if GAMEMODE.BroadcastDominations then
					GAMEMODE:BroadcastDominations(ply)
				end
				net.Start("CSS_OpenTeamMenu")
				net.Send(ply)
			end
		end)
	end
end

local SpawnHullMins = Vector(-16, -16, 0)
local SpawnHullMaxs = Vector(16, 16, 72)

-- Выталкивание из стен и точная посадка на пол (исправляет висящие в стене info_player_counterterrorist на de_dust2!)
function GM:SanitizeFighterSpawnPos(ply, basePos)
	if not IsValid(ply) then return end
	local origin = basePos or ply:GetPos()

	local function TryCandidate(testPos, checkPlayers)
		local trStart = util.TraceHull({
			start  = testPos,
			endpos = testPos,
			mins   = SpawnHullMins,
			maxs   = SpawnHullMaxs,
			mask   = MASK_PLAYERSOLID_BRUSHONLY
		})
		if trStart.StartSolid or trStart.AllSolid then return nil end

		local trDown = util.TraceHull({
			start  = testPos,
			endpos = testPos - Vector(0, 0, 260),
			mins   = SpawnHullMins,
			maxs   = SpawnHullMaxs,
			mask   = MASK_PLAYERSOLID_BRUSHONLY
		})
		local floorPos = trDown.Hit and (trDown.HitPos + Vector(0, 0, 2)) or testPos

		local trFloorCheck = util.TraceHull({
			start  = floorPos,
			endpos = floorPos,
			mins   = SpawnHullMins,
			maxs   = SpawnHullMaxs,
			mask   = MASK_PLAYERSOLID_BRUSHONLY
		})
		if trFloorCheck.StartSolid or trFloorCheck.AllSolid then return nil end

		if checkPlayers then
			for _, other in ipairs(player.GetAll()) do
				if IsValid(other) and other ~= ply and other:Alive() then
					local op = other:GetPos()
					local dx, dy = floorPos.x - op.x, floorPos.y - op.y
					if (dx * dx + dy * dy) < (34 * 34) and math.abs(floorPos.z - op.z) < 68 then
						return nil
					end
				end
			end
		end

		return floorPos
	end

	local zShifts = { 0, -28, -56, -84, 18 }
	local radii   = { 0, 28, 52, 78 }

	for _, checkPly in ipairs({ true, false }) do
		for _, dz in ipairs(zShifts) do
			for _, r in ipairs(radii) do
				if r == 0 then
					local res = TryCandidate(origin + Vector(0, 0, dz), checkPly)
					if res then
						ply:SetPos(res)
						ply:SetLocalVelocity(vector_origin)
						return res
					end
				else
					for dirIdx = 0, 7 do
						local ang = math.rad(dirIdx * 45)
						local cand = origin + Vector(math.cos(ang) * r, math.sin(ang) * r, dz)
						local res = TryCandidate(cand, checkPly)
						if res then
							ply:SetPos(res)
							ply:SetLocalVelocity(vector_origin)
							return res
						end
					end
				end
			end
		end
	end

	-- Крайний резерв: ищем любую чистую точку спавна своей фракции на полу
	local t = ply:Team()
	local clsList = (t == TEAM_CT)
		and { "ent_css_spawn_ct", "info_player_counterterrorist" }
		or  { "ent_css_spawn_t", "info_player_terrorist" }

	for _, cls in ipairs(clsList) do
		for _, sp in ipairs(ents.FindByClass(cls)) do
			if IsValid(sp) then
				local res = TryCandidate(sp:GetPos(), false)
				if res then
					ply:SetPos(res)
					ply:SetLocalVelocity(vector_origin)
					return res
				end
			end
		end
	end
end

function GM:PlayerSelectSpawn(ply, transition)
	local t = ply:Team()
	local candidates = {}

	if t == TEAM_TERRORIST then
		candidates = ents.FindByClass("ent_css_spawn_t")
		if #candidates == 0 then candidates = ents.FindByClass("info_player_terrorist") end
	elseif t == TEAM_CT then
		candidates = ents.FindByClass("ent_css_spawn_ct")
		if #candidates == 0 then candidates = ents.FindByClass("info_player_counterterrorist") end
	end

	if #candidates > 0 then
		-- Предпочитаем точки спавна, которые НЕ пересекают браш стены (важно для CT-спавна de_dust2!) и свободны от союзников
		local fallbackValid = nil
		for _, sp in RandomPairs(candidates) do
			if IsValid(sp) then
				local spPos = sp:GetPos()
				local trWall = util.TraceHull({
					start  = spPos,
					endpos = spPos,
					mins   = SpawnHullMins,
					maxs   = SpawnHullMaxs,
					mask   = MASK_PLAYERSOLID_BRUSHONLY
				})
				if not trWall.StartSolid then
					fallbackValid = fallbackValid or sp
					local blocked = false
					for _, other in ipairs(player.GetAll()) do
						if IsValid(other) and other ~= ply and other:Alive() and other:GetPos():DistToSqr(spPos) < (40 * 40) then
							blocked = true
							break
						end
					end
					if not blocked then
						return sp
					end
				end
			end
		end
		return fallbackValid or candidates[math.random(#candidates)]
	end

	return self:CallBase("PlayerSelectSpawn", ply, transition)
end

function GM:PlayerSetModel(ply)
	local t = ply:Team()
	if t == TEAM_TERRORIST or t == TEAM_CT then
		local list = CSS_CFG.TeamModels[t]
		local chosen = ply.CSSChosenModel
		local validForTeam = false
		if chosen then
			for _, m in ipairs(list) do
				if m.model == chosen and CSS_CFG.IsModelAvailable(m.model) then
					validForTeam = true
					break
				end
			end
		end

		if not validForTeam then
			local available = {}
			for _, m in ipairs(list) do
				if CSS_CFG.IsModelAvailable(m.model) then
					table.insert(available, m.model)
				end
			end
			if #available > 0 then
				chosen = available[math.random(#available)]
			else
				chosen = (t == TEAM_TERRORIST) and "models/player/phoenix.mdl" or "models/player/urban.mdl"
			end
			ply.CSSChosenModel = chosen
		end

		util.PrecacheModel(chosen)
		ply:SetModel(chosen)
		ply:SetupHands()
		return
	end

	self:CallBase("PlayerSetModel", ply)
	ply:SetupHands()
end

-- Оригинальные перчатки спецназа/террористов CS:S от первого лица!
function GM:PlayerSetHandsModel(ply, ent)
	if self:IsCSSFighter(ply) and CSS_CFG.IsModelAvailable("models/weapons/c_arms_cstrike.mdl") then
		ent:SetModel("models/weapons/c_arms_cstrike.mdl")
		ent:SetSkin(0)
		ent:SetBodyGroups("00000000")
		return
	end
	self:CallBase("PlayerSetHandsModel", ply, ent)
end

function GM:PlayerSpawn(ply, transition)
	if ply:Team() == TEAM_SPECTATOR then
		self:PlayerSpawnAsSpectator(ply)
		return
	end

	if ply.SpawnAsDeadMidRound and self:IsCSSFighter(ply) then
		ply.SpawnAsDeadMidRound = nil
		ply:StripWeapons()
		ply:KillSilent()
		return
	end

	-- Сохраняем инвентарь, если боец выжил в прошлом раунде CS:S!
	local savedWeps = nil
	local savedArmor = 0
	local savedHelmet = false
	local savedDefuser = false
	local savedNVG = false

	if ply.KeepGearOnRoundRespawn and self:IsCSSFighter(ply) then
		savedWeps = {}
		for _, w in ipairs(ply:GetWeapons()) do
			if IsValid(w) then
				local cls = w:GetClass()
				if cls ~= "weapon_css_c4" then
					table.insert(savedWeps, {
						class = cls,
						clip1 = w:Clip1(),
						ammoType = w:GetPrimaryAmmoType(),
						ammoCount = (w:GetPrimaryAmmoType() >= 0) and ply:GetAmmoCount(w:GetPrimaryAmmoType()) or 0,
						silenced = w.GetSilenced and w:GetSilenced() or false
					})
				end
			end
		end
		savedArmor = self:GetPlayerKevlar(ply)
		savedHelmet = ply:GetNWBool("CSS_HasHelmet", false)
		savedDefuser = ply:GetNWBool("CSS_HasDefuser", false)
		savedNVG = ply:GetNWBool("CSS_HasNVG", false)
	end
	ply.KeepGearOnRoundRespawn = nil

	ply:UnSpectate()
	ply.CSS_DeathCamDone = nil
	ply:DrawViewModel(true)
	ply:DrawWorldModel(true)
	player_manager.SetPlayerClass(ply, "player_sandbox")

	self:CallBase("PlayerSpawn", ply, transition)

	-- Принудительно закрепляем скин фракции CS:S, чтобы player_sandbox никогда не ставил модельку Кляйнера/ГМода!
	if self:IsCSSFighter(ply) then
		self:PlayerSetModel(ply)
	end

	ply.CSS_StamVal = 100
	ply.CSS_LastSyncedStam = 100
	ply:SetNWFloat("CSS_Stamina", 100)
	self:SetPlayerKevlar(ply, 0)
	ply:SetCollisionGroup(COLLISION_GROUP_PASSABLE_DOOR) -- Не застреваем в союзниках на спавне
	ply:SetWalkSpeed(250)
	ply:SetRunSpeed(250)
	ply:SetCrouchedWalkSpeed(0.34)
	ply:SetJumpPower(200)

	-- Бесшовный перехват управления союзным ботом (CS:GO/CS:S Bot Takeover):
	local takeover = ply.BotTakeoverSnapshot
	ply.BotTakeoverSnapshot = nil
	if takeover and self:IsCSSFighter(ply) then
		if takeover.model and takeover.model ~= "" then
			ply:SetModel(takeover.model)
			ply:SetupHands()
		end
		ply:SetPos(takeover.pos)
		ply:SetEyeAngles(takeover.ang)
		ply:SetLocalVelocity(vector_origin)
		ply:SetHealth(math.Clamp(takeover.hp or 100, 1, 100))
		ply:StripWeapons()
		ply:RemoveAllAmmo()
		for _, info in ipairs(takeover.weps or {}) do
			local w = ply:Give(info.class, true)
			if IsValid(w) then
				if info.clip1 and info.clip1 >= 0 then w:SetClip1(info.clip1) end
				if info.silenced and w.SetSilenced then
					w:SetSilenced(true)
					if w.UpdateSilencerWorldModel then w:UpdateSilencerWorldModel() end
				end
				if info.burst and w.SetBurstMode then
					w:SetBurstMode(true)
				end
			end
			if info.ammoType and info.ammoType >= 0 then
				ply:SetAmmo(info.ammoCount or 0, info.ammoType)
			end
		end
		if not ply:HasWeapon("weapon_css_knife") then
			ply:Give("weapon_css_knife")
		end
		if self:CanUseSandboxTools(ply) and not ply:IsBot() then
			self:GiveSandboxToolsOnly(ply)
		end
		self:SetPlayerKevlar(ply, takeover.armor or 0)
		ply:SetNWBool("CSS_HasHelmet", takeover.helmet == true)
		ply:SetNWBool("CSS_HasDefuser", takeover.defuser == true)
		ply:SetNWBool("CSS_HasNVG", takeover.nvg == true)
		ply:SetNWString("CSS_ControlledBot", takeover.botName or "BOT")
		if takeover.activeClass and ply:HasWeapon(takeover.activeClass) then
			ply:SelectWeapon(takeover.activeClass)
		end
		ply.CSSSpawnPos = takeover.spawnPos or takeover.pos
		return
	end

	ply:SetNWString("CSS_ControlledBot", "")

	-- Гарантируем посадку на твёрдый пол без зависаний в воздухе и стенах (особенно на CT-спавне de_dust2!)
	if self:IsCSSFighter(ply) and self.SanitizeFighterSpawnPos then
		self:SanitizeFighterSpawnPos(ply, ply:GetPos())
	end
	ply.CSSSpawnPos = ply:GetPos()

	if savedWeps and #savedWeps > 0 then
		ply:StripWeapons()
		for _, info in ipairs(savedWeps) do
			local w = ply:Give(info.class, true)
			if IsValid(w) then
				if info.clip1 and info.clip1 >= 0 then w:SetClip1(info.clip1) end
				if info.silenced and w.SetSilenced then
					w:SetSilenced(true)
					if w.UpdateSilencerWorldModel then w:UpdateSilencerWorldModel() end
				end
			end
			if info.ammoType and info.ammoType >= 0 then
				ply:SetAmmo(info.ammoCount, info.ammoType)
			end
		end
		if not ply:HasWeapon("weapon_css_knife") then
			ply:Give("weapon_css_knife")
		end
		if self:CanUseSandboxTools(ply) and not ply:IsBot() then
			self:GiveSandboxToolsOnly(ply)
		end
		self:SetPlayerKevlar(ply, savedArmor)
		ply:SetNWBool("CSS_HasHelmet", savedHelmet)
		ply:SetNWBool("CSS_HasDefuser", savedDefuser)
		ply:SetNWBool("CSS_HasNVG", savedNVG)
	end

	if ply:IsBot() and self.ResetBotStateOnSpawn then
		self:ResetBotStateOnSpawn(ply)
	end
end

function GM:GiveSandboxToolsOnly(ply)
	if ply:IsBot() then return end
	ply:Give("weapon_physgun")
	ply:Give("gmod_tool")
	ply:Give("gmod_camera")
end

function GM:PlayerLoadout(ply)
	ply:StripWeapons()
	ply:RemoveAllAmmo()

	local t = ply:Team()

	if t == TEAM_BUILD then
		self:GiveSandboxToolsOnly(ply)
		ply:Give("weapon_physcannon")
		ply:Give("weapon_css_knife")
		ply:SelectWeapon("weapon_physgun")
		return true
	end

	-- Стандартный стартовый набор CS:S: Нож + Пистолет фракции (Glock-18 у T, USP у CT)
	ply:Give("weapon_css_knife")

	if t == TEAM_TERRORIST then
		ply:Give("weapon_css_glock")
		ply:SetAmmo(40, "css_9mm")
		ply:SelectWeapon("weapon_css_glock")
	else
		ply:Give("weapon_css_usp")
		ply:SetAmmo(24, "css_45acp")
		ply:SelectWeapon("weapon_css_usp")
	end

	-- Если включён гибридный режим Sandbox — выдаём Физган, Тулган и Камеру живым игрокам!
	if self:CanUseSandboxTools(ply) and not ply:IsBot() then
		self:GiveSandboxToolsOnly(ply)
	end

	return true
end

-- Определение калибра (имени типа патронов) для любого оружия CS:S
function GM:GetCSSWeaponAmmoKey(wep)
	if not IsValid(wep) then return nil end
	local ammo = wep.Primary and wep.Primary.Ammo
	if (not ammo or ammo == "" or ammo == "none") and CSS_CFG and CSS_CFG.ClassLookup then
		local meta = CSS_CFG.ClassLookup[wep:GetClass()]
		ammo = meta and meta.ammo
	end
	if not ammo or ammo == "" or ammo == "none" then return nil end
	return ammo
end

-- Поиск у игрока схожего оружия (то же самое оружие, тот же калибр CS:S или — при css_scavenge_same_slot 1 — тот же слот),
-- которому нужны патроны в запас!
function GM:FindCompatibleAmmoWeapon(ply, droppedWep)
	if not IsValid(ply) or not IsValid(droppedWep) then return nil, nil end

	local droppedCls  = droppedWep:GetClass()
	local droppedAmmo = self:GetCSSWeaponAmmoKey(droppedWep)
	if not droppedAmmo then return nil, nil end

	local droppedMeta = CSS_CFG.ClassLookup and CSS_CFG.ClassLookup[droppedCls]
	local droppedSlot = droppedWep.CSSSlot or (droppedMeta and droppedMeta.slot)
	local allowSameSlot = GetConVar("css_scavenge_same_slot") and GetConVar("css_scavenge_same_slot"):GetBool()

	local activeWep = ply:GetActiveWeapon()
	local fallbackWep, fallbackAmmo = nil, nil

	for _, owned in ipairs(ply:GetWeapons()) do
		if IsValid(owned) and owned ~= droppedWep then
			local ownedCls  = owned:GetClass()
			local ownedAmmo = self:GetCSSWeaponAmmoKey(owned)
			local ownedMeta = CSS_CFG.ClassLookup and CSS_CFG.ClassLookup[ownedCls]
			local ownedSlot = owned.CSSSlot or (ownedMeta and ownedMeta.slot)

			local isMatch = false
			if ownedCls == droppedCls then
				isMatch = true
			elseif ownedAmmo and ownedAmmo == droppedAmmo then
				isMatch = true
			elseif allowSameSlot and ownedAmmo and droppedSlot and ownedSlot == droppedSlot
				and (droppedSlot == CSS_SLOT_PRIMARY or droppedSlot == CSS_SLOT_SECONDARY) then
				isMatch = true
			end

			if isMatch and ownedAmmo then
				local maxCap = (CSS_CFG.AmmoTypes[ownedAmmo] and CSS_CFG.AmmoTypes[ownedAmmo].max) or 90
				if ply:GetAmmoCount(ownedAmmo) < maxCap then
					if owned == activeWep then
						return owned, ownedAmmo
					end
					if not fallbackWep then
						fallbackWep, fallbackAmmo = owned, ownedAmmo
					end
				end
			end
		end
	end

	return fallbackWep, fallbackAmmo
end

-- Сбор патронов при проходе по дропнутому оружию схожего типа/калибра (как в настоящем CS:S!)
function GM:TryScavengeAmmoFromWeapon(ply, wep)
	if not IsValid(ply) or not IsValid(wep) then return false end
	if IsValid(wep:GetOwner()) then return false end

	local matchWep, targetAmmo = self:FindCompatibleAmmoWeapon(ply, wep)
	if not IsValid(matchWep) or not targetAmmo then return false end

	local ammoInfo = CSS_CFG.AmmoTypes and CSS_CFG.AmmoTypes[targetAmmo]
	local maxCap   = (ammoInfo and ammoInfo.max) or 90
	local curAmmo  = ply:GetAmmoCount(targetAmmo)
	if curAmmo >= maxCap then return false end

	-- Если оружие было заспавнено через Q-меню / карту без выброса игроком — инициализируем ему 1 запасной магазин
	if wep.StoredReserveAmmo == nil then
		local defMag = (wep.Primary and wep.Primary.ClipSize and wep.Primary.ClipSize > 0) and wep.Primary.ClipSize or 0
		wep.StoredReserveAmmo = defMag
	end

	local need = maxCap - curAmmo
	local fromReserve = math.min(need, math.max(0, wep.StoredReserveAmmo or 0))
	wep.StoredReserveAmmo = math.max(0, (wep.StoredReserveAmmo or 0) - fromReserve)
	need = need - fromReserve

	local fromClip = 0
	if need > 0 and wep.Clip1 and wep:Clip1() > 0 then
		fromClip = math.min(need, wep:Clip1())
		wep:SetClip1(wep:Clip1() - fromClip)
	end

	local totalGiven = fromReserve + fromClip
	if totalGiven <= 0 then return false end

	ply:GiveAmmo(totalGiven, targetAmmo, true)

	if not ply.NextAmmoScavengeSnd or CurTime() >= ply.NextAmmoScavengeSnd then
		ply.NextAmmoScavengeSnd = CurTime() + 0.22
		ply:EmitSound("items/ammopickup.wav", 70, 100)
	end

	if not ply:IsBot() then
		local meta = CSS_CFG.ClassLookup and CSS_CFG.ClassLookup[matchWep:GetClass()]
		local label = (meta and meta.short) or matchWep:GetPrintName() or targetAmmo
		net.Start("CSS_AmmoScavenged")
		net.WriteUInt(totalGiven, 10)
		net.WriteString(label)
		net.Send(ply)
	end

	return true
end

-- Ограничение слотов оружия как в CS:S + автоподбор патронов с дропнутого схожего оружия!
function GM:PlayerCanPickupWeapon(ply, wep)
	if not IsValid(ply) or not IsValid(wep) then return false end
	if ply:Team() == TEAM_SPECTATOR then return false end

	-- Не подбираем оружие/патроны мгновенно обратно в течение 0.85 сек после нажатия G (выброса)
	if wep.DroppedByPly == ply and wep.DroppedAt and (CurTime() - wep.DroppedAt < 0.85) then
		return false
	end

	local cls = wep:GetClass()

	-- В режиме Строителя можно носить любой арсенал, но если такой ствол уже в руках — добираем с него патроны!
	if ply:Team() == TEAM_BUILD then
		if ply:HasWeapon(cls) and string.StartWith(cls, "weapon_css_") then
			self:TryScavengeAmmoFromWeapon(ply, wep)
			return false
		end
		return true
	end

	-- Боты не подбирают физган/тулган с земли
	if ply:IsBot() and (cls == "weapon_physgun" or cls == "gmod_tool" or cls == "gmod_camera") then
		return false
	end

	-- Бомбу C4 с земли могут подбирать только Террористы!
	if cls == "weapon_css_c4" then
		if GetConVar("css_rounds_enabled"):GetBool() and ply:Team() ~= TEAM_TERRORIST then
			return false
		end
		return not ply:HasWeapon("weapon_css_c4")
	end

	local meta = CSS_CFG.ClassLookup[cls]

	-- Подбор дропнутых гранат с соблюдением лимитов CS:S (1 HE, 2 Flashbang, 1 Smoke)
	if meta and meta.slot == CSS_SLOT_GRENADE and meta.ammo then
		local maxCarry = meta.maxCarry or 1
		local curCount = ply:GetAmmoCount(meta.ammo)
		if curCount >= maxCarry then
			return false
		end
		if ply:HasWeapon(cls) then
			ply:GiveAmmo(1, meta.ammo, true)
			ply:EmitSound("items/itempickup.wav", 68, 100)
			wep:Remove()
			return false
		end
		return true
	end

	if meta and (meta.slot == CSS_SLOT_PRIMARY or meta.slot == CSS_SLOT_SECONDARY) then
		if IsValid(self:FindWeaponInCSSSlot(ply, meta.slot)) or ply:HasWeapon(cls) then
			-- Слот уже занят: если у игрока схожее оружие / общий калибр — забираем патроны с дропнутого ствола!
			self:TryScavengeAmmoFromWeapon(ply, wep)
			return false
		end
	end

	return true
end

-- Когда игрок поднимает само дропнутое оружие в свободный слот — передаём ему сохранённый запас патронов этого ствола!
function GM:WeaponEquip(wep, ply)
	self:CallBase("WeaponEquip", wep, ply)
	if not IsValid(wep) or not IsValid(ply) then return end

	if wep.WasCSSDropped and (wep.StoredReserveAmmo or 0) > 0 then
		local ammoKey = self:GetCSSWeaponAmmoKey(wep)
		if ammoKey then
			local maxCap = (CSS_CFG.AmmoTypes[ammoKey] and CSS_CFG.AmmoTypes[ammoKey].max) or 90
			local cur    = ply:GetAmmoCount(ammoKey)
			local grant  = math.min(math.max(0, maxCap - cur), wep.StoredReserveAmmo)
			if grant > 0 then
				ply:GiveAmmo(grant, ammoKey, true)
			end
			wep.StoredReserveAmmo = math.max(0, wep.StoredReserveAmmo - grant)
		end
	end
end

-- Физический выброс оружия на клавишу G (как в CS:S — с сохранением запаса патронов и глушителя на стволе!)
function GM:DropCSSWeapon(ply, wep)
	if not IsValid(ply) or not IsValid(wep) then return false end
	local cls = wep:GetClass()

	-- Нож, физган и тулган выбрасывать нельзя
	if cls == "weapon_css_knife" or cls == "weapon_physgun" or cls == "gmod_tool" or cls == "gmod_camera" then
		return false
	end
	if string.StartWith(cls, "weapon_css_") and wep.CSSSlot == CSS_SLOT_GRENADE then
		return false
	end

	if wep.ResetADS then wep:ResetADS(true) end

	-- Переносим запас патронов этого калибра на выбрасываемое оружие (если у игрока не осталось другого ствола под этот же калибр)
	local ammoKey = self:GetCSSWeaponAmmoKey(wep)
	if ammoKey then
		local otherUsesSameAmmo = false
		for _, other in ipairs(ply:GetWeapons()) do
			if IsValid(other) and other ~= wep and self:GetCSSWeaponAmmoKey(other) == ammoKey then
				otherUsesSameAmmo = true
				break
			end
		end

		local maxCap = (CSS_CFG.AmmoTypes[ammoKey] and CSS_CFG.AmmoTypes[ammoKey].max) or 90
		if not otherUsesSameAmmo then
			local curReserve = ply:GetAmmoCount(ammoKey)
			wep.StoredReserveAmmo = math.min(maxCap, math.max(0, (wep.StoredReserveAmmo or 0) + curReserve))
			ply:SetAmmo(0, ammoKey)
		else
			wep.StoredReserveAmmo = wep.StoredReserveAmmo or 0
		end
	end

	wep.WasCSSDropped = true
	wep.DroppedByPly  = ply
	wep.DroppedAt     = CurTime()

	ply:DropWeapon(wep)
	if IsValid(wep) then
		local phys = wep:GetPhysicsObject()
		if IsValid(phys) then
			phys:SetVelocity(ply:GetVelocity() * 0.6 + ply:GetAimVector() * 240 + Vector(0, 0, 70))
		end
	end
	return true
end

function GM:DropDeathEquipment(ply)
	if not IsValid(ply) then return end

	local prim = self:FindWeaponInCSSSlot(ply, CSS_SLOT_PRIMARY)
	local sec  = self:FindWeaponInCSSSlot(ply, CSS_SLOT_SECONDARY)
	local toDrop = IsValid(prim) and prim or sec
	if IsValid(toDrop) then
		self:DropCSSWeapon(ply, toDrop)
	end

	if ply:HasWeapon("weapon_css_c4") then
		local c4 = ply:GetWeapon("weapon_css_c4")
		if IsValid(c4) then self:DropCSSWeapon(ply, c4) end
	end

	if ply:GetNWBool("CSS_HasDefuser", false) then
		local kit = ents.Create("ent_css_defusekit")
		if IsValid(kit) then
			kit:SetPos(ply:GetPos() + Vector(0, 0, 20))
			kit:Spawn()
		end
	end
end

local function PerformPlayerDropWeapon(ply)
	if not IsValid(ply) or not ply:Alive() then return end
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) then
		GAMEMODE:DropCSSWeapon(ply, wep)
	end
end

local function PerformPlayerToggleNVG(ply)
	if not IsValid(ply) or not ply:Alive() then return end
	if not ply:GetNWBool("CSS_HasNVG", false) then
		ply:PrintMessage(HUD_PRINTCENTER, "Прибор ночного видения не куплен (меню закупки [B] -> Снаряжение)!")
		return
	end
	local nextState = not ply:GetNWBool("CSS_NVGActive", false)
	ply:SetNWBool("CSS_NVGActive", nextState)
	ply:EmitSound(nextState and "items/nvg_on.wav" or "items/nvg_off.wav", 65, 100)
end

concommand.Add("drop", PerformPlayerDropWeapon)

concommand.Add("css_weapon_special", function(ply)
	if not IsValid(ply) or not ply:Alive() then return end
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) and wep.TriggerSpecialMode then
		wep:TriggerSpecialMode()
	end
end)

concommand.Add("css_toggle_nvg", PerformPlayerToggleNVG)

-- Меню F2 в Garry's Mod вызывает ShowTeam
function GM:ShowTeam(ply)
	net.Start("CSS_OpenTeamMenu")
	net.Send(ply)
end

net.Receive("CSS_JoinTeam", function(_, ply)
	if not IsValid(ply) then return end
	local desiredTeam = net.ReadUInt(8)
	local modelPath   = net.ReadString()

	if desiredTeam == 0 then
		-- Автовыбор стороны
		local tCount = #team.GetPlayers(TEAM_TERRORIST)
		local ctCount = #team.GetPlayers(TEAM_CT)
		desiredTeam = (tCount <= ctCount) and TEAM_TERRORIST or TEAM_CT
	end

	if desiredTeam ~= TEAM_TERRORIST and desiredTeam ~= TEAM_CT and desiredTeam ~= TEAM_BUILD and desiredTeam ~= TEAM_SPECTATOR then
		return
	end

	if modelPath and modelPath ~= "" then
		ply.CSSChosenModel = modelPath
	end

	local oldTeam = ply:Team()
	if oldTeam == desiredTeam then
		-- Если сменили только модель персонажа — обновим при следующем спавне (или сразу, если вне боя)
		if not ply:Alive() or desiredTeam == TEAM_BUILD or not GetConVar("css_rounds_enabled"):GetBool() then
			GAMEMODE:PlayerSetModel(ply)
		else
			ply:PrintMessage(HUD_PRINTTALK, "[CS:S] Новый скин будет применён в следующем раунде.")
		end
		return
	end

	ply.KeepGearOnRoundRespawn = nil
	if ply:Alive() and oldTeam ~= TEAM_SPECTATOR then
		ply:KillSilent()
	end
	ply:SetTeam(desiredTeam)

	local names = {
		[TEAM_TERRORIST] = "Террористы (T)",
		[TEAM_CT]        = "Спецназ (CT)",
		[TEAM_BUILD]     = "Строители (Sandbox)",
		[TEAM_SPECTATOR] = "Наблюдатели",
	}
	PrintMessage(HUD_PRINTTALK, string.format("[CS:S] %s перешёл за команду «%s».", ply:Nick(), names[desiredTeam] or ""))

	if desiredTeam == TEAM_SPECTATOR then
		GAMEMODE:PlayerSpawnAsSpectator(ply)
	else
		-- Живого игрока всегда спавним сразу при выборе команды, чтобы не застревать в ожидании!
		ply.SpawnAsDeadMidRound = nil
		ply:UnSpectate()
		ply:Spawn()
	end

	GAMEMODE:CheckRoundWinConditions()
end)

-- Переключение глушителя (USP, M4A1) или режима отсечки (Glock, FAMAS) одной кнопкой/командой (удобно на тачскрине GDroid!)
local function TogglePlayerWeaponSpecialMode(ply)
	if not IsValid(ply) or not ply:Alive() then return end
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) and wep.TriggerSpecialMode then
		wep:TriggerSpecialMode()
	elseif IsValid(ply) then
		ply:PrintMessage(HUD_PRINTCENTER, "У текущего оружия нет глушителя или смены режима огня")
	end
end

concommand.Add("silencer", TogglePlayerWeaponSpecialMode)
concommand.Add("css_special", TogglePlayerWeaponSpecialMode)

-- Быстрые админ-команды из меню TAB / C / M (добавление ботов через CreateNextBot для GDroid и ПК!)
net.Receive("CSS_AdminQuickCmd", function(_, ply)
	if not IsValid(ply) then return end
	local action = net.ReadString()

	-- Действия игрока (100% отзывчивы через прямой net-пакет и на ПК, и на тачскрине GDroid!)
	if action == "toggle_silencer" then
		TogglePlayerWeaponSpecialMode(ply)
		return
	elseif action == "drop_weapon" then
		PerformPlayerDropWeapon(ply)
		return
	elseif action == "toggle_nvg" then
		PerformPlayerToggleNVG(ply)
		return
	elseif action == "respawn_now" then
		if GAMEMODE.RespawnHumanPlayerNow then
			GAMEMODE:RespawnHumanPlayerNow(ply)
		end
		return
	elseif action == "takeover_bot" then
		if GAMEMODE.TryTakeOverBot then
			GAMEMODE:TryTakeOverBot(ply)
		end
		return
	elseif action == "bot_order_follow" then
		if GAMEMODE.IssueBotSquadOrder then GAMEMODE:IssueBotSquadOrder(ply, "follow") end
		return
	elseif action == "bot_order_a" then
		if GAMEMODE.IssueBotSquadOrder then GAMEMODE:IssueBotSquadOrder(ply, "site_a") end
		return
	elseif action == "bot_order_b" then
		if GAMEMODE.IssueBotSquadOrder then GAMEMODE:IssueBotSquadOrder(ply, "site_b") end
		return
	elseif action == "bot_order_hold" then
		if GAMEMODE.IssueBotSquadOrder then GAMEMODE:IssueBotSquadOrder(ply, "hold") end
		return
	elseif action == "bot_order_free" then
		if GAMEMODE.IssueBotSquadOrder then GAMEMODE:IssueBotSquadOrder(ply, "free") end
		return
	end

	local isHostOrAdmin = ply:IsAdmin()
		or (ply.IsListenServerHost and ply:IsListenServerHost())
		or (game.IsDedicated and not game.IsDedicated() and ply:EntIndex() == 1)
	if not isHostOrAdmin then return end

	if action == "add_bot" then
		if GAMEMODE.SpawnCSSBot then
			GAMEMODE:SpawnCSSBot(ply)
		end
	elseif action == "add_bot_4" then
		if GAMEMODE.SpawnCSSBot then
			for i = 1, 4 do
				local b = GAMEMODE:SpawnCSSBot(ply)
				if not IsValid(b) then break end
			end
		end
	elseif action == "add_bot_t" then
		if GAMEMODE.SpawnCSSBot then
			GAMEMODE:SpawnCSSBot(ply, TEAM_TERRORIST)
		end
	elseif action == "add_bot_ct" then
		if GAMEMODE.SpawnCSSBot then
			GAMEMODE:SpawnCSSBot(ply, TEAM_CT)
		end
	elseif action == "kick_bots" then
		local cvarQuota = GetConVar("css_bot_quota")
		if cvarQuota and cvarQuota:GetInt() > 0 then
			RunConsoleCommand("css_bot_quota", "0")
		end
		if GAMEMODE.KickAllCSSBots then
			GAMEMODE:KickAllCSSBots()
		else
			for _, b in ipairs(player.GetBots()) do
				b:Kick("Removed bots")
			end
		end
	elseif action == "cycle_bot_diff" then
		local cur = GetConVar("css_bot_difficulty"):GetInt()
		local nxt = (cur % 3) + 1
		RunConsoleCommand("css_bot_difficulty", tostring(nxt))
	elseif action == "restart_round" then
		RunConsoleCommand("css_restart_round")
	elseif action == "toggle_rounds" then
		local cur = GetConVar("css_rounds_enabled"):GetBool()
		RunConsoleCommand("css_rounds_enabled", cur and "0" or "1")
	elseif action == "cycle_sandbox" then
		local cur = GetConVar("css_sandbox_mode"):GetInt()
		local nxt = (cur + 1) % 3
		RunConsoleCommand("css_sandbox_mode", tostring(nxt))
	elseif action == "toggle_buy_anywhere" then
		local cur = GetConVar("css_buy_anywhere"):GetBool()
		RunConsoleCommand("css_buy_anywhere", cur and "0" or "1")
	end
end)
