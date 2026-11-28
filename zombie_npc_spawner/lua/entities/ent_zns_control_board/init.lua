AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local CONSOLE_MODELS = {
    "models/props_lab/reciever_cart.mdl",
    "models/props_combine/combine_interface001.mdl",
    "models/props_c17/consolebox01a.mdl",
}

function ENT:SpawnFunction(ply, tr, ClassName)
    if not tr.Hit then return end
    local ent = ents.Create(ClassName)
    if not IsValid(ent) then return end

    ent:SetAngles(Angle(0, (ply:EyeAngles().y + 180) % 360, 0))
    ent:SetPos(tr.HitPos)
    ent:Spawn()
    ent:Activate()

    local mins = ent:OBBMins()
    ent:SetPos(tr.HitPos + Vector(0, 0, math.max(1, -mins.z + 1)))

    undo.Create("ZNSControlBoard")
        undo.AddEntity(ent)
        undo.SetPlayer(ply)
    undo.Finish()
    ply:AddCleanup("sents", ent)

    return ent
end

function ENT:Initialize()
    local chosen = CONSOLE_MODELS[1]
    for _, mdl in ipairs(CONSOLE_MODELS) do
        if util.IsValidModel(mdl) then
            chosen = mdl
            break
        end
    end

    self:SetModel(chosen)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetUseType(SIMPLE_USE)

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:EnableMotion(false)
        phys:Sleep()
    end
end

hook.Add("PhysgunDrop", "ZNS_FreezeControlBoardOnDrop", function(_, ent)
    if IsValid(ent) and ent.IsZNSControlDesk then
        local phys = ent:GetPhysicsObject()
        if IsValid(phys) then
            phys:EnableMotion(false)
            phys:Sleep()
        end
    end
end)

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end
    self:EmitSound("buttons/button9.wav", 66, 105, 0.8)
    net.Start("ZNS_OpenControlBoard")
    net.Send(activator)
end
