-- ============================================================================
-- ZDF — ТОРГОВЕЦ (сервер): иногда ПОСЛЕ ОКОНЧАНИЯ ВОЛНЫ к нам приезжает
-- торговец. Пока он на карте, в B-меню доступна закупка ОРУЖИЯ (кроме
-- HL2/gmod-шного). Без торговца — только патроны/припасы в B-меню.
--   Шанс прибытия: 65% после волны. Живёт 120 сек. Позиция: земля рядом
--   с игроками. E на торговце = открыть магазин.
-- ============================================================================
if not SERVER then return end

local cvChance = CreateConVar("zdf_trader_chance", "65", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Шанс прибытия торговца после волны, %", 0, 100)
local cvLife   = CreateConVar("zdf_trader_life", "120", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Сколько секунд торговец остаётся на карте", 15, 600)

local trader = nil

local function RemoveTrader(reason)
    if IsValid(trader) then trader:Remove() end
    trader = nil
    SetGlobalBool("ZDF_TraderHere", false)
    if reason then
        for _, p in ipairs(player.GetAll()) do p:ChatPrint(reason) end
    end
end

local function SpawnTrader()
    if IsValid(trader) then return end
    local plys = {}
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then plys[#plys + 1] = p end
    end
    if #plys == 0 then return end

    local base = plys[math.random(#plys)]:GetPos()
    local pos
    if navmesh and navmesh.IsLoaded and navmesh.IsLoaded() then
        local areas = navmesh.Find(base, 900, 200, 200)
        for _, a in ipairs(areas or {}) do
            if a and not a:IsUnderwater() then
                local c = a:GetCenter()
                if c:DistToSqr(base) > (300 * 300) then pos = c + Vector(0, 0, 8) break end
            end
        end
    end
    if not pos then
        for _ = 1, 10 do
            local ang = math.rad(math.random(0, 359))
            local probe = base + Vector(math.cos(ang) * 500, math.sin(ang) * 500, 160)
            local tr = util.TraceLine({ start = probe, endpos = probe - Vector(0, 0, 500), mask = MASK_SOLID_BRUSHONLY })
            if tr.Hit then pos = tr.HitPos + Vector(0, 0, 8) break end
        end
    end
    if not pos then return end

    local ent = ents.Create("ent_zdf_trader")
    if not IsValid(ent) then return end
    ent:SetPos(pos)
    ent:SetAngles(Angle(0, (base - pos):Angle().yaw, 0))
    ent:Spawn()
    ent:Activate()
    trader = ent
    SetGlobalBool("ZDF_TraderHere", true)

    local life = cvLife:GetInt()
    ent._zdfExpire = CurTime() + life
    for _, p in ipairs(player.GetAll()) do
        p:ChatPrint("🛒 ТОРГОВЕЦ ПРИБЫЛ! Оружие доступно в B-меню и по E на торговце. Уедет через " .. life .. " сек!")
        p:EmitSound("ambient/levels/prison/radio_random4.wav", 62, 130, 0.8)
    end

    timer.Create("ZDF_TraderExpire", life, 1, function()
        RemoveTrader("🛒 Торговец уехал. Патроны/припасы — в B-меню, оружие — ждём следующей волны.")
    end)
end

-- прибытие: ПОСЛЕ окончания волны с шансом
hook.Add("ZDF_WaveCompleted", "ZDF_TraderArrive", function()
    if math.random(100) <= cvChance:GetInt() then
        timer.Simple(6, SpawnTrader)
    end
end)

-- страховка: торговец пропал (карта сменилась/краш) — сброс флага
hook.Add("EntityRemoved", "ZDF_TraderGone", function(e)
    if e == trader then
        trader = nil
        SetGlobalBool("ZDF_TraderHere", false)
        timer.Remove("ZDF_TraderExpire")
    end
end)

hook.Add("PostCleanupMap", "ZDF_TraderCleanup", function() RemoveTrader() end)

print("[ZDF] sv_zdf_trader.lua загружен: торговец после волны (zdf_trader_chance)")
