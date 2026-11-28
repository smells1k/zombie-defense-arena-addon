local S=ZDF.Siege
local function Say(p,t) if IsValid(p) then p:ChatPrint("[Осада] "..t) end end
function S.Spend(p,cost)
 cost=math.max(0,math.ceil(cost))
 if ZDF.Economy.GetCash(p)<cost then Say(p,"Не хватает денег: нужно $"..cost) return false end
 ZDF.Economy.AddCash(p,-cost);return true
end
function S.InCombat() return GetGlobalString("ZDF_WavePhase", "off")=="wave" end
function S.BeginQualityRepair(p,e)
 if not S.CanManage(p,e) then return false end
 if S.InCombat() then Say(p,"Капремонт доступен между волнами. В бою — аварийная заплатка.") return false end
 if (e._zdfRepairUntil or 0)>CurTime() then Say(p,"Постройка уже ремонтируется.") return false end
 local cost=S.RepairCost(p,e)
 if not S.Spend(p,cost) then return false end
 e._zdfRepairUntil=CurTime()+10
 Say(p,"Материалы для капремонта: -$"..cost..". При отмене не возвращаются.")
 return true
end
function S.EmergencyRepair(p,e)
 if not S.CanManage(p,e) or not e.GetStructHP then return false end
 if (e._zdfPatchUntil or 0)>CurTime() then Say(p,"Заплатка остывает (12 сек).") return false end
 if e:GetStructHP()>=e:GetMaxStructHP()*0.6 then Say(p,"Аварийная заплатка работает только ниже 60% HP.") return false end
 if not S.Spend(p,S.Cost(p,65)) then return false end
 e._zdfPatchUntil=CurTime()+12
 p:SetNWFloat("ZDF_PatchEnd",CurTime()+2)
 timer.Simple(2,function()
  if not IsValid(p) or not p:Alive() or p:GetNWBool("ZDF_Downed") or not IsValid(e) or not S.CanManage(p,e) then return end
  e:SetStructHP(math.min(e:GetMaxStructHP()*0.6,e:GetStructHP()+e:GetMaxStructHP()*0.25))
  if e.SetIsBroken then e:SetIsBroken(false) end
  e:EmitSound("physics/metal/metal_box_impact_soft2.wav")
 end)
 return true
end
local originalDamage=ZDF.HandleStructDamage
function ZDF.HandleStructDamage(e,dmg)
 if not S.Active() then return originalDamage(e,dmg) end
 local a=dmg:GetAttacker()
 if IsValid(a) and a:IsPlayer() then
  local w=a:GetActiveWeapon();local cls=IsValid(w) and w:GetClass() or ""
  if cls=="weapon_crowbar" or cls=="weapon_stunstick" then
   if (a._zdfHammerAt or 0)<CurTime() then a._zdfHammerAt=CurTime()+1;S.EmergencyRepair(a,e) end
   return
  end
 end
 if IsValid(a) and a:GetNWString("ZDF_ZombieRole","")=="destroyer" then dmg:ScaleDamage(2.0) end
 return originalDamage(e,dmg)
end
local oldQuick=ZDF.TryRepairFort
function ZDF.TryRepairFort(e,p,amt)
 if not S.Active() then return oldQuick(e,p,amt) end
 return S.EmergencyRepair(p,e)
end

function ZDF.Builder.PlacePaidStructure(p,cls,rot)
 if not IsValid(p) or not p:Alive() or p:GetNWBool("ZDF_Downed") then return false end
 if CurTime()<(p._zdfBuildAt or 0) then return false end
 p._zdfBuildAt=CurTime()+0.5
 local info=ZDF.Builder.ByClass[cls];if not info then return false end
 local owned=0
 for _,e in ipairs(ents.GetAll()) do if e.IsZDFortification and e:GetNWString("ZDF_OwnerID")==p:SteamID64() then owned=owned+1 end end
 if owned+#S.Parts(cls)>80 then Say(p,"Лимит 80 модулей на игрока.") return false end
 local pos,ang,ok,why=S.GetPlacement(p,cls,rot)
 if not ok then Say(p,why) return false end
 local cost=S.Cost(p,info.cost);if not S.Spend(p,cost) then return false end
 local built={}
 for _,part in ipairs(S.Parts(cls)) do
  local pp,aa=LocalToWorld(part.pos,Angle(0,part.yaw,0),pos,ang)
  local e=ZDF.SpawnFortEntity(p,{Hit=true,HitPos=pp-Vector(0,0,1.5),HitNormal=Vector(0,0,1)},part.cls,aa.y-p:EyeAngles().y)
  if not IsValid(e) then
   for _,v in ipairs(built) do if IsValid(v) then v:Remove() end end
   ZDF.Economy.AddCash(p,cost);Say(p,"Ошибка создания: деньги возвращены.");return false
  end
  e:SetNWString("ZDF_OwnerID",p:SteamID64());e._zdfBuilderOwner=p
  e._zdfInvestedCash=cost/#S.Parts(cls)
  built[#built+1]=e
 end
 Say(p,info.name..": -$"..cost)
 return true
end

function S.ContextAction(p,e,act)
 if act=="siege_patch" then S.EmergencyRepair(p,e)
 elseif act=="siege_power" and S.Loads[e:GetClass()] then e:SetNWBool("ZDF_PowerOff",not e:GetNWBool("ZDF_PowerOff"))
 elseif act=="siege_fuel" and e:GetClass()=="ent_zdf_generator" then
  local fuel=e:GetNWFloat("ZDF_Fuel")
  if fuel>180 then Say(p,"Для канистры нужно 180 сек свободного объёма бака.") return true end
  if S.Spend(p,160) then e:SetNWFloat("ZDF_Fuel",math.min(360,fuel+180)) end
 elseif (act=="siege_load" or act=="siege_unload") and e:GetClass()=="ent_zdf_supply_depot" then
  local belts=e:GetNWInt("ZDF_Stock")
  if act=="siege_load" and belts<12 and ZDF.Economy.GetBelts(p)>0 then
   ZDF.Economy.AddBelts(p,-1);e:SetNWInt("ZDF_Stock",belts+1)
  elseif act=="siege_unload" and belts>0 then
   ZDF.Economy.AddBelts(p,1);e:SetNWInt("ZDF_Stock",belts-1)
  else Say(p,"Нет коробов или склад полон (12).") end
 elseif string.StartWith(act,"siege_profile_") and e.IsZDFTurret then
  local key=string.sub(act,15);local cfg=S.Profiles[key]
  if not cfg or e:GetNWString("ZDF_Profile","")~="" then return true end
  if not S.Spend(p,cfg.cost) then return true end
  e:SetNWString("ZDF_Profile",key);e._zdfInvestedCash=(e._zdfInvestedCash or 0)+cfg.cost
  local ammo=e:GetMaxAmmoCount();e:SetMaxAmmoCount(math.Round(ammo*cfg.ammo))
  if e._zdfBaseMaxAmmo then e._zdfBaseMaxAmmo=math.Round(e._zdfBaseMaxAmmo*cfg.ammo) end
  -- More capacity is not free ammunition.
  Say(p,"Специализация: "..cfg.name)
 else return false end
 return true
end

-- One deterministic grid pass per second. Each consumer belongs to one generator;
-- disabled devices free capacity, an overloaded device does not consume fuel/load.
function S.GridTick()
 if not S.Active() then return end
 local gens=ents.FindByClass("ent_zdf_generator")
 table.sort(gens,function(a,b) return a:EntIndex()<b:EntIndex() end)
 local usage={};local consumers={}
 for _,g in ipairs(gens) do
  usage[g]=0
  if g:GetNWBool("ZDF_GenOn",true) and g:GetStructHP()>0 then g:SetNWFloat("ZDF_Fuel",math.max(0,g:GetNWFloat("ZDF_Fuel")-1)) end
  g:SetNWInt("ZDF_Used",0)
 end
 for _,e in ipairs(ents.GetAll()) do if S.Loads[e:GetClass()] then consumers[#consumers+1]=e end end
 table.sort(consumers,function(a,b) return a:EntIndex()<b:EntIndex() end)
 for _,e in ipairs(consumers) do
  local supplied=false;local chosen=NULL;local load=S.Loads[e:GetClass()]
  local brownout=e.GetStructHP and e:GetStructHP()<e:GetMaxStructHP()*0.2 and (math.floor(CurTime())+e:EntIndex())%5==0
  if not e:GetNWBool("ZDF_PowerOff") and not brownout then
   for _,g in ipairs(gens) do
    if g:GetNWBool("ZDF_GenOn",true) and g:GetNWFloat("ZDF_Fuel")>0 and g:GetStructHP()>0 and e:GetPos():DistToSqr(g:GetPos())<=600*600 and usage[g]+load<=12 then
     usage[g]=usage[g]+load;supplied=true;chosen=g;break
    end
   end
  end
  e:SetNWBool("ZDF_Powered",supplied);e:SetNWEntity("ZDF_PowerSource",chosen)
 end
 for _,g in ipairs(gens) do g:SetNWInt("ZDF_Used",usage[g]) end
 for _,d in ipairs(ents.FindByClass("ent_zdf_supply_depot")) do
  if d:GetNWBool("ZDF_DepotOn",true) and S.Powered(d) and d:GetNWInt("ZDF_Stock")>0 and CurTime()>(d._zdfNextLoad or 0) then
   local turrets=ents.FindInSphere(d:GetPos(),350)
   table.sort(turrets,function(a,b) return a:EntIndex()<b:EntIndex() end)
   for _,t in ipairs(turrets) do
    if t.IsZDFTurret and S.Powered(t) and not t:GetIsBroken() and t:GetAmmoCount()==0 and t:GetReloadEndTime()==0 then
     d:SetNWInt("ZDF_Stock",d:GetNWInt("ZDF_Stock")-1);d._zdfNextLoad=CurTime()+10
     local rt=ZDF.GetRT(t);rt.pendingReloadFill=true;rt.reloadStage=1
     t:SetReloadEndTime(CurTime()+(t.ReloadDuration or 6.5));t:SetHasTarget(false)
     t:EmitSound("weapons/smg1/smg1_reload.wav");break
    end
   end
  end
 end
end

-- Incapacitation uses a real alive player, not forced spectating or a frozen ragdoll.
-- Crawl is enforced via SetupMove. Combat, shopping, construction and cameras are blocked.
local function ClearDown(p)
 local rescuer=p._zdfRescuer
 p:SetNWBool("ZDF_Downed",false);p:SetNWFloat("ZDF_BleedEnd",0);p:SetNWFloat("ZDF_ReviveProgress",0)
 p._zdfRescuer=nil;p._zdfReviveStart=nil;p._zdfSelfStart=nil
 if ZDF.ReviveAnim then
  ZDF.ReviveAnim.Clear(p)
  if IsValid(rescuer) and rescuer~=p then ZDF.ReviveAnim.StopAll(rescuer) end
 end
end
function S.Recover(p)
 ClearDown(p);p:SetHealth(math.max(25,math.floor(p:GetMaxHealth()*0.35)));p:SetArmor(0)
 p._zdfReviveImmune=CurTime()+3;p._zdfDownUsed=true
 if ZDF.ReviveAnim then ZDF.ReviveAnim.PlayGetUp(p) end
 Say(p,"Вы подняты."..(S.Active() and " Повторное падение до конца волны будет смертельным." or ""))
end
hook.Add("EntityTakeDamage","ZDF_SiegeIncapacitate",function(p,dmg)
 if (not S.Active() and not S.ReviveAlways:GetBool()) or not S.Revive:GetBool() or not p:IsPlayer() or not p:Alive() then return end
 if CurTime()<(p._zdfReviveImmune or 0) then return true end
 if p:GetNWBool("ZDF_Downed") then
  if dmg:IsDamageType(DMG_DISSOLVE) or dmg:IsDamageType(DMG_CRUSH) and dmg:GetDamage()>500 then ClearDown(p);p._zdfFinishDown=true;return end
  p:SetNWFloat("ZDF_BleedEnd",p:GetNWFloat("ZDF_BleedEnd")-math.min(5,dmg:GetDamage()*0.08));return true
 end
 local incoming=dmg:GetDamage()
 if not dmg:IsDamageType(DMG_FALL) and not dmg:IsDamageType(DMG_DROWN) and not dmg:IsDamageType(DMG_POISON) then incoming=math.max(incoming*0.2,incoming-p:Armor()*2) end
 if incoming<p:Health() or (S.Active() and p._zdfDownUsed) or p._zdfFinishDown then return end
 if dmg:IsDamageType(DMG_DISSOLVE) or dmg:IsDamageType(DMG_FALL) then return end
 p:SetHealth(1);p:SetArmor(0);p:SetNWBool("ZDF_Downed",true);p:SetNWFloat("ZDF_BleedEnd",CurTime()+35)
 p._zdfDownUsed=true
 if ZDF.ReviveAnim then
  p:SetNWInt("ZDF_CrawlSeq",ZDF.ReviveAnim.FindSeq(p,"crawl"))
  p:SetNWInt("ZDF_DownIdleSeq",ZDF.ReviveAnim.FindSeq(p,"downed_idle"))
 end
 if ZDF.Repair then ZDF.Repair.CancelRepair(p) end
 if ZDF.TurretControl then ZDF.TurretControl.ExitTurret(p) end
 p:SelectWeapon("weapon_zdf_builder")
 Say(p,"Вы ранены! Ползите в укрытие. Союзник: держать E рядом. Соло: E со стимулятором, R — сдаться.")
 return true
end)
hook.Add("SetupMove","ZDF_DownedCrawl",function(p,mv)
 if not p:GetNWBool("ZDF_Downed") then return end
 mv:SetMaxSpeed(38);mv:SetMaxClientSpeed(38);mv:SetForwardSpeed(math.Clamp(mv:GetForwardSpeed(),-38,38));mv:SetSideSpeed(math.Clamp(mv:GetSideSpeed(),-38,38));mv:SetUpSpeed(0)
 mv:SetButtons(bit.bor(bit.band(mv:GetButtons(),bit.bnot(bit.bor(IN_ATTACK,IN_ATTACK2,IN_JUMP,IN_SPEED))),IN_DUCK))
end)
hook.Add("SetupMove","ZDF_ReviverFreeze",function(p,mv)
 if not p:GetNWBool("ZDF_Reviving") then return end
 mv:SetMaxSpeed(0);mv:SetMaxClientSpeed(0)
 if p:GetNWBool("ZDF_ReviveKneel") then
  mv:SetButtons(bit.bor(bit.band(mv:GetButtons(),bit.bnot(IN_SPEED)),IN_DUCK))
 else
  mv:SetButtons(bit.band(mv:GetButtons(),bit.bnot(bit.bor(IN_SPEED,IN_DUCK))))
 end
end)
hook.Add("StartCommand","ZDF_DownedNoFire",function(p,cmd)
 if p:GetNWBool("ZDF_Downed") then cmd:RemoveKey(IN_ATTACK);cmd:RemoveKey(IN_ATTACK2);cmd:RemoveKey(IN_JUMP) end
end)
hook.Add("PlayerUse","ZDF_DownedNoUse",function(p) if p:GetNWBool("ZDF_Downed") then return false end end)
hook.Add("PlayerSwitchWeapon","ZDF_DownedNoSwitch",function(p) if p:GetNWBool("ZDF_Downed") then return true end end)
hook.Add("KeyPress","ZDF_DownedSurrender",function(p,k)
 if p:GetNWBool("ZDF_Downed") and k==IN_RELOAD then ClearDown(p);p._zdfFinishDown=true;p:Kill() end
end)
hook.Add("PlayerSpawn","ZDF_ClearDownOnSpawn",function(p)
 ClearDown(p);p._zdfFinishDown=nil;p._zdfDownUsed=false;p._zdfReviveImmune=CurTime()+2
end)
function S.ReviveTick()
 for _,p in ipairs(player.GetAll()) do
  if p:Alive() and p:GetNWBool("ZDF_Downed") then
   if CurTime()>=p:GetNWFloat("ZDF_BleedEnd") then ClearDown(p);p._zdfFinishDown=true;p:Kill()
   else
    local rescuer=nil;local living=0
    for _,a in ipairs(player.GetAll()) do
     if a:Alive() and not a:GetNWBool("ZDF_Downed") then
      living=living+1
      if a:KeyDown(IN_USE) and a:GetPos():DistToSqr(p:GetPos())<100*100 then
       local tr=util.TraceLine({start=a:EyePos(),endpos=p:WorldSpaceCenter(),filter=a,mask=MASK_SOLID})
       if not tr.Hit or tr.Entity==p then rescuer=a end
      end
     end
    end
    local solo=living==0 and S.SelfRevive:GetBool() and p:GetNWInt("ZDF_Stims")>0 and p:KeyDown(IN_USE)
    local source=rescuer or (solo and p or nil)
    if source then
     if p._zdfRescuer~=source then
      if ZDF.ReviveAnim then
       if IsValid(p._zdfRescuer) and p._zdfRescuer~=p then ZDF.ReviveAnim.StopAll(p._zdfRescuer) end
       if source~=p then
        ZDF.ReviveAnim.StartReviver(source)
        ZDF.ReviveAnim.StartVictim(p)
       else
        ZDF.ReviveAnim.StopAll(p)
       end
      end
      p._zdfRescuer=source;p._zdfReviveStart=CurTime()
     end
     local dur=source==p and 7 or (source:GetNWString("ZDF_SurvClass")=="medic" and 3 or 6)
     local progress=math.Clamp((CurTime()-p._zdfReviveStart)/dur,0,1)
     p:SetNWFloat("ZDF_ReviveProgress",progress)
     if progress>=1 then
      if source==p then p:SetNWInt("ZDF_Stims",p:GetNWInt("ZDF_Stims")-1) end
      if ZDF.ReviveAnim then
       if IsValid(source) and source~=p then ZDF.ReviveAnim.StopAll(source) end
       ZDF.ReviveAnim.StopAll(p)
      end
      S.Recover(p)
     end
    else
     if ZDF.ReviveAnim then
      if IsValid(p._zdfRescuer) and p._zdfRescuer~=p then ZDF.ReviveAnim.StopAll(p._zdfRescuer) end
      ZDF.ReviveAnim.StopAll(p)
     end
     p._zdfRescuer=nil;p._zdfReviveStart=nil;p:SetNWFloat("ZDF_ReviveProgress",0)
    end
   end
  end
 end
end

-- Recovery stores only registered ammo IDs and a personal owner ID: no arbitrary Lua/entities.
hook.Add("PlayerDeath","ZDF_PersonalRecovery",function(p)
 ClearDown(p)
 if not S.Active() then return end
 local wallet=ZDF.Economy.GetCash(p);local cash=math.floor(wallet*0.35)
 ZDF.Economy.SetCash(p,math.floor(wallet*0.4))
 local belts=ZDF.Economy.GetBelts(p);ZDF.Economy.SetBelts(p,0)
 p:SetNWBool("ZDF_HasWelderKit",false)
 local ammo={}
 for id,count in pairs(p:GetAmmo()) do if count>0 then ammo[id]=math.floor(count*0.5) end end
 if cash==0 and belts==0 and table.IsEmpty(ammo) then return end
 local box=ents.Create("ent_zdf_recovery")
 if not IsValid(box) then return end
 box:SetPos(p:GetPos()+Vector(0,0,12));box:Spawn()
 box:SetNWString("ZDF_OwnerID",p:SteamID64());box:SetNWString("ZDF_OwnerName",p:Nick())
 box:SetNWInt("ZDF_RecoveryCash",cash);box._zdfBelts=belts;box._zdfAmmo=ammo
 box:SetNWFloat("ZDF_Expire",CurTime()+600)
 Say(p,"Смерть: 40% денег осталось, 35% в личном ящике на 10 минут, 25% потеряно. Ленты и половина патронов — в ящике.")
end)
hook.Add("ZDF_WaveCompleted","ZDF_ResetDownedPerWave",function()
 for _,p in ipairs(player.GetAll()) do if not p:GetNWBool("ZDF_Downed") then p._zdfDownUsed=false end end
end)

-- Special roles augment stock HL2 NPC AI. Their attacks respect cover and cooldowns.
function S.ConfigureNPC(n,wave,event)
 n:SetNWBool("ZDF_WaveNPC",true)
 local role=""
 if n:GetClass()=="npc_antlionguard" then role="boss"
 elseif event=="runners" then role="runner"
 elseif event=="siege" then role=math.random()<0.65 and "destroyer" or "spitter"
 elseif wave>=3 then local r=math.random();role=r<0.18 and "destroyer" or (r<0.30 and "spitter" or (r<0.5 and "runner" or "")) end
 n:SetNWString("ZDF_ZombieRole",role)
 if role=="destroyer" then n:SetColor(Color(185,105,75));n:SetModelScale(1.18,0);n:SetHealth(n:Health()*1.4);n:SetMaxHealth(n:Health())
 elseif role=="spitter" then n:SetColor(Color(130,210,75))
 elseif role=="runner" then n:SetColor(Color(200,185,140))
 elseif role=="boss" then
  n:SetNWInt("ZDF_Plates",3);n._zdfPlateHP={180,180,180};n:SetColor(Color(125,145,165));n:SetHealth(n:Health()*1.5);n:SetMaxHealth(n:Health())
 end
end
hook.Add("EntityTakeDamage","ZDF_BossPlates",function(n,dmg)
 if n:GetNWString("ZDF_ZombieRole")~="boss" or n:GetNWInt("ZDF_Plates")<=0 then return end
 local hit=dmg:GetDamagePosition();local localHit=n:WorldToLocal(hit)
 local index=localHit.z>65 and 1 or (localHit.y>0 and 2 or 3)
 local plates=n._zdfPlateHP
 if not plates or (plates[index] or 0)<=0 then dmg:ScaleDamage(1.5) return end
 plates[index]=plates[index]-dmg:GetDamage()
 dmg:ScaleDamage(0.25)
 if plates[index]<=0 then
  n:SetNWInt("ZDF_Plates",math.max(0,n:GetNWInt("ZDF_Plates")-1));n:SetNWBool("ZDF_PlateBroken"..index,true)
  n:EmitSound("physics/metal/metal_box_break1.wav")
  local fx=EffectData();fx:SetOrigin(hit);util.Effect("MetalSpark",fx,true,true)
 end
end)
function S.SpecialAITick()
 if not S.Active() then return end
 for _,n in ipairs(ents.FindByClass("npc_*")) do
  local role=n:GetNWString("ZDF_ZombieRole","")
  if role~="" and n:Health()>0 and not GetConVar("ai_disabled"):GetBool() then
   local target=nil;local distance=1e12
   for _,p in ipairs(player.GetAll()) do
    if p:Alive() and not p:GetNWBool("ZDF_Downed") then
     local d=n:GetPos():DistToSqr(p:GetPos());if d<distance then distance=d;target=p end
    end
   end
   if IsValid(target) and n.SetEnemy then n:SetEnemy(target);n:UpdateEnemyMemory(target,target:GetPos()) end
   if role=="destroyer" or role=="boss" then
    local best=nil;local d=155*155
    for _,e in ipairs(ents.FindInSphere(n:GetPos(),155)) do
     if e.IsZDFortification and e:GetStructHP()>0 then
      local dd=e:NearestPoint(n:WorldSpaceCenter()):DistToSqr(n:WorldSpaceCenter())
      if dd<d then best=e;d=dd end
     end
    end
    if IsValid(best) and CurTime()>(n._zdfSmashAt or 0) then
     local trace=util.TraceLine({start=n:WorldSpaceCenter(),endpos=best:WorldSpaceCenter(),filter=n,mask=MASK_SOLID})
     if not trace.Hit or trace.Entity==best then
      n._zdfSmashAt=CurTime()+2
      local damage=DamageInfo();damage:SetDamage(role=="boss" and 180 or 65);damage:SetDamageType(DMG_CLUB);damage:SetAttacker(n);damage:SetInflictor(n);best:TakeDamageInfo(damage)
      n:SetSchedule(SCHED_MELEE_ATTACK1)
     end
    end
   elseif role=="spitter" and IsValid(target) and distance<900*900 and distance>160*160 and CurTime()>(n._zdfSpitAt or 0) then
    n._zdfSpitAt=CurTime()+6
    local tr=util.TraceLine({start=n:WorldSpaceCenter(),endpos=target:WorldSpaceCenter(),filter=n,mask=MASK_SHOT})
    if tr.Entity==target then
     local acid=ents.Create("ent_zdf_acid")
     if IsValid(acid) then acid:SetPos(target:GetPos());acid:SetOwner(n);acid:Spawn();acid._zdfAttacker=n end
     n:EmitSound("npc/barnacle/barnacle_gulp1.wav")
    end
   elseif role=="runner" and IsValid(target) and distance>250*250 and CurTime()>(n._zdfFlankAt or 0) then
    n._zdfFlankAt=CurTime()+7
    local flank=target:GetPos()+target:GetRight()*(n:EntIndex()%2==0 and 220 or -220)
    n:SetLastPosition(flank);n:SetSchedule(SCHED_FORCED_GO_RUN)
   end
  end
 end
end

-- Keep economy state across reconnects in the same map session (no login bonuses farm).
S.Sessions=S.Sessions or {}
hook.Add("PlayerDisconnected","ZDF_SessionLedgerSave",function(p)
 S.Sessions[p:SteamID64()]={cash=ZDF.Economy.GetCash(p),belts=ZDF.Economy.GetBelts(p),stims=p:GetNWInt("ZDF_Stims"),welder=p:GetNWBool("ZDF_HasWelderKit"),starter=p._zdfStarterGranted}
end)
hook.Add("PlayerInitialSpawn","ZDF_SessionLedgerRestore",function(p)
 local entry=S.Sessions[p:SteamID64()]
 if not entry then return end
 p._zdfStarterGranted=entry.starter
 ZDF.Economy.SetCash(p,entry.cash);ZDF.Economy.SetBelts(p,entry.belts)
 timer.Simple(0.8,function()
  if not IsValid(p) then return end
  ZDF.Economy.SetCash(p,entry.cash);ZDF.Economy.SetBelts(p,entry.belts)
  p:SetNWInt("ZDF_Stims",entry.stims);p:SetNWBool("ZDF_HasWelderKit",entry.welder)
 end)
end)

-- ИСПРАВЛЕНО («после загрузки сохранения турель перестала стрелять»):
-- GMod при загрузке сохранения НЕ восстанавливает Lua-таймеры. Все серверные
-- циклы (энергосеть+автозаряд турелей со складов, ревайв, ИИ особых зомби)
-- создавались один раз при загрузке Lua-файлов и умирали после загрузки сейва.
-- Теперь они собраны здесь и повторно создаются из ENT:OnRestore энтити.
function S.EnsureTimers()
 timer.Create("ZDF_SiegeGrid",1,0,S.GridTick)
 timer.Create("ZDF_ReviveTick",0.15,0,S.ReviveTick)
 timer.Create("ZDF_SpecialZombieAI",0.5,0,S.SpecialAITick)
end
S.EnsureTimers()
