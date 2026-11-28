AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local nextImpale = setmetatable({}, { __mode = "k" })

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 180)
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)
    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(2900)
        self:SetStructHP(2900)
    end
    self:SetupHedgehogCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Use(activator)
    if IsValid(activator) and activator:IsPlayer() and activator:Crouching() and ZDF.Repair then
        ZDF.Repair.StartQualityRepair(activator, self)
    end
end

function ENT:Think()
    local now = CurTime()
    if (nextImpale[self] or 0) <= now then
        nextImpale[self] = now + 0.45
        local center = self:WorldSpaceCenter()
        for _, v in ipairs(ents.FindInSphere(center, 44)) do
            if IsValid(v) and (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                local dmg = DamageInfo()
                dmg:SetDamage(22)
                dmg:SetDamageType(DMG_SLASH)
                dmg:SetAttacker(self)
                dmg:SetInflictor(self)
                v:TakeDamageInfo(dmg)
                self:EmitSound("npc/manhack/grind_flesh1.wav", 68, 100, 0.65)
                self:SetStructHP(math.max(0, self:GetStructHP() - 6))
                if self:GetStructHP() <= 0 then
                    local d = DamageInfo()
                    d:SetDamage(10)
                    ZDF.HandleStructDamage(self, d)
                    return
                end
            end
        end
    end
    self:NextThink(now + 0.25)
    return true
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
