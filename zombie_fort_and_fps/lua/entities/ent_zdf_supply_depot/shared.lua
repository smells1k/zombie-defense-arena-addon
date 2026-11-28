ENT.Type="anim"
ENT.Base="base_gmodentity"
ENT.PrintName="Автоматический склад лент"
ENT.Category="Zombie Fortifications"
ENT.Spawnable=true
ENT.IsZDFortification=true
ENT.RenderGroup=RENDERGROUP_BOTH
function ENT:SetupDataTables()
 self:NetworkVar("Float",0,"StructHP");self:NetworkVar("Float",1,"MaxStructHP")
end
function ENT:EnsureZDFCollisions(force)
 local rt=ZDF.GetRT(self)
 if force or not rt.hullColliders or #rt.hullColliders==0 then
  local boxes={{Vector(-24,-20,0),Vector(24,20,38)}}
  ZDF.ApplyColliders(self,boxes,boxes,1)
 end
end
function ENT:TestCollision(a,b,c,d,e) return ZDF.PerformTestCollision(self,a,b,c,d,e) end
