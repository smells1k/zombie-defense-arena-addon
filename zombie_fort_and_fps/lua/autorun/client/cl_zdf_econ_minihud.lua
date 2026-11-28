-- ============================================================================
-- ZDF — МИНИ-HUD ДЕНЕГ И КОРОБОВ ЛЕНТ ДЛЯ SANDBOX
-- В гейммоде «Zombie Defense: Survival» свой большой HUD сверху (деньги/ленты
-- уже в нём), а при игре в ОБЫЧНОМ Sandbox с монтированным аддоном никакого
-- HUD денег не было — теперь этот компактный виджет рисуется слева снизу.
-- Условие показа: сервер выдал экономику (NW-флаг ZDF_EconReady) и мы НЕ
-- в ZDF-гейммоде, чтобы не дублировать его HUD.
-- ============================================================================

local COL_PANEL_BG = Color(11, 16, 22, 228)
local COL_EDGE     = Color(86, 232, 142, 225)
local COL_CASH     = Color(122, 245, 165)
local COL_BELTS    = Color(255, 205, 95)
local COL_HINT     = Color(185, 200, 215)

hook.Add("HUDPaint", "ZDF_Addon_EconMiniHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    -- В самом гейммоде деньги/ленты рисует его большой верхний HUD — не дублируем
    if GAMEMODE and GAMEMODE.Name == "Zombie Defense: Survival" then return end
    -- Показываем только если сервер уже выдал кошелёк (флаг ставится при спавне игрока)
    if not ply:GetNWBool("ZDF_EconReady", false) then return end

    local cash  = ply:GetNWInt("ZDF_Cash", 0)
    local belts = ply:GetNWInt("ZDF_TurretBelts", 0)
    local stims = ply:GetNWInt("ZDF_Stims", 0)

    local w, h = 190, 76
    local x, y = 14, ScrH() - h - 14
    draw.RoundedBox(6, x, y, w, h, COL_PANEL_BG)
    surface.SetDrawColor(COL_EDGE.r, COL_EDGE.g, COL_EDGE.b, COL_EDGE.a)
    surface.DrawOutlinedRect(x, y, w, h, 2)

    draw.SimpleText("$" .. cash, "ZDF_UI_Bold", x + 12, y + 16, COL_CASH, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("Короба лент: " .. belts, "ZDF_UI_Small", x + 12, y + 38, COL_BELTS, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if stims > 0 then
        draw.SimpleText("Стимуляторы: " .. stims, "ZDF_UI_Small", x + 12, y + 57, COL_HINT, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end)
