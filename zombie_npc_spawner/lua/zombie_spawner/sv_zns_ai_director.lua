ZNS = ZNS or {}
ZNS.AI = ZNS.AI or {}
ZNS.Persistence = ZNS.Persistence or {}

local cvMaster     = GetConVar("zns_spawners_master")
local cvAlwaysKnow = GetConVar("zns_always_know_player")
local cvPathMode   = GetConVar("zns_pathing_mode")
local cvAffectAll  = GetConVar("zns_affect_all_npcs")
local cvBreakForts = GetConVar("zns_npc_break_forts")
local cvGlobalMax  = GetConVar("zns_global_max_npcs")
local cvAutoLoad   = CreateConVar("zns_autoload_map", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Auto-load saved ZNS NPC spawners on map start", 0, 1)

local FRIENDLY_CLASSES = {
    npc_citizen    = true,
    npc_alyx       = true,
    npc_barney     = true,
    npc_kleiner    = true,
    npc_eli        = true,
    npc_mossman    = true,
    npc_vortigaunt = true,
    npc_monk       = true,
    npc_dog        = true,
    npc_magnusson  = true,
    npc_fisherman  = true,
    npc_bullseye   = true,
    generic_actor  = true,
}

function ZNS.AI.CountAllSpawnedNPCs()
    local n = 0
    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) and ent._znsSpawned and ent:Health() > 0 then
            n = n + 1
        end
    end
    return n
end

function ZNS.AI.CanSpawnMoreGlobal()
    local cap = cvGlobalMax and cvGlobalMax:GetInt() or 25
    return ZNS.AI.CountAllSpawnedNPCs() < cap
end

function ZNS.AI.ClearAllSpawnedNPCs(killAllHostile)
    local removed = 0
    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) and (ent._znsSpawned or (killAllHostile and (ent:IsNPC() or ent:IsNextBot()) and not FRIENDLY_CLASSES[string.lower(ent:GetClass() or "")])) then
            ent:Remove()
            removed = removed + 1
        end
    end
    return removed
end

local function FindClosestTargetPlayer(fromPos)
    if GetConVar("ai_ignoreplayers") and GetConVar("ai_ignoreplayers"):GetBool() then
        return nil
    end
    local bestPly, bestDistSqr = nil, math.huge
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:Alive() and not ply:IsFlagSet(FL_NOTARGET) then
            local d2 = fromPos:DistToSqr(ply:GetPos())
            if d2 < bestDistSqr then
                bestDistSqr = d2
                bestPly = ply
            end
        end
    end
    return bestPly, bestDistSqr
end

-- Compute a smart intermediate navigation step (~380u) toward targetPos using Navmesh if available, else whisker steering
local function ComputeSmartStepPos(npc, npcPos, targetPos)
    -- 1. Try GMod CNavArea neighbors (works great on gm_construct & navmeshed maps to go around walls/doors!)
    if navmesh and navmesh.IsLoaded and navmesh.IsLoaded() then
        local curArea = navmesh.GetNearestNavArea(npcPos, false, 400, false, true)
        if IsValid(curArea) then
            local bestCenter = nil
            local bestScore = npcPos:DistToSqr(targetPos)
            for _, adj in ipairs(curArea:GetAdjacentAreas() or {}) do
                if IsValid(adj) then
                    local c = adj:GetClosestPointOnArea(targetPos)
                    -- Check step height isn't a sheer cliff up
                    if (c.z - npcPos.z) <= 52 then
                        local d2 = c:DistToSqr(targetPos)
                        if d2 < bestScore then
                            bestScore = d2
                            bestCenter = adj:GetCenter()
                        end
                    end
                end
            end
            if bestCenter then
                return bestCenter
            end
        end
    end

    -- 2. Whisker-ray obstacle avoidance fallback (steers cleanly around walls even on maps with zero navmesh!)
    local flatDir = Vector(targetPos.x - npcPos.x, targetPos.y - npcPos.y, 0)
    if flatDir:LengthSqr() < 100 then return targetPos end
    local baseYaw = flatDir:Angle().y
    local stepDist = math.min(380, flatDir:Length())

    local testOffsets = { 0, 38, -38, 75, -75, 115, -115 }
    for _, yawOff in ipairs(testOffsets) do
        local dir = Angle(0, baseYaw + yawOff, 0):Forward()
        local tr = util.TraceHull({
            start  = npcPos + Vector(0, 0, 18),
            endpos = npcPos + Vector(0, 0, 18) + dir * stepDist,
            mins   = Vector(-14, -14, 0),
            maxs   = Vector( 14,  14, 46),
            filter = npc,
            mask   = MASK_NPCSOLID
        })
        if tr.Fraction > 0.65 then
            local groundTr = util.TraceLine({
                start  = tr.HitPos + Vector(0, 0, 24),
                endpos = tr.HitPos - Vector(0, 0, 180),
                filter = npc,
                mask   = MASK_NPCSOLID_BRUSHONLY
            })
            return groundTr.Hit and groundTr.HitPos or tr.HitPos
        end
    end

    return targetPos
end

local lastAlwaysKnowState = true

timer.Create("ZNS_AIDirectorTick", 0.8, 0, function()
    if GetConVar("ai_disabled") and GetConVar("ai_disabled"):GetBool() then return end

    local alwaysKnow = cvAlwaysKnow and cvAlwaysKnow:GetBool()
    local pathMode   = cvPathMode and cvPathMode:GetInt() or 2
    local affectAll  = cvAffectAll and cvAffectAll:GetBool()
    local breakForts = cvBreakForts and cvBreakForts:GetBool()

    -- If the user just turned OFF "Always Know Where I Am", clear remote enemy memory once!
    if lastAlwaysKnowState and not alwaysKnow then
        for _, ent in ipairs(ents.GetAll()) do
            if IsValid(ent) and ent:IsNPC() and (ent._znsSpawned or affectAll) then
                local ene = ent:GetEnemy()
                if IsValid(ene) and not ent:Visible(ene) and ent.ClearEnemyMemory then
                    ent:ClearEnemyMemory()
                    ent:SetEnemy(NULL)
                end
            end
        end
    end
    lastAlwaysKnowState = alwaysKnow

    if not alwaysKnow or pathMode <= 0 then return end

    local now = CurTime()
    for _, npc in ipairs(ents.GetAll()) do
        if IsValid(npc) and (npc:IsNPC() or npc:IsNextBot()) and npc:Health() > 0 then
            local cls = string.lower(npc:GetClass() or "")
            local eligible = npc._znsSpawned or (affectAll and not FRIENDLY_CLASSES[cls])
            if eligible then
                local npcPos = npc:GetPos()
                local targetPly, distSqr = FindClosestTargetPlayer(npcPos)
                if IsValid(targetPly) then
                    local plyPos = targetPly:GetPos()

                    -- Update target for both Source CAI_BaseNPC and NextBot/VJ/DrGBase
                    if npc.SetEnemy then
                        npc:SetEnemy(targetPly)
                    end
                    if npc:IsNextBot() then
                        npc.Enemy = targetPly
                    elseif npc:IsNPC() then
                        if npc.UpdateEnemyMemory then
                            npc:UpdateEnemyMemory(targetPly, plyPos)
                        end

                        -- Check if a ZDF Fortification (bunker door / window wall) is blocking right in front of the zombie!
                        local hitFort = nil
                        if breakForts then
                            local dirToPly = (plyPos - npcPos)
                            dirToPly.z = 0
                            dirToPly:Normalize()
                            local ftr = util.TraceHull({
                                start  = npcPos + Vector(0, 0, 14),
                                endpos = npcPos + Vector(0, 0, 14) + dirToPly * 56,
                                mins   = Vector(-12, -12, 0),
                                maxs   = Vector( 12,  12, 48),
                                filter = npc,
                                mask   = MASK_NPCSOLID
                            })
                            if IsValid(ftr.Entity) and ftr.Entity.IsZDFortification and ftr.Entity.GetStructHP then
                                hitFort = ftr.Entity
                            end
                        end

                        if (npc._znsNextBash or 0) > now + 5 then npc._znsNextBash = 0 end
                        if (npc._znsNextPathCmd or 0) > now + 5 then npc._znsNextPathCmd = 0 end

                        if IsValid(hitFort) then
                            if now >= (npc._znsNextBash or 0) then
                                npc._znsNextBash = now + 1.25
                                if npc.SetSchedule then
                                    npc:SetSchedule(SCHED_MELEE_ATTACK1)
                                end
                                local dmg = DamageInfo()
                                dmg:SetAttacker(npc)
                                dmg:SetInflictor(npc)
                                dmg:SetDamage(20)
                                dmg:SetDamageType(DMG_SLASH)
                                hitFort:TakeDamageInfo(dmg)
                                npc:EmitSound("npc/zombie/claw_strike" .. math.random(1, 3) .. ".wav", 72, math.random(95, 105), 0.85)
                            end
                        elseif pathMode >= 2 then
                            local hasLOS = npc:Visible(targetPly)
                            -- Only drive waypoint pathing when far (> 250u) or obstructed by walls,
                            -- so close-range melee swings / gunfire NEVER get interrupted!
                            if (distSqr > (250 * 250) or not hasLOS) and now >= (npc._znsNextPathCmd or 0) then
                                npc._znsNextPathCmd = now + 1.75

                                -- Unstuck steering (NEVER use SetPos — walk around obstacles cleanly via AI schedule!)
                                local unstuckDetour = nil
                                if npc._znsLastPos and npcPos:DistToSqr(npc._znsLastPos) < (14 * 14) then
                                    npc._znsStuckTicks = (npc._znsStuckTicks or 0) + 1
                                    if npc._znsStuckTicks >= 3 then
                                        npc._znsStuckTicks = 0
                                        local toPlyYaw = (plyPos - npcPos):Angle().y
                                        for _, angOff in ipairs({ 95, -95, 140, -140, 180 }) do
                                            local testDir = Angle(0, toPlyYaw + angOff, 0):Forward()
                                            local checkTr = util.TraceHull({
                                                start  = npcPos + Vector(0, 0, 14),
                                                endpos = npcPos + Vector(0, 0, 14) + testDir * 140,
                                                mins   = Vector(-16, -16, 0),
                                                maxs   = Vector( 16,  16, 56),
                                                filter = npc,
                                                mask   = MASK_NPCSOLID
                                            })
                                            if checkTr.Fraction > 0.55 then
                                                unstuckDetour = checkTr.HitPos
                                                break
                                            end
                                        end
                                    end
                                else
                                    npc._znsStuckTicks = 0
                                end
                                npc._znsLastPos = npcPos

                                if unstuckDetour then
                                    npc:SetLastPosition(unstuckDetour)
                                    npc:SetSchedule(SCHED_FORCED_GO_RUN)
                                elseif hasLOS and distSqr <= (950 * 950) then
                                    npc:SetSchedule(SCHED_CHASE_ENEMY)
                                else
                                    local stepPos = ComputeSmartStepPos(npc, npcPos, plyPos)
                                    npc:SetLastPosition(stepPos)
                                    npc:SetSchedule(SCHED_FORCED_GO_RUN)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- Map Persistence (Save / Load Spawners for the current map)
local SAVE_DIR = "zombie_npc_spawner"

local function GetMapSavePath()
    file.CreateDir(SAVE_DIR)
    return SAVE_DIR .. "/" .. string.lower(game.GetMap() or "default") .. ".json"
end

function ZNS.Persistence.SaveMap()
    local listOut = {}
    for _, ent in ipairs(ents.FindByClass("ent_zns_spawner")) do
        if IsValid(ent) then
            listOut[#listOut + 1] = {
                pos            = ent:GetPos(),
                ang            = ent:GetAngles(),
                enabled        = ent:GetSpawnerEnabled(),
                npcSpec        = ent:GetNPCSpec(),
                spawnInterval  = ent:GetSpawnInterval(),
                activeDuration = ent:GetActiveDuration(),
                waveCooldown   = ent:GetWaveCooldown(),
                startDelay     = ent:GetStartDelay(),
                batchCount     = ent:GetBatchCount(),
                maxAlive       = ent:GetMaxAlive(),
                spawnRadius    = ent:GetSpawnRadius(),
                padVisible     = ent:GetPadVisible(),
            }
        end
    end
    file.Write(GetMapSavePath(), util.TableToJSON({ map = game.GetMap(), spawners = listOut }, true))
    return #listOut
end

function ZNS.Persistence.LoadMap(clearExisting)
    local p = GetMapSavePath()
    if not file.Exists(p, "DATA") then return 0, false end
    local data = util.JSONToTable(file.Read(p, "DATA") or "")
    if not istable(data) or not istable(data.spawners) then return 0, false end

    if clearExisting ~= false then
        for _, e in ipairs(ents.FindByClass("ent_zns_spawner")) do
            if IsValid(e) then e:Remove() end
        end
    end

    local count = 0
    for _, s in ipairs(data.spawners) do
        local ent = ents.Create("ent_zns_spawner")
        if IsValid(ent) then
            ent:SetPos(Vector(s.pos.x or 0, s.pos.y or 0, s.pos.z or 0))
            ent:SetAngles(Angle(s.ang.p or 0, s.ang.y or 0, s.ang.r or 0))
            ent:Spawn()
            ent:Activate()
            ent:ApplyConfig(s)
            count = count + 1
        end
    end
    return count, true
end

hook.Add("InitPostEntity", "ZNS_AutoLoadSpawners", function()
    if not cvAutoLoad:GetBool() then return end
    timer.Simple(1.8, function()
        if cvAutoLoad:GetBool() then ZNS.Persistence.LoadMap(true) end
    end)
end)

-- Console Commands & Net Receivers for UI Controls
concommand.Add("zns_spawners_toggle", function(ply)
    if not ZNS.CanManage(ply) then return end
    local nextVal = cvMaster:GetBool() and "0" or "1"
    RunConsoleCommand("zns_spawners_master", nextVal)
    if IsValid(ply) then
        ZNS.Notify(ply, nextVal == "1" and "Все спавнеры НПС: ВКЛЮЧЕНЫ!" or "Все спавнеры НПС: ПАУЗА (ВЫКЛ)", 0)
    end
end)

concommand.Add("zns_hunt_toggle", function(ply)
    if not ZNS.CanManage(ply) then return end
    local nextVal = cvAlwaysKnow:GetBool() and "0" or "1"
    RunConsoleCommand("zns_always_know_player", nextVal)
    if IsValid(ply) then
        ZNS.Notify(ply, nextVal == "1" and "Охота НПС (всегда знают, где вы): ВКЛ!" or "Охота НПС: ВЫКЛ (обычное зрение)", 0)
    end
end)

concommand.Add("zns_kill_npcs", function(ply)
    if not ZNS.CanManage(ply) then return end
    local n = ZNS.AI.ClearAllSpawnedNPCs(true)
    if IsValid(ply) then
        ZNS.Notify(ply, string.format("Удалено враждебных НПС с карты: %d", n), 0)
    end
end)

net.Receive("ZNS_ApplySpawnerConfig", function(_, ply)
    if not ZNS.CanManage(ply) then return end
    local ent = net.ReadEntity()
    local cfg = net.ReadTable()
    if IsValid(ent) and ent:GetClass() == "ent_zns_spawner" and istable(cfg) then
        ent:ApplyConfig(cfg)
        ZNS.Notify(ply, "Настройки спавнера НПС сохранены!", 0)
    end
end)

net.Receive("ZNS_BroadcastSpawnerConfig", function(_, ply)
    if not ZNS.CanManage(ply) then
        ZNS.Notify(ply, "Доступно только администратору!", 1)
        return
    end

    local mode = net.ReadString()
    local cfg  = net.ReadTable()

    if mode == "set_auto_template" then
        local enableAuto = net.ReadBool()
        ply._znsAutoTemplate = (enableAuto and istable(cfg)) and cfg or nil
        return
    end

    if not istable(cfg) then return end

    if mode == "all" then
        local updated = 0
        for _, e in ipairs(ents.FindByClass("ent_zns_spawner")) do
            if IsValid(e) then
                e:ApplyConfig(cfg)
                updated = updated + 1
            end
        end
        ZNS.Notify(ply, string.format("Настройки разосланы на ВСЕ спавнеры карты (%d шт.)!", updated), 0)
    elseif mode == "selected" then
        local count = math.Clamp(net.ReadUInt(8), 0, 128)
        local updated = 0
        for _ = 1, count do
            local e = net.ReadEntity()
            if IsValid(e) and e:GetClass() == "ent_zns_spawner" then
                e:ApplyConfig(cfg)
                updated = updated + 1
            end
        end
        ZNS.Notify(ply, string.format("Настройки разосланы на выбранные спавнеры (%d шт.)!", updated), 0)
    end
end)

net.Receive("ZNS_GlobalAction", function(_, ply)
    if not ZNS.CanManage(ply) then
        ZNS.Notify(ply, "Доступно только администратору!", 1)
        return
    end

    local act = net.ReadString()
    if act == "toggle_master" then
        local nv = cvMaster:GetBool() and "0" or "1"
        RunConsoleCommand("zns_spawners_master", nv)
        ZNS.Notify(ply, nv == "1" and "Все спавнеры НПС ВКЛЮЧЕНЫ!" or "Все спавнеры НПС ВЫКЛЮЧЕНЫ!", 0)
    elseif act == "enable_all_pads" then
        local c = 0
        for _, e in ipairs(ents.FindByClass("ent_zns_spawner")) do
            if IsValid(e) then e:SetSpawnerState(true) c = c + 1 end
        end
        RunConsoleCommand("zns_spawners_master", "1")
        ZNS.Notify(ply, string.format("Запущено точек спавна: %d", c), 0)
    elseif act == "disable_all_pads" then
        local c = 0
        for _, e in ipairs(ents.FindByClass("ent_zns_spawner")) do
            if IsValid(e) then e:SetSpawnerState(false) c = c + 1 end
        end
        ZNS.Notify(ply, string.format("Выключено точек спавна: %d", c), 0)
    elseif act == "toggle_hunt" then
        local nv = cvAlwaysKnow:GetBool() and "0" or "1"
        RunConsoleCommand("zns_always_know_player", nv)
        ZNS.Notify(ply, nv == "1" and "Тумблер: НПС ВСЕГДА ЗНАЮТ ГДЕ ВЫ — ВКЛ!" or "Тумблер: НПС знают где вы — ВЫКЛ!", 0)
    elseif act == "set_path_mode" then
        local mode = math.Clamp(net.ReadUInt(2), 0, 2)
        RunConsoleCommand("zns_pathing_mode", tostring(mode))
        if mode > 0 then RunConsoleCommand("zns_always_know_player", "1") end
    elseif act == "set_break_forts" then
        local b = net.ReadBool()
        RunConsoleCommand("zns_npc_break_forts", b and "1" or "0")
    elseif act == "set_global_max" then
        local m = math.Clamp(net.ReadUInt(8), 1, 120)
        RunConsoleCommand("zns_global_max_npcs", tostring(m))
    elseif act == "kill_npcs" then
        local n = ZNS.AI.ClearAllSpawnedNPCs(true)
        ZNS.Notify(ply, string.format("Очищено враждебных НПС: %d", n), 0)
    elseif act == "save_map" then
        local n = ZNS.Persistence.SaveMap()
        ZNS.Notify(ply, string.format("Сохранено спавнеров для карты %s: %d", game.GetMap(), n), 0)
    elseif act == "load_map" then
        local n, ok = ZNS.Persistence.LoadMap(true)
        ZNS.Notify(ply, ok and string.format("Загружено спавнеров: %d", n) or "Для этой карты ещё нет сохранения.", ok and 0 or 1)
    elseif act == "clear_spawners" then
        local c = 0
        for _, e in ipairs(ents.FindByClass("ent_zns_spawner")) do
            if IsValid(e) then e:Remove() c = c + 1 end
        end
        ZNS.Notify(ply, string.format("Удалено спавнеров с карты: %d", c), 0)
    end
end)
