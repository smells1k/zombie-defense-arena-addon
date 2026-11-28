include("shared.lua")
function ENT:Initialize() self:SetRenderBounds(Vector(-30,-25,-2),Vector(30,25,48));self:EnsureZDFCollisions(true) end
function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end
function ENT:Draw()
 if not ZDF.Render then return end
 local pos,ang=self:GetPos(),self:GetAngles();local M=ZDF.Render.Mats
 local function part(p,mi,ma,m,c) ZDF.Render.DrawPart(pos,ang,p,angle_zero,mi,ma,m,c,32) end

 part(Vector(0,0,17),Vector(-24,-20,-17),Vector(24,20,17),M.ArmorPlate,Color(85,110,75))
 part(Vector(0,0,35),Vector(-25,-21,-3),Vector(25,21,3),M.DarkSteel,Color(100,110,120))
 for y=-13,13,26 do part(Vector(0,y,18),Vector(-24,-2,-17),Vector(24,2,17),M.DarkSteel,Color(100,110,120)) end
 local on=ZDF.Siege.Powered(self) and self:GetNWBool("ZDF_DepotOn",true)
 ZDF.Render.DrawLED(pos,ang,Vector(24.5,0,26),on and Color(70,255,120) or Color(255,60,40),4)
end
