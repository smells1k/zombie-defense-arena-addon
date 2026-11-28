include("shared.lua")

local MODE_TITLES = {
    tier1  = { title = "СУНДУК СНАБЖЕНИЯ [ТИР 1]", col = Color(92, 224, 138) },
    tier2  = { title = "ВОЕННЫЙ СУНДУК [ТИР 2]",   col = Color(95, 180, 255) },
    tier3  = { title = "ЭЛИТНЫЙ СУНДУК [ТИР 3]",   col = Color(255, 198, 75) },
    med    = { title = "МЕДИЦИНСКИЙ СУНДУК",       col = Color(255, 105, 115) },
    ammo   = { title = "ЯЩИК БОЕПРИПАСОВ",         col = Color(255, 180, 95) },
    custom = { title = "ОСОБЫЙ СУНДУК ЛУТА",       col = Color(195, 140, 255) },
}

function ENT:Draw()
    self:DrawModel()
end

function ENT:DrawTranslucent()
end

hook.Add("HUDPaint", "ZD_LootChestsHUD2D", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    local sw, sh = ScrW(), ScrH()
    local cx, cy = sw * 0.5, sh * 0.5
    local plyPos = ply:GetPos()

    local bestChest, bestCenterDistSqr = nil, (220 * 220)
    local bestScr = nil

    for _, ent in ipairs(ents.FindByClass("ent_zd_loot_chest")) do
        if IsValid(ent) and plyPos:DistToSqr(ent:GetPos()) <= (360 * 360) then
            local _, maxs = ent:GetModelBounds()
            local topZ = (maxs and maxs.z or 28) + 12
            local scr = (ent:GetPos() + Vector(0, 0, topZ)):ToScreen()
            if scr.visible and scr.x > 20 and scr.x < sw - 20 and scr.y > 20 and scr.y < sh - 20 then
                local cd2 = (scr.x - cx) ^ 2 + (scr.y - cy) ^ 2
                if cd2 < bestCenterDistSqr then
                    bestCenterDistSqr = cd2
                    bestChest = ent
                    bestScr = scr
                end
            end
        end
    end

    if IsValid(bestChest) and bestScr then
        local ready = bestChest:GetIsReady()
        local modeInfo = MODE_TITLES[bestChest:GetLootMode()] or MODE_TITLES.tier1
        local accent = ready and modeInfo.col or Color(255, 155, 70)

        surface.SetFont("ZD_UI_Body")
        local tw = surface.GetTextSize(modeInfo.title)
        local w, h = math.max(230, tw + 34), 50
        local x, y = math.floor(bestScr.x - w * 0.5), math.floor(bestScr.y - h * 0.5)

        surface.SetDrawColor(12, 16, 22, 228)
        surface.DrawRect(x, y, w, h)
        surface.SetDrawColor(accent)
        surface.DrawOutlinedRect(x, y, w, h, 2)
        draw.SimpleText(modeInfo.title, "ZD_UI_Body", bestScr.x, y + 15, accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        if ready then
            local sub = bestChest:GetIsOpened() and "[E] Осмотреть лут" or "[E] Открыть сундук"
            draw.SimpleText(sub, "ZD_UI_Small", bestScr.x, y + 36, Color(235, 245, 250), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            local rem = math.max(0, bestChest:GetNextRespawnTime() - CurTime())
            local total = math.max(1, bestChest:GetRespawnDelay())
            local frac = 1 - math.Clamp(rem / total, 0, 1)
            surface.SetDrawColor(35, 42, 52, 235)
            surface.DrawRect(x + 10, y + 28, w - 20, 14)
            surface.SetDrawColor(255, 155, 65, 240)
            surface.DrawRect(x + 10, y + 28, math.floor((w - 20) * frac), 14)
            draw.SimpleText(string.format("Перезарядка: %.0fс", rem), "ZD_UI_Small", bestScr.x, y + 35, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end)
