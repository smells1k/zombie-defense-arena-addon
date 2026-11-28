TOOL.Category       = "Zombie Defense"
TOOL.Name           = "#tool.zd_weapon_spawner.name"
TOOL.Command        = nil
TOOL.ConfigName     = ""

TOOL.ClientConVar["weapon_class"] = "weapon_shotgun"
TOOL.ClientConVar["respawn_time"] = "30"
TOOL.ClientConVar["extra_mags"]   = "2"
TOOL.ClientConVar["touch_pickup"] = "0"
TOOL.ClientConVar["pad_style"]    = "0"
TOOL.ClientConVar["paid_mode"]    = "1"
TOOL.ClientConVar["weapon_price"] = "0"
TOOL.ClientConVar["reroll_each_cd"] = "0"

if CLIENT then
    language.Add("tool.zd_weapon_spawner.name", "Спавнер Оружия ($ + КД)")
    language.Add("tool.zd_weapon_spawner.desc", "Создаёт точки спавна/покупки оружия с тумблером платности ($) и КД")
    language.Add("tool.zd_weapon_spawner.left", "Поставить спавнер оружия / Обновить существующий")
    language.Add("tool.zd_weapon_spawner.right", "Скопировать класс оружия / Мгновенный сброс КД")
    language.Add("tool.zd_weapon_spawner.reload", "Удалить спавнер под прицелом")
    language.Add("Undone_ZDWeaponSpawner", "Спавнер оружия убран")
end

function TOOL:LeftClick(trace)
    if not trace.Hit then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    if not ZD.CanManage(ply) then
        ZD.Notify(ply, "Только для администратора!", 1)
        return false
    end

    local wepClass = string.Trim(self:GetClientInfo("weapon_class"))
    if wepClass == "" then wepClass = "weapon_smg1" end
    local respTime = math.Clamp(self:GetClientNumber("respawn_time", 30), 1, 600)
    local extraMags = math.Clamp(math.floor(self:GetClientNumber("extra_mags", 2)), 0, 30)
    local touchPickup = self:GetClientNumber("touch_pickup", 0) >= 1
    local padStyle = math.Clamp(math.floor(self:GetClientNumber("pad_style", 0)), 0, 1)
    local paidMode = self:GetClientNumber("paid_mode", 0) >= 1
    local wepPrice = math.Clamp(math.floor(self:GetClientNumber("weapon_price", 0)), 0, 5000)
    local rerollCD = self:GetClientNumber("reroll_each_cd", 0) >= 1

    if IsValid(trace.Entity) and trace.Entity:GetClass() == "ent_zd_weapon_spawner" then
        trace.Entity:ConfigureSpawner(wepClass, respTime, extraMags, touchPickup, padStyle, paidMode, wepPrice, rerollCD)
        ZD.Notify(ply, string.format("Спавнер обновлён: %s (%s)", trace.Entity:GetWeaponTitle(), paidMode and ("$" .. trace.Entity:GetEffectivePrice() .. " + КД") or "Бесплатно по КД"), 0)
        return true
    end

    local ent = ents.Create("ent_zd_weapon_spawner")
    if not IsValid(ent) then return false end

    local ang = trace.HitNormal:Angle()
    ang:RotateAroundAxis(ang:Right(), -90)
    ang:RotateAroundAxis(ang:Up(), ply:EyeAngles().y)

    ent:SetPos(trace.HitPos + trace.HitNormal * 2)
    ent:SetAngles(ang)
    ent:Spawn()
    ent:Activate()
    ent:ConfigureSpawner(wepClass, respTime, extraMags, touchPickup, padStyle, paidMode, wepPrice, rerollCD)

    undo.Create("ZDWeaponSpawner")
        undo.AddEntity(ent)
        undo.SetPlayer(ply)
    undo.Finish()

    ply:AddCleanup("sents", ent)
    return true
end

function TOOL:RightClick(trace)
    if not trace.Hit or not IsValid(trace.Entity) then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    local hit = trace.Entity

    if hit:GetClass() == "ent_zd_weapon_spawner" then
        local cls = hit:GetWeaponClass()
        ply:ConCommand("zd_weapon_spawner_weapon_class " .. cls)
        if not hit:GetIsReady() and ZD.CanManage(ply) then
            hit:ForceReady()
            ZD.Notify(ply, "Скопировано (" .. cls .. ") и КД сброшено!", 0)
        else
            ZD.Notify(ply, "Скопирован класс: " .. hit:GetWeaponTitle(), 0)
        end
        return true
    elseif hit:IsWeapon() then
        local cls = hit:GetClass()
        ply:ConCommand("zd_weapon_spawner_weapon_class " .. cls)
        ZD.Notify(ply, "Скопировано оружие: " .. cls, 0)
        return true
    end

    return false
end

function TOOL:Reload(trace)
    if not trace.Hit or not IsValid(trace.Entity) then return false end
    if trace.Entity:GetClass() ~= "ent_zd_weapon_spawner" then return false end
    if CLIENT then return true end

    local ply = self:GetOwner()
    if not ZD.CanManage(ply) then return false end

    trace.Entity:Remove()
    return true
end

function TOOL:Think()
    local mdl = "models/props_combine/combine_mine01.mdl"
    if not IsValid(self.GhostEntity) or self.GhostEntity:GetModel() ~= mdl then
        self:MakeGhostEntity(mdl, vector_origin, angle_zero)
    end
    if not IsValid(self.GhostEntity) then return end

    local ply = self:GetOwner()
    if not IsValid(ply) then return end
    local tr = ply:GetEyeTrace()
    if not tr.Hit or (IsValid(tr.Entity) and tr.Entity:GetClass() == "ent_zd_weapon_spawner") then
        self.GhostEntity:SetNoDraw(true)
        return
    end

    local ang = tr.HitNormal:Angle()
    ang:RotateAroundAxis(ang:Right(), -90)
    ang:RotateAroundAxis(ang:Up(), ply:EyeAngles().y)

    self.GhostEntity:SetPos(tr.HitPos + tr.HitNormal * 2)
    self.GhostEntity:SetAngles(ang)
    self.GhostEntity:SetModelScale(0.65, 0)
    self.GhostEntity:SetNoDraw(false)
end

if CLIENT then
    function TOOL:DrawToolScreen(width, height)
        surface.SetDrawColor(14, 18, 24, 255)
        surface.DrawRect(0, 0, width, height)
        local paid = self:GetClientNumber("paid_mode", 0) >= 1
        surface.SetDrawColor(paid and Color(255, 215, 75) or Color(86, 224, 132))
        surface.DrawOutlinedRect(4, 4, width - 8, height - 8, 3)

        local cls = self:GetClientInfo("weapon_class")
        local entry = ZD.Catalog.GetEntry(cls)
        local title = (entry and entry.name) or cls
        local resp = self:GetClientNumber("respawn_time", 30)
        local pr = self:GetClientNumber("weapon_price", 0)
        local effPr = (pr > 0) and pr or ZD.GetAutoPriceForClass(cls)
        local catLbl = ZD.GetCategoryForClass(cls).label

        draw.SimpleText(paid and "ПЛАТНЫЙ СПАВНЕР" or "СПАВНЕР ОРУЖИЯ", "ZD_UI_Title", width / 2, 38, paid and Color(255, 215, 75) or Color(92, 232, 138), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(title, "ZD_UI_Body", width / 2, height / 2 - 8, Color(240, 246, 252), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("[" .. catLbl .. "]", "ZD_UI_Small", width / 2, height / 2 + 16, Color(255, 215, 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(paid and string.format("Цена: $%d  |  КД: %dс", effPr, resp) or string.format("Бесплатно  |  КД: %dс", resp), "ZD_UI_Body", width / 2, height - 38, Color(255, 195, 85), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    function TOOL.BuildCPanel(cpanel)
        cpanel:Help("Создаёт спавнеры оружия. Включите тумблер платности ниже (или нажмите [R] прямо перед спавнером!), чтобы оружие покупалось за $ и имело КД.")

        local pickBtn = cpanel:Button("🔍 Открыть каталог всего оружия и предметов")
        pickBtn.DoClick = function()
            ZD.UI.OpenCatalogPicker("Выберите оружие / предмет для спавнера", function(entry)
                RunConsoleCommand("zd_weapon_spawner_weapon_class", entry.class)
            end)
        end

        cpanel:TextEntry("Класс оружия / предмета:", "zd_weapon_spawner_weapon_class")
        cpanel:CheckBox("💰 Тумблер платности: Покупать оружие за $ (+ КД)", "zd_weapon_spawner_paid_mode")
        cpanel:CheckBox("🎲 Переролл авто-цены каждый КД (цена 0 = ролл по категории)", "zd_weapon_spawner_reroll_each_cd")

        local sPrice = cpanel:NumSlider("Цена оружия ($, 0 = авто-ролл по категории):", "zd_weapon_spawner_weapon_price", 0, 2000, 0)
        if IsValid(sPrice) and IsValid(sPrice.Scratch) then sPrice.Scratch:SetVisible(false) sPrice.Scratch:SetMouseInputEnabled(false) end

        local sResp = cpanel:NumSlider("Время респавна КД (сек):", "zd_weapon_spawner_respawn_time", 5, 180, 0)
        if IsValid(sResp) and IsValid(sResp.Scratch) then sResp.Scratch:SetVisible(false) sResp.Scratch:SetMouseInputEnabled(false) end

        local sMags = cpanel:NumSlider("Доп. магазины при покупке/подборе:", "zd_weapon_spawner_extra_mags", 0, 10, 0)
        if IsValid(sMags) and IsValid(sMags.Scratch) then sMags.Scratch:SetVisible(false) sMags.Scratch:SetMouseInputEnabled(false) end

        cpanel:CheckBox("🌐 Глобальный тумблер: ВСЕ спавнеры карты платные", "zd_spawners_paid_all")
        cpanel:CheckBox("Авто-подбор при касании (только когда бесплатный)", "zd_weapon_spawner_touch_pickup")

        local padCombo = cpanel:ComboBox("Вид базы спавнера:", "zd_weapon_spawner_pad_style")
        padCombo:SetSortItems(false)
        padCombo:AddChoice("Светящаяся площадка", "0", true)
        padCombo:AddChoice("Невидимая точка (парящее оружие)", "1")
        padCombo.OnSelect = function(_, _, _, data)
            if data ~= nil then
                RunConsoleCommand("zd_weapon_spawner_pad_style", tostring(data))
            end
        end

        ZD.UI.BuildPersistenceControls(cpanel)
    end
end
