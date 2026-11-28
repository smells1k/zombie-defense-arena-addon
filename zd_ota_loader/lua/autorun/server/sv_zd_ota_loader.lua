-- ============================================================================
-- ZD OTA LOADER — авто-догрузка серверных Lua-хотфиксов с GitHub.
-- Назначение: чтобы друг НЕ перекачивал весь сборку после каждой правки.
-- Сервер при старте карты читает manifest.txt с GitHub, скачивает изменённые
-- .lua файлы в data-кэш и выполняет их ПОСЛЕ загрузки всех аддонов (хот-патч).
-- Клиентские .lua другу и так приходят автоматически при подключении к серверу
-- (аддон- Lua синхронизируется движком), материалы — редкость, их обновлять zip'ом.
--
-- Как публиковать хотфиксы — см. ota/README_OTA.txt в корне репозитория.
-- ============================================================================

ZD_OTA = ZD_OTA or {
    version = 0,
    applied = 0,
    state   = "idle",
}

local cvEnabled = CreateConVar("zd_ota_enabled", "1", bit.bor(FCVAR_ARCHIVE, FCVAR_NOTIFY), "Авто-загрузка серверных Lua-хотфиксов с GitHub (0 = выкл)", 0, 1)
local cvBase    = CreateConVar("zd_ota_base_url", "", FCVAR_ARCHIVE, "Базовый URL OTA (в конце слэш). Пусто = встроенные адреса репозиториев")
local cvDebug   = CreateConVar("zd_ota_debug", "0", FCVAR_ARCHIVE, "Подробный лог OTA даже без изменений", 0, 1)
local cvAuto    = CreateConVar("zd_ota_auto_interval", "300", FCVAR_ARCHIVE, "Автопроверка обновлений каждые N секунд прямо во время игры (30-3600, 0 = только при старте карты)", 0, 3600)

-- Встроенный адрес проверки (репозиторий zombie-defense-arena-addon).
-- ВАЖНО: в конце ОБЯЗАТЕЛЬНО /ota/ — манифест лежит в папке ota/!
-- ИСПРАВЛЕНО: раньше адрес был .../main/ без ota/, loader качал страницу
-- «404: Not Found», не находил строку version и молча говорил «up_to_date»
-- с версией 0 — из-за этого хотфиксы не приходили.
local OTA_BASE_URLS = {
    "https://raw.githubusercontent.com/smells1k/zombie-defense-arena-addon/main/ota/",
}

local CACHE_DIR  = "zd_ota_cache"
local STATE_FILE = "zd_ota_state.txt"

local pending    = nil   -- { version, list, next }
local readyToApply = nil -- набор, ждущий InitPostEntity
local gameReady  = false

local function Log(msg)
    print("[ZD OTA] " .. msg)
end

-- Безопасное плоское имя файла в data. ВАЖНО: GMod разрешает писать в data/
-- ТОЛЬКО файлы из белого списка расширений (.txt, .json, .png и т.д.) —
-- .lua в списке НЕТ, запись молча не срабатывает и файл «не найден в кэше».
-- Поэтому кэш храним как .txt, а внутрь кладём Lua-код.
local function FlatName(rel)
    return CACHE_DIR .. "/" .. rel:gsub("[^%w%-_]", "_") .. ".txt"
end

local function ReadLastVersion()
    local v = tonumber(file.Read(STATE_FILE, "DATA") or "")
    return v or 0
end

local function WriteLastVersion(v)
    file.Write(STATE_FILE, tostring(v))
end

local function NotifyAdmins(msg)
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:IsAdmin() then
            p:PrintMessage(HUD_PRINTTALK, "[OTA] " .. msg)
        end
    end
end

-- Применение скачанных хотфиксов (только после полной загрузки карты!)
local function ApplyPending()
    if not readyToApply then return end
    local set = readyToApply
    readyToApply = nil

    local applied = 0
    -- OTA-файлы выполняются повторно (стартовая загрузка + применение хотфикса):
    -- повторная util.AddNetworkString кидает ошибку, поэтому во время применения
    -- глушим повторную регистрацию (первая регистрация при старте уже жива).
    local realAddNet = util.AddNetworkString
    util.AddNetworkString = function(name, ...)
        local ok, err = pcall(realAddNet, name, ...)
        if not ok and cvDebug:GetBool() then Log("net-string уже зарегистрирован (пропущен): " .. tostring(name)) end
    end
    for _, rel in ipairs(set.list) do
        local code = file.Read(FlatName(rel), "DATA")
        if not code then
            Log("ПРЕДУПРЕЖДЕНИЕ: файл " .. rel .. " не найден в кэше — пропущен")
        else
            local fn = CompileString(code, "zd_ota:" .. rel)
            if fn then
                local ok, err = pcall(fn)
                if ok then
                    applied = applied + 1
                    if cvDebug:GetBool() then Log("применён: " .. rel) end
                else
                    Log("ОШИБКА ВЫПОЛНЕНИЯ " .. rel .. ": " .. tostring(err))
                end
            else
                Log("ОШИБКА КОМПИЛЯЦИИ " .. rel .. " (синтаксис? файл пропущен)")
            end
        end
    end
    util.AddNetworkString = realAddNet

    ZD_OTA.version = set.version
    ZD_OTA.applied = applied
    ZD_OTA.state   = "applied"
    -- Версия помечается применённой ТОЛЬКО если загрузка прошла полностью
    -- И хотя бы один файл реально применился: иначе состояние не сохраняется
    -- и проверка повторится при следующем запуске/автопроверке.
    if set.markState ~= false and applied > 0 then
        WriteLastVersion(set.version)
        Log(string.format("Готово: хотфикс-версия %d, применено файлов %d/%d.", set.version, applied, #set.list))
        NotifyAdmins(string.format("Применены OTA-хотфиксы: версия %d (%d файлов).", set.version, applied))
    elseif applied == 0 and #set.list > 0 then
        Log("Ни один файл не применён! Версия НЕ зафиксирована — повторная попытка при следующей проверке. Включи zd_ota_debug 1 и напиши лог автору.")
    else
        Log("Загрузка была неполной — версия НЕ зафиксирована, повторная попытка будет при следующем запуске карты (или zd_ota_check).")
    end
end

local function DownloadNext()
    if not pending then return end
    local rel = pending.list[pending.next]
    if not rel then
        readyToApply = pending
        pending = nil
        if gameReady then
            ApplyPending()
        else
            Log("Файлы скачаны — применю после полной загрузки карты (InitPostEntity).")
        end
        return
    end

    -- Файлы аддонов лежат в КОРНЕ репозитория, а НЕ в ota/: manifest.txt — в ota/,
    -- поэтому из базового адреса отрезаем хвост "ota/" (иначе качается страница
    -- «404: Not Found», которая сохранялась в кэш и валилась с
    -- "unexpected symbol near '404'").
    local fileBase = string.find(pending.base, "ota/$") and string.gsub(pending.base, "ota/$", "") or pending.base
    http.Fetch(fileBase .. rel,
        function(body)
            -- ГАРД: пустое тело / страница 404 / HTML в кэш НЕ попадают
            if #body == 0 or string.find(body, "^404") or string.find(body, "^<!DOCTYPE") or string.find(body, "^<html") then
                Log("ПРЕДУПРЕЖДЕНИЕ: " .. rel .. " не скачался (404/пусто) — пропущен, в кэш НЕ сохранён")
                pending.next = pending.next + 1
                DownloadNext()
                return
            end
            file.Write(FlatName(rel), body)
            if cvDebug:GetBool() then Log("скачан: " .. rel .. " (" .. #body .. " байт)") end
            pending.next = pending.next + 1
            DownloadNext()
        end,
        function(err)
            Log("НЕ УДАЛОСЬ скачать " .. rel .. " (" .. tostring(err) .. "). OTA прервана, применяю уже скачанное.")
            readyToApply = { version = pending.version, list = {}, markState = false }
            pending = nil
            if gameReady then ApplyPending() end
        end)
end

-- Проверка манифеста и (при новой версии) скачивание хотфиксов
function ZD_OTA.Check(force)
    if not cvEnabled:GetBool() then
        Log("отключён (zd_ota_enabled 0) — пропуск проверки.")
        return
    end
    if pending then
        Log("Загрузка уже идёт, подождите.")
        return
    end

    -- Собираем список кандидатов: сначала пользовательский URL (если задан), затем встроенные
    local candidates = {}
    local custom = string.Trim(cvBase:GetString() or "")
    if custom ~= "" then candidates[#candidates + 1] = custom end
    for _, u in ipairs(OTA_BASE_URLS) do
        if u ~= custom then candidates[#candidates + 1] = u end
    end

    local function tryCandidate(idx)
        local base = candidates[idx]
        if not base then
            ZD_OTA.state = "manifest_fail"
            Log("Не удалось скачать manifest.txt ни с одного адреса. Проверь интернет или zd_ota_base_url.")
            return
        end

        http.Fetch(base .. "manifest.txt",
            function(body)
                local version, list = 0, {}
                for line in body:gmatch("[^\r\n]+") do
                    line = string.Trim(line)
                    if line ~= "" and line:sub(1, 1) ~= "#" then
                        local v = line:match("^version%s+(%d+)")
                        if v then
                            version = tonumber(v) or 0
                        else
                            list[#list + 1] = line
                        end
                    end
                end

                -- ИСПРАВЛЕНО: манифест без строки version (например, страница
                -- «404: Not Found») — НЕ считается «обновлений нет», идём к
                -- следующему адресу, иначе хотфиксы молча никогда не применяются.
                if version <= 0 then
                    if cvDebug:GetBool() then
                        Log("Манифест по адресу " .. base .. " не содержит version (404?) — пробую следующий...")
                    end
                    tryCandidate(idx + 1)
                    return
                end

                local last = ReadLastVersion()
                if not force and version <= last then
                    ZD_OTA.state   = "up_to_date"
                    ZD_OTA.version = math.max(version, last)
                    if cvDebug:GetBool() or last == 0 then
                        Log("Хотфиксов нет (версия " .. version .. ", применена " .. last .. "). Источник: " .. base)
                    end
                    return
                end

                if #list == 0 then
                    WriteLastVersion(version)
                    ZD_OTA.version = version
                    ZD_OTA.state   = "empty"
                    Log("Версия " .. version .. ": список хотфиксов пуст (обновлять нечего).")
                    return
                end

                file.CreateDir(CACHE_DIR)
                pending = { version = version, list = list, next = 1, base = base }
                Log(string.format("Найдена хотфикс-версия %d (была %d) — скачиваю %d файл(ов) с %s", version, last, #list, base))
                DownloadNext()
            end,
            function(err)
                if cvDebug:GetBool() then
                    Log("Адрес недоступен: " .. base .. " (" .. tostring(err) .. ") — пробую следующий...")
                end
                tryCandidate(idx + 1)
            end)
    end

    tryCandidate(1)
end

-- Автопроверка обновлений: при старте карты + каждые zd_ota_auto_interval секунд
-- ПРЯМО ВО ВРЕМЯ ИГРЫ (новые хотфиксы применяются на живом сервере, без перезапуска).
local lastAutoCheck = 0
hook.Add("Initialize", "ZD_OTA_Boot", function()
    file.CreateDir(CACHE_DIR)
    timer.Simple(2.0, function()
        lastAutoCheck = CurTime()
        ZD_OTA.Check(false)
    end)
    timer.Create("ZD_OTA_AutoCheck", 20, 0, function()
        local iv = cvAuto:GetInt()
        if iv <= 0 or not gameReady or pending then return end
        if CurTime() - lastAutoCheck < iv then return end
        lastAutoCheck = CurTime()
        ZD_OTA.Check(false)
    end)
end)

hook.Add("InitPostEntity", "ZD_OTA_GameReady", function()
    gameReady = true
    if readyToApply then
        timer.Simple(0.1, ApplyPending)
    end
end)

-- Ручная проверка (консоль сервера или админ в игре)
concommand.Add("zd_ota_check", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then return end
    Log("Ручная проверка обновлений (форс)...")
    ZD_OTA.Check(true)
end)

-- Статус
concommand.Add("zd_ota_status", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then return end
    local last = ReadLastVersion()
    local custom = string.Trim(cvBase:GetString() or "")
    local effURL = (custom ~= "") and custom or OTA_BASE_URLS[1]
    Log(string.format("Состояние: %s | применённая версия: %d | применено файлов (последний раз): %d | URL: %s",
        ZD_OTA.state, last, ZD_OTA.applied, effURL))
    if IsValid(ply) then
        ply:PrintMessage(HUD_PRINTTALK, "[OTA] Статус напечатан в консоль сервера (состояние: " .. ZD_OTA.state .. ", версия: " .. last .. ")")
    end
end)
