-- ============================================================================
-- ZDF — ЛУТ ПО КАРТЕ (сервер): оружие и припасы разбросаны по земле везде.
--   zdf_loot 1/0        — вкл/выкл (по умолчанию ВКЛ)
--   zdf_loot_count N    — сколько предметов на карте (по умолчанию 32)
-- Спавн: после старта карты и добор каждую волну. Только НА ЗЕМЛЕ
-- (навмеш/рейкаст), не ближе 450u к игрокам. Подбирается клавишей E.
-- ============================================================================
if not SERVER then return end

local cvOn    = CreateConVar("zdf_loot", "1", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Разбросанный лут по карте: 1 = вкл")
local cvCount = CreateConVar("zdf_loot_count", "32", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Сколько предметов лута держать на карте", 0, 150)

local lootEnts = {}
local pool = nil

-- Взвешенный пул: чаще пистолеты/припасы/ножи, реже снайперки и пулемёты
local WEIGHTS = { pistol = 28, melee = 10, utility = 16, nade = 8, smg = 12, shotgun = 9, rifle = 10, mg = 4, sniper = 3 }

local function BuildPool()
    pool = { classes = {}, weights = {} }
    local bag = {}
    if not ZDF.BuyTierOf then return end
    for _, w in ipairs(weapons.GetList()) do
        local cls = w.ClassName
        if cls and w.Spawnable ~= false
            and cls ~= "weapon_base"
            and not string.find(cls, "^gmod_")
            and not string.find(cls, "^weapon_phys")
            and not string.find(cls, "_base$") then
            local sw = weapons.GetStored(cls)
            if sw then
                local tier = ZDF.BuyTierOf(sw, cls)
                -- в лут попадает только боевое оружие: без припасов и блок-листа
                if tier ~= "utility" and not (ZDF.BuyBlocked and ZDF.BuyBlocked(cls)) then
                    local wt = WEIGHTS[tier] or 5
                    bag[#bag + 1] = { cls = cls, wt = wt }
                end
            end
        end
    end
    pool.bag = bag
end

local function RandomClass()
    if not pool or not pool.bag then BuildPool() end
    if not pool.bag or #pool.bag == 0 then return nil end
    local total = 0
    for _, it in ipairs(pool.bag) do total = total + it.wt end
    local roll = math.random() * total
    for _, it in ipairs(pool.bag) do
        roll = roll - it.wt
        if roll <= 0 then return it.cls end
    end
    return pool.bag[#pool.bag].cls
end

-- Точка на земле: по навмешу карты, иначе рейкаст вокруг случайного игрока
local function GroundPoint()
    if navmesh and navmesh.IsLoaded and navmesh.IsLoaded() then
        local ok = {}
        local areas = navmesh.GetAllNavAreas and navmesh.GetAllNavAreas() or {}
        for i = 1, math.min(#areas, 900) do
            local a = areas[math.random(#areas)]
            if a and not a:IsUnderwater() then
                local c = a:GetCenter()
                ok[#ok + 1] = c + Vector(0, 0, 10)
                if #ok >= 60 then break end
            end
        end
        if #ok > 0 then return ok[math.random(#ok)] end
    end
    -- fallback: вокруг игроков
    local plys = {}
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then plys[#plys + 1] = p end
    end
    if #plys == 0 then return nil end
    local base = plys[math.random(#plys)]:GetPos()
    for _ = 1, 16 do
        local ang = math.rad(math.random(0, 359))
        local dist = math.random(500, 2400)
        local probe = base + Vector(math.cos(ang) * dist, math.sin(ang) * dist, 200)
        local tr = util.TraceLine({ start = probe, endpos = probe - Vector(0, 0, 600), mask = MASK_SOLID_BRUSHONLY })
        if tr.Hit and not tr.StartSolid then return tr.HitPos + Vector(0, 0, 10) end
    end
    return nil
end

local function AliveLootCount()
    local n = 0
    for i = #lootEnts, 1, -1 do
        local e = lootEnts[i]
        if IsValid(e) and not e:IsPlayerHolding() then n = n + 1
        else table.remove(lootEnts, i) end
    end
    return n
end

local function SpawnOne()
    local cls = RandomClass()
    if not cls then return false end
    local pos = GroundPoint()
    if not pos then return false end
    -- не в упор к игрокам
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() and p:GetPos():DistToSqr(pos) < (450 * 450) then return false end
    end
    local ent = ents.Create(cls)
    if not IsValid(ent) then return false end
    ent:SetPos(pos)
    ent:Spawn()
    ent:Activate()
    local phys = ent:GetPhysicsObject()
    if IsValid(phys) then phys:EnableMotion(false) end
    lootEnts[#lootEnts + 1] = ent
    return true
end

local function TopUp()
    if not cvOn:GetBool() then return end
    local want = cvCount:GetInt()
    local have = AliveLootCount()
    local tries = 0
    while have < want and tries < want * 3 do
        if SpawnOne() then have = have + 1 end
        tries = tries + 1
    end
end

hook.Add("InitPostEntity", "ZDF_LootInitial", function()
    timer.Simple(6, TopUp)
end)

-- добор при старте каждой волны (фаза prep) и раз в 40 сек
hook.Add("Tick", "ZDF_LootWaveWatch", function()
    local phase = GetGlobalString("ZDF_WavePhase", "off")
    if phase == "prep" and not lootEnts._waveDone then
        lootEnts._waveDone = true
        timer.Simple(3, TopUp)
    elseif phase ~= "prep" then
        lootEnts._waveDone = false
    end
end)

timer.Create("ZDF_LootTopUp", 40, 0, TopUp)

concommand.Add("zdf_loot_spawn", function(p)
    if not cvOn:GetBool() then p:ChatPrint("[Лут] выключен (zdf_loot 1)") return end
    TopUp()
    if IsValid(p) then p:ChatPrint("[Лут] Добор выполнен. На карте: " .. AliveLootCount()) end
end)

print("[ZDF] sv_zdf_loot.lua загружен: лут разбросан по карте (zdf_loot_count)")
