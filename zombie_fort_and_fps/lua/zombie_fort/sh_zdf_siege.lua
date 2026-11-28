ZDF = ZDF or {}
ZDF.Siege = ZDF.Siege or {}
local S = ZDF.Siege
S.Version = "4.0.0"
S.Enabled = CreateConVar("zdf_siege_enabled", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Siege economy and base systems", 0, 1)
S.Power = CreateConVar("zdf_power_required", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Require generator power (0 = техника и турели работают без генератора)", 0, 1)
S.Revive = CreateConVar("zdf_revive_enabled", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Enable downed state", 0, 1)
S.ReviveAlways = CreateConVar("zdf_revive_always", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Нокдаун и ревайв работают и вне волн (свободный режим/Sandbox)", 0, 1)
S.SelfRevive = CreateConVar("zdf_self_revive", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Allow paid solo revival", 0, 1)
S.RewardScale = CreateConVar("zdf_income_scale", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Income multiplier", 0.1, 5)
S.ZombieHPScale = CreateConVar("zdf_zombie_hp_scale", "1", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Общий множитель HP зомби (0.1..3): зомби слишком живучие? поставь 0.5", 0.1, 3)
S.TeamManage = CreateConVar("zdf_team_manage", "0", FCVAR_ARCHIVE + FCVAR_REPLICATED, "1 = союзники могут обслуживать постройки друг друга (ремонт/апгрейд/разбор), 0 = только владелец и админ", 0, 1)

-- ИСПРАВЛЕНО («мне мешает питание»): электросеть теперь по умолчанию ВЫКЛЮЧЕНА.
-- Осадная система (волны, платные ремонты, экономика) остаётся как была!
-- Одноразовая миграция: если у игрока в архиве остался zdf_power_required 1 от прошлых версий —
-- один раз переводим в 0. Файл-флаг гарантирует, что ручное включение (zdf_power_required 1)
-- больше никогда не будет перезаписано.
if SERVER and not file.Exists("zdf_power_default_off.txt", "DATA") then
    file.Write("zdf_power_default_off.txt", "1")
    timer.Simple(1.5, function()
        if GetConVar("zdf_power_required") then
            RunConsoleCommand("zdf_power_required", "0")
            print("[ZDF] Электросеть по умолчанию ВЫКЛЮЧЕНА (zdf_power_required 0): турели, ПК, склады и прожекторы работают без генератора.")
            print("[ZDF] Хотите вернуть генераторную механику: zdf_power_required 1 (больше автоматически не переключится).")
        end
    end)
end
S.Loads = {ent_zdf_autoturret=3,ent_zdf_heavyturret=5,ent_zdf_radar_beacon=2,
 ent_zdf_medical_station=2,ent_zdf_armor_station=2,ent_zdf_electric_trap=2,
 ent_zdf_floodlight=1,ent_zdf_turret_terminal=1,ent_zdf_supply_pc=1,ent_zdf_supply_depot=2}
S.Profiles = {
 precision={name="Точность / дальность",cost=740,range=1.5,spread=0.45,rate=1.20,damage=1.3,heat=0.85,ammo=1},
 suppress={name="Подавление / боезапас",cost=920,range=0.9,spread=1.35,rate=0.72,damage=0.9,heat=1.2,ammo=1.6}
}
function S.Active() return S.Enabled:GetBool() end
function S.Powered(e)
 return not S.Active() or not S.Power:GetBool() or not S.Loads[e:GetClass()] or e:GetNWBool("ZDF_Powered", false)
end
function S.Profile(e) return S.Profiles[e:GetNWString("ZDF_Profile", "")] end
function S.CanManage(p,e)
 if not IsValid(p) or not p:Alive() or p:GetNWBool("ZDF_Downed") or not IsValid(e) then return false end
 if p:GetPos():DistToSqr(e:GetPos()) > 220*220 then return false end
 local tr=util.TraceLine({start=p:EyePos(),endpos=e:WorldSpaceCenter(),filter=p,mask=MASK_SOLID})
 if tr.Hit and tr.Entity~=e then return false end
 local owner=e:GetNWString("ZDF_OwnerID", "")
 -- ИСПРАВЛЕНО («почему я могу всё чинить и улучшать»): раньше бесхозяйная постройка
 -- (owner пуст, например спавн через Q-меню) была общей для всех, а чужие постройки
 -- тоже обслуживались. Теперь: бесхозяйные — только админ (или тот, кто её заспавнил,
 -- если владелец определим); чужие — только админ или союзник при zdf_team_manage 1.
 if owner=="" then
  return p:IsAdmin() or e._zdfBuilderOwner==p
 end
 if owner==p:SteamID64() then return true end
 if p:IsAdmin() then return true end
 if S.TeamManage and S.TeamManage:GetBool() then
  local bOwner=e._zdfBuilderOwner
  if IsValid(bOwner) and bOwner:IsPlayer() and bOwner:Team()==p:Team() then return true end
 end
 return false
end
function S.Cost(p, base) return ZDF.Builder.GetDiscountedCost(p, base) end
function S.RepairCost(p,e)
 local missing=math.max(0,e:GetMaxStructHP()-e:GetStructHP())
 return S.Cost(p,math.max(35,math.ceil(missing*0.13/5)*5))
end
function S.GetRefund(e)
 return math.floor((e._zdfInvestedCash or 0)*0.30*math.Clamp(e:GetStructHP()/math.max(1,e:GetMaxStructHP()),0,1))
end
ZDF.Siege.Shapes = {
 ["ent_zdf_blast_pillar"] = {{Vector(-26, -26, 0),Vector(26, 26, 98)}},
 ["ent_zdf_roof_slab"] = {{Vector(-62, -62, 0),Vector(62, 62, 8)}},
 ["ent_zdf_window_wall"] = {{Vector(-5.8, -56, 0),Vector(5.8, 56, 102)},{Vector(-5.8, -56,  0),Vector(5.8,  56,  45)},{Vector(-5.8, -56, 77),Vector(5.8,  56, 102)},{Vector(-5.8, -56, 45),Vector(5.8, -34,  77)},{Vector(-5.8,  34, 45),Vector(5.8,  56,  77)}},
 ["ent_zdf_wooden_barricade"] = {{Vector(-7, -52, 0),Vector(7, 52, 86)},{Vector(-7, -52, 0),Vector(7, 52, 50)},{Vector(-7, -52, 64),Vector(7, 52, 86)},{Vector(-7, -52, 50),Vector(7, -38, 64)},{Vector(-7,  38, 50),Vector(7,  52, 64)}},
 ["ent_zdf_razor_trap"] = {{Vector(-14, -48, 0),Vector(14, 48, 4)},{Vector(-15, -48, 0),Vector(15, 48, 28)}},
 ["ent_zdf_floodlight"] = {{Vector(-13, -13, 0),Vector(13, 13, 62)}},
 ["ent_zdf_barbed_wire"] = {{Vector(-14, -52, 0),Vector(14, 52, 34)},{Vector(-4, -52, 0),Vector(4, -46, 36)},{Vector(-4,  46, 0),Vector(4,  52, 36)}},
 ["ent_zdf_bunker_roof"] = {{Vector(-54, -54, 94),Vector(54, 54, 102)},{Vector(-54, -54, 0),Vector(-47, -47, 94)},{Vector( 47, -54, 0),Vector( 54, -47, 94)},{Vector(-54,  47, 0),Vector(-47,  54, 94)},{Vector( 47,  47, 0),Vector( 54,  54, 94)}},
 ["ent_zdf_radar_beacon"] = {{Vector(-14, -14, 0),Vector(14, 14, 62)}},
 ["ent_zdf_czech_hedgehog"] = {{Vector(-28, -28, 0),Vector(28, 28, 52)},{Vector(-8, -8, 16),Vector(8, 8, 34)}},
 ["ent_zdf_medical_station"] = {{Vector(-14, -22, 0),Vector(14, 22, 62)}},
 ["ent_zdf_chainlink_wall"] = {{Vector(-5, -54, 0),Vector(5, 54, 96)},{Vector(-5, -54, 0),Vector(5, -48, 96)},{Vector(-5,  48, 0),Vector(5,  54, 96)},{Vector(-5, -48, 0),Vector(5,  48, 12)},{Vector(-5, -48, 90),Vector(5,  48, 96)}},
 ["ent_zdf_autoturret"] = {{Vector(-18, -18, 0),Vector(18, 18, 48)}},
 ["ent_zdf_pillbox_corner"] = {{Vector(-16, -56, 0),Vector(16, 56, 98)},{Vector(-16, -56, 0),Vector(16, 56, 50)},{Vector(-16, -56, 66),Vector(16, 56, 98)},{Vector(-16, -56, 50),Vector(16, -34, 66)},{Vector(-16,  34, 50),Vector(16,  56, 66)}},
 ["ent_zdf_electric_trap"] = {{Vector(-34, -34, 0),Vector(34, 34, 3.5)}},
 ["ent_zdf_turret_terminal"] = {{Vector(-13, -18, 0),Vector(13, 18, 56)}},
 ["ent_zdf_ammo_crate"] = {{Vector(-13, -21, 0),Vector(13, 21, 22)}},
 ["ent_zdf_bunker_door"] = {{Vector(-5.5, -35, 0),Vector(5.5, -29, 102)},{Vector(-5.5,  29, 0),Vector(5.5,  35, 102)},{Vector(-6.0, -35, 94),Vector(6.0,  35, 102)},{Vector(-5.5, -82, 0),Vector(5.5, -35, 102)},{Vector(-5.5,  35, 0),Vector(5.5,  82, 102)},{Vector(-58, -32.0, 1),Vector(0,  -26.8, 94)},{Vector(0,   -32.0, 1),Vector(58, -26.8, 94)},{Vector(-3.2, -29, 0),Vector(3.2, 29, 94)},{Vector(-3.2, -29,  0),Vector(3.2,  29, 53)},{Vector(-3.2, -29, 71),Vector(3.2,  29, 94)},{Vector(-3.2, -29, 53),Vector(3.2, -12, 71)},{Vector(-3.2,  12, 53),Vector(3.2,  29, 71)}},
 ["ent_zdf_sandbag_wall"] = {{Vector(-12, -52, 0),Vector(12, 52, 44)}},
 ["ent_zdf_incendiary_mine"] = {{Vector(-32, -32, 0),Vector(32, 32, 4)}},
 ["ent_zdf_supply_pc"] = {{Vector(-15, -24, 0),Vector(15, 24, 54)}},
 ["ent_zdf_solid_wall"] = {{Vector(-6, -56, 0),Vector(6, 56, 102)}},
 ["ent_zdf_armor_station"] = {{Vector(-14, -22, 0),Vector(14, 22, 62)}},
 ["ent_zdf_watchtower"] = {{Vector(-38, -46, 44),Vector(38, 46, 50)},{Vector(-38, -46, 0),Vector(-30, -38, 44)},{Vector( 30, -46, 0),Vector( 38, -38, 44)},{Vector(-38,  38, 0),Vector(-30,  46, 44)},{Vector( 30,  38, 0),Vector( 38,  46, 44)},{Vector(-66, -26, 0),Vector(-52, 26, 15)},{Vector(-54, -26, 15),Vector(-40, 26, 30)},{Vector(-44, -26, 30),Vector(-34, 26, 44)},{Vector( 32, -46, 50),Vector( 38,  46, 84)},{Vector(-38, -46, 50),Vector( 32, -40, 80)},{Vector(-38,  40, 50),Vector( 32,  46, 80)}},
}
ZDF.Siege.Shapes.ent_zdf_heavyturret = ZDF.Siege.Shapes.ent_zdf_autoturret

S.Shapes.ent_zdf_bunker_door={
 {Vector(-5.5,-35,0),Vector(5.5,-29,102)}, {Vector(-5.5,29,0),Vector(5.5,35,102)},
 {Vector(-6,-35,94),Vector(6,35,102)}, {Vector(-3.2,-29,0),Vector(3.2,29,94)}
}
S.Shapes.ent_zdf_doorway_module={
 {Vector(-5.5,-82,0),Vector(5.5,-29,102)}, {Vector(-5.5,29,0),Vector(5.5,82,102)},
 {Vector(-6,-35,94),Vector(6,35,102)}, {Vector(-3.2,-29,0),Vector(3.2,29,94)}
}
S.Shapes.ent_zdf_stair_ramp={}
for i=0,6 do
 local x=-56+i*16;local z=(i+1)*14
 S.Shapes.ent_zdf_stair_ramp[#S.Shapes.ent_zdf_stair_ramp+1]={Vector(x,-24,math.max(0,z-16)),Vector(x+18,24,z)}
end
S.Shapes.ent_zdf_generator={{Vector(-23,-17,0),Vector(23,17,42)}}
S.Shapes.ent_zdf_supply_depot={{Vector(-24,-20,0),Vector(24,20,38)}}
S.ShelterParts={
 {cls="ent_zdf_solid_wall",pos=Vector(-54,0,0),yaw=0},
 {cls="ent_zdf_solid_wall",pos=Vector(54,0,0),yaw=0},
 {cls="ent_zdf_solid_wall",pos=Vector(0,54,0),yaw=90},
 {cls="ent_zdf_doorway_module",pos=Vector(0,-54,0),yaw=90},
 {cls="ent_zdf_bunker_roof",pos=Vector(0,0,0),yaw=0}
}
local function AddBlueprint(cls,name,cost,cat,desc)
 local item={cls=cls,name=name,cost=cost,cat=cat,yaw=0,desc=desc,index=#ZDF.Builder.Catalog+1}
 ZDF.Builder.Catalog[item.index]=item; ZDF.Builder.ByClass[cls]=item
end
-- Correct an old catalog typo that pointed at a nonexistent SENT.
local old=ZDF.Builder.ByClass.ent_zdf_bunker_wall
if old then old.cls="ent_zdf_solid_wall";ZDF.Builder.ByClass.ent_zdf_bunker_wall=nil;ZDF.Builder.ByClass[old.cls]=old end
AddBlueprint("ent_zdf_generator","Дизельный генератор (12 кВт)",850,"Техника","Радиус 600 • Топливо на 180 сек • [Ctrl+R]: заправка $160 • НУЖЕН только при включённом питании")
AddBlueprint("ent_zdf_supply_depot","Автоматический склад лент",680,"Техника","Радиус 350 • [Ctrl+R]: загрузить ваши короба • E: вкл/выкл")
AddBlueprint("zdf_shelter_kit","Комплект полевого убежища",2450,"Крыши","5 отдельных модулей: 3 стены, вход и крыша • Ставить на ровную землю")

function S.Parts(cls)
 if cls=="zdf_shelter_kit" then return S.ShelterParts end
 return {{cls=cls,pos=vector_origin,yaw=0}}
end
-- Rotated box -> conservative world AABB, reused by server and preview.
function S.WorldBounds(mi,ma,pos,ang)
 local lo,hi=Vector(1e9,1e9,1e9),Vector(-1e9,-1e9,-1e9)
 for _,v in ipairs(ZDF.MakeBoxVerts(mi,ma,pos,ang)) do
  lo.x=math.min(lo.x,v.x);lo.y=math.min(lo.y,v.y);lo.z=math.min(lo.z,v.z)
  hi.x=math.max(hi.x,v.x);hi.y=math.max(hi.y,v.y);hi.z=math.max(hi.z,v.z)
 end
 return lo,hi
end
function S.GetPlacement(p,cls,rot)
 local info=ZDF.Builder.ByClass[cls]; if not info then return nil,nil,false,"Неизвестный чертёж" end
 local tr=util.TraceLine({start=p:EyePos(),endpos=p:EyePos()+p:GetAimVector()*300,filter=p,mask=MASK_SOLID})
 if not tr.Hit or tr.StartSolid or tr.HitNormal.z<0.65 then return tr.HitPos,angle_zero,false,"Нужна ровная опора" end
 local yaw=math.Round((p:EyeAngles().y+(info.yaw or 0)+(rot or 0))/45)*45
 local ang=Angle(0,yaw,0);local pos=tr.HitPos+Vector(0,0,1.5)
 if info.cat=="Стены" and not p:KeyDown(IN_WALK) then
  local shape=S.Shapes[cls];local width=shape and math.max(math.abs(shape[1][1].y),math.abs(shape[1][2].y)) or 56
  local best=34*34
  for _,e in ipairs(ents.FindInSphere(pos,210)) do
   local item=ZDF.Builder.ByClass[e:GetClass()]
   if item and item.cat=="Стены" and math.abs(e:GetPos().z-pos.z)<12 then
    local sh=S.Shapes[e:GetClass()];local w=sh and math.max(math.abs(sh[1][1].y),math.abs(sh[1][2].y)) or 56
    for _,sign in ipairs({-1,1}) do
     local a=e:LocalToWorld(Vector(0,sign*w,0))
     for _,side in ipairs({-1,1}) do
      local candidate=a-ang:Right()*(side*width)
      local d=candidate:DistToSqr(pos)
      if d<best then pos=candidate;best=d end
     end
    end
   end
  end
 end
 local count=0
 for _,part in ipairs(S.Parts(cls)) do
  local pp,aa=LocalToWorld(part.pos,Angle(0,part.yaw,0),pos,ang)
  for _,box in ipairs(S.Shapes[part.cls] or {{Vector(-20,-20,0),Vector(20,20,60)}}) do
   count=count+1
   local lo,hi=S.WorldBounds(box[1],box[2],pp,aa)
   local center=(lo+hi)*0.5; local ext=(hi-lo)*0.5-Vector(0.9,0.9,0.9)
   ext.x=math.max(0.2,ext.x);ext.y=math.max(0.2,ext.y);ext.z=math.max(0.2,ext.z)
   local hit=util.TraceHull({start=center,endpos=center,mins=-ext,maxs=ext,mask=MASK_SOLID,filter=function(e)
    return not e:GetNWBool("ZDF_Ghost",false)
   end})
   if hit.Hit or hit.StartSolid then return pos,ang,false,"Место занято" end
  end
  local ground=util.TraceLine({start=pp+Vector(0,0,4),endpos=pp-Vector(0,0,16),filter=p,mask=MASK_SOLID})
  if not ground.Hit then return pos,ang,false,"Нет опоры под модулем" end
 end
 -- ПРОВЕРКА «ЗА ПРЕДЕЛАМИ КАРТЫ» УДАЛЕНА: ни util.IsInWorld, ни Vector:IsInWorld
 -- в текущей сборке GMod не существует (краш превью). Выход за карту и так
 -- отсекается выше: без опоры под модулем («Нет опоры») и по пересечению
 -- с геометрией мира («Место занято»).
 if ZDF.Economy.GetCash(p)<S.Cost(p,info.cost) then return pos,ang,false,"Не хватает денег" end
 return pos,ang,true,"ЛКМ: построить • ALT: без привязки"
end

function S.ServiceQuote(p,pc,id)
 local targets={};local cost=0
 if not IsValid(pc) then return 0,targets end
 for _,e in ipairs(ents.FindInSphere(pc:GetPos(),500)) do
  if e.IsZDFortification and e.GetStructHP and (e:GetNWString("ZDF_OwnerID","")=="" or e:GetNWString("ZDF_OwnerID")==p:SteamID64() or p:IsAdmin()) then
   local price=0
   if id=="repair_base" and e:GetStructHP()<e:GetMaxStructHP() then price=math.ceil((e:GetMaxStructHP()-e:GetStructHP())*0.16)
   elseif id=="refill_crates" and e.GetChargesLeft then price=math.max(0,e:GetMaxCharges()-e:GetChargesLeft())*35
   elseif id=="cool_turrets" and e.IsZDFTurret then price=math.ceil(e:GetBarrelHeat()*1.5) end
   if price>0 then targets[e]=true;cost=cost+price end
  end
 end
 return cost,targets
end

if SERVER then return end
hook.Add("ZDF_ExtraContextButtons","ZDF_SiegeButtons",function(e,add)
 if not S.Active() then return end
 local p=LocalPlayer()
 add("АВАРИЙНЫЙ РЕМОНТ — $"..S.Cost(p,65),"2 секунды, не выше 60% HP, кулдаун 12 сек","siege_patch")
 if S.Loads[e:GetClass()] and S.Power and S.Power:GetBool() then
  -- Кнопка видна ТОЛЬКО когда электросеть включена (zdf_power_required 1):
  -- по умолчанию питание отключено и эта кнопка только мусорила в меню.
  add(e:GetNWBool("ZDF_PowerOff") and "ВКЛЮЧИТЬ ПИТАНИЕ" or "ОТКЛЮЧИТЬ ПИТАНИЕ","Освобождает мощность генератора","siege_power")
 end
 if e:GetClass()=="ent_zdf_generator" then
  add("ЗАПРАВИТЬ ГЕНЕРАТОР — $160","+180 сек топлива, предел 360 сек","siege_fuel")
 elseif e:GetClass()=="ent_zdf_supply_depot" then
  add("ЗАГРУЗИТЬ 1 КОРОБ ИЗ ИНВЕНТАРЯ","Склад сам заряжает пустые турели в радиусе 350","siege_load")
  add("ВЫГРУЗИТЬ 1 КОРОБ","Вернуть короб владельцу склада","siege_unload")
 end
 if e.IsZDFTurret and e:GetNWString("ZDF_Profile","")=="" then
  for _,key in ipairs({"precision","suppress"}) do
   local cfg=S.Profiles[key]
   add("СПЕЦИАЛИЗАЦИЯ: "..cfg.name.." — $"..cfg.cost,"Необратимый выбор • Совместим с Mk.II / Mk.III","siege_profile_"..key)
  end
 end
end)
