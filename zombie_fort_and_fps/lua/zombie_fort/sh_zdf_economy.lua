ZDF = ZDF or {}
ZDF.Economy = ZDF.Economy or {}

local cvStartCash  = CreateConVar("zdf_start_cash",  "900", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Starting $ cash for Zombie Defense players.", 0, 50000)
local cvStartBelts = CreateConVar("zdf_start_belts", "0",   FCVAR_ARCHIVE + FCVAR_REPLICATED, "Starting Turret Ammo Belts per player.", 0, 50)
local cvKillReward = CreateConVar("zdf_siege_kill_reward", "40",  FCVAR_ARCHIVE + FCVAR_REPLICATED, "Base $ cash earned per killed zombie/NPC.", 0, 2000)
-- МИГРАЦИЯ: у играющих со старым дефолтом $14 FCVAR_ARCHIVE сохранил 14 —
-- один раз поднимаем до нового дефолта (если ты сам ставил другую цифру,
-- подними и её — это старый «нищий» дефолт, а не твоя настройка)
-- МИГРАЦИИ дефолтов: 14 -> 40 (ч.17), 40 -> 34 (ч.22, «денег слишком много»).
-- Ручные значения игрока НЕ трогаем (мигрируем только точные прошлые дефолты).
if cvKillReward:GetInt() <= 14 then cvKillReward:SetInt(34)
elseif cvKillReward:GetInt() == 40 then cvKillReward:SetInt(34) end

-- Elevated Survival Shop Catalog (Weather & Weapon Tabs Removed — Weapons are on Paid Weapon Spawners!)
ZDF.Economy.ShopItems = {
    {id="revive_stim",cat="med",name="Стимулятор самореанимации",desc="Один подъём: удерживайте E 7 сек, когда вся команда ранена",cost=320},
    -- TAB 1: MEDICAL & ARMOR (Raised prices)
    { id = "med_vial",      cat = "med",  name = "Перевязочный пакет (+25 HP)",                     desc = "Быстрая полевая перевязка ран",                                     cost = 95 },
    { id = "med_kit",       cat = "med",  name = "Армейская аптечка (+65 HP)",                      desc = "Восстанавливает 65 единиц здоровья",                                cost = 210 },
    { id = "med_full",      cat = "med",  name = "Инъектор Адреналина (Полные 100% HP)",            desc = "Полностью восстанавливает здоровье бойца",                          cost = 380 },
    { id = "armor_cell",    cat = "med",  name = "Бронепластина HEV (+35 Брони)",                   desc = "Укрепляет бронежилет на +35 единиц",                                cost = 150 },
    { id = "armor_full",    cat = "med",  name = "Тяжёлый штурмовой бронежилет (100 Брони)",        desc = "Доводит броню игрока до максимума",                                 cost = 360 },
    { id = "med_drop_pack", cat = "med",  name = "Полевой мед-контейнер на пол (3 аптечки + 2 брони)", desc = "Выгружает физический запас медицины и брони для отряда",         cost = 480 },

    -- TAB 2: AMMO, TURRET BELTS & ENGINEER TOOLS (Raised prices)
    { id = "ammo_current",  cat = "ammo", name = "Патроны к текущему оружию (+4 магазина)",         desc = "Пополняет боезапас активного оружия в руках",                       cost = 140 },
    { id = "ammo_all",      cat = "ammo", name = "Большой армейский боекомплект (все калибры)",     desc = "Запас патронов 9мм, SMG, картечи, .357, AR2 и болтов",              cost = 420 },
    { id = "turret_belt1",  cat = "ammo", name = "Короб пулемётной ленты Турели (+1 шт.)",          desc = "Для перезарядки Турелей МК-1 и МК-2 через меню [R]",                cost = 280 },
    { id = "turret_belt3",  cat = "ammo", name = "Ящик из 3 коробов лент для Турелей",              desc = "Оптовый комплект из 3 коробов пулемётных лент",                     cost = 780 },
    { id = "welder_kit",    cat = "ammo", name = "Инженерный Сварочный Аппарат (+Монтировка)",      desc = "Качественный ремонт [R] идёт в 2 раза быстрее + чинит до 100%!",    cost = 350 },
    { id = "builder_tab",   cat = "ammo", name = "Инженерный Планшет Стройки Базы [F3]",            desc = "Выдаёт планшет для постройки стен, крыш, ловушек и турелей за $",   cost = 50 },
    { id = "cool_turrets",  cat = "ammo", name = "Азотная продувка всех турелей (0% нагрева)",      desc = "Радиус 500 от ПК • $1.5 за единицу нагрева • Только в перерыве",            cost = 160 },
    { id = "ammo_crate",    cat = "ammo", name = "Полевой Ящик Боеприпасов (6 раздач у ПК)",        desc = "Ставит ящик патронов рядом с терминалом для команды",               cost = 480 },
    { id = "grenades_frag", cat = "ammo", name = "Набор осколочных гранат (3 шт.)",                 desc = "Выдаёт 3 боевые осколочные гранаты",                                cost = 260 },
    { id = "grenades_alt",  cat = "ammo", name = "Подствольные гранаты SMG1 (3) + Шары AR2 (2)",    desc = "Спецбоеприпасы для альтернативного огня",                           cost = 310 },
    { id = "refill_crates", cat = "ammo", name = "Зарядить ближайшие устройства (от $35/заряд)",    desc = "Радиус 500 от ПК • Только владельцу • Цена по недостающим зарядам",  cost = 390 },
    { id = "repair_base",   cat = "ammo", name = "Сервис базы рядом (от $0.16/HP)",     desc = "Радиус 500 от ПК • Только в перерыве • Цена по объёму повреждений",              cost = 560 },
}

local ITEM_MAP = {}
for _, it in ipairs(ZDF.Economy.ShopItems) do
    ITEM_MAP[it.id] = it
end

function ZDF.Economy.GetCash(ply)
    if not IsValid(ply) then return 0 end
    return ply:GetNWInt("ZDF_Cash", cvStartCash:GetInt())
end

function ZDF.Economy.GetBelts(ply)
    if not IsValid(ply) then return 0 end
    return ply:GetNWInt("ZDF_TurretBelts", cvStartBelts:GetInt())
end

if SERVER then
    util.AddNetworkString("ZDF_OpenSupplyShop")
    util.AddNetworkString("ZDF_BuySupplyItem")

    -- Opens the Supply Shop UI on the given player's client (pcEnt may be NULL).
    function ZDF.Economy.OpenShop(ply, pcEnt)
        if not IsValid(ply) or not ply:IsPlayer() then return end
        net.Start("ZDF_OpenSupplyShop")
            net.WriteEntity(IsValid(pcEnt) and pcEnt or NULL)
        net.Send(ply)
    end

    function ZDF.Economy.SetCash(ply, val)
        if not IsValid(ply) then return end
        ply:SetNWInt("ZDF_Cash", math.max(0, math.floor(tonumber(val) or 0)))
    end

    function ZDF.Economy.AddCash(ply, delta)
        if not IsValid(ply) then return end
        ZDF.Economy.SetCash(ply, ZDF.Economy.GetCash(ply) + math.floor(tonumber(delta) or 0))
    end

    function ZDF.Economy.SetBelts(ply, val)
        if not IsValid(ply) then return end
        ply:SetNWInt("ZDF_TurretBelts", math.Clamp(math.floor(tonumber(val) or 0), 0, 99))
    end

    function ZDF.Economy.AddBelts(ply, delta)
        if not IsValid(ply) then return end
        ZDF.Economy.SetBelts(ply, ZDF.Economy.GetBelts(ply) + math.floor(tonumber(delta) or 0))
    end

    hook.Add("PlayerInitialSpawn", "ZDF_InitPlayerEconomy", function(ply)
        timer.Simple(0.2, function()
            if IsValid(ply) then
                if ply:GetNWBool("ZDF_EconReady", false) then return end
                local saved=ZDF.Siege and ZDF.Siege.Sessions and ZDF.Siege.Sessions[ply:SteamID64()]
                if saved then return end
                ply:SetNWBool("ZDF_EconReady", true)
                ZDF.Economy.SetCash(ply, cvStartCash:GetInt())
                ZDF.Economy.SetBelts(ply, cvStartBelts:GetInt())
            end
        end)
    end)

    -- Earn $ cash for killing zombies / NPCs (with Boss & Killstreak bonuses!)
    local function RewardKill(victim, attacker)
        if not IsValid(victim) or victim._zdfRewardPaid then return end
        local cls=victim:GetClass()
        if not victim:GetNWBool("ZDF_WaveNPC") and not string.find(cls,"zombie",1,true) and not string.find(cls,"headcrab",1,true) and not string.find(cls,"antlion",1,true) and not victim:IsNextBot() then return end
        victim._zdfRewardPaid=true
        local ownerPly = nil
        if IsValid(attacker) then
            if attacker:IsPlayer() then
                ownerPly = attacker
            elseif attacker.IsZDFTurret and attacker.GetTurretOwner and IsValid(attacker:GetTurretOwner()) then
                ownerPly = attacker:GetTurretOwner()
            elseif IsValid(attacker:GetOwner()) and attacker:GetOwner():IsPlayer() then
                ownerPly = attacker:GetOwner()
            end
        end
        if not IsValid(ownerPly) then return end

        local base = cvKillReward:GetInt()
        local maxHP = math.max(victim:GetMaxHealth() or 100, 50)
        -- ЖИРНЫЕ ЗОМБИ ПЛАТЯТ ЗА ЖИРНОСТЬ: +$6 за каждые 100 HP сверх базы (до +$60)
        local bonus = math.Clamp(math.floor((maxHP - 100) * 0.06), 0, 60)
        ownerPly._zdfStreak = (ownerPly._zdfStreak or 0) + 1
        -- СЕРИИ: каждые 10 убийств +$40, каждые 25 — +$100
        local streakBonus = 0
        if ownerPly._zdfStreak % 25 == 0 then
            streakBonus = 100
        elseif ownerPly._zdfStreak % 10 == 0 then
            streakBonus = 40
        end
        local turretKill=IsValid(victim._zdfLastTurretEnt) and CurTime()-(victim._zdfLastTurretHit or 0)<1
        -- Турельная добыча больше не нищая: 0.45 -> 0.75 (турели — главный DPS,
        -- а денег с них почти не было; ручные убийства всё ещё платят больше)
        -- «денег слишком много»: турельная добыча чуть порезана (0.75 -> 0.68)
        local mult=turretKill and 0.68 or 1
        local total = math.max(1,math.floor((base + bonus + streakBonus)*mult*(ZDF.Siege and ZDF.Siege.RewardScale:GetFloat() or 1)))
        ZDF.Economy.AddCash(ownerPly, total)
        if streakBonus > 0 then
            ownerPly:ChatPrint(string.format("[Серия %d убийств!] Бонус +$%d!", ownerPly._zdfStreak, streakBonus))
        end
    end

    hook.Add("OnNPCKilled", "ZDF_ZombieKillCashReward", function(npc, attacker)
        RewardKill(npc, attacker)
    end)

    hook.Add("EntityRemoved", "ZDF_NextBotKillCashReward", function(ent)
        if IsValid(ent) and ent.IsNextBot and ent:IsNextBot() and (ent:Health() or 1) <= 0 then
            RewardKill(ent, ent._zdfLastAttacker)
        end
    end)

    hook.Add("EntityTakeDamage", "ZDF_TrackNextBotAttacker", function(target, dmg)
        if IsValid(target) and target.IsNextBot and target:IsNextBot() then
            local att = dmg:GetAttacker()
            if IsValid(att) then target._zdfLastAttacker = att end
        end
    end)

    local function GiveAmmoForWeapon(ply, wep, mags)
        if not IsValid(ply) or not IsValid(wep) then return false end
        local pType = wep:GetPrimaryAmmoType()
        if pType and pType >= 0 then
            local clip = math.max(wep:GetMaxClip1() or 30, 12)
            ply:GiveAmmo(clip * (mags or 4), pType, false)
            return true
        end
        return false
    end

    local function GetDropSpot(ply, pcEnt)
        if IsValid(pcEnt) then
            return pcEnt:LocalToWorld(Vector(34, 0, 24))
        end
        return ply:EyePos() + ply:GetAimVector() * 42
    end

    local function SpawnDropEntity(cls, pos)
        local e = ents.Create(cls)
        if IsValid(e) then
            e:SetPos(pos + Vector(math.Rand(-8, 8), math.Rand(-8, 8), 4))
            e:Spawn()
            e:Activate()
        end
        return e
    end

    net.Receive("ZDF_BuySupplyItem", function(_, ply)
        if not IsValid(ply) or not ply:Alive() then return end
        local itemId   = net.ReadString()
        local dropPhys = net.ReadBool()
        local pcEnt    = net.ReadEntity()
        local quotedPrice = net.ReadUInt(24)

        local item = ITEM_MAP[itemId]
        if not item then return end
        if ply:GetNWBool("ZDF_Downed") or CurTime()<(ply._zdfShopAt or 0) then return end
        ply._zdfShopAt=CurTime()+0.5
        if ZDF.Siege and ZDF.Siege.Active() then
            if not IsValid(pcEnt) or pcEnt:GetClass()~="ent_zdf_supply_pc" or ply:GetPos():DistToSqr(pcEnt:GetPos())>220*220 or not ZDF.Siege.Powered(pcEnt) then
                ply:ChatPrint("[Терминал] Подойдите к работающему компьютеру снабжения.") return
            end
            local tr=util.TraceLine({start=ply:EyePos(),endpos=pcEnt:WorldSpaceCenter(),filter=ply,mask=MASK_SOLID})
            if tr.Hit and tr.Entity~=pcEnt then return end
        end

        local cost = item.cost
        if ply:GetNWString("ZDF_SurvClass", "") == "medic" and item.cat == "med" then
            cost = math.Round(cost * 0.8 / 5) * 5
        end

        local serviceTargets={}
        if itemId=="repair_base" or itemId=="refill_crates" or itemId=="cool_turrets" then
            if GetGlobalString("ZDF_WavePhase")=="wave" then ply:ChatPrint("[Сервис] Только между волнами.") return end
            cost,serviceTargets=ZDF.Siege.ServiceQuote(ply,pcEnt,itemId)
            if cost==0 then ply:ChatPrint("[Сервис] Нет объектов для обслуживания в радиусе 500.") return end
        end
        if quotedPrice~=cost then ply:ChatPrint("[Терминал] Цена изменилась. Откройте меню заново: сейчас $"..cost) return end
        local cash = ZDF.Economy.GetCash(ply)
        if cash < cost then
            ply:EmitSound("buttons/button10.wav", 66, 100, 0.85)
            ply:ChatPrint(string.format("[Терминал] Недостаточно средств! Нужно $%d (у вас $%d)", cost, cash))
            return
        end

        local dropPos = GetDropSpot(ply, pcEnt)

        if itemId == "revive_stim" then
            if ply:GetNWInt("ZDF_Stims")>=2 then ply:ChatPrint("[Медицина] Максимум 2 стимулятора.") return end
            ply:SetNWInt("ZDF_Stims",ply:GetNWInt("ZDF_Stims")+1)
        elseif itemId == "med_vial" then
            if not dropPhys and ply:Health() >= ply:GetMaxHealth() then
                ply:ChatPrint("[Терминал] У вас уже полное здоровье!")
                return
            end
            if dropPhys then SpawnDropEntity("item_healthvial", dropPos)
            else ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + 25)) ply:EmitSound("items/smallmedkit1.wav", 70, 100, 0.9) end

        elseif itemId == "med_kit" then
            if not dropPhys and ply:Health() >= ply:GetMaxHealth() then
                ply:ChatPrint("[Терминал] У вас уже полное здоровье!")
                return
            end
            if dropPhys then SpawnDropEntity("item_healthkit", dropPos)
            else ply:SetHealth(math.min(ply:GetMaxHealth(), ply:Health() + 65)) ply:EmitSound("items/smallmedkit1.wav", 72, 100, 1.0) end

        elseif itemId == "med_full" then
            if ply:Health() >= ply:GetMaxHealth() then
                ply:ChatPrint("[Терминал] У вас уже 100% здоровья!")
                return
            end
            ply:SetHealth(ply:GetMaxHealth())
            ply:EmitSound("items/smallmedkit1.wav", 74, 100, 1.0)

        elseif itemId == "armor_cell" then
            local maxA = ply:GetMaxArmor() > 0 and ply:GetMaxArmor() or 100
            if not dropPhys and ply:Armor() >= maxA then
                ply:ChatPrint("[Терминал] Ваша броня уже заряжена до максимума!")
                return
            end
            if dropPhys then SpawnDropEntity("item_battery", dropPos)
            else ply:SetArmor(math.min(maxA, ply:Armor() + 35)) ply:EmitSound("items/battery_pickup.wav", 72, 100, 0.95) end

        elseif itemId == "armor_full" then
            local maxA = ply:GetMaxArmor() > 0 and ply:GetMaxArmor() or 100
            if ply:Armor() >= maxA then
                ply:ChatPrint("[Терминал] Ваша броня уже на 100%!")
                return
            end
            ply:SetArmor(maxA)
            ply:EmitSound("items/battery_pickup.wav", 74, 100, 1.0)

        elseif itemId == "med_drop_pack" then
            for i = 1, 3 do SpawnDropEntity("item_healthkit", dropPos + Vector(0, (i - 2) * 10, 4)) end
            for i = 1, 2 do SpawnDropEntity("item_battery", dropPos + Vector(10, (i - 1.5) * 12, 8)) end
            ply:EmitSound("items/ammo_pickup.wav", 72, 100, 0.95)

        elseif itemId == "ammo_current" then
            local wep = ply:GetActiveWeapon()
            if not GiveAmmoForWeapon(ply, wep, 4) then
                ply:GiveAmmo(90, "SMG1", false)
                ply:GiveAmmo(36, "Pistol", false)
                ply:GiveAmmo(18, "Buckshot", false)
            end
            ply:EmitSound("items/ammo_pickup.wav", 72, 100, 0.95)

        elseif itemId == "ammo_all" then
            ply:GiveAmmo(120, "Pistol", false)
            ply:GiveAmmo(225, "SMG1", false)
            ply:GiveAmmo(48,  "Buckshot", false)
            ply:GiveAmmo(36,  "357", false)
            ply:GiveAmmo(180, "AR2", false)
            ply:GiveAmmo(24,  "XBowBolt", false)
            ply:EmitSound("items/ammo_pickup.wav", 74, 100, 1.0)

        elseif itemId == "turret_belt1" then
            ZDF.Economy.AddBelts(ply, 1)
            ply:EmitSound("items/ammo_pickup.wav", 72, 100, 0.95)

        elseif itemId == "turret_belt3" then
            ZDF.Economy.AddBelts(ply, 3)
            ply:EmitSound("items/ammo_pickup.wav", 74, 100, 1.0)

        elseif itemId == "welder_kit" then
            if ply:GetNWBool("ZDF_HasWelderKit", false) then
                ply:ChatPrint("[Терминал] У вас уже куплен Инженерный Сварочный Аппарат!")
                return
            end
            ply:SetNWBool("ZDF_HasWelderKit", true)
            ply:Give("weapon_crowbar")
            ply:EmitSound("items/suitchargeok1.wav", 74, 100, 1.0)
            ply:ChatPrint("[Терминал] Сварочный Аппарат получен: ремонт через [R] ускорен в 2 раза!")

        elseif itemId == "builder_tab" then
            ply:Give("weapon_zdf_builder")
            ply:SelectWeapon("weapon_zdf_builder")
            ply:EmitSound("buttons/button14.wav", 70, 100, 0.9)

        elseif itemId == "cool_turrets" then
            local cooled = 0
            for e in pairs(serviceTargets) do
                if IsValid(e) and e.IsZDFTurret and e.GetBarrelHeat and (e:GetBarrelHeat() > 0 or e:GetOverheated()) then
                    e:SetBarrelHeat(0)
                    e:SetOverheated(false)
                    cooled = cooled + 1
                end
            end
            if cooled == 0 then
                ply:ChatPrint("[Терминал] Все турели сейчас холодные!")
                return
            end
            ply:EmitSound("weapons/physcannon/superphys_small_zap1.wav", 72, 100, 0.85)

        elseif itemId == "ammo_crate" then
            local crate = ents.Create("ent_zdf_ammo_crate")
            if IsValid(crate) then
                crate:SetPos(dropPos)
                crate:SetAngles(Angle(0, ply:EyeAngles().y + 180, 0))
                crate:Spawn()
                crate:Activate()
            end
            ply:EmitSound("physics/metal/metal_box_impact_hard2.wav", 72, 100, 0.9)

        elseif itemId == "grenades_frag" then
            ply:Give("weapon_frag")
            ply:GiveAmmo(3, "Grenade", false)
            ply:EmitSound("items/ammo_pickup.wav", 72, 100, 0.95)

        elseif itemId == "grenades_alt" then
            ply:GiveAmmo(3, "SMG1_Grenade", false)
            ply:GiveAmmo(2, "AR2AltFire", false)
            ply:EmitSound("items/ammo_pickup.wav", 72, 100, 0.95)

        elseif itemId == "refill_crates" then
            local cnt = 0
            for e in pairs(serviceTargets) do
                if IsValid(e) and e.IsZDFortification and e.GetChargesLeft and e.GetMaxCharges then
                    if e:GetChargesLeft() < e:GetMaxCharges() then
                        e:SetChargesLeft(e:GetMaxCharges())
                        cnt = cnt + 1
                    end
                end
            end
            if cnt == 0 then
                ply:ChatPrint("[Терминал] Все ящики, станции и ловушки уже заряжены на 100%!")
                return
            end
            ply:EmitSound("items/suitchargeok1.wav", 74, 100, 0.95)

        elseif itemId == "repair_base" then
            local repaired = 0
            for e in pairs(serviceTargets) do
                if IsValid(e) and e.IsZDFortification and e.GetStructHP and e.GetMaxStructHP then
                    if e:GetStructHP() < e:GetMaxStructHP() or (e.GetIsBroken and e:GetIsBroken()) then
                        e:SetStructHP(e:GetMaxStructHP())
                        if e.SetIsBroken then e:SetIsBroken(false) end
                        if e.SetBarrelHeat then e:SetBarrelHeat(0) end
                        if e.SetOverheated then e:SetOverheated(false) end
                        repaired = repaired + 1
                    end
                end
            end
            if repaired == 0 then
                ply:ChatPrint("[Терминал] Все постройки и турели базы уже на 100% прочности!")
                return
            end
            ply:ChatPrint("[Терминал] Отремонтировано объектов базы: " .. repaired)
            ply:EmitSound("doors/door_metal_large_close2.wav", 74, 100, 0.9)
        end

        ZDF.Economy.AddCash(ply, -cost)
        if IsValid(pcEnt) then
            pcEnt:EmitSound("buttons/button14.wav", 68, 100, 0.8)
        end
    end)

    concommand.Add("zdf_give_cash", function(ply, _, args)
        if IsValid(ply) and not ply:IsAdmin() and not game.SinglePlayer() then return end
        local amt = tonumber(args[1]) or 1000
        local target = IsValid(ply) and ply or player.GetAll()[1]
        if IsValid(target) then
            ZDF.Economy.AddCash(target, amt)
            target:ChatPrint("[Zombie Defense] Начислено $" .. amt)
        end
    end)
else
    local shopFrame = nil

    function ZDF.Economy.OpenShop(pcEnt)
        if not IsValid(pcEnt) then
            local p=LocalPlayer()
            for _,e in ipairs(ents.FindByClass("ent_zdf_supply_pc")) do
                if IsValid(p) and p:GetPos():DistToSqr(e:GetPos())<220*220 then pcEnt=e break end
            end
        end
        if not IsValid(pcEnt) then notification.AddLegacy("Подойдите к компьютеру снабжения",NOTIFY_HINT,3) return end
        if IsValid(shopFrame) then shopFrame:Remove() end

        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local f = vgui.Create("DFrame")
        shopFrame = f
        f:SetSize(math.min(820, ScrW() - 40), math.min(580, ScrH() - 40))
        f:Center()
        f:SetTitle("")
        f:MakePopup()
        f.Paint = function(s, w, h)
            draw.RoundedBox(8, 0, 0, w, h, Color(13, 18, 24, 248))
            surface.SetDrawColor(75, 225, 138, 220)
            surface.DrawOutlinedRect(0, 0, w, h, 2)
            draw.SimpleText("ТЕРМИНАЛ СНАБЖЕНИЯ, СВАРКИ И СТРОЙКИ БАЗЫ", "ZDF_UI_Bold", 16, 18, Color(92, 238, 148), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText("Оружие покупается на Спавнерах Оружия ($ + КД)!  •  [F3] Планшет Постройки", "ZDF_UI_Small", 16, 39, Color(175, 198, 218), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local cash  = ZDF.Economy.GetCash(ply)
            local belts = ZDF.Economy.GetBelts(ply)
            draw.SimpleText(string.format("СЧЁТ: $%d   |   ЛЕНТЫ ТУРЕЛИ: %d шт.", cash, belts), "ZDF_UI_Bold", w - 52, 22, Color(125, 255, 165), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local dropPhysMode = false
        local dropChk = vgui.Create("DCheckBoxLabel", f)
        dropChk:SetPos(16, 58)
        dropChk:SetFont("ZDF_UI_Small")
        dropChk:SetText("Выгружать купленную медицину/броню на пол у терминала (для союзников)")
        dropChk:SizeToContents()
        dropChk.OnChange = function(_, v) dropPhysMode = v end

        local tabs = {
            { key = "med",   title = "МЕДИЦИНА И БРОНЯ" },
            { key = "ammo",  title = "ПАТРОНЫ, ТУРЕЛИ И СВАРКА" },
            { key = "build", title = "СТРОЙКА ПОСТРОЕК ($)" },
        }
        local activeTab = "med"

        local tabBar = vgui.Create("DPanel", f)
        tabBar:SetPos(14, 82)
        tabBar:SetSize(f:GetWide() - 28, 36)
        tabBar.Paint = nil

        local scroll = vgui.Create("DScrollPanel", f)
        scroll:SetPos(14, 124)
        scroll:SetSize(f:GetWide() - 28, f:GetTall() - 138)

        local function AddRow(title, desc, cost, onClick)
            local row = scroll:Add("DPanel")
            row:Dock(TOP)
            row:DockMargin(0, 0, 6, 6)
            row:SetTall(56)
            row.Paint = function(s, w, h)
                draw.RoundedBox(6, 0, 0, w, h, Color(22, 29, 38, 242))
                surface.SetDrawColor(52, 68, 86, 190)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
                draw.SimpleText(title, "ZDF_UI_Bold", 12, 17, Color(236, 244, 252), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(desc, "ZDF_UI_Small", 12, 38, Color(165, 185, 205), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            local btn = vgui.Create("DButton", row)
            btn:Dock(RIGHT)
            btn:DockMargin(8, 9, 8, 9)
            btn:SetWide(160)
            btn:SetText(string.format("КУПИТЬ  $%d", cost))
            btn:SetFont("ZDF_UI_Bold")
            btn:SetTextColor(color_white)
            btn.Paint = function(s, w, h)
                local afford = ZDF.Economy.GetCash(ply) >= cost
                draw.RoundedBox(6, 0, 0, w, h, afford and (s:IsHovered() and Color(42, 145, 86) or Color(30, 112, 66)) or Color(92, 42, 42))
            end
            btn.DoClick = function()
                surface.PlaySound("buttons/button14.wav")
                onClick()
            end
        end

        local function Populate()
            scroll:Clear()
            if activeTab == "build" then
                for _, bp in ipairs(ZDF.Builder.Catalog or {}) do
                    local cost = ZDF.Builder.GetDiscountedCost(ply, bp.cost)
                    AddRow("[" .. bp.cat .. "]  " .. bp.name, bp.desc .. "  (выдаёт Планшет Постройки)", cost, function()
                        net.Start("ZDF_SelectBlueprint")
                            net.WriteUInt(bp.index, 8)
                        net.SendToServer()
                        f:Close()
                    end)
                end
                return
            end

            for _, it in ipairs(ZDF.Economy.ShopItems) do
                if it.cat == activeTab then
                    local cost = it.cost
                    if ply:GetNWString("ZDF_SurvClass", "") == "medic" and it.cat == "med" then
                        cost = math.Round(cost * 0.8 / 5) * 5
                    end
                    if it.id=="repair_base" or it.id=="refill_crates" or it.id=="cool_turrets" then cost=ZDF.Siege.ServiceQuote(ply,pcEnt,it.id) end
                    AddRow(it.name, it.desc, cost, function()
                        net.Start("ZDF_BuySupplyItem")
                            net.WriteString(it.id)
                            net.WriteBool(dropPhysMode)
                            net.WriteEntity(IsValid(pcEnt) and pcEnt or NULL)
                            net.WriteUInt(cost,24)
                        net.SendToServer()
                    end)
                end
            end
        end

        local xOff = 0
        local tabW = math.floor((f:GetWide() - 40) / #tabs)
        for _, tb in ipairs(tabs) do
            local b = vgui.Create("DButton", tabBar)
            b:SetPos(xOff, 0)
            b:SetSize(tabW - 6, 34)
            b:SetText(tb.title)
            b:SetFont("ZDF_UI_Bold")
            b:SetTextColor(color_white)
            b.Paint = function(s, w, h)
                draw.RoundedBox(6, 0, 0, w, h, (activeTab == tb.key) and Color(36, 128, 80) or Color(26, 34, 45))
            end
            b.DoClick = function()
                activeTab = tb.key
                surface.PlaySound("buttons/button15.wav")
                Populate()
            end
            xOff = xOff + tabW
        end

        Populate()
    end
    net.Receive("ZDF_OpenSupplyShop",function() ZDF.Economy.OpenShop(net.ReadEntity()) end)
end
