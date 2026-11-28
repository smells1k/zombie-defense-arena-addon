AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

function ENT:SpawnFunction(ply, tr, ClassName)
    local ent = ZDF.SpawnFortEntity(ply, tr, ClassName, 180)
    if IsValid(ent) then ent.TrapOwner = ply end
    return ent
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)

    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(1600)
        self:SetStructHP(1600)
    end
    self:SetupRazorCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
    self:NextThink(CurTime())
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Use(activator)
    if IsValid(activator) and activator:IsPlayer() and activator:Crouching() then
        ZDF.TryRepairFort(self, activator, 350)
    end
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end

function ENT:Think()
    self:EnsureZDFCollisions(false)

    local now = CurTime()
    local wMin = self:LocalToWorld(Vector(-20, -50, -2))
    local wMax = self:LocalToWorld(Vector( 20,  50, 34))
    local boxMin = Vector(math.min(wMin.x, wMax.x) - 14, math.min(wMin.y, wMax.y) - 14, math.min(wMin.z, wMax.z))
    local boxMax = Vector(math.max(wMin.x, wMax.x) + 14, math.max(wMin.y, wMax.y) + 14, math.max(wMin.z, wMax.z))

    local slicedAny = false
    for _, ent in ipairs(ents.FindInBox(boxMin, boxMax)) do
        if IsValid(ent) and (ent:IsNPC() or ent:IsNextBot()) and ent:Health() > 0 then
            local cls = string.lower(ent:GetClass() or "")
            if cls ~= "npc_citizen" and cls ~= "npc_alyx" and cls ~= "npc_barney" then
                -- Check accurate local space bounds
                local lp = self:WorldToLocal(ent:GetPos() + Vector(0, 0, 12))
                if math.abs(lp.x) <= 24 and math.abs(lp.y) <= 52 and lp.z >= -8 and lp.z <= 42 then
                    -- Slow down zombie horizontal velocity!
                    local vel = ent:GetVelocity()
                    ent:SetVelocity(Vector(-vel.x * 0.62, -vel.y * 0.62, 0))

                    local dmg = DamageInfo()
                    dmg:SetDamage(14)
                    dmg:SetDamageType(DMG_SLASH)
                    dmg:SetInflictor(self)
                    dmg:SetAttacker(IsValid(self.TrapOwner) and self.TrapOwner or self)
                    ent:TakeDamageInfo(dmg)
                    slicedAny = true
                end
            end
        end
    end

    if slicedAny then
        self:EmitSound("physics/metal/metal_chainlink_impact_hard" .. math.random(1, 3) .. ".wav", 70, math.random(95, 112), 0.8)
        local hp = self:GetStructHP() - 6
        self:SetStructHP(math.max(0, hp))
        if hp <= 0 then
            self:EmitSound("physics/metal/metal_box_break1.wav", 76, 98, 0.9)
            self:Remove()
            return
        end
    end

    self:NextThink(now + 0.35)
    return true
end
