ZD = ZD or {}
ZD.UI = ZD.UI or {}

local TIER_COLORS = {
    [1] = Color(92, 214, 138),   -- Tier 1: Emerald
    [2] = Color(95, 178, 255),   -- Tier 2: Tactical Blue
    [3] = Color(255, 196, 75),   -- Tier 3: Gold / Elite
}

local activeChestFrame = nil

local function DrawBoxBorder(x, y, w, h, col)
    surface.SetDrawColor(col)
    surface.DrawOutlinedRect(x, y, w, h, 2)
end

function ZD.UI.OpenChestWindow(chestEnt, items)
    if IsValid(activeChestFrame) then
        activeChestFrame:Remove()
    end
    if not IsValid(chestEnt) then return end

    local scrW, scrH = ScrW(), ScrH()
    local w = math.Clamp(math.floor(scrW * 0.48), 460, 680)
    local h = math.Clamp(math.floor(scrH * 0.56), 340, 500)

    local frame = vgui.Create("DFrame")
    frame:SetSize(w, h)
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:MakePopup()
    activeChestFrame = frame

    frame.Think = function(s)
        local ply = LocalPlayer()
        if not IsValid(chestEnt) or not IsValid(ply) or not ply:Alive() or ply:GetPos():DistToSqr(chestEnt:GetPos()) > (175 * 175) then
            s:Remove()
        end
    end

    frame.Paint = function(s, fw, fh)
        surface.SetDrawColor(14, 17, 21, 246)
        surface.DrawRect(0, 0, fw, fh)
        DrawBoxBorder(0, 0, fw, fh, Color(78, 92, 108, 255))

        surface.SetDrawColor(22, 28, 36, 255)
        surface.DrawRect(2, 2, fw - 4, 44)
        draw.SimpleText("СУНДУК СНАБЖЕНИЯ", "ZD_UI_Title", 16, 24, Color(235, 242, 250), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local closeBtn = vgui.Create("DButton", frame)
    closeBtn:SetSize(40, 32)
    closeBtn:SetPos(w - 48, 8)
    closeBtn:SetText("")
    closeBtn.Paint = function(s, bw, bh)
        surface.SetDrawColor(s:IsHovered() and Color(185, 50, 50) or Color(36, 42, 50))
        surface.DrawRect(0, 0, bw, bh)
        DrawBoxBorder(0, 0, bw, bh, Color(110, 120, 135))
        draw.SimpleText("X", "ZD_UI_Body", bw / 2, bh / 2, Color(245, 245, 245), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function()
        surface.PlaySound("buttons/button15.wav")
        frame:Remove()
    end

    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:SetPos(12, 56)
    scroll:SetSize(w - 24, h - 116)

    local function RebuildItems()
        scroll:Clear()
        if #items == 0 then
            local emptyPnl = vgui.Create("DPanel", scroll)
            emptyPnl:Dock(TOP)
            emptyPnl:SetTall(90)
            emptyPnl.Paint = function(s, pw, ph)
                draw.SimpleText("Сундук пуст — идёт перезарядка...", "ZD_UI_Body", pw / 2, ph / 2, Color(160, 172, 185), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            return
        end

        for idx, it in ipairs(items) do
            local card = vgui.Create("DButton", scroll)
            card:Dock(TOP)
            card:DockMargin(0, 0, 0, 8)
            card:SetTall(68)
            card:SetText("")

            local tCol = TIER_COLORS[it.tier or 1] or TIER_COLORS[1]
            card.Paint = function(s, cw, ch)
                local hov = s:IsHovered()
                surface.SetDrawColor(hov and Color(32, 42, 52, 250) or Color(22, 27, 34, 240))
                surface.DrawRect(0, 0, cw, ch)
                surface.SetDrawColor(tCol)
                surface.DrawRect(0, 0, 5, ch)
                DrawBoxBorder(0, 0, cw, ch, hov and tCol or Color(55, 65, 78))

                draw.SimpleText(it.name or it.class, "ZD_UI_Body", 78, 22, Color(240, 245, 250), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                local tierLabel = (it.tier == 3 and "Редкий / Тир 3") or (it.tier == 2 and "Военный / Тир 2") or "Обычный / Тир 1"
                draw.SimpleText(tierLabel .. "  •  " .. tostring(it.class), "ZD_UI_Small", 78, 46, tCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

                local btnW, btnH = 118, 34
                local bx, by = cw - btnW - 14, (ch - btnH) / 2
                surface.SetDrawColor(hov and tCol or Color(38, 48, 60))
                surface.DrawRect(bx, by, btnW, btnH)
                draw.SimpleText("ВЗЯТЬ", "ZD_UI_Body", bx + btnW / 2, by + btnH / 2,
                    hov and Color(12, 16, 20) or Color(230, 238, 245), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            if it.icon and it.icon ~= "" then
                local img = vgui.Create("DImage", card)
                img:SetPos(14, 8)
                img:SetSize(52, 52)
                img:SetImage(it.icon)
                img:SetMouseInputEnabled(false)
            else
                local mdl = vgui.Create("SpawnIcon", card)
                mdl:SetPos(12, 6)
                mdl:SetSize(56, 56)
                mdl:SetModel(it.model or "models/weapons/w_smg1.mdl")
                mdl:SetMouseInputEnabled(false)
                mdl:SetTooltip(false)
            end

            card.DoClick = function()
                if not IsValid(chestEnt) then return end
                surface.PlaySound("items/gunpickup2.wav")
                net.Start("ZD_TakeChestItem")
                    net.WriteEntity(chestEnt)
                    net.WriteUInt(idx, 5)
                    net.WriteBool(false)
                net.SendToServer()
            end
        end
    end

    RebuildItems()

    local takeAllBtn = vgui.Create("DButton", frame)
    takeAllBtn:SetPos(12, h - 50)
    takeAllBtn:SetSize(w - 24, 38)
    takeAllBtn:SetText("")
    takeAllBtn.Paint = function(s, bw, bh)
        local hov = s:IsHovered()
        surface.SetDrawColor(hov and Color(86, 214, 132) or Color(42, 128, 76))
        surface.DrawRect(0, 0, bw, bh)
        DrawBoxBorder(0, 0, bw, bh, Color(120, 245, 165))
        draw.SimpleText("ЗАБРАТЬ ВСЁ  [ ПРОБЕЛ ]", "ZD_UI_Body", bw / 2, bh / 2,
            hov and Color(10, 15, 12) or Color(245, 255, 248), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    takeAllBtn.DoClick = function()
        if not IsValid(chestEnt) then return end
        surface.PlaySound("items/gunpickup2.wav")
        net.Start("ZD_TakeChestItem")
            net.WriteEntity(chestEnt)
            net.WriteUInt(0, 5)
            net.WriteBool(true)
        net.SendToServer()
        frame:Remove()
    end

    frame.OnKeyCodePressed = function(s, code)
        if code == KEY_SPACE then
            takeAllBtn:DoClick()
        elseif code == KEY_E or code == KEY_ESCAPE then
            s:Remove()
        end
    end

    frame.UpdateChestItems = function(_, newItems)
        items = newItems or {}
        if #items == 0 then
            frame:Remove()
            return
        end
        RebuildItems()
    end
end

net.Receive("ZD_OpenChestUI", function()
    local chest = net.ReadEntity()
    local count = net.ReadUInt(5)
    local items = {}
    for i = 1, count do
        items[i] = {
            class = net.ReadString(),
            name  = net.ReadString(),
            model = net.ReadString(),
            icon  = net.ReadString(),
            tier  = net.ReadUInt(3),
        }
    end

    if IsValid(activeChestFrame) and activeChestFrame.UpdateChestItems then
        if count == 0 then
            activeChestFrame:Remove()
        else
            activeChestFrame:UpdateChestItems(items)
        end
        return
    end

    if count > 0 then
        ZD.UI.OpenChestWindow(chest, items)
    end
end)

-- Reusable Searchable Weapon / Item Browser Modal for Toolguns (Touch & PC friendly!)
function ZD.UI.OpenCatalogPicker(titleText, onPicked)
    local scrW, scrH = ScrW(), ScrH()
    local w = math.Clamp(math.floor(scrW * 0.56), 480, 740)
    local h = math.Clamp(math.floor(scrH * 0.68), 380, 620)

    local win = vgui.Create("DFrame")
    win:SetSize(w, h)
    win:Center()
    win:SetTitle(titleText or "Выбор оружия / предмета")
    win:MakePopup()

    local search = vgui.Create("DTextEntry", win)
    search:Dock(TOP)
    search:DockMargin(8, 6, 8, 6)
    search:SetTall(30)
    search:SetPlaceholderText("Поиск по названию, категории или классу (например: shotgun, ak, smg, morphine)...")
    search:SetUpdateOnType(true)

    local scroll = vgui.Create("DScrollPanel", win)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 0, 8, 8)

    local allEntries = ZD.Catalog.GetAllSpawnables()

    local function Populate(filterStr)
        scroll:Clear()
        local q = string.lower(string.Trim(filterStr or ""))

        for _, entry in ipairs(allEntries) do
            local hay = string.lower((entry.name or "") .. " " .. (entry.class or "") .. " " .. (entry.category or ""))
            if q == "" or string.find(hay, q, 1, true) then
                local row = vgui.Create("DButton", scroll)
                row:Dock(TOP)
                row:DockMargin(0, 0, 0, 4)
                row:SetTall(44)
                row:SetText("")
                local tCol = TIER_COLORS[entry.tier or 1] or TIER_COLORS[1]

                row.Paint = function(s, rw, rh)
                    surface.SetDrawColor(s:IsHovered() and Color(42, 54, 68) or Color(26, 31, 38))
                    surface.DrawRect(0, 0, rw, rh)
                    surface.SetDrawColor(tCol)
                    surface.DrawRect(0, 0, 4, rh)
                    draw.SimpleText(entry.name or entry.class, "ZD_UI_Body", 14, 14, Color(240, 245, 250), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    draw.SimpleText((entry.category or "SWEP") .. "  [" .. entry.class .. "]", "ZD_UI_Small", 14, 32, Color(155, 175, 195), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end

                row.DoClick = function()
                    surface.PlaySound("buttons/button14.wav")
                    if onPicked then onPicked(entry) end
                    win:Remove()
                end
            end
        end
    end

    search.OnValueChange = function(_, val)
        Populate(val)
    end

    Populate("")
end

function ZD.UI.BuildPersistenceControls(cpanel)
    cpanel:Help("─── Сохранение расставленных точек и сундуков на этой карте ───")

    local function SendPersist(act)
        net.Start("ZD_PersistenceAction")
            net.WriteString(act)
        net.SendToServer()
    end

    local bSave = cpanel:Button("💾 Сохранить все точки и сундуки на карту")
    bSave.DoClick = function() SendPersist("save") end

    local bLoad = cpanel:Button("📂 Загрузить сохранённые точки карты")
    bLoad.DoClick = function() SendPersist("load") end

    local bRespawn = cpanel:Button("⚡ Мгновенно перезарядить всё оружие и сундуки")
    bRespawn.DoClick = function() SendPersist("respawn_all") end

    local bClear = cpanel:Button("🗑 Удалить все спавнеры и сундуки с карты")
    bClear.DoClick = function() SendPersist("clear") end

    cpanel:CheckBox("Авто-загрузка точек при запуске карты", "zd_autoload_map")
end
