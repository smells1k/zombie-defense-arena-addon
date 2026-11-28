AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local nextBurn = setmetatable({}, { __mode = "k" })

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 180)
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)
    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(1900)
        self:SetStructHP(1900)
        self:SetMaxCharges(30)
        self:SetChargesLeft(30)
        self:SetTrapActive(true)
    end
    self:SetupFireTrapCollisions()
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
    if self:GetTrapActive() and self:GetChargesLeft() > 0 and (nextBurn[self] or 0) <= now then
        local hitAny = false
        local center = self:GetPos() + Vector(0, 0, 10)
        for _, v in ipairs(ents.FindInSphere(center, 46)) do
            if IsValid(v) and (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                local dmg = DamageInfo()
                dmg:SetDamage(28)
                dmg:SetDamageType(DMG_BURN)
                dmg:SetAttacker(self)
                dmg:SetInflictor(self)
                v:TakeDamageInfo(dmg)
                if v.Ignite then v:Ignite(5.5, 0) end
                hitAny = true
            end
        end
        if hitAny then
            nextBurn[self] = now + 0.95
            self:SetChargesLeft(math.max(0, self:GetChargesLeft() - 1))
            local ed = EffectData()
            ed:SetOrigin(center)
            ed:SetNormal(Vector(0, 0, 1))
            ed:SetMagnitude(2)
            ed:SetScale(1.4)
            util.Effect("MuzzleEffect", ed, true, true)
            self:EmitSound("ambient/fire/gascan_ignite1.wav", 76, 100, 0.9)
        else
            nextBurn[self] = now + 0.25
        end
    end
    self:NextThink(now + 0.2)
    return true
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
