-- ============================================================================
-- ZDF HOTFIX PATCHES — сохраняемое состояние энтити + восстановление после
-- загрузки сохранений (gm_save).
--
-- Проблема: GMod при сохранении/загрузке карты НЕ сохраняет NW-переменные
-- (запас склада, топливо генератора, владелец постройки) и Lua-таймеры.
-- После загрузки сейва: склады пустые (турели нечем кормить), генераторы
-- без топлива, постройки без владельцев.
--
-- Файл идемпотентен: подключается и при обычном старте (sh_zdf_init.lua),
-- и через OTA-хотфикс (повторное выполнение безопасно).
-- ============================================================================

if not SERVER then return end

-- Сохраняемые классы и их NW-переменные
local PERSIST = {
    ent_zdf_autoturret      = { owner = true },
    ent_zdf_heavyturret     = { owner = true },
    ent_zdf_supply_depot    = { owner = true, stock   = { "ZDF_Stock",   "Int",   0  } },
    ent_zdf_generator       = { owner = true, fuel    = { "ZDF_Fuel",    "Float", 0  },
                                genon  = { "ZDF_GenOn",   "Bool",  true },
                                poweroff = { "ZDF_PowerOff", "Bool", false } },
    ent_zdf_solid_wall      = { owner = true },
    ent_zdf_window_wall     = { owner = true },
    ent_zdf_bunker_door     = { owner = true },
    ent_zdf_floodlight      = { owner = true },
    ent_zdf_electric_trap   = { owner = true },
    ent_zdf_ammo_crate      = { owner = true },
    ent_zdf_turret_terminal = { owner = true },
    ent_zdf_supply_pc       = { owner = true },
}

local OWNER_CLASS = { ent_zdf_autoturret = true, ent_zdf_heavyturret = true, ent_zdf_supply_depot = true,
    ent_zdf_generator = true, ent_zdf_solid_wall = true, ent_zdf_window_wall = true, ent_zdf_bunker_door = true,
    ent_zdf_floodlight = true, ent_zdf_electric_trap = true, ent_zdf_ammo_crate = true,
    ent_zdf_turret_terminal = true, ent_zdf_supply_pc = true }

hook.Add("PreEntityCopy", "ZDF_PersistNW_Save", function(ent)
    if not IsValid(ent) then return end
    local cls = ent:GetClass()
    if not OWNER_CLASS[cls] then return end
    local info = {
        owner     = ent:GetNWString("ZDF_OwnerID", ""),
        ownerName = ent:GetNWString("ZDF_OwnerName", ""),
    }
    local spec = PERSIST[cls]
    if spec then
        for key, def in pairs(spec) do
            if key ~= "owner" and type(def) == "table" then
                if def[2] == "Int" then info[key] = ent:GetNWInt(def[1], def[3])
                elseif def[2] == "Float" then info[key] = ent:GetNWFloat(def[1], def[3])
                elseif def[2] == "Bool" then info[key] = ent:GetNWBool(def[1], def[3]) end
            end
        end
    end
    duplicator.StoreEntityModifier(ent, "ZDFPersist", info)
end)

hook.Add("PostEntityPaste", "ZDF_PersistNW_Restore", function(ply, ent, created)
    if not IsValid(ent) or not ent.ZDFPersist then return end
    local info = ent.ZDFPersist
    if info.owner and info.owner ~= "" then
        ent:SetNWString("ZDF_OwnerID", info.owner)
        ent:SetNWString("ZDF_OwnerName", info.ownerName or "")
    end
    local spec = PERSIST[ent:GetClass()]
    if spec then
        for key, def in pairs(spec) do
            if key ~= "owner" and type(def) == "table" and info[key] ~= nil then
                ent["SetNW" .. def[2]](ent, def[1], info[key])
            end
        end
    end
end)

-- Восстановление поведения энтити после загрузки сохранения.
-- Патчи применяются после регистрации всех энтити; при OTA-хотфиксе
-- (когда InitPostEntity уже прошёл) — по таймеру чуть ниже.
local function ApplyHotfixPatches()
    local function patch(class, fn)
        local stored = scripted_ents.GetStored(class)
        if stored and stored.t then fn(stored.t) end
    end

    -- ТУРЕЛЬ: завершение перезарядки, прерванной сохранением, + рестарт таймеров
    patch("ent_zdf_autoturret", function(T)
        function T:OnRestore()
            local rt = ZDF.GetRT(self)
            rt.nextShotAt = 0
            rt.nextScanAt = 0
            rt.lastThinkAt = nil
            rt.nextDamageSparkAt = nil
            if self:GetReloadEndTime() > 0 then
                if not self:GetIsBroken() then
                    rt.pendingReloadFill = false
                    rt.reloadStage = 0
                    self:SetAmmoCount(self:GetMaxAmmoCount())
                    self:EmitSound("weapons/ar2/ar2_reload_push.wav", 76, 100, 0.95)
                end
                self:SetReloadEndTime(0)
            end
            if rt.pendingReloadFill == nil then rt.pendingReloadFill = false end
            self:SetLastFireTime(0)
            if ZDF and ZDF.Siege and ZDF.Siege.EnsureTimers then
                ZDF.Siege.EnsureTimers()
            end
            if self:GetMaxStructHP() <= 0 then
                local mhp = self.DefaultTurretHP or 1400
                self:SetMaxStructHP(mhp)
                self:SetStructHP(mhp)
            end
            self:SetUseType(SIMPLE_USE)
            if self.EnsureZDFCollisions then self:EnsureZDFCollisions(true) end
            self:NextThink(CurTime())
        end
    end)

    -- СКЛАД И ГЕНЕРАТОР: рестарт серверных таймеров (автозаряд турелей и пр.)
    patch("ent_zdf_supply_depot", function(T)
        function T:OnRestore()
            if self.EnsureZDFCollisions then self:EnsureZDFCollisions(true) end
            self:SetUseType(SIMPLE_USE)
            if ZDF and ZDF.Siege and ZDF.Siege.EnsureTimers then ZDF.Siege.EnsureTimers() end
        end
    end)
    patch("ent_zdf_generator", function(T)
        function T:OnRestore()
            if self.EnsureZDFCollisions then self:EnsureZDFCollisions(true) end
            self:SetUseType(SIMPLE_USE)
            if ZDF and ZDF.Siege and ZDF.Siege.EnsureTimers then ZDF.Siege.EnsureTimers() end
        end
    end)
end

-- При обычном старте — после InitPostEntity; при OTA-хотфиксе (карта уже
-- загружена и InitPostEntity давно прошёл) — применится по таймеру ниже.
-- Повторное применение безопасно: OnRestore просто переопределяется.
hook.Add("InitPostEntity", "ZDF_HotfixRestorePatches", ApplyHotfixPatches)
timer.Simple(0.5, ApplyHotfixPatches)

print("[ZDF] sv_zdf_hotfix_patches.lua загружен: сохранение NW-состояния построек + восстановление таймеров")
