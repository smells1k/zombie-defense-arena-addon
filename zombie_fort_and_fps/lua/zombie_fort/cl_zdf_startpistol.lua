-- ============================================================================
-- ZDF — МЕНЮ ВЫБОРА СТАРТОВОГО ПИСТОЛЕТА (клиент). Открывается при первом
-- спавне (пока не выбрал) и по команде zdf_startpistol. Список = ВСЕ
-- пистолеты из загруженных аддонов + каталог CS:S + «Страж». Бесплатно.
-- ============================================================================
if SERVER then return end

surface.CreateFont("ZDF_SP_Small",  { font = "Tahoma", size = math.max(14, math.floor(ScrH() / 55)), weight = 600 })
surface.CreateFont("ZDF_SP_Medium", { font = "Tahoma", size = math.max(18, math.floor(ScrH() / 42)), weight = 700 })

local function BuildPistolList()
    local out, seen = {}, {}
    if ZDF and ZDF.BuyTierOf then
        for _, w in ipairs(weapons.GetList()) do
            local cls = w.ClassName
            if cls and not seen[cls] and w.Spawnable ~= false
                and not string.find(cls, "_base$")
                and not string.find(cls, "^gmod_") then
                local sw = weapons.GetStored(cls)
                if sw and ZDF.BuyTierOf(sw, cls) == "pistol" then
                    seen[cls] = true
                    out[#out + 1] = { cls = cls, name = language.GetPhrase(sw.PrintName or cls), model = sw.ViewModel or sw.WorldModel }
                end
            end
        end
    end
    if CSS_CFG and CSS_CFG.Items then
        for _, item in pairs(CSS_CFG.Items) do
            if item.category == "pistols" and item.class and weapons.GetStored(item.class) and not seen[item.class] then
                seen[item.class] = true
                out[#out + 1] = { cls = item.class, name = item.short or item.class, model = item.model }
            end
        end
    end
    if weapons.GetStored("weapon_zdf_pistol") then
        out[#out + 1] = { cls = "weapon_zdf_pistol", name = "9mm «Страж» (усиленный)", model = "models/weapons/v_pistol.mdl" }
    end
    table.sort(out, function(a, b) return string.lower(a.name) < string.lower(b.name) end)
    return out
end

local function OpenPicker()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local f = vgui.Create("DFrame")
    f:SetSize(math.min(560, ScrW() - 60), math.min(560, ScrH() - 60))
    f:Center()
    f:SetTitle("")
    f:MakePopup()
    f.Paint = function(pnl, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(13, 18, 25, 248))
        surface.SetDrawColor(86, 224, 142, 220)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
        draw.SimpleText("ВЫБОР СТАРТОВОГО ПИСТОЛЕТА (бесплатно)", "ZDF_SP_Medium", 16, 20, Color(95, 240, 155), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("Сменить в любой момент: zdf_startpistol", "ZDF_SP_Small", 16, 46, Color(175, 195, 215), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local list = BuildPistolList()
    local scroll = vgui.Create("DScrollPanel", f)
    scroll:SetPos(12, 62)
    scroll:SetSize(f:GetWide() - 24, f:GetTall() - 76)

    for _, it in ipairs(list) do
        local btn = scroll:Add("DButton")
        btn:Dock(TOP)
        btn:DockMargin(4, 4, 4, 0)
        btn:SetTall(40)
        btn:SetText("")
        btn.DoClick = function()
            surface.PlaySound("buttons/button14.wav")
            net.Start("ZDF_StartPistolPick")
                net.WriteString(it.cls)
            net.SendToServer()
            f:Remove()
        end
        btn.Paint = function(pnl, w, h)
            local bg = pnl:IsHovered() and Color(24, 52, 34, 240) or Color(26, 32, 40, 235)
            draw.RoundedBox(6, 0, 0, w, h, bg)
            if pnl:IsHovered() then
                surface.SetDrawColor(86, 224, 142, 190)
                surface.DrawOutlinedRect(0, 0, w, h, 1)
            end
            draw.SimpleText(it.name, "ZDF_SP_Small", 12, h * 0.5, Color(220, 240, 225), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(it.cls, "ZDF_SP_Small", w - 10, h * 0.5, Color(140, 160, 175), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
end

net.Receive("ZDF_StartPistolMenu", OpenPicker)
