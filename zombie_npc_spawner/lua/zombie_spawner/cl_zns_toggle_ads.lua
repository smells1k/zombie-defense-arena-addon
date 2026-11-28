ZNS = ZNS or {}
ZNS.ADS = ZNS.ADS or {}

local cvToggleADS    = CreateClientConVar("zns_toggle_ads",               "1", true, false, "Toggle ADS (aim down sights) on click instead of holding RMB (1/0)", 0, 1)
local cvCancelAction = CreateClientConVar("zns_toggle_ads_cancel_reload", "1", true, false, "Automatically exit ADS on reload or sprint (1/0)", 0, 1)
local cvHL2Zoom      = CreateClientConVar("zns_toggle_ads_hl2_zoom",      "0", true, false, "Enable toggle FOV zoom on standard HL2 pistol/357 (1/0)", 0, 1)
local cvShowBadge    = CreateClientConVar("zns_toggle_ads_indicator",     "1", true, false, "Show subtle ADS latched indicator on HUD (1/0)", 0, 1)

local NEVER_LATCH_CLASSES = {
    weapon_physgun     = true,
    weapon_physcannon  = true,
    gmod_tool          = true,
    gmod_camera        = true,
    weapon_crowbar     = true,
    weapon_stunstick   = true,
    weapon_fists       = true,
    weapon_medkit      = true,
    weapon_frag        = true,
    weapon_slam        = true,
    weapon_bugbait     = true,
    weapon_rpg         = true,
    weapon_crossbow    = true, -- already single-click toggle scope!
    weapon_smg1        = true, -- RMB fires grenade launcher!
    weapon_ar2         = true, -- RMB fires combine energy ball!
    weapon_shotgun     = true, -- RMB fires double barrel!
    weapon_pistol      = true,
    weapon_357         = true,
    weapon_alyxgun     = true,
    weapon_annabelle   = true,
}

local HL2_ZOOMABLE_CLASSES = {
    weapon_pistol  = true,
    weapon_357     = true,
    weapon_smg1    = false,
    weapon_ar2     = false,
}

local adsLatched      = false
local hl2ZoomLatched  = false
local wasRawAttack2   = false
local lastWeaponEnt   = NULL

function ZNS.ADS.IsLatched()
    return adsLatched or hl2ZoomLatched
end

function ZNS.ADS.Reset()
    adsLatched = false
    hl2ZoomLatched = false
end

local function WeaponAlreadyHasNativeToggle(wep)
    if not IsValid(wep) then return false end
    local base = string.lower(tostring(wep.Base or ""))

    -- M9K (bobs_gun_base / bobs_scoped_base) natively toggles ironsights on each SecondaryAttack click
    if string.find(base, "bobs_", 1, true) then
        return true
    end

    -- TFA Base if user already enabled cl_tfa_ironsights_toggle 1
    if wep.IsTFAWeapon then
        local cv = GetConVar("cl_tfa_ironsights_toggle")
        if cv and cv:GetBool() then return true end
    end

    -- ArcCW if user already enabled arccw_toggleads 1
    if wep.ArcCW then
        local cv = GetConVar("arccw_toggleads")
        if cv and cv:GetBool() then return true end
    end

    -- TacRP if user already enabled tacrp_toggleaim 1
    if wep.ArcticTacRP then
        local cv = GetConVar("tacrp_toggleaim")
        if cv and cv:GetBool() then return true end
    end

    return false
end

local function ClassifyWeaponForToggleADS(wep)
    if not IsValid(wep) then return "none" end
    local cls = string.lower(wep:GetClass() or "")
    if cls == "" then return "none" end
    if string.sub(cls, 1, 10) == "weapon_cu_" then return "none" end

    if HL2_ZOOMABLE_CLASSES[cls] and cvHL2Zoom:GetBool() then
        return "hl2_zoom"
    end

    if NEVER_LATCH_CLASSES[cls] then
        return "none"
    end

    if WeaponAlreadyHasNativeToggle(wep) then
        return "native_toggle"
    end

    return "hold_latch"
end

concommand.Add("zns_ads_toggle_mode", function()
    local nv = cvToggleADS:GetBool() and "0" or "1"
    RunConsoleCommand("zns_toggle_ads", nv)
    ZNS.ADS.Reset()
    notification.AddLegacy(nv == "1"
        and "[Прицел] Режим ПЕРЕКЛЮЧЕНИЯ прицела: ВКЛ (нажал — прицелился, нажал ещё раз — убрал)"
        or  "[Прицел] Режим УДЕРЖАНИЯ прицела: ВКЛ (стандартно)", NOTIFY_GENERIC, 3.5)
    surface.PlaySound("buttons/button14.wav")
end)

hook.Add("CreateMove", "ZNS_UniversalToggleADS", function(cmd)
    if not cvToggleADS:GetBool() then
        if adsLatched or hl2ZoomLatched then ZNS.ADS.Reset() end
        wasRawAttack2 = bit.band(cmd:GetButtons(), IN_ATTACK2) ~= 0
        return
    end

    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() or ply:InVehicle()
        or IsValid(ply:GetNWEntity("ZDF_ControlledTurret")) then
        ZNS.ADS.Reset()
        wasRawAttack2 = false
        return
    end

    local wep = ply:GetActiveWeapon()
    if wep ~= lastWeaponEnt then
        lastWeaponEnt = wep
        ZNS.ADS.Reset()
    end

    local btns = cmd:GetButtons()
    local rawDown = bit.band(btns, IN_ATTACK2) ~= 0
    local justPressed = rawDown and (not wasRawAttack2)
    wasRawAttack2 = rawDown

    if vgui.CursorVisible() or gui.IsGameUIVisible() then
        return
    end

    local mode = ClassifyWeaponForToggleADS(wep)
    if mode == "none" or mode == "native_toggle" then
        adsLatched = false
        hl2ZoomLatched = false
        return
    end

    -- Auto-exit ADS on Reload or Sprint-Move when enabled
    if cvCancelAction:GetBool() then
        local reloading = bit.band(btns, IN_RELOAD) ~= 0
        local sprinting = bit.band(btns, IN_SPEED) ~= 0 and (math.abs(cmd:GetForwardMove()) > 10 or math.abs(cmd:GetSideMove()) > 10)
        if reloading or sprinting then
            adsLatched = false
            hl2ZoomLatched = false
        end
    end

    if mode == "hl2_zoom" then
        adsLatched = false
        if justPressed then
            hl2ZoomLatched = not hl2ZoomLatched
            surface.PlaySound("weapons/sniper/sniper_zoomin.wav")
        end
        -- Strip raw IN_ATTACK2 so pistol/357 doesn't dry-click
        cmd:SetButtons(bit.band(btns, bit.bnot(IN_ATTACK2)))
        return
    end

    -- Standard Hold-to-ADS SWEPs (TFA, ArcCW, TacRP, CW2, MW Base, FAS2, etc.):
    hl2ZoomLatched = false
    if justPressed then
        adsLatched = not adsLatched
    end

    if adsLatched then
        cmd:SetButtons(bit.bor(btns, IN_ATTACK2))
    else
        -- Strip IN_ATTACK2 while finger is still lifting off the un-aim tap
        cmd:SetButtons(bit.band(btns, bit.bnot(IN_ATTACK2)))
    end
end)

hook.Add("CalcView", "ZNS_HL2FallbackToggleZoom", function(ply, pos, angles, fov)
    if hl2ZoomLatched and cvToggleADS:GetBool() and cvHL2Zoom:GetBool() then
        if IsValid(ply) and ply:Alive() and not IsValid(ply:GetNWEntity("ZDF_ControlledTurret")) then
            return {
                origin = pos,
                angles = angles,
                fov = 52
            }
        end
    end
end)

hook.Add("AdjustMouseSensitivity", "ZNS_HL2ZoomSens", function()
    if hl2ZoomLatched and cvToggleADS:GetBool() and cvHL2Zoom:GetBool() then
        return 0.6
    end
end)

hook.Add("HUDPaint", "ZNS_ToggleADSIndicator", function()
    if not cvToggleADS:GetBool() or not cvShowBadge:GetBool() then return end
    if not (adsLatched or hl2ZoomLatched) then return end

    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() or IsValid(ply:GetNWEntity("ZDF_ControlledTurret")) then return end

    local sw, sh = ScrW(), ScrH()
    draw.SimpleTextOutlined("ПРИЦЕЛ [ВКЛ]", "ZNS_UI_Small", sw * 0.5, sh - 28,
        Color(110, 238, 155, 215), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 190))
end)
