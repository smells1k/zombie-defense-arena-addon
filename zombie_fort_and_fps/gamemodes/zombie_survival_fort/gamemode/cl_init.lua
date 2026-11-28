include("shared.lua")

-- When Sandbox was NOT enabled in the Map Selection Menu, pressing [Q] opens the $ Build Catalog instead of free Sandbox Q-menu!
function GM:OnSpawnMenuOpen()
    if self:IsSandboxAllowed() then
        if self.BaseClass and self.BaseClass.OnSpawnMenuOpen then
            return self.BaseClass.OnSpawnMenuOpen(self)
        end
        return true
    end
    if ZDF and ZDF.Builder and ZDF.Builder.OpenCatalogUI then
        ZDF.Builder.OpenCatalogUI()
    end
    return false
end

function GM:ContextMenuOpen()
    return self:IsSandboxAllowed()
end

-- [F2] Survivor Class Selection UI
local clsFrame = nil
local function OpenClassPicker()
    if IsValid(clsFrame) then clsFrame:Close() return end
    local f = vgui.Create("DFrame")
    clsFrame = f
    f:SetSize(560, 355)
    f:Center()
    f:SetTitle("")
    f:MakePopup()
    f.Paint = function(s, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(13, 18, 25, 248))
        surface.SetDrawColor(85, 228, 142, 220)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
        draw.SimpleText("КЛАСС НА СЛЕДУЮЩЕЕ ВОЗРОЖДЕНИЕ [F2]", "ZDF_UI_Bold", 16, 18, Color(95, 240, 155), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        local sbTxt = GAMEMODE:IsSandboxAllowed() and "Режим карты: SANDBOX ВКЛЮЧЁН" or "Режим карты: ЧИСТОЕ ВЫЖИВАНИЕ (Sandbox выкл.)"
        draw.SimpleText(sbTxt, "ZDF_UI_Small", 16, 38, Color(175, 198, 220), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local order = { "engineer", "assault", "medic", "specops" }
    local y = 58
    for _, cid in ipairs(order) do
        local c = ZDF_SURV_CLASSES[cid]
        local b = vgui.Create("DButton", f)
        b:SetPos(14, y)
        b:SetSize(532, 64)
        b:SetText("")
        b.Paint = function(s, w, h)
            local cur = LocalPlayer():GetNWString("ZDF_SurvClass", "engineer") == cid
            draw.RoundedBox(6, 0, 0, w, h, cur and Color(28, 68, 52, 245) or (s:IsHovered() and Color(28, 38, 50, 245) or Color(20, 27, 36, 240)))
            surface.SetDrawColor(cur and Color(90, 240, 150) or Color(58, 74, 92))
            surface.DrawOutlinedRect(0, 0, w, h, cur and 2 or 1)
            draw.SimpleText(c.name .. string.format("   [%d HP / %d Брони]", c.hp, c.armor), "ZDF_UI_Bold", 14, 20, Color(238, 246, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(c.desc, "ZDF_UI_Small", 14, 44, Color(172, 194, 214), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        b.DoClick = function()
            surface.PlaySound("buttons/button14.wav")
            net.Start("ZDF_GM_SelectClass")
                net.WriteString(cid)
            net.SendToServer()
            f:Close()
        end
        y = y + 71
    end
end

net.Receive("ZDF_GM_OpenClassMenu", OpenClassPicker)

-- Top-Center Zombie Survival HUD (Wave / Timer / Remaining Zombies / Cash / Keys)
hook.Add("HUDPaint", "ZDF_GM_SurvivalTopHUD", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local sw = ScrW()
    local phase = GetGlobalString("ZDF_WavePhase", "prep")
    local wave  = GetGlobalInt("ZDF_WaveNum", 1)
    local rem   = GetGlobalInt("ZDF_WaveRemaining", 0)
    local pEnd  = GetGlobalFloat("ZDF_WavePhaseEnd", 0)
    local cash  = (ZDF and ZDF.Economy and ZDF.Economy.GetCash(ply)) or ply:GetNWInt("ZDF_Cash", 0)
    local belts = (ZDF and ZDF.Economy and ZDF.Economy.GetBelts(ply)) or ply:GetNWInt("ZDF_TurretBelts", 0)
    local cid   = ply:GetNWString("ZDF_SurvClass", "engineer")
    local cname = (ZDF_SURV_CLASSES[cid] and ZDF_SURV_CLASSES[cid].name) or "Выживший"

    local w, h = 510, 56
    local x, y = math.floor((sw - w) * 0.5), 12
    surface.SetDrawColor(11, 16, 22, 228)
    surface.DrawRect(x, y, w, h)
    local col = (phase == "wave") and Color(245, 90, 75) or Color(86, 232, 142)
    surface.SetDrawColor(col)
    surface.DrawOutlinedRect(x, y, w, h, 2)

    local topLine
    if phase == "off" then
        topLine = string.format("СВОБОДНОЕ ВЫЖИВАНИЕ  •  СЧЁТ: $%d  •  ЛЕНТЫ: %d", cash, belts)
    elseif phase == "prep" then
        local sec = math.max(0, math.ceil(pEnd - CurTime()))
        topLine = string.format("ПОДГОТОВКА К ВОЛНЕ %d:  %d сек.   |   $%d   |   Ленты: %d", wave, sec, cash, belts)
    else
        topLine = string.format("⚔ ВОЛНА %d  —  ОСТАЛОСЬ ЗОМБИ: %d   |   $%d   |   Ленты: %d", wave, rem, cash, belts)
    end
    draw.SimpleText(topLine, "ZDF_UI_Bold", sw * 0.5, y + 18, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(cname .. "  •  [F2] Класс  •  [F3 / Q] Планшет Постройки ($)  •  [Ctrl+R] Меню построек", "ZDF_UI_Small", sw * 0.5, y + 40, Color(195, 212, 228), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end)
