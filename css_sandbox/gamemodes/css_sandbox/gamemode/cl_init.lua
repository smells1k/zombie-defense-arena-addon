include("shared.lua")

function CSS_UIScale()
	return math.Clamp(ScrH() / 1080, 0.72, 1.55)
end

local function RegisterCSSFonts()
	local s = CSS_UIScale()

	surface.CreateFont("CSS_HUD_Digits", {
		font = "Trebuchet MS",
		size = math.floor(34 * s),
		weight = 900,
		antialias = true,
	})

	surface.CreateFont("CSS_HUD_Large", {
		font = "Tahoma",
		size = math.floor(23 * s),
		weight = 800,
		antialias = true,
	})

	surface.CreateFont("CSS_HUD_Medium", {
		font = "Tahoma",
		size = math.floor(17 * s),
		weight = 700,
		antialias = true,
	})

	surface.CreateFont("CSS_HUD_Small", {
		font = "Tahoma",
		size = math.floor(13 * s),
		weight = 600,
		antialias = true,
	})

	surface.CreateFont("CSS_Icons_HUD", {
		font = "csd",
		size = math.floor(44 * s),
		weight = 500,
		antialias = true,
		additive = true,
	})

	surface.CreateFont("CSS_Icons_Row", {
		font = "csd",
		size = math.floor(30 * s),
		weight = 500,
		antialias = true,
		additive = true,
	})

	surface.CreateFont("CSS_Icons_Big", {
		font = "csd",
		size = math.floor(78 * s),
		weight = 500,
		antialias = true,
		additive = true,
	})
end

RegisterCSSFonts()

function GM:OnScreenSizeChanged(oldW, oldH)
	RegisterCSSFonts()
	self:CallBase("OnScreenSizeChanged", oldW, oldH)
end

include("cl_hud.lua")
include("cl_buymenu.lua")
include("cl_teamselect.lua")
include("cl_scoreboard.lua")
include("cl_aimassist.lua")

-- Убираем назойливые обучающие таблички Sandbox («Нажмите и удерживайте Q...»), чтобы они не перекрывали интерфейс CS:S!
local function SuppressSandboxTutorialHints()
	timer.Remove("HintSystem_OpeningMenu")
	timer.Remove("HintSystem_Annoy1")
	timer.Remove("HintSystem_Annoy2")
end
SuppressSandboxTutorialHints()

hook.Add("InitPostEntity", "CSS_CheckMountedContent", function()
	SuppressSandboxTutorialHints()
	timer.Simple(2, function()
		SuppressSandboxTutorialHints()
		if not IsMounted("cstrike") then
			chat.AddText(
				Color(255, 85, 65), "[CS:S Gamemode] Внимание: ",
				Color(255, 225, 180), "Контент Counter-Strike: Source (cstrike) не отмечен в главном меню Garry's Mod! Включите галочку CS:S (иконка геймпада внизу справа), чтобы работали все модели, карты и звуки."
			)
		else
			chat.AddText(
				Color(255, 176, 0), "[CS:S Sandbox] ",
				Color(230, 230, 230), "Управление (ПК и GDroid): ",
				Color(120, 255, 120), "[TAB] или [C] — сенсорная панель (Закупка, Команда, Глушитель, +Боты)  |  [B] Закупка  [M] Команда  [G] Выбросить"
			)
		end

		if game.SinglePlayer() or ((game.MaxPlayers and game.MaxPlayers() or 16) <= 1) then
			chat.AddText(
				Color(255, 105, 70), "[CS:S Боты] ",
				Color(255, 225, 180), "Вы запустили Одиночную игру (1 слот) — движок GMod/GDroid не позволяет спавнить ботов при лимите 1 игрок! Чтобы играть с ботами, нажмите «Начать новую игру» и выберите «8 Игроков» или «16 Игроков»."
			)
		end
	end)
end)

-- Жёсткая защита на клиенте: никогда не рисуем viewmodel пушки и руки от 1-го лица у мёртвого игрока!
function GM:PreDrawViewModel(vm, ply, weapon)
	local lp = LocalPlayer()
	if not IsValid(lp) then return true end
	if not lp:Alive() and lp:GetObserverMode() ~= OBS_MODE_IN_EYE then
		return true
	end
	if IsValid(weapon) and weapon.PreDrawViewModel then
		return weapon:PreDrawViewModel(vm, weapon, ply)
	end
	return false
end

-- Отрисовка рук первого лица (c_arms_cstrike) для всех пушек с UseHands = true
function GM:PostDrawViewModel(vm, ply, weapon)
	local lp = LocalPlayer()
	if not IsValid(lp) or (not lp:Alive() and lp:GetObserverMode() ~= OBS_MODE_IN_EYE) then
		return
	end
	if IsValid(weapon) and weapon.GetIronsights and weapon:GetIronsights() then
		if weapon.ScopeType == "sniper" or (weapon.ScopeType == "tactical" and (weapon.ADSBlend or 0) >= 0.52) then
			return
		end
	end
	if IsValid(weapon) and (weapon.UseHands or not weapon:IsScripted()) then
		local hands = ply:GetHands()
		if IsValid(hands) then
			hands:DrawModel()
		end
	end
end

-- Разрешаем открывать контекстное меню [C] ДАЖЕ ПОСЛЕ СМЕРТИ (базовый Sandbox блокирует C у мёртвых игроков!),
-- чтобы сенсорная панель GDroid и кнопки «Возродиться» / «За бота» работали всегда!
function GM:ContextMenuOpen()
	return true
end

-- Контроль открытия Q-меню Sandbox в зависимости от css_sandbox_mode
function GM:SpawnMenuOpen()
	local ply = LocalPlayer()
	if not IsValid(ply) then return false end

	local mode = GetConVar("css_sandbox_mode"):GetInt()
	if mode == 2 then
		return false
	elseif mode == 1 then
		return true
	else
		if ply:Team() == TEAM_BUILD then return true end
		if not GetConVar("css_rounds_enabled"):GetBool() then return true end
		if GetGlobalInt("CSS_RoundState", ROUND_WAITING) == ROUND_WAITING then return true end
		ply:PrintMessage(HUD_PRINTCENTER, "Q-меню доступно в команде «Строители» [M] (или поставьте css_sandbox_mode 1)")
		return false
	end
end

local function SendQuickPlayerNet(act)
	net.Start("CSS_AdminQuickCmd")
		net.WriteString(act)
	net.SendToServer()
end

-- Перехват стандартных биндов движка Source (работает и для клавиш ПК, и для экранных кнопок GDroid на Android!):
-- Когда игрок мёртв: Огонь/Прыжок -> Возродиться! Кнопка «Рука» (+use / E) -> Играть за бота!
function GM:PlayerBindPress(ply, bind, pressed)
	if not pressed or not IsValid(ply) then return end
	local b = string.lower(tostring(bind or ""))

	if not ply:Alive() and ply:Team() ~= TEAM_SPECTATOR then
		if string.find(b, "+use", 1, true) then
			SendQuickPlayerNet("takeover_bot")
			return true
		elseif (string.find(b, "+attack", 1, true) and not string.find(b, "+attack2", 1, true)) or string.find(b, "+jump", 1, true) then
			SendQuickPlayerNet("respawn_now")
			return false
		end
	end

	if string.find(b, "gm_showteam", 1, true) then
		if self.OpenTeamSelectMenu then self:OpenTeamSelectMenu() end
		return true
	elseif string.find(b, "gm_showspare1", 1, true) then
		net.Start("CSS_AutoBuy")
		net.SendToServer()
		return true
	elseif string.find(b, "gm_showspare2", 1, true) then
		net.Start("CSS_ReBuy")
		net.SendToServer()
		return true
	end
end

-- Горячие клавиши CS:S (прямые net-пакеты без блокировок RunConsoleCommand!)
local KeyCooldowns = {}
local function TriggerOnce(keyEnum, fn)
	if not keyEnum then return end
	if input.IsKeyDown(keyEnum) then
		if not KeyCooldowns[keyEnum] then
			KeyCooldowns[keyEnum] = true
			fn()
		end
	else
		KeyCooldowns[keyEnum] = false
	end
end

hook.Add("Think", "CSS_ClientHotkeys", function()
	if gui.IsGameUIVisible() or gui.IsConsoleVisible() then return end
	if vgui.GetKeyboardFocus() ~= nil then return end -- Игрок печатает в чат или поле ввода!

	local lp = LocalPlayer()
	local isDead = IsValid(lp) and not lp:Alive() and lp:Team() ~= TEAM_SPECTATOR

	TriggerOnce(KEY_E, function()
		if isDead then
			SendQuickPlayerNet("takeover_bot")
		end
	end)

	TriggerOnce(KEY_SPACE, function()
		if isDead then
			SendQuickPlayerNet("respawn_now")
		end
	end)

	TriggerOnce(KEY_B, function()
		if GAMEMODE.ToggleBuyMenu then GAMEMODE:ToggleBuyMenu() end
	end)

	TriggerOnce(KEY_G, function()
		SendQuickPlayerNet("drop_weapon")
	end)

	TriggerOnce(KEY_M, function()
		if GAMEMODE.OpenTeamSelectMenu then GAMEMODE:OpenTeamSelectMenu() end
	end)

	TriggerOnce(KEY_N, function()
		SendQuickPlayerNet("toggle_nvg")
	end)

	TriggerOnce(KEY_T, function()
		SendQuickPlayerNet("toggle_silencer")
	end)

	TriggerOnce(KEY_Z, function()
		SendQuickPlayerNet("bot_order_follow")
	end)

	TriggerOnce(KEY_X, function()
		SendQuickPlayerNet("bot_order_hold")
	end)

	TriggerOnce(KEY_V, function()
		SendQuickPlayerNet("bot_order_free")
	end)

	TriggerOnce(KEY_F3, function()
		net.Start("CSS_AutoBuy")
		net.SendToServer()
	end)

	TriggerOnce(KEY_F4, function()
		net.Start("CSS_ReBuy")
		net.SendToServer()
	end)

	TriggerOnce(KEY_COMMA, function()
		net.Start("CSS_BuyAmmo")
			net.WriteUInt(CSS_SLOT_PRIMARY, 4)
		net.SendToServer()
	end)

	TriggerOnce(KEY_PERIOD, function()
		net.Start("CSS_BuyAmmo")
			net.WriteUInt(CSS_SLOT_SECONDARY, 4)
		net.SendToServer()
	end)
end)

net.Receive("CSS_RadioSound", function()
	local snd = net.ReadString()
	if snd and snd ~= "" then
		surface.PlaySound(snd)
	end
end)

-- Консольные команды для удобной привязки кастомных сенсорных кнопок в GDroid (Touch Controls) или консоли:
concommand.Add("buymenu", function()
	if GAMEMODE and GAMEMODE.ToggleBuyMenu then GAMEMODE:ToggleBuyMenu() end
end)
concommand.Add("css_buy", function()
	if GAMEMODE and GAMEMODE.ToggleBuyMenu then GAMEMODE:ToggleBuyMenu() end
end)
concommand.Add("chooseteam", function()
	if GAMEMODE and GAMEMODE.OpenTeamSelectMenu then GAMEMODE:OpenTeamSelectMenu() end
end)
concommand.Add("css_team", function()
	if GAMEMODE and GAMEMODE.OpenTeamSelectMenu then GAMEMODE:OpenTeamSelectMenu() end
end)
concommand.Add("autobuy", function()
	net.Start("CSS_AutoBuy")
	net.SendToServer()
end)
concommand.Add("rebuy", function()
	net.Start("CSS_ReBuy")
	net.SendToServer()
end)

-- Компактная двухрядная сенсорная панель CS:S в контекстном меню [C] (в GDroid всегда есть кнопка C на экране!)
local ContextTouchBar = nil
hook.Add("OnContextMenuOpen", "CSS_ContextTouchBar", function()
	timer.Simple(0, function()
		if not IsValid(g_ContextMenu) then return end
		if IsValid(ContextTouchBar) then ContextTouchBar:Remove() end

		local barW = math.min(860, ScrW() - 20)
		ContextTouchBar = vgui.Create("DPanel", g_ContextMenu)
		ContextTouchBar:SetSize(barW, 82)
		ContextTouchBar:SetPos(math.floor((ScrW() - barW) * 0.5), 38)
		ContextTouchBar.Paint = function(pnl, w, h)
			draw.RoundedBox(8, 0, 0, w, h, Color(14, 17, 22, 240))
			surface.SetDrawColor(255, 176, 0, 160)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end

		local row1 = vgui.Create("DPanel", ContextTouchBar)
		row1:SetPos(2, 2)
		row1:SetSize(barW - 4, 38)
		row1.Paint = nil

		local row2 = vgui.Create("DPanel", ContextTouchBar)
		row2:SetPos(2, 41)
		row2:SetSize(barW - 4, 38)
		row2.Paint = nil

		local function AddRowBtn(parent, txt, bw, bgCol, fn)
			local b = vgui.Create("DButton", parent)
			b:Dock(LEFT)
			b:DockMargin(5, 4, 0, 4)
			b:SetWide(bw)
			b:SetText("")
			b.DoClick = function()
				surface.PlaySound("UI/buttonclick.wav")
				fn()
			end
			b.Paint = function(pnl, w, h)
				draw.RoundedBox(5, 0, 0, w, h, pnl:IsHovered() and Color(72, 58, 24, 245) or bgCol)
				local labelStr = isfunction(txt) and txt() or txt
				draw.SimpleText(labelStr, "DermaDefaultBold", w * 0.5, h * 0.5, Color(255, 225, 145), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		-- Ряд 1: Снаряжение, Наводка, Добавление ботов
		AddRowBtn(row1, "ЗАКУПКА", 84, Color(28, 62, 40, 235), function()
			if g_ContextMenu and g_ContextMenu.Close then g_ContextMenu:Close() end
			if GAMEMODE.ToggleBuyMenu then GAMEMODE:ToggleBuyMenu() end
		end)
		AddRowBtn(row1, "АВТОЗАКУП", 88, Color(30, 52, 66, 235), function()
			net.Start("CSS_AutoBuy")
			net.SendToServer()
		end)
		AddRowBtn(row1, "КОМАНДА", 84, Color(46, 40, 64, 235), function()
			if g_ContextMenu and g_ContextMenu.Close then g_ContextMenu:Close() end
			if GAMEMODE.OpenTeamSelectMenu then GAMEMODE:OpenTeamSelectMenu() end
		end)
		AddRowBtn(row1, function()
			return CSS_GetAimAssistShortLabel and CSS_GetAimAssistShortLabel() or "НАВОДКА"
		end, 134, Color(52, 36, 62, 235), function()
			if CSS_CycleAimAssistMode then CSS_CycleAimAssistMode() end
		end)
		AddRowBtn(row1, "ГЛУШ.", 62, Color(56, 46, 26, 235), function()
			net.Start("CSS_AdminQuickCmd")
				net.WriteString("toggle_silencer")
			net.SendToServer()
		end)
		AddRowBtn(row1, "БРОСИТЬ", 70, Color(56, 32, 32, 235), function()
			SendQuickPlayerNet("drop_weapon")
		end)
		AddRowBtn(row1, "+БОТ", 56, Color(32, 50, 66, 235), function()
			SendQuickPlayerNet("add_bot")
		end)
		AddRowBtn(row1, "+4 БОТА", 68, Color(32, 58, 38, 235), function()
			SendQuickPlayerNet("add_bot_4")
		end)
		AddRowBtn(row1, "КИК", 52, Color(54, 28, 28, 235), function()
			SendQuickPlayerNet("kick_bots")
		end)

		-- Ряд 2: Возрождение + Управление ботами (Перехват бота [E] + Радио-команды отряду!)
		local function SendBotQuick(act, closeMenu)
			SendQuickPlayerNet(act)
			if closeMenu and g_ContextMenu and g_ContextMenu.Close then
				g_ContextMenu:Close()
			end
		end

		AddRowBtn(row2, "РЕСПАВН", 92, Color(26, 68, 58, 240), function()
			SendBotQuick("respawn_now", true)
		end)
		AddRowBtn(row2, "ЗА БОТА [E]", 110, Color(24, 72, 38, 240), function()
			SendBotQuick("takeover_bot", true)
		end)
		AddRowBtn(row2, "БОТЫ: ЗА МНОЙ!", 122, Color(28, 54, 74, 235), function()
			SendBotQuick("bot_order_follow", true)
		end)
		AddRowBtn(row2, "БОТЫ: НА А!", 98, Color(64, 44, 24, 235), function()
			SendBotQuick("bot_order_a", true)
		end)
		AddRowBtn(row2, "БОТЫ: НА B!", 98, Color(64, 38, 28, 235), function()
			SendBotQuick("bot_order_b", true)
		end)
		AddRowBtn(row2, "В УКРЫТИЕ!", 100, Color(42, 52, 36, 235), function()
			SendBotQuick("bot_order_hold", true)
		end)
		AddRowBtn(row2, "СВОБОДНО", 92, Color(44, 44, 52, 235), function()
			SendBotQuick("bot_order_free", true)
		end)
	end)
end)
