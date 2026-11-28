AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")
include("shared.lua")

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
    self:SetupSupplyPCCollisions()
end

function ENT:OnRestore()
    self:SetUseType(SIMPLE_USE)
    self:EnsureZDFCollisions(true)
end

function ENT:OnRemove()
    ZDF.DestroyColliders(self)
end

function ENT:Use(activator)
    if ZDF.Siege and not ZDF.Siege.Powered(self) then
        if IsValid(activator) then activator:ChatPrint("[Питание] Нужен работающий генератор в радиусе 600.") end
        return
    end

    if not IsValid(activator) or not activator:IsPlayer() then return end

    local rt = ZDF.GetRT(self)
    local now = CurTime()
    if now - (rt.lastUseAt or -10) <= 0.25 then return end
    rt.lastUseAt = now

    if activator:Crouching() and ZDF.TryRepairFort(self, activator, 350) then
        return
    end

    self:EmitSound("buttons/button9.wav", 68, 108, 0.85)
    if ZDF.Economy and ZDF.Economy.OpenShop then
        ZDF.Economy.OpenShop(activator, self)
    else
        net.Start("ZDF_OpenSupplyShop")
            net.WriteEntity(self)
        net.Send(activator)
    end
end

function ENT:OnTakeDamage(dmg)
    ZDF.HandleStructDamage(self, dmg)
end
