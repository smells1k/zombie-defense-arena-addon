AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_anim"
ENT.PrintName   = "Набор сапёра (Defuse Kit)"
ENT.Category    = "CS:S Сценарные объекты"
ENT.Spawnable   = true

function ENT:Initialize()
	local mdl = "models/weapons/w_defuser.mdl"
	if not util.IsValidModel(mdl) then
		mdl = "models/Items/battery.mdl"
	end
	self:SetModel(mdl)

	if SERVER then
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetCollisionGroup(COLLISION_GROUP_WEAPON)
		self:SetTrigger(true)

		local phys = self:GetPhysicsObject()
		if IsValid(phys) then phys:Wake() end
	end
end

if SERVER then
	function ENT:StartTouch(ent)
		if not IsValid(ent) or not ent:IsPlayer() or not ent:Alive() then return end
		if GetConVar("css_rounds_enabled"):GetBool() and ent:Team() ~= TEAM_CT then return end
		if ent:GetNWBool("CSS_HasDefuser", false) then return end

		ent:SetNWBool("CSS_HasDefuser", true)
		ent:EmitSound("items/itempickup.wav", 70, 100)
		self:Remove()
	end
end
