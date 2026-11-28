AddCSLuaFile("shared.lua");AddCSLuaFile("cl_init.lua");include("shared.lua")
function ENT:SpawnFunction(p,tr,cls) return ZDF.SpawnFortEntity(p,tr,cls,0) end
function ENT:Initialize()
 self:SetModel("models/props_junk/wood_crate001a.mdl");self:DrawShadow(false);self:SetUseType(SIMPLE_USE)
 if self:GetMaxStructHP()<=0 then self:SetMaxStructHP(1800);self:SetStructHP(1800); self:SetNWBool("ZDF_DepotOn",true);self:SetNWInt("ZDF_Stock",0) end
 self:EnsureZDFCollisions(true)
end
function ENT:OnRestore() self:EnsureZDFCollisions(true);self:SetUseType(SIMPLE_USE) if ZDF and ZDF.Siege and ZDF.Siege.EnsureTimers then ZDF.Siege.EnsureTimers() end end
function ENT:OnRemove() ZDF.DestroyColliders(self) end
function ENT:OnTakeDamage(d) ZDF.HandleStructDamage(self,d) end
function ENT:Use(p)
 if not IsValid(p) or not ZDF.Siege.CanManage(p,self) or CurTime()<(self._useAt or 0) then return end
 self._useAt=CurTime()+0.5
 self:SetNWBool("ZDF_DepotOn",not self:GetNWBool("ZDF_DepotOn",true))
 self:EmitSound("buttons/lightswitch2.wav")
end
