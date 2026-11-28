include("shared.lua")
function ENT:Draw()
 self:DrawModel()
 local p=LocalPlayer();if not IsValid(p) or p:GetPos():DistToSqr(self:GetPos())>450*450 then return end
 local pos=self:WorldSpaceCenter()+Vector(0,0,35);local a=Angle(0,p:EyeAngles().y-90,90)
 cam.Start3D2D(pos,a,0.12)
 draw.RoundedBox(5,-170,-23,340,46,Color(12,20,25,230))
 draw.SimpleText("ПОЛЕВОЙ АРСЕНАЛ • E","DermaDefaultBold",0,0,Color(145,245,175),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
 cam.End3D2D()
end
