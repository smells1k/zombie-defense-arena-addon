TOOL.Category       = "Zombie Defense"
TOOL.Name           = "#tool.zd_loot_chest.name"
TOOL.Command        = nil
TOOL.ConfigName     = ""

TOOL.ClientConVar["model"]        = "models/items/ammocrate_smg1.mdl"
TOOL.ClientConVar["loot_mode"]    = "tier1"
TOOL.ClientConVar["item_count"]   = "3"
TOOL.ClientConVar["respawn_time"] = "45"
TOOL.ClientConVar["world_drop"]   = "0"
TOOL.ClientConVar["custom_pool"]  = "weapon_pistol, weapon_smg1, weapon_shotgun, item_healthkit"

if CLIENT then
    language.Add("tool.zd_loot_chest.name", "Сундук Лута")
    language.Add("tool.zd_loot_chest.desc", "Ставит сундуки с оружием, патронами и медициной (с респавном)")
    language.Add("tool.zd_loot_chest.left", "Поставить сундук / Обновить настройки сундука")
    language.Add("tool.zd_loot_chest.right", "Мгновенно наполнить сундук заново")
    language.Add("tool.zd_loot_chest.reload", "Удалить сундук под прицелом")
    language.Add("Undone_ZDLootChest", "Сундук лута убран")
end

function TOOL:LeftClick(trace)
    if not trace.Hit then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    if not ZD.CanManage(ply) then
        ZD.Notify(ply, "Только для администратора!", 1)
        return false
    end

    local mdl = string.Trim(self:GetClientInfo("model"))
    if mdl == "" or not util.IsValidModel(mdl) then
        mdl = "models/items/ammocrate_smg1.mdl"
    end
    local lootMode = string.Trim(self:GetClientInfo("loot_mode"))
    if lootMode == "" then lootMode = "tier1" end
    local itemCount = math.Clamp(math.floor(self:GetClientNumber("item_count", 3)), 1, 6)
    local respTime = math.Clamp(self:GetClientNumber("respawn_time", 45), 3, 180)
    local worldDrop = self:GetClientNumber("world_drop", 0) >= 1
    local customPool = self:GetClientInfo("custom_pool")

    if IsValid(trace.Entity) and trace.Entity.IsZDLootChest then
        trace.Entity:ConfigureChest(mdl, lootMode, itemCount, respTime, worldDrop, customPool)
        ZD.Notify(ply, "Настройки сундука обновлены и лут обновлён!", 0)
        return true
    end

    local ent = ents.Create("ent_zd_loot_chest")
    if not IsValid(ent) then return false end

    ent.InitialChestModel = mdl
    local ang = Angle(0, (ply:EyeAngles().y + 180) % 360, 0)
    ent:SetPos(trace.HitPos)
    ent:SetAngles(ang)
    ent:Spawn()
    ent:Activate()

    local mins = ent:OBBMins()
    ent:SetPos(trace.HitPos - trace.HitNormal * mins.z)
    ent:ConfigureChest(mdl, lootMode, itemCount, respTime, worldDrop, customPool)

    undo.Create("ZDLootChest")
        undo.AddEntity(ent)
        undo.SetPlayer(ply)
    undo.Finish()

    ply:AddCleanup("sents", ent)
    return true
end

function TOOL:RightClick(trace)
    if not trace.Hit or not IsValid(trace.Entity) or not trace.Entity.IsZDLootChest then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    if not ZD.CanManage(ply) then return false end

    trace.Entity:RefillChest()
    trace.Entity:EmitSound("items/suitchargeok1.wav", 68, 102, 0.8)
    ZD.Notify(ply, "Сундук мгновенно перезаряжен!", 0)
    return true
end

function TOOL:Reload(trace)
    if not trace.Hit or not IsValid(trace.Entity) or not trace.Entity.IsZDLootChest then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    if not ZD.CanManage(ply) then return false end

    trace.Entity:Remove()
    return true
end

function TOOL:Think()
    local mdl = self:GetClientInfo("model")
    if mdl == "" or not util.IsValidModel(mdl) then
        mdl = "models/items/ammocrate_smg1.mdl"
    end

    if not IsValid(self.GhostEntity) or self.GhostEntity:GetModel() ~= mdl then
        self:MakeGhostEntity(mdl, vector_origin, angle_zero)
    end
    if not IsValid(self.GhostEntity) then return end

    local ply = self:GetOwner()
    if not IsValid(ply) then return end
    local tr = ply:GetEyeTrace()
    if not tr.Hit or (IsValid(tr.Entity) and tr.Entity.IsZDLootChest) then
        self.GhostEntity:SetNoDraw(true)
        return
    end

    local ang = Angle(0, (ply:EyeAngles().y + 180) % 360, 0)
    local mins = self.GhostEntity:OBBMins()
    self.GhostEntity:SetAngles(ang)
    self.GhostEntity:SetPos(tr.HitPos - tr.HitNormal * mins.z)
    self.GhostEntity:SetNoDraw(false)
end

if CLIENT then
    local MODE_NAMES = {
        tier1  = "Тир 1 — Стартовый",
        tier2  = "Тир 2 — Военный",
        tier3  = "Тир 3 — Элитный",
        med    = "Медицина / Броня",
        ammo   = "Боеприпасы",
        custom = "Свой список",
    }

    function TOOL:DrawToolScreen(width, height)
        surface.SetDrawColor(14, 18, 24, 255)
        surface.DrawRect(0, 0, width, height)
        surface.SetDrawColor(95, 180, 255, 255)
        surface.DrawOutlinedRect(4, 4, width - 8, height - 8, 3)

        local mode = self:GetClientInfo("loot_mode")
        local cnt = self:GetClientNumber("item_count", 3)
        local resp = self:GetClientNumber("respawn_time", 45)

        draw.SimpleText("СУНДУК ЛУТА", "ZD_UI_Title", width / 2, 42, Color(95, 185, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(MODE_NAMES[mode] or mode, "ZD_UI_Body", width / 2, height / 2 - 4, Color(240, 246, 252), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(string.format("Предметов: %d шт.", cnt), "ZD_UI_Small", width / 2, height / 2 + 24, Color(165, 225, 185), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(string.format("Респавн: %d сек.", resp), "ZD_UI_Body", width / 2, height - 38, Color(255, 195, 85), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function TOOL.BuildCPanel(cpanel)
        cpanel:Help("Настройте тип сундука, содержимое и время перезарядки, затем поставьте сундук выстрелом Тулгана (ЛКМ).")

        local mdlCombo = cpanel:ComboBox("Модель сундука:", "zd_loot_chest_model")
        mdlCombo:SetSortItems(false)
        for idx, m in ipairs(ZD.Catalog.ChestModels) do
            mdlCombo:AddChoice(m.label, m.model, idx == 1)
        end
        mdlCombo.OnSelect = function(_, _, _, data)
            if data then RunConsoleCommand("zd_loot_chest_model", tostring(data)) end
        end

        local modeCombo = cpanel:ComboBox("Что выпадает в сундуке:", "zd_loot_chest_loot_mode")
        modeCombo:SetSortItems(false)
        modeCombo:AddChoice("Тир 1 — Стартовый (Пистолеты / ПП / Патроны)", "tier1", true)
        modeCombo:AddChoice("Тир 2 — Военный (Автоматы / Дробовики / Медицина)", "tier2")
        modeCombo:AddChoice("Тир 3 — Элитный (Тяжёлое / Снайперки / Редкое)", "tier3")
        modeCombo:AddChoice("Медицинский сундук (Аптечки / Броня / C:U)", "med")
        modeCombo:AddChoice("Сундук боеприпасов (Патроны + гранаты)", "ammo")
        modeCombo:AddChoice("Свой список предметов (ниже)", "custom")
        modeCombo.OnSelect = function(_, _, _, data)
            if data then RunConsoleCommand("zd_loot_chest_loot_mode", tostring(data)) end
        end

        local sCnt = cpanel:NumSlider("Предметов за открытие:", "zd_loot_chest_item_count", 1, 6, 0)
        if IsValid(sCnt) and IsValid(sCnt.Scratch) then sCnt.Scratch:SetVisible(false) sCnt.Scratch:SetMouseInputEnabled(false) end
        local sResp = cpanel:NumSlider("Время респавна сундука (сек):", "zd_loot_chest_respawn_time", 5, 180, 0)
        if IsValid(sResp) and IsValid(sResp.Scratch) then sResp.Scratch:SetVisible(false) sResp.Scratch:SetMouseInputEnabled(false) end
        cpanel:CheckBox("Выбрасывать лут физически (вместо окна сундука)", "zd_loot_chest_world_drop")

        cpanel:Help("─── Настройка своего списка (режим «Свой список») ───")
        cpanel:TextEntry("Свой пул (через запятую):", "zd_loot_chest_custom_pool")

        local addCustomBtn = cpanel:Button("➕ Добавить предмет из каталога в свой список")
        addCustomBtn.DoClick = function()
            ZD.UI.OpenCatalogPicker("Добавить предмет в свой список сундука", function(entry)
                local cv = GetConVar("zd_loot_chest_custom_pool")
                local cur = cv and string.Trim(cv:GetString()) or ""
                local nextVal = (cur == "") and entry.class or (cur .. ", " .. entry.class)
                RunConsoleCommand("zd_loot_chest_custom_pool", nextVal)
                RunConsoleCommand("zd_loot_chest_loot_mode", "custom")
            end)
        end

        local clearCustomBtn = cpanel:Button("🧹 Очистить свой список")
        clearCustomBtn.DoClick = function()
            RunConsoleCommand("zd_loot_chest_custom_pool", "")
        end

        ZD.UI.BuildPersistenceControls(cpanel)
    end
end
