AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

util.AddNetworkString("ZDF_GM_SelectClass")
util.AddNetworkString("ZDF_GM_OpenClassMenu")

-- Map-Selection-Only ConVars (read & locked when map boots!)
local cvSandboxMenu = CreateConVar("zdf_gm_sandbox_mode",  "0",   FCVAR_ARCHIVE + FCVAR_REPLICATED, "Set ONLY in Map Selection Menu before starting map.", 0, 1)
local cvWavesOn     = CreateConVar("zdf_gm_waves_enabled", "1",   FCVAR_ARCHIVE + FCVAR_REPLICATED, "Enable automatic zombie siege waves.", 0, 1)

-- СОХРАНЕНИЕ ВОЛНЫ: номер волны пишется после каждой отражённой волны и
-- восстанавливается при загрузке карты (zdf_save_wave 0 — отключить)
local cvSaveWave = CreateConVar("zdf_save_wave", "1", FCVAR_ARCHIVE, "Сохранять номер волны между картами", 0, 1)
local cvPrepSec     = CreateConVar("zdf_gm_prep_seconds",  "75",  FCVAR_ARCHIVE + FCVAR_REPLICATED, "Preparation seconds between waves.", 15, 180)
local cvDiff        = CreateConVar("zdf_gm_difficulty",    "1",   FCVAR_ARCHIVE + FCVAR_REPLICATED, "Wave difficulty 1..3.", 1, 3)
local cvStartMoney  = CreateConVar("zdf_gm_start_cash",    "900", FCVAR_ARCHIVE + FCVAR_REPLICATED, "Starting $ cash in survival gamemode.", 100, 20000)

local sandboxBootLocked = false
local lockedSandboxValue = false
local lockGuard = false

function GM:Initialize()
    self.BaseClass.Initialize(self)
    lockedSandboxValue = cvSandboxMenu:GetBool()
    sandboxBootLocked = true
    SetGlobalBool("ZDF_SandboxUnlocked", lockedSandboxValue)
    RunConsoleCommand("zdf_start_cash", tostring(math.Clamp(cvStartMoney:GetInt(), 100, 20000)))

    -- Enforce strict rule: Sandbox CANNOT be toggled mid-match via console! Only in Map Selection Menu!
    cvars.RemoveChangeCallback("zdf_gm_sandbox_mode", "ZDF_LockSandboxAtBoot")
    cvars.AddChangeCallback("zdf_gm_sandbox_mode", function(_, _, newVal)
        if not sandboxBootLocked or lockGuard then return end
        local wanted = (tonumber(newVal) or 0) >= 1
        if wanted ~= lockedSandboxValue then
            lockGuard = true
            cvSandboxMenu:SetBool(lockedSandboxValue)
            lockGuard = false
            for _, p in ipairs(player.GetAll()) do
                p:ChatPrint("[Zombie Survival] Режим Sandbox включается ТОЛЬКО в настройках карты (в меню выбора карты перед запуском)!")
            end
        end
    end, "ZDF_LockSandboxAtBoot")
end

-- Block all free Sandbox spawning & noclip when Sandbox was NOT enabled in Map Selection Menu!
local function CheckSandboxGate(ply)
    if GetGlobalBool("ZDF_SandboxUnlocked", false) then return true end
    if IsValid(ply) then
        ply:ChatPrint("[Выживание] Бесплатный спавн Sandbox отключён! Стройте за $ через Планшет [F3], а оружие покупайте в Спавнерах Оружия.")
    end
    return false
end

function GM:PlayerSpawnObject(ply)   return CheckSandboxGate(ply) end
function GM:PlayerSpawnProp(ply)     return CheckSandboxGate(ply) end
function GM:PlayerSpawnSENT(ply)     return CheckSandboxGate(ply) end
function GM:PlayerSpawnSWEP(ply)     return CheckSandboxGate(ply) end
function GM:PlayerGiveSWEP(ply)      return CheckSandboxGate(ply) end
function GM:PlayerSpawnNPC(ply)      return CheckSandboxGate(ply) end
function GM:PlayerSpawnVehicle(ply)  return CheckSandboxGate(ply) end
function GM:PlayerSpawnRagdoll(ply)  return CheckSandboxGate(ply) end
function GM:PlayerSpawnEffect(ply)   return CheckSandboxGate(ply) end
function GM:PlayerNoClip(ply, state)
    if not state then return true end
    return GetGlobalBool("ZDF_SandboxUnlocked", false)
end

function GM:ApplyClassLoadout(ply)
    if not IsValid(ply) then return end
    if ply._zdfPendingClass then ply:SetNWString("ZDF_SurvClass",ply._zdfPendingClass);ply._zdfPendingClass=nil end
    local cid = ply:GetNWString("ZDF_SurvClass", "engineer")
    local cfg = ZDF_SURV_CLASSES[cid] or ZDF_SURV_CLASSES.engineer

    ply:SetMaxHealth(cfg.hp)
    ply:SetHealth(cfg.hp)
    ply:SetArmor(cfg.armor)

    ply:StripWeapons()
    ply:RemoveAllAmmo()
    if GetGlobalBool("ZDF_SandboxUnlocked", false) then
        ply:Give("weapon_physgun")
        ply:Give("gmod_tool")
        ply:Give("weapon_physcannon")
    end

    ply:Give("weapon_crowbar")
    ply:Give("weapon_zdf_builder")
    -- СТАРТОВЫЙ ПИСТОЛЕТ: выбирается игроком в меню (sv_zdf_startpistol.lua),
    -- зашитых пистолетов больше нет — ни HL2 9mm, ни самодельных.

    if cid == "engineer" then
        -- Engineer welding speed is a class perk, not a farmable inventory item.
        if not ply._zdfStarterGranted and ZDF and ZDF.Economy then
            timer.Simple(0.6,function()
                if IsValid(ply) and ply:Alive() and not (ZDF.Siege and ZDF.Siege.Sessions[ply:SteamID64()]) then ZDF.Economy.AddBelts(ply,1) end
            end)
        end
    elseif cid == "assault" then
        ply:GiveAmmo(90, "Pistol", true)
        ply:GiveAmmo(90, "SMG1", true)
    elseif cid == "medic" then
        -- Medic starts healthy; healing aura is the class resource.
    elseif cid == "specops" then
        ply:Give("weapon_frag")
        ply:GiveAmmo(2, "Grenade", true)
    end
    ply._zdfStarterGranted=true
    ply:SelectWeapon("weapon_pistol")
end

function GM:PlayerInitialSpawn(ply)
    self.BaseClass.PlayerInitialSpawn(self, ply)
    ply:SetNWString("ZDF_SurvClass", "engineer")
    timer.Simple(0.35, function()
        if IsValid(ply) then
            if ZDF and ZDF.Economy then
                local saved=ZDF.Siege and ZDF.Siege.Sessions and ZDF.Siege.Sessions[ply:SteamID64()]
                ZDF.Economy.SetCash(ply, saved and saved.cash or cvStartMoney:GetInt())
            end
            net.Start("ZDF_GM_OpenClassMenu")
            net.Send(ply)
        end
    end)
end

function GM:PlayerLoadout(ply)
    self:ApplyClassLoadout(ply)
    return true
end

function GM:ShowTeam(ply)
    net.Start("ZDF_GM_OpenClassMenu")
    net.Send(ply)
end

net.Receive("ZDF_GM_SelectClass", function(_, ply)
    if not IsValid(ply) then return end
    local cid = net.ReadString()
    if not ZDF_SURV_CLASSES[cid] then return end
    if CurTime()<(ply._zdfLastClassSwap or 0) then return end
    ply._zdfLastClassSwap=CurTime()+2
    ply._zdfPendingClass=cid
    -- КЛАСС ПРИМЕНЯЕТСЯ СРАЗУ: выдаём хп/броню/снаряжение на живого игрока
    -- (раньше ждали респавна — игрока это бесило). Ресурсы классов не пополняются.
    local gm = gmod.GetGamemode and gmod.GetGamemode() or GM
    if ply:Alive() and GM and GM.ApplyClassLoadout then
        -- ВАЖНО: вызов С self (GM.ApplyClassLoadout(ply) передавал ply как self,
        -- функция молча выходила — класс применялся только после респавна!)
        local ok, err = pcall(GM.ApplyClassLoadout, GM, ply)
        if ok then
            ply:ChatPrint("[Класс] "..ZDF_SURV_CLASSES[cid].name.." применён СРАЗУ (снаряжение обновлено).")
        else
            ply:ChatPrint("[Класс] Ошибка применения: "..tostring(err))
        end
    else
        ply:ChatPrint("[Класс] "..ZDF_SURV_CLASSES[cid].name.." будет применён при возрождении.")
    end
end)

-- Class passive damage bonuses (Assault +20% bullet dmg, SpecOps +30% headshot/blast dmg)
hook.Add("EntityTakeDamage", "ZDF_GM_ClassDamageBonuses", function(target, dmg)
    if not IsValid(target) or not (target:IsNPC() or target:IsNextBot()) then return end
    local att = dmg:GetAttacker()
    if not IsValid(att) or not att:IsPlayer() then return end
    local cid = att:GetNWString("ZDF_SurvClass", "")
    if cid == "assault" and dmg:IsBulletDamage() then
        dmg:ScaleDamage(1.20)
    elseif cid == "specops" and dmg:IsExplosionDamage() then
        dmg:ScaleDamage(1.30)
    end
end)

hook.Add("ScaleNPCDamage", "ZDF_GM_SpecOpsHeadshot", function(npc, hitgroup, dmg)
    local att = dmg:GetAttacker()
    if IsValid(att) and att:IsPlayer() and att:GetNWString("ZDF_SurvClass", "") == "specops" and hitgroup == HITGROUP_HEAD then
        dmg:ScaleDamage(1.30)
    end
end)

-- Medic healing aura every 4 seconds
timer.Create("ZDF_GM_MedicAura", 4.0, 0, function()
    for _, med in ipairs(player.GetAll()) do
        if IsValid(med) and med:Alive() and med:GetNWString("ZDF_SurvClass", "") == "medic" then
            for _, ally in ipairs(ents.FindInSphere(med:GetPos(), 260)) do
                if IsValid(ally) and ally:IsPlayer() and ally:Alive() and not ally:GetNWBool("ZDF_Downed") and ally:Health() < ally:GetMaxHealth() then
                    ally:SetHealth(math.min(ally:GetMaxHealth(), ally:Health() + 3))
                end
            end
        end
    end
end)

-- ============================================================================
-- WAVE SURVIVAL DIRECTOR (Prep -> Siege Wave -> Cash Bonus!)
-- ============================================================================
local waveState = {
    phase      = "prep", -- "prep" or "wave"
    wave       = 0,
    phaseEnd   = 0,
    toSpawn    = 0,
    nextSpawn  = 0,
    aliveList  = {},
}

local function SyncWaveGlobals()
    local w=waveState.wave
    local event=(w%5==0 and "boss") or (w>1 and w%4==0 and "runners") or (w>1 and w%4==2 and "siege") or (w>1 and w%4==3 and "laststand") or "normal"
    SetGlobalString("ZDF_WaveEvent",event)
    SetGlobalString("ZDF_WavePhase", waveState.phase)
    SetGlobalInt("ZDF_WaveNum", waveState.wave)
    SetGlobalFloat("ZDF_WavePhaseEnd", waveState.phaseEnd)
    local aliveCnt = 0
    for i = #waveState.aliveList, 1, -1 do
        local z = waveState.aliveList[i]
        if IsValid(z) and z:Health() > 0 then
            aliveCnt = aliveCnt + 1
        else
            table.remove(waveState.aliveList, i)
        end
    end
    SetGlobalInt("ZDF_WaveRemaining", aliveCnt + waveState.toSpawn)
    return aliveCnt
end

local function FindZombieSpawnPos()
    local plys = {}
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then plys[#plys + 1] = p end
    end
    if #plys == 0 then return nil end

    -- 1. Use navmesh areas 650..1750u away if map has a .nav mesh!
    if navmesh and navmesh.IsLoaded and navmesh.IsLoaded() then
        local anchor = plys[math.random(#plys)]:GetPos()
        local areas = navmesh.Find(anchor, 1800, 220, 220)
        local valid = {}
        for _, a in ipairs(areas or {}) do
            if a and not a:IsUnderwater() then
                local c = a:GetCenter()
                local tooClose = false
                for _, p in ipairs(plys) do
                    if p:GetPos():DistToSqr(c) < (580 * 580) then tooClose = true break end
                end
                if not tooClose then valid[#valid + 1] = c + Vector(0, 0, 12) end
            end
        end
        if #valid > 0 then return valid[math.random(#valid)] end
    end

    -- 2. Fallback: radial ground raycast around a random living player
    local base = plys[math.random(#plys)]:GetPos()
    for _ = 1, 14 do
        local ang = math.rad(math.random(0, 359))
        local dist = math.random(680, 1450)
        local probe = base + Vector(math.cos(ang) * dist, math.sin(ang) * dist, 180)
        local tr = util.TraceHull({
            start  = probe,
            endpos = probe - Vector(0, 0, 520),
            mins   = Vector(-16, -16, 0),
            maxs   = Vector(16, 16, 72),
            mask   = MASK_NPCSOLID_BRUSHONLY,
        })
        if tr.Hit and not tr.StartSolid then
            -- ОПОРА ЕСТЬ (спавн по земле, не в воздухе); проверяем, что над
            -- точкой есть место для NPC. (Vector:IsInWorld в этой сборке
            -- GMod НЕ существует — см. краш-фиксы v8/v11!)
            local head = util.TraceHull({
                start  = tr.HitPos + Vector(0, 0, 8),
                endpos = tr.HitPos + Vector(0, 0, 96),
                mins   = Vector(-16, -16, 0),
                maxs   = Vector(16, 16, 0),
                mask   = MASK_NPCSOLID_BRUSHONLY,
            })
            if not head.Hit then return tr.HitPos + Vector(0, 0, 8) end
        end
    end
    return nil
end

local function SpawnWaveZombie(waveNum, diff)
    local pos = FindZombieSpawnPos()
    if not pos then return false end

    local cls = "npc_zombie"
    local r = math.random(1, 100)
    if waveNum % 5 == 0 and waveState.toSpawn == 1 then
        cls = "npc_antlionguard"
    elseif waveNum >= 4 and r <= 20 then
        cls = "npc_poisonzombie"
    elseif waveNum >= 3 and r <= 42 then
        cls = "npc_zombine"
    elseif waveNum >= 2 and r <= 68 then
        cls = "npc_fastzombie"
    end

    if cls~="npc_antlionguard" and GetGlobalString("ZDF_WaveEvent")=="runners" then cls="npc_fastzombie" end
    local npc = ents.Create(cls)
    if not IsValid(npc) then return end
    npc:SetPos(pos)
    npc:SetAngles(Angle(0, math.random(0, 359), 0))
    npc:Spawn()
    npc:Activate()

    -- БЫЛО (1 + (wave-1)*0.14) без потолка: к 20-й волне множитель 3.7+ и зомби
    -- не убивались даже барреттом. Теперь: рост 0.075/волну, ЖЁСТКИЙ ПОТОЛОК
    -- множителя 2.4 + конвар zdf_zombie_hp_scale.
    local hpScaleCv = GetConVar("zdf_zombie_hp_scale")
    local hpMult = math.min(2.4, (1.0 + (waveNum - 1) * 0.075) * (0.75 + diff * 0.25))
        * (hpScaleCv and hpScaleCv:GetFloat() or 1)
    local newHP = math.Round(math.max(50, npc:GetMaxHealth()) * hpMult)
    npc:SetMaxHealth(newHP)
    npc:SetHealth(newHP)

    -- Aggro onto nearest player immediately
    local bestP, bestD = nil, 999999999
    for _, p in ipairs(player.GetAll()) do
        if IsValid(p) and p:Alive() then
            local d = p:GetPos():DistToSqr(pos)
            if d < bestD then bestD = d bestP = p end
        end
    end
    if IsValid(bestP) and npc.UpdateEnemyMemory then
        npc:SetEnemy(bestP)
        npc:UpdateEnemyMemory(bestP, bestP:GetPos())
    end

    if ZDF and ZDF.Siege then ZDF.Siege.ConfigureNPC(npc,waveNum,GetGlobalString("ZDF_WaveEvent")) end
    npc._zdfBornAt=CurTime()
    waveState.aliveList[#waveState.aliveList + 1] = npc
    return true
end

-- ВОССТАНОВЛЕНИЕ ВОЛНЫ после перезапуска карты: продолжаем с сохранённой
hook.Add("InitPostEntity", "ZDF_WaveRestore", function()
    if not cvSaveWave:GetBool() then return end
    local f = "zdf_progress/wave_" .. game.GetMap() .. ".txt"
    if not file.Exists(f, "DATA") then return end
    local t = util.JSONToTable(file.Read(f, "DATA") or "")
    if t and tonumber(t.wave) and tonumber(t.wave) > 1 then
        waveState.wave = math.floor(tonumber(t.wave))
        waveState.phase = "prep"
        waveState.phaseEnd = CurTime() + cvPrepSec:GetInt()
        print("[ZDF] Волна восстановлена: продолжаем с волны " .. waveState.wave)
        for _, p in ipairs(player.GetAll()) do
            p:ChatPrint("[Прогресс] Волна восстановлена: продолжаем с волны " .. waveState.wave)
        end
    end
end)

-- СБРОС ВОЛНЫ на 1 (админ): + удаление сохранённого номера волны
concommand.Add("zdf_wave_reset", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then return end
    waveState.wave = 1
    waveState.phase = "prep"
    waveState.phaseEnd = CurTime() + cvPrepSec:GetInt()
    SyncWaveGlobals()
    local wf = "zdf_progress/wave_" .. game.GetMap() .. ".txt"
    if file.Exists(wf, "DATA") then file.Delete(wf) end
    print("[ZDF] Волна сброшена на 1" .. (IsValid(ply) and (" игроком " .. ply:Nick()) or "") )
    for _, p2 in ipairs(player.GetAll()) do
        p2:ChatPrint("[Волна] Сброс: начинаем с волны 1. Подготовка...")
    end
end)

timer.Create("ZDF_GM_WaveDirectorTick", 1.0, 0, function()
    if not cvWavesOn:GetBool() then
        SetGlobalString("ZDF_WavePhase", "off")
        return
    end
    if #player.GetAll() == 0 then return end

    local now = CurTime()
    if waveState.wave == 0 and waveState.phaseEnd == 0 then
        waveState.phase = "prep"
        waveState.wave = 1
        waveState.phaseEnd = now + cvPrepSec:GetInt()
    end

    for _,n in ipairs(waveState.aliveList) do
        if IsValid(n) and now-(n._zdfBornAt or now)>240 then n._zdfRewardPaid=true;n:Remove() end
    end
    local alive = SyncWaveGlobals()

    if waveState.phase == "prep" then
        if now >= waveState.phaseEnd then
            local diff = math.Clamp(cvDiff:GetInt(), 1, 3)
            local pCount = math.max(1, #player.GetAll())
            waveState.phase = "wave"
            waveState.toSpawn = math.Clamp(6 + waveState.wave * 4 + (pCount - 1) * 3 + (diff - 1) * 3, 8, 70)
            waveState.nextSpawn = now + 0.5
            for _, p in ipairs(player.GetAll()) do
                p:EmitSound("ambient/alarms/warningbell1.wav", 72, 100, 0.8)
                p:ChatPrint(string.format("⚠ ВОЛНА %d НАЧАЛАСЬ! Зомби в орде: %d", waveState.wave, waveState.toSpawn))
            end
            SyncWaveGlobals()
        end
    elseif waveState.phase == "wave" then
        if waveState.toSpawn > 0 and alive < 24 and now >= waveState.nextSpawn then
            if SpawnWaveZombie(waveState.wave, math.Clamp(cvDiff:GetInt(), 1, 3)) then
                waveState.toSpawn = waveState.toSpawn - 1
            end
            local laststand=GetGlobalString("ZDF_WaveEvent")=="laststand"
            waveState.nextSpawn = now + math.max(0.5, 1.8 - waveState.wave * 0.08)*(laststand and 0.6 or 1)
            SyncWaveGlobals()
        elseif waveState.toSpawn <= 0 and alive <= 0 then
            hook.Run("ZDF_WaveCompleted",waveState.wave)
            local bonus = math.min(350,70 + waveState.wave * 20)
            for _, p in ipairs(player.GetAll()) do
                if p:Alive() and not p:GetNWBool("ZDF_Downed") and ZDF and ZDF.Economy then ZDF.Economy.AddCash(p, math.floor(bonus*(ZDF.Siege and ZDF.Siege.RewardScale:GetFloat() or 1))) end
                p:EmitSound("items/suitchargeok1.wav", 74, 100, 0.9)
                p:ChatPrint(string.format("✔ ВОЛНА %d ОТРАЖЕНА! Премия каждому выжившему: +$%d!", waveState.wave, bonus))
            end
            waveState.wave = waveState.wave + 1
            waveState.phase = "prep"
            waveState.phaseEnd = now + cvPrepSec:GetInt()
            SyncWaveGlobals()
            -- СОХРАНЕНИЕ ВОЛНЫ: продолжим с этой волны после перезапуска карты
            if cvSaveWave:GetBool() then
                file.CreateDir("zdf_progress")
                file.Write("zdf_progress/wave_" .. game.GetMap() .. ".txt", util.TableToJSON({ wave = waveState.wave }, true))
            end
        end
    end
end)
