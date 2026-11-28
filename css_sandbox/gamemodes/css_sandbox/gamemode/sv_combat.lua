-- Боевая математика CS:S: хитбоксы, броня Kevlar + Шлем, тэггинг, выпадение C4/кита,
-- Киллфид с иконкой ХЕДШОТА + официальная система ДОМИНИРОВАНИЯ и МЕСТИ CS:S!

util.AddNetworkString("CSS_KillFeed")
util.AddNetworkString("CSS_SyncDominations")

local HitgroupMultipliers = {
	[HITGROUP_HEAD]     = 4.00,
	[HITGROUP_CHEST]    = 1.00,
	[HITGROUP_GENERIC]  = 1.00,
	[HITGROUP_STOMACH]  = 1.25,
	[HITGROUP_LEFTARM]  = 1.00,
	[HITGROUP_RIGHTARM] = 1.00,
	[HITGROUP_LEFTLEG]  = 0.75,
	[HITGROUP_RIGHTLEG] = 0.75,
}

GM.CSS_KillStreaks = GM.CSS_KillStreaks or {}
GM.CSS_Dominating  = GM.CSS_Dominating or {}

function GM:BroadcastDominations(targetPly)
	local pairsList = {}
	for attIdx, vicMap in pairs(self.CSS_Dominating or {}) do
		local att = Entity(attIdx)
		if IsValid(att) and att:IsPlayer() then
			local count = 0
			for vicIdx, active in pairs(vicMap) do
				local vic = Entity(vicIdx)
				if active and IsValid(vic) and vic:IsPlayer() then
					count = count + 1
					pairsList[#pairsList + 1] = { a = attIdx, v = vicIdx }
				end
			end
			att:SetNWInt("CSS_DomCount", count)
		end
	end

	net.Start("CSS_SyncDominations")
		local n = math.min(#pairsList, 64)
		net.WriteUInt(n, 7)
		for i = 1, n do
			net.WriteUInt(pairsList[i].a, 10)
			net.WriteUInt(pairsList[i].v, 10)
		end
	if IsValid(targetPly) then
		net.Send(targetPly)
	else
		net.Broadcast()
	end
end

hook.Add("PlayerDisconnected", "CSS_CleanDominationData", function(ply)
	if not IsValid(ply) or not GAMEMODE then return end
	local idx = ply:EntIndex()
	if GAMEMODE.CSS_KillStreaks then
		GAMEMODE.CSS_KillStreaks[idx] = nil
		for _, m in pairs(GAMEMODE.CSS_KillStreaks) do m[idx] = nil end
	end
	if GAMEMODE.CSS_Dominating then
		GAMEMODE.CSS_Dominating[idx] = nil
		for _, m in pairs(GAMEMODE.CSS_Dominating) do m[idx] = nil end
	end
	timer.Simple(0.1, function()
		if GAMEMODE and GAMEMODE.BroadcastDominations then
			GAMEMODE:BroadcastDominations()
		end
	end)
end)

function GM:GetPlayerKevlar(ply)
	if not IsValid(ply) then return 0 end
	return ply:GetNWInt("CSS_Kevlar", 0)
end

function GM:SetPlayerKevlar(ply, amount)
	if not IsValid(ply) then return end
	local val = math.Clamp(math.floor(amount), 0, 100)
	ply:SetNWInt("CSS_Kevlar", val)
	ply:SetArmor(0) -- Держим встроенный HEV-костюм HL2 на 0, чтобы он не поглощал 80% урона!
	if val <= 0 then
		ply:SetNWBool("CSS_HasHelmet", false)
	end
end

function GM:ScalePlayerDamage(ply, hitgroup, dmginfo)
	if not IsValid(ply) then return end

	if ply:Team() == TEAM_BUILD then
		dmginfo:ScaleDamage(0)
		return true
	end

	local mult = HitgroupMultipliers[hitgroup] or 1.0
	dmginfo:ScaleDamage(mult)
	ply.LastHitGroupCSS = hitgroup
	ply.LastHitGroupTime = CurTime()
end

function GM:EntityTakeDamage(target, dmginfo)
	if not IsValid(target) or not target:IsPlayer() then return end

	if target:Team() == TEAM_BUILD then
		dmginfo:SetDamage(0)
		return true
	end

	local attacker = dmginfo:GetAttacker()
	if IsValid(attacker) and attacker:IsPlayer() and attacker ~= target then
		-- Админ / Строитель (TEAM_BUILD) в Sandbox может свободно наносить урон ботам и игрокам!
		if self:IsCSSFighter(target) and target:Team() == attacker:Team() then
			if not GetConVar("css_friendlyfire"):GetBool() then
				dmginfo:SetDamage(0)
				return true
			else
				dmginfo:ScaleDamage(0.35)
			end
		end
	end

	local hitgroup = dmginfo:IsBulletDamage() and (target.LastHitGroupCSS or HITGROUP_GENERIC) or HITGROUP_GENERIC
	target.LastHitGroupCSS = HITGROUP_GENERIC
	-- Сохраняем последнюю поражённую зону для точного определения убийства в голову в DoPlayerDeath!
	target.FatalHitGroupCSS  = hitgroup
	target.FatalHitGroupTime = CurTime()

	local kevlar = self:GetPlayerKevlar(target)
	local isBullet = dmginfo:IsBulletDamage()
	local isSlash  = dmginfo:IsDamageType(DMG_SLASH)
	local isBlast  = dmginfo:IsExplosionDamage()

	if kevlar > 0 and (isBullet or isSlash or isBlast) and hitgroup ~= HITGROUP_LEFTLEG and hitgroup ~= HITGROUP_RIGHTLEG then
		local protected = true
		if hitgroup == HITGROUP_HEAD and not target:GetNWBool("CSS_HasHelmet", false) then
			protected = false
		end

		if protected then
			local armorRatio = 0.70
			local inf = dmginfo:GetInflictor()
			if isBlast then
				armorRatio = 0.55
			elseif IsValid(inf) then
				if inf.ArmorRatio then
					armorRatio = inf.ArmorRatio
				elseif inf:IsPlayer() and IsValid(inf:GetActiveWeapon()) and inf:GetActiveWeapon().ArmorRatio then
					armorRatio = inf:GetActiveWeapon().ArmorRatio
				end
			end

			local rawDmg = dmginfo:GetDamage()
			local newDmg = rawDmg * armorRatio
			local armorDrain = math.ceil((rawDmg - newDmg) * 0.5)

			if armorDrain > kevlar then
				armorDrain = kevlar
				newDmg = rawDmg - (kevlar * 2)
			end

			self:SetPlayerKevlar(target, kevlar - armorDrain)

			if hitgroup == HITGROUP_HEAD then
				target:EmitSound("player/bhit_helmet-1.wav", 80, 100)
				local eff = EffectData()
				eff:SetOrigin(target:EyePos())
				eff:SetMagnitude(1)
				eff:SetScale(1)
				util.Effect("Sparks", eff, true, true)
			elseif isBullet then
				target:EmitSound("player/kevlar" .. math.random(1, 5) .. ".wav", 68, 100)
			end

			dmginfo:SetDamage(math.max(1, newDmg))
		elseif hitgroup == HITGROUP_HEAD then
			target:EmitSound("player/headshot" .. math.random(1, 2) .. ".wav", 82, 100)
		end
	elseif hitgroup == HITGROUP_HEAD then
		target:EmitSound("player/headshot" .. math.random(1, 2) .. ".wav", 82, 100)
	end

	-- Тэггинг CS:S
	if isBullet and dmginfo:GetDamage() > 0 then
		local hasArmor = kevlar > 0
		local stamLoss = hasArmor and 30 or 50
		local curStam = target.CSS_StamVal or target:GetNWFloat("CSS_Stamina", 100)
		local nextStam = math.max(18, curStam - stamLoss)
		target.CSS_StamVal = nextStam
		target.CSS_LastSyncedStam = nextStam
		target:SetNWFloat("CSS_Stamina", nextStam)

		local vel = target:GetVelocity()
		local slowMul = hasArmor and 0.65 or 0.45
		target:SetVelocity(Vector(-vel.x * (1 - slowMul), -vel.y * (1 - slowMul), 0))

		if self.BroadcastHitFlinch then
			self:BroadcastHitFlinch(target, hitgroup)
		end
	end

	if target:IsBot() and self.OnBotDamaged and dmginfo:GetDamage() > 0 then
		self:OnBotDamaged(target, attacker)
	end
end

function GM:GetFallDamage(ply, speed)
	if ply:Team() == TEAM_BUILD then return 0 end
	if speed <= 580 then return 0 end
	return math.max(1, (speed - 580) * 0.22)
end

local NPCDisplayNames = {
	["npc_combine_s"]     = "Солдат Альянса",
	["npc_metropolice"]   = "ГО (Метрокоп)",
	["npc_zombie"]        = "Зомби",
	["npc_fastzombie"]    = "Быстрый зомби",
	["npc_poisonzombie"]  = "Ядовитый зомби",
	["npc_zombine"]       = "Зомбайн",
	["npc_headcrab"]      = "Хэдкраб",
	["npc_headcrab_fast"] = "Быстрый хэдкраб",
	["npc_headcrab_black"]= "Ядовитый хэдкраб",
	["npc_antlion"]       = "Муравьиный лев",
	["npc_antlionguard"]  = "Страж муравьиных львов",
	["npc_hunter"]        = "Охотник",
	["npc_strider"]       = "Страйдер",
	["npc_manhack"]       = "Мэнхэк",
	["npc_sniper"]        = "Снайпер Альянса",
	["npc_turret_floor"]  = "Турель Альянса",
	["npc_citizen"]       = "Повстанец",
	["npc_alyx"]          = "Аликс",
	["npc_barney"]        = "Барни",
	["npc_monk"]          = "Отец Григорий",
	["npc_vortigaunt"]    = "Вортигонт",
}

local function FormatFighterDisplayName(ent)
	if not IsValid(ent) then return "" end
	if ent:IsPlayer() then
		local botName = ent:GetNWString("CSS_ControlledBot", "")
		if botName ~= "" then
			return ent:Nick() .. " (" .. botName .. ")"
		end
		return ent:Nick()
	end
	local cls = string.lower(ent:GetClass() or "")
	if NPCDisplayNames[cls] then
		return NPCDisplayNames[cls]
	end
	if ent.PrintName and ent.PrintName ~= "" and not string.StartWith(ent.PrintName, "#") then
		return ent.PrintName
	end
	return (string.gsub(cls, "^npc_", "NPC: "))
end

local function ResolveKillWeaponInfo(attacker, dmginfo)
	local inf = IsValid(dmginfo and dmginfo:GetInflictor()) and dmginfo:GetInflictor() or nil
	local cls = IsValid(inf) and inf:GetClass() or ""
	if (cls == "" or cls == "player" or IsValid(attacker) and inf == attacker) and IsValid(attacker) then
		if attacker.GetActiveWeapon and IsValid(attacker:GetActiveWeapon()) then
			inf = attacker:GetActiveWeapon()
			cls = inf:GetClass()
		elseif cls == "" then
			cls = attacker:GetClass() or ""
		end
	end

	local icon = ""
	if IsValid(inf) and inf.IconLetter then
		icon = inf.IconLetter
	elseif CSS_CFG and CSS_CFG.ClassLookup and CSS_CFG.ClassLookup[cls] and CSS_CFG.ClassLookup[cls].iconLetter then
		icon = CSS_CFG.ClassLookup[cls].iconLetter
	elseif cls == "ent_css_hegrenade" then
		icon = "O"
	elseif cls == "ent_css_c4_planted" then
		icon = "C"
	elseif cls == "weapon_css_knife" then
		icon = "j"
	end
	return cls, icon
end

function GM:ProcessDominationKill(attacker, victim)
	if not IsValid(attacker) or not IsValid(victim) then return 0 end
	if not attacker:IsPlayer() or not victim:IsPlayer() or attacker == victim then return 0 end
	if attacker:Team() == victim:Team() then return 0 end

	local aIdx = attacker:EntIndex()
	local vIdx = victim:EntIndex()

	self.CSS_KillStreaks[aIdx] = self.CSS_KillStreaks[aIdx] or {}
	self.CSS_KillStreaks[vIdx] = self.CSS_KillStreaks[vIdx] or {}
	self.CSS_Dominating[aIdx]  = self.CSS_Dominating[aIdx]  or {}
	self.CSS_Dominating[vIdx]  = self.CSS_Dominating[vIdx]  or {}

	-- Сбрасываем серию жертвы против убийцы
	self.CSS_KillStreaks[vIdx][aIdx] = 0

	-- Проверяем МЕСТЬ (если жертва доминировала над убийцей!)
	if self.CSS_Dominating[vIdx][aIdx] then
		self.CSS_Dominating[vIdx][aIdx] = nil
		self.CSS_KillStreaks[aIdx][vIdx] = 1
		self:AddPlayerMoney(attacker, 300, "Месть над доминатором!")
		self:BroadcastDominations()
		return 3 -- 3 = МЕСТЬ (REVENGE!)
	end

	local streak = (self.CSS_KillStreaks[aIdx][vIdx] or 0) + 1
	self.CSS_KillStreaks[aIdx][vIdx] = streak

	if not self.CSS_Dominating[aIdx][vIdx] and streak >= 3 then
		self.CSS_Dominating[aIdx][vIdx] = true
		self:AddPlayerMoney(attacker, 200, "Доминирование!")
		self:BroadcastDominations()
		return 1 -- 1 = НОВОЕ ДОМИНИРОВАНИЕ!
	elseif self.CSS_Dominating[aIdx][vIdx] then
		return 2 -- 2 = ПРОДОЛЖЕНИЕ ДОМИНИРОВАНИЯ
	end

	return 0
end

function GM:DoPlayerDeath(ply, attacker, dmginfo)
	-- При бесшовном перехвате бота игроком (Takeover) не роняем оружие и не пишем смерть в киллфид!
	if ply.SuppressCSSDeathEvent then
		ply.SuppressCSSDeathEvent = nil
		return
	end

	if self:IsCSSFighter(ply) then
		self:DropDeathEquipment(ply)
	end

	-- Мгновенно убираем всё оставшееся оружие и скрываем модель рук/пушки от 1-го лица в ту же миллисекунду смерти!
	ply:StripWeapons()
	ply:RemoveAllAmmo()
	ply:DrawViewModel(false)
	ply:DrawWorldModel(false)
	ply.DeathTime = CurTime()
	ply.CSS_DeathCamDone = false
	ply.CSS_DeathPos = ply:GetPos()

	local isHeadshot = (ply.FatalHitGroupCSS == HITGROUP_HEAD)
		and ((CurTime() - (ply.FatalHitGroupTime or 0)) < 0.35)
		and (dmginfo:IsBulletDamage() or dmginfo:IsDamageType(DMG_SLASH) or dmginfo:IsDamageType(DMG_CLUB))
	ply.FatalHitGroupCSS = nil

	self:SetPlayerKevlar(ply, 0)
	ply:SetNWBool("CSS_HasHelmet", false)
	ply:SetNWBool("CSS_HasDefuser", false)
	ply:SetNWBool("CSS_HasNVG", false)
	ply:SetNWBool("CSS_NVGActive", false)
	ply:SetNWBool("CSS_IsPlanting", false)
	ply:SetNWBool("CSS_IsDefusing", false)
	ply:SetNWFloat("CSS_BlindedUntil", 0)

	local domState = 0
	local wepCls, iconLetter = ResolveKillWeaponInfo(attacker, dmginfo)

	if IsValid(attacker) and attacker:IsPlayer() and attacker ~= ply then
		if attacker:Team() == ply:Team() and self:IsCSSFighter(ply) then
			self:AddPlayerMoney(attacker, -3300, "Штраф за убийство союзника")
		else
			local award = 300
			local meta = CSS_CFG and CSS_CFG.ClassLookup and CSS_CFG.ClassLookup[wepCls]
			if meta and meta.killAward then
				award = meta.killAward
			end
			if isHeadshot then
				award = award + 50
			end
			self:AddPlayerMoney(attacker, award, isHeadshot and "Убийство в голову!" or "Убийство противника")
			domState = self:ProcessDominationKill(attacker, ply)
		end
	end

	-- Отправляем кастомное событие киллфида CS:S (поддерживает и игроков/ботов, и убийства от НПС!)
	local hasPlayerAttacker = IsValid(attacker) and attacker:IsPlayer() and attacker ~= ply
	local hasNPCAttacker    = IsValid(attacker) and not attacker:IsPlayer() and (attacker:IsNPC() or attacker:IsNextBot())
	local showAttacker      = hasPlayerAttacker or hasNPCAttacker
	net.Start("CSS_KillFeed")
		net.WriteString(showAttacker and FormatFighterDisplayName(attacker) or "")
		net.WriteUInt(hasPlayerAttacker and attacker:Team() or 0, 8)
		net.WriteUInt(showAttacker and attacker:EntIndex() or 0, 10)
		net.WriteString(FormatFighterDisplayName(ply))
		net.WriteUInt(ply:Team() or 0, 8)
		net.WriteUInt(ply:EntIndex() or 0, 10)
		net.WriteString(wepCls or "")
		net.WriteString(iconLetter or "")
		net.WriteBool(isHeadshot == true)
		net.WriteUInt(domState or 0, 2)
	net.Broadcast()

	self:CallBase("DoPlayerDeath", ply, attacker, dmginfo)

	if IsValid(ply) then
		ply:EmitSound("player/death" .. math.random(1, 6) .. ".wav", 75, 100)
		-- Сразу переводим камеру игрока на вид от 3-го лица за собственным рэгдоллом (как классический Deathcam в CS:S),
		-- чтобы на экране никогда не зависал viewmodel пушки!
		if not ply:IsBot() and self:IsCSSFighter(ply) then
			local rag = ply:GetRagdollEntity()
			ply:Spectate(OBS_MODE_CHASE)
			if IsValid(rag) then
				ply:SpectateEntity(rag)
			end
		end
	end

	if self.CheckRoundWinConditions then
		timer.Simple(0.1, function()
			if GAMEMODE and GAMEMODE.CheckRoundWinConditions then
				GAMEMODE:CheckRoundWinConditions()
			end
		end)
	end
end

-- Когда игрок или бот CS:S убивает НПС — даём награду $200 и выводим убийство в правый верхний киллфид CS:S!
function GM:OnNPCKilled(npc, attacker, inflictor)
	self:CallBase("OnNPCKilled", npc, attacker, inflictor)
	if not IsValid(npc) or npc:GetClass() == "ent_css_hostage" then return end

	local isPlyAtt = IsValid(attacker) and attacker:IsPlayer()
	local isNPCAtt = IsValid(attacker) and not attacker:IsPlayer() and (attacker:IsNPC() or attacker:IsNextBot())
	if not isPlyAtt and not isNPCAtt then return end

	if isPlyAtt then
		self:AddPlayerMoney(attacker, 200, "Ликвидация НПС")
	end

	local wepCls = ""
	local iconLetter = ""
	local w = IsValid(inflictor) and inflictor or nil
	if (not IsValid(w) or w == attacker) and isPlyAtt and IsValid(attacker:GetActiveWeapon()) then
		w = attacker:GetActiveWeapon()
	end
	if IsValid(w) then
		wepCls = w:GetClass() or ""
		if w.IconLetter then
			iconLetter = w.IconLetter
		elseif CSS_CFG and CSS_CFG.ClassLookup and CSS_CFG.ClassLookup[wepCls] and CSS_CFG.ClassLookup[wepCls].iconLetter then
			iconLetter = CSS_CFG.ClassLookup[wepCls].iconLetter
		end
	end

	net.Start("CSS_KillFeed")
		net.WriteString(FormatFighterDisplayName(attacker))
		net.WriteUInt(isPlyAtt and attacker:Team() or 0, 8)
		net.WriteUInt(attacker:EntIndex() or 0, 10)
		net.WriteString(FormatFighterDisplayName(npc))
		net.WriteUInt(0, 8)
		net.WriteUInt(npc:EntIndex() or 0, 10)
		net.WriteString(wepCls)
		net.WriteString(iconLetter)
		net.WriteBool(false)
		net.WriteUInt(0, 2)
	net.Broadcast()
end
