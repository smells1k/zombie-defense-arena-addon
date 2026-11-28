ZDF = ZDF or {}
ZDF.Render = ZDF.Render or {}

-- Create 100% opaque, depth-buffered 3D UnlitGeneric materials from our bundled lowercase PNG textures.
-- Unlike VertexLitGeneric studio materials (which turn invisible or brown/black in 3D meshes on GL4ES/GDroid),
-- UnlitGeneric + $vertexcolor=1 + $translucent=0 renders with 100% reliability on BOTH Android GDroid and PC!
local SolidWhiteMat = CreateMaterial("zdf_mat3d_v4_solid", "UnlitGeneric", {
    ["$basetexture"] = "color/white",
    ["$vertexcolor"] = 1,
    ["$translucent"] = 0,
    ["$nocull"]      = 1,
})

local function LoadZDFMat(vmtPath)
    local m = Material(vmtPath)
    if not m or m:IsError() then
        return SolidWhiteMat
    end
    return m
end

ZDF.Render.Mats = {
    BunkerWall    = LoadZDFMat("zdf/bunker_concrete"),
    ArmorPlate    = LoadZDFMat("zdf/armor_plate"),
    DarkSteel     = LoadZDFMat("zdf/dark_steel"),
    RibbedMetal   = LoadZDFMat("zdf/tread_plate"),
    HazardTrim    = LoadZDFMat("zdf/hazard_stripes"),
    Shutter       = LoadZDFMat("zdf/shutter_slats"),
    OliveAmmo     = LoadZDFMat("zdf/olive_ammo"),
    SandbagCanvas = LoadZDFMat("zdf/sandbag_canvas"),
    WoodPlank     = LoadZDFMat("zdf/wood_plank"),
    Concrete      = LoadZDFMat("zdf/bunker_concrete"),
    Hazard        = LoadZDFMat("zdf/hazard_stripes"),
    SolidWhite    = SolidWhiteMat,
    Glow          = Material("sprites/light_glow02_add"),
    Laser         = Material("sprites/bluelaser1"),
}

-- Sample subtle map lighting so fortifications sit naturally in bright & dim rooms without ever turning black
local function GetAmbientMultiplier(worldPos)
    if not render.GetLightColor then return 1.0 end
    local lc = render.GetLightColor(worldPos)
    if not lc then return 1.0 end
    local lum = math.max(lc.x, lc.y, lc.z)
    return math.Clamp(0.68 + lum * 0.42, 0.68, 1.06)
end

local function EmitQuad(p1, p2, p3, p4, n, uMax, vMax, r, g, b)
    mesh.Position(p1) mesh.Normal(n)  mesh.TexCoord(0, 0,    0)    mesh.Color(r, g, b, 255) mesh.AdvanceVertex()
    mesh.Position(p2) mesh.Normal(n)  mesh.TexCoord(0, uMax, 0)    mesh.Color(r, g, b, 255) mesh.AdvanceVertex()
    mesh.Position(p3) mesh.Normal(n)  mesh.TexCoord(0, uMax, vMax) mesh.Color(r, g, b, 255) mesh.AdvanceVertex()
    mesh.Position(p4) mesh.Normal(n)  mesh.TexCoord(0, 0,    vMax) mesh.Color(r, g, b, 255) mesh.AdvanceVertex()

    mesh.Position(p4) mesh.Normal(-n) mesh.TexCoord(0, 0,    vMax) mesh.Color(r, g, b, 255) mesh.AdvanceVertex()
    mesh.Position(p3) mesh.Normal(-n) mesh.TexCoord(0, uMax, vMax) mesh.Color(r, g, b, 255) mesh.AdvanceVertex()
    mesh.Position(p2) mesh.Normal(-n) mesh.TexCoord(0, uMax, 0)    mesh.Color(r, g, b, 255) mesh.AdvanceVertex()
    mesh.Position(p1) mesh.Normal(-n) mesh.TexCoord(0, 0,    0)    mesh.Color(r, g, b, 255) mesh.AdvanceVertex()
end

-- True 6-face directionally-shaded 3D box with world-scale UV tiling (zero stretching, crisp 3D edges!)
function ZDF.Render.DrawPart(basePos, baseAng, localPos, localAng, mins, maxs, mat, col, uvScale)
    local wPos, wAng = LocalToWorld(localPos, localAng or angle_zero, basePos, baseAng)
    local c = col or color_white
    local amb = GetAmbientMultiplier(wPos)
    local tile = uvScale or 48.0

    local dx = math.max(1, maxs.x - mins.x)
    local dy = math.max(1, maxs.y - mins.y)
    local dz = math.max(1, maxs.z - mins.z)

    local fwd = wAng:Forward()
    local rgt = -wAng:Right() -- Source +Y local axis = Left = -Right()
    local up  = wAng:Up()

    -- Compute 8 world-space corners cleanly: P(x, y, z) = wPos + fwd*x + rgt*y + up*z
    local x0, x1 = mins.x, maxs.x
    local y0, y1 = mins.y, maxs.y
    local z0, z1 = mins.z, maxs.z

    local p000 = wPos + fwd * x0 + rgt * y0 + up * z0
    local p100 = wPos + fwd * x1 + rgt * y0 + up * z0
    local p010 = wPos + fwd * x0 + rgt * y1 + up * z0
    local p110 = wPos + fwd * x1 + rgt * y1 + up * z0
    local p001 = wPos + fwd * x0 + rgt * y0 + up * z1
    local p101 = wPos + fwd * x1 + rgt * y0 + up * z1
    local p011 = wPos + fwd * x0 + rgt * y1 + up * z1
    local p111 = wPos + fwd * x1 + rgt * y1 + up * z1

    local function Shade(mult)
        local m = mult * amb
        return math.Clamp(math.floor(c.r * m), 0, 255),
               math.Clamp(math.floor(c.g * m), 0, 255),
               math.Clamp(math.floor(c.b * m), 0, 255)
    end

    render.SetMaterial(mat or ZDF.Render.Mats.DarkSteel)
    mesh.Begin(MATERIAL_QUADS, 12)
        -- Note: Source Engine culls clockwise/counter-clockwise depending on view; compare winding with BuildWedgeMesh:
        -- Top (+Z): normal = up
        local r, g, b = Shade(1.10)
        EmitQuad(p001, p011, p111, p101, up, dy / tile, dx / tile, r, g, b)

        -- Bottom (-Z): normal = -up
        r, g, b = Shade(0.55)
        EmitQuad(p100, p110, p010, p000, -up, dy / tile, dx / tile, r, g, b)

        -- Front (+X): normal = fwd
        r, g, b = Shade(0.98)
        EmitQuad(p101, p111, p110, p100, fwd, dy / tile, dz / tile, r, g, b)

        -- Back (-X): normal = -fwd
        r, g, b = Shade(0.88)
        EmitQuad(p011, p001, p000, p010, -fwd, dy / tile, dz / tile, r, g, b)

        -- Left (+Y): normal = rgt
        r, g, b = Shade(0.76)
        EmitQuad(p011, p010, p110, p111, rgt, dz / tile, dx / tile, r, g, b)

        -- Right (-Y): normal = -rgt
        r, g, b = Shade(0.74)
        EmitQuad(p101, p100, p000, p001, -rgt, dz / tile, dx / tile, r, g, b)
    mesh.End()
end

function ZDF.Render.DrawSolidPart(basePos, baseAng, localPos, localAng, mins, maxs, col)
    ZDF.Render.DrawPart(basePos, baseAng, localPos, localAng, mins, maxs, ZDF.Render.Mats.SolidWhite, col, 64)
end

function ZDF.Render.DrawLED(basePos, baseAng, localPos, col, size)
    local wPos = LocalToWorld(localPos, angle_zero, basePos, baseAng)
    render.SetMaterial(ZDF.Render.Mats.Glow)
    render.DrawSprite(wPos, size or 12, size or 12, col)
end

-- Build a true 3D sloped wedge IMesh with baked directional vertex colors & treadplate UV tiling
function ZDF.Render.BuildWedgeMesh(lengthX, widthY, heightZ, topLipX)
    local hx = lengthX * 0.5
    local hy = widthY * 0.5
    local lip = topLipX or 14
    local slopeStartX = -hx
    local slopeEndX   = hx - lip

    local bFL = Vector(slopeStartX, -hy, 0)
    local bFR = Vector(slopeStartX,  hy, 0)
    local bBL = Vector(hx,          -hy, 0)
    local bBR = Vector(hx,           hy, 0)

    local tML = Vector(slopeEndX,   -hy, heightZ)
    local tMR = Vector(slopeEndX,    hy, heightZ)
    local tBL = Vector(hx,          -hy, heightZ)
    local tBR = Vector(hx,           hy, heightZ)

    local slopeVec = (tML - bFL):GetNormalized()
    local slopeNorm = Vector(-slopeVec.z, 0, slopeVec.x):GetNormalized()

    local tris = {}
    local function MakeCol(shade)
        local v = math.Clamp(math.floor(215 * shade), 0, 255)
        return Color(v, math.Clamp(math.floor(222 * shade), 0, 255), math.Clamp(math.floor(232 * shade), 0, 255), 255)
    end

    local function AddTriBoth(p1, p2, p3, n, u1, v1, u2, v2, u3, v3, c)
        tris[#tris + 1] = { pos = p1, normal = n,  u = u1, v = v1, color = c }
        tris[#tris + 1] = { pos = p2, normal = n,  u = u2, v = v2, color = c }
        tris[#tris + 1] = { pos = p3, normal = n,  u = u3, v = v3, color = c }
        -- Opposite winding as well so neither DirectX nor Android GL4ES can EVER backface-cull the ramp!
        tris[#tris + 1] = { pos = p3, normal = -n, u = u3, v = v3, color = c }
        tris[#tris + 1] = { pos = p2, normal = -n, u = u2, v = v2, color = c }
        tris[#tris + 1] = { pos = p1, normal = -n, u = u1, v = v1, color = c }
    end

    local function AddQuadBothSides(p1, p2, p3, p4, n, uScale, vScale, shade)
        local c = MakeCol(shade)
        AddTriBoth(p1, p2, p3, n, 0, 0, uScale, 0, uScale, vScale, c)
        AddTriBoth(p1, p3, p4, n, 0, 0, uScale, vScale, 0, vScale, c)
    end

    local function AddTri(p1, p2, p3, n, shade)
        local c = MakeCol(shade)
        AddTriBoth(p1, p2, p3, n, 0, 0, 1.2, 0, 1.2, 0.8, c)
    end

    local uW = widthY / 36.0
    local vSlope = (lengthX - lip) / 36.0

    -- Sloped walkable deck (top surface)
    AddQuadBothSides(bFL, bFR, tMR, tML, slopeNorm, uW, vSlope, 0.98)
    -- Top flat docking lip
    AddQuadBothSides(tML, tMR, tBR, tBL, Vector(0, 0, 1), uW, lip / 36.0, 1.06)
    -- Back vertical face (+X)
    AddQuadBothSides(bBR, bBL, tBL, tBR, Vector(1, 0, 0), uW, heightZ / 36.0, 0.78)
    -- Bottom face (-Z)
    AddQuadBothSides(bBL, bBR, bFR, bFL, Vector(0, 0, -1), uW, lengthX / 36.0, 0.55)
    -- Left side (-Y)
    AddTri(bFL, tML, Vector(slopeEndX, -hy, 0), Vector(0, -1, 0), 0.72)
    AddQuadBothSides(Vector(slopeEndX, -hy, 0), tML, tBL, bBL, Vector(0, -1, 0), lip / 36.0, heightZ / 36.0, 0.72)
    -- Right side (+Y)
    AddTri(bFR, Vector(slopeEndX, hy, 0), tMR, Vector(0, 1, 0), 0.72)
    AddQuadBothSides(bBR, tBR, tMR, Vector(slopeEndX, hy, 0), Vector(0, 1, 0), lip / 36.0, heightZ / 36.0, 0.72)

    local m = Mesh()
    m:BuildFromTriangles(tris)
    return m
end

-- Renders the detailed 58-unit wide armored door leaf (with physical 24x18 firing window cutout + animated mini-hatch + handle + hinges!)
function ZDF.Render.DrawArmoredDoorLeaf(hingeWorldPos, leafWorldAng, hatchFrac, isLocked)
    local M = ZDF.Render.Mats

    -- 1. Bottom heavy armor panel (Z = 1 .. 53, Y = 0 .. 58)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 29, 27), angle_zero,
        Vector(-2.6, -29, -26), Vector(2.6, 29, 26), M.ArmorPlate, Color(215, 222, 232), 44)

    -- 2. Top header armor panel (Z = 71 .. 94, Y = 0 .. 58)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 29, 82.5), angle_zero,
        Vector(-2.6, -29, -11.5), Vector(2.6, 29, 11.5), M.ArmorPlate, Color(215, 222, 232), 44)

    -- 3. Left & Right panels flanking the 24x18 peephole/firing port (Y = 0..17 and Y = 41..58, Z = 53..71)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 8.5, 62), angle_zero,
        Vector(-2.6, -8.5, -9), Vector(2.6, 8.5, 9), M.ArmorPlate, Color(208, 216, 226), 44)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 49.5, 62), angle_zero,
        Vector(-2.6, -8.5, -9), Vector(2.6, 8.5, 9), M.ArmorPlate, Color(208, 216, 226), 44)

    -- 4. Heavy dark-steel bottom kickplate & horizontal reinforcement rib
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 29, 5.5), angle_zero,
        Vector(-3.0, -28.5, -4), Vector(3.0, 28.5, 4), M.HazardTrim, Color(240, 240, 240), 28)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 29, 28), angle_zero,
        Vector(-3.1, -27, -2.5), Vector(3.1, 27, 2.5), M.DarkSteel, Color(195, 205, 215), 36)

    -- Peephole armored bezel frame around Y = 17..41, Z = 53..71
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 29, 71.8), angle_zero,
        Vector(-3.4, -13.8, -1.3), Vector(3.4, 13.8, 1.3), M.DarkSteel, Color(190, 200, 212), 28)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 29, 52.2), angle_zero,
        Vector(-3.4, -13.8, -1.3), Vector(3.4, 13.8, 1.3), M.DarkSteel, Color(190, 200, 212), 28)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 16.2, 62), angle_zero,
        Vector(-3.4, -1.3, -9.8), Vector(3.4, 1.3, 9.8), M.DarkSteel, Color(190, 200, 212), 28)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 41.8, 62), angle_zero,
        Vector(-3.4, -1.3, -9.8), Vector(3.4, 1.3, 9.8), M.DarkSteel, Color(190, 200, 212), 28)

    -- 5. Animated Mini-Window Sliding Ballistic Shutter (slides smoothly from Y=29 sideward to Y=5!)
    local slideY = Lerp(hatchFrac, 29.0, 5.2)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, slideY, 62), angle_zero,
        Vector(-1.7, -12.4, -9.2), Vector(1.7, 12.4, 9.2), M.Shutter, Color(245, 205, 95), 24)
    ZDF.Render.DrawSolidPart(hingeWorldPos, leafWorldAng, Vector(2.5, slideY + 6, 62), angle_zero,
        Vector(-0.9, -1.3, -3.8), Vector(0.9, 1.3, 3.8), Color(245, 195, 55))
    ZDF.Render.DrawSolidPart(hingeWorldPos, leafWorldAng, Vector(-2.5, slideY + 6, 62), angle_zero,
        Vector(-0.9, -1.3, -3.8), Vector(0.9, 1.3, 3.8), Color(245, 195, 55))

    -- 6. Heavy Door Lever Handles (both sides at Y = 50, Z = 43)
    local handleCol = isLocked and Color(235, 75, 75) or Color(230, 238, 245)
    ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 50, 43), angle_zero,
        Vector(-3.8, -2.6, -4.6), Vector(3.8, 2.6, 4.6), M.DarkSteel, Color(185, 195, 205), 24)
    ZDF.Render.DrawSolidPart(hingeWorldPos, leafWorldAng, Vector(4.4, 47.5, 43), angle_zero,
        Vector(-0.8, -4.6, -1.0), Vector(0.8, 4.6, 1.0), handleCol)
    ZDF.Render.DrawSolidPart(hingeWorldPos, leafWorldAng, Vector(-4.4, 47.5, 43), angle_zero,
        Vector(-0.8, -4.6, -1.0), Vector(0.8, 4.6, 1.0), handleCol)

    -- 7. Heavy Cylindrical Hinges along Y = 0
    for _, hz in ipairs({ 16, 48, 80 }) do
        ZDF.Render.DrawPart(hingeWorldPos, leafWorldAng, Vector(0, 0.5, hz), angle_zero,
            Vector(-3.5, -2.2, -4.2), Vector(3.5, 2.2, 4.2), M.DarkSteel, Color(165, 175, 188), 20)
    end
end

-- Crisp 2D Screen-Space Interaction Prompt (replaces cam.Start3D2D so GL4ES on Android NEVER shears rectangles!)
local function DrawScreenCard(worldPos, titleText, subText, accentCol)
    local scr = worldPos:ToScreen()
    if not scr.visible then return end

    surface.SetFont("ZDF_UI_Bold")
    local tw = surface.GetTextSize(titleText or "")
    local sw2 = subText and surface.GetTextSize(subText) or 0
    local boxW = math.max(200, math.max(tw, sw2) + 28)
    local boxH = subText and 46 or 28
    local x = math.floor(scr.x - boxW * 0.5)
    local y = math.floor(scr.y - boxH * 0.5)

    surface.SetDrawColor(12, 16, 22, 228)
    surface.DrawRect(x, y, boxW, boxH)
    surface.SetDrawColor(accentCol or Color(92, 228, 138))
    surface.DrawOutlinedRect(x, y, boxW, boxH, 2)

    if subText then
        draw.SimpleText(titleText, "ZDF_UI_Bold", scr.x, y + 14, accentCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText(subText, "ZDF_UI_Bold", scr.x, y + 32, Color(220, 232, 240), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    else
        draw.SimpleText(titleText, "ZDF_UI_Bold", scr.x, y + 14, accentCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
end

ZDF.Render.DrawScreenCard = DrawScreenCard

-- Unified, zero-shear 2D HUD prompts for all Fortifications, Turrets & Terminals (100% GL4ES/GDroid clean!)
hook.Add("HUDPaint", "ZDF_FortificationPrompts2D", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    if ZDF.TurretControl and IsValid(ZDF.TurretControl.GetActiveTurret(ply)) then return end

    local tr = ply:GetEyeTrace()
    local ent = tr.Entity
    local planeLocal = nil

    -- If eye ray passed through an open peephole or open shooting window, find the fortification via ray-plane check!
    if not (IsValid(ent) and ent.IsZDFortification) then
        local bestT = 135
        for _, cand in ipairs(ents.FindInSphere(ply:EyePos(), 145)) do
            if IsValid(cand) then
                local c = cand:GetClass()
                if c == "ent_zdf_bunker_door" or c == "ent_zdf_doorway_module" or c == "ent_zdf_window_wall"
                    or c == "ent_zdf_chainlink_wall" or c == "ent_zdf_wooden_barricade" then
                    local maxY = (c == "ent_zdf_doorway_module") and 84 or 58
                    local lh, t = ZDF.GetAimPlaneLocalHit(ply, cand, 135)
                    if lh and t < bestT and math.abs(lh.y) <= maxY and lh.z >= -4 and lh.z <= 106 then
                        bestT = t
                        ent = cand
                        planeLocal = lh
                    end
                end
            end
        end
    end

    if not IsValid(ent) then return end

    local distSqr = ply:GetPos():DistToSqr(ent:GetPos())
    if distSqr > (250 * 250) then return end

    local cls = ent:GetClass()
    if cls == "ent_zdf_bunker_door" or cls == "ent_zdf_doorway_module" then
        local lpos = planeLocal or ZDF.GetAimPlaneLocalHit(ply, ent, 220) or ent:WorldToLocal(tr.HitPos)
        local isOpen = ent:GetDoorOpen()
        local locked = ent:GetDoorLocked()

        -- Right-jamb Lock Control Box (Y = 23..40, Z = 32..62)
        if lpos.y >= 23 and lpos.y <= 40 and lpos.z >= 32 and lpos.z <= 62 then
            DrawScreenCard(ent:LocalToWorld(Vector(0, 32, 52)),
                locked and "[E] СНЯТЬ ЗАСОВ ДВЕРИ" or "[E] ЗАПЕРЕТЬ ДВЕРЬ НА ЗАСОВ",
                nil, locked and Color(255, 85, 85) or Color(92, 232, 138))
        -- Eye-level Peephole / Firing Hatch inside closed door (Y = -20..20, Z = 48..76)
        elseif not isOpen and lpos.y >= -20 and lpos.y <= 20 and lpos.z >= 48 and lpos.z <= 76 then
            local hOpen = ent:GetHatchOpen()
            DrawScreenCard(ent:LocalToWorld(Vector(0, 0, 66)),
                hOpen and "[E] ЗАКРЫТЬ БОЙНИЦУ В ДВЕРИ" or "[E] ОТКРЫТЬ БОЙНИЦУ (СТРЕЛЬБА СКВОЗЬ ДВЕРЬ)",
                nil, Color(250, 205, 75))
        else
            local txt = locked and "ДВЕРЬ ЗАПЕРТА НА ЗАСОВ!" or (isOpen and "[E] ЗАКРЫТЬ БРОНЕДВЕРЬ" or "[E] ОТКРЫТЬ БРОНЕДВЕРЬ")
            local sub = (not isOpen) and "Наведите на жёлтое окошко в центре, чтобы открыть только бойницу" or nil
            DrawScreenCard(ent:LocalToWorld(Vector(0, 0, 48)), txt, sub,
                locked and Color(255, 90, 90) or Color(92, 232, 138))
        end
    elseif cls == "ent_zdf_window_wall" then
        local open = ent:GetWindowOpen()
        local hpPct = math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100)
        DrawScreenCard(ent:LocalToWorld(Vector(0, 0, 64)),
            open and "[E] ЗАКРЫТЬ БРОНЕСТАВНЮ  •  [Ctrl+R] МЕНЮ И РЕМОНТ" or "[E] ОТКРЫТЬ ОКНО  •  [Ctrl+R] МЕНЮ И РЕМОНТ",
            string.format("Прочность: %d%%  •  [Ctrl+R] перед постройкой открывает качественный ремонт!", hpPct),
            open and Color(92, 232, 138) or Color(250, 200, 75))
    elseif ent.IsZDFTurret then
        local ammo   = ent:GetAmmoCount()
        local maxA   = math.max(1, ent:GetMaxAmmoCount())
        local now    = CurTime()
        local relEnd = ent:GetReloadEndTime()
        local heat   = ent.GetBarrelHeat and math.Round(ent:GetBarrelHeat()) or 0
        local over   = ent.GetOverheated and ent:GetOverheated() or false
        local broken = ent.GetIsBroken and ent:GetIsBroken() or false
        local hpPct  = (ent.GetStructHP and ent.GetMaxStructHP) and math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100) or 100
        local active = ent:GetTurretActive()

        if broken then
            DrawScreenCard(ent:GetPos() + Vector(0, 0, 52),
                "⚠ ТУРЕЛЬ СЛОМАНА (0% HP)! НАЖМИТЕ [Ctrl+R] -> КАЧЕСТВЕННЫЙ РЕМОНТ",
                "Турель заклинило — почините её через контекстное меню [Ctrl+R]",
                Color(255, 75, 65))
        elseif over then
            DrawScreenCard(ent:GetPos() + Vector(0, 0, 52),
                string.format("⚠ ПЕРЕГРЕВ СТВОЛА (%d%%)! НАЖМИТЕ [Ctrl+R] ДЛЯ ОХЛАЖДЕНИЯ / МЕНЮ", heat),
                string.format("Прочность: %d%%  •  Патроны: %d/%d", hpPct, ammo, maxA),
                Color(255, 145, 55))
        elseif relEnd > now then
            DrawScreenCard(ent:GetPos() + Vector(0, 0, 52),
                string.format("ПЕРЕЗАРЯДКА ЛЕНТЫ: %.1f СЕК...", math.max(0, relEnd - now)),
                "Турель заряжается вручную — ожидайте окончания",
                Color(255, 200, 70))
        elseif ammo <= 0 then
            DrawScreenCard(ent:GetPos() + Vector(0, 0, 52),
                "⚠ ПУСТО [0 ПАТР.] — НАЖМИТЕ [Ctrl+R] ДЛЯ МЕНЮ ЗАРЯДКИ / ВЫКЛЮЧЕНИЯ",
                string.format("Прочность: %d%%  •  Присесть+[E]: Вкл/Выкл (НЕ тратит короб!)", hpPct),
                Color(255, 95, 75))
        else
            local stateTxt = active and "АВТО: ВКЛ" or "АВТО: ВЫКЛ"
            DrawScreenCard(ent:GetPos() + Vector(0, 0, 52),
                "[Ctrl+R] МЕНЮ ТУРЕЛИ (ВКЛ-ВЫКЛ / ЗАРЯДКА / РЕМОНТ)  •  [E] КАМЕРА",
                string.format("%s  |  ПАТР: %d/%d  |  НАГРЕВ: %d%%  |  HP: %d%%", stateTxt, ammo, maxA, heat, hpPct),
                active and Color(95, 235, 165) or Color(245, 185, 75))
        end
    elseif cls == "ent_zdf_turret_terminal" then
        local turCount = 0
        for _, e in ipairs(ents.GetAll()) do
            if IsValid(e) and e.IsZDFTurret then turCount = turCount + 1 end
        end
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 54),
            "[E] КАМЕРЫ ТУРЕЛЕЙ  •  [Ctrl+R] МЕНЮ И РЕМОНТ",
            string.format("Активных турелей в сети: %d  •  [Фонарик] меняет турель", turCount),
            turCount > 0 and Color(90, 225, 255) or Color(255, 100, 100))
    elseif cls == "ent_zdf_supply_pc" then
        local cash = ZDF.Economy and ZDF.Economy.GetCash(ply) or 0
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 56),
            "[E] МАГАЗИН ПРИПАСОВ  •  [Ctrl+R] МЕНЮ ПОСТРОЙКИ",
            string.format("Ваш счёт: $%d  •  Медицина, броня, ленты турелей, сварка и покупка построек", cash),
            Color(85, 240, 145))
    elseif cls == "ent_zdf_floodlight" then
        local on = (ent:GetLightActive() and (not ZDF.Siege or ZDF.Siege.Powered(ent)))
        local hpPct = math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100)
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 56),
            (on and "[E] ВЫКЛЮЧИТЬ СВЕТ" or "[E] ВКЛЮЧИТЬ СВЕТ") .. "  •  [Ctrl+R] МЕНЮ / НАКЛОН / РЕМОНТ",
            string.format("Прочность: %d%%", hpPct),
            on and Color(255, 230, 95) or Color(170, 195, 220))
    elseif cls == "ent_zdf_medical_station" then
        local uses = ent:GetChargesLeft()
        local mx   = ent:GetMaxCharges()
        local tier = ent:GetNWInt("ZDF_UpgradeTier", 0)
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 56),
            uses > 0 and string.format("[E] ЛЕЧЕНИЕ +35 HP (%d / %d)  •  [Ctrl+R] МЕНЮ / АПГРЕЙД", uses, mx) or "МЕДПУНКТ ПЕРЕЗАРЯЖАЕТСЯ — НАЖМИТЕ [Ctrl+R] ДЛЯ ПОПОЛНЕНИЯ",
            string.format("Уровень Mk.%d  •  Прочность: %d%%  •  Авто-генерация зарядов", tier + 1, math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100)),
            uses > 0 and Color(85, 240, 145) or Color(255, 120, 85))
    elseif cls == "ent_zdf_armor_station" then
        local uses = ent:GetChargesLeft()
        local mx   = ent:GetMaxCharges()
        local tier = ent:GetNWInt("ZDF_UpgradeTier", 0)
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 56),
            uses > 0 and string.format("[E] ЗАРЯДИТЬ БРОНЮ +35 (%d / %d)  •  [Ctrl+R] МЕНЮ / АПГРЕЙД", uses, mx) or "БАТАРЕЯ РАЗРЯЖЕНА — НАЖМИТЕ [Ctrl+R] ДЛЯ ЗАРЯДКИ",
            string.format("Уровень Mk.%d  •  Прочность: %d%%", tier + 1, math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100)),
            uses > 0 and Color(85, 200, 255) or Color(255, 130, 85))
    elseif cls == "ent_zdf_incendiary_mine" then
        local on = ent:GetTrapActive()
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 18),
            string.format("[Ctrl+R] МЕНЮ ОГНЕННОЙ ЛОВУШКИ  •  НАПАЛМ: %d / %d", ent:GetChargesLeft(), ent:GetMaxCharges()),
            (on and "Активна (поджигает зомби!)" or "Отключена") .. string.format("  •  HP: %d%%", math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100)),
            on and Color(255, 145, 55) or Color(210, 175, 120))
    elseif cls == "ent_zdf_radar_beacon" then
        local on = (ent:GetRadarActive() and (not ZDF.Siege or ZDF.Siege.Powered(ent)))
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 54),
            (on and "[E] ВЫКЛ. РАДАР" or "[E] ВКЛ. РАДАР") .. "  •  [Ctrl+R] МЕНЮ И АПГРЕЙД",
            string.format("Сканирует угрозы 1600м + ускоряет наведение турелей  •  HP: %d%%", math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100)),
            on and Color(95, 245, 200) or Color(175, 195, 210))
    elseif cls == "ent_zdf_electric_trap" then
        local on = ent:GetTrapActive()
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 18),
            string.format("[Ctrl+R] МЕНЮ ЭЛЕКТРОЛОВУШКИ  •  ЗАРЯДЫ: %d / %d", ent:GetChargesLeft(), ent:GetMaxCharges()),
            (on and "Питание ВКЛ (бьёт зомби током)" or "Питание ВЫКЛ") .. string.format("  •  HP: %d%%", math.Round(ent:GetStructHP() / math.max(1, ent:GetMaxStructHP()) * 100)),
            on and Color(95, 210, 255) or Color(245, 180, 75))
    elseif cls == "ent_zdf_ammo_crate" then
        local uses = ent:GetChargesLeft()
        DrawScreenCard(ent:GetPos() + Vector(0, 0, 28),
            uses > 0 and string.format("[E] ВЗЯТЬ ПАТРОНЫ (%d / %d)  •  [Ctrl+R] МЕНЮ ЯЩИКА", uses, ent:GetMaxCharges()) or "ЯЩИК ПУСТ — НАЖМИТЕ [Ctrl+R] ЧТОБЫ ПОПОЛНИТЬ ЗА $85",
            "Выдаёт патроны к текущему оружию + немного брони",
            uses > 0 and Color(165, 235, 95) or Color(255, 100, 85))
    elseif ent.GetStructHP and ent.GetMaxStructHP then
        local cur, mx = ent:GetStructHP(), math.max(1, ent:GetMaxStructHP())
        local pct = math.Round(cur / mx * 100)
        local tier = ent:GetNWInt("ZDF_UpgradeTier", 0)
        DrawScreenCard(ent:WorldSpaceCenter(),
            string.format("%s [Mk.%d] — HP: %d%% (%d/%d)", ent.PrintName or "Укрепление", tier + 1, pct, math.Round(cur), math.Round(mx)),
            "[Ctrl+R] Меню постройки: качественный ремонт, апгрейд брони Mk.II/III, разборка",
            pct > 65 and Color(115, 225, 155) or (pct > 35 and Color(250, 205, 75) or Color(255, 85, 85)))
    end
end)
