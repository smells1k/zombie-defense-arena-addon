ZDF = ZDF or {}
ZDF.Version = "4.0.0"

-- Module-local weak table for runtime state & PhysCollide handles (never overwritten by gmsave!)
ZDF.Runtime = ZDF.Runtime or setmetatable({}, { __mode = "k" })

function ZDF.GetRT(ent)
    local rt = ZDF.Runtime[ent]
    if not rt then
        rt = {}
        ZDF.Runtime[ent] = rt
    end
    return rt
end

if SERVER then
    util.AddNetworkString("ZDF_CleanNow")
    AddCSLuaFile("zombie_fort/sh_zdf_optimizer.lua")
    AddCSLuaFile("zombie_fort/cl_zdf_render.lua")
    AddCSLuaFile("zombie_fort/sh_zdf_turret_control.lua")
    AddCSLuaFile("zombie_fort/sh_zdf_economy.lua")
    AddCSLuaFile("zombie_fort/sh_zdf_upgrades_and_builder.lua")
    AddCSLuaFile("zombie_fort/sh_zdf_repair_and_menu.lua")
end

include("zombie_fort/sh_zdf_optimizer.lua")
include("zombie_fort/sh_zdf_turret_control.lua")
include("zombie_fort/sh_zdf_economy.lua")
include("zombie_fort/sh_zdf_upgrades_and_builder.lua")
include("zombie_fort/sh_zdf_repair_and_menu.lua")
if CLIENT then
    include("zombie_fort/cl_zdf_render.lua")
end

-- Build 8 local-space corner vertices of a (possibly offset/rotated) box [mins, maxs]
function ZDF.MakeBoxVerts(mins, maxs, localPos, localAng)
    local raw = {
        Vector(mins.x, mins.y, mins.z),
        Vector(mins.x, mins.y, maxs.z),
        Vector(mins.x, maxs.y, mins.z),
        Vector(mins.x, maxs.y, maxs.z),
        Vector(maxs.x, mins.y, mins.z),
        Vector(maxs.x, mins.y, maxs.z),
        Vector(maxs.x, maxs.y, mins.z),
        Vector(maxs.x, maxs.y, maxs.z),
    }
    if localPos or localAng then
        local lp = localPos or vector_origin
        local la = localAng or angle_zero
        for i = 1, 8 do
            raw[i] = LocalToWorld(raw[i], angle_zero, lp, la)
        end
    end
    return raw
end

function ZDF.DestroyColliders(ent)
    local rt = ZDF.Runtime[ent]
    if not rt then return end

    local seen = {}
    local function FreeList(lst)
        if not lst then return end
        for _, item in ipairs(lst) do
            local pc = item and item.pc
            if pc and not seen[pc] then
                seen[pc] = true
                if IsValid(pc) and pc.Destroy then
                    pc:Destroy()
                end
            end
        end
    end

    FreeList(rt.hullColliders)
    FreeList(rt.rayColliders)
    rt.hullColliders = nil
    rt.rayColliders  = nil
    rt.colKey        = nil
end

local function BuildPhysCollideEntries(partList)
    local out = {}
    if not CreatePhysCollideBox then return out end
    for _, p in ipairs(partList) do
        local bMin = p.mins or p[1]
        local bMax = p.maxs or p[2]
        local safeMin = Vector(math.min(bMin.x, bMax.x) - 0.05, math.min(bMin.y, bMax.y) - 0.05, math.min(bMin.z, bMax.z) - 0.05)
        local safeMax = Vector(math.max(bMin.x, bMax.x) + 0.05, math.max(bMin.y, bMax.y) + 0.05, math.max(bMin.z, bMax.z) + 0.05)
        local pc = CreatePhysCollideBox(safeMin, safeMax)
        if IsValid(pc) then
            out[#out + 1] = {
                pc        = pc,
                pos       = p.pos,
                ang       = p.ang,
                transform = (p.pos ~= nil or p.ang ~= nil),
            }
        end
    end
    return out
end

local function ComputeHullSignature(hullParts)
    local pieces = {}
    for i, p in ipairs(hullParts) do
        local a = p.mins or p[1]
        local b = p.maxs or p[2]
        pieces[i] = string.format("%.1f,%.1f,%.1f:%.1f,%.1f,%.1f", a.x, a.y, a.z, b.x, b.y, b.z)
    end
    return table.concat(pieces, "|")
end

-- Official Facepunch Custom Collision Setup:
-- Preserves SIMPLE_USE across physics rebuilds AND avoids recreating server VPhysics when only rayParts change!
function ZDF.ApplyColliders(ent, hullParts, rayParts, stateKey, customServerVerts)
    if not IsValid(ent) or not hullParts or #hullParts == 0 then return end

    local rt = ZDF.GetRT(ent)
    ZDF.DestroyColliders(ent)

    local convexes = {}
    local minX, minY, minZ =  999999,  999999,  999999
    local maxX, maxY, maxZ = -999999, -999999, -999999

    local function ExpandBoundsFromVerts(verts)
        for _, v in ipairs(verts) do
            if v.x < minX then minX = v.x end
            if v.y < minY then minY = v.y end
            if v.z < minZ then minZ = v.z end
            if v.x > maxX then maxX = v.x end
            if v.y > maxY then maxY = v.y end
            if v.z > maxZ then maxZ = v.z end
        end
    end

    for _, p in ipairs(hullParts) do
        local verts = ZDF.MakeBoxVerts(p.mins or p[1], p.maxs or p[2], p.pos, p.ang)
        convexes[#convexes + 1] = verts
        ExpandBoundsFromVerts(verts)
    end

    if rayParts and rayParts ~= hullParts then
        for _, p in ipairs(rayParts) do
            ExpandBoundsFromVerts(ZDF.MakeBoxVerts(p.mins or p[1], p.maxs or p[2], p.pos, p.ang))
        end
    end

    local totalMins = Vector(minX - 2, minY - 2, minZ - 2)
    local totalMaxs = Vector(maxX + 2, maxY + 2, maxZ + 2)

    rt.hullColliders = BuildPhysCollideEntries(hullParts)
    rt.rayColliders  = (rayParts and rayParts ~= hullParts) and BuildPhysCollideEntries(rayParts) or rt.hullColliders
    rt.colKey        = stateKey or 1
    rt.boundsMin     = totalMins
    rt.boundsMax     = totalMaxs

    if SERVER then
        local newHullSig = ComputeHullSignature(hullParts)
        local validPhys  = IsValid(ent:GetPhysicsObject())
        -- Only rebuild server VPhysics if hull shape changed or VPhysics doesn't exist yet!
        if (not validPhys) or (rt.hullSig ~= newHullSig) then
            rt.hullSig = newHullSig
            local held = rt.heldByPhysgun or false
            if customServerVerts then
                ent:PhysicsInitConvex(customServerVerts)
            elseif #convexes == 1 and ent.PhysicsInitConvex then
                ent:PhysicsInitConvex(convexes[1])
            elseif ent.PhysicsInitMultiConvex then
                ent:PhysicsInitMultiConvex(convexes)
            else
                ent:PhysicsInitBox(totalMins, totalMaxs)
            end

            ent:SetMoveType(MOVETYPE_VPHYSICS)
            ent:SetSolid(SOLID_VPHYSICS)

            local phys = ent:GetPhysicsObject()
            if IsValid(phys) then
                phys:SetMass(450)
                phys:EnableMotion(held)
                if held then phys:Wake() else phys:Sleep() end
            end
        end
    end

    ent:SetCollisionBounds(totalMins, totalMaxs)
    ent:EnableCustomCollisions(true)

    -- CRITICAL: Restore SIMPLE_USE AFTER PhysicsInit/SetSolid so [E] NEVER stops working after toggling windows/doors!
    if SERVER and ent.Use then
        ent:SetUseType(SIMPLE_USE)
    end
end

function ZDF.PerformTestCollision(ent, startpos, delta, isbox, extents, mask)
    local rt = ZDF.Runtime[ent]
    if (not rt or not rt.hullColliders or #rt.hullColliders == 0) and ent.EnsureZDFCollisions then
        ent:EnsureZDFCollisions(true)
        rt = ZDF.Runtime[ent]
    end
    if not rt then return nil end

    -- Special case: Razor Wire Trap lets players & bullets pass while blocking/slicing NPCs?
    -- Actually razor trap uses touch/think for slicing, so let's handle optional custom pass-through:
    if ent.ZDFPassThroughPlayerHull and isbox and extents and extents.z >= 16 then
        -- Still let Physgun / rays hit (`not isbox`), while hulls pass into the razor coils!
        return nil
    end

    local list = isbox and rt.hullColliders or (rt.rayColliders or rt.hullColliders)
    if not list or #list == 0 then return nil end

    local rayMin, rayMax
    if isbox and extents then
        rayMin = Vector(-extents.x, -extents.y, 0)
        rayMax = Vector( extents.x,  extents.y, extents.z * 2)
    else
        rayMin = vector_origin
        rayMax = vector_origin
    end

    local endpos = startpos + delta
    local basePos = ent:GetPos()
    local baseAng = ent:GetAngles()

    local bestFrac = 1.0001
    local bestHit, bestNorm = nil, nil

    for i = 1, #list do
        local item = list[i]
        local pc = item.pc
        if IsValid(pc) then
            local wPos, wAng = basePos, baseAng
            if item.transform then
                wPos, wAng = LocalToWorld(item.pos or vector_origin, item.ang or angle_zero, basePos, baseAng)
            end
            local hit, norm, frac = pc:TraceBox(wPos, wAng, startpos, endpos, rayMin, rayMax)
            if hit and frac and frac < bestFrac then
                bestFrac = frac
                bestHit  = hit
                bestNorm = norm
            end
        end
    end

    if not bestHit then return nil end
    return {
        HitPos   = bestHit,
        Normal   = bestNorm,
        Fraction = bestFrac,
    }
end

function ZDF.GetAimPlaneLocalHit(ply, ent, maxDist)
    if not IsValid(ply) or not IsValid(ent) then return nil, nil end
    local eyePos = ply:EyePos()
    local aimVec = ply:GetAimVector()
    local lEye = ent:WorldToLocal(eyePos)
    local lTip = ent:WorldToLocal(eyePos + aimVec * 100)
    local lDir = (lTip - lEye):GetNormalized()

    if math.abs(lDir.x) < 0.001 then return nil, nil end
    local t = -lEye.x / lDir.x
    if t <= 0 or t > (maxDist or 135) then return nil, nil end

    return lEye + lDir * t, t
end

-- Shared helper to damage or crowbar-repair any destructible fortification
function ZDF.HandleStructDamage(ent, dmg)
    if not IsValid(ent) or not ent.GetStructHP then return end
    local att = dmg:GetAttacker()

    -- Hitting a damaged fortification or turret with a Crowbar / Stunstick repairs +220 HP + welding sparks!
    if IsValid(att) and att:IsPlayer() then
        local wep = att:GetActiveWeapon()
        local wcls = IsValid(wep) and wep:GetClass() or ""
        if wcls == "weapon_crowbar" or wcls == "weapon_stunstick" then
            local cur, mx = ent:GetStructHP(), ent:GetMaxStructHP()
            local heat = (ent.IsZDFTurret and ent.GetBarrelHeat) and ent:GetBarrelHeat() or 0
            if cur < mx or heat > 0 or (ent.GetIsBroken and ent:GetIsBroken()) then
                ent:SetStructHP(math.min(mx, cur + 220))
                if ent.IsZDFTurret then
                    if ent.SetBarrelHeat then ent:SetBarrelHeat(math.max(0, heat - 30)) end
                    if ent:GetBarrelHeat() <= 0 and ent.SetOverheated then ent:SetOverheated(false) end
                    if ent:GetStructHP() > 40 and ent.SetIsBroken then ent:SetIsBroken(false) end
                end
                local ef = EffectData()
                ef:SetOrigin(dmg:GetDamagePosition() ~= vector_origin and dmg:GetDamagePosition() or ent:WorldSpaceCenter())
                ef:SetNormal(Vector(0, 0, 1))
                ef:SetMagnitude(1.2)
                ef:SetScale(1.0)
                ef:SetRadius(2.0)
                util.Effect("MetalSpark", ef, true, true)
                ent:EmitSound("physics/metal/metal_box_impact_soft" .. math.random(1, 3) .. ".wav", 70, 118, 0.85)
            end
            return
        end
    end

    if IsValid(att) and (att:IsNPC() or att:IsNextBot()) then
        local hp = ent:GetStructHP() - dmg:GetDamage()
        ent:SetStructHP(math.max(0, hp))
        ent:EmitSound("physics/metal/metal_solid_impact_hard" .. math.random(1, 4) .. ".wav", 72, math.random(92, 108), 0.85)
        if hp <= 0 then
            if ent.IsZDFTurret and ent.SetIsBroken then
                -- Turrets break/jam instead of vanishing so the player can repair them!
                if not ent:GetIsBroken() then
                    ent:SetIsBroken(true)
                    ent:SetHasTarget(false)
                    ent:EmitSound("ambient/energy/zap7.wav", 78, 95, 1.0)
                end
            else
                ent:EmitSound("physics/metal/metal_box_break1.wav", 80, 90, 1.0)
                ent:Remove()
            end
        end
    end
end

function ZDF.TryRepairFort(ent, ply, amount)
    if not IsValid(ent) or not ent.GetStructHP then return false end
    local cur, mx = ent:GetStructHP(), ent:GetMaxStructHP()
    if cur >= mx then return false end
    local newHP = math.min(mx, cur + (amount or 350))
    ent:SetStructHP(newHP)
    ent:EmitSound("physics/metal/metal_box_impact_soft2.wav", 70, 115, 0.9)
    if IsValid(ply) and ply.ChatPrint then
        ply:ChatPrint(string.format("[Ремонт] Починено: %d / %d HP (%d%%)", math.Round(newHP), math.Round(mx), math.Round(newHP / mx * 100)))
    end
    return true
end

function ZDF.SpawnFortEntity(ply, tr, className, yawOffset)
    if not tr.Hit then return nil end
    local ent = ents.Create(className)
    if not IsValid(ent) then return nil end

    local ang = Angle(0, (ply:EyeAngles().y + (yawOffset or 0)) % 360, 0)
    ent:SetPos(tr.HitPos + tr.HitNormal * 1.5)
    ent:SetAngles(ang)
    if ent.SetTurretOwner then
        ent:SetTurretOwner(ply)
    end
    ent:Spawn()
    ent:Activate()

    local phys = ent:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(false)
        phys:Sleep()
    end

    if undo then
        undo.Create("ZDFortification")
            undo.AddEntity(ent)
            undo.SetPlayer(ply)
            undo.SetCustomUndoText("Убрано укрепление: " .. (ent.PrintName or className))
        undo.Finish()
    end
    if IsValid(ply) and ply.AddCleanup then
        ply:AddCleanup("sents", ent)
    end

    return ent
end

if SERVER then
    hook.Add("PhysgunPickup", "ZDF_AllowPhysgunPickup", function(ply, ent)
        if IsValid(ent) and ent.IsZDFortification then
            local rt = ZDF.GetRT(ent)
            rt.heldByPhysgun = true
            local phys = ent:GetPhysicsObject()
            if IsValid(phys) then
                phys:EnableMotion(true)
                phys:Wake()
            end
            return true
        end
    end)

    hook.Add("PhysgunDrop", "ZDF_AutoFreezeOnDrop", function(ply, ent)
        if IsValid(ent) and ent.IsZDFortification then
            local rt = ZDF.GetRT(ent)
            rt.heldByPhysgun = false
            local phys = ent:GetPhysicsObject()
            if IsValid(phys) then
                phys:EnableMotion(false)
                phys:Sleep()
            end
        end
    end)

    hook.Add("GravGunPunt", "ZDF_NoGravGunPunt", function(ply, ent)
        if IsValid(ent) and ent.IsZDFortification then
            return false
        end
    end)

    -- Universal reliable [E] (IN_USE) handler for Windows, Doors, Supply PC & Fortification Repair!
    -- Works 100% whether a window/peephole is OPEN or CLOSED, and whether player is STANDING or CROUCHED!
    hook.Add("KeyPress", "ZDF_ReliableFortUse", function(ply, key)
        if key ~= IN_USE then return end
        if not IsValid(ply) or not ply:Alive() or ply:GetNWBool("ZDF_Downed") then return end
        if ZDF.TurretControl and IsValid(ZDF.TurretControl.GetActiveTurret(ply)) then return end

        local now = CurTime()
        local eyePos = ply:EyePos()
        local aimVec = ply:GetAimVector()

        -- 1. First check direct eye trace (hits solid fortifications, Supply PC, Floodlight, Ammo Crate, closed doors)
        local tr = util.TraceLine({
            start  = eyePos,
            endpos = eyePos + aimVec * 125,
            filter = ply,
            mask   = MASK_SHOT
        })

        local targetEnt = (IsValid(tr.Entity) and tr.Entity.IsZDFortification) and tr.Entity or nil

        -- 2. If ray passed through an OPEN window or OPEN peephole (or missed while crouched),
        -- check ray-plane intersection across ALL nearby ZDF fortifications!
        local bestT = targetEnt and (tr.Fraction * 125) or 128
        for _, ent in ipairs(ents.FindInSphere(eyePos, 140)) do
            if IsValid(ent) and ent.IsZDFortification and ent.Use then
                local cls = ent:GetClass()
                if cls == "ent_zdf_window_wall" then
                    local lhit, t = ZDF.GetAimPlaneLocalHit(ply, ent, 128)
                    if lhit and t < bestT and math.abs(lhit.y) <= 58 and lhit.z >= -4 and lhit.z <= 106 then
                        bestT = t
                        targetEnt = ent
                    end
                elseif cls == "ent_zdf_bunker_door" or cls == "ent_zdf_doorway_module" then
                    local maxY = (cls == "ent_zdf_doorway_module") and 84 or 38
                    local lhit, t = ZDF.GetAimPlaneLocalHit(ply, ent, 128)
                    if lhit and t < bestT and math.abs(lhit.y) <= maxY and lhit.z >= -4 and lhit.z <= 106 then
                        bestT = t
                        targetEnt = ent
                    end
                end
            end
        end

        if IsValid(targetEnt) and targetEnt.Use then
            targetEnt:Use(ply, ply, USE_ON, 1)
        end
    end)
end

-- Save/Load & Duplicator Self-Healing Watchdog (runs on BOTH Server and Client every 0.45s)
timer.Create("ZDF_SaveLoadSelfHeal", 0.45, 0, function()
    local now = CurTime()
    for _, ent in ipairs(ents.GetAll()) do
        if IsValid(ent) and ent.IsZDFortification then
            ent:EnableCustomCollisions(true)
            if ent.EnsureZDFCollisions then
                ent:EnsureZDFCollisions(false)
            end

            if SERVER and ent.IsZDFTurret then
                local rt = ZDF.GetRT(ent)
                if ent.GetReloadEndTime and ent:GetReloadEndTime() > now + 12.0 then
                    ent:SetReloadEndTime(0)
                end
                if ent.GetLastFireTime and ent:GetLastFireTime() > now + 1.0 then
                    ent:SetLastFireTime(0)
                end
                if (rt.nextShotAt or 0) > now + 2.0 then rt.nextShotAt = 0 end
                if (rt.nextScanAt or 0) > now + 2.0 then rt.nextScanAt = 0 end

                if math.abs(now - (rt.lastThinkAt or -999)) > 0.6 then
                    rt.nextShotAt = 0
                    rt.nextScanAt = 0
                    ent:NextThink(now)
                end
            end
        end
    end
end)

if CLIENT then
    language.Add("Undone_ZDFortification", "Укрепление убрано")

    surface.CreateFont("ZDF_3D_Title", {
        font = "Roboto",
        size = 30,
        weight = 800,
        antialias = true,
        extended = true
    })
    surface.CreateFont("ZDF_3D_Sub", {
        font = "Roboto",
        size = 20,
        weight = 600,
        antialias = true,
        extended = true
    })
    surface.CreateFont("ZDF_UI_Bold", {
        font = "Roboto",
        size = 17,
        weight = 700,
        antialias = true,
        extended = true
    })
    surface.CreateFont("ZDF_UI_Small", {
        font = "Roboto",
        size = 14,
        weight = 600,
        antialias = true,
        extended = true
    })
end

if SERVER then
    AddCSLuaFile("zombie_fort/sh_zdf_siege.lua")
    AddCSLuaFile("zombie_fort/cl_zdf_siege.lua")
    AddCSLuaFile("zombie_fort/sh_zdf_revive_anim.lua")
    AddCSLuaFile("zombie_fort/cl_zdf_buymenu.lua")
    AddCSLuaFile("zombie_fort/sh_zdf_buymenu_pricing.lua")
    AddCSLuaFile("zombie_fort/cl_zdf_startpistol.lua")
end
include("zombie_fort/sh_zdf_revive_anim.lua")
include("zombie_fort/sh_zdf_siege.lua")
include("zombie_fort/sh_zdf_buymenu_pricing.lua")
if SERVER then include("zombie_fort/sv_zdf_hotfix_patches.lua") end
if SERVER then include("zombie_fort/sv_zdf_siege.lua")
else include("zombie_fort/cl_zdf_siege.lua") end
if SERVER then include("zombie_fort/sv_zdf_buymenu.lua")
else include("zombie_fort/cl_zdf_buymenu.lua") end
if SERVER then include("zombie_fort/sv_zdf_spawns_and_fly.lua") end
if SERVER then include("zombie_fort/sv_zdf_playermodel.lua") end
if SERVER then include("zombie_fort/sv_zdf_progress.lua") end
if SERVER then include("zombie_fort/sv_zdf_loot.lua") end
if SERVER then include("zombie_fort/sv_zdf_wmodel.lua") end
if SERVER then include("zombie_fort/sv_zdf_startpistol.lua")
else include("zombie_fort/cl_zdf_startpistol.lua") end
