-- ============================================================================
-- ZDF — МИНИ-HUD ДЕНЕГ И КОРОБОВ ЛЕНТ (только в обычной Sandbox)
-- В гейммоде «Zombie Defense: Survival» деньги/ленты рисует его верхний HUD —
-- там виджет НЕ показывается. Под гейммодом css_sandbox — тоже не показывается
-- (у того свой HUD). Виден ТОЛЬКО в чистой Sandbox, и ставится ВЫШЕ зоны
-- дефолтного HUD здоровья GMod (CHudHealth, левый нижний угол) — «91» больше
-- не налезает на наш виджет и наоборот.
-- Настройка из консоли:
--   cl_zdf_minihud 0        — скрыть виджет совсем
--   cl_zdf_minihud_x 14     — отступ слева (пиксели)
--   cl_zdf_minihud_gap 130  — отступ снизу (пиксели); подними, если нужно выше
-- ============================================================================

local cvShow = CreateClientConVar("cl_zdf_minihud", "1", true, false, "Мини-HUD денег/лент: 1 = показывать, 0 = скрыть", 0, 1)
local cvX    = CreateClientConVar("cl_zdf_minihud_x", "14", true, false, "Отступ виджета от левого края, пиксели", -500, 4000)
local cvGap  = CreateClientConVar("cl_zdf_minihud_gap", "130", true, false, "Отступ виджета от нижнего края (над HP-баром), пиксели", 0, 4000)

local COL_PANEL_BG = Color(11, 16, 22, 228)
local COL_EDGE     = Color(86, 232, 142, 225)
local COL_CASH     = Color(122, 245, 165)
local COL_BELTS    = Color(255, 205, 95)
local COL_HINT     = Color(185, 200, 215)

hook.Add("HUDPaint", "ZDF_Addon_EconMiniHUD", function()
    if not cvShow:GetBool() then return end
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    -- В ZDF-гейммоде рисует его верхний HUD, в css_sandbox — свой HUD:
    -- наш виджет нужен ТОЛЬКО в чистой Sandbox, иначе не рисуем вообще
    local gm = GAMEMODE
    if gm then
        if gm.Name == "Zombie Defense: Survival" then return end
        if gm.FolderName and string.find(string.lower(gm.FolderName), "css_sandbox", 1, true) then return end
    end
    -- Показываем только если сервер уже выдал кошелёк (флаг ставится при спавне игрока)
    if not ply:GetNWBool("ZDF_EconReady", false) then return end

    local cash  = ply:GetNWInt("ZDF_Cash", 0)
    local belts = ply:GetNWInt("ZDF_TurretBelts", 0)
    local stims = ply:GetNWInt("ZDF_Stims", 0)

    local w, h = 190, (stims > 0) and 76 or 58
    local x = math.floor(cvX:GetInt())
    local y = math.floor(ScrH() - h - cvGap:GetInt())
    draw.RoundedBox(6, x, y, w, h, COL_PANEL_BG)
    surface.SetDrawColor(COL_EDGE.r, COL_EDGE.g, COL_EDGE.b, COL_EDGE.a)
    surface.DrawOutlinedRect(x, y, w, h, 2)

    draw.SimpleText("$" .. cash, "ZDF_UI_Bold", x + 12, y + 16, COL_CASH, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("Короба лент: " .. belts, "ZDF_UI_Small", x + 12, y + (h - 12), COL_BELTS, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if stims > 0 then
        draw.SimpleText("Стимуляторы: " .. stims, "ZDF_UI_Small", x + 12, y + 38, COL_HINT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end)
