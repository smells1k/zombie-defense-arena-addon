-- Гибридная интеграция с Garry's Mod Sandbox:
-- css_sandbox_mode 0 = Q-меню и спавн пропов только у Строителей (TEAM_BUILD) и в разминке
-- css_sandbox_mode 1 = Q-меню, Физган и Тулган доступны всем (Строй укрепления и рубись по правилам CS:S!)
-- css_sandbox_mode 2 = Соревновательный чистый CS:S без Q-меню и спавна пропов

function GM:CanUseSandboxTools(ply)
	if not IsValid(ply) then return false end
	local mode = GetConVar("css_sandbox_mode"):GetInt()

	if mode == 2 then
		return false
	elseif mode == 1 then
		return true
	else
		-- Режим 0: строители всегда могут строить, остальные — когда раунды на паузе
		if ply:Team() == TEAM_BUILD then return true end
		if not GetConVar("css_rounds_enabled"):GetBool() then return true end
		if GetGlobalInt("CSS_RoundState", ROUND_WAITING) == ROUND_WAITING then return true end
		return false
	end
end

local function CheckSandboxPermission(ply)
	if not GAMEMODE:CanUseSandboxTools(ply) then
		if IsValid(ply) then
			ply:PrintMessage(HUD_PRINTCENTER, "Спавн объектов отключён в бою (смените на «Строители» [M] или поставьте css_sandbox_mode 1)")
		end
		return false
	end
	return true
end

function GM:PlayerSpawnProp(ply, model)
	if not CheckSandboxPermission(ply) then return false end
	return self:CallBase("PlayerSpawnProp", ply, model)
end

function GM:PlayerSpawnSENT(ply, class)
	-- Сценарные маркеры CS:S админ может ставить всегда
	if string.StartWith(class, "ent_css_") and ply:IsAdmin() then
		return true
	end
	if not CheckSandboxPermission(ply) then return false end
	return self:CallBase("PlayerSpawnSENT", ply, class)
end

function GM:PlayerSpawnVehicle(ply, model, name, tbl)
	if not CheckSandboxPermission(ply) then return false end
	return self:CallBase("PlayerSpawnVehicle", ply, model, name, tbl)
end

function GM:PlayerSpawnNPC(ply, npcType, weapon)
	if not CheckSandboxPermission(ply) then return false end
	return self:CallBase("PlayerSpawnNPC", ply, npcType, weapon)
end

function GM:PlayerSpawnRagdoll(ply, model)
	if not CheckSandboxPermission(ply) then return false end
	return self:CallBase("PlayerSpawnRagdoll", ply, model)
end

function GM:PlayerGiveSWEP(ply, class, swep)
	-- В раундовом режиме оружие CS:S покупается за деньги через [B], если не включён полный Sandbox или админ вне боя
	if GetConVar("css_rounds_enabled"):GetBool() and self:IsCSSFighter(ply) and GetConVar("css_sandbox_mode"):GetInt() ~= 1 then
		ply:PrintMessage(HUD_PRINTCENTER, "В раундах оружие покупается за деньги в меню закупки [B]!")
		return false
	end
	return self:CallBase("PlayerGiveSWEP", ply, class, swep)
end

function GM:PlayerSpawnSWEP(ply, class, swep)
	return self:PlayerGiveSWEP(ply, class, swep)
end

function GM:CanTool(ply, tr, toolname, tool, button)
	if toolname == "css_mapper" and ply:IsAdmin() then
		return true
	end
	if not CheckSandboxPermission(ply) then return false end
	return self:CallBase("CanTool", ply, tr, toolname, tool, button)
end
