-- ============================================================================
-- ZDF — ИНТЕРФЕЙС МАГАЗИНА ОРУЖИЯ НА КЛАВИШУ [B] (клиент; порт B-меню
-- css_sandbox: центрированное 3D-превью, иконки, B -> цифра -> цифра)
-- + вкладка «ВСЁ ОРУЖИЕ (Sandbox)» со всеми загруженными SWEP (M9K и др.)
-- + ПОИСК по названию/классу в любой вкладке.
-- Деньги — экономика ZDF ($). Серверная часть — sv_zdf_buymenu.lua.
-- ============================================================================
if SERVER then return end

-- Шрифты css_sandbox в другом гейммоде не существуют — создаём свои
surface.CreateFont("ZDF_BM_Small",  { font = "Tahoma", size = math.max(13, math.floor(ScrH() / 62)), weight = 600, antialias = true })
surface.CreateFont("ZDF_BM_Medium", { font = "Tahoma", size = math.max(16, math.floor(ScrH() / 48)), weight = 700, antialias = true })
surface.CreateFont("ZDF_BM_Icon",   { font = "csd",    size = math.max(20, math.floor(ScrH() / 26)), weight = 500 })
surface.CreateFont("ZDF_BM_IconBig",{ font = "csd",    size = math.max(48, math.floor(ScrH() / 9)),  weight = 500 })

local BuyFrame = nil
local searchStr = ""
-- ФОРВАРД-декларация: searchBox.OnChange создаётся РАНЬШЕ, чем объявлена
-- SelectCategory — без неё OnChange ловил «attempt to call global
-- 'SelectCategory' (a nil value)» и меню висло, поиск был мёртв.
local SelectCategory = nil
-- ПРАЙС-ЛИСТ ОТ СЕРВЕРА = единственный источник правды: меню показывает
-- ровно то, что сервер спишет. Локальный расчёт — только резерв.
local priceMap, tierMap = {}, {}
local menuRefresh = nil

local function UIScale() return math.max(0.85, ScrH() / 1080) end

local function Money(p) return p:GetNWInt("ZDF_Cash", 0) end

-- Все загруженные SWEP из аддонов (M9K и т.д.), кроме CSS-каталога и служебных
local function BuildSandboxItems()
    local sbPrice = (GetConVar("zdf_sb_weapon_price") and GetConVar("zdf_sb_weapon_price"):GetInt()) or 600
    local out = {}
    for _, w in ipairs(weapons.GetList()) do
        local cls = w.ClassName
        if cls and w.Spawnable ~= false
            and cls ~= "weapon_base"
            and not string.find(cls, "^gmod_")
            and not string.find(cls, "^weapon_css_")
            and not string.find(cls, "_base$")
            and not (ZDF_HL2_EXCLUDE and ZDF_HL2_EXCLUDE[cls])
            and not (ZDF.BuyBlocked and ZDF.BuyBlocked(cls)) then
            local sw = weapons.GetStored(cls)
            local nm = (sw and sw.PrintName) or w.PrintName or cls
            nm = language.GetPhrase(nm)
            -- Цена С СЕРВЕРА (правда), локальный расчёт — резерв до первого пакета
            local price = priceMap["sb_" .. cls]
            local tier  = tierMap["sb_" .. cls]
            if not price and ZDF.BuyPrice then price, tier = ZDF.BuyPrice(sw, cls) end
            out[#out + 1] = {
                key         = "sb_" .. cls,
                class       = cls,
                short       = nm,
                price       = price or 600,
                tier        = tier,
                model       = sw and (sw.WorldModel or sw.ViewModel) or nil,
                sandboxItem = true,
            }
        end
    end
    table.sort(out, function(a, b)
        if a.price ~= b.price then return a.price < b.price end
        return string.lower(a.short) < string.lower(b.short)
    end)
    return out
end

local function MatchSearch(item)
    if searchStr == "" then return true end
    local q = string.lower(searchStr)
    local a = string.lower(item.short or "")
    local b = string.lower(item.class or item.key or "")
    return string.find(a, q, 1, true) ~= nil or string.find(b, q, 1, true) ~= nil
end

local function DrawStatBar(x, y, w, h, label, frac, valText)
    draw.SimpleText(label, "ZDF_BM_Small", x, y - 3, Color(215, 215, 215), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    draw.SimpleText(valText or "", "ZDF_BM_Small", x + w, y - 3, Color(255, 195, 65), TEXT_ALIGN_RIGHT, TEXT_ALIGN_BOTTOM)
    draw.RoundedBox(4, x, y, w, h, Color(28, 32, 38, 235))
    draw.RoundedBox(4, x + 1, y + 1, math.floor((w - 2) * math.Clamp(frac, 0, 1)), h - 2, Color(240, 165, 25, 230))
end

local function ModelAvailable(mdl)
    return mdl and file.Exists(mdl, "GAME")
end

function ZDF_BuyMenu_Toggle()
    if IsValid(BuyFrame) then
        BuyFrame:Remove()
        BuyFrame = nil
        return
    end

    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    -- Запросить актуальный прайс у сервера: то, что покажет меню = то, что спишут
    net.Start("ZDF_BuyPricesRequest")
    net.SendToServer()

    local s = UIScale()
    local fw = math.min(math.floor(980 * s), ScrW() - 40)
    local fh = math.min(math.floor(600 * s), ScrH() - 40)

    BuyFrame = vgui.Create("DFrame")
    BuyFrame:SetSize(fw, fh)
    BuyFrame:Center()
    BuyFrame:SetTitle("")
    BuyFrame:ShowCloseButton(false)
    BuyFrame:MakePopup()

    local activeCatKey = nil
    local keyboardPickCategory = true
    local currentItems = {}
    local hoveredItem = nil

    BuyFrame.Paint = function(pnl, w, h)
        draw.RoundedBox(10, 0, 0, w, h, Color(13, 15, 19, 242))
        surface.SetDrawColor(86, 224, 142, 200)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
        draw.SimpleText("МАГАЗИН ОРУЖИЯ [B] — КАТАЛОГ CS:S + ВСЁ ОРУЖИЕ SANDBOX", "ZDF_BM_Medium", 20, 22, Color(95, 240, 155), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("БАЛАНС: $" .. string.Comma(Money(ply)), "ZDF_BM_Medium", w - 20, 22, Color(120, 255, 160), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        local traderHere = GetGlobalBool("ZDF_TraderHere", false)
        draw.SimpleText(traderHere and "🛒 ТОРГОВЕЦ НА КАРТЕ — ОРУЖИЕ ДОСТУПНО" or "Торговца нет: оружие у него после волны",
            "ZDF_BM_Small", w * 0.5, 22, traderHere and Color(120, 255, 160) or Color(255, 190, 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        surface.SetDrawColor(86, 224, 142, 70)
        surface.DrawLine(16, 44, w - 16, 44)
    end

    local leftW = math.floor(236 * s)
    local midW  = math.floor(350 * s)
    local topOffset = 54
    local colH = fh - topOffset - 16

    -- Левая колонка: категории
    local leftCol = vgui.Create("DPanel", BuyFrame)
    leftCol:SetPos(16, topOffset)
    leftCol:SetSize(leftW, colH)
    leftCol.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(20, 23, 28, 195))
    end

    -- Центральная колонка: ПОИСК + список предметов
    local midWrap = vgui.Create("DPanel", BuyFrame)
    midWrap:SetPos(28 + leftW, topOffset)
    midWrap:SetSize(midW, colH)
    midWrap.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(20, 23, 28, 195))
    end

    local searchBox = vgui.Create("DTextEntry", midWrap)
    searchBox:Dock(TOP)
    searchBox:DockMargin(8, 8, 8, 6)
    searchBox:SetTall(math.floor(28 * s))
    searchBox:SetPlaceholderText("ПОИСК ОРУЖИЯ (название / класс)...")
    searchBox:SetUpdateOnType(true)
    searchBox.OnChange = function()
        searchStr = searchBox:GetText() or ""
        if SelectCategory and activeCatKey then SelectCategory(activeCatKey, false) end
    end

    local midCol = vgui.Create("DScrollPanel", midWrap)
    midCol:Dock(FILL)

    -- Правая колонка: 3D-превью + ТТХ
    local rightX = 40 + leftW + midW
    local rightW = fw - rightX - 16
    local rightCol = vgui.Create("DPanel", BuyFrame)
    rightCol:SetPos(rightX, topOffset)
    rightCol:SetSize(rightW, colH)
    rightCol.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(20, 23, 28, 195))
        if not hoveredItem then
            draw.SimpleText("Наведи на оружие", "ZDF_BM_Small", w * 0.5, h * 0.45, Color(150, 165, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            return
        end

        if hoveredItem.iconLetter then
            draw.SimpleText(hoveredItem.iconLetter, "ZDF_BM_IconBig", w * 0.5, math.floor(155 * s), Color(86, 224, 142, 40), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        draw.SimpleText(hoveredItem.short or "", "ZDF_BM_Medium", 16, 20, Color(140, 245, 175), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Цена: $" .. string.Comma(hoveredItem.price or 0), "ZDF_BM_Medium", 16, 44, Color(100, 240, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        if hoveredItem.damage then
            local bx, bw = 16, w - 32
            local rowGap = math.floor(38 * s)
            local baseY = h - rowGap * 4 - math.floor(26 * s)
            local totalDmg = (hoveredItem.damage or 30) * (hoveredItem.pellets or 1)
            DrawStatBar(bx, baseY,              bw, 10, "Урон",              totalDmg / 140, tostring(totalDmg))
            DrawStatBar(bx, baseY + rowGap,     bw, 10, "Скорострельность",  (hoveredItem.rpm or 400) / 900, (hoveredItem.rpm or 0) .. " выстр/мин")
            DrawStatBar(bx, baseY + rowGap * 2, bw, 10, "Бронепробитие",     hoveredItem.armorRatio or 0.5, math.floor((hoveredItem.armorRatio or 0.5) * 100) .. "%")
            DrawStatBar(bx, baseY + rowGap * 3, bw, 10, "Мобильность",       (hoveredItem.moveSpeed or 240) / 260, (hoveredItem.moveSpeed or 240) .. " u/s")
            draw.SimpleText("ПКМ: Прицел  •  покупка: клик или цифра предмета", "ZDF_BM_Small", 16, h - 14, Color(195, 195, 195), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        elseif hoveredItem.sandboxItem then
            local tn = ZDF.BuyTierNames and ZDF.BuyTierNames[hoveredItem.tier or ""]
            if tn then
                draw.SimpleText("Категория: " .. tn, "ZDF_BM_Small", 16, h - 42, Color(140, 245, 175), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            draw.SimpleText("Цена по категории оружия • припасы и медицина — дёшево", "ZDF_BM_Small", 16, h - 24, Color(160, 175, 190), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("Снаряжение CS:S", "ZDF_BM_Small", 16, h - 42, Color(210, 210, 210), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText("Горячие клавиши: B -> цифра категории -> цифра предмета", "ZDF_BM_Small", 16, h - 18, Color(95, 240, 155, 175), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local mdlPanel = vgui.Create("DModelPanel", rightCol)
    mdlPanel:SetPos(8, 60)
    mdlPanel:SetSize(rightW - 16, math.floor(225 * s))
    mdlPanel:SetFOV(36)
    mdlPanel.MeshCenter = vector_origin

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
        local mdlPath = item and (item.model or (CSS_CFG and CSS_CFG.ResolveItemModel and CSS_CFG.ResolveItemModel(item)))
        if ModelAvailable(mdlPath) then
            mdlPanel:SetVisible(true)
            mdlPanel:SetModel(mdlPath)
            local ent = mdlPanel:GetEntity()
            if IsValid(ent) then
                local mins, maxs = ent:GetModelBounds()
                if not mins or not maxs then mins, maxs = ent:GetRenderBounds() end
                if mins and maxs then
                    local center = (mins + maxs) * 0.5
                    local span   = math.max(11, (maxs - mins):Length())
                    mdlPanel.MeshCenter = center
                    mdlPanel:SetLookAt(vector_origin)
                    mdlPanel:SetCamPos(Vector(span * 0.92, span * 0.62, span * 0.26))
                end
            end
        else
            mdlPanel:SetVisible(false)
        end
    end

    local function BuyAndClose(item)
        if not item then return end
        net.Start("ZDF_BuyItem")
            net.WriteString(item.key)
        net.SendToServer()
        surface.PlaySound("buttons/button14.wav")
        if IsValid(BuyFrame) then
            BuyFrame:Remove()
            BuyFrame = nil
        end
    end

    SelectCategory = function(catKey, fromKeyboard)
        if catKey == "primammo" then
            net.Start("ZDF_BuyAmmo") net.WriteUInt(0, 3) net.SendToServer()
            surface.PlaySound("items/ammopickup.wav")
            return
        elseif catKey == "secammo" then
            net.Start("ZDF_BuyAmmo") net.WriteUInt(1, 3) net.SendToServer()
            surface.PlaySound("items/ammopickup.wav")
            return
        end

        activeCatKey = catKey
        if fromKeyboard then keyboardPickCategory = false end

        midCol:Clear()
        local rawItems
        if catKey == "sb_all" then
            rawItems = BuildSandboxItems()
            -- без торговца из «всего оружия» видны только припасы
            if not GetGlobalBool("ZDF_TraderHere", false) then
                local filtered = {}
                for _, it in ipairs(rawItems) do
                    if it.tier == "utility" then filtered[#filtered + 1] = it end
                end
                rawItems = filtered
            end
        else
            rawItems = (CSS_CFG and CSS_CFG.GetItemsForCategory) and CSS_CFG.GetItemsForCategory(catKey, ply:Team()) or {}
        end

        -- ОРУЖИЕ БЕЗ ТОРГОВЦА: вкладка заменяется объяснением
        local WEAPON_CATS = { pistols = true, shotguns = true, smgs = true, rifles = true, mg = true }
        if WEAPON_CATS[catKey] and not GetGlobalBool("ZDF_TraderHere", false) then
            local lb = midCol:Add("DButton")
            lb:Dock(TOP) lb:DockMargin(8, 6, 8, 0) lb:SetTall(math.floor(72 * s)) lb:SetText("")
            lb.Paint = function(pnl, w, h)
                draw.RoundedBox(6, 0, 0, w, h, Color(48, 34, 20, 235))
                draw.SimpleText("оружие продаёт ТОРГОВЕЦ", "ZDF_BM_Medium", 12, h * 0.35, Color(255, 200, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText("он приезжает после отражённой волны (65%)", "ZDF_BM_Small", 12, h * 0.68, Color(200, 185, 165), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            currentItems = {}
            SetPreviewItem(nil)
            return
        end

        local idx = 1
        currentItems = {}
        for _, item in ipairs(rawItems) do
            if MatchSearch(item) then
                if priceMap[item.key] then item.price = priceMap[item.key] end
                if tierMap[item.key] then item.tier = tierMap[item.key] end
                item.shortcutNum = idx
                table.insert(currentItems, item)
                idx = idx + 1
            end
        end

        if #currentItems == 0 and searchStr ~= "" then
            local lb = midCol:Add("DButton")
            lb:Dock(TOP) lb:DockMargin(8, 6, 8, 0) lb:SetTall(math.floor(40 * s)) lb:SetText("")
            lb.Paint = function(pnl, w, h)
                draw.SimpleText("Ничего не найдено по «" .. searchStr .. "»", "ZDF_BM_Small", 12, h * 0.5, Color(200, 120, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
        end

        if #currentItems > 0 then SetPreviewItem(currentItems[1]) else SetPreviewItem(nil) end

        local rowH = math.floor(46 * s)
        for i, item in ipairs(currentItems) do
            local btn = midCol:Add("DButton")
            btn:Dock(TOP)
            btn:DockMargin(8, 6, 8, 0)
            btn:SetTall(rowH)
            btn:SetText("")
            btn.OnCursorEntered = function() SetPreviewItem(item) end
            btn.DoClick = function() BuyAndClose(item) end
            btn.Paint = function(pnl, w, h)
                local canAfford = Money(ply) >= (item.price or 0)
                local bg = pnl:IsHovered() and Color(24, 52, 34, 238) or Color(29, 33, 41, 225)
                draw.RoundedBox(6, 0, 0, w, h, bg)
                if pnl:IsHovered() then
                    surface.SetDrawColor(86, 224, 142, 190)
                    surface.DrawOutlinedRect(0, 0, w, h, 1)
                end
                local textCol = canAfford and Color(190, 245, 210) or Color(175, 95, 95)
                draw.SimpleText(i .. ". " .. item.short, "ZDF_BM_Small", 12, h * 0.5, textCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText("$" .. string.Comma(item.price or 0), "ZDF_BM_Small", w - 12, h * 0.5, canAfford and Color(95, 240, 105) or Color(225, 80, 75), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
        end
    end

    -- Категории: 1..8 каталог CS:S + 9. ВСЁ ОРУЖИЕ (SANDBOX)
    local menuCats = {}
    if CSS_CFG and CSS_CFG.BuyCategories then
        for _, c in ipairs(CSS_CFG.BuyCategories) do menuCats[#menuCats + 1] = { key = c.key, name = c.name } end
    end
    menuCats[#menuCats + 1] = { key = "sb_all", name = "9. ВСЁ ОРУЖИЕ (SANDBOX)" }

    local catBtnH = math.floor(34 * s)
    for _, cat in ipairs(menuCats) do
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
            local bg = isSel and Color(22, 62, 38, 242) or (pnl:IsHovered() and Color(34, 52, 42, 232) or Color(28, 32, 38, 222))
            draw.RoundedBox(6, 0, 0, w, h, bg)
            if isSel then
                surface.SetDrawColor(86, 224, 142, 210)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
            end
            draw.SimpleText(cat.name, "ZDF_BM_Small", 12, h * 0.5, cat.key == "sb_all" and Color(140, 245, 175) or Color(235, 240, 225), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    local subBtnH = math.floor(33 * s)
    local closeBtn = vgui.Create("DButton", leftCol)
    closeBtn:Dock(BOTTOM)
    closeBtn:DockMargin(8, 5, 8, 8)
    closeBtn:SetTall(subBtnH)
    closeBtn:SetText("")
    closeBtn.DoClick = function() BuyFrame:Remove() BuyFrame = nil end
    closeBtn.Paint = function(pnl, w, h)
        draw.RoundedBox(6, 0, 0, w, h, pnl:IsHovered() and Color(95, 35, 35, 235) or Color(45, 28, 28, 225))
        draw.SimpleText("0. Выход [ESC / B]", "ZDF_BM_Small", w * 0.5, h * 0.5, Color(255, 185, 185), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    -- Сразу показываем винтовки CS:S (классика B -> 4 -> 3 сохранена)
    SelectCategory("rifles", false)
    keyboardPickCategory = true

    menuRefresh = function()
        if IsValid(BuyFrame) and activeCatKey then SelectCategory(activeCatKey, false) end
    end

    BuyFrame.OnKeyCodePressed = function(pnl, code)
        if code == KEY_0 or code == KEY_ESCAPE then
            pnl:Remove() BuyFrame = nil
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
            local cat = menuCats[num]
            if cat then
                surface.PlaySound("UI/buttonclick.wav")
                SelectCategory(cat.key, true)
                if cat.key == "primammo" or cat.key == "secammo" then
                    pnl:Remove() BuyFrame = nil
                end
            end
        else
            local chosen = currentItems[num]
            if chosen then BuyAndClose(chosen) end
        end
    end
end

net.Receive("ZDF_OpenBuyMenu", function()
    ZDF_BuyMenu_Toggle()
end)

-- Прайс от сервера: обновить карты и перерисовать открытую вкладку
net.Receive("ZDF_BuyPrices", function()
    local n = net.ReadUInt(16)
    for _ = 1, n do
        local k = net.ReadString()
        priceMap[k] = net.ReadUInt(16)
        tierMap[k] = net.ReadString()
    end
    if menuRefresh then menuRefresh() end
end)

-- Точечная правка цены (сервер ответил «недостаточно средств»): меню
-- самоисправляется, даже если локальные файлы клиента старее серверных
net.Receive("ZDF_BuyPriceFix", function()
    local k = net.ReadString()
    priceMap[k] = net.ReadUInt(16)
    tierMap[k] = net.ReadString()
    if menuRefresh then menuRefresh() end
end)
