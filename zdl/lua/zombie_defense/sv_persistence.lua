ZD = ZD or {}
ZD.Persistence = ZD.Persistence or {}

local DATA_DIR = "zombie_defense"
local cvAutoLoad = CreateConVar("zd_autoload_map", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Auto-load saved Zombie Defense spawners & chests on map start.", 0, 1)

local function GetMapFile()
    file.CreateDir(DATA_DIR)
    local mapName = string.lower(game.GetMap() or "default")
    return DATA_DIR .. "/" .. mapName .. ".json"
end

function ZD.Persistence.SaveCurrentMap()
    local payload = {
        version = 1,
        map = game.GetMap(),
        spawners = {},
        chests = {}
    }

    for _, ent in ipairs(ents.FindByClass("ent_zd_weapon_spawner")) do
        if IsValid(ent) then
            table.insert(payload.spawners, {
                pos = ent:GetPos(),
                ang = ent:GetAngles(),
                weaponClass = ent:GetWeaponClass(),
                respawnTime = ent:GetRespawnDelay(),
                extraMags = ent:GetExtraMags(),
                touchPickup = ent:GetTouchPickup(),
                padStyle = ent:GetPadStyle(),
                paidMode = ent:GetPaidMode(),
                weaponPrice = ent:GetWeaponPrice(),
                rolledPrice = ent:GetRolledPrice(),
                categoryLabel = ent:GetCategoryLabel(),
                rerollEachCD = ent:GetRerollEachCD(),
            })
        end
    end

    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) and ent.IsZDLootChest then
            table.insert(payload.chests, {
                class = ent:GetClass(),
                pos = ent:GetPos(),
                ang = ent:GetAngles(),
                model = ent:GetModel(),
                lootMode = ent:GetLootMode(),
                itemCount = ent:GetItemCount(),
                respawnTime = ent:GetRespawnDelay(),
                worldDrop = ent:GetWorldDropMode(),
                customPool = ent.CustomPoolCSV or "",
            })
        end
    end

    file.Write(GetMapFile(), util.TableToJSON(payload, true))
    return #payload.spawners, #payload.chests
end

function ZD.Persistence.ClearMapEntities()
    local removed = 0
    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) and (ent:GetClass() == "ent_zd_weapon_spawner" or ent.IsZDLootChest) then
            ent:Remove()
            removed = removed + 1
        end
    end
    return removed
end

function ZD.Persistence.LoadCurrentMap(clearExisting)
    local path = GetMapFile()
    if not file.Exists(path, "DATA") then return 0, 0, false end

    local raw = file.Read(path, "DATA")
    local data = raw and util.JSONToTable(raw)
    if not istable(data) then return 0, 0, false end

    if clearExisting ~= false then
        ZD.Persistence.ClearMapEntities()
    end

    local sCount, cCount = 0, 0
    for _, s in ipairs(data.spawners or {}) do
        local ent = ents.Create("ent_zd_weapon_spawner")
        if IsValid(ent) then
            ent:SetPos(Vector(s.pos.x or s.pos[1] or 0, s.pos.y or s.pos[2] or 0, s.pos.z or s.pos[3] or 0))
            ent:SetAngles(Angle(s.ang.p or s.ang[1] or 0, s.ang.y or s.ang[2] or 0, s.ang.r or s.ang[3] or 0))
            ent:Spawn()
            ent:ConfigureSpawner(s.weaponClass, s.respawnTime, s.extraMags, s.touchPickup, s.padStyle, s.paidMode, s.weaponPrice, s.rerollEachCD)
            if tonumber(s.rolledPrice) and tonumber(s.rolledPrice) > 0 and (tonumber(s.weaponPrice) or 0) <= 0 then
                ent:SetRolledPrice(math.floor(tonumber(s.rolledPrice)))
            end
            if s.categoryLabel and s.categoryLabel ~= "" then
                ent:SetCategoryLabel(tostring(s.categoryLabel))
            end
            sCount = sCount + 1
        end
    end

    for _, c in ipairs(data.chests or {}) do
        local ent = ents.Create("ent_zd_loot_chest")
        if IsValid(ent) then
            ent:SetPos(Vector(c.pos.x or c.pos[1] or 0, c.pos.y or c.pos[2] or 0, c.pos.z or c.pos[3] or 0))
            ent:SetAngles(Angle(c.ang.p or c.ang[1] or 0, c.ang.y or c.ang[2] or 0, c.ang.r or c.ang[3] or 0))
            if c.model and c.model ~= "" then
                ent.InitialChestModel = c.model
            end
            ent:Spawn()
            ent:ConfigureChest(c.model, c.lootMode, c.itemCount, c.respawnTime, c.worldDrop, c.customPool)
            cCount = cCount + 1
        end
    end

    return sCount, cCount, true
end

function ZD.Persistence.ForceRespawnAll()
    local n = 0
    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) then
            if ent:GetClass() == "ent_zd_weapon_spawner" and ent.ForceReady then
                ent:ForceReady()
                n = n + 1
            elseif ent.IsZDLootChest and ent.RefillChest then
                ent:RefillChest()
                n = n + 1
            end
        end
    end
    return n
end

hook.Add("InitPostEntity", "ZD_AutoLoadMapSetup", function()
    if not cvAutoLoad:GetBool() then return end
    timer.Simple(1.5, function()
        if cvAutoLoad:GetBool() then
            ZD.Persistence.LoadCurrentMap(true)
        end
    end)
end)

hook.Add("PostCleanupMap", "ZD_ReloadAfterCleanup", function()
    if not cvAutoLoad:GetBool() then return end
    timer.Simple(0.25, function()
        if cvAutoLoad:GetBool() then
            ZD.Persistence.LoadCurrentMap(false)
        end
    end)
end)

net.Receive("ZD_PersistenceAction", function(_, ply)
    if not ZD.CanManage(ply) then
        ZD.Notify(ply, "Только для администратора!", 1)
        return
    end

    local act = net.ReadString()
    if act == "save" then
        local sc, cc = ZD.Persistence.SaveCurrentMap()
        ZD.Notify(ply, string.format("Сохранено для карты %s: %d спавнеров, %d сундуков.", game.GetMap(), sc, cc), 0)
    elseif act == "load" then
        local sc, cc, ok = ZD.Persistence.LoadCurrentMap(true)
        if ok then
            ZD.Notify(ply, string.format("Загружено: %d спавнеров, %d сундуков.", sc, cc), 0)
        else
            ZD.Notify(ply, "Для этой карты ещё нет сохранения.", 1)
        end
    elseif act == "clear" then
        local rem = ZD.Persistence.ClearMapEntities()
        ZD.Notify(ply, string.format("Удалено объектов с карты: %d.", rem), 0)
    elseif act == "delete_save" then
        local p = GetMapFile()
        if file.Exists(p, "DATA") then file.Delete(p) end
        ZD.Notify(ply, "Файл сохранения этой карты удалён.", 0)
    elseif act == "respawn_all" then
        local n = ZD.Persistence.ForceRespawnAll()
        ZD.Notify(ply, string.format("Мгновенно перезаряжено точек/сундуков: %d.", n), 0)
    end
end)
