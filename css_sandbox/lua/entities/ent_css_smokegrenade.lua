AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_anim"
ENT.PrintName   = "Smoke Grenade (снаряд)"
ENT.Spawnable   = false

function ENT:SetupDataTables()
	self:NetworkVar("Bool", 0, "Smoking")
end

function ENT:Initialize()
	self:SetModel("models/weapons/w_eq_smokegrenade_thrown.mdl")
	if not util.IsValidModel(self:GetModel()) then
		self:SetModel("models/weapons/w_eq_smokegrenade.mdl")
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

		self.SpawnTime = CurTime()
	end
end

if SERVER then
	function ENT:PhysicsCollide(data, phys)
		if data.Speed > 60 then
			self:EmitSound("weapons/smokegrenade/grenade_hit1.wav", 68, math.random(95, 105))
			phys:SetVelocity(data.OurOldVelocity * 0.42)
		end
	end

	function ENT:Think()
		if not self:GetSmoking() then
			local phys = self:GetPhysicsObject()
			local speed = IsValid(phys) and phys:GetVelocity():Length() or 0
			-- В CS:S дым раскрывается когда граната почти остановилась на земле (или спустя 3.2 сек максимум)
			if (CurTime() - self.SpawnTime > 1.1 and speed < 28) or (CurTime() - self.SpawnTime > 3.2) then
				self:SetSmoking(true)
				self:EmitSound("weapons/smokegrenade/sg_explode.wav", 85, 100)
				-- Тушим огонь вокруг дыма
				for _, ent in ipairs(ents.FindInSphere(self:GetPos(), 160)) do
					if ent:IsOnFire() then ent:Extinguish() end
				end
				SafeRemoveEntityDelayed(self, 18.0)
			end
		end
		self:NextThink(CurTime() + 0.1)
		return true
	end
end

if CLIENT then
	function ENT:Think()
		if not self:GetSmoking() then return end

		if not self.NextSmokePuff or CurTime() >= self.NextSmokePuff then
			self.NextSmokePuff = CurTime() + 0.22

			if not self.Emitter then
				self.Emitter = ParticleEmitter(self:GetPos(), false)
			end

			if self.Emitter then
				for i = 1, 4 do
					local offset = VectorRand() * math.Rand(10, 95)
					offset.z = math.abs(offset.z) * 0.55 + 12
					local p = self.Emitter:Add("particle/smokesprites_000" .. math.random(1, 9), self:GetPos() + offset)
					if p then
						p:SetVelocity(VectorRand() * 28 + Vector(0, 0, 14))
						p:SetDieTime(math.Rand(4.0, 5.5))
						p:SetStartAlpha(235)
						p:SetEndAlpha(0)
						p:SetStartSize(math.Rand(65, 90))
						p:SetEndSize(math.Rand(135, 175))
						p:SetRoll(math.Rand(0, 360))
						p:SetRollDelta(math.Rand(-0.3, 0.3))
						p:SetColor(168, 172, 175)
						p:SetAirResistance(85)
						p:SetCollide(true)
					end
				end
			end
		end
	end

	function ENT:OnRemove()
		if self.Emitter then
			self.Emitter:Finish()
			self.Emitter = nil
		end
	end
end
