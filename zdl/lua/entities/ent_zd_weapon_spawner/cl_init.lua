include("shared.lua")

local matGlow = Material("sprites/light_glow02_add")
local matWire = Material("models/wireframe")

local function HoldingEditTool()
    local ply = LocalPlayer()
    if not IsValid(ply) then return false end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) then return false end
    local cls = wep:GetClass()
    return cls == "gmod_tool" or cls == "weapon_physgun"
end

function ENT:EnsurePreviewModel()
    local mdl = self:GetPreviewModel()
    if not mdl or mdl == "" then mdl = "models/weapons/w_smg1.mdl" end

    if IsValid(self.ClientGhost) and self.ClientGhostModel == mdl then
        return self.ClientGhost
    end

    if IsValid(self.ClientGhost) then
        self.ClientGhost:Remove()
    end

    self.ClientGhost = ClientsideModel(mdl, RENDERGROUP_BOTH)
    if IsValid(self.ClientGhost) then
        self.ClientGhost:SetNoDraw(true)
        self.ClientGhostModel = mdl
    end
    return self.ClientGhost
end

function ENT:OnRemove()
    if IsValid(self.ClientGhost) then
        self.ClientGhost:Remove()
        self.ClientGhost = nil
    end
end

function ENT:Draw()
    local padStyle = self:GetPadStyle()
    if padStyle == 0 or HoldingEditTool() then
        if padStyle == 1 then
            render.SetBlend(0.35)
            self:DrawModel()
            render.SetBlend(1)
        else
            self:DrawModel()
        end
    end
end

function ENT:DrawTranslucent()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local distSqr = ply:GetPos():DistToSqr(self:GetPos())
    if distSqr > (1600 * 1600) then return end

    local ready = self:GetIsReady()
    local paid  = self:IsPaidActive()
    local up = self:GetUp()
    local basePos = self:GetPos()
    local hoverZ = 20 + math.sin(CurTime() * 2.6 + self:EntIndex()) * 3.5
    local itemPos = basePos + up * hoverZ

    local glowCol
    if not ready then
        glowCol = Color(255, 145, 50, 140)
    elseif paid then
        glowCol = Color(255, 215, 70, 200)
    else
        glowCol = Color(70, 235, 130, 190)
    end
    render.SetMaterial(matGlow)
    render.DrawSprite(basePos + up * 5, ready and 44 or 28, ready and 44 or 28, glowCol)

    local ghost = self:EnsurePreviewModel()
    if IsValid(ghost) then
        local spinAng = self:GetAngles()
        spinAng:RotateAroundAxis(up, (CurTime() * 48 + self:EntIndex() * 37) % 360)
        ghost:SetPos(itemPos)
        ghost:SetAngles(spinAng)
        ghost:SetupBones()

        if ready then
            render.SetColorModulation(1, 1, 1)
            render.SetBlend(1)
            ghost:DrawModel()
        else
            render.MaterialOverride(matWire)
            render.SetColorModulation(0.35, 0.78, 1.0)
            render.SetBlend(0.45)
            ghost:DrawModel()
            render.SetBlend(1)
            render.SetColorModulation(1, 1, 1)
            render.MaterialOverride(nil)
        end
    end
end

hook.Add("HUDPaint", "ZD_WeaponSpawnersHUD2D", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    local sw, sh = ScrW(), ScrH()
    local cx, cy = sw * 0.5, sh * 0.5
    local plyPos = ply:GetPos()
    local cash = ZD.GetPlayerCash(ply)
    local canManage = ZD.CanManage(ply)

    local candidates = {}
    local bestFocused, bestCenterDistSqr = nil, (185 * 185)

    for _, ent in ipairs(ents.FindByClass("ent_zd_weapon_spawner")) do
        if IsValid(ent) then
            local d2 = plyPos:DistToSqr(ent:GetPos())
            if d2 <= (360 * 360) then
                local scr = (ent:GetPos() + ent:GetUp() * 36):ToScreen()
                if scr.visible and scr.x > 20 and scr.x < sw - 20 and scr.y > 20 and scr.y < sh - 20 then
                    local cd2 = (scr.x - cx) ^ 2 + (scr.y - cy) ^ 2
                    candidates[#candidates + 1] = { ent = ent, scr = scr }
                    if cd2 < bestCenterDistSqr then
                        bestCenterDistSqr = cd2
                        bestFocused = ent
                    end
                end
            end
        end
    end

    for _, item in ipairs(candidates) do
        local ent, scr = item.ent, item.scr
        local ready = ent:GetIsReady()
        local paid  = ent:IsPaidActive()
        local price = ent:GetEffectivePrice()
        local cdSec = math.Round(ent:GetRespawnDelay())
        local baseTitle = ent:GetWeaponTitle() ~= "" and ent:GetWeaponTitle() or ent:GetWeaponClass()
        local catLbl = ent:GetCategoryLabelSafe()
        local title = paid and string.format("[%s] %s  —  $%d  (КД %dс)", catLbl, baseTitle, price, cdSec) or ("[" .. catLbl .. "] " .. baseTitle)

        local accent
        if not ready then
            accent = Color(255, 165, 70)
        elseif paid then
            accent = (cash >= price) and Color(255, 215, 75) or Color(255, 95, 85)
        else
            accent = Color(86, 228, 132)
        end

        if ent == bestFocused then
            surface.SetFont("ZD_UI_Body")
            local tw = surface.GetTextSize(title)
            local h = canManage and 68 or 52
            local w = math.max(255, tw + 36)
            local x, y = math.floor(scr.x - w * 0.5), math.floor(scr.y - h * 0.5)

            surface.SetDrawColor(12, 16, 22, 232)
            surface.DrawRect(x, y, w, h)
            surface.SetDrawColor(accent)
            surface.DrawOutlinedRect(x, y, w, h, 2)
            draw.SimpleText(title, "ZD_UI_Body", scr.x, y + 15, Color(242, 248, 252), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if ready then
                local hint
                if paid then
                    hint = (cash >= price)
                        and string.format("[E] Купить за $%d  (У вас: $%d)", price, cash)
                        or string.format("Не хватает денег: нужно $%d (у вас $%d)", price, cash)
                else
                    hint = ent:GetTouchPickup() and "Подойдите чтобы взять" or "[E] Взять оружие / патроны"
                end
                draw.SimpleText(hint, "ZD_UI_Small", scr.x, y + 36, accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            else
                local rem = math.max(0, ent:GetNextRespawnTime() - CurTime())
                local total = math.max(1, ent:GetRespawnDelay())
                local frac = 1 - math.Clamp(rem / total, 0, 1)
                surface.SetDrawColor(35, 42, 52, 235)
                surface.DrawRect(x + 10, y + 28, w - 20, 14)
                surface.SetDrawColor(255, 165, 70, 240)
                surface.DrawRect(x + 10, y + 28, math.floor((w - 20) * frac), 14)
                draw.SimpleText(string.format("КД перезарядки: %.1fс", rem), "ZD_UI_Small", scr.x, y + 35, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end

            if canManage then
                draw.SimpleText("[R] Платность / Цена / КД / Переролл цены", "ZD_UI_Small", scr.x, y + 55, Color(155, 195, 235), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        else
            surface.SetFont("ZD_UI_Small")
            local tag = paid and ("[" .. catLbl .. "] " .. baseTitle .. " $" .. price) or ("[" .. catLbl .. "] " .. baseTitle)
            local label = ready and tag or string.format("%s (КД %.0fс)", tag, math.max(0, ent:GetNextRespawnTime() - CurTime()))
            local tw = surface.GetTextSize(label)
            local w, h = tw + 18, 22
            local x, y = math.floor(scr.x - w * 0.5), math.floor(scr.y - h * 0.5)
            surface.SetDrawColor(12, 16, 22, 195)
            surface.DrawRect(x, y, w, h)
            surface.SetDrawColor(accent.r, accent.g, accent.b, 175)
            surface.DrawOutlinedRect(x, y, w, h, 1)
            draw.SimpleText(label, "ZD_UI_Small", scr.x, y + 11, Color(225, 235, 242), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end)
