AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

local nextSlice = setmetatable({}, { __mode = "k" })

function ENT:SpawnFunction(ply, tr, ClassName)
    return ZDF.SpawnFortEntity(ply, tr, ClassName, 180)
end

function ENT:Initialize()
    self:SetModel("models/props_junk/wood_crate001a.mdl")
    self:DrawShadow(false)
    self:SetUseType(SIMPLE_USE)
    if self:GetMaxStructHP() <= 0 then
        self:SetMaxStructHP(1800)
        self:SetStructHP(1800)
    end
    self:SetupWireCollisions()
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
    if (nextSlice[self] or 0) <= now then
        nextSlice[self] = now + 0.50
        local center = self:WorldSpaceCenter()
        for _, v in ipairs(ents.FindInSphere(center, 58)) do
            if IsValid(v) and (v:IsNPC() or v:IsNextBot()) and v:Health() > 0 then
                local lp = self:WorldToLocal(v:GetPos())
                if math.abs(lp.x) <= 28 and math.abs(lp.y) <= 56 and lp.z >= -12 and lp.z <= 48 then
                    local dmg = DamageInfo()
                    dmg:SetDamage(16)
                    dmg:SetDamageType(DMG_SLASH)
                    dmg:SetAttacker(self)
                    dmg:SetInflictor(self)
                    v:TakeDamageInfo(dmg)
                    if v:IsNPC() and v.SetVelocity then
                        v:SetVelocity(v:GetVelocity() * -0.55)
                    end
                    self:EmitSound("npc/manhack/grind1.wav", 66, 100, 0.55)
                    self:SetStructHP(math.max(0, self:GetStructHP() - 5))
                    if self:GetStructHP() <= 0 then
                        local d = DamageInfo()
                        d:SetDamage(10)
                        ZDF.HandleStructDamage(self, d)
                        return
                    end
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
