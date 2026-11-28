DeriveGamemode("sandbox")

GM.Name    = "CS:S Gameplay (Sandbox)"
GM.Author  = "CS:S Sandbox Port"
GM.Email   = ""
GM.Website = ""

-- Безопасный вызов методов базовых режимов (gamemode_sandbox -> gamemode_base)
-- В Garry's Mod таблица GM.BaseClass содержит только прямые методы sandbox, но НЕ методы base (HUDShouldDraw, OnPlayerHitGround и др.)!
function GM:CallBase(fnName, ...)
	local sb = baseclass and baseclass.Get and baseclass.Get("gamemode_sandbox")
	if sb and isfunction(sb[fnName]) and sb[fnName] ~= self[fnName] then
		return sb[fnName](self, ...)
	end

	local gb = baseclass and baseclass.Get and baseclass.Get("gamemode_base")
	if gb and isfunction(gb[fnName]) and gb[fnName] ~= self[fnName] then
		return gb[fnName](self, ...)
	end

	if self.BaseClass and isfunction(self.BaseClass[fnName]) and self.BaseClass[fnName] ~= self[fnName] then
		return self.BaseClass[fnName](self, ...)
	end
end

function GM:CreateTeams()
	team.SetUp(TEAM_TERRORIST, "Террористы (T)", Color(225, 70, 55, 255), true)
	team.SetSpawnPoint(TEAM_TERRORIST, { "ent_css_spawn_t", "info_player_terrorist", "info_player_rebel", "info_player_start" })

	team.SetUp(TEAM_CT, "Спецназ (CT)", Color(75, 155, 240, 255), true)
	team.SetSpawnPoint(TEAM_CT, { "ent_css_spawn_ct", "info_player_counterterrorist", "info_player_combine", "info_player_start" })

	team.SetUp(TEAM_BUILD, "Строители (Sandbox)", Color(95, 205, 115, 255), true)
	team.SetSpawnPoint(TEAM_BUILD, { "info_player_start", "gmod_player_start", "info_player_counterterrorist", "info_player_terrorist" })

	team.SetUp(TEAM_SPECTATOR, "Наблюдатели", Color(170, 170, 170, 255), true)
	team.SetSpawnPoint(TEAM_SPECTATOR, { "info_player_start", "info_player_counterterrorist", "info_player_terrorist" })
end

function GM:PlayerNoClip(ply, desiredState)
	if not desiredState then return true end
	-- Строители могут летать в ноуклипе всегда; бойцы T/CT — только вне раундов (или админ в режиме песочницы)
	if ply:Team() == TEAM_BUILD then return true end
	if not GetConVar("css_rounds_enabled"):GetBool() then
		return ply:IsAdmin() or GetConVar("sbox_noclip"):GetBool()
	end
	if GetGlobalInt("CSS_RoundState", ROUND_WAITING) == ROUND_WAITING then
		return true
	end
	return false
end

include("sh_movement.lua")
include("sh_animations.lua")
