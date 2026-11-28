ZD = ZD or {}
ZD.Version = "1.3.0"

CreateConVar("zd_spawners_paid_all", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Global toggle: force ALL weapon spawners to require $ purchase + cooldown.", 0, 1)

if SERVER then
    util.AddNetworkString("ZD_OpenChestUI")
    util.AddNetworkString("ZD_TakeChestItem")
    util.AddNetworkString("ZD_PersistenceAction")
    util.AddNetworkString("ZD_Notify")
    util.AddNetworkString("ZD_OpenSpawnerQuickCfg")
    util.AddNetworkString("ZD_ApplySpawnerQuickCfg")

    AddCSLuaFile("zombie_defense/sh_loot_catalog.lua")
    AddCSLuaFile("zombie_defense/cl_chest_ui.lua")
end

include("zombie_defense/sh_loot_catalog.lua")

if SERVER then
    include("zombie_defense/sv_persistence.lua")
else
    include("zombie_defense/cl_chest_ui.lua")
end

function ZD.CanManage(ply)
    if not IsValid(ply) then return true end
    if game.SinglePlayer() then return true end
    return ply:IsAdmin() or ply:IsSuperAdmin()
end

-- ============================================================================
-- v1.3: Elevated RANDOMIZED prices by weapon category (rounded to $10).
-- When a spawner's manual WeaponPrice == 0, a random price is rolled inside
-- the category bracket and stored in NetworkVar Int(3, "RolledPrice").
-- ============================================================================
ZD.WeaponCategories = {
    { id = "melee",     label = "Ближний бой",            min = 40,  max = 130 },
    { id = "pistol",    label = "Пистолеты",              min = 90,  max = 190 },
    { id = "revolver",  label = "Револьверы / Магнумы",   min = 190, max = 340 },
    { id = "smg",       label = "Пистолеты-пулемёты",     min = 190, max = 360 },
    { id = "shotgun",   label = "Дробовики",              min = 230, max = 440 },
    { id = "rifle",     label = "Штурмовые винтовки",     min = 320, max = 620 },
    { id = "lmg",       label = "Пулемёты",               min = 480, max = 880 },
    { id = "sniper",    label = "Снайперские винтовки",   min = 450, max = 950 },
    { id = "explosive", label = "Взрывчатка и гранаты",   min = 130, max = 380 },
    { id = "launcher",  label = "Гранатомёты и РПГ",      min = 580, max = 1250 },
    { id = "supply",    label = "Снаряжение",             min = 40,  max = 160 },
    { id = "other",     label = "Оружие",                 min = 160, max = 480 },
}
local CAT_BY_ID = {}
for _, c in ipairs(ZD.WeaponCategories) do CAT_BY_ID[c.id] = c end

local HL2_CAT = {
    weapon_crowbar = "melee", weapon_stunstick = "melee",
    weapon_pistol = "pistol", weapon_357 = "revolver", weapon_smg1 = "smg",
    weapon_shotgun = "shotgun", weapon_ar2 = "rifle", weapon_crossbow = "sniper",
    weapon_frag = "explosive", weapon_slam = "explosive", weapon_rpg = "launcher",
}

local function HasAny(low, keys)
    for _, k in ipairs(keys) do
        if string.find(low, k, 1, true) then return true end
    end
    return false
end

function ZD.GetCategoryForClass(cls)
    local low = string.lower(tostring(cls or ""))
    if low == "" then return CAT_BY_ID.other end
    if HL2_CAT[low] then return CAT_BY_ID[HL2_CAT[low]] end
    -- Supply / non-weapon items
    if string.sub(low, 1, 5) == "item_" or low == "zd_universal_ammo" or string.sub(low, 1, 7) == "cu_med:" then
        return CAT_BY_ID.supply
    end
    -- Order matters: launchers & explosives BEFORE generic grenade/rifle checks
    if HasAny(low, { "rpg", "rocket", "launcher", "grenadelauncher", "m79", "thumper", "bazooka", "panzer", "javelin", "at4", "missile", "gauss", "gl_", "grenade_launcher" }) then
        return CAT_BY_ID.launcher
    end
    if HasAny(low, { "frag", "grenade", "slam", "satchel", "c4", "mine", "dynamite", "breach", "charge", "detonator", "thermite", "molotov" }) then
        return CAT_BY_ID.explosive
    end
    if HasAny(low, { "sniper", "awp", "barrett", "svd", "mosin", "kar98", "intervention", "m82", "l96", "frf2", "scout", "ssg08", "crossbow", "bow" }) then
        return CAT_BY_ID.sniper
    end
    if HasAny(low, { "lmg", "m249", "minigun", "negev", "rpk", "m60", "pkp", "machinegun", "machine_gun", "para", "m240", "mg_" }) then
        return CAT_BY_ID.lmg
    end
    if HasAny(low, { "357", "revolver", "python", "magnum", "rhino", "mateba", "judge", "taurus", "chiappa", "nagant", "ruger" }) then
        return CAT_BY_ID.revolver
    end
    if HasAny(low, { "smg", "mp5", "mp7", "mp9", "uzi", "mac10", "p90", "bizon", "vector", "scorpion", "thompson", "ppsh", "skorpion", "pp_" }) then
        return CAT_BY_ID.smg
    end
    if HasAny(low, { "shotgun", "spas", "aa12", "m870", "m1014", "nova", "saiga12", "usas", "xm1014", "pump", "sawed", "doublebarrel", "winchester" }) then
        return CAT_BY_ID.shotgun
    end
    if HasAny(low, { "rifle", "ak", "m4", "m16", "ar15", "g36", "famas", "galil", "scar", "aug", "stg", "hk416", "mk18", "acr", "m14", "sks", "vz58", "carbine", "assault", "irifle", "ar2", "combine" }) then
        return CAT_BY_ID.rifle
    end
    if HasAny(low, { "pistol", "glock", "usp", "deagle", "p228", "p226", "fiveseven", "five_seven", "beretta", "makarov", "tt33", "cz75", "g18", "tec9", "pm_", "aps", "grach", "mp443", "tokarev", "browning", "colt", "walther", "sig", "hk45", "xdm", "fnx", "cz52" }) then
        return CAT_BY_ID.pistol
    end
    if HasAny(low, { "crowbar", "stunstick", "knife", "bat", "melee", "fists", "axe", "katana", "machete", "hammer", "pipe", "wrench", "shovel", "sword", "blade", "stick", "crow", "glove", "knuckle", "club", "mace" }) then
        return CAT_BY_ID.melee
    end
    -- Fallback: inspect the actual SWEP (ammo type / hold type / category / slot)
    local swep = weapons.GetStored(cls)
    if swep then
        local ammo = string.lower(tostring(swep.Primary and swep.Primary.Ammo or ""))
        local hold = string.lower(tostring(swep.HoldType or swep.HoldType or ""))
        local cat  = string.lower(tostring(swep.Category or ""))
        local slot = tonumber(swep.Slot) or 2
        if ammo == "pistol" or hold == "pistol" or string.find(cat, "pistol", 1, true) then return CAT_BY_ID.pistol end
        if ammo == "357" or hold == "357" or string.find(cat, "revolver", 1, true) or string.find(cat, "magnum", 1, true) then return CAT_BY_ID.revolver end
        if ammo == "smg1" or hold == "smg" or string.find(cat, "smg", 1, true) or string.find(cat, "submachine", 1, true) then return CAT_BY_ID.smg end
        if ammo == "buckshot" or hold == "shotgun" or string.find(cat, "shotgun", 1, true) then return CAT_BY_ID.shotgun end
        if ammo == "ar2" or hold == "ar2" or hold == "rifle" or string.find(cat, "rifle", 1, true) or string.find(cat, "assault", 1, true) then return CAT_BY_ID.rifle end
        if ammo == "xbowbolt" or hold == "crossbow" or string.find(cat, "sniper", 1, true) then return CAT_BY_ID.sniper end
        if ammo == "rpg_round" or hold == "rpg" or string.find(cat, "rpg", 1, true) or string.find(cat, "launcher", 1, true) then return CAT_BY_ID.launcher end
        if ammo == "grenade" or ammo == "slam" or hold == "grenade" or hold == "slam" or string.find(cat, "grenade", 1, true) or string.find(cat, "explosive", 1, true) then return CAT_BY_ID.explosive end
        if hold == "melee" or hold == "knife" or hold == "fists" or string.find(cat, "melee", 1, true) or string.find(cat, "knife", 1, true) then return CAT_BY_ID.melee end
        if string.find(cat, "machine", 1, true) or string.find(cat, "lmg", 1, true) or string.find(cat, "heavy", 1, true) then return CAT_BY_ID.lmg end
        if slot == 0 then return CAT_BY_ID.melee end
        if slot == 1 then return CAT_BY_ID.pistol end
        if slot >= 3 then return CAT_BY_ID.rifle end
    end
    return CAT_BY_ID.other
end

function ZD.RollPriceForClass(cls)
    local c = ZD.GetCategoryForClass(cls)
    local raw = math.random(c.min, c.max)
    return math.Round(raw / 10) * 10
end

-- Stable midpoint (used for UI hints/tool screen so numbers do not flicker).
-- The actual spawner price is the stored random roll (RolledPrice).
function ZD.GetAutoPriceForClass(cls)
    local c = ZD.GetCategoryForClass(cls)
    return math.Round(((c.min + c.max) * 0.5) / 10) * 10
end

function ZD.GetPlayerCash(ply)
    if not IsValid(ply) then return 0 end
    if ZDF and ZDF.Economy and ZDF.Economy.GetCash then
        return ZDF.Economy.GetCash(ply)
    end
    return ply:GetNWInt("ZDF_Cash", 0)
end

function ZD.AddPlayerCash(ply, delta)
    if not IsValid(ply) then return end
    if ZDF and ZDF.Economy and ZDF.Economy.AddCash then
        ZDF.Economy.AddCash(ply, delta)
        return
    end
    local cur = ply:GetNWInt("ZDF_Cash", 0)
    ply:SetNWInt("ZDF_Cash", math.max(0, cur + math.floor(delta)))
end

if SERVER then
    function ZD.Notify(ply, msg, kind)
        if not IsValid(ply) then return end
        net.Start("ZD_Notify")
            net.WriteString(tostring(msg or ""))
            net.WriteUInt(tonumber(kind) or 0, 3)
        net.Send(ply)
    end

    hook.Add("KeyPress", "ZD_SpawnerReloadMenu", function(ply, key)
        if key ~= IN_RELOAD or not IsValid(ply) or not ply:Alive() then return end
        if not ZD.CanManage(ply) then return end

        local wep = ply:GetActiveWeapon()
        if IsValid(wep) then
            local wc = wep:GetClass()
            if wc == "gmod_tool" then return end
            if wep.Clip1 and wep.GetMaxClip1 then
                local c1, m1 = wep:Clip1(), wep:GetMaxClip1()
                if m1 and m1 > 0 and c1 >= 0 and c1 < m1 then return end
            end
        end

        local eye = ply:EyePos()
        local aim = ply:GetAimVector()
        local best, bestDot = nil, 0.86
        for _, ent in ipairs(ents.FindByClass("ent_zd_weapon_spawner")) do
            if IsValid(ent) and eye:DistToSqr(ent:GetPos()) <= (135 * 135) then
                local dir = (ent:GetPos() + Vector(0, 0, 18) - eye):GetNormalized()
                local dot = aim:Dot(dir)
                if dot > bestDot then
                    bestDot = dot
                    best = ent
                end
            end
        end

        if IsValid(best) then
            net.Start("ZD_OpenSpawnerQuickCfg")
                net.WriteEntity(best)
            net.Send(ply)
        end
    end)

    net.Receive("ZD_ApplySpawnerQuickCfg", function(_, ply)
        if not ZD.CanManage(ply) then return end
        local ent = net.ReadEntity()
        local act = net.ReadString()

        if act == "toggle_global_paid" then
            local cv = GetConVar("zd_spawners_paid_all")
            local nv = cv:GetBool() and "0" or "1"
            RunConsoleCommand("zd_spawners_paid_all", nv)
            ZD.Notify(ply, nv == "1" and "Глобальная платность ВСЕХ спавнеров: ВКЛЮЧЕНА ($ + КД)" or "Глобальная платность ВСЕХ спавнеров: ВЫКЛЮЧЕНА", 0)
            return
        end

        if not IsValid(ent) or ent:GetClass() ~= "ent_zd_weapon_spawner" then return end

        if act == "reroll_price" then
            if ent:GetWeaponPrice() > 0 then
                ZD.Notify(ply, "У спавнера задана ручная цена — переролл отключён (поставьте цену 0 для авто-ролла).", 1)
                return
            end
            local np = ent:RerollPrice()
            ZD.Notify(ply, string.format("🎲 Новая цена [%s]: $%d", ent:GetCategoryLabelSafe(), np), 0)
            return
        elseif act == "toggle_reroll" then
            ent:SetRerollEachCD(not ent:GetRerollEachCD())
            ZD.Notify(ply, ent:GetRerollEachCD() and "Переролл цены каждый КД: ВКЛЮЧЁН 🎲" or "Переролл цены каждый КД: ВЫКЛЮЧЕН", 0)
            return
        end

        if act == "toggle_paid" then
            ent:SetPaidMode(not ent:GetPaidMode())
            ZD.Notify(ply, ent:GetPaidMode() and ("Платность спавнера ВКЛ ($" .. ent:GetEffectivePrice() .. " + КД)") or "Платность спавнера ВЫКЛ (бесплатно по КД)", 0)
        elseif act == "set_params" then
            local paid = net.ReadBool()
            local price = math.Clamp(net.ReadInt(16), 0, 5000)
            local cd = math.Clamp(net.ReadInt(16), 1, 600)
            local reroll = net.ReadBool()
            ent:SetPaidMode(paid)
            ent:SetWeaponPrice(price)
            ent:SetRespawnDelay(cd)
            ent:SetRerollEachCD(reroll)
            if price > 0 then
                ent:SetRolledPrice(price)
            else
                ent:RerollPrice()
            end
            ZD.Notify(ply, string.format("Сохранено: %s | [%s] Цена $%d | КД %d сек.%s", paid and "ПЛАТНЫЙ" or "БЕСПЛАТНЫЙ", ent:GetCategoryLabelSafe(), ent:GetEffectivePrice(), cd, reroll and " | Переролл каждый КД 🎲" or ""), 0)
        elseif act == "force_ready" then
            ent:ForceReady()
            ZD.Notify(ply, "Спавнер оружия мгновенно перезаряжен!", 0)
        end
    end)
else
    surface.CreateFont("ZD_UI_Title", { font = "Roboto", size = 22, weight = 800, antialias = true, extended = true })
    surface.CreateFont("ZD_UI_Body",  { font = "Roboto", size = 17, weight = 600, antialias = true, extended = true })
    surface.CreateFont("ZD_UI_Small", { font = "Roboto", size = 14, weight = 500, antialias = true, extended = true })
    surface.CreateFont("ZD_3D2D_Title",{ font = "Roboto", size = 34, weight = 800, antialias = true, extended = true })
    surface.CreateFont("ZD_3D2D_Sub", { font = "Roboto", size = 22, weight = 600, antialias = true, extended = true })

    net.Receive("ZD_Notify", function()
        local msg = net.ReadString()
        local kind = net.ReadUInt(3)
        notification.AddLegacy("[Zombie Defense] " .. msg, kind, 4)
        surface.PlaySound("buttons/button15.wav")
    end)

    local activeCfgFrame = nil
    net.Receive("ZD_OpenSpawnerQuickCfg", function()
        local ent = net.ReadEntity()
        if not IsValid(ent) then return end
        if IsValid(activeCfgFrame) then activeCfgFrame:Remove() end

        local f = vgui.Create("DFrame")
        activeCfgFrame = f
        f:SetSize(430, 372)
        f:Center()
        f:SetTitle("")
        f:MakePopup()
        f.Paint = function(s, w, h)
            draw.RoundedBox(8, 0, 0, w, h, Color(14, 19, 26, 246))
            surface.SetDrawColor(85, 225, 135, 210)
            surface.DrawOutlinedRect(0, 0, w, h, 2)
            draw.SimpleText("НАСТРОЙКА СПАВНЕРА ОРУЖИЯ [R]", "ZD_UI_Body", 14, 16, Color(95, 235, 145), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(ent:GetWeaponTitle() .. "  [" .. ent:GetWeaponClass() .. "]", "ZD_UI_Small", 14, 38, Color(205, 220, 235), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(string.format("Категория: %s   |   Текущая цена: $%d", ent:GetCategoryLabelSafe(), ent:GetEffectivePrice()), "ZD_UI_Small", 14, 56, Color(255, 215, 110), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local paidChk = vgui.Create("DCheckBoxLabel", f)
        paidChk:SetPos(16, 62)
        paidChk:SetFont("ZD_UI_Body")
        paidChk:SetText("Тумблер платности: Покупка за $ + КД")
        paidChk:SetValue(ent:GetPaidMode() and 1 or 0)
        paidChk:SizeToContents()

        local priceSlider = vgui.Create("DNumSlider", f)
        priceSlider:SetPos(16, 94)
        priceSlider:SetSize(395, 34)
        priceSlider:SetText("Цена ($), 0 = авто-ролл по категории (среднее $" .. ZD.GetAutoPriceForClass(ent:GetWeaponClass()) .. "):")
        priceSlider:SetMin(0)
        priceSlider:SetMax(1500)
        priceSlider:SetDecimals(0)
        priceSlider:SetValue(ent:GetWeaponPrice())
        if IsValid(priceSlider.Scratch) then priceSlider.Scratch:SetVisible(false) priceSlider.Scratch:SetMouseInputEnabled(false) end

        local cdSlider = vgui.Create("DNumSlider", f)
        cdSlider:SetPos(16, 132)
        cdSlider:SetSize(395, 34)
        cdSlider:SetText("Кулдаун КД (сек):")
        cdSlider:SetMin(3)
        cdSlider:SetMax(180)
        cdSlider:SetDecimals(0)
        cdSlider:SetValue(math.Round(ent:GetRespawnDelay()))
        if IsValid(cdSlider.Scratch) then cdSlider.Scratch:SetVisible(false) cdSlider.Scratch:SetMouseInputEnabled(false) end

        local rerollChk = vgui.Create("DCheckBoxLabel", f)
        rerollChk:SetPos(16, 170)
        rerollChk:SetFont("ZD_UI_Body")
        rerollChk:SetText("🎲 Переролл цены каждый КД (только при авто-цене 0)")
        rerollChk:SetValue(ent:GetRerollEachCD() and 1 or 0)
        rerollChk:SizeToContents()

        local saveBtn = vgui.Create("DButton", f)
        saveBtn:SetPos(16, 198)
        saveBtn:SetSize(398, 36)
        saveBtn:SetText("💾 СОХРАНИТЬ ДЛЯ ЭТОГО СПАВНЕРА")
        saveBtn:SetFont("ZD_UI_Body")
        saveBtn:SetTextColor(color_white)
        saveBtn.Paint = function(s, w, h)
            draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and Color(42, 138, 82) or Color(30, 108, 64))
        end
        saveBtn.DoClick = function()
            net.Start("ZD_ApplySpawnerQuickCfg")
                net.WriteEntity(ent)
                net.WriteString("set_params")
                net.WriteBool(paidChk:GetChecked())
                net.WriteInt(math.Round(priceSlider:GetValue()), 16)
                net.WriteInt(math.Round(cdSlider:GetValue()), 16)
                net.WriteBool(rerollChk:GetChecked())
            net.SendToServer()
            f:Close()
        end

        local readyBtn = vgui.Create("DButton", f)
        readyBtn:SetPos(16, 242)
        readyBtn:SetSize(194, 34)
        readyBtn:SetText("⚡ Сбросить КД сейчас")
        readyBtn:SetFont("ZD_UI_Small")
        readyBtn:SetTextColor(color_white)
        readyBtn.Paint = function(s, w, h)
            draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and Color(55, 115, 165) or Color(38, 85, 125))
        end
        readyBtn.DoClick = function()
            net.Start("ZD_ApplySpawnerQuickCfg")
                net.WriteEntity(ent)
                net.WriteString("force_ready")
            net.SendToServer()
            f:Close()
        end

        local allPaid = GetConVar("zd_spawners_paid_all"):GetBool()
        local globalBtn = vgui.Create("DButton", f)
        globalBtn:SetPos(220, 242)
        globalBtn:SetSize(194, 34)
        globalBtn:SetText(allPaid and "🌐 Все платные: ВКЛ" or "🌐 Сделать ВСЕ платными")
        globalBtn:SetFont("ZD_UI_Small")
        globalBtn:SetTextColor(color_white)
        globalBtn.Paint = function(s, w, h)
            draw.RoundedBox(6, 0, 0, w, h, allPaid and Color(165, 115, 35) or Color(65, 75, 92))
        end
        globalBtn.DoClick = function()
            net.Start("ZD_ApplySpawnerQuickCfg")
                net.WriteEntity(ent)
                net.WriteString("toggle_global_paid")
            net.SendToServer()
            f:Close()
        end

        local rerollBtn = vgui.Create("DButton", f)
        rerollBtn:SetPos(16, 318)
        rerollBtn:SetSize(398, 34)
        rerollBtn:SetText("🎲 ПЕРЕБРОСИТЬ ЦЕНУ СЕЙЧАС (авто-ролл по категории)")
        rerollBtn:SetFont("ZD_UI_Small")
        rerollBtn:SetTextColor(color_white)
        rerollBtn.Paint = function(s, w, h)
            draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and Color(150, 105, 35) or Color(115, 82, 28))
        end
        rerollBtn.DoClick = function()
            net.Start("ZD_ApplySpawnerQuickCfg")
                net.WriteEntity(ent)
                net.WriteString("reroll_price")
            net.SendToServer()
            f:Close()
        end

        local hintLbl = vgui.Create("DLabel", f)
        hintLbl:SetPos(16, 284)
        hintLbl:SetSize(398, 30)
        hintLbl:SetFont("ZD_UI_Small")
        hintLbl:SetTextColor(Color(165, 185, 205))
        hintLbl:SetText("Совет: нажмите Сохранить карту в Тулгане, чтобы запомнить цены!")
    end)
end
