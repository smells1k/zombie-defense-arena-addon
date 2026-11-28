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

timer.Create("ZDF_ProgressAutoSave", 60, 0, function()
    for _, p in ipairs(player.GetAll()) do SaveProgress(p) end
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

print("[ZDF] sv_zdf_progress.lua загружен: деньги/ленты сохраняются между картами")
