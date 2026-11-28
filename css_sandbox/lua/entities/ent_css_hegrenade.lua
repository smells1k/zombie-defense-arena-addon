AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_anim"
ENT.PrintName   = "HE Граната (снаряд)"
ENT.Spawnable   = false

function ENT:Initialize()
	self:SetModel("models/weapons/w_eq_fraggrenade_thrown.mdl")
	if not util.IsValidModel(self:GetModel()) then
		self:SetModel("models/weapons/w_eq_fraggrenade.mdl")
	end

	if SERVER then
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetMoveType(MOVETYPE_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:SetCollisionGroup(COLLISION_GROUP_PROJECTILE)

		local phys = self:GetPhysicsObject()
		if IsValid(phys) then
			phys:Wake()
			phys:SetMass(2)
		end

		self.DetonateAt = CurTime() + 1.65
	end
end

if SERVER then
	function ENT:PhysicsCollide(data, phys)
		if data.Speed > 60 then
			self:EmitSound("weapons/hegrenade/he_bounce-1.wav", 70, math.random(95, 105))
			phys:SetVelocity(data.OurOldVelocity * 0.48)
		end
	end

	function ENT:Think()
		if CurTime() >= (self.DetonateAt or 0) then
			self:Explode()
			return
		end
		self:NextThink(CurTime() + 0.05)
		return true
	end

	function ENT:Explode()
		local pos = self:GetPos()
		local att = IsValid(self.Thrower) and self.Thrower or self

		local eff = EffectData()
		eff:SetOrigin(pos)
		util.Effect("Explosion", eff, true, true)
		self:EmitSound("weapons/hegrenade/explode" .. math.random(3, 5) .. ".wav", 100, 100)

		util.BlastDamage(self, att, pos + Vector(0, 0, 8), 350, 98)
		self:Remove()
	end
end
