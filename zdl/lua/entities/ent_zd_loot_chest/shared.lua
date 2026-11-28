ENT.Type            = "anim"
ENT.Base            = "base_gmodentity"
ENT.PrintName       = "Сундук Лута (Тир 1 — Старт)"
ENT.Author          = "Zombie Defense"
ENT.Category        = "Zombie Defense"
ENT.Spawnable       = true
ENT.AdminOnly       = false
ENT.RenderGroup     = RENDERGROUP_BOTH
ENT.IsZDLootChest   = true

ENT.PresetLootMode  = "tier1"
ENT.PresetModel     = "models/items/ammocrate_smg1.mdl"
ENT.PresetRespawn   = 45
ENT.PresetCount     = 3

function ENT:SetupDataTables()
    self:NetworkVar("String", 0, "LootMode")
    self:NetworkVar("Float",  0, "RespawnDelay")
    self:NetworkVar("Float",  1, "NextRespawnTime")
    self:NetworkVar("Int",    0, "ItemCount")
    self:NetworkVar("Bool",   0, "IsReady")
    self:NetworkVar("Bool",   1, "IsOpened")
    self:NetworkVar("Bool",   2, "WorldDropMode")
end

-- Register convenient Q-Menu Chest Presets right under "Zombie Defense"!
local PRESET_CHESTS = {
    { class = "ent_zd_chest_tier2", name = "Сундук Лута (Тир 2 — Военный)",  mode = "tier2", mdl = "models/items/ammocrate_ar2.mdl",      resp = 60, cnt = 3 },
    { class = "ent_zd_chest_tier3", name = "Сундук Лута (Тир 3 — Элитный)",  mode = "tier3", mdl = "models/items/ammocrate_grenade.mdl",  resp = 90, cnt = 3 },
    { class = "ent_zd_chest_med",   name = "Медицинский Сундук",             mode = "med",   mdl = "models/items/item_item_crate.mdl",    resp = 45, cnt = 3 },
    { class = "ent_zd_chest_ammo",  name = "Сундук Боеприпасов",             mode = "ammo",  mdl = "models/items/ammocrate_buckshot.mdl", resp = 35, cnt = 3 },
}

for _, p in ipairs(PRESET_CHESTS) do
    scripted_ents.Register({
        Type           = "anim",
        Base           = "ent_zd_loot_chest",
        PrintName      = p.name,
        Category       = "Zombie Defense",
        Spawnable      = true,
        AdminOnly      = false,
        RenderGroup    = RENDERGROUP_BOTH,
        IsZDLootChest  = true,
        PresetLootMode = p.mode,
        PresetModel    = p.mdl,
        PresetRespawn  = p.resp,
        PresetCount    = p.cnt,
    }, p.class)
end
