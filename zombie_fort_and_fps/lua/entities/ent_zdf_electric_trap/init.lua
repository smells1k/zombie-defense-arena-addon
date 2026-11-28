AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local nextZap = setmetatable({}, { __mode = "k" })

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 180)
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)
    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(1700)
        self:SetStructHP(1700)
        self:SetMaxCharges(40)
        self:SetChargesLeft(40)
        self:SetTrapActive(true)
    end
    self:SetupTrapCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Use(activator)
    if not IsValid(activator) or not activator:IsPlayer() then return end
    if activator:Crouching() and ZDF.Repair then
        ZDF.Repair.StartQualityRepair(activator, self)
        return
    end
    self:SetTrapActive(not self:GetTrapActive())
    self:EmitSound(self:GetTrapActive() and "buttons/button14.wav" or "buttons/button10.wav", 68, 100, 0.85)
end

function ENT:Think()
    local now = CurTime()
    if (not ZDF.Siege or ZDF.Siege.Powered(self)) and self:GetTrapActive() and self:GetChargesLeft() > 0 and (nextZap[self] or 0) <= now then
        local hitAny = false
        local center = self:GetPos() + Vector(0, 0, 8)
        for _, v in ipairs(ents.FindInSphere(center, 40)) do
            if IsValid(v) and (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                local dmg = DamageInfo()
                dmg:SetDamage(34)
                dmg:SetDamageType(DMG_SHOCK)
                dmg:SetAttacker(self)
                dmg:SetInflictor(self)
                v:TakeDamageInfo(dmg)
                if v:IsNPC() and v.SetSchedule then
                    v:SetSchedule(SCHED_FLINCH_PHYSICS)
                end
                local ed = EffectData()
                ed:SetOrigin(v:WorldSpaceCenter())
                ed:SetMagnitude(2)
                ed:SetScale(1)
                util.Effect("TeslaHitboxes", ed, true, true)
                util.Effect("Sparks", ed, true, true)
                hitAny = true
            end
        end
        if hitAny then
            nextZap[self] = now + 0.65
            self:SetChargesLeft(math.max(0, self:GetChargesLeft() - 1))
            self:EmitSound("ambient/energy/zap" .. math.random(1, 3) .. ".wav", 75, 100, 0.9)
        else
            nextZap[self] = now + 0.22
        end
    end
    self:NextThink(now + 0.2)
    return true
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
