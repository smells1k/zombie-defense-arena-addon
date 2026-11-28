-- ============================================================================
-- ZDF — ЛУТ v23 (переделан по жалобам «давай по новой»)
-- НАЗЕМНЫЕ ЯЩИКИ = ЛУТ: НЕМНОГО сундуков по карте (у земли, не на крышах),
--   внутри ДЕНЬГИ / ПАТРОНЫ / МЕДИЦИНА; оружие ОЧЕНЬ редко (~8%).
-- ВОЗДУШНЫЙ ДРОП: ВИДИМЫЙ ПАРАШЮТ (большой баллон над ящиком), падает НЕ
--   при каждой волне (шансы ниже), вскрывается ЛОМАЯСЬ: E или расстрел →
--   содержимое высыпается на землю, ящик исчезает. Оружие в дропе
--   гарантировано. Деньги из дропа сразу идут открывшему/ближайшему.
-- Конвары: zdf_loot 1/0, zdf_loot_count 8 (по умолчанию 8, было 20),
--   zdf_airdrop 1/0, zdf_airdrop_interval 240, zdf_airdrop_chance 45,
--   zdf_airdrop_wave_chance 50, zdf_loot_spawn (форс: добор + дроп).
-- ============================================================================
if not SERVER then return end

local cvOn       = CreateConVar("zdf_loot", "1", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Наземные ящики-лут: 1 = вкл")
local cvCount    = CreateConVar("zdf_loot_count", "8", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Сколько наземных ящиков держать на карте", 1, 40)
local cvDrop     = CreateConVar("zdf_airdrop", "1", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Воздушные дропы с парашютом", 0, 1)
local cvDropInt  = CreateConVar("zdf_airdrop_interval", "240", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Минимум секунд между случайными дропами", 60, 3600)
local cvDropCh   = CreateConVar("zdf_airdrop_chance", "45", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Шанс % случайного дропа по таймеру", 0, 100)
local cvDropWave = CreateConVar("zdf_airdrop_wave_chance", "50", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Шанс % дропа после волны", 0, 100)

local groundChests = {}
local flying = {}          -- сундуки, ещё летящие с парашютом
local lastAirdrop = 0

local GROUND_MODELS = {
    "models/items/item_item_crate.mdl",
    "models/props_junk/wood_crate001a.mdl",
    "models/items/ammocrate_buckshot.mdl",
}

-- --------------------------------------------------------- ТОЧКИ СПАВНА -----
-- кандидаты: навмешель + точки вокруг игроков; КРЫШИ режем по высоте
local function CollectCandidates(probes)
    local cands = {}
    if navmesh and navmesh.IsLoaded and navmesh.IsLoaded() then
        local areas = navmesh.GetAllNavAreas()
        if areas and #areas > 0 then
            for _ = 1, probes do
                local a = areas[math.random(#areas)]
                if a and not a:IsUnderwater() then
                    local c = a:GetCenter() + Vector(0, 0, 8)
                    local tr = util.TraceLine({ start = c + Vector(0, 0, 64), endpos = c - Vector(0, 0, 160), mask = MASK_SOLID_BRUSHONLY })
                    if tr.Hit then cands[#cands + 1] = tr.HitPos + Vector(0, 0, 8) end
                end
            end
        end
    end
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then
            for _ = 1, 3 do
                local ang = math.rad(math.random(0, 359))
                local dist = math.random(450, 1400)
                local probe = p:GetPos() + Vector(math.cos(ang) * dist, math.sin(ang) * dist, 160)
                local tr = util.TraceLine({ start = probe, endpos = probe - Vector(0, 0, 420), mask = MASK_SOLID_BRUSHONLY })
                if tr.Hit and not tr.StartSolid then cands[#cands + 1] = tr.HitPos + Vector(0, 0, 8) end
            end
        end
    end
    -- чем НИЖЕ точка, тем лучше: отбрасываем верхние ~35% (крыши/балконы)
    table.sort(cands, function(a, b) return a.z < b.z end)
    local keep = math.max(1, math.floor(#cands * 0.65))
    local out = {}
    for i = 1, math.min(keep, #cands) do out[#out + 1] = cands[i] end
    return out
end

local function TooCloseToChests(pos, minDist)
    for _, e in ipairs(groundChests) do
        if IsValid(e) and e:GetPos():DistToSqr(pos) < (minDist * minDist) then return true end
    end
    return false
end

local function SpawnGroundChest()
    local cands = CollectCandidates(24)
    if #cands == 0 then return false end
    for _ = 1, 14 do
        local pos = cands[math.random(#cands)]
        if pos and not TooCloseToChests(pos, 600) then
            local ent = ents.Create("ent_zd_loot_chest")
            if not IsValid(ent) then return false end
            ent.PresetModel = GROUND_MODELS[math.random(#GROUND_MODELS)]
            ent.PresetLootMode = "ground"    -- деньги/патроны/медицина, оружие ~8%
            ent.PresetCount = 3
            ent.PresetRespawn = 180
            ent:SetPos(pos)
            ent:SetAngles(Angle(0, math.random(0, 359), 0))
            ent:Spawn()
            ent:Activate()
            groundChests[#groundChests + 1] = ent
            return true
        end
    end
    return false
end

local function AliveGround()
    local n = 0
    for i = #groundChests, 1, -1 do
        local e = groundChests[i]
        if IsValid(e) and not e.MarkedForDeletion then n = n + 1
        else table.remove(groundChests, i) end
    end
    return n
end

local function TopUpGround()
    if not cvOn:GetBool() then return end
    local want = cvCount:GetInt()
    local tries = 0
    while AliveGround() < want and tries < want * 3 do
        SpawnGroundChest()
        tries = tries + 1
    end
end

-- ------------------------------------------------------- ВОЗДУШНЫЙ ДРОП -----
local CHUTE_MODEL = "models/maxofs2d/balloon_classic.mdl"

local function BreakAirdropCrate(e, spill)
    if not IsValid(e) or e.ZDF_Broken then return end
    e.ZDF_Broken = true
    e:SetIsReady(false)
    -- содержимое высыпается на землю (деньги сразу уйдут ближайшему игроку)
    if spill ~= false and e.ChestItems and #e.ChestItems > 0 then
        e:DropLootInWorld(nil)
    end
    if IsValid(e.ZDF_Chute) then e.ZDF_Chute:Remove() end
    local ed = EffectData()
    ed:SetOrigin(e:GetPos() + Vector(0, 0, 10))
    util.Effect("GlassImpact", ed, true, true)
    e:EmitSound("physics/wood/wood_crate_break2.wav", 80, 100, 1)
    e:Remove()
end

-- ящик дропа МОЖНО РАССТРЕЛЯТЬ: HP 120, при смерти лут высыпается
hook.Add("EntityTakeDamage", "ZDF_AirdropBreak", function(e, dmg)
    if not IsValid(e) or not e.ZDF_AirdropCrate then return end
    e.ZDF_AirdropHP = (e.ZDF_AirdropHP or 120) - dmg:GetDamage()
    if e.ZDF_AirdropHP <= 0 then
        BreakAirdropCrate(e)
    end
    return true
end)

local function SpawnAirdrop()
    if not cvDrop:GetBool() then return end
    local target
    local bases = {}
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then bases[#bases + 1] = p:GetPos() end
    end
    if #bases > 0 then
        local base = bases[math.random(#bases)]
        for _ = 1, 10 do
            local ang = math.rad(math.random(0, 359))
            local dist = math.random(400, 1100)
            local probe = base + Vector(math.cos(ang) * dist, math.sin(ang) * dist, 160)
            local tr = util.TraceLine({ start = probe, endpos = probe - Vector(0, 0, 420), mask = MASK_SOLID_BRUSHONLY })
            if tr.Hit and not tr.StartSolid then target = tr.HitPos break end
        end
        if not target then target = base end
    else
        target = Vector(0, 0, 0)
    end

    local ent = ents.Create("ent_zd_loot_chest")
    if not IsValid(ent) then return end
    ent.PresetModel = "models/items/ammocrate_ar2.mdl"
    ent.PresetLootMode = "airdrop"    -- ОРУЖИЕ гарантированно + деньги/патроны
    ent.PresetCount = 4
    ent.PresetRespawn = 180
    ent:SetPos(target + Vector(0, 0, 1100))
    ent:SetAngles(Angle(0, math.random(0, 359), 0))
    ent:Spawn()
    ent:Activate()

    ent.ZDF_AirdropCrate = true
    ent.ZDF_AirdropHP = 120
    ent:SetWorldDropMode(true)        -- E = содержимое высыпается, ящик ломается
    -- НИКАКИХ «перезарядок»: вскрылся/опустел → сломался и исчез
    ent.BeginCooldown = function(self) BreakAirdropCrate(self) end

    local phys = ent:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(true)
        phys:Wake()
        phys:SetVelocity(Vector(0, 0, -70))
    end

    -- ВИДИМЫЙ ПАРАШЮТ: большой баллон над ящиком
    local chute = ents.Create("prop_dynamic")
    if IsValid(chute) then
        chute:SetModel(CHUTE_MODEL)
        chute:SetPos(ent:GetPos() + Vector(0, 0, 62))
        chute:SetParent(ent)
        chute:Spawn()
        chute:SetModelScale(3.2, 0)
        ent.ZDF_Chute = chute
    end

    flying[#flying + 1] = ent

    for _, p in ipairs(player.GetAll()) do
        p:ChatPrint("📦 ВОЗДУШНЫЙ ДРОП! Ящик на парашюте — внутри оружие. Вскрой [E] или расстреляй!")
        p:EmitSound("ambient/levels/citadel/portal_beam_shoot5.wav", 60, 140, 0.7)
    end
end

-- полёт: медленное падение, при касании земли — фиксация + лопаем парашют
hook.Add("Think", "ZDF_AirdropFly", function()
    if #flying == 0 then return end
    for i = #flying, 1, -1 do
        local e = flying[i]
        if not IsValid(e) then table.remove(flying, i) continue end
        local phys = e:GetPhysicsObject()
        if not IsValid(phys) then table.remove(flying, i) continue end
        phys:Wake()
        local vel = phys:GetVelocity()
        if vel.z > -40 then phys:SetVelocity(Vector(0, 0, -70)) end

        local tr = util.TraceLine({ start = e:GetPos(), endpos = e:GetPos() - Vector(0, 0, 46), mask = MASK_SOLID_BRUSHONLY, filter = e })
        if tr.Hit then
            table.remove(flying, i)
            phys:EnableMotion(false)
            if IsValid(e.ZDF_Chute) then
                e.ZDF_Chute:Remove()
                e.ZDF_Chute = nil
            end
            local ed = EffectData()
            ed:SetOrigin(e:GetPos())
            util.Effect("GlassImpact", ed, true, true)
            e:EmitSound("physics/metal/metal_barrel_impact_hard3.wav", 78, 90, 1)
            for _, p in ipairs(player.GetAll()) do
                if p:GetPos():DistToSqr(e:GetPos()) < (2500 * 2500) then
                    p:ChatPrint("📦 Дроп приземлился неподалёку — ищи баллон-парашют!")
                end
            end
        end
    end
end)

-- ---------------------------------------------------------------- ХУКИ ------
hook.Add("InitPostEntity", "ZDF_LootInitial", function()
    lastAirdrop = CurTime()
    timer.Simple(8, TopUpGround)
end)

-- после волны: добор ящиков; дроп ТОЛЬКО с шансом (было: гарантированно)
hook.Add("ZDF_WaveCompleted", "ZDF_LootOnWave", function()
    timer.Simple(4, function()
        TopUpGround()
        if cvDrop:GetBool() and math.random(100) <= cvDropWave:GetInt() then
            SpawnAirdrop()
        end
    end)
end)

-- случайные дропы: проверка раз в 30 сек (интервал + шанс)
timer.Create("ZDF_AirdropTimer", 30, 0, function()
    if not cvDrop:GetBool() then return end
    if CurTime() - lastAirdrop < cvDropInt:GetInt() then return end
    lastAirdrop = CurTime()
    if math.random(100) <= cvDropCh:GetInt() then SpawnAirdrop() end
end)

timer.Create("ZDF_LootTopUp", 90, 0, TopUpGround)

hook.Add("PostCleanupMap", "ZDF_LootCleanup", function()
    groundChests = {}
    flying = {}
end)

concommand.Add("zdf_loot_spawn", function(p)
    TopUpGround()
    SpawnAirdrop()
    if IsValid(p) then p:ChatPrint("[Лут] Наземных ящиков: " .. AliveGround() .. ". Воздушный дроп сброшен принудительно.") end
end)

print("[ZDF] sv_zdf_loot.lua v23: немного ящиков у земли + дроп на видимом парашюте, ломается при вскрытии")
