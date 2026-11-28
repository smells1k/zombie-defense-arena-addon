-- Меню выбора стороны и подразделения CS:S на клавишу [M] / [F2] (+ режим Строителя Sandbox!)

local TeamFrame = nil

function GM:OpenTeamSelectMenu()
	if IsValid(TeamFrame) then
		TeamFrame:Remove()
		TeamFrame = nil
		return
	end

	local s = CSS_UIScale and CSS_UIScale() or 1.0
	local fw = math.min(math.floor(780 * s), ScrW() - 40)
	local fh = math.min(math.floor(490 * s), ScrH() - 40)

	TeamFrame = vgui.Create("DFrame")
	TeamFrame:SetSize(fw, fh)
	TeamFrame:Center()
	TeamFrame:SetTitle("")
	TeamFrame:ShowCloseButton(true)
	TeamFrame:MakePopup()

	local previewModel = "models/player/urban.mdl"

	local isSingleSlot = game.SinglePlayer() or ((game.MaxPlayers and game.MaxPlayers() or 16) <= 1)

	TeamFrame.Paint = function(pnl, w, h)
		draw.RoundedBox(10, 0, 0, w, h, Color(14, 16, 20, 242))
		surface.SetDrawColor(255, 176, 0, 150)
		surface.DrawOutlinedRect(0, 0, w, h, 2)
		draw.SimpleText("ВЫБОР СТОРОНЫ И СКИНА (CS:S + SANDBOX)", "CSS_HUD_Medium", 18, 22, Color(255, 176, 0), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		if isSingleSlot then
			draw.SimpleText("1 слот: для ботов запустите 8–16 Игроков!", "DermaDefaultBold", w - 42, 22, Color(255, 105, 80), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
		surface.SetDrawColor(255, 176, 0, 65)
		surface.DrawLine(16, 42, w - 16, 42)
	end

	-- Кнопки быстрого добавления ботов прямо в окне выбора команды (удобно на GDroid / тачскрине!)
	if not isSingleSlot then
		local function MakeTopBotBtn(txt, cmd, xRight, bw, bgCol)
			local b = vgui.Create("DButton", TeamFrame)
			b:SetSize(bw, 26)
			b:SetPos(fw - xRight, 9)
			b:SetText("")
			b.DoClick = function()
				net.Start("CSS_AdminQuickCmd")
					net.WriteString(cmd)
				net.SendToServer()
				surface.PlaySound("UI/buttonclick.wav")
			end
			b.Paint = function(pnl, w, h)
				draw.RoundedBox(5, 0, 0, w, h, pnl:IsHovered() and Color(75, 60, 24, 245) or bgCol)
				draw.SimpleText(txt, "DermaDefaultBold", w * 0.5, h * 0.5, Color(255, 220, 130), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		MakeTopBotBtn("Кик ботов", "kick_bots", 132, 86, Color(55, 30, 30, 235))
		MakeTopBotBtn("+4 Бота", "add_bot_4", 218, 80, Color(34, 58, 38, 235))
		MakeTopBotBtn("+ Бот", "add_bot", 294, 70, Color(34, 52, 68, 235))
	end

	local leftW = math.floor(265 * s)
	local midW  = math.floor(235 * s)
	local colH  = fh - 70

	local leftPanel = vgui.Create("DPanel", TeamFrame)
	leftPanel:SetPos(16, 54)
	leftPanel:SetSize(leftW, colH)
	leftPanel.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(22, 25, 30, 200))
	end

	local midPanel = vgui.Create("DScrollPanel", TeamFrame)
	midPanel:SetPos(28 + leftW, 54)
	midPanel:SetSize(midW, colH)
	midPanel.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(22, 25, 30, 200))
	end

	local mdlX = 40 + leftW + midW
	local mdlBox = vgui.Create("DPanel", TeamFrame)
	mdlBox:SetPos(mdlX, 54)
	mdlBox:SetSize(fw - mdlX - 16, colH)
	mdlBox.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(22, 25, 30, 200))
	end

	local mdlView = vgui.Create("DModelPanel", mdlBox)
	mdlView:Dock(FILL)
	mdlView:SetFOV(42)

	local function UpdatePreview(mdl)
		if mdl and CSS_CFG.IsModelAvailable(mdl) then
			mdlView:SetVisible(true)
			mdlView:SetModel(mdl)
			local ent = mdlView:GetEntity()
			if IsValid(ent) then
				mdlView:SetLookAt(Vector(0, 0, 38))
				mdlView:SetCamPos(Vector(72, 22, 46))
			end
		end
	end
	UpdatePreview(previewModel)

	local function SendJoin(teamID, mdl)
		net.Start("CSS_JoinTeam")
			net.WriteUInt(teamID, 8)
			net.WriteString(mdl or "")
		net.SendToServer()
		surface.PlaySound("UI/buttonclickrelease.wav")
		if IsValid(TeamFrame) then
			TeamFrame:Remove()
			TeamFrame = nil
		end
	end

	local function PopulateSubModels(teamID)
		midPanel:Clear()

		local list = CSS_CFG.TeamModels[teamID]
		if not list then return end

		UpdatePreview(list[1].model)

		local rowH = math.floor(46 * s)
		for i, entry in ipairs(list) do
			local b = midPanel:Add("DButton")
			b:Dock(TOP)
			b:DockMargin(8, 6, 8, 0)
			b:SetTall(rowH)
			b:SetText("")
			b.OnCursorEntered = function()
				UpdatePreview(entry.model)
			end
			b.DoClick = function()
				SendJoin(teamID, entry.model)
			end
			b.Paint = function(pnl, w, h)
				draw.RoundedBox(6, 0, 0, w, h, pnl:IsHovered() and Color(60, 50, 24, 235) or Color(32, 36, 44, 220))
				draw.SimpleText(i .. ". " .. entry.name, "CSS_HUD_Small", 10, h * 0.5, Color(255, 215, 130), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			end
		end

		local randBtn = midPanel:Add("DButton")
		randBtn:Dock(TOP)
		randBtn:DockMargin(8, 12, 8, 0)
		randBtn:SetTall(math.floor(40 * s))
		randBtn:SetText("")
		randBtn.DoClick = function()
			local pick = list[math.random(#list)]
			SendJoin(teamID, pick.model)
		end
		randBtn.Paint = function(pnl, w, h)
			draw.RoundedBox(6, 0, 0, w, h, pnl:IsHovered() and Color(45, 70, 45, 235) or Color(28, 46, 32, 220))
			draw.SimpleText("Случайное подразделение", "CSS_HUD_Small", w * 0.5, h * 0.5, Color(160, 245, 170), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local optH = math.floor(58 * s)
	local function AddTeamOption(title, subtitle, col, action)
		local btn = vgui.Create("DButton", leftPanel)
		btn:Dock(TOP)
		btn:DockMargin(8, 8, 8, 0)
		btn:SetTall(optH)
		btn:SetText("")
		btn.DoClick = action
		btn.Paint = function(pnl, w, h)
			draw.RoundedBox(6, 0, 0, w, h, pnl:IsHovered() and Color(45, 48, 58, 240) or Color(30, 34, 42, 225))
			surface.SetDrawColor(col.r, col.g, col.b, 195)
			surface.DrawRect(0, 0, 5, h)
			draw.SimpleText(title, "CSS_HUD_Small", 14, h * 0.34, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(subtitle, "DermaDefault", 14, h * 0.70, Color(195, 195, 195), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	AddTeamOption(
		"1. Террористы (" .. #team.GetPlayers(TEAM_TERRORIST) .. ")",
		"Закладка C4 / Удержание",
		Color(240, 85, 65),
		function() PopulateSubModels(TEAM_TERRORIST) end
	)

	AddTeamOption(
		"2. Спецназ CT (" .. #team.GetPlayers(TEAM_CT) .. ")",
		"Обезвреживание / Спасение",
		Color(85, 170, 255),
		function() PopulateSubModels(TEAM_CT) end
	)

	AddTeamOption(
		"3. Автовыбор стороны",
		"За команду с меньшим составом",
		Color(255, 195, 70),
		function() SendJoin(0, "") end
	)

	AddTeamOption(
		"4. Строители Sandbox (" .. #team.GetPlayers(TEAM_BUILD) .. ")",
		"Q-меню, Физган, Ноуклип, Разметка",
		Color(100, 225, 120),
		function() SendJoin(TEAM_BUILD, "") end
	)

	AddTeamOption(
		"5. Наблюдатели",
		"Режим свободной камеры",
		Color(180, 180, 180),
		function() SendJoin(TEAM_SPECTATOR, "") end
	)

	PopulateSubModels(TEAM_CT)
end

net.Receive("CSS_OpenTeamMenu", function()
	if GAMEMODE and GAMEMODE.OpenTeamSelectMenu then
		GAMEMODE:OpenTeamSelectMenu()
	end
end)
