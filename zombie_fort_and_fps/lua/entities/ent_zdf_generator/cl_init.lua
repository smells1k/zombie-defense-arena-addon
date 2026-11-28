include("shared.lua")
function ENT:Initialize() self:SetRenderBounds(Vector(-30,-25,-2),Vector(30,25,48));self:EnsureZDFCollisions(true) end
function ENT:OnRestore() self:EnsureZDFCollisions(true) end
function ENT:OnRemove() ZDF.DestroyColliders(self) end
function ENT:Draw()
 if not ZDF.Render then return end
 local pos,ang=self:GetPos(),self:GetAngles();local M=ZDF.Render.Mats
 local function part(p,mi,ma,m,c) ZDF.Render.DrawPart(pos,ang,p,angle_zero,mi,ma,m,c,32) end

 part(Vector(0,0,4),Vector(-25,-19,-4),Vector(25,19,4),M.DarkSteel,Color(90,100,110))
 part(Vector(0,0,23),Vector(-22,-16,-16),Vector(22,16,16),M.ArmorPlate,Color(155,160,135))
 part(Vector(-12,0,40),Vector(-4,-13,-3),Vector(4,13,3),M.DarkSteel,Color(70,75,80))
 for x=-15,15,6 do part(Vector(x,-16.5,23),Vector(-1,-0.7,-11),Vector(1,0.7,11),M.DarkSteel,Color(40,45,48)) end
 local on=self:GetNWBool("ZDF_GenOn",true) and self:GetNWFloat("ZDF_Fuel")>0
 ZDF.Render.DrawLED(pos,ang,Vector(22.5,0,29),on and Color(70,255,120) or Color(255,60,40),4)
end
