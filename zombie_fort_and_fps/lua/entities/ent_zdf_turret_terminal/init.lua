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
    if self:GetMaxStructHP()<=0 then self:SetMaxStructHP(1800);self:SetStructHP(1800) end
    self:SetupTerminalCollisions()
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

    local turrets = ZDF.TurretControl and ZDF.TurretControl.GetAllTurrets and ZDF.TurretControl.GetAllTurrets() or {}
    if #turrets == 0 then
        self:EmitSound("buttons/button10.wav", 65, 100, 0.8)
        activator:ChatPrint("[Терминал Турелей] На карте пока нет установленных турелей!")
        return
    end

    local chosen = nil
    for _, t in ipairs(turrets) do
        if not IsValid(t:GetController()) and t:GetTurretOwner() == activator then
            chosen = t
            break
        end
    end
    if not IsValid(chosen) then
        for _, t in ipairs(turrets) do
            if not IsValid(t:GetController()) then
                chosen = t
                break
            end
        end
    end

    if IsValid(chosen) then
        self:EmitSound("buttons/button9.wav", 66, 105, 0.8)
        ZDF.TurretControl.Enter(activator, chosen)
    else
        self:EmitSound("buttons/button10.wav", 65, 100, 0.8)
    end
end

function ENT:OnTakeDamage(d) ZDF.HandleStructDamage(self,d) end
