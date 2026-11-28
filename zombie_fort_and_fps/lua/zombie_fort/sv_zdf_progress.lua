-- ============================================================================
-- ZDF — СОХРАНЕНИЕ ПРОГРЕССА (сервер): деньги и короба лент игрока
-- сохраняются в data/zdf_progress/<sid64>.txt и восстанавливаются при
-- следующем заходе/карте. Автосейв: каждые 60 сек, при выходе и в конце
-- волны. zdf_progress_save — сохранить вручную, zdf_progress_reset — сброс.
-- ============================================================================
if not SERVER then return end

local function FileFor(sid64) return "zdf_progress/" .. sid64 .. ".txt" end

local function GetBelts(p)
    if ZDF.Economy and ZDF.Economy.GetBelts then return ZDF.Economy.GetBelts(p) end
    return p:GetNWInt("ZDF_TurretBelts", 0)
end

local function SaveProgress(p)
    if not IsValid(p) or not p:IsPlayer() or p:IsBot() then return end
    local sid = p:SteamID64()
    if not sid then return end
    local t = {
        cash  = ZDF.Economy and ZDF.Economy.GetCash and ZDF.Economy.GetCash(p) or p:GetNWInt("ZDF_Cash", 0),
        belts = GetBelts(p),
        name  = p:Nick(),
    }
    file.CreateDir("zdf_progress")
    file.Write(FileFor(sid), util.TableToJSON(t, true))
end

local function LoadProgress(p)
    if not IsValid(p) or p:IsBot() then return end
    local sid = p:SteamID64()
    if not sid then return end
    if not file.Exists(FileFor(sid), "DATA") then return end
    local t = util.JSONToTable(file.Read(FileFor(sid), "DATA") or "")
    if not t then return end

    timer.Simple(4, function()
        if not IsValid(p) then return end
        local cur = ZDF.Economy and ZDF.Economy.GetCash and ZDF.Economy.GetCash(p) or p:GetNWInt("ZDF_Cash", 0)
        local saved = math.max(0, math.floor(tonumber(t.cash) or 0))
        if saved > cur and ZDF.Economy and ZDF.Economy.AddCash then
            ZDF.Economy.AddCash(p, saved - cur)
            p:ChatPrint("[Прогресс] Восстановлен счёт: $" .. saved .. (t.belts and (" • короба лент: " .. math.max(0, math.floor(tonumber(t.belts) or 0))) or ""))
        end
        local savedBelts = math.max(0, math.floor(tonumber(t.belts) or 0))
        if savedBelts > 0 and savedBelts > GetBelts(p) and ZDF.Economy and ZDF.Economy.AddBelts then
            ZDF.Economy.AddBelts(p, savedBelts - GetBelts(p))
        end
    end)
end

hook.Add("PlayerInitialSpawn", "ZDF_ProgressLoad", LoadProgress)
hook.Add("PlayerDisconnected", "ZDF_ProgressSave", function(p) SaveProgress(p) end)
hook.Add("PlayerDeath", "ZDF_ProgressSaveDeath", function(p) SaveProgress(p) end)

-- ---------------------------------------------------------------------------
-- СОХРАНЕНИЕ ПОСТРОЕК: стены/двери/турели/склады/генераторы/прожекторы/ловушки
-- (классы из PERSIST sv_zdf_hotfix_patches). Позиция, угол, прочность,
-- боезапас турелей, склад/топливо/выключенность, владелец. Восстановление
-- после загрузки карты. Файл: data/zdf_progress/build_<карта>.txt
-- ---------------------------------------------------------------------------
local BUILD_CLASSES = {
    ent_zdf_autoturret = true, ent_zdf_heavyturret = true, ent_zdf_supply_depot = true,
    ent_zdf_generator = true, ent_zdf_solid_wall = true, ent_zdf_window_wall = true,
    ent_zdf_bunker_door = true, ent_zdf_floodlight = true, ent_zdf_electric_trap = true,
    ent_zdf_ammo_crate = true, ent_zdf_turret_terminal = true, ent_zdf_supply_pc = true,
}

local NW_SAVE = {
    ent_zdf_supply_depot = { { "ZDF_Stock", "Int" } },
    ent_zdf_generator    = { { "ZDF_Fuel", "Float" }, { "ZDF_GenOn", "Bool" }, { "ZDF_PowerOff", "Bool" } },
}

local function BuildFile() return "zdf_progress/build_" .. game.GetMap() .. ".txt" end

local function SaveBuilds()
    local out = {}
    for _, e in ipairs(ents.GetAll()) do
        if IsValid(e) and BUILD_CLASSES[e:GetClass()] then
            local rec = {
                cls = e:GetClass(),
                x = math.floor(e:GetPos().x * 10) / 10,
                y = math.floor(e:GetPos().y * 10) / 10,
                z = math.floor(e:GetPos().z * 10) / 10,
                p = math.floor(e:GetAngles().pitch * 10) / 10,
                w = math.floor(e:GetAngles().yaw * 10) / 10,
                r = math.floor(e:GetAngles().roll * 10) / 10,
                hp = nil, ammo = nil, active = nil,
                ownerSid = e.ZDF_OwnerSID or nil,
                ownerName = e:GetNWString("ZDF_OwnerName", ""),
                nws = {},
            }
            if e.GetStructHP then rec.hp = e:GetStructHP() end
            if e.GetAmmoCount then rec.ammo = e:GetAmmoCount() end
            if e.GetTurretActive then rec.active = e:GetTurretActive() end
            for _, nw in ipairs(NW_SAVE[e:GetClass()] or {}) do
                local t = nw[2]
                if t == "Int" then rec.nws[nw[1]] = e:GetNWInt(nw[1], 0)
                elseif t == "Float" then rec.nws[nw[1]] = e:GetNWFloat(nw[1], 0)
                else rec.nws[nw[1]] = e:GetNWBool(nw[1], false) end
            end
            out[#out + 1] = rec
        end
    end
    file.CreateDir("zdf_progress")
    file.Write(BuildFile(), util.TableToJSON(out, true))
    return #out
end

local function RestoreBuilds()
    if not file.Exists(BuildFile(), "DATA") then return end
    local list = util.JSONToTable(file.Read(BuildFile(), "DATA") or "")
    if not istable(list) or #list == 0 then return end
    local restored = 0
    for _, rec in ipairs(list) do
        local e = ents.Create(rec.cls or "")
        if IsValid(e) then
            e:SetPos(Vector(rec.x or 0, rec.y or 0, rec.z or 0))
            e:SetAngles(Angle(rec.p or 0, rec.w or 0, rec.r or 0))
            e:Spawn()
            e:Activate()
            timer.Simple(0.2, function()
                if not IsValid(e) then return end
                if rec.hp and e.SetStructHP then e:SetStructHP(rec.hp) end
                if rec.ammo and e.SetAmmoCount then e:SetAmmoCount(rec.ammo) end
                if rec.active ~= nil and e.SetTurretActive then e:SetTurretActive(rec.active) end
                for k, v in pairs(rec.nws or {}) do
                    if isboolean(v) then e:SetNWBool(k, v)
                    elseif isnumber(v) then
                        if math.floor(v) ~= v then e:SetNWFloat(k, v) else e:SetNWInt(k, v) end
                    end
                end
                if rec.ownerName and rec.ownerName ~= "" then e:SetNWString("ZDF_OwnerName", rec.ownerName) end
            end)
            restored = restored + 1
        end
    end
    print("[ZDF] Постройки восстановлены: " .. restored .. " шт.")
    for _, p in ipairs(player.GetAll()) do
        p:ChatPrint("[Прогресс] Постройки восстановлены: " .. restored .. " шт.")
    end
end

hook.Add("InitPostEntity", "ZDF_BuildsRestore", function()
    timer.Simple(6, RestoreBuilds)
end)
hook.Add("ZDF_WaveCompleted", "ZDF_BuildsSaveOnWave", function()
    timer.Simple(2, SaveBuilds)
end)
concommand.Add("zdf_builds_save", function(p)
    local n = SaveBuilds()
    if IsValid(p) then p:ChatPrint("[Прогресс] Постройки сохранены: " .. n .. " шт.") end
end)

timer.Create("ZDF_ProgressAutoSave", 60, 0, function()
    for _, p in ipairs(player.GetAll()) do SaveProgress(p) end
    if #player.GetAll() > 0 then SaveBuilds() end
end)

-- конец волны — надёжный момент сейва
hook.Add("OnNPCKilled", "ZDF_ProgressWaveWatch", function(npc, attacker)
    if not IsValid(npc) then return end
    local remain = GetGlobalInt("ZDF_WaveRemaining", -1)
    if remain == 0 then
        timer.Simple(2, function()
            for _, p in ipairs(player.GetAll()) do SaveProgress(p) end
        end)
    end
end)

concommand.Add("zdf_progress_save", function(p)
    SaveProgress(p)
    if IsValid(p) then p:ChatPrint("[Прогресс] Сохранено вручную.") end
end)
concommand.Add("zdf_progress_reset", function(p)
    if not IsValid(p) then return end
    local sid = p:SteamID64()
    if sid and file.Exists(FileFor(sid), "DATA") then file.Delete(FileFor(sid)) end
    p:ChatPrint("[Прогресс] Сброшен (деньги начнутся со стартовых).")
end)

-- ---------------------------------------------------------------------------
-- СБРОСЫ (по запросу «а можно как-то сбрасывать прогресс»):
--   zdf_progress_reset — сброс СВОИХ денег/лент (было)
--   zdf_builds_clear   — стереть постройки с карты и из сохранения (админ)
--   zdf_wave_reset     — сброс волны на 1 (админ; в гейммоде)
--   zdf_wipe_all       — ПОЛНЫЙ сброс: деньги/ленты ВСЕХ, постройки, волна
--                        (superadmin или серверная консоль)
-- ---------------------------------------------------------------------------
concommand.Add("zdf_builds_clear", function(p)
    if IsValid(p) and not p:IsAdmin() then p:ChatPrint("[Прогресс] Только для админов.") return end
    local n = 0
    for _, e in ipairs(ents.GetAll()) do
        if IsValid(e) and BUILD_CLASSES[e:GetClass()] then e:Remove() n = n + 1 end
    end
    if file.Exists(BuildFile(), "DATA") then file.Delete(BuildFile()) end
    local msg = "[Прогресс] Постройки стёрты с карты и из сохранения (" .. n .. " шт.)."
    print(msg)
    if IsValid(p) then p:ChatPrint(msg) end
end)

concommand.Add("zdf_wipe_all", function(p)
    if IsValid(p) and not p:IsSuperAdmin() then
        p:ChatPrint("[Прогресс] Нужен superadmin (или запуск с серверной консоли).")
        return
    end
    -- 1) постройки: с карты
    for _, e in ipairs(ents.GetAll()) do
        if IsValid(e) and BUILD_CLASSES[e:GetClass()] then e:Remove() end
    end
    -- 2) ВСЕ файлы прогресса: деньги/ленты игроков, постройки, волна
    for _, f in ipairs(file.Find("zdf_progress/*.txt", "DATA")) do
        file.Delete("zdf_progress/" .. f)
    end
    -- 3) живые игроки: стартовый баланс, ленты 0
    local start = GetConVar("zdf_start_cash") and GetConVar("zdf_start_cash"):GetInt() or 900
    for _, pl in ipairs(player.GetAll()) do
        if ZDF.Economy and ZDF.Economy.SetCash then ZDF.Economy.SetCash(pl, start) end
        if ZDF.Economy and ZDF.Economy.SetBelts then ZDF.Economy.SetBelts(pl, 0) end
        pl:SetNWInt("ZDF_Cash", start)
    end
    -- 4) волна на 1 (команда из гейммода)
    if concommand.GetTable and concommand.GetTable()["zdf_wave_reset"] then
        game.ConsoleCommand("zdf_wave_reset\n")
    end
    local msg = "[Прогресс] ПОЛНЫЙ СБРОС выполнен: деньги/ленты/постройки/волна обнулены."
    print(msg)
    for _, pl in ipairs(player.GetAll()) do pl:ChatPrint(msg) end
end)

print("[ZDF] sv_zdf_progress.lua загружен: деньги/ленты/постройки/волна; сбросы: zdf_progress_reset / zdf_builds_clear / zdf_wave_reset / zdf_wipe_all")
