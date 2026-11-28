AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_anim"
ENT.PrintName   = "Flashbang (снаряд)"
ENT.Spawnable   = false

if SERVER then
	util.AddNetworkString("CSS_FlashEffect")
end

function ENT:Initialize()
	self:SetModel("models/weapons/w_eq_flashbang_thrown.mdl")
	if not util.IsValidModel(self:GetModel()) then
		self:SetModel("models/weapons/w_eq_flashbang.mdl")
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

		self.DetonateAt = CurTime() + 1.55
	end
end

if SERVER then
	function ENT:PhysicsCollide(data, phys)
		if data.Speed > 60 then
			self:EmitSound("weapons/flashbang/grenade_hit1.wav", 68, math.random(95, 105))
			phys:SetVelocity(data.OurOldVelocity * 0.45)
		end
	end

	function ENT:Think()
		if CurTime() >= (self.DetonateAt or 0) then
			self:DetonateFlash()
			return
		end
		self:NextThink(CurTime() + 0.05)
		return true
	end

	function ENT:DetonateFlash()
		local pos = self:GetPos() + Vector(0, 0, 10)
		self:EmitSound("weapons/flashbang/flashbang_explode" .. math.random(1, 2) .. ".wav", 100, 100)

		local eff = EffectData()
		eff:SetOrigin(pos)
		util.Effect("cball_explode", eff, true, true)

		local maxDist = 1550
		for _, ply in ipairs(player.GetAll()) do
			if ply:Alive() then
				local eyePos = ply:EyePos()
				local dist = eyePos:Distance(pos)
				if dist <= maxDist then
					local tr = util.TraceLine({
						start = pos,
						endpos = eyePos,
						filter = { self, ply },
						mask = MASK_VISIBLE_AND_NPCS
					})

					if not tr.Hit then
						local dirToFlash = (pos - eyePos):GetNormalized()
						local dot = ply:EyeAngles():Forward():Dot(dirToFlash)

						-- В CS:S отворот спиной к флешке снижает ослепление до короткой вспышки!
						local distFactor = math.Clamp(1 - (dist / maxDist) ^ 1.35, 0.15, 1.0)
						local angleFactor = (dot > 0.5) and 1.0 or ((dot > 0.0) and 0.62 or 0.22)
						local intensity = distFactor * angleFactor
						local duration = 4.6 * intensity

						net.Start("CSS_FlashEffect")
							net.WriteFloat(intensity)
							net.WriteFloat(duration)
						net.Send(ply)

						if intensity > 0.45 then
							ply:SetNWFloat("CSS_BlindedUntil", math.max(ply:GetNWFloat("CSS_BlindedUntil", 0), CurTime() + duration * 0.78))
						end

						if intensity > 0.55 then
							ply:SetDSP(35, false)
						end
					end
				end
			end
		end

		self:Remove()
	end
end
