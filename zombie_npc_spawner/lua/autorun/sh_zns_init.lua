ZNS = ZNS or {}
ZNS.Version = "1.0.0"

-- Replicated Global AI & Spawner ConVars
CreateConVar("zns_spawners_master",    "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Master ON/OFF switch for all ZNS NPC spawners (1 = enabled, 0 = paused)", 0, 1)
CreateConVar("zns_always_know_player", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "NPCs always know where the player is and pathfind across the map (1/0)", 0, 1)
CreateConVar("zns_pathing_mode",       "2", FCVAR_ARCHIVE + FCVAR_REPLICATED, "0 = Vanilla AI, 1 = Memory Only, 2 = Full Smart Navmesh/Waypoint Pathing + Anti-Stuck", 0, 2)
CreateConVar("zns_affect_all_npcs",    "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Apply 'Always Know Player' pathing to ALL hostile NPCs on map, not just spawner NPCs", 0, 1)
CreateConVar("zns_npc_break_forts",    "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Allow hunting zombies to claw/damage barricades & doors blocking their path", 0, 1)
CreateConVar("zns_global_max_npcs",    "25", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Global maximum alive spawned NPCs across the whole map to protect FPS", 1, 120)

--Built-in NPC Presets & Weapon Loadouts
ZNS.Presets = {
    {
        id = "zombies_mix",
        name = "Микс всех Зомби HL2 (Обычные + Быстрые + Ядовитые)",
        classes = { "npc_zombie", "npc_zombie", "npc_fastzombie", "npc_poisonzombie", "npc_headcrab_fast" },
        weapons = {}
    },
    {
        id = "npc_zombie",
        name = "Обычный Зомби (npc_zombie)",
        classes = { "npc_zombie" },
        weapons = {}
    },
    {
        id = "npc_fastzombie",
        name = "Быстрый Зомби (npc_fastzombie)",
        classes = { "npc_fastzombie" },
        weapons = {}
    },
    {
        id = "npc_poisonzombie",
        name = "Ядовитый Зомби-Танк (npc_poisonzombie)",
        classes = { "npc_poisonzombie" },
        weapons = {}
    },
    {
        id = "headcrabs_mix",
        name = "Стая Хедкрабов (Обычные + Быстрые + Чёрные)",
        classes = { "npc_headcrab", "npc_headcrab_fast", "npc_headcrab_black" },
        weapons = {}
    },
    {
        id = "antlions",
        name = "Муравьиные Львы (npc_antlion)",
        classes = { "npc_antlion" },
        weapons = {}
    },
    {
        id = "antlion_guard",
        name = "Босс: Страж Муравьиных Львов (npc_antlionguard)",
        classes = { "npc_antlionguard" },
        weapons = {}
    },
    {
        id = "combine_squad",
        name = "Отряд Солдат Альянса (с автоматами и дробовиками)",
        classes = { "npc_combine_s" },
        weapons = { "weapon_smg1", "weapon_ar2", "weapon_shotgun" }
    },
    {
        id = "metropolice_squad",
        name = "Отряд ГО / Метрокопов (с ПП и пистолетами)",
        classes = { "npc_metropolice" },
        weapons = { "weapon_pistol", "weapon_smg1", "weapon_stunstick" }
    },
}

ZNS.PresetById = {}
for _, p in ipairs(ZNS.Presets) do
    ZNS.PresetById[p.id] = p
end

function ZNS.CanManage(ply)
    if not IsValid(ply) then return true end
    if game.SinglePlayer() then return true end
    return ply:IsAdmin() or ply:IsSuperAdmin()
end

function ZNS.GetPresetDisplayName(npcSpec)
    npcSpec = string.Trim(tostring(npcSpec or "zombies_mix"))
    if ZNS.PresetById[npcSpec] then
        return ZNS.PresetById[npcSpec].name
    end
    local npcList = list.Get("NPC")
    if npcList and npcList[npcSpec] and npcList[npcSpec].Name then
        return npcList[npcSpec].Name .. " (" .. npcSpec .. ")"
    end
    return npcSpec
end

if SERVER then
    util.AddNetworkString("ZNS_OpenSpawnerConfig")
    util.AddNetworkString("ZNS_ApplySpawnerConfig")
    util.AddNetworkString("ZNS_BroadcastSpawnerConfig")
    util.AddNetworkString("ZNS_CopySpawnerToClient")
    util.AddNetworkString("ZNS_OpenControlBoard")
    util.AddNetworkString("ZNS_GlobalAction")
    util.AddNetworkString("ZNS_Notify")

    AddCSLuaFile("zombie_spawner/cl_zns_toggle_ads.lua")
    AddCSLuaFile("zombie_spawner/cl_zns_menus.lua")

    include("zombie_spawner/sv_zns_ai_director.lua")

    function ZNS.Notify(ply, msg, kind)
        if not IsValid(ply) then return end
        net.Start("ZNS_Notify")
            net.WriteString(tostring(msg or ""))
            net.WriteUInt(tonumber(kind) or 0, 3)
        net.Send(ply)
    end
else
    surface.CreateFont("ZNS_UI_Title", {
        font = "Roboto",
        size = 21,
        weight = 800,
        antialias = true,
        extended = true
    })
    surface.CreateFont("ZNS_UI_Body", {
        font = "Roboto",
        size = 16,
        weight = 600,
        antialias = true,
        extended = true
    })
    surface.CreateFont("ZNS_UI_Small", {
        font = "Roboto",
        size = 14,
        weight = 500,
        antialias = true,
        extended = true
    })

    net.Receive("ZNS_Notify", function()
        local msg = net.ReadString()
        local kind = net.ReadUInt(3)
        notification.AddLegacy("[NPC Spawner] " .. msg, kind, 4)
        surface.PlaySound("buttons/button15.wav")
    end)

    include("zombie_spawner/cl_zns_toggle_ads.lua")
    include("zombie_spawner/cl_zns_menus.lua")
end
