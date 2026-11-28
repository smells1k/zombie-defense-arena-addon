AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_anim"
ENT.PrintName   = "Точка закладки бомбы (Плент)"
ENT.Category    = "CS:S Сценарные объекты"
ENT.Spawnable   = true
ENT.AdminOnly   = false

function ENT:SetupDataTables()
	self:NetworkVar("String", 0, "SiteName")
	self:NetworkVar("Float", 0, "SiteRadius")
end

function ENT:Initialize()
	self:SetModel("models/props_combine/combine_mine01.mdl")
	self:SetColor(Color(255, 175, 30))

	if SERVER then
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
		self:SetUseType(SIMPLE_USE)

		if self:GetSiteName() == "" then
			local count = #ents.FindByClass("ent_css_bombsite")
			self:SetSiteName((count % 2 == 1) and "A" or "B")
		end
		if self:GetSiteRadius() <= 0 then
			self:SetSiteRadius(200)
		end
	end
end

if SERVER then
	function ENT:Use(ply)
		if not IsValid(ply) or not ply:IsAdmin() then return end
		local nextSite = (self:GetSiteName() == "A") and "B" or "A"
		self:SetSiteName(nextSite)
		ply:PrintMessage(HUD_PRINTTALK, "[CS:S] Плент переключён на точку " .. nextSite)
	end
end

if CLIENT then
	function ENT:Draw()
		self:DrawModel()

		local r = self:GetSiteRadius()
		if r <= 0 then r = 200 end
		local site = self:GetSiteName() ~= "" and self:GetSiteName() or "A"

		cam.Start3D2D(self:GetPos() + Vector(0, 0, 3), Angle(0, 0, 0), 1)
			surface.DrawCircle(0, 0, r, 255, 160, 20, 130)
			surface.DrawCircle(0, 0, r - 2, 255, 70, 20, 90)
		cam.End3D2D()

		local ang = LocalPlayer():EyeAngles()
		cam.Start3D2D(self:GetPos() + Vector(0, 0, 38), Angle(0, ang.y - 90, 90), 0.25)
			draw.SimpleTextOutlined("BOMBSITE " .. site, "DermaLarge", 0, 0, Color(255, 185, 40), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 230))
		cam.End3D2D()
	end
end
