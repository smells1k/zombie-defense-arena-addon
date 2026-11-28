TOOL.Category = "Zombie Defense"
TOOL.Name     = "#tool.zns_npc_spawner.name"
TOOL.Command  = nil
TOOL.ConfigName = ""

TOOL.ClientConVar["npc_spec"]        = "zombies_mix"
TOOL.ClientConVar["spawn_interval"]  = "6"
TOOL.ClientConVar["active_duration"] = "0"
TOOL.ClientConVar["wave_cooldown"]   = "25"
TOOL.ClientConVar["start_delay"]     = "2"
TOOL.ClientConVar["batch_count"]     = "1"
TOOL.ClientConVar["max_alive"]       = "6"
TOOL.ClientConVar["spawn_radius"]    = "65"
TOOL.ClientConVar["pad_visible"]     = "1"
TOOL.ClientConVar["start_enabled"]   = "1"

if CLIENT then
    language.Add("tool.zns_npc_spawner.name", "Спавнер НПС / Волн")
    language.Add("tool.zns_npc_spawner.desc", "Ставит спавнеры НПС, копирует настройки одного спавнера [R] и заливает на другие [ЛКМ]")
    language.Add("tool.zns_npc_spawner.left", "Поставить спавнер / Залить настройки в спавнер под прицелом")
    language.Add("tool.zns_npc_spawner.right", "Вкл/Выкл спавнер (Присесть + ПКМ — удалить)")
    language.Add("tool.zns_npc_spawner.reload", "Скопировать настройки со спавнера под прицелом")
end

function TOOL:BuildConfigFromConVars()
    return {
        enabled        = self:GetClientNumber("start_enabled", 1) >= 1,
        npcSpec        = self:GetClientInfo("npc_spec"),
        spawnInterval  = math.Clamp(self:GetClientNumber("spawn_interval", 6), 0.5, 180),
        activeDuration = math.Clamp(self:GetClientNumber("active_duration", 0), 0, 600),
        waveCooldown   = math.Clamp(self:GetClientNumber("wave_cooldown", 25), 0, 300),
        startDelay     = math.Clamp(math.floor(self:GetClientNumber("start_delay", 2)), 0, 120),
        batchCount     = math.Clamp(math.floor(self:GetClientNumber("batch_count", 1)), 1, 6),
        maxAlive       = math.Clamp(math.floor(self:GetClientNumber("max_alive", 6)), 1, 40),
        spawnRadius    = math.Clamp(math.floor(self:GetClientNumber("spawn_radius", 65)), 15, 350),
        padVisible     = self:GetClientNumber("pad_visible", 1) >= 1,
    }
end

function TOOL:LeftClick(trace)
    if not trace.Hit then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    if not ZNS.CanManage(ply) then
        ZNS.Notify(ply, "Доступно только администратору!", 1)
        return false
    end

    local cfg = self:BuildConfigFromConVars()

    if IsValid(trace.Entity) and trace.Entity:GetClass() == "ent_zns_spawner" then
        trace.Entity:ApplyConfig(cfg)
        ZNS.Notify(ply, "Настройки применены к спавнеру: " .. ZNS.GetPresetDisplayName(cfg.npcSpec), 0)
        return true
    end

    local ent = ents.Create("ent_zns_spawner")
    if not IsValid(ent) then return false end

    ent:SetPos(trace.HitPos + trace.HitNormal * 2)
    ent:SetAngles(Angle(0, ply:EyeAngles().y, 0))
    ent:Spawn()
    ent:Activate()
    ent:ApplyConfig(cfg)

    undo.Create("ZNSSpawner")
        undo.AddEntity(ent)
        undo.SetPlayer(ply)
    undo.Finish()
    ply:AddCleanup("sents", ent)

    return true
end

function TOOL:RightClick(trace)
    if not trace.Hit or not IsValid(trace.Entity) then return false end
    if trace.Entity:GetClass() ~= "ent_zns_spawner" then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    if not ZNS.CanManage(ply) then return false end

    local ent = trace.Entity
    if ply:Crouching() then
        ent:Remove()
        ZNS.Notify(ply, "Спавнер удалён!", 0)
        return true
    end

    local nextState = not ent:GetSpawnerEnabled()
    ent:SetSpawnerState(nextState)
    ZNS.Notify(ply, nextState and "Спавнер НПС: ВКЛЮЧЁН!" or "Спавнер НПС: ВЫКЛЮЧЕН!", 0)
    return true
end

-- [R] Reload = Instant Eyedropper Copy of Spawner Settings!
function TOOL:Reload(trace)
    if not trace.Hit or not IsValid(trace.Entity) then return false end
    if trace.Entity:GetClass() ~= "ent_zns_spawner" then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    if not ZNS.CanManage(ply) then return false end

    local cfg = trace.Entity:ExportConfigTable()
    ply._znsAutoTemplate = cfg

    net.Start("ZNS_CopySpawnerToClient")
        net.WriteTable(cfg)
    net.Send(ply)

    return true
end

local function trace_normal_offset(tr)
    return (tr.HitNormal or Vector(0, 0, 1)) * 2
end

function TOOL:Think()
    local mdl = "models/props_combine/combine_mine01.mdl"
    if not IsValid(self.GhostEntity) or self.GhostEntity:GetModel() ~= mdl then
        self:MakeGhostEntity(mdl, vector_origin, angle_zero)
    end
    if not IsValid(self.GhostEntity) then return end

    local ply = self:GetOwner()
    if not IsValid(ply) then return end
    local tr = ply:GetEyeTrace()
    if not tr.Hit or (IsValid(tr.Entity) and tr.Entity:GetClass() == "ent_zns_spawner") then
        self.GhostEntity:SetNoDraw(true)
        return
    end

    self.GhostEntity:SetPos(tr.HitPos + trace_normal_offset(tr))
    self.GhostEntity:SetAngles(Angle(0, ply:EyeAngles().y, 0))
    self.GhostEntity:SetModelScale(0.9, 0)
    self.GhostEntity:SetNoDraw(false)
end

if CLIENT then
    function TOOL:DrawToolScreen(width, height)
        surface.SetDrawColor(16, 14, 26, 255)
        surface.DrawRect(0, 0, width, height)
        surface.SetDrawColor(185, 95, 255, 255)
        surface.DrawOutlinedRect(4, 4, width - 8, height - 8, 3)

        local spec = self:GetClientInfo("npc_spec")
        local iv   = self:GetClientNumber("spawn_interval", 6)
        local dur  = self:GetClientNumber("active_duration", 0)

        draw.SimpleText("СПАВНЕР НПС", "ZNS_UI_Title", width * 0.5, 34, Color(195, 115, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(spec, "ZNS_UI_Body", width * 0.5, height * 0.5 - 12, Color(240, 246, 252), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(string.format("Каждые %.0f сек.", iv), "ZNS_UI_Body", width * 0.5, height * 0.5 + 16, Color(95, 232, 145), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("[R] Копия • [ЛКМ] Вставить", "ZNS_UI_Small", width * 0.5, height - 30, Color(255, 198, 85), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local function LockSliderScratch(s)
        if IsValid(s) and IsValid(s.Scratch) then
            s.Scratch:SetVisible(false)
            s.Scratch:SetMouseInputEnabled(false)
        end
        if IsValid(s) and IsValid(s.Label) then
            s.Label:SetMouseInputEnabled(false)
        end
    end

    local function BuildToolCfgFromCVars()
        return {
            enabled        = GetConVar("zns_npc_spawner_start_enabled"):GetInt() >= 1,
            npcSpec        = GetConVar("zns_npc_spawner_npc_spec"):GetString(),
            spawnInterval  = GetConVar("zns_npc_spawner_spawn_interval"):GetFloat(),
            activeDuration = GetConVar("zns_npc_spawner_active_duration"):GetFloat(),
            waveCooldown   = GetConVar("zns_npc_spawner_wave_cooldown"):GetFloat(),
            startDelay     = GetConVar("zns_npc_spawner_start_delay"):GetInt(),
            batchCount     = GetConVar("zns_npc_spawner_batch_count"):GetInt(),
            maxAlive       = GetConVar("zns_npc_spawner_max_alive"):GetInt(),
            spawnRadius    = GetConVar("zns_npc_spawner_spawn_radius"):GetInt(),
            padVisible     = GetConVar("zns_npc_spawner_pad_visible"):GetInt() >= 1,
        }
    end

    function TOOL.BuildCPanel(cpanel)
        cpanel:Help("ЛКМ — поставить или залить настройки в спавнер. [R] — скопировать со спавнера. ПКМ — вкл/выкл (Присесть+ПКМ — удалить).")

        local pushAllBtn = cpanel:Button("📡 Разослать эти настройки на ВСЕ спавнеры карты")
        pushAllBtn.DoClick = function()
            ZNS.Templates.BroadcastAll(BuildToolCfgFromCVars())
        end

        local pushSelBtn = cpanel:Button("🎯 Выбрать конкретные спавнеры для рассылки...")
        pushSelBtn.DoClick = function()
            ZNS.UI.OpenSpawnerChecklist(BuildToolCfgFromCVars(), nil)
        end

        local masterBtn = cpanel:Button("🎛 Открыть Пульт Охоты НПС, Волн и Прицела")
        masterBtn.DoClick = function() ZNS.UI.OpenMasterControlWindow() end

        local pickBtn = cpanel:Button("👾 Выбрать НПС / Зомби из каталога")
        pickBtn.DoClick = function()
            ZNS.UI.OpenNPCPicker(function(pickedId)
                RunConsoleCommand("zns_npc_spawner_npc_spec", pickedId)
            end)
        end

        cpanel:TextEntry("Класс / пресет НПС:", "zns_npc_spawner_npc_spec")

        LockSliderScratch(cpanel:NumSlider("Через сколько сек. спавнить (интервал):", "zns_npc_spawner_spawn_interval", 1, 120, 0))
        LockSliderScratch(cpanel:NumSlider("Сколько сек. спавнятся (0 = бесконечно):", "zns_npc_spawner_active_duration", 0, 300, 0))
        LockSliderScratch(cpanel:NumSlider("Пауза до новой волны, сек (0 = выкл):", "zns_npc_spawner_wave_cooldown", 0, 180, 0))
        LockSliderScratch(cpanel:NumSlider("Задержка старта (сек):", "zns_npc_spawner_start_delay", 0, 60, 0))
        LockSliderScratch(cpanel:NumSlider("Сколько НПС за раз:", "zns_npc_spawner_batch_count", 1, 6, 0))
        LockSliderScratch(cpanel:NumSlider("Макс. живых от точки:", "zns_npc_spawner_max_alive", 1, 30, 0))
        LockSliderScratch(cpanel:NumSlider("Радиус разброса:", "zns_npc_spawner_spawn_radius", 20, 250, 0))

        cpanel:CheckBox("Включать спавнер сразу при установке", "zns_npc_spawner_start_enabled")
        cpanel:CheckBox("Показывать площадку спавнера в бою", "zns_npc_spawner_pad_visible")

        cpanel:Help("─── Быстрые тумблеры Охоты и Прицела ───")
        cpanel:Button("🎯 Тумблер: НПС всегда знают, где я (Вкл/Выкл)", "zns_hunt_toggle")
        cpanel:Button("🟢 / 🔴 Вкл / Выкл ВСЕ спавнеры на карте", "zns_spawners_toggle")
        cpanel:Button("💀 Удалить всех живых враждебных НПС", "zns_kill_npcs")
        cpanel:CheckBox("🔭 Прицел по нажатию (вкл/выкл, не зажимать)", "zns_toggle_ads")
    end
end
