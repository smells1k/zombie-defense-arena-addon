-- ============================================================================
-- ZDF REVIVE ANIM — анимации реанимации в стиле Left 4 Dead.
-- Если у игроков установлен мод [xdR] Left 4 Dead animations (xdshot,
-- Workshop 2411672781 + xdReanimsBase GMod), у моделей есть лефтовские
-- секвенции: реаниматор на корточках «поднимает» раненого, раненый лежит
-- и ползёт, при подъёме — вставание. БЕЗ мода всё работает как раньше
-- (присед-поддержка вместо анимации).
-- Идём по NW-флагам, которые ставит sv_zdf_siege.lua:
--   ZDF_Reviving/ZDF_ReviveSeq/ZDF_ReviveKneel  — реаниматор
--   ZDF_BeingRevived/ZDF_VictimSeq              — раненый при подъёме
--   ZDF_Downed/ZDF_CrawlSeq/ZDF_DownIdleSeq     — ползание/лежание
--   ZDF_GettingUp/ZDF_GetUpSeq                  — вставание после подъёма
-- ============================================================================

ZDF = ZDF or {}
ZDF.ReviveAnim = ZDF.ReviveAnim or {}
local RA = ZDF.ReviveAnim

-- В каких секвенциях ищем лефтовские анимации (порядок важен!)
local KINDS = {
    revive      = { "revive_friend", "revive" },
    beingrev    = { "being_revived", "revived" },
    crawl       = { "incap_crawl", "crawl" },
    downed_idle = { "incap", "lying", "laid", "downed" },
    getup       = { "getup", "get_up", "getting_up" },
}

local seqCache = {}

-- Возвращает id секвенции (-1 если её нет — например, мод анимаций не установлен)
function RA.FindSeq(ply, kind)
    if not IsValid(ply) then return -1 end
    local subs = KINDS[kind]
    if not subs then return -1 end
    local key = (ply:GetModel() or "?") .. ":" .. kind
    if seqCache[key] ~= nil then return seqCache[key] end
    local found = -1
    for _, name in ipairs(ply:GetSequenceList()) do
        local low = string.lower(name or "")
        for _, sub in ipairs(subs) do
            if string.find(low, sub, 1, true) then
                found = ply:LookupSequence(name)
                break
            end
        end
        if found >= 0 then break end
    end
    seqCache[key] = found
    return found
end

if SERVER then
    function RA.Clear(ply)
        if not IsValid(ply) then return end
        ply:SetNWBool("ZDF_Reviving", false)
        ply:SetNWBool("ZDF_ReviveKneel", false)
        ply:SetNWBool("ZDF_BeingRevived", false)
        ply:SetNWBool("ZDF_GettingUp", false)
        ply:SetNWInt("ZDF_ReviveSeq", -1)
        ply:SetNWInt("ZDF_VictimSeq", -1)
    end

    -- Реаниматор начал подъём: играть анимацию ревайва (или присед-фоллбэк)
    function RA.StartReviver(ply)
        if not IsValid(ply) then return end
        local seq = RA.FindSeq(ply, "revive")
        ply:SetNWInt("ZDF_ReviveSeq", seq)
        ply:SetNWBool("ZDF_ReviveKneel", seq < 0)
        ply:SetNWBool("ZDF_Reviving", true)
    end

    -- Раненого поднимают: он лежит и ждёт
    function RA.StartVictim(ply)
        if not IsValid(ply) then return end
        ply:SetNWInt("ZDF_VictimSeq", RA.FindSeq(ply, "beingrev"))
        ply:SetNWBool("ZDF_BeingRevived", true)
    end

    function RA.StopAll(ply)
        if not IsValid(ply) then return end
        ply:SetNWBool("ZDF_Reviving", false)
        ply:SetNWBool("ZDF_ReviveKneel", false)
        ply:SetNWBool("ZDF_BeingRevived", false)
        ply:SetNWInt("ZDF_ReviveSeq", -1)
        ply:SetNWInt("ZDF_VictimSeq", -1)
    end

    -- Вставание после успешного подъёма
    function RA.PlayGetUp(ply)
        if not IsValid(ply) then return end
        local seq = RA.FindSeq(ply, "getup")
        if seq >= 0 then
            ply:SetNWInt("ZDF_GetUpSeq", seq)
            ply:SetNWBool("ZDF_GettingUp", true)
            local dur = math.Clamp(ply:SequenceDuration(seq) or 1.2, 0.5, 2.0)
            timer.Simple(dur, function()
                if IsValid(ply) then ply:SetNWBool("ZDF_GettingUp", false) end
            end)
        end
    end

    AddCSLuaFile("zombie_fort/sh_zdf_revive_anim.lua") -- чтобы клиенты получили файл и при OTA-хотфиксе
end

-- Фоллбэки (клиентские вызовы никогда не дойдут до серверных версий)
RA.StartReviver = RA.StartReviver or function() end
RA.StartVictim  = RA.StartVictim  or function() end
RA.StopAll      = RA.StopAll      or function() end
RA.PlayGetUp    = RA.PlayGetUp    or function() end
RA.Clear        = RA.Clear        or function() end

-- Переопределение анимации игрока (работает и на сервере, и на клиенте —
-- так анимации корректно синхронизируются и не ломаются предикшеном).
hook.Add("CalcMainActivity", "ZDF_ReviveAnimSeq", function(ply, velocity)
    if ply:GetNWBool("ZDF_GettingUp") then
        local seq = ply:GetNWInt("ZDF_GetUpSeq", -1)
        if seq and seq >= 0 then
            local act = ply:GetSequenceActivity(seq)
            if act and act ~= -1 then return act, seq end
        end
    end
    if ply:GetNWBool("ZDF_Reviving") then
        local seq = ply:GetNWInt("ZDF_ReviveSeq", -1)
        if seq and seq >= 0 then
            local act = ply:GetSequenceActivity(seq)
            if act and act ~= -1 then return act, seq end
        end
    end
    if ply:GetNWBool("ZDF_BeingRevived") then
        local seq = ply:GetNWInt("ZDF_VictimSeq", -1)
        if seq and seq >= 0 then
            local act = ply:GetSequenceActivity(seq)
            if act and act ~= -1 then return act, seq end
        end
    end
    if ply:GetNWBool("ZDF_Downed") then
        local spd = math.sqrt(velocity.x * velocity.x + velocity.y * velocity.y)
        local seq = (spd > 5) and ply:GetNWInt("ZDF_CrawlSeq", -1) or ply:GetNWInt("ZDF_DownIdleSeq", -1)
        if seq and seq >= 0 then
            local act = ply:GetSequenceActivity(seq)
            if act and act ~= -1 then return act, seq end
        end
    end
end)
