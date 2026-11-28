ZNS = ZNS or {}
ZNS.UI = ZNS.UI or {}
ZNS.Templates = ZNS.Templates or {
    FilePath     = "zombie_npc_spawner/templates.json",
    Clipboard    = nil,
    AutoApplyNew = true,
    Saved        = {},
}

language.Add("Undone_ZNSSpawner", "Спавнер НПС убран")
language.Add("Undone_ZNSControlBoard", "Пульт управления НПС убран")

-- ============================================================================
-- Single-File Persistent Spawner Templates & Clipboard Manager
-- Saved in garrysmod/data/zombie_npc_spawner/templates.json
-- ============================================================================
function ZNS.Templates.CloneCfg(cfg)
    if not istable(cfg) then return nil end
    return {
        enabled        = (cfg.enabled == nil) and true or tobool(cfg.enabled),
        npcSpec        = tostring(cfg.npcSpec or "zombies_mix"),
        spawnInterval  = tonumber(cfg.spawnInterval) or 6,
        activeDuration = tonumber(cfg.activeDuration) or 0,
        waveCooldown   = tonumber(cfg.waveCooldown) or 25,
        startDelay     = math.floor(tonumber(cfg.startDelay) or 2),
        batchCount     = math.floor(tonumber(cfg.batchCount) or 1),
        maxAlive       = math.floor(tonumber(cfg.maxAlive) or 6),
        spawnRadius    = math.floor(tonumber(cfg.spawnRadius) or 65),
        padVisible     = (cfg.padVisible == nil) and true or tobool(cfg.padVisible),
    }
end

function ZNS.Templates.LoadFromDisk()
    file.CreateDir("zombie_npc_spawner")
    if not file.Exists(ZNS.Templates.FilePath, "DATA") then return end
    local raw = file.Read(ZNS.Templates.FilePath, "DATA")
    local parsed = util.JSONToTable(raw or "")
    if not istable(parsed) then return end

    ZNS.Templates.Saved = istable(parsed.saved) and parsed.saved or {}
    if istable(parsed.clipboard) then
        ZNS.Templates.Clipboard = ZNS.Templates.CloneCfg(parsed.clipboard)
    end
    if parsed.autoApplyNew ~= nil then
        ZNS.Templates.AutoApplyNew = tobool(parsed.autoApplyNew)
    end
end

function ZNS.Templates.SaveToDisk()
    file.CreateDir("zombie_npc_spawner")
    local payload = {
        saved        = ZNS.Templates.Saved or {},
        clipboard    = ZNS.Templates.Clipboard,
        autoApplyNew = ZNS.Templates.AutoApplyNew,
    }
    file.Write(ZNS.Templates.FilePath, util.TableToJSON(payload, true))
end

function ZNS.Templates.SyncToToolConVars(cfg)
    if not istable(cfg) then return end
    RunConsoleCommand("zns_npc_spawner_npc_spec",        tostring(cfg.npcSpec or "zombies_mix"))
    RunConsoleCommand("zns_npc_spawner_spawn_interval",  tostring(cfg.spawnInterval or 6))
    RunConsoleCommand("zns_npc_spawner_active_duration", tostring(cfg.activeDuration or 0))
    RunConsoleCommand("zns_npc_spawner_wave_cooldown",   tostring(cfg.waveCooldown or 25))
    RunConsoleCommand("zns_npc_spawner_start_delay",     tostring(cfg.startDelay or 2))
    RunConsoleCommand("zns_npc_spawner_batch_count",     tostring(cfg.batchCount or 1))
    RunConsoleCommand("zns_npc_spawner_max_alive",       tostring(cfg.maxAlive or 6))
    RunConsoleCommand("zns_npc_spawner_spawn_radius",    tostring(cfg.spawnRadius or 65))
    RunConsoleCommand("zns_npc_spawner_pad_visible",     cfg.padVisible and "1" or "0")
    RunConsoleCommand("zns_npc_spawner_start_enabled",   cfg.enabled and "1" or "0")
end

function ZNS.Templates.SyncServerAutoTemplate()
    net.Start("ZNS_BroadcastSpawnerConfig")
        net.WriteString("set_auto_template")
        net.WriteTable(ZNS.Templates.Clipboard or {})
        net.WriteBool(ZNS.Templates.AutoApplyNew and ZNS.Templates.Clipboard ~= nil)
    net.SendToServer()
end

function ZNS.Templates.CopyConfig(cfg, silent)
    local clean = ZNS.Templates.CloneCfg(cfg)
    if not clean then return end
    ZNS.Templates.Clipboard = clean
    ZNS.Templates.SaveToDisk()
    ZNS.Templates.SyncToToolConVars(clean)
    ZNS.Templates.SyncServerAutoTemplate()
    if not silent then
        notification.AddLegacy("[NPC Spawner] Настройки скопированы (" .. ZNS.GetPresetDisplayName(clean.npcSpec) .. ")!", 0, 3.5)
        surface.PlaySound("buttons/button14.wav")
    end
end

function ZNS.Templates.SaveNamed(name, cfg)
    name = string.Trim(tostring(name or ""))
    local clean = ZNS.Templates.CloneCfg(cfg)
    if not clean then return end
    if name == "" then
        name = string.format("%s (%dс)", ZNS.GetPresetDisplayName(clean.npcSpec), math.Round(clean.spawnInterval))
    end
    ZNS.Templates.Saved[name] = clean
    ZNS.Templates.Clipboard = clean
    ZNS.Templates.SaveToDisk()
    ZNS.Templates.SyncToToolConVars(clean)
    ZNS.Templates.SyncServerAutoTemplate()
    notification.AddLegacy("[NPC Spawner] Шаблон сохранён: " .. name, 0, 3.5)
end

function ZNS.Templates.DeleteNamed(name)
    if not name or name == "" then return end
    ZNS.Templates.Saved[name] = nil
    ZNS.Templates.SaveToDisk()
end

function ZNS.Templates.BroadcastAll(cfg)
    local clean = ZNS.Templates.CloneCfg(cfg)
    if not clean then return end
    net.Start("ZNS_BroadcastSpawnerConfig")
        net.WriteString("all")
        net.WriteTable(clean)
    net.SendToServer()
end

function ZNS.Templates.BroadcastSelected(cfg, entList)
    local clean = ZNS.Templates.CloneCfg(cfg)
    if not clean or not istable(entList) or #entList == 0 then return end
    local count = math.min(#entList, 128)
    net.Start("ZNS_BroadcastSpawnerConfig")
        net.WriteString("selected")
        net.WriteTable(clean)
        net.WriteUInt(count, 8)
        for i = 1, count do
            net.WriteEntity(entList[i])
        end
    net.SendToServer()
end

ZNS.Templates.LoadFromDisk()

net.Receive("ZNS_CopySpawnerToClient", function()
    local cfg = net.ReadTable()
    if istable(cfg) then
        ZNS.Templates.CopyConfig(cfg, false)
    end
end)

-- ============================================================================
-- Touch-Safe UI Helpers
-- ============================================================================
function ZNS.UI.SafeSlider(parent, label, minVal, maxVal, decimals, initVal, onChange)
    local s = vgui.Create("DNumSlider", parent)
    s:Dock(TOP)
    s:DockMargin(8, 3, 8, 2)
    s:SetTall(30)
    s:SetText(label)
    s:SetMin(minVal)
    s:SetMax(maxVal)
    s:SetDecimals(decimals or 0)
    s:SetValue(initVal)
    if IsValid(s.Scratch) then
        s.Scratch:SetVisible(false)
        s.Scratch:SetMouseInputEnabled(false)
    end
    if IsValid(s.Label) then
        s.Label:SetDark(false)
        s.Label:SetTextColor(Color(228, 236, 245))
        s.Label:SetMouseInputEnabled(false)
    end
    if onChange then
        s.OnValueChanged = function(_, val) onChange(val) end
    end
    return s
end

function ZNS.UI.CreateToggleSwitch(parent, titleOn, titleOff, getStateFn, onToggleFn)
    local btn = vgui.Create("DButton", parent)
    btn:Dock(TOP)
    btn:DockMargin(8, 5, 8, 3)
    btn:SetTall(40)
    btn:SetText("")
    btn.Paint = function(self, w, h)
        local on = getStateFn()
        local bg = on and Color(26, 86, 52, 245) or Color(76, 32, 36, 245)
        local brd = on and Color(88, 238, 138) or Color(245, 92, 92)
        draw.RoundedBox(6, 0, 0, w, h, bg)
        surface.SetDrawColor(brd)
        surface.DrawOutlinedRect(0, 0, w, h, 2)

        local pillW, pillH = 62, 24
        local px, py = w - pillW - 10, (h - pillH) * 0.5
        draw.RoundedBox(12, px, py, pillW, pillH, Color(14, 18, 24, 230))
        draw.RoundedBox(10, on and (px + pillW - 26) or (px + 4), py + 3, 22, 18, brd)

        draw.SimpleText(on and titleOn or titleOff, "ZNS_UI_Small", 12, h * 0.5, Color(242, 248, 252), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    btn.DoClick = function()
        surface.PlaySound("buttons/button14.wav")
        onToggleFn()
    end
    return btn
end

-- ============================================================================
-- Selective Multi-Spawner Broadcast Checklist Window
-- ============================================================================
function ZNS.UI.OpenSpawnerChecklist(cfgToPush, sourceEnt)
    if IsValid(ZNS.UI.ChecklistFrame) then ZNS.UI.ChecklistFrame:Remove() end

    local allSpawners = {}
    local ply = LocalPlayer()
    local plyPos = IsValid(ply) and ply:GetPos() or vector_origin

    for _, e in ipairs(ents.FindByClass("ent_zns_spawner")) do
        if IsValid(e) then
            local distM = math.Round(math.sqrt(plyPos:DistToSqr(e:GetPos())) * 0.01905, 1)
            allSpawners[#allSpawners + 1] = { ent = e, distM = distM, checked = true }
        end
    end
    table.sort(allSpawners, function(a, b) return a.distM < b.distM end)

    local sw, sh = ScrW(), ScrH()
    local fw, fh = math.min(560, sw - 28), math.min(460, sh - 28)

    local frame = vgui.Create("DFrame")
    frame:SetSize(fw, fh)
    frame:Center()
    frame:SetTitle("Выберите спавнеры, на которые разослать настройки")
    frame:MakePopup()
    frame.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(16, 20, 28, 250))
        surface.SetDrawColor(90, 195, 255, 225)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
    end
    ZNS.UI.ChecklistFrame = frame

    local topBar = vgui.Create("DPanel", frame)
    topBar:Dock(TOP)
    topBar:DockMargin(8, 6, 8, 4)
    topBar:SetTall(32)
    topBar.Paint = nil

    local bAll = vgui.Create("DButton", topBar)
    bAll:Dock(LEFT)
    bAll:DockMargin(0, 0, 6, 0)
    bAll:SetWide(150)
    bAll:SetText("☑ Отметить все")
    bAll:SetFont("ZNS_UI_Small")
    bAll:SetTextColor(color_white)
    bAll.Paint = function(_, w, h) draw.RoundedBox(5, 0, 0, w, h, Color(38, 84, 118)) end
    bAll.DoClick = function() for _, it in ipairs(allSpawners) do it.checked = true end end

    local bNone = vgui.Create("DButton", topBar)
    bNone:Dock(LEFT)
    bNone:SetWide(150)
    bNone:SetText("☐ Снять отметки")
    bNone:SetFont("ZNS_UI_Small")
    bNone:SetTextColor(color_white)
    bNone.Paint = function(_, w, h) draw.RoundedBox(5, 0, 0, w, h, Color(64, 52, 68)) end
    bNone.DoClick = function() for _, it in ipairs(allSpawners) do it.checked = false end end

    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 4, 8, 50)

    for idx, item in ipairs(allSpawners) do
        local row = scroll:Add("DButton")
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, 4)
        row:SetTall(36)
        row:SetText("")
        local isCurrent = (item.ent == sourceEnt)
        row.Paint = function(self, w, h)
            local c = item.checked and Color(26, 68, 52, 240) or Color(28, 32, 40, 235)
            draw.RoundedBox(5, 0, 0, w, h, c)
            surface.SetDrawColor(item.checked and Color(88, 232, 145) or Color(85, 95, 110))
            surface.DrawOutlinedRect(0, 0, w, h, 1)

            local mark = item.checked and "[✔]" or "[  ]"
            local curTag = isCurrent and "  (этот спавнер)" or ""
            local specTxt = IsValid(item.ent) and ZNS.GetPresetDisplayName(item.ent:GetNPCSpec()) or "удалён"
            local ivTxt   = IsValid(item.ent) and string.format("%.0fс", item.ent:GetSpawnInterval()) or "-"
            local label = string.format("%s  #%d  •  %.1f м  •  %s (каждые %s)%s", mark, idx, item.distM, specTxt, ivTxt, curTag)
            draw.SimpleText(label, "ZNS_UI_Small", 10, h * 0.5, Color(235, 244, 250), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        row.DoClick = function()
            surface.PlaySound("buttons/button15.wav")
            item.checked = not item.checked
        end
    end

    local sendBtn = vgui.Create("DButton", frame)
    sendBtn:SetPos(10, fh - 42)
    sendBtn:SetSize(fw - 20, 34)
    sendBtn:SetText("📡 РАЗОСЛАТЬ НАСТРОЙКИ ВЫБРАННЫМ СПАВНЕРАМ")
    sendBtn:SetFont("ZNS_UI_Body")
    sendBtn:SetTextColor(color_white)
    sendBtn.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, self:IsHovered() and Color(38, 145, 195) or Color(28, 115, 165))
    end
    sendBtn.DoClick = function()
        local targets = {}
        for _, it in ipairs(allSpawners) do
            if it.checked and IsValid(it.ent) then
                targets[#targets + 1] = it.ent
            end
        end
        if #targets == 0 then
            notification.AddLegacy("[NPC Spawner] Не выбрано ни одного спавнера!", 1, 3)
            return
        end
        ZNS.Templates.BroadcastSelected(cfgToPush, targets)
        surface.PlaySound("buttons/button14.wav")
        frame:Close()
    end
end

-- ============================================================================
-- NPC Preset + Installed NPC Catalog Picker
-- ============================================================================
function ZNS.UI.OpenNPCPicker(onSelect)
    if IsValid(ZNS.UI.PickerFrame) then ZNS.UI.PickerFrame:Remove() end

    local sw, sh = ScrW(), ScrH()
    local fw, fh = math.min(680, sw - 32), math.min(520, sh - 32)

    local frame = vgui.Create("DFrame")
    frame:SetSize(fw, fh)
    frame:Center()
    frame:SetTitle("Выбор НПС для спавнера (пресеты + все установленные аддоны)")
    frame:MakePopup()
    ZNS.UI.PickerFrame = frame

    local search = vgui.Create("DTextEntry", frame)
    search:Dock(TOP)
    search:DockMargin(8, 6, 8, 6)
    search:SetTall(32)
    search:SetPlaceholderText("Поиск НПС по названию или классу (например: zombie, combine, vj_)...")

    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:Dock(FILL)
    scroll:DockMargin(8, 0, 8, 8)

    local function Populate(filterStr)
        scroll:Clear()
        local q = string.lower(string.Trim(filterStr or ""))

        local items = {}
        for _, p in ipairs(ZNS.Presets) do
            items[#items + 1] = { id = p.id, title = "⭐ " .. p.name, cat = "Готовые наборы" }
        end

        local npcMap = list.Get("NPC") or {}
        local customItems = {}
        for key, info in pairs(npcMap) do
            local name = tostring(info.Name or key)
            local cat  = tostring(info.Category or "Установленные НПС")
            customItems[#customItems + 1] = {
                id = key,
                title = string.format("[%s]  %s  (%s)", cat, name, key),
                cat = cat
            }
        end
        table.sort(customItems, function(a, b) return a.title < b.title end)
        for _, ci in ipairs(customItems) do items[#items + 1] = ci end

        for _, it in ipairs(items) do
            if q == "" or string.find(string.lower(it.title), q, 1, true) or string.find(string.lower(it.id), q, 1, true) then
                local b = scroll:Add("DButton")
                b:Dock(TOP)
                b:DockMargin(0, 0, 0, 4)
                b:SetTall(36)
                b:SetText("")
                b.Paint = function(self, w, h)
                    draw.RoundedBox(5, 0, 0, w, h, self:IsHovered() and Color(42, 62, 82, 245) or Color(24, 30, 38, 240))
                    surface.SetDrawColor(70, 110, 145, 180)
                    surface.DrawOutlinedRect(0, 0, w, h, 1)
                    draw.SimpleText(it.title, "ZNS_UI_Body", 12, h * 0.5, Color(235, 244, 250), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end
                b.DoClick = function()
                    surface.PlaySound("buttons/button14.wav")
                    if onSelect then onSelect(it.id, it.title) end
                    frame:Close()
                end
            end
        end
    end

    search.OnChange = function(s) Populate(s:GetValue()) end
    Populate("")
end

-- ============================================================================
-- Per-Spawner In-Game Configuration Window ([Присесть + E] on any spawner!)
-- Includes 1-Click Copy, Paste, Broadcast to All/Selected & Single-File Templates!
-- ============================================================================
function ZNS.UI.OpenSpawnerEditor(ent)
    if not IsValid(ent) then return end
    if IsValid(ZNS.UI.SpawnerFrame) then ZNS.UI.SpawnerFrame:Remove() end

    local sw, sh = ScrW(), ScrH()
    local fw, fh = math.min(650, sw - 20), math.min(580, sh - 20)

    local cfg = {
        enabled        = ent:GetSpawnerEnabled(),
        npcSpec        = ent:GetNPCSpec() ~= "" and ent:GetNPCSpec() or "zombies_mix",
        spawnInterval  = math.Round(ent:GetSpawnInterval(), 1),
        activeDuration = math.Round(ent:GetActiveDuration(), 0),
        waveCooldown   = math.Round(ent:GetWaveCooldown(), 0),
        startDelay     = ent:GetStartDelay(),
        batchCount     = ent:GetBatchCount(),
        maxAlive       = ent:GetMaxAlive(),
        spawnRadius    = ent:GetSpawnRadius(),
        padVisible     = ent:GetPadVisible(),
    }

    local frame = vgui.Create("DFrame")
    frame:SetSize(fw, fh)
    frame:Center()
    frame:SetTitle("Настройка спавнера НПС  •  Копирование, Шаблоны и Рассылка")
    frame:MakePopup()
    frame.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(16, 20, 26, 248))
        surface.SetDrawColor(165, 95, 245, 220)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
    end
    ZNS.UI.SpawnerFrame = frame

    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:Dock(FILL)
    scroll:DockMargin(4, 4, 4, 52)

    -- Forward references to UI widgets so Paste / Load Template updates every slider live!
    local npcBtn, npcEntry
    local slInterval, slDuration, slCooldown, slDelay, slBatch, slMaxAlive, slRadius

    local function RefreshControlsFromCfg(newCfg)
        if not istable(newCfg) then return end
        local c = ZNS.Templates.CloneCfg(newCfg)
        for k, v in pairs(c) do cfg[k] = v end

        if IsValid(npcEntry) then npcEntry:SetValue(cfg.npcSpec) end
        if IsValid(npcBtn) then npcBtn:SetText("👾 Выбрать кого спавнить: " .. ZNS.GetPresetDisplayName(cfg.npcSpec)) end
        if IsValid(slInterval) then slInterval:SetValue(cfg.spawnInterval) end
        if IsValid(slDuration) then slDuration:SetValue(cfg.activeDuration) end
        if IsValid(slCooldown) then slCooldown:SetValue(cfg.waveCooldown) end
        if IsValid(slDelay)    then slDelay:SetValue(cfg.startDelay) end
        if IsValid(slBatch)    then slBatch:SetValue(cfg.batchCount) end
        if IsValid(slMaxAlive) then slMaxAlive:SetValue(cfg.maxAlive) end
        if IsValid(slRadius)   then slRadius:SetValue(cfg.spawnRadius) end
    end

    -- ─── TOP QUICK BAR: COPY / PASTE / BROADCAST TO OTHER SPAWNERS ───
    local quickBox = vgui.Create("DPanel", scroll)
    quickBox:Dock(TOP)
    quickBox:DockMargin(8, 4, 8, 6)
    quickBox:SetTall(84)
    quickBox.Paint = function(_, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(24, 30, 42, 240))
        surface.SetDrawColor(95, 175, 245, 190)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local qRow1 = vgui.Create("DPanel", quickBox)
    qRow1:Dock(TOP)
    qRow1:DockMargin(6, 6, 6, 4)
    qRow1:SetTall(34)
    qRow1.Paint = nil

    local halfW = math.floor((fw - 50) * 0.5)

    local btnCopy = vgui.Create("DButton", qRow1)
    btnCopy:Dock(LEFT)
    btnCopy:DockMargin(0, 0, 6, 0)
    btnCopy:SetWide(halfW)
    btnCopy:SetText("📋 Скопировать эти настройки")
    btnCopy:SetFont("ZNS_UI_Small")
    btnCopy:SetTextColor(color_white)
    btnCopy.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, s:IsHovered() and Color(52, 108, 168) or Color(38, 84, 134)) end
    btnCopy.DoClick = function()
        ZNS.Templates.CopyConfig(cfg, false)
    end

    local btnPaste = vgui.Create("DButton", qRow1)
    btnPaste:Dock(FILL)
    btnPaste:SetText("📥 Вставить скопированные сюда")
    btnPaste:SetFont("ZNS_UI_Small")
    btnPaste:SetTextColor(color_white)
    btnPaste.Paint = function(s, w, h)
        local has = ZNS.Templates.Clipboard ~= nil
        draw.RoundedBox(5, 0, 0, w, h, has and (s:IsHovered() and Color(46, 134, 96) or Color(34, 104, 74)) or Color(50, 54, 62))
    end
    btnPaste.DoClick = function()
        if not ZNS.Templates.Clipboard then
            notification.AddLegacy("[NPC Spawner] Буфер пока пуст — сначала нажмите «Скопировать»!", 1, 3)
            return
        end
        RefreshControlsFromCfg(ZNS.Templates.Clipboard)
        if IsValid(ent) then
            net.Start("ZNS_ApplySpawnerConfig")
                net.WriteEntity(ent)
                net.WriteTable(cfg)
            net.SendToServer()
        end
        surface.PlaySound("buttons/button14.wav")
    end

    local qRow2 = vgui.Create("DPanel", quickBox)
    qRow2:Dock(TOP)
    qRow2:DockMargin(6, 0, 6, 6)
    qRow2:SetTall(34)
    qRow2.Paint = nil

    local btnPushAll = vgui.Create("DButton", qRow2)
    btnPushAll:Dock(LEFT)
    btnPushAll:DockMargin(0, 0, 6, 0)
    btnPushAll:SetWide(halfW)
    btnPushAll:SetText("📡 РАЗОСЛАТЬ НА ВСЕ СПАВНЕРЫ")
    btnPushAll:SetFont("ZNS_UI_Small")
    btnPushAll:SetTextColor(color_white)
    btnPushAll.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, s:IsHovered() and Color(165, 82, 225) or Color(128, 58, 185)) end
    btnPushAll.DoClick = function()
        ZNS.Templates.CopyConfig(cfg, true)
        ZNS.Templates.BroadcastAll(cfg)
        surface.PlaySound("buttons/button14.wav")
    end

    local btnPushSel = vgui.Create("DButton", qRow2)
    btnPushSel:Dock(FILL)
    btnPushSel:SetText("🎯 Выбрать спавнеры для рассылки...")
    btnPushSel:SetFont("ZNS_UI_Small")
    btnPushSel:SetTextColor(color_white)
    btnPushSel.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, s:IsHovered() and Color(48, 125, 165) or Color(36, 98, 132)) end
    btnPushSel.DoClick = function()
        ZNS.UI.OpenSpawnerChecklist(cfg, ent)
    end

    -- ─── NAMED TEMPLATES BAR (ALL SAVED IN ONE FILE: templates.json) ───
    local tplBox = vgui.Create("DPanel", scroll)
    tplBox:Dock(TOP)
    tplBox:DockMargin(8, 0, 8, 6)
    tplBox:SetTall(76)
    tplBox.Paint = function(_, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(26, 24, 38, 240))
        surface.SetDrawColor(215, 165, 75, 185)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local tRow1 = vgui.Create("DPanel", tplBox)
    tRow1:Dock(TOP)
    tRow1:DockMargin(6, 6, 6, 4)
    tRow1:SetTall(28)
    tRow1.Paint = nil

    local tplNameEntry = vgui.Create("DTextEntry", tRow1)
    tplNameEntry:Dock(FILL)
    tplNameEntry:DockMargin(0, 0, 6, 0)
    tplNameEntry:SetPlaceholderText("Имя шаблона (например: Зомби 5с / Боссы / Волна 60с)...")

    local tplCombo
    local function RebuildTemplateCombo(selectName)
        if not IsValid(tplCombo) then return end
        tplCombo:Clear()
        local names = {}
        for k, _ in pairs(ZNS.Templates.Saved or {}) do names[#names + 1] = k end
        table.sort(names)
        if #names == 0 then
            tplCombo:SetValue("Сохранённые шаблоны (пока нет)...")
            return
        end
        for i, nm in ipairs(names) do
            tplCombo:AddChoice(nm, nm, (selectName and nm == selectName) or (not selectName and i == 1))
        end
    end

    local btnSaveTpl = vgui.Create("DButton", tRow1)
    btnSaveTpl:Dock(RIGHT)
    btnSaveTpl:SetWide(190)
    btnSaveTpl:SetText("💾 Сохранить в шаблоны")
    btnSaveTpl:SetFont("ZNS_UI_Small")
    btnSaveTpl:SetTextColor(color_white)
    btnSaveTpl.Paint = function(s, w, h) draw.RoundedBox(5, 0, 0, w, h, s:IsHovered() and Color(195, 138, 42) or Color(162, 112, 32)) end
    btnSaveTpl.DoClick = function()
        local nm = string.Trim(tplNameEntry:GetValue() or "")
        if nm == "" then
            nm = string.format("%s (%dс)", ZNS.GetPresetDisplayName(cfg.npcSpec), math.Round(cfg.spawnInterval))
            tplNameEntry:SetValue(nm)
        end
        ZNS.Templates.SaveNamed(nm, cfg)
        RebuildTemplateCombo(nm)
        surface.PlaySound("buttons/button14.wav")
    end

    local tRow2 = vgui.Create("DPanel", tplBox)
    tRow2:Dock(TOP)
    tRow2:DockMargin(6, 0, 6, 6)
    tRow2:SetTall(28)
    tRow2.Paint = nil

    tplCombo = vgui.Create("DComboBox", tRow2)
    tplCombo:Dock(FILL)
    tplCombo:DockMargin(0, 0, 6, 0)
    tplCombo:SetSortItems(false)
    RebuildTemplateCombo()

    local btnDelTpl = vgui.Create("DButton", tRow2)
    btnDelTpl:Dock(RIGHT)
    btnDelTpl:SetWide(36)
    btnDelTpl:SetText("🗑")
    btnDelTpl:SetFont("ZNS_UI_Small")
    btnDelTpl:SetTextColor(color_white)
    btnDelTpl.Paint = function(_, w, h) draw.RoundedBox(5, 0, 0, w, h, Color(125, 42, 46)) end
    btnDelTpl.DoClick = function()
        local _, sel = tplCombo:GetSelected()
        sel = sel or tplCombo:GetValue()
        if ZNS.Templates.Saved[sel] then
            ZNS.Templates.DeleteNamed(sel)
            RebuildTemplateCombo()
            surface.PlaySound("buttons/button15.wav")
        end
    end

    local btnAllTpl = vgui.Create("DButton", tRow2)
    btnAllTpl:Dock(RIGHT)
    btnAllTpl:DockMargin(0, 0, 4, 0)
    btnAllTpl:SetWide(128)
    btnAllTpl:SetText("📡 Шаблон всем")
    btnAllTpl:SetFont("ZNS_UI_Small")
    btnAllTpl:SetTextColor(color_white)
    btnAllTpl.Paint = function(_, w, h) draw.RoundedBox(5, 0, 0, w, h, Color(118, 56, 168)) end
    btnAllTpl.DoClick = function()
        local _, sel = tplCombo:GetSelected()
        sel = sel or tplCombo:GetValue()
        local tcfg = ZNS.Templates.Saved[sel]
        if not tcfg then
            notification.AddLegacy("[NPC Spawner] Сначала сохраните или выберите шаблон!", 1, 3)
            return
        end
        RefreshControlsFromCfg(tcfg)
        ZNS.Templates.BroadcastAll(tcfg)
        surface.PlaySound("buttons/button14.wav")
    end

    local btnLoadTpl = vgui.Create("DButton", tRow2)
    btnLoadTpl:Dock(RIGHT)
    btnLoadTpl:DockMargin(0, 0, 4, 0)
    btnLoadTpl:SetWide(108)
    btnLoadTpl:SetText("📂 Загрузить")
    btnLoadTpl:SetFont("ZNS_UI_Small")
    btnLoadTpl:SetTextColor(color_white)
    btnLoadTpl.Paint = function(_, w, h) draw.RoundedBox(5, 0, 0, w, h, Color(38, 108, 78)) end
    btnLoadTpl.DoClick = function()
        local _, sel = tplCombo:GetSelected()
        sel = sel or tplCombo:GetValue()
        local tcfg = ZNS.Templates.Saved[sel]
        if not tcfg then
            notification.AddLegacy("[NPC Spawner] Сначала сохраните или выберите шаблон!", 1, 3)
            return
        end
        tplNameEntry:SetValue(sel)
        RefreshControlsFromCfg(tcfg)
        ZNS.Templates.CopyConfig(tcfg, true)
        if IsValid(ent) then
            net.Start("ZNS_ApplySpawnerConfig")
                net.WriteEntity(ent)
                net.WriteTable(cfg)
            net.SendToServer()
        end
        surface.PlaySound("buttons/button14.wav")
    end

    -- Auto-apply toggle for newly spawned Entities
    ZNS.UI.CreateToggleSwitch(scroll,
        "⚡ Новые спавнеры из меню Entities сразу берут скопированный шаблон: ВКЛ",
        "⚡ Новые спавнеры из меню Entities берут стандартные настройки: ВЫКЛ",
        function() return ZNS.Templates.AutoApplyNew end,
        function()
            ZNS.Templates.AutoApplyNew = not ZNS.Templates.AutoApplyNew
            ZNS.Templates.SaveToDisk()
            ZNS.Templates.SyncServerAutoTemplate()
        end)

    -- ─── SPAWNER SETTINGS ───
    ZNS.UI.CreateToggleSwitch(scroll,
        "🟢 ЭТОТ СПАВНЕР: ВКЛЮЧЁН (работает)",
        "🔴 ЭТОТ СПАВНЕР: ВЫКЛЮЧЕН (пауза)",
        function() return cfg.enabled end,
        function() cfg.enabled = not cfg.enabled end)

    npcBtn = vgui.Create("DButton", scroll)
    npcBtn:Dock(TOP)
    npcBtn:DockMargin(8, 5, 8, 4)
    npcBtn:SetTall(36)
    npcBtn:SetText("👾 Выбрать кого спавнить: " .. ZNS.GetPresetDisplayName(cfg.npcSpec))
    npcBtn:SetFont("ZNS_UI_Body")
    npcBtn:SetTextColor(Color(245, 248, 255))
    npcBtn.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, self:IsHovered() and Color(68, 48, 108) or Color(48, 34, 78))
        surface.SetDrawColor(175, 110, 255)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    npcEntry = vgui.Create("DTextEntry", scroll)
    npcEntry:Dock(TOP)
    npcEntry:DockMargin(8, 0, 8, 4)
    npcEntry:SetTall(26)
    npcEntry:SetValue(cfg.npcSpec)
    npcEntry.OnChange = function(s)
        cfg.npcSpec = s:GetValue()
        npcBtn:SetText("👾 Выбрать кого спавнить: " .. ZNS.GetPresetDisplayName(cfg.npcSpec))
    end

    npcBtn.DoClick = function()
        ZNS.UI.OpenNPCPicker(function(pickedId)
            cfg.npcSpec = pickedId
            npcEntry:SetValue(pickedId)
            npcBtn:SetText("👾 Выбрать кого спавнить: " .. ZNS.GetPresetDisplayName(pickedId))
        end)
    end

    slInterval = ZNS.UI.SafeSlider(scroll, "Через сколько сек. спавнить НПС (интервал):", 1, 120, 0, cfg.spawnInterval, function(v) cfg.spawnInterval = v end)
    slDuration = ZNS.UI.SafeSlider(scroll, "Сколько сек. длится спавн / волна (0 = бесконечно):", 0, 300, 0, cfg.activeDuration, function(v) cfg.activeDuration = v end)
    slCooldown = ZNS.UI.SafeSlider(scroll, "Пауза до следующей волны, сек (0 = выкл после волны):", 0, 180, 0, cfg.waveCooldown, function(v) cfg.waveCooldown = v end)
    slDelay    = ZNS.UI.SafeSlider(scroll, "Задержка перед первым спавном (сек):", 0, 60, 0, cfg.startDelay, function(v) cfg.startDelay = math.floor(v) end)
    slBatch    = ZNS.UI.SafeSlider(scroll, "Сколько НПС за один спавн:", 1, 6, 0, cfg.batchCount, function(v) cfg.batchCount = math.floor(v) end)
    slMaxAlive = ZNS.UI.SafeSlider(scroll, "Макс. живых НПС одновременно от этой точки:", 1, 30, 0, cfg.maxAlive, function(v) cfg.maxAlive = math.floor(v) end)
    slRadius   = ZNS.UI.SafeSlider(scroll, "Радиус разброса вокруг точки:", 20, 250, 0, cfg.spawnRadius, function(v) cfg.spawnRadius = math.floor(v) end)

    ZNS.UI.CreateToggleSwitch(scroll,
        "Площадка спавнера: ВИДИМАЯ",
        "Площадка спавнера: СКРЫТАЯ В БОЮ (видна только с Физганом/Тулганом)",
        function() return cfg.padVisible end,
        function() cfg.padVisible = not cfg.padVisible end)

    local saveBtn = vgui.Create("DButton", frame)
    saveBtn:SetPos(10, fh - 44)
    saveBtn:SetSize(fw - 20, 36)
    saveBtn:SetText("✅ СОХРАНИТЬ К ЭТОМУ СПАВНЕРУ (И ЗАПОМНИТЬ В БУФЕР)")
    saveBtn:SetFont("ZNS_UI_Body")
    saveBtn:SetTextColor(Color(255, 255, 255))
    saveBtn.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, self:IsHovered() and Color(46, 155, 88) or Color(34, 125, 68))
    end
    saveBtn.DoClick = function()
        ZNS.Templates.CopyConfig(cfg, true)
        if IsValid(ent) then
            net.Start("ZNS_ApplySpawnerConfig")
                net.WriteEntity(ent)
                net.WriteTable(cfg)
            net.SendToServer()
        end
        surface.PlaySound("buttons/button14.wav")
        frame:Close()
    end
end

-- ============================================================================
-- Master Control Board Window (Waves + "Always Know Where I Am" + Toggle ADS!)
-- ============================================================================
function ZNS.UI.OpenMasterControlWindow()
    if IsValid(ZNS.UI.MasterFrame) then ZNS.UI.MasterFrame:Remove() end

    local sw, sh = ScrW(), ScrH()
    local fw, fh = math.min(640, sw - 24), math.min(540, sh - 24)

    local frame = vgui.Create("DFrame")
    frame:SetSize(fw, fh)
    frame:Center()
    frame:SetTitle("Пульт Управления: Спавнеры НПС  •  Охота / Патхинг  •  Прицел")
    frame:MakePopup()
    frame.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(15, 19, 25, 248))
        surface.SetDrawColor(86, 224, 142, 230)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
    end
    ZNS.UI.MasterFrame = frame

    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:Dock(FILL)
    scroll:DockMargin(6, 6, 6, 8)

    local function SendAct(act, extraFn)
        net.Start("ZNS_GlobalAction")
            net.WriteString(act)
            if extraFn then extraFn() end
        net.SendToServer()
    end

    -- 1. MASTER SPAWNERS TOGGLE
    ZNS.UI.CreateToggleSwitch(scroll,
        "🟢 ВСЕ СПАВНЕРЫ НПС: ВКЛЮЧЕНЫ",
        "🔴 ВСЕ СПАВНЕРЫ НПС: НА ПАУЗЕ (ВЫКЛ)",
        function() local c = GetConVar("zns_spawners_master") return (not c) or c:GetBool() end,
        function() SendAct("toggle_master") end)

    local row = vgui.Create("DPanel", scroll)
    row:Dock(TOP)
    row:DockMargin(8, 2, 8, 8)
    row:SetTall(36)
    row.Paint = nil

    local function AddHalfBtn(txt, col, fn)
        local b = vgui.Create("DButton", row)
        b:Dock(LEFT)
        b:DockMargin(0, 0, 6, 0)
        b:SetWide(math.floor((fw - 44) / 3))
        b:SetText(txt)
        b:SetFont("ZNS_UI_Small")
        b:SetTextColor(color_white)
        b.Paint = function(_, w, h) draw.RoundedBox(5, 0, 0, w, h, col) end
        b.DoClick = function() surface.PlaySound("buttons/button14.wav") fn() end
    end
    AddHalfBtn("▶ Включить все точки", Color(34, 112, 66), function() SendAct("enable_all_pads") end)
    AddHalfBtn("⏸ Выключить все точки", Color(115, 78, 32), function() SendAct("disable_all_pads") end)
    AddHalfBtn("💀 Удалить живых НПС", Color(135, 42, 46), function() SendAct("kill_npcs") end)

    -- Broadcast copied template straight from Master Control Board too!
    local bBroadcastClip = vgui.Create("DButton", scroll)
    bBroadcastClip:Dock(TOP)
    bBroadcastClip:DockMargin(8, 0, 8, 6)
    bBroadcastClip:SetTall(34)
    bBroadcastClip:SetText("📡 Разослать последний скопированный шаблон на ВСЕ спавнеры карты")
    bBroadcastClip:SetFont("ZNS_UI_Small")
    bBroadcastClip:SetTextColor(color_white)
    bBroadcastClip.Paint = function(s, w, h)
        local has = ZNS.Templates.Clipboard ~= nil
        draw.RoundedBox(5, 0, 0, w, h, has and (s:IsHovered() and Color(145, 72, 205) or Color(112, 52, 165)) or Color(48, 52, 60))
    end
    bBroadcastClip.DoClick = function()
        if not ZNS.Templates.Clipboard then
            notification.AddLegacy("[NPC Spawner] Сначала настройте один спавнер (Присесть + E)!", 1, 3)
            return
        end
        ZNS.Templates.BroadcastAll(ZNS.Templates.Clipboard)
        surface.PlaySound("buttons/button14.wav")
    end

    -- 2. "ALWAYS KNOW WHERE I AM" + SMART PATHING TOGGLE
    ZNS.UI.CreateToggleSwitch(scroll,
        "🎯 ОХОТА НПС («Всегда знают, где я нахожусь»): ВКЛ",
        "💤 ОХОТА НПС («Всегда знают, где я»): ВЫКЛ (обычное зрение)",
        function() local c = GetConVar("zns_always_know_player") return c and c:GetBool() end,
        function() SendAct("toggle_hunt") end)

    local pathCombo = vgui.Create("DComboBox", scroll)
    pathCombo:Dock(TOP)
    pathCombo:DockMargin(8, 2, 8, 4)
    pathCombo:SetTall(32)
    pathCombo:SetSortItems(false)
    local curMode = GetConVar("zns_pathing_mode") and GetConVar("zns_pathing_mode"):GetInt() or 2
    pathCombo:AddChoice("Патхинг: Умный обход стен (Navmesh + лучи + анти-застревание)", 2, curMode == 2)
    pathCombo:AddChoice("Патхинг: Прямая память позиции игрока", 1, curMode == 1)
    pathCombo:AddChoice("Патхинг: Стандартный HL2 (только когда увидят)", 0, curMode == 0)
    pathCombo.OnSelect = function(_, _, _, data)
        if data ~= nil then
            SendAct("set_path_mode", function() net.WriteUInt(tonumber(data) or 2, 2) end)
        end
    end

    ZNS.UI.CreateToggleSwitch(scroll,
        "🚪 Зомби ломают бункерные двери / окна на пути: ВКЛ",
        "🚪 Зомби ломают бункерные двери / окна: ВЫКЛ",
        function() local c = GetConVar("zns_npc_break_forts") return (not c) or c:GetBool() end,
        function()
            local c = GetConVar("zns_npc_break_forts")
            local nxt = not (c and c:GetBool())
            SendAct("set_break_forts", function() net.WriteBool(nxt) end)
        end)

    ZNS.UI.SafeSlider(scroll, "Общий лимит живых НПС на карте (защита FPS):", 3, 80, 0,
        GetConVar("zns_global_max_npcs") and GetConVar("zns_global_max_npcs"):GetInt() or 25,
        function(v)
            SendAct("set_global_max", function() net.WriteUInt(math.Clamp(math.floor(v), 1, 120), 8) end)
        end)

    -- 3. TOGGLE AIM / ADS SWITCH
    ZNS.UI.CreateToggleSwitch(scroll,
        "🔭 ПРИЦЕЛ ПО НАЖАТИЮ (Вкл / Выкл, не нужно зажимать): ВКЛ",
        "🔭 ПРИЦЕЛ ПО УДЕРЖАНИЮ (нужно зажимать кнопку): СТАНДАРТ",
        function() local c = GetConVar("zns_toggle_ads") return c and c:GetBool() end,
        function() RunConsoleCommand("zns_ads_toggle_mode") end)

    ZNS.UI.CreateToggleSwitch(scroll,
        "Сбрасывать прицел при перезарядке [R] и беге: ВКЛ",
        "Сбрасывать прицел при перезарядке и беге: ВЫКЛ",
        function() local c = GetConVar("zns_toggle_ads_cancel_reload") return c and c:GetBool() end,
        function()
            local c = GetConVar("zns_toggle_ads_cancel_reload")
            RunConsoleCommand("zns_toggle_ads_cancel_reload", (c and c:GetBool()) and "0" or "1")
        end)

    ZNS.UI.CreateToggleSwitch(scroll,
        "Доп. зум-прицел на стандартный пистолет / револьвер HL2: ВКЛ",
        "Доп. зум-прицел на стандартный пистолет / револьвер HL2: ВЫКЛ",
        function() local c = GetConVar("zns_toggle_ads_hl2_zoom") return c and c:GetBool() end,
        function()
            local c = GetConVar("zns_toggle_ads_hl2_zoom")
            RunConsoleCommand("zns_toggle_ads_hl2_zoom", (c and c:GetBool()) and "0" or "1")
        end)

    -- 4. Save / Load Map Spawners
    local saveRow = vgui.Create("DPanel", scroll)
    saveRow:Dock(TOP)
    saveRow:DockMargin(8, 8, 8, 6)
    saveRow:SetTall(34)
    saveRow.Paint = nil

    local bSave = vgui.Create("DButton", saveRow)
    bSave:Dock(LEFT)
    bSave:DockMargin(0, 0, 6, 0)
    bSave:SetWide(math.floor((fw - 38) / 2))
    bSave:SetText("💾 Сохранить спавнеры для этой карты")
    bSave:SetFont("ZNS_UI_Small")
    bSave:SetTextColor(color_white)
    bSave.Paint = function(_, w, h) draw.RoundedBox(5, 0, 0, w, h, Color(38, 88, 128)) end
    bSave.DoClick = function() surface.PlaySound("buttons/button14.wav") SendAct("save_map") end

    local bLoad = vgui.Create("DButton", saveRow)
    bLoad:Dock(FILL)
    bLoad:SetText("📂 Загрузить сохранённые спавнеры")
    bLoad:SetFont("ZNS_UI_Small")
    bLoad:SetTextColor(color_white)
    bLoad.Paint = function(_, w, h) draw.RoundedBox(5, 0, 0, w, h, Color(48, 72, 98)) end
    bLoad.DoClick = function() surface.PlaySound("buttons/button14.wav") SendAct("load_map") end
end

concommand.Add("zns_menu", function()
    ZNS.UI.OpenMasterControlWindow()
end)

hook.Add("InitPostEntity", "ZNS_SyncSavedClipboardOnJoin", function()
    timer.Simple(2.0, function()
        if ZNS.Templates.Clipboard then
            ZNS.Templates.SyncServerAutoTemplate()
        end
    end)
end)

net.Receive("ZNS_OpenSpawnerConfig", function()
    local ent = net.ReadEntity()
    if IsValid(ent) then
        ZNS.UI.OpenSpawnerEditor(ent)
    end
end)

net.Receive("ZNS_OpenControlBoard", function()
    ZNS.UI.OpenMasterControlWindow()
end)

hook.Add("PopulateToolMenu", "ZNS_PopulateOptionsMenu", function()
    spawnmenu.AddToolMenuOption("Options", "Zombie Defense", "ZNS_SpawnerAndADS", "Спавнер НПС и Прицел", "", "", function(panel)
        panel:ClearControls()
        panel:Help("Управление спавнерами НПС, умной охотой (патхингом) и переключением прицела (Toggle ADS).")

        local openBtn = panel:Button("🎛 Открыть Большой Пульт Управления (удобно для телефона)")
        openBtn.DoClick = function() ZNS.UI.OpenMasterControlWindow() end

        panel:Button("🟢 / 🔴 Вкл / Выкл ВСЕ спавнеры НПС", "zns_spawners_toggle")
        panel:Button("🎯 Вкл / Выкл «НПС всегда знают, где я нахожусь»", "zns_hunt_toggle")
        panel:Button("💀 Удалить всех враждебных НПС с карты", "zns_kill_npcs")

        panel:Help("─── Настройка прицеливания (Toggle ADS) ───")
        panel:CheckBox("Прицел по нажатию (вкл/выкл, а не зажимать ПКМ)", "zns_toggle_ads")
        panel:CheckBox("Сбрасывать прицел при перезарядке и беге", "zns_toggle_ads_cancel_reload")
        panel:CheckBox("Показывать индикатор ПРИЦЕЛ [ВКЛ] внизу экрана", "zns_toggle_ads_indicator")
        panel:CheckBox("Включить зум-прицел на стандартном пистолете/357 HL2", "zns_toggle_ads_hl2_zoom")
    end)
end)

-- Crisp 2D HUD World Prompts for Spawners & Control Boards (100% zero GL4ES parallelogram shear!)
hook.Add("HUDPaint", "ZNS_WorldLabels2D", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    if IsValid(ply:GetNWEntity("ZDF_ControlledTurret")) then return end

    local sw, sh = ScrW(), ScrH()
    local cx, cy = sw * 0.5, sh * 0.5
    local plyPos = ply:GetPos()
    local masterOn = (not GetConVar("zns_spawners_master")) or GetConVar("zns_spawners_master"):GetBool()

    local tr = ply:GetEyeTrace()
    if IsValid(tr.Entity) and tr.Entity.IsZNSControlDesk and plyPos:DistToSqr(tr.Entity:GetPos()) <= (240 * 240) then
        local scr = (tr.Entity:GetPos() + Vector(0, 0, 48)):ToScreen()
        if scr.visible then
            local huntOn = GetConVar("zns_always_know_player") and GetConVar("zns_always_know_player"):GetBool()
            local adsOn  = GetConVar("zns_toggle_ads") and GetConVar("zns_toggle_ads"):GetBool()
            local sub = string.format("Охота НПС: %s  •  Прицел Вкл/Выкл: %s", huntOn and "ВКЛ" or "ВЫКЛ", adsOn and "ВКЛ" or "ВЫКЛ")
            surface.SetFont("ZNS_UI_Body")
            local w = math.max(320, surface.GetTextSize(sub) + 34)
            local x, y = math.floor(scr.x - w * 0.5), math.floor(scr.y - 25)
            surface.SetDrawColor(12, 16, 22, 232)
            surface.DrawRect(x, y, w, 50)
            surface.SetDrawColor(88, 228, 145)
            surface.DrawOutlinedRect(x, y, w, 50, 2)
            draw.SimpleText("[E] ОТКРЫТЬ ПУЛЬТ ВОЛН, ПАТХИНГА И ПРИЦЕЛА", "ZNS_UI_Body", scr.x, y + 15, Color(92, 238, 148), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(sub, "ZNS_UI_Small", scr.x, y + 36, Color(225, 236, 245), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local wep = ply:GetActiveWeapon()
    local editHeld = IsValid(wep) and (wep:GetClass() == "gmod_tool" or wep:GetClass() == "weapon_physgun")

    local bestSpawner, bestScr, bestCD2 = nil, nil, (210 * 210)
    for _, ent in ipairs(ents.FindByClass("ent_zns_spawner")) do
        if IsValid(ent) and (ent:GetPadVisible() or editHeld) then
            local d2 = plyPos:DistToSqr(ent:GetPos())
            if d2 <= (320 * 320) then
                local scr = (ent:GetPos() + Vector(0, 0, 28)):ToScreen()
                if scr.visible and scr.x > 20 and scr.x < sw - 20 and scr.y > 20 and scr.y < sh - 20 then
                    local cd2 = (scr.x - cx) ^ 2 + (scr.y - cy) ^ 2
                    if cd2 < bestCD2 then
                        bestCD2 = cd2
                        bestSpawner = ent
                        bestScr = scr
                    end
                end
            end
        end
    end

    if IsValid(bestSpawner) and bestScr then
        local enabled = bestSpawner:GetSpawnerEnabled() and masterOn
        local phase   = bestSpawner:GetWavePhase()
        local now     = CurTime()
        local npcName = ZNS.GetPresetDisplayName(bestSpawner:GetNPCSpec())

        local accent = (not enabled) and Color(255, 85, 85)
            or (phase == 3 and Color(255, 190, 70))
            or Color(195, 110, 255)

        local statusLine
        if not masterOn then
            statusLine = "ОБЩАЯ ПАУЗА СПАВНЕРОВ  •  [E] Переключить"
        elseif not bestSpawner:GetSpawnerEnabled() then
            statusLine = "ВЫКЛЮЧЕН  •  [E] Включить  •  Присесть+[E] Настроить"
        elseif phase == 1 then
            statusLine = string.format("СТАРТ ЧЕРЕЗ: %.1fс  •  [E] Выкл  •  Присесть+[E] Настроить", math.max(0, bestSpawner:GetPhaseEndTime() - now))
        elseif phase == 3 then
            statusLine = string.format("ПАУЗА ДО ВОЛНЫ: %.1fс  •  Живых: %d/%d  •  [E] Выкл", math.max(0, bestSpawner:GetPhaseEndTime() - now), bestSpawner:GetAliveCount(), bestSpawner:GetMaxAlive())
        else
            local nextIn = math.max(0, bestSpawner:GetNextSpawnAt() - now)
            local dur = bestSpawner:GetActiveDuration()
            local waveTail = (dur > 0 and bestSpawner:GetPhaseEndTime() > now)
                and string.format(" | Волна ещё %.0fс", bestSpawner:GetPhaseEndTime() - now) or " | Бесконечно"
            statusLine = string.format("СЛЕД. НПС: %.1fс%s  •  Живых: %d/%d  •  [E] Выкл / Присед+[E] Меню",
                nextIn, waveTail, bestSpawner:GetAliveCount(), bestSpawner:GetMaxAlive())
        end

        surface.SetFont("ZNS_UI_Small")
        local w1 = surface.GetTextSize(statusLine)
        surface.SetFont("ZNS_UI_Body")
        local w2 = surface.GetTextSize(npcName)
        local w = math.max(280, math.max(w1, w2) + 28)
        local h = 50
        local x, y = math.floor(bestScr.x - w * 0.5), math.floor(bestScr.y - h * 0.5)

        surface.SetDrawColor(12, 16, 22, 228)
        surface.DrawRect(x, y, w, h)
        surface.SetDrawColor(accent)
        surface.DrawOutlinedRect(x, y, w, h, 2)
        draw.SimpleText(npcName, "ZNS_UI_Body", bestScr.x, y + 15, accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(statusLine, "ZNS_UI_Small", bestScr.x, y + 36, Color(230, 238, 246), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end)
