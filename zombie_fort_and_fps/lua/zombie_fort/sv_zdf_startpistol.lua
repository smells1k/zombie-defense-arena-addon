-- ============================================================================
-- ZDF — ВЫБОР СТАРТОВОГО ПИСТОЛЕТА (сервер): при первом спавне игроку
-- открывается меню, где он выбирает ЛЮБОЙ пистолет из загруженных аддонов
-- (M9K и др.), из каталога CS:S и «Стража». Выбор бесплатный, сохраняется
-- и применяется на каждом спавне. Сменить: zdf_startpistol (меню),
-- zdf_startpistol_reset (сброс), zdf_startpistol_list (список в чат).
-- ============================================================================
if not SERVER then return end

util.AddNetworkString("ZDF_StartPistolMenu")
util.AddNetworkString("ZDF_StartPistolPick")

local picks = {}
local fPath = "zdf_startpistols.txt"
if file.Exists(fPath, "DATA") then
    picks = util.JSONToTable(file.Read(fPath, "DATA") or "") or {}
end

local function Persist()
    file.Write(fPath, util.TableToJSON(picks, true))
end

local function IsPistolClass(cls)
    if cls == "weapon_zdf_pistol" then return true end
    if CSS_CFG and CSS_CFG.Items then
        for _, item in pairs(CSS_CFG.Items) do
            if item.class == cls and item.category == "pistols" then return true end
        end
    end
    local sw = weapons.GetStored(cls)
    if not sw then return false end
    if ZDF.BuyTierOf then return ZDF.BuyTierOf(sw, cls) == "pistol" end
    return false
end

local function OfferMenu(ply)
    if IsValid(ply) then
        net.Start("ZDF_StartPistolMenu")
        net.Send(ply)
    end
end

hook.Add("PostPlayerSpawn", "ZDF_StartPistolGive", function(ply)
    if not IsValid(ply) then return end
    timer.Simple(0.2, function()
        if not IsValid(ply) or not ply:Alive() then return end
        local sid = ply:SteamID64()
        local cls = sid and picks[sid] or nil
        if cls and weapons.GetStored(cls) then
            if not ply:HasWeapon(cls) then
                ply:Give(cls)
                local w = ply:GetWeapon(cls)
                if IsValid(w) and w:GetPrimaryAmmoType() and w:GetPrimaryAmmoType() >= 0 then
                    local clip = tonumber(w.Primary and w.Primary.ClipSize) or 18
                    ply:GiveAmmo(clip * 5, w:GetPrimaryAmmoType(), true)
                end
            end
        else
            -- ещё не выбрал: ДЕФОЛТ глок/юсп из CS:S (совет игрока), меню не навязываем
            local def = "weapon_css_glock"
            if not weapons.GetStored(def) then def = "weapon_css_usp" end
            if not weapons.GetStored(def) then def = "weapon_zdf_pistol" end
            if not ply:HasWeapon(def) then
                ply:Give(def)
                local w = ply:GetWeapon(def)
                if IsValid(w) and w:GetPrimaryAmmoType() and w:GetPrimaryAmmoType() >= 0 then
                    local clip = tonumber(w.Primary and w.Primary.ClipSize) or 18
                    ply:GiveAmmo(clip * 5, w:GetPrimaryAmmoType(), true)
                end
            end
            if not ply._zdfPistolHinted then
                ply._zdfPistolHinted = true
                ply:ChatPrint("[Пистолет] Выдан дефолтный Glock. Сменить стартовый пистолет на любой из аддонов: zdf_startpistol")
            end
        end
    end)
end)

net.Receive("ZDF_StartPistolPick", function(_, ply)
    if not IsValid(ply) then return end
    local cls = net.ReadString()
    if not weapons.GetStored(cls) then ply:ChatPrint("[Пистолет] Класс не найден: " .. cls) return end
    if not IsPistolClass(cls) then ply:ChatPrint("[Пистолет] Это не пистолет: " .. cls) return end
    local sid = ply:SteamID64()
    if not sid then return end
    picks[sid] = cls
    Persist()
    -- заменить временный пистолет выбранным прямо сейчас
    if ply:HasWeapon("weapon_zdf_pistol") and cls ~= "weapon_zdf_pistol" then ply:StripWeapon("weapon_zdf_pistol") end
    if not ply:HasWeapon(cls) then
        ply:Give(cls)
        local w = ply:GetWeapon(cls)
        if IsValid(w) and w:GetPrimaryAmmoType() and w:GetPrimaryAmmoType() >= 0 then
            local clip = tonumber(w.Primary and w.Primary.ClipSize) or 18
            ply:GiveAmmo(clip * 5, w:GetPrimaryAmmoType(), true)
        end
    end
    ply:ChatPrint("[Пистолет] Стартовый пистолет: " .. (weapons.GetStored(cls).PrintName or cls) .. " (сменить: zdf_startpistol)")
end)

concommand.Add("zdf_startpistol", function(p)
    if IsValid(p) then OfferMenu(p) end
end, nil, "Открыть меню выбора стартового пистолета")

concommand.Add("zdf_startpistol_reset", function(p)
    local sid = p and p.SteamID64 and p:SteamID64()
    if sid then picks[sid] = nil Persist() end
    if IsValid(p) then p:ChatPrint("[Пистолет] Сброшено — при следующем спавне предложат выбрать.") end
end)

concommand.Add("zdf_startpistol_list", function(p)
    if not IsValid(p) then return end
    p:ChatPrint("[Пистолет] Доступные стартовые пистолеты:")
    for _, w in ipairs(weapons.GetList()) do
        local cls = w.ClassName
        if cls and weapons.GetStored(cls) and IsPistolClass(cls) then
            local sw = weapons.GetStored(cls)
            p:ChatPrint("  " .. cls .. " — " .. (sw.PrintName or ""))
        end
    end
end)

print("[ZDF] sv_zdf_startpistol.lua загружен: выбор стартового пистолета (zdf_startpistol)")
