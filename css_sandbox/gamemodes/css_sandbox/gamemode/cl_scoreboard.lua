-- Таблица счёта CS:S на [TAB] + Быстрая панель управления ботами / сложностью ИИ / Sandbox / раундами (ПКМ в TAB включает курсор!)

local ScorePanel = nil

local function SendAdminCmd(cmd)
	net.Start("CSS_AdminQuickCmd")
		net.WriteString(cmd)
	net.SendToServer()
	surface.PlaySound("UI/buttonclick.wav")
end

local function CreateTeamSection(parent, teamID, title, headerCol, panelW)
	local players = team.GetPlayers(teamID)
	table.sort(players, function(a, b) return a:Frags() > b:Frags() end)

	local sec = parent:Add("DPanel")
	sec:Dock(TOP)
	sec:DockMargin(12, 8, 12, 4)
	local rowH = 30
	sec:SetTall(34 + math.max(1, #players) * rowH)
	sec.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(20, 23, 28, 215))
		draw.RoundedBoxEx(6, 0, 0, w, 30, headerCol, true, true, false, false)

		draw.SimpleText(title .. "  —  Счёт: " .. team.GetScore(teamID) .. "  (" .. #players .. " игр.)", "CSS_HUD_Small", 12, 15, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("СТАТУС", "CSS_HUD_Small", w - 270, 15, Color(230, 230, 230), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("ДЕНЬГИ", "CSS_HUD_Small", w - 185, 15, Color(230, 230, 230), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText("УБ.", "CSS_HUD_Small", w - 125, 15, Color(230, 230, 230), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText("СМ.", "CSS_HUD_Small", w - 75, 15, Color(230, 230, 230), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		draw.SimpleText("ПИНГ", "CSS_HUD_Small", w - 16, 15, Color(230, 230, 230), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
	end

	if #players == 0 then
		local empty = vgui.Create("DLabel", sec)
		empty:SetPos(14, 36)
		empty:SetSize(400, 24)
		empty:SetText("Пока нет игроков в этой команде")
		empty:SetTextColor(Color(150, 150, 150))
		return
	end

	local me = LocalPlayer()
	local innerW = panelW - 24
	for i, p in ipairs(players) do
		local row = vgui.Create("DPanel", sec)
		row:SetPos(0, 32 + (i - 1) * rowH)
		row:SetSize(innerW, rowH - 2)
		row.Paint = function(pnl, w, h)
			if not IsValid(p) then return end
			if p == me then
				draw.RoundedBox(4, 4, 0, w - 8, h, Color(255, 176, 0, 35))
			end

			local nameCol = p:Alive() and Color(245, 245, 245) or Color(145, 145, 145)
			local dispName = p:Nick()
			local ctrlBot = p:GetNWString("CSS_ControlledBot", "")
			if ctrlBot ~= "" then
				dispName = dispName .. " (" .. ctrlBot .. ")"
			end
			draw.SimpleText(dispName, "DermaDefaultBold", 14, h * 0.5, nameCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Значки Доминирования CS:S в таблице счёта!
			local domRelation = (IsValid(me) and p ~= me and CSS_GetDominationRelation) and CSS_GetDominationRelation(me:EntIndex(), p:EntIndex()) or nil
			local domCount    = p:GetNWInt("CSS_DomCount", 0)

			local status = ""
			local statusCol = Color(200, 200, 200)
			if domRelation == "nemesis" then
				status = "☠ ДОМИНАТОР"
				statusCol = Color(255, 80, 70)
			elseif domRelation == "dominating" then
				status = "★ ПОДАВЛЕН"
				statusCol = Color(255, 205, 55)
			elseif not p:Alive() then
				status = "МЁРТВ"
				statusCol = Color(215, 85, 80)
			elseif p:HasWeapon("weapon_css_c4") then
				status = "БОМБА C4"
				statusCol = Color(255, 165, 50)
			elseif p:GetNWBool("CSS_HasDefuser", false) then
				status = "САПЁР"
				statusCol = Color(110, 200, 255)
			elseif domCount > 0 then
				status = "ДОМ x" .. tostring(domCount)
				statusCol = Color(255, 205, 70)
			end
			draw.SimpleText(status, "DermaDefaultBold", w - 270, h * 0.5, statusCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

			-- В CS:S деньги видны только союзникам и наблюдателям!
			local showMoney = (not IsValid(me)) or (me:Team() == p:Team()) or (me:Team() == TEAM_SPECTATOR) or (me:Team() == TEAM_BUILD)
			local moneyStr = showMoney and ("$" .. string.Comma(p:GetNWInt("CSS_Money", 0))) or "—"
			draw.SimpleText(moneyStr, "DermaDefaultBold", w - 185, h * 0.5, Color(110, 235, 120), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

			draw.SimpleText(tostring(p:Frags()), "DermaDefaultBold", w - 125, h * 0.5, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			draw.SimpleText(tostring(p:Deaths()), "DermaDefaultBold", w - 75, h * 0.5, Color(200, 200, 200), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			draw.SimpleText(p:IsBot() and "BOT" or tostring(p:Ping()), "DermaDefault", w - 16, h * 0.5, Color(180, 180, 180), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end
end

function GM:ScoreboardShow()
	if IsValid(ScorePanel) then ScorePanel:Remove() end

	-- Сразу включаем курсор/тач, чтобы на GDroid (Android) и ПК все кнопки в TAB нажимались в одно касание!
	gui.EnableScreenClicker(true)

	local fw = math.min(900, ScrW() - 28)
	local fh = math.min(640, ScrH() - 36)
	ScorePanel = vgui.Create("EditablePanel")
	ScorePanel:SetSize(fw, fh)
	ScorePanel:Center()

	local isSingleSlot = game.SinglePlayer() or ((game.MaxPlayers and game.MaxPlayers() or 16) <= 1)

	ScorePanel.Paint = function(pnl, w, h)
		draw.RoundedBox(10, 0, 0, w, h, Color(12, 14, 18, 242))
		surface.SetDrawColor(255, 176, 0, 150)
		surface.DrawOutlinedRect(0, 0, w, h, 2)

		draw.SimpleText("CS:S SANDBOX  —  " .. string.upper(game.GetMap()), "CSS_HUD_Medium", 18, 22, Color(255, 176, 0), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local hintTxt = isSingleSlot
			and "Для ботов запустите карту на 8–16 Игроков (не Одиночную игру)!"
			or ("Ботов: " .. tostring(#player.GetBots()) .. "  |  Все кнопки ниже кликабельны")
		local hintCol = isSingleSlot and Color(255, 110, 85) or Color(195, 205, 215)
		draw.SimpleText(hintTxt, "CSS_HUD_Small", w - 18, 22, hintCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(255, 176, 0, 65)
		surface.DrawLine(14, 42, w - 14, 42)
	end

	local ply = LocalPlayer()
	local canManageServer = IsValid(ply) and (ply:IsAdmin() or ply:IsSuperAdmin() or ply:EntIndex() == 1)
	local bottomBarsHeight = canManageServer and 136 or 94

	local scroll = vgui.Create("DScrollPanel", ScorePanel)
	scroll:SetPos(0, 46)
	scroll:SetSize(fw, fh - 46 - bottomBarsHeight)

	CreateTeamSection(scroll, TEAM_CT, "СПЕЦНАЗ (COUNTER-TERRORISTS)", Color(40, 105, 185, 225), fw)
	CreateTeamSection(scroll, TEAM_TERRORIST, "ТЕРРОРИСТЫ (TERRORISTS)", Color(175, 50, 40, 225), fw)

	if #team.GetPlayers(TEAM_BUILD) > 0 then
		CreateTeamSection(scroll, TEAM_BUILD, "СТРОИТЕЛИ SANDBOX", Color(40, 130, 60, 225), fw)
	end
	if #team.GetPlayers(TEAM_SPECTATOR) > 0 then
		CreateTeamSection(scroll, TEAM_SPECTATOR, "НАБЛЮДАТЕЛИ", Color(85, 85, 90, 225), fw)
	end

	-- Ряд Управления союзными ботами (Перехват бота после смерти + Радио-команды отряду!)
	local squadBarY = canManageServer and (fh - 130) or (fh - 88)
	local squadBar = vgui.Create("DPanel", ScorePanel)
	squadBar:SetPos(12, squadBarY)
	squadBar:SetSize(fw - 24, 38)
	squadBar.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(18, 25, 32, 238))
	end

	local function AddSquadBtn(label, colBg, colText, wBtn, cmdStr, closeTab)
		local b = vgui.Create("DButton", squadBar)
		b:Dock(LEFT)
		b:DockMargin(5, 4, 0, 4)
		b:SetWide(wBtn)
		b:SetText("")
		b.DoClick = function()
			SendAdminCmd(cmdStr)
			if closeTab then GAMEMODE:ScoreboardHide() end
		end
		b.Paint = function(pnl, w, h)
			draw.RoundedBox(4, 0, 0, w, h, pnl:IsHovered() and Color(70, 60, 28, 245) or colBg)
			draw.SimpleText(label, "DermaDefaultBold", w * 0.5, h * 0.5, colText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	AddSquadBtn("ВЗЯТЬ БОТА [E]", Color(22, 74, 38, 240), Color(145, 255, 160), 138, "takeover_bot", true)
	AddSquadBtn("БОТЫ: ЗА МНОЙ!", Color(28, 54, 76, 235), Color(165, 225, 255), 136, "bot_order_follow", true)
	AddSquadBtn("АТАКА / ЗАЩИТА А", Color(66, 44, 24, 235), Color(255, 215, 135), 138, "bot_order_a", true)
	AddSquadBtn("АТАКА / ЗАЩИТА B", Color(66, 36, 28, 235), Color(255, 195, 135), 138, "bot_order_b", true)
	AddSquadBtn("В УКРЫТИЕ!", Color(42, 56, 36, 235), Color(195, 245, 165), 116, "bot_order_hold", true)
	AddSquadBtn("СВОБОДНО", Color(44, 44, 52, 235), Color(220, 220, 230), 106, "bot_order_free", true)

	-- Ряд 1: Сенсорная/быстрая панель игрока (Закупка, Автозакуп, Команда, Глушитель, Выбросить оружие — идеально для GDroid!)
	local playerBarY = canManageServer and (fh - 88) or (fh - 46)
	local playerBar = vgui.Create("DPanel", ScorePanel)
	playerBar:SetPos(12, playerBarY)
	playerBar:SetSize(fw - 24, 38)
	playerBar.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(22, 27, 34, 235))
	end

	local function AddPlayerActionBtn(label, colBg, colText, wBtn, fn)
		local b = vgui.Create("DButton", playerBar)
		b:Dock(LEFT)
		b:DockMargin(5, 4, 0, 4)
		b:SetWide(wBtn)
		b:SetText("")
		b.DoClick = function()
			surface.PlaySound("UI/buttonclick.wav")
			fn()
		end
		b.Paint = function(pnl, w, h)
			draw.RoundedBox(4, 0, 0, w, h, pnl:IsHovered() and Color(70, 60, 28, 245) or colBg)
			local txt = isfunction(label) and label() or label
			draw.SimpleText(txt, "DermaDefaultBold", w * 0.5, h * 0.5, colText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	AddPlayerActionBtn("ЗАКУПКА [B]", Color(30, 65, 42, 235), Color(145, 255, 165), 102, function()
		GAMEMODE:ScoreboardHide()
		if GAMEMODE.ToggleBuyMenu then GAMEMODE:ToggleBuyMenu() end
	end)

	AddPlayerActionBtn("АВТОЗАКУП", Color(32, 55, 68, 235), Color(150, 225, 255), 96, function()
		net.Start("CSS_AutoBuy")
		net.SendToServer()
	end)

	AddPlayerActionBtn("КОМАНДА [M]", Color(48, 44, 66, 235), Color(210, 195, 255), 102, function()
		GAMEMODE:ScoreboardHide()
		if GAMEMODE.OpenTeamSelectMenu then GAMEMODE:OpenTeamSelectMenu() end
	end)

	AddPlayerActionBtn("РЕСПАВН", Color(26, 68, 58, 235), Color(150, 255, 225), 84, function()
		GAMEMODE:ScoreboardHide()
		SendAdminCmd("respawn_now")
	end)

	AddPlayerActionBtn("ЗА БОТА [E]", Color(28, 72, 38, 240), Color(165, 255, 165), 98, function()
		GAMEMODE:ScoreboardHide()
		SendAdminCmd("takeover_bot")
	end)

	AddPlayerActionBtn(function()
		return CSS_GetAimAssistShortLabel and CSS_GetAimAssistShortLabel() or "НАВОДКА: ВКЛ"
	end, Color(62, 34, 68, 235), Color(255, 185, 255), 132, function()
		if CSS_CycleAimAssistMode then CSS_CycleAimAssistMode() end
	end)

	AddPlayerActionBtn("ГЛУШ. [T]", Color(58, 48, 28, 235), Color(255, 220, 130), 86, function()
		SendAdminCmd("toggle_silencer")
	end)

	AddPlayerActionBtn("БРОСИТЬ [G]", Color(58, 34, 34, 235), Color(255, 175, 165), 96, function()
		SendAdminCmd("drop_weapon")
	end)

	-- Ряд 2: Нижняя панель быстрого управления ботами и сервером для Админа / Хоста (работает на GDroid через CreateNextBot!)
	if canManageServer then
		local bar = vgui.Create("DPanel", ScorePanel)
		bar:SetPos(12, fh - 44)
		bar:SetSize(fw - 24, 38)
		bar.Paint = function(pnl, w, h)
			draw.RoundedBox(6, 0, 0, w, h, Color(24, 28, 34, 232))
		end

		local function AddAdminBtn(label, cmd, wBtn)
			local b = vgui.Create("DButton", bar)
			b:Dock(LEFT)
			b:DockMargin(5, 5, 0, 5)
			b:SetWide(wBtn or 105)
			b:SetText("")
			b.DoClick = function() SendAdminCmd(cmd) end
			b.Paint = function(pnl, w, h)
				draw.RoundedBox(4, 0, 0, w, h, pnl:IsHovered() and Color(70, 55, 22, 240) or Color(38, 42, 50, 230))
				local txt = isfunction(label) and label() or label
				draw.SimpleText(txt, "DermaDefaultBold", w * 0.5, h * 0.5, Color(255, 205, 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		AddAdminBtn("+ Бот", "add_bot", 72)
		AddAdminBtn("+4 Бота", "add_bot_4", 82)
		AddAdminBtn("Кик ботов", "kick_bots", 88)
		AddAdminBtn(function()
			local d = GetConVar("css_bot_difficulty"):GetInt()
			if d == 1 then return "ИИ: НОВИЧОК"
			elseif d == 3 then return "ИИ: ЭКСПЕРТ"
			else return "ИИ: ОПЫТНЫЙ" end
		end, "cycle_bot_diff", 112)
		AddAdminBtn("Рестарт", "restart_round", 80)
		AddAdminBtn(function()
			return GetConVar("css_rounds_enabled"):GetBool() and "Раунды: ВКЛ" or "Раунды: ВЫКЛ"
		end, "toggle_rounds", 106)
		AddAdminBtn(function()
			local m = GetConVar("css_sandbox_mode"):GetInt()
			if m == 1 then return "Q-меню: ВСЕМ"
			elseif m == 0 then return "Q-меню: СТРОЙ"
			else return "Q-меню: ВЫКЛ" end
		end, "cycle_sandbox", 114)
		AddAdminBtn(function()
			return GetConVar("css_buy_anywhere"):GetBool() and "Закуп: ВЕЗДЕ" or "Закуп: СПАВН"
		end, "toggle_buy_anywhere", 110)
	end

	return true
end

function GM:ScoreboardHide()
	gui.EnableScreenClicker(false)
	if IsValid(ScorePanel) then
		ScorePanel:Remove()
		ScorePanel = nil
	end
end
