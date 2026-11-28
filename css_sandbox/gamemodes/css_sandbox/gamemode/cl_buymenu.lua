-- Меню закупки CS:S на клавишу [B] с центрированным 3D-превью моделей, иконками оружия и комбинациями клавиш (B-4-3, B-1-4, B-8-2!)

local BuyFrame = nil

local function DrawStatBar(x, y, w, h, label, frac, valText)
	draw.SimpleText(label, "CSS_HUD_Small", x, y - 3, Color(215, 215, 215), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
	draw.SimpleText(valText or "", "CSS_HUD_Small", x + w, y - 3, Color(255, 195, 65), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
	draw.RoundedBox(4, x, y, w, h, Color(28, 32, 38, 235))
	draw.RoundedBox(4, x + 1, y + 1, math.floor((w - 2) * math.Clamp(frac, 0, 1)), h - 2, Color(240, 165, 25, 230))
end

function GM:ToggleBuyMenu()
	if IsValid(BuyFrame) then
		BuyFrame:Remove()
		BuyFrame = nil
		return
	end

	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end

	if not ply:GetNWBool("CSS_InBuyZone", false) then
		ply:PrintMessage(HUD_PRINTCENTER, "Вы вне зоны закупки! (Вернитесь на спавн или включите css_buy_anywhere 1)")
		surface.PlaySound("buttons/button10.wav")
		return
	end

	local s = CSS_UIScale and CSS_UIScale() or 1.0
	local fw = math.min(math.floor(960 * s), ScrW() - 40)
	local fh = math.min(math.floor(600 * s), ScrH() - 40)

	BuyFrame = vgui.Create("DFrame")
	BuyFrame:SetSize(fw, fh)
	BuyFrame:Center()
	BuyFrame:SetTitle("")
	BuyFrame:ShowCloseButton(false)
	BuyFrame:MakePopup()

	-- keyboardPickCategory = true позволяет сразу нажать цифру категории 1..8 (классика B -> 4 -> 3!),
	-- но при этом мы заранее открываем винтовки для удобства покупки мышкой!
	local activeCatKey = nil
	local keyboardPickCategory = true
	local currentItems = {}
	local hoveredItem  = nil

	BuyFrame.Paint = function(pnl, w, h)
		draw.RoundedBox(10, 0, 0, w, h, Color(13, 15, 19, 242))
		surface.SetDrawColor(255, 176, 0, 145)
		surface.DrawOutlinedRect(0, 0, w, h, 2)

		draw.SimpleText("МЕНЮ ЗАКУПКИ COUNTER-STRIKE: SOURCE", "CSS_HUD_Medium", 20, 22, Color(255, 176, 0), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local cash = ply:GetNWInt("CSS_Money", 800)
		draw.SimpleText("БАЛАНС: $" .. string.Comma(cash), "CSS_HUD_Medium", w - 20, 22, Color(95, 240, 105), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

		surface.SetDrawColor(255, 176, 0, 65)
		surface.DrawLine(16, 44, w - 16, 44)
	end

	local leftW = math.floor(236 * s)
	local midW  = math.floor(350 * s)
	local topOffset = 54
	local colH = fh - topOffset - 16

	-- Левая колонка: Категории 1..8 + Автозакуп + Выход
	local leftCol = vgui.Create("DPanel", BuyFrame)
	leftCol:SetPos(16, topOffset)
	leftCol:SetSize(leftW, colH)
	leftCol.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(20, 23, 28, 195))
	end

	-- Центральная колонка: Список предметов выбранной категории с силуэтами csd
	local midCol = vgui.Create("DScrollPanel", BuyFrame)
	midCol:SetPos(28 + leftW, topOffset)
	midCol:SetSize(midW, colH)
	midCol.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(20, 23, 28, 195))
	end

	-- Правая колонка: Центрированное 3D-превью модели + ТТХ CS:S
	local rightX = 40 + leftW + midW
	local rightW = fw - rightX - 16
	local rightCol = vgui.Create("DPanel", BuyFrame)
	rightCol:SetPos(rightX, topOffset)
	rightCol:SetSize(rightW, colH)
	rightCol.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, Color(20, 23, 28, 195))
		if not hoveredItem then return end

		-- Водяной знак силуэта оружия CS:S на фоне витрины
		if hoveredItem.iconLetter then
			draw.SimpleText(hoveredItem.iconLetter, "CSS_Icons_Big", w * 0.5, math.floor(155 * s), Color(255, 176, 0, 38), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		draw.SimpleText(hoveredItem.name or hoveredItem.short, "CSS_HUD_Medium", 16, 20, Color(255, 198, 75), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		draw.SimpleText("Цена: $" .. string.Comma(hoveredItem.price or 0), "CSS_HUD_Medium", 16, 44, Color(100, 240, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

		if hoveredItem.damage then
			local bx, bw = 16, w - 32
			local rowGap = math.floor(38 * s)
			local baseY = h - rowGap * 4 - math.floor(26 * s)
			local totalDmg = (hoveredItem.damage or 30) * (hoveredItem.pellets or 1)
			DrawStatBar(bx, baseY,              bw, 10, "Урон",             totalDmg / 140, tostring(totalDmg))
			DrawStatBar(bx, baseY + rowGap,     bw, 10, "Скорострельность", (hoveredItem.rpm or 400) / 900, (hoveredItem.rpm or 0) .. " выстр/мин")
			DrawStatBar(bx, baseY + rowGap * 2, bw, 10, "Бронепробитие",    hoveredItem.armorRatio or 0.5, math.floor((hoveredItem.armorRatio or 0.5) * 100) .. "%")
			DrawStatBar(bx, baseY + rowGap * 3, bw, 10, "Мобильность",      (hoveredItem.moveSpeed or 240) / 260, (hoveredItem.moveSpeed or 240) .. " u/s")
			draw.SimpleText("Килл: $" .. tostring(hoveredItem.killAward or 300) .. "  |  ПКМ: Прицел", "CSS_HUD_Small", 16, h - 14, Color(195, 195, 195), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText("Тактическое снаряжение CS:S", "CSS_HUD_Small", 16, h - 42, Color(210, 210, 210), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText("Горячие клавиши: B -> цифра категории -> цифра предмета", "CSS_HUD_Small", 16, h - 18, Color(255, 176, 0, 175), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	local mdlPanel = vgui.Create("DModelPanel", rightCol)
	mdlPanel:SetPos(8, 60)
	mdlPanel:SetSize(rightW - 16, math.floor(225 * s))
	mdlPanel:SetFOV(36)
	mdlPanel.MeshCenter = vector_origin

	-- Вращаем оружие строго вокруг его геометрического центра меша (у мировых w_ моделей CS:S корень костей смещён к ногам игрока!)
	mdlPanel.LayoutEntity = function(pnl, ent)
		if not IsValid(ent) then return end
		local ang = Angle(0, (RealTime() * 42) % 360, 0)
		local c = pnl.MeshCenter or vector_origin
		local worldOffset = LocalToWorld(c, angle_zero, vector_origin, ang)
		ent:SetAngles(ang)
		ent:SetPos(-worldOffset)
	end

	local function SetPreviewItem(item)
		hoveredItem = item
		local mdlPath = CSS_CFG and CSS_CFG.ResolveItemModel and CSS_CFG.ResolveItemModel(item) or (item and item.model)
		if mdlPath and CSS_CFG.IsModelAvailable(mdlPath) then
			mdlPanel:SetVisible(true)
			mdlPanel:SetModel(mdlPath)
			local ent = mdlPanel:GetEntity()
			if IsValid(ent) then
				local mins, maxs = ent:GetModelBounds()
				if not mins or not maxs then
					mins, maxs = ent:GetRenderBounds()
				end
				local center = (mins + maxs) * 0.5
				local span   = math.max(11, (maxs - mins):Length())
				mdlPanel.MeshCenter = center
				mdlPanel:SetLookAt(vector_origin)
				mdlPanel:SetCamPos(Vector(span * 0.92, span * 0.62, span * 0.26))
			end
		else
			mdlPanel:SetVisible(false)
		end
	end

	local function BuyAndClose(item)
		if not item then return end
		if not item.allowedForTeam then
			surface.PlaySound("buttons/button10.wav")
			return
		end
		net.Start("CSS_BuyItem")
			net.WriteString(item.key)
		net.SendToServer()
		surface.PlaySound("buttons/button14.wav")
		if IsValid(BuyFrame) then
			BuyFrame:Remove()
			BuyFrame = nil
		end
	end

	local function SelectCategory(catKey, fromKeyboard)
		if catKey == "primammo" then
			net.Start("CSS_BuyAmmo")
				net.WriteUInt(CSS_SLOT_PRIMARY, 4)
			net.SendToServer()
			surface.PlaySound("items/ammopickup.wav")
			return
		elseif catKey == "secammo" then
			net.Start("CSS_BuyAmmo")
				net.WriteUInt(CSS_SLOT_SECONDARY, 4)
			net.SendToServer()
			surface.PlaySound("items/ammopickup.wav")
			return
		end

		activeCatKey = catKey
		if fromKeyboard then
			keyboardPickCategory = false
		end

		midCol:Clear()
		local rawItems = CSS_CFG.GetItemsForCategory(catKey, ply:Team())

		local idx = 1
		currentItems = {}
		for _, item in ipairs(rawItems) do
			if item.allowedForTeam then
				item.shortcutNum = idx
				table.insert(currentItems, item)
				idx = idx + 1
			end
		end

		if #currentItems > 0 then
			SetPreviewItem(currentItems[1])
		end

		local rowH = math.floor(46 * s)
		for i, item in ipairs(currentItems) do
			local btn = midCol:Add("DButton")
			btn:Dock(TOP)
			btn:DockMargin(8, 6, 8, 0)
			btn:SetTall(rowH)
			btn:SetText("")

			btn.OnCursorEntered = function()
				SetPreviewItem(item)
			end
			btn.DoClick = function()
				BuyAndClose(item)
			end
			btn.Paint = function(pnl, w, h)
				local canAfford = ply:GetNWInt("CSS_Money", 0) >= (item.price or 0)
				local bg = pnl:IsHovered() and Color(58, 46, 22, 238) or Color(29, 33, 41, 225)
				draw.RoundedBox(6, 0, 0, w, h, bg)
				if pnl:IsHovered() then
					surface.SetDrawColor(255, 176, 0, 190)
					surface.DrawOutlinedRect(0, 0, w, h, 1)
				end

				local textCol = canAfford and Color(255, 215, 125) or Color(175, 95, 95)
				draw.SimpleText(i .. ". " .. item.short, "CSS_HUD_Small", 12, h * 0.5, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

				if item.iconLetter then
					draw.SimpleText(item.iconLetter, "CSS_Icons_Row", w - math.floor(96 * s), h * 0.62, Color(255, 180, 40, canAfford and 185 or 85), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end

				draw.SimpleText("$" .. string.Comma(item.price or 0), "CSS_HUD_Small", w - 12, h * 0.5, canAfford and Color(95, 240, 105) or Color(225, 80, 75), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
		end
	end

	local catBtnH = math.floor(36 * s)
	for _, cat in ipairs(CSS_CFG.BuyCategories) do
		local cbtn = vgui.Create("DButton", leftCol)
		cbtn:Dock(TOP)
		cbtn:DockMargin(8, 5, 8, 0)
		cbtn:SetTall(catBtnH)
		cbtn:SetText("")
		cbtn.DoClick = function()
			surface.PlaySound("UI/buttonclick.wav")
			keyboardPickCategory = false
			SelectCategory(cat.key, false)
		end
		cbtn.Paint = function(pnl, w, h)
			local isSel = (activeCatKey == cat.key)
			local bg = isSel and Color(78, 56, 18, 242) or (pnl:IsHovered() and Color(46, 42, 34, 232) or Color(28, 32, 38, 222))
			draw.RoundedBox(6, 0, 0, w, h, bg)
			if isSel then
				surface.SetDrawColor(255, 176, 0, 210)
				surface.DrawOutlinedRect(0, 0, w, h, 1)
			end
			draw.SimpleText(cat.name, "CSS_HUD_Small", 12, h * 0.5, Color(255, 198, 88), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	-- Нижние кнопки: Автозакуп F3, Повтор F4 и Закрыть [0]
	local subBtnH = math.floor(33 * s)
	local closeBtn = vgui.Create("DButton", leftCol)
	closeBtn:Dock(BOTTOM)
	closeBtn:DockMargin(8, 5, 8, 8)
	closeBtn:SetTall(subBtnH)
	closeBtn:SetText("")
	closeBtn.DoClick = function()
		BuyFrame:Remove()
		BuyFrame = nil
	end
	closeBtn.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, pnl:IsHovered() and Color(95, 35, 35, 235) or Color(45, 28, 28, 225))
		draw.SimpleText("0. Выход [ESC / B]", "CSS_HUD_Small", w * 0.5, h * 0.5, Color(255, 185, 185), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local rebuyBtn = vgui.Create("DButton", leftCol)
	rebuyBtn:Dock(BOTTOM)
	rebuyBtn:DockMargin(8, 4, 8, 0)
	rebuyBtn:SetTall(subBtnH)
	rebuyBtn:SetText("")
	rebuyBtn.DoClick = function()
		net.Start("CSS_ReBuy")
		net.SendToServer()
		BuyFrame:Remove()
		BuyFrame = nil
	end
	rebuyBtn.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, pnl:IsHovered() and Color(45, 65, 92, 235) or Color(28, 38, 54, 225))
		draw.SimpleText("Повтор закупки [F4]", "CSS_HUD_Small", w * 0.5, h * 0.5, Color(165, 218, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	local autoBtn = vgui.Create("DButton", leftCol)
	autoBtn:Dock(BOTTOM)
	autoBtn:DockMargin(8, 4, 8, 0)
	autoBtn:SetTall(subBtnH)
	autoBtn:SetText("")
	autoBtn.DoClick = function()
		net.Start("CSS_AutoBuy")
		net.SendToServer()
		BuyFrame:Remove()
		BuyFrame = nil
	end
	autoBtn.Paint = function(pnl, w, h)
		draw.RoundedBox(6, 0, 0, w, h, pnl:IsHovered() and Color(35, 82, 46, 235) or Color(24, 50, 30, 225))
		draw.SimpleText("Автозакуп [F3]", "CSS_HUD_Small", w * 0.5, h * 0.5, Color(145, 245, 158), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- Сразу показываем вкладку «4. Винтовки» с 3D-моделью АК/М4 при открытии, сохраняя при этом комбинации B -> 4 -> 3!
	SelectCategory("rifles", false)
	keyboardPickCategory = true

	BuyFrame.OnKeyCodePressed = function(pnl, code)
		if code == KEY_0 or code == KEY_ESCAPE then
			pnl:Remove()
			BuyFrame = nil
			return
		end

		local num = nil
		if code >= KEY_1 and code <= KEY_9 then
			num = (code - KEY_1) + 1
		elseif code >= KEY_PAD_1 and code <= KEY_PAD_9 then
			num = (code - KEY_PAD_1) + 1
		end

		if not num then return end

		if keyboardPickCategory then
			local cat = CSS_CFG.BuyCategories[num]
			if cat then
				surface.PlaySound("UI/buttonclick.wav")
				SelectCategory(cat.key, true)
				if cat.key == "primammo" or cat.key == "secammo" then
					pnl:Remove()
					BuyFrame = nil
				end
			end
		else
			local chosen = currentItems[num]
			if chosen then
				BuyAndClose(chosen)
			end
		end
	end
end
