if SERVER then AddCSLuaFile() end
ZDFA=ZDFA or {}
local A=ZDFA
A.Version="1.0.0"
A.Tiers={
 melee={label="Ближний бой",lo=90,hi=180},pistol={label="Пистолеты",lo=180,hi=340},
 smg={label="Пистолеты-пулемёты",lo=430,hi=720},shotgun={label="Дробовики",lo=580,hi=940},
 rifle={label="Винтовки",lo=850,hi=1450},sniper={label="Снайперские",lo=1100,hi=1850},
 heavy={label="Пулемёты",lo=1500,hi=2350},explosive={label="Взрывчатка",lo=1000,hi=2200}}
local stock={weapon_crowbar="melee",weapon_stunstick="melee",weapon_pistol="pistol",weapon_357="pistol",weapon_smg1="smg",weapon_shotgun="shotgun",weapon_ar2="rifle",weapon_crossbow="sniper",weapon_rpg="explosive",weapon_frag="explosive"}
function A.Category(cls,w)
 if stock[cls] then return stock[cls] end
 local name=string.lower(cls.." "..tostring(w.PrintName or ""))
 if name:find("knife",1,true) or name:find("melee",1,true) then return "melee" end
 if name:find("rpg",1,true) or name:find("launcher",1,true) or name:find("grenade",1,true) then return "explosive" end
 if name:find("sniper",1,true) or name:find("awp",1,true) or w.HoldType=="crossbow" then return "sniper" end
 if name:find("lmg",1,true) or name:find("m249",1,true) or name:find("machinegun",1,true) then return "heavy" end
 if w.HoldType=="shotgun" or name:find("shotgun",1,true) then return "shotgun" end
 if w.HoldType=="pistol" or w.HoldType=="revolver" then return "pistol" end
 if w.HoldType=="smg" then return "smg" end
 return "rifle"
end
function A.Catalog()
 local items={};local seen={}
 for cls,cat in pairs(stock) do items[#items+1]={cls=cls,name=cls:gsub("weapon_",""),cat=cat};seen[cls]=true end
 for _,w in ipairs(weapons.GetList()) do
  local cls=w.ClassName
  if cls and not seen[cls] and w.Spawnable and not w.AdminOnly and not cls:find("zdf",1,true) and not cls:find("gmod",1,true) and cls~="weapon_physgun" and cls~="weapon_physcannon" and (stock[cls] or w.Primary and w.Primary.Ammo and w.Primary.Ammo~="none") then
   items[#items+1]={cls=cls,name=tostring(w.PrintName or cls),cat=A.Category(cls,w)};seen[cls]=true
  end
 end
 table.sort(items,function(a,b) if a.cat==b.cat then return a.name<b.name end return a.cat<b.cat end)
 return items
end
function A.Price(e,item)
 local t=A.Tiers[item.cat] or A.Tiers.rifle
 local seed=tonumber(util.CRC(item.cls..":"..e:GetNWInt("ZDFA_Seed",1))) or 1
 return math.floor((t.lo+seed%(t.hi-t.lo+1))/10)*10
end
if SERVER then
 util.AddNetworkString("ZDFA_Open");util.AddNetworkString("ZDFA_Buy")
 net.Receive("ZDFA_Buy",function(_,p)
  local e=net.ReadEntity();local cls=net.ReadString()
  if not IsValid(p) or not p:Alive() or p:GetNWBool("ZDF_Downed") or CurTime()<(p._zdfaBuyAt or 0) then return end
  p._zdfaBuyAt=CurTime()+0.7
  if not IsValid(e) or e:GetClass()~="ent_zdf_field_armory" or p:GetPos():DistToSqr(e:GetPos())>180*180 then return end
  local tr=util.TraceLine({start=p:EyePos(),endpos=e:WorldSpaceCenter(),filter=p,mask=MASK_SOLID})
  if tr.Hit and tr.Entity~=e then return end
  if not ZDF or not ZDF.Economy then p:ChatPrint("Нужен Zombie Defense Fortifications 4.0") return end
  local item=nil
  for _,it in ipairs(A.Catalog()) do if it.cls==cls then item=it break end end
  if not item then return end
  if p:HasWeapon(cls) then p:ChatPrint("Оружие уже есть. Патроны покупайте в компьютере снабжения.") return end
  local cost=A.Price(e,item)
  if ZDF.Economy.GetCash(p)<cost then p:ChatPrint("[Арсенал] Нужно $"..cost) return end
  local w=p:Give(cls,true)
  if not IsValid(w) then p:ChatPrint("[Арсенал] Это оружие не удалось выдать. Деньги не списаны.") return end
  ZDF.Economy.AddCash(p,-cost)
  local id=w:GetPrimaryAmmoType()
  if id and id>=0 then p:GiveAmmo(math.min(200,math.max(1,w:GetMaxClip1())*2),id,true) end
  p:ChatPrint("[Арсенал] "..item.name..": -$"..cost)
 end)
 local function Admin(p) return not IsValid(p) or p:IsAdmin() end
 local function Path() return "zdfa/"..game.GetMap():gsub("[^%w_%-]","")..".json" end
 concommand.Add("zdf_armory_place",function(p)
  if not IsValid(p) or not Admin(p) then return end
  local tr=p:GetEyeTrace();if not tr.Hit or tr.StartSolid then return end
  local e=ents.Create("ent_zdf_field_armory");if not IsValid(e) then return end
  e:SetPos(tr.HitPos+Vector(0,0,2));e:SetAngles(Angle(0,p:EyeAngles().y+180,0));e:Spawn()
  p:ChatPrint("[Арсенал] Стойка установлена. zdf_armory_save сохраняет стойки для этой карты.")
 end)
 concommand.Add("zdf_armory_save",function(p)
  if not Admin(p) then return end
  local entries={}
  for _,e in ipairs(ents.FindByClass("ent_zdf_field_armory")) do
   local pos,ang=e:GetPos(),e:GetAngles();entries[#entries+1]={x=pos.x,y=pos.y,z=pos.z,yaw=ang.y,seed=e:GetNWInt("ZDFA_Seed")}
  end
  file.CreateDir("zdfa");file.Write(Path(),util.TableToJSON(entries,true))
  if IsValid(p) then p:ChatPrint("[Арсенал] Сохранено стоек: "..#entries) end
 end)
 local function Load()
  local entries=util.JSONToTable(file.Read(Path(),"DATA") or "[]")
  if not istable(entries) then return end
  for _,e in ipairs(ents.FindByClass("ent_zdf_field_armory")) do e:Remove() end
  for i,it in ipairs(entries) do
   if i>64 then break end
   if isnumber(it.x) and isnumber(it.y) and isnumber(it.z) and isnumber(it.yaw) then
    local e=ents.Create("ent_zdf_field_armory")
    if IsValid(e) then e:SetPos(Vector(it.x,it.y,it.z));e:SetAngles(Angle(0,it.yaw,0));e:Spawn();e:SetNWInt("ZDFA_Seed",tonumber(it.seed) or 1);e._zdfaLoaded=true end
   end
  end
 end
 hook.Add("InitPostEntity","ZDFA_LoadStands",Load)
 concommand.Add("zdf_armory_load",function(p) if Admin(p) then Load() end end)
else
 net.Receive("ZDFA_Open",function()
  local e=net.ReadEntity();if not IsValid(e) then return end
  if IsValid(A.Frame) then A.Frame:Remove() end
  local f=vgui.Create("DFrame");A.Frame=f;f:SetSize(800,570);f:Center();f:SetTitle("Полевой арсенал • категории / случайные цены • 2 запасных магазина");f:MakePopup()
  local search=vgui.Create("DTextEntry",f);search:Dock(TOP);search:SetTall(30);search:SetPlaceholderText("Поиск оружия...")
  local list=vgui.Create("DScrollPanel",f);list:Dock(FILL)
  local function Refresh()
   list:Clear()
   for _,it in ipairs(A.Catalog()) do
    if search:GetValue()=="" or string.find(string.lower(it.name.." "..it.cls),string.lower(search:GetValue()),1,true) then
     local b=list:Add("DButton");b:Dock(TOP);b:DockMargin(0,0,0,4);b:SetTall(42)
     b:SetText("["..A.Tiers[it.cat].label.."] "..it.name.." — $"..A.Price(e,it))
     b:SetTooltip(it.cls)
     b.DoClick=function()
      if not IsValid(e) then f:Close() return end
      net.Start("ZDFA_Buy");net.WriteEntity(e);net.WriteString(it.cls);net.SendToServer()
     end
    end
   end
  end
  search.OnChange=Refresh;Refresh()
 end)
end
