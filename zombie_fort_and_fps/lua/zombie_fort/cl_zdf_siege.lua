local S=ZDF.Siege
local preview={next=0}
local function GetPreview()
 local p=LocalPlayer();if not IsValid(p) or not p:Alive() or p:GetNWBool("ZDF_Downed") then return nil end
 local w=p:GetActiveWeapon();if not IsValid(w) or w:GetClass()~="weapon_zdf_builder" then return nil end
 local bp=w:GetSelectedBlueprint();if not bp then return nil end
 if RealTime()>=preview.next then
  preview.next=RealTime()+0.06
  preview.pos,preview.ang,preview.ok,preview.why=S.GetPlacement(p,bp.cls,p:GetNWInt("ZDF_BuildRot"))
  preview.bp=bp
 end
 return preview
end
hook.Add("PostDrawTranslucentRenderables","ZDF_SiegeGhostAndArmor",function(depth,sky)
 if depth or sky then return end
 local v=GetPreview()
 if v and v.pos and v.ang then
  local c=v.ok and Color(65,245,145,160) or Color(255,65,55,160)
  render.SetColorMaterial()
  for _,part in ipairs(S.Parts(v.bp.cls)) do
   local pp,aa=LocalToWorld(part.pos,Angle(0,part.yaw,0),v.pos,v.ang)
   for _,box in ipairs(S.Shapes[part.cls] or {{Vector(-20,-20,0),Vector(20,20,60)}}) do
    render.DrawBox(pp,aa,box[1],box[2],Color(c.r,c.g,c.b,38))
    render.DrawWireframeBox(pp,aa,box[1],box[2],c,false)
   end
  end
 end
 local p=LocalPlayer();if not IsValid(p) then return end
 for _,n in ipairs(ents.FindByClass("npc_antlionguard")) do
  if n:GetNWString("ZDF_ZombieRole")=="boss" and n:GetPos():DistToSqr(p:GetPos())<2200*2200 then
   local layout={{Vector(18,0,85),Vector(-17,-19,-11),Vector(17,19,11)},{Vector(0,34,48),Vector(-25,-5,-17),Vector(25,5,17)},{Vector(0,-34,48),Vector(-25,-5,-17),Vector(25,5,17)}}
   render.SetColorMaterial()
   for i,part in ipairs(layout) do
    if not n:GetNWBool("ZDF_PlateBroken"..i) then render.DrawBox(n:LocalToWorld(part[1]),n:GetAngles(),part[2],part[3],Color(100,115,135,255)) end
   end
  end
 end
end)
local names={normal="Обычная орда",runners="Орда бегунов — прикройте фланги",siege="Осадная волна — защитите генераторы",laststand="Последний рубеж — плотный натиск",boss="Босс — сбейте 3 бронепластины"}
hook.Add("HUDPaint","ZDF_SiegeStatusHUD",function()
 local p=LocalPlayer();if not IsValid(p) then return end
 local v=GetPreview()
 if v then draw.SimpleText(v.why or "","DermaDefaultBold",ScrW()/2,ScrH()-158,v.ok and Color(90,255,160) or Color(255,100,90),TEXT_ALIGN_CENTER) end
 if p:GetNWBool("ZDF_Downed") then
  local w,h=560,95;local x,y=(ScrW()-w)/2,ScrH()*0.68
  draw.RoundedBox(6,x,y,w,h,Color(55,8,8,225))
  draw.SimpleText("ТЯЖЁЛОЕ РАНЕНИЕ • "..math.max(0,math.ceil(p:GetNWFloat("ZDF_BleedEnd")-CurTime())).." сек","DermaLarge",ScrW()/2,y+10,Color(255,190,150),TEXT_ALIGN_CENTER)
  draw.SimpleText("Союзник: держать E рядом • Самоподъём: E + стимулятор • R: сдаться","DermaDefaultBold",ScrW()/2,y+47,color_white,TEXT_ALIGN_CENTER)
  surface.SetDrawColor(110,35,30);surface.DrawRect(x+10,y+72,w-20,12)
  surface.SetDrawColor(110,240,150);surface.DrawRect(x+10,y+72,(w-20)*p:GetNWFloat("ZDF_ReviveProgress"),12)
 end
 if p:GetNWFloat("ZDF_PatchEnd")>CurTime() then draw.SimpleText("УСТАНОВКА АВАРИЙНОЙ ЗАПЛАТКИ…","DermaDefaultBold",ScrW()/2,ScrH()*0.65,Color(255,210,100),TEXT_ALIGN_CENTER) end
 local phase=GetGlobalString("ZDF_WavePhase","off")
 if phase~="off" then
  local text=(phase=="prep" and "СЛЕДОМ: " or "СЕЙЧАС: ")..(names[GetGlobalString("ZDF_WaveEvent","normal")] or "Орда")
  draw.SimpleText(text,"DermaDefaultBold",ScrW()/2,100,Color(255,215,125),TEXT_ALIGN_CENTER)
 end
 local e=p:GetEyeTrace().Entity
 if IsValid(e) and p:GetPos():DistToSqr(e:GetPos())<300*300 then
  local txt=nil
  if e:GetClass()=="ent_zdf_generator" then
   if S.Power and S.Power:GetBool() then
    txt=string.format("ГЕНЕРАТОР • %d / 12 кВт • Топливо %d сек • E: вкл/выкл • [Ctrl+R]: заправка",e:GetNWInt("ZDF_Used"),e:GetNWFloat("ZDF_Fuel"))
   else
    txt="ГЕНЕРАТОР • НЕ ИСПОЛЬЗУЕТСЯ — электросеть выключена (zdf_power_required 0)"
   end
  elseif e:GetClass()=="ent_zdf_supply_depot" then
   txt="СКЛАД ЛЕНТ • "..e:GetNWInt("ZDF_Stock").." / 12 коробов • [Ctrl+R]: загрузка / выгрузка"
  elseif e:GetClass()=="ent_zdf_recovery" then
   txt=string.format("ЯЩИК: %s • $%d • %d сек • E: забрать",e:GetNWString("ZDF_OwnerName"),e:GetNWInt("ZDF_RecoveryCash"),math.max(0,e:GetNWFloat("ZDF_Expire")-CurTime()))
  elseif e:IsPlayer() and e:GetNWBool("ZDF_Downed") then txt="УДЕРЖИВАЙТЕ E ДЛЯ ПОДЪЁМА • "..math.Round(e:GetNWFloat("ZDF_ReviveProgress")*100).."%"
  elseif S.Loads[e:GetClass()] then
   local cfg=S.Profile(e)
   if S.Power and S.Power:GetBool() then
    txt=(S.Powered(e) and "ПИТАНИЕ ЕСТЬ" or "НЕТ ПИТАНИЯ / ПЕРЕГРУЗКА").." • "..S.Loads[e:GetClass()].." кВт • [Ctrl+R]: питание"..(cfg and (" • "..cfg.name) or "")
   else
    -- Электросеть выключена: никакой «кВт» и «ПИТАНИЕ ЕСТЬ» без генератора —
    -- показываем только профиль устройства, если он есть.
    txt=cfg and ("ПРОФИЛЬ: "..cfg.name) or nil
   end
  end
  if txt then draw.SimpleText(txt,"DermaDefaultBold",ScrW()/2,ScrH()*0.58,Color(210,245,225),TEXT_ALIGN_CENTER) end
  local role=e:GetNWString("ZDF_ZombieRole","")
  local labels={destroyer="РАЗРУШИТЕЛЬ",runner="БЕГУН",spitter="ПЛЕВУН",boss="БРОНЕНОСЕЦ"}
  if labels[role] then draw.SimpleText(labels[role]..(role=="boss" and " • Пластин: "..e:GetNWInt("ZDF_Plates") or ""),"DermaDefaultBold",ScrW()/2,ScrH()*0.4,Color(255,145,100),TEXT_ALIGN_CENTER) end
 end
end)
-- Damage feedback is distance-limited and intermittent, not an always-on particle storm.
timer.Create("ZDF_SiegeDamageSmoke",1.2,0,function()
 if not S.Active() then return end
 local p=LocalPlayer();if not IsValid(p) then return end
 local count=0
 for _,e in ipairs(ents.FindInSphere(p:GetPos(),650)) do
  if e.IsZDFortification and e.GetStructHP and e:GetStructHP()<e:GetMaxStructHP()*0.45 then
   local em=ParticleEmitter(e:WorldSpaceCenter())
   if em then
    local part=em:Add("particle/particle_smokegrenade",e:WorldSpaceCenter())
    if part then part:SetVelocity(Vector(0,0,18));part:SetDieTime(2.2);part:SetStartAlpha(70);part:SetEndAlpha(0);part:SetStartSize(5);part:SetEndSize(20);part:SetColor(65,65,65);part:SetRoll(math.Rand(0,360)) end
    em:Finish()
   end
   count=count+1;if count>=8 then break end
  end
 end
end)
concommand.Add("zdf_help",function()
 local f=vgui.Create("DFrame");f:SetSize(720,480);f:Center();f:SetTitle("Zombie Defense 4.0 — памятка");f:MakePopup()
 local text=vgui.Create("RichText",f);text:Dock(FILL)
 text:InsertColorChange(220,235,225,255)
 text:AppendText([[F3 — стройка. ЛКМ — поставить, R — поворот 45°, ALT — без привязки.
[Ctrl+R] перед постройкой — меню: ремонт, улучшения, разбор. Питание по умолчанию выключено (zdf_power_required 0).
Генератор: 600 единиц радиус, 12 кВт. Канистра $160 = 180 секунд.
Отключайте лишние потребители. Заправка через R, запуск через E.
Склад: 350 единиц радиус. Загрузите свои короба через R. Заряжает только пустые турели.
Капремонт платный и только между волнами. Материалы при отмене теряются.
В бою: заплатка $65 (инженеру скидка), максимум 60% HP, 2 сек, кулдаун 12 сек.
У турелей необратимая специализация: точность или подавление. Ёмкость не даёт бесплатных патронов.
Раненый: ползите; союзник держит E рядом 6 сек (медик 3 сек).
Стимулятор $320: удерживайте E 7 сек, если все выжившие ранены. R — сдаться.
Смерть: 40% кошелька осталось, 35% в ящике на 10 минут, 25% потеряно навсегда.
Босс: броня головы и двух боков. Разрушайте пластины, стреляйте в открытые зоны.
Оружейная стойка — отдельная папка zdf_field_armory. Админ: zdf_armory_place / zdf_armory_save.
Смена класса применяется при следующем возрождении, не выдаёт бесплатных ресурсов.
]])
end)
