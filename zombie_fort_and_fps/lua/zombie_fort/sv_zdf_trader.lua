-- ============================================================================
-- ZDF — ТОРГОВЕЦ v23 (сервер): иногда ПОСЛЕ ОКОНЧАНИЯ ВОЛНЫ приезжает
-- торговец. Пока он на карте, в B-меню (или по E на нём) доступна закупка
-- ОРУЖИЯ (кроме HL2/gmod-шного). Без торговца — только патроны/снаряжение.
--   zdf_trader 1/0 (мастер-выкл), zdf_trader_chance 65 (% после волны),
--   zdf_trader_life 120 (сек). zdf_trader_spawn — призвать принудительно (админ).
-- ============================================================================
if not SERVER then return end

local cvOn   = CreateConVar("zdf_trader", "1", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Торговец после волны: 1 = вкл")
local cvCh   = CreateConVar("zdf_trader_chance", "65", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Шанс прибытия торговца после волны, %", 0, 100)
local cvLife = CreateConVar("zdf_trader_life", "120", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Сколько секунд торговец остаётся на карте", 15, 600)

local trader = nil

local function RemoveTrader(reason)
    if IsValid(trader) then trader:Remove() end
    trader = nil
    SetGlobalBool("ZDF_TraderHere", false)
    timer.Remove("ZDF_TraderExpire")
    if reason then
        for _, p in ipairs(player.GetAll()) do p:ChatPrint(reason) end
    end
end

-- поиск места: трассировка вокруг игроков + проверка свободного места под
-- модель (навмешель НЕ обязателен — на картах без нава тоже работает)
local function FindSpot()
    local bases = {}
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then bases[#bases + 1] = p:GetPos() end
    end
    if #bases == 0 then return nil end

    for _ = 1, 24 do
        local base = bases[math.random(#bases)]
        local ang = math.rad(math.random(0, 359))
        local dist = math.random(350, 750)
        local probe = base + Vector(math.cos(ang) * dist, math.sin(ang) * dist, 128)
        local tr = util.TraceLine({ start = probe, endpos = probe - Vector(0, 0, 420), mask = MASK_SOLID_BRUSHONLY })
        if tr.Hit and not tr.StartSolid then
            local pos = tr.HitPos + Vector(0, 0, 4)
            local hull = util.TraceHull({
                start = pos + Vector(0, 0, 2), endpos = pos + Vector(0, 0, 80),
                mins = Vector(-16, -16, -2), maxs = Vector(16, 16, 2), mask = MASK_SOLID_BRUSHONLY,
            })
            if not hull.Hit and not hull.StartSolid then return pos, base end
        end
    end

    -- fallback: навмешель вокруг игроков
    if navmesh and navmesh.IsLoaded and navmesh.IsLoaded() then
        local areas = navmesh.Find(bases[math.random(#bases)], 900, 100, 100)
        for _, a in ipairs(areas or {}) do
            if a and not a:IsUnderwater() then
                local c = a:GetCenter() + Vector(0, 0, 8)
                local hull = util.TraceHull({
                    start = c, endpos = c + Vector(0, 0, 78),
                    mins = Vector(-16, -16, -2), maxs = Vector(16, 16, 2), mask = MASK_SOLID_BRUSHONLY,
                })
                if not hull.Hit and not hull.StartSolid then return c, bases[1] end
            end
        end
    end
    return nil
end

local function SpawnTrader()
    if not cvOn:GetBool() then return end
    if IsValid(trader) then return end
    local pos, base = FindSpot()
    if not pos then
        print("[ZDF] Торговец: не нашёл свободное место рядом с игроками (пропуск)")
        return
    end
    local ent = ents.Create("ent_zdf_trader")
    if not IsValid(ent) then
        print("[ZDF] Торговец: ents.Create('ent_zdf_trader') вернул NULL — проверь cl_init.lua энтити!")
        return
    end
    ent:SetPos(pos)
    ent:SetAngles(Angle(0, (base - pos):Angle().yaw, 0))
    ent:Spawn()
    ent:Activate()
    trader = ent
    SetGlobalBool("ZDF_TraderHere", true)

    local life = cvLife:GetInt()
    ent._zdfExpire = CurTime() + life
    for _, p in ipairs(player.GetAll()) do
        p:ChatPrint("🛒 ТОРГОВЕЦ ПРИБЫЛ! Оружие — в B-меню и по [E] на торговце. Уедет через " .. life .. " сек!")
        p:EmitSound("ambient/levels/prison/radio_random4.wav", 62, 130, 0.8)
    end

    timer.Create("ZDF_TraderExpire", life, 1, function()
        RemoveTrader("🛒 Торговец уехал. Патроны/снаряжение — в B-меню всегда, оружие — ждём следующей волны.")
    end)
end

-- прибытие: ПОСЛЕ окончания волны с шансом
hook.Add("ZDF_WaveCompleted", "ZDF_TraderArrive", function()
    if not cvOn:GetBool() then return end
    if math.random(100) <= cvCh:GetInt() then
        timer.Simple(6, SpawnTrader)
    end
end)

-- принудительный призыв (админ/серверная консоль)
concommand.Add("zdf_trader_spawn", function(p)
    if IsValid(p) and not p:IsAdmin() then p:ChatPrint("Только для админов.") return end
    SpawnTrader()
    if IsValid(p) then
        if IsValid(trader) then p:ChatPrint("[Торговец] Призван принудительно.")
        else p:ChatPrint("[Торговец] Не нашёл место рядом с игроками — попробуй ещё раз.") end
    end
end)

-- страховка: торговец пропал — сброс флага
hook.Add("EntityRemoved", "ZDF_TraderGone", function(e)
    if e == trader then
        trader = nil
        SetGlobalBool("ZDF_TraderHere", false)
        timer.Remove("ZDF_TraderExpire")
    end
end)

hook.Add("PostCleanupMap", "ZDF_TraderCleanup", function() RemoveTrader() end)

print("[ZDF] sv_zdf_trader.lua v23: торговец после волны (zdf_trader_chance 65, zdf_trader_spawn — форс)")
