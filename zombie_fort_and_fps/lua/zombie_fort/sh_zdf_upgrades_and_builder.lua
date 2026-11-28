ZDF = ZDF or {}
ZDF.Builder = ZDF.Builder or {}

-- Elevated Survival Blueprint Prices ($ raised for real survival progression!)
ZDF.Builder.Catalog = {
    -- Barricades & Walls
    { cls = "ent_zdf_wooden_barricade", cat = "Стены",    name = "Деревянная Баррикада с Бойницей", cost = 220,  yaw = 180, desc = "1550 HP • Дешёвый щит с прорезью для огня" },
    { cls = "ent_zdf_barbed_wire",      cat = "Ловушки",  name = "Спираль Бруно (Колючая проволока)",cost = 260, yaw = 180, desc = "1800 HP • Режет и замедляет зомби, 100% прострел" },
    { cls = "ent_zdf_sandbag_wall",     cat = "Стены",    name = "Поясная Баррикада (Мешки + Щит)", cost = 310,  yaw = 180, desc = "2200 HP • Удобное укрытие для стрельбы стоя" },
    { cls = "ent_zdf_chainlink_wall",   cat = "Стены",    name = "Сетчатая Стена (Простреливаемая)",cost = 390,  yaw = 180, desc = "2100 HP • Держит толпу, пули и турели бьют насквозь!" },
    { cls = "ent_zdf_czech_hedgehog",   cat = "Ловушки",  name = "Стальной Ёж с Шипами",            cost = 420,  yaw = 180, desc = "2900 HP • Колет таранящих зомби и мутантов" },
    { cls = "ent_zdf_bunker_wall",      cat = "Стены",    name = "Глухая Стена Бункера",            cost = 450,  yaw = 180, desc = "3400 HP • Монолитная бронестена периметра" },
    { cls = "ent_zdf_window_wall",      cat = "Стены",    name = "Стена с Бронеокном [E]",          cost = 540,  yaw = 180, desc = "3200 HP • Открываемая бронеставня для обороны" },
    { cls = "ent_zdf_bunker_door",      cat = "Стены",    name = "Бронедверь с Бойницей [E]",       cost = 590,  yaw = 180, desc = "3100 HP • Замок + открывающийся люк стрелка" },
    { cls = "ent_zdf_doorway_module",   cat = "Стены",    name = "Дверной Модуль Бункера [E]",      cost = 680,  yaw = 180, desc = "3600 HP • Широкий проём со встроенной дверью" },
    { cls = "ent_zdf_blast_pillar",     cat = "Стены",    name = "Угловой Бронебастион (Габион)",   cost = 640,  yaw = 180, desc = "4200 HP • Сверхпрочная угловая опора" },
    { cls = "ent_zdf_pillbox_corner",   cat = "Стены",    name = "Тяжёлый ДОТ с Амбразурой",        cost = 860,  yaw = 180, desc = "4500 HP • Скошенный ДОТ со стрелковой полкой" },

    -- Roofs, Stairs & Watchtowers (2-Story Base Building!)
    { cls = "ent_zdf_stair_ramp",       cat = "Крыши",    name = "Штурмовая Лестница на Крышу",     cost = 480,  yaw = 180, desc = "3000 HP • Подъём на крышу бункера (2-й этаж)" },
    { cls = "ent_zdf_bunker_roof",      cat = "Крыши",    name = "Бронеплита Крыши Бункера",        cost = 560,  yaw = 180, desc = "3600 HP • Защита сверху от прыгунов + площадка" },
    { cls = "ent_zdf_watchtower",       cat = "Крыши",    name = "Снайперский Помост / Вышка",      cost = 720,  yaw = 180, desc = "3800 HP • Возвышенность со ступеньками и бортом" },

    -- Traps, Stations & Tech
    { cls = "ent_zdf_floodlight",       cat = "Техника",  name = "Галогенный Прожектор Базы",       cost = 290,  yaw = 0,   desc = "Освещает подходы и ослепляет ночных мутантов" },
    { cls = "ent_zdf_electric_trap",    cat = "Ловушки",  name = "Электроловушка Пола (Шокер)",     cost = 520,  yaw = 180, desc = "1700 HP • Бьёт зомби током и сбивает атаку" },
    { cls = "ent_zdf_incendiary_mine",  cat = "Ловушки",  name = "Огненная Напалм-Ловушка Пола",    cost = 580,  yaw = 180, desc = "1900 HP • Поджигает группу зомби на 6 секунд!" },
    { cls = "ent_zdf_radar_beacon",     cat = "Техника",  name = "Тактический Радар-Маяк",          cost = 650,  yaw = 0,   desc = "2200 HP • Счетчик угроз на экране + буст турелей" },
    { cls = "ent_zdf_medical_station",  cat = "Техника",  name = "Полевой Медпункт (Авто-Доктор)",  cost = 780,  yaw = 180, desc = "2600 HP • Лечит команду по [E] и копит заряды" },
    { cls = "ent_zdf_armor_station",    cat = "Техника",  name = "Станция Зарядки Брони (HEV)",     cost = 820,  yaw = 180, desc = "2800 HP • Заряжает броню команды по [E]" },
    { cls = "ent_zdf_supply_pc",        cat = "Техника",  name = "Терминал Закупки Припасов",       cost = 600,  yaw = 180, desc = "Магазин патронов, лент турелей, сварки и брони" },
    { cls = "ent_zdf_turret_terminal",  cat = "Техника",  name = "Терминал Камер Турелей",          cost = 520,  yaw = 180, desc = "Удалённое управление всеми турелями из бункера" },
    { cls = "ent_zdf_autoturret",       cat = "Техника",  name = "Авто-Турель МК-1 (Пулемёт)",      cost = 1250, yaw = 0,   desc = "Авто-огонь + ручная камера [E] (250 патр.)" },
    { cls = "ent_zdf_heavyturret",      cat = "Техника",  name = "Тяжёлая Двуствольная Турель МК-2",cost = 2150, yaw = 0,   desc = "Спаренный крупнокалиберный комплекс (400 патр.)" },
}

ZDF.Builder.ByClass = {}
for idx, item in ipairs(ZDF.Builder.Catalog) do
    item.index = idx
    ZDF.Builder.ByClass[item.cls] = item
end

function ZDF.Builder.GetDiscountedCost(ply, baseCost)
    if IsValid(ply) and ply:GetNWString("ZDF_SurvClass", "") == "engineer" then
        return math.max(50, math.Round(baseCost * 0.85 / 5) * 5)
    end
    return baseCost
end

function ZDF.Builder.GetUpgradeCost(ent, ply)
    if not IsValid(ent) then return 400 end
    local tier = ent:GetNWInt("ZDF_UpgradeTier", 0)
    if tier >= 2 then return 0 end
    local info = ZDF.Builder.ByClass[ent:GetClass()]
    local base = info and info.cost or (ent.IsZDFTurret and 1300 or 450)
    local raw = (tier == 0) and math.Round(base * 0.65 / 10) * 10 or math.Round(base * 1.05 / 10) * 10
    return ZDF.Builder.GetDiscountedCost(ply, math.max(180, raw))
end

if SERVER then
    util.AddNetworkString("ZDF_OpenBuildCatalog")
    util.AddNetworkString("ZDF_SelectBlueprint")
    util.AddNetworkString("ZDF_BuyPlaceBlueprint")
    util.AddNetworkString("ZDF_DropCashTeam")

    function ZDF.Builder.TryUpgradeEntity(ply, ent)
        if not IsValid(ply) or not IsValid(ent) or not ent.IsZDFortification then return false end
        -- Права независимо от того, включена ли осадная система: только владелец/админ/союзник (zdf_team_manage 1)
        if ZDF.Siege and not ZDF.Siege.CanManage(ply,ent) then
            ply:ChatPrint("[Апгрейд] Улучшать можно только СВОИ постройки (или через админа).")
            return false
        end
        local tier = ent:GetNWInt("ZDF_UpgradeTier", 0)
        if tier >= 2 then
            ply:ChatPrint("[Апгрейд] Эта постройка уже улучшена до максимума [Mk.III Титан]!")
            return false
        end
        local cost = ZDF.Builder.GetUpgradeCost(ent, ply)
        local cash = ZDF.Economy and ZDF.Economy.GetCash(ply) or 0
        if cash < cost then
            ply:EmitSound("buttons/button10.wav", 66, 100, 0.85)
            ply:ChatPrint(string.format("[Апгрейд] Недостаточно денег! Нужно $%d (у вас $%d)", cost, cash))
            return false
        end

        ZDF.Economy.AddCash(ply, -cost)
        local nextTier = tier + 1
        ent:SetNWInt("ZDF_UpgradeTier", nextTier)
        ent._zdfInvestedCash = (ent._zdfInvestedCash or 0) + cost

        if ent.GetMaxStructHP and ent.SetMaxStructHP then
            local baseHP = ent._zdfBaseMaxHP or ent:GetMaxStructHP()
            ent._zdfBaseMaxHP = baseHP
            local mult = (nextTier == 1) and 1.45 or 2.00
            local newMax = math.Round(baseHP * mult)
            local delta = math.max(0, newMax - ent:GetMaxStructHP())
            ent:SetMaxStructHP(newMax)
            ent:SetStructHP(math.min(newMax, ent:GetStructHP() + delta + 250))
        end

        if ent.IsZDFTurret and ent.GetMaxAmmoCount and ent.SetMaxAmmoCount then
            local baseAmmo = ent._zdfBaseMaxAmmo or ent:GetMaxAmmoCount()
            ent._zdfBaseMaxAmmo = baseAmmo
            local newAmmo = math.Round(baseAmmo * ((nextTier == 1) and 1.25 or 1.55))
            local addA = math.max(0, newAmmo - ent:GetMaxAmmoCount())
            ent:SetMaxAmmoCount(newAmmo)
            ent:SetAmmoCount(math.min(newAmmo, ent:GetAmmoCount() + addA))
            if ent.SetBarrelHeat then ent:SetBarrelHeat(0) end
            if ent.SetOverheated then ent:SetOverheated(false) end
            if ent.SetIsBroken then ent:SetIsBroken(false) end
        end

        if ent.GetMaxCharges and ent.SetMaxCharges then
            local baseC = ent._zdfBaseMaxCharges or ent:GetMaxCharges()
            ent._zdfBaseMaxCharges = baseC
            local newC = math.Round(baseC * ((nextTier == 1) and 1.5 or 2.0))
            ent:SetMaxCharges(newC)
            ent:SetChargesLeft(newC)
        end

        local ef = EffectData()
        ef:SetOrigin(ent:WorldSpaceCenter())
        ef:SetNormal(Vector(0, 0, 1))
        ef:SetMagnitude(2.0)
        ef:SetScale(1.2)
        util.Effect("MetalSpark", ef, true, true)
        ent:EmitSound("items/suitchargeok1.wav", 76, 100, 1.0)
        ply:ChatPrint(string.format("[Инженер] %s улучшено до [Mk.%d] за $%d!", ent.PrintName or "Укрепление", nextTier + 1, cost))
        return true
    end

    function ZDF.Builder.PlacePaidStructure(ply, cls, customYawOffset)
        if not IsValid(ply) or not ply:Alive() then return false end
        local info = ZDF.Builder.ByClass[cls]
        if not info then return false end

        local tr = util.TraceLine({
            start  = ply:EyePos(),
            endpos = ply:EyePos() + ply:GetAimVector() * 210,
            filter = ply,
        })
        if not tr.Hit then
            ply:ChatPrint("[Стройка] Наведите прицел на пол или землю рядом с собой (до 5 метров)!")
            return false
        end

        local cost = ZDF.Builder.GetDiscountedCost(ply, info.cost)
        local cash = ZDF.Economy and ZDF.Economy.GetCash(ply) or 0
        if cash < cost then
            ply:EmitSound("buttons/button10.wav", 66, 100, 0.85)
            ply:ChatPrint(string.format("[Стройка] Не хватает денег на «%s»: нужно $%d (у вас $%d)", info.name, cost, cash))
            return false
        end

        local yawAdd = (info.yaw or 0) + (tonumber(customYawOffset) or 0)
        local ent = ZDF.SpawnFortEntity(ply, tr, cls, yawAdd)
        if not IsValid(ent) then return false end

        ZDF.Economy.AddCash(ply, -cost)
        ent._zdfInvestedCash = cost
        ent._zdfBuilderOwner = ply
        ent:EmitSound("physics/metal/metal_solid_impact_hard1.wav", 74, 100, 0.9)
        ply:ChatPrint(string.format("[Стройка] Построено: %s (-$%d). Нажмите [R] перед постройкой для меню/апгрейда!", info.name, cost))
        return true
    end

    net.Receive("ZDF_SelectBlueprint", function(_, ply)
        if not IsValid(ply) or not ply:Alive() or ply:GetNWBool("ZDF_Downed") then return end
        if CurTime() < (ply._zdfBlueprintAt or 0) then return end
        ply._zdfBlueprintAt=CurTime()+0.35
        local idx = math.Clamp(net.ReadUInt(8), 1, #ZDF.Builder.Catalog)
        ply:SetNWInt("ZDF_SelectedBP", idx)
        if not ply:HasWeapon("weapon_zdf_builder") then
            ply:Give("weapon_zdf_builder")
        end
        ply:SelectWeapon("weapon_zdf_builder")
    end)

    net.Receive("ZDF_BuyPlaceBlueprint", function(_, ply)
        if not IsValid(ply) then return end
        local cls = net.ReadString()
        local yaw = net.ReadInt(16)
        ZDF.Builder.PlacePaidStructure(ply, cls, yaw)
    end)

    net.Receive("ZDF_DropCashTeam", function(_, ply)
        if not IsValid(ply) or not ply:Alive() or ply:GetNWBool("ZDF_Downed") then return end
        if CurTime()<(ply._zdfTransferAt or 0) then return end
        ply._zdfTransferAt=CurTime()+0.5
        local amt = math.Clamp(math.floor(net.ReadInt(16)), 50, 5000)
        local cur = ZDF.Economy and ZDF.Economy.GetCash(ply) or 0
        if cur < amt then
            ply:ChatPrint("[Банк] Недостаточно средств для передачи!")
            return
        end
        -- Give directly to teammate in crosshair if aiming at a player within 220u!
        local tr = ply:GetEyeTrace()
        if IsValid(tr.Entity) and tr.Entity:IsPlayer() and tr.Entity:GetPos():DistToSqr(ply:GetPos()) <= (240 * 240) then
            ZDF.Economy.AddCash(ply, -amt)
            ZDF.Economy.AddCash(tr.Entity, amt)
            ply:EmitSound("items/ammo_pickup.wav", 70, 100, 0.85)
            ply:ChatPrint(string.format("[Команда] Вы передали $%d игроку %s!", amt, tr.Entity:Nick()))
            tr.Entity:ChatPrint(string.format("[Команда] %s передал вам $%d!", ply:Nick(), amt))
        else
            ply:ChatPrint("[Команда] Наведите прицел на союзника вблизи, чтобы передать ему $!")
        end
    end)

    hook.Add("ShowSpare1", "ZDF_F3OpenBuildMenu", function(ply)
        net.Start("ZDF_OpenBuildCatalog")
        net.Send(ply)
    end)
else
    local buildFrame = nil

    function ZDF.Builder.OpenCatalogUI()
        if IsValid(buildFrame) then
            buildFrame:Close()
            return
        end
        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local f = vgui.Create("DFrame")
        buildFrame = f
        f:SetSize(math.min(820, ScrW() - 40), math.min(580, ScrH() - 40))
        f:Center()
        f:SetTitle("")
        f:MakePopup()
        f.Paint = function(s, w, h)
            draw.RoundedBox(8, 0, 0, w, h, Color(13, 18, 25, 248))
            surface.SetDrawColor(86, 224, 142, 220)
            surface.DrawOutlinedRect(0, 0, w, h, 2)
            draw.SimpleText("ИНЖЕНЕРНЫЙ КАТАЛОГ СТРОИТЕЛЬСТВА БАЗЫ [F3]", "ZDF_UI_Bold", 16, 18, Color(95, 240, 155), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local cash = ZDF.Economy and ZDF.Economy.GetCash(ply) or 0
            draw.SimpleText(string.format("ВАШ СЧЁТ: $%d", cash), "ZDF_UI_Bold", w - 52, 18, Color(120, 255, 160), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText("Выберите постройку -> в руки возьмётся Планшет Постройки (ЛКМ поставить, [R] повернуть на 45°, ПКМ каталог)", "ZDF_UI_Small", 16, 40, Color(175, 195, 215), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local cats = { "Все", "Стены", "Крыши", "Ловушки", "Техника" }
        local curCat = "Все"

        local bar = vgui.Create("DPanel", f)
        bar:SetPos(14, 58)
        bar:SetSize(f:GetWide() - 28, 34)
        bar.Paint = nil

        local scroll = vgui.Create("DScrollPanel", f)
        scroll:SetPos(14, 98)
        scroll:SetSize(f:GetWide() - 28, f:GetTall() - 148)

        local function RebuildRows()
            scroll:Clear()
            for _, item in ipairs(ZDF.Builder.Catalog) do
                -- Генератор скрыт из каталога, пока электросеть выключена
                -- (zdf_power_required 0): без сети он ничего не питает.
                if item.cls == "ent_zdf_generator" and ZDF.Siege and ZDF.Siege.Power and not ZDF.Siege.Power:GetBool() then
                    continue
                end
                if curCat == "Все" or item.cat == curCat then
                    local cost = ZDF.Builder.GetDiscountedCost(ply, item.cost)
                    local row = scroll:Add("DPanel")
                    row:Dock(TOP)
                    row:DockMargin(0, 0, 6, 6)
                    row:SetTall(54)
                    row.Paint = function(s, w, h)
                        draw.RoundedBox(6, 0, 0, w, h, Color(22, 29, 39, 240))
                        surface.SetDrawColor(52, 68, 88, 190)
                        surface.DrawOutlinedRect(0, 0, w, h, 1)
                        draw.SimpleText("[" .. item.cat .. "]  " .. item.name, "ZDF_UI_Bold", 12, 16, Color(235, 245, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                        draw.SimpleText(item.desc, "ZDF_UI_Small", 12, 37, Color(165, 185, 205), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    end

                    local pick = vgui.Create("DButton", row)
                    pick:Dock(RIGHT)
                    pick:DockMargin(8, 8, 8, 8)
                    pick:SetWide(175)
                    pick:SetText(string.format("ВЫБРАТЬ  ($%d)", cost))
                    pick:SetFont("ZDF_UI_Bold")
                    pick:SetTextColor(color_white)
                    pick.Paint = function(s, w, h)
                        local afford = (ZDF.Economy and ZDF.Economy.GetCash(ply) or 0) >= cost
                        draw.RoundedBox(6, 0, 0, w, h, afford and (s:IsHovered() and Color(42, 145, 86) or Color(30, 112, 66)) or Color(92, 42, 42))
                    end
                    pick.DoClick = function()
                        surface.PlaySound("buttons/button14.wav")
                        net.Start("ZDF_SelectBlueprint")
                            net.WriteUInt(item.index, 8)
                        net.SendToServer()
                        f:Close()
                    end
                end
            end
        end

        local xOff = 0
        for _, cName in ipairs(cats) do
            local b = vgui.Create("DButton", bar)
            b:SetPos(xOff, 0)
            b:SetSize(130, 32)
            b:SetText(cName)
            b:SetFont("ZDF_UI_Bold")
            b:SetTextColor(color_white)
            b.Paint = function(s, w, h)
                local sel = (curCat == cName)
                draw.RoundedBox(6, 0, 0, w, h, sel and Color(38, 128, 82) or Color(26, 35, 46))
            end
            b.DoClick = function()
                curCat = cName
                surface.PlaySound("buttons/button15.wav")
                RebuildRows()
            end
            xOff = xOff + 136
        end

        -- Team Cash Transfer bar at bottom
        local giveBtn = vgui.Create("DButton", f)
        giveBtn:SetPos(14, f:GetTall() - 42)
        giveBtn:SetSize(330, 32)
        giveBtn:SetText("💸 Передать $150 союзнику под прицелом")
        giveBtn:SetFont("ZDF_UI_Small")
        giveBtn:SetTextColor(color_white)
        giveBtn.Paint = function(s, w, h)
            draw.RoundedBox(6, 0, 0, w, h, s:IsHovered() and Color(55, 115, 168) or Color(36, 82, 122))
        end
        giveBtn.DoClick = function()
            net.Start("ZDF_DropCashTeam")
                net.WriteInt(150, 16)
            net.SendToServer()
        end

        RebuildRows()
    end

    net.Receive("ZDF_OpenBuildCatalog", function()
        ZDF.Builder.OpenCatalogUI()
    end)

    -- Tactical Perimeter Radar HUD when any active ent_zdf_radar_beacon is within 1800u!
    local cachedRadar = { nextCheck = 0, active = false, count = 0, nearDist = 0, boss = false }
    hook.Add("HUDPaint", "ZDF_PerimeterRadarHUD", function()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() or ply:GetNWBool("ZDF_Downed") then return end

        local now = CurTime()
        if now >= cachedRadar.nextCheck then
            cachedRadar.nextCheck = now + 0.45
            cachedRadar.active = false
            local myPos = ply:GetPos()
            local beaconPos = nil
            for _, b in ipairs(ents.FindByClass("ent_zdf_radar_beacon")) do
                if IsValid(b) and (b:GetRadarActive() and (not ZDF.Siege or ZDF.Siege.Powered(b))) and myPos:DistToSqr(b:GetPos()) <= (1800 * 1800) then
                    cachedRadar.active = true
                    beaconPos = b:GetPos()
                    break
                end
            end
            if cachedRadar.active and beaconPos then
                local cnt, bestD2, hasBoss = 0, 999999999, false
                for _, e in ipairs(ents.FindInSphere(beaconPos, 1700)) do
                    if IsValid(e) and (e:IsNPC() or e:IsNextBot()) and e:Health() > 0 then
                        cnt = cnt + 1
                        local d2 = myPos:DistToSqr(e:GetPos())
                        if d2 < bestD2 then bestD2 = d2 end
                        if e:GetMaxHealth() >= 350 or e:Health() >= 350 then hasBoss = true end
                    end
                end
                cachedRadar.count = cnt
                cachedRadar.nearDist = cnt > 0 and math.Round(math.sqrt(bestD2) * 0.0254) or 0
                cachedRadar.boss = hasBoss
            end
        end

        if cachedRadar.active then
            local x, y, w, h = 18, 18, 285, 52
            surface.SetDrawColor(10, 18, 22, 220)
            surface.DrawRect(x, y, w, h)
            local col = cachedRadar.boss and Color(255, 75, 75) or (cachedRadar.count > 0 and Color(255, 195, 70) or Color(85, 240, 190))
            surface.SetDrawColor(col)
            surface.DrawOutlinedRect(x, y, w, h, 2)
            draw.SimpleText("📡 РАДАР БАЗЫ: АКТИВЕН", "ZDF_UI_Small", x + 10, y + 14, Color(95, 245, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local sub = (cachedRadar.count == 0)
                and "Периметр чист (врагов рядом нет)"
                or string.format("Врагов: %d  •  Ближайший: %d м%s", cachedRadar.count, cachedRadar.nearDist, cachedRadar.boss and "  •  ⚠ БОСС!" or "")
            draw.SimpleText(sub, "ZDF_UI_Small", x + 10, y + 35, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end)
end
