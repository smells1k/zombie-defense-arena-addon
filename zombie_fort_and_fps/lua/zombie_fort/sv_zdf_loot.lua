-- ============================================================================
-- ZDF — ЛУТ И ВОЗДУШНЫЕ ДРОПЫ (сервер)
-- НАЗЕМНЫЕ ЯЩИКИ = ЛУТ: сундуки zdl по всей карте, внутри припасы/деньги/
-- патроны, ОРУЖИЕ ОЧЕНЬ РЕДКО (режим "ground" каталога zdl).
-- ВОЗДУШНЫЙ ДРОП С НЕБА: каждые ~2.5 мин и после КАЖДОЙ волны — ящик на
-- парашюте падает с неба в случайную точку карты, внутри ОРУЖИЕ с высокой
-- вероятностью + деньги/патроны (режим "airdrop"). Всем игрокам чат-оповещение.
--   zdf_loot 1/0, zdf_loot_count N (наземные, по умолчанию 20),
--   zdf_airdrop_interval N (сек, 150), zdf_loot_spawn (форс-добор)
-- ============================================================================
if not SERVER then return end

local cvOn      = CreateConVar("zdf_loot", "1", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Ящики-лут по карте: 1 = вкл")
local cvCount   = CreateConVar("zdf_loot_count", "20", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Сколько НАЗЕМНЫХ ящиков держать на карте", 0, 100)
local cvDropInt = CreateConVar("zdf_airdrop_interval", "150", { FCVAR_ARCHIVE, FCVAR_NOTIFY }, "Интервал воздушных дропов, сек", 30, 900)

local groundChests = {}
local airdrops = {}   -- сундуки, ещё летящие с неба

local CHEST_MODELS = {
    "models/items/item_item_crate.mdl",
    "models/props_junk/wood_crate001a.mdl",
    "models/items/ammocrate_smg1.mdl",
}

local function RandomGroundPoint(minDistToPlayers)
    if navmesh and navmesh.IsLoaded and navmesh.IsLoaded() then
        local areas = navmesh.GetAllNavAreas and navmesh.GetAllNavAreas() or {}
        for _ = 1, 80 do
            local a = areas[math.random(#areas or 1)]
            if a and not a:IsUnderwater() then
                local c = a:GetCenter()
                local ok = true
                for _, p in ipairs(player.GetAll()) do
                    if IsValid(p) and p:Alive() and p:GetPos():DistToSqr(c) < (minDistToPlayers * minDistToPlayers) then ok = false break end
                end
                if ok then return c + Vector(0, 0, 8) end
            end
        end
    end
    local plys = {}
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then plys[#plys + 1] = p end
    end
    if #plys == 0 then return nil end
    local base = plys[math.random(#plys)]:GetPos()
    for _ = 1, 16 do
        local ang = math.rad(math.random(0, 359))
        local dist = math.random(minDistToPlayers, minDistToPlayers + 1800)
        local probe = base + Vector(math.cos(ang) * dist, math.sin(ang) * dist, 200)
        local tr = util.TraceLine({ start = probe, endpos = probe - Vector(0, 0, 700), mask = MASK_SOLID_BRUSHONLY })
        if tr.Hit and not tr.StartSolid then return tr.HitPos + Vector(0, 0, 8) end
    end
    return nil
end

local function AliveCount(list)
    local n = 0
    for i = #list, 1, -1 do
        local e = list[i]
        if IsValid(e) and e:GetIsReady() then n = n + 1
        else table.remove(list, i) end
    end
    return n
end

local function SpawnGroundChest()
    local pos = RandomGroundPoint(450)
    if not pos then return false end
    local ent = ents.Create("ent_zd_loot_chest")
    if not IsValid(ent) then return false end
    ent.PresetModel = CHEST_MODELS[math.random(#CHEST_MODELS)]
    ent.PresetLootMode = "ground"  -- припасы/деньги, оружие очень редко
    ent.PresetCount = 3
    ent.PresetRespawn = 150
    ent:SetPos(pos)
    ent:SetAngles(Angle(0, math.random(0, 359), 0))
    ent:Spawn()
    ent:Activate()
    groundChests[#groundChests + 1] = ent
    return true
end

local function TopUpGround()
    if not cvOn:GetBool() then return end
    local have = AliveCount(groundChests)
    local want = cvCount:GetInt()
    local tries = 0
    while have < want and tries < want * 2 do
        if SpawnGroundChest() then have = have + 1 end
        tries = tries + 1
    end
end

-- ---------------------------------------------------- ВОЗДУШНЫЙ ДРОП --------
local function SpawnAirdrop()
    local pos = RandomGroundPoint(600)
    if not pos then return end
    local ent = ents.Create("ent_zd_loot_chest")
    if not IsValid(ent) then return end
    ent.PresetModel = "models/items/ammocrate_ar2.mdl"
    ent.PresetLootMode = "airdrop"  -- ОРУЖИЕ с высокой вероятностью
    ent.PresetCount = 4
    ent.PresetRespawn = 90
    ent:SetPos(pos + Vector(0, 0, 1100))
    ent:SetAngles(Angle(0, math.random(0, 359), 0))
    ent:Spawn()
    ent:Activate()

    -- парашют: физика падения с ограничением вертикальной скорости
    local phys = ent:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(true)
        phys:Wake()
        phys:SetVelocity(Vector(0, 0, -60))
    end
    ent._zdfIsAirdrop = true
    ent._zdfDropStart = CurTime()
    airdrops[#airdrops + 1] = ent

    for _, p in ipairs(player.GetAll()) do
        p:ChatPrint("📦 ВОЗДУШНЫЙ ДРОП СБРОШЕН! Ящик на парашюте летит в случайную точку — внутри оружие!")
        p:EmitSound("ambient/levels/citadel/portal_beam_shoot5.wav", 60, 140, 0.7)
    end
end

-- контроллер парашютов: мягкая скорость падения, при касании земли — фиксация
hook.Add("Think", "ZDF_AirdropParachute", function()
    if #airdrops == 0 then return end
    for i = #airdrops, 1, -1 do
        local e = airdrops[i]
        if not IsValid(e) then table.remove(airdrops, i) continue end
        local phys = e:GetPhysicsObject()
        if not IsValid(phys) then table.remove(airdrops, i) continue end

        -- земля под ящиком?
        local tr = util.TraceLine({ start = e:GetPos(), endpos = e:GetPos() - Vector(0, 0, 46), mask = MASK_SOLID_BRUSHONLY, filter = e })
        if tr.Hit or CurTime() - (e._zdfDropStart or 0) > 45 then
            -- приземлился: фиксируем, дым, звук
            phys:EnableMotion(false)
            table.remove(airdrops, i)
            local ed = EffectData()
            ed:SetOrigin(e:GetPos())
            util.Effect("GlassImpact", ed, true, true)
            e:EmitSound("physics/metal/metal_barrel_impact_hard3.wav", 78, 90, 1)
            for _, p in ipairs(player.GetAll()) do
                if p:GetPos():DistToSqr(e:GetPos()) < (2200 * 2200) then
                    p:EmitSound("ambient/levels/prison/radio_random2.wav", 62, 120, 0.7)
                end
            end
        else
            -- медленное падение на «парашюте»
            local vel = phys:GetVelocity()
            if vel.z < -140 then
                phys:SetVelocity(Vector(vel.x * 0.3, vel.y * 0.3, -140))
            elseif vel.z > -40 then
                phys:SetVelocity(Vector(0, 0, -70))
            end
        end
    end
end)

-- наземные сундуки тоже не должны дрейфовать (стабильность)
hook.Add("InitPostEntity", "ZDF_LootInitial", function()
    timer.Simple(8, TopUpGround)
    timer.Simple(20, SpawnAirdrop)
end)

-- гарантированный дроп после КАЖДОЙ волны + добор ящиков
hook.Add("ZDF_WaveCompleted", "ZDF_LootOnWave", function()
    if not cvOn:GetBool() then return end
    timer.Simple(4, function()
        SpawnAirdrop()
        TopUpGround()
    end)
end)

timer.Create("ZDF_LootTopUp", 60, 0, TopUpGround)
timer.Create("ZDF_AirdropTimer", cvDropInt:GetInt(), 0, function()
    if cvOn:GetBool() then SpawnAirdrop() end
end)

concommand.Add("zdf_loot_spawn", function(p)
    TopUpGround()
    SpawnAirdrop()
    if IsValid(p) then p:ChatPrint("[Лут] Добор ящиков выполнен, воздушный дроп сброшен. На карте наземных: " .. AliveCount(groundChests)) end
end)

print("[ZDF] sv_zdf_loot.lua загружен: ящики-лут по карте + воздушные дропы с оружием")
