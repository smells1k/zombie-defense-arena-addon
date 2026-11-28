AddCSLuaFile("shared.lua");AddCSLuaFile("cl_init.lua");include("shared.lua")
function ENT:Initialize()
 self:SetModel("models/items/ammocrate_smg1.mdl")
 self:PhysicsInit(SOLID_VPHYSICS);self:SetUseType(SIMPLE_USE)
 local ph=self:GetPhysicsObject();if IsValid(ph) then ph:EnableMotion(false) end
 self:SetNWInt("ZDFA_Seed",math.random(1,10000000))
end
function ENT:Use(p)
 if not IsValid(p) or not p:IsPlayer() or not p:Alive() or p:GetNWBool("ZDF_Downed") or CurTime()<(p._zdfaOpenAt or 0) then return end
 p._zdfaOpenAt=CurTime()+0.5
 net.Start("ZDFA_Open");net.WriteEntity(self);net.Send(p)
end
