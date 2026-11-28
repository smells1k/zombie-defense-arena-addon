AddCSLuaFile("shared.lua");AddCSLuaFile("cl_init.lua");include("shared.lua")
function ENT:Initialize()
 self:SetModel("models/items/item_item_crate.mdl");self:PhysicsInit(SOLID_VPHYSICS);self:SetUseType(SIMPLE_USE)
 local ph=self:GetPhysicsObject();if IsValid(ph) then ph:EnableMotion(false) end
end
function ENT:Use(p)
 if self._claimed or not IsValid(p) or not p:IsPlayer() or not p:Alive() or p:GetNWBool("ZDF_Downed") then return end
 if p:SteamID64()~=self:GetNWString("ZDF_OwnerID") or p:GetPos():DistToSqr(self:GetPos())>140*140 then return end
 self._claimed=true
 ZDF.Economy.AddCash(p,self:GetNWInt("ZDF_RecoveryCash"));ZDF.Economy.AddBelts(p,self._zdfBelts or 0)
 for id,count in pairs(self._zdfAmmo or {}) do if game.GetAmmoName(id) then p:GiveAmmo(count,id,true) end end
 p:EmitSound("items/ammo_pickup.wav");self:Remove()
end
function ENT:Think()
 if self:GetNWFloat("ZDF_Expire",CurTime()+1)<CurTime() then self:Remove() end
 self:NextThink(CurTime()+1);return true
end
