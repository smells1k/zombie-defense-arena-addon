AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_anim"
ENT.PrintName   = "Спавн Спецназа (CT)"
ENT.Category    = "CS:S Сценарные объекты"
ENT.Spawnable   = true
ENT.AdminOnly   = false

function ENT:Initialize()
	self:SetModel("models/props_junk/sawblade001a.mdl")
	self:SetColor(Color(70, 150, 240, 200))
	self:SetRenderMode(RENDERMODE_TRANSALPHA)

	if SERVER then
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_NONE)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
	end
end

if CLIENT then
	function ENT:Draw()
		local ply = LocalPlayer()
		local state = GetGlobalInt("CSS_RoundState", ROUND_WAITING)
		local wep = IsValid(ply) and ply:GetActiveWeapon()
		local wepCls = IsValid(wep) and wep:GetClass() or ""
		local showMarker = (state == ROUND_WAITING)
			or (IsValid(ply) and ply:Team() == TEAM_BUILD)
			or wepCls == "gmod_tool" or wepCls == "weapon_physgun"

		if not showMarker then return end

		self:DrawModel()
		local ang = LocalPlayer():EyeAngles()
		ang:RotateAroundAxis(ang:Forward(), 90)
		ang:RotateAroundAxis(ang:Right(), 90)

		cam.Start3D2D(self:GetPos() + Vector(0, 0, 28), Angle(0, ang.y, 90), 0.18)
			draw.SimpleTextOutlined("CT SPAWN", "DermaLarge", 0, 0, Color(80, 165, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 220))
		cam.End3D2D()
	end
end
