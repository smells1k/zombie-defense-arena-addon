AddCSLuaFile()

ENT.Type        = "anim"
ENT.Base        = "base_anim"
ENT.PrintName   = "Заложник CS:S"
ENT.Category    = "CS:S Сценарные объекты"
ENT.Spawnable   = true
ENT.AutomaticFrameAdvance = true

local HostageModels = {
	"models/Characters/Hostage_01.mdl",
	"models/Characters/Hostage_02.mdl",
	"models/Characters/Hostage_03.mdl",
	"models/Characters/Hostage_04.mdl",
	"models/player/hostage/hostage_01.mdl",
	"models/player/hostage/hostage_02.mdl",
	"models/player/hostage/hostage_03.mdl",
	"models/player/hostage/hostage_04.mdl",
}

function ENT:SetupDataTables()
	self:NetworkVar("Entity", 0, "Leader")
	self:NetworkVar("Bool", 0, "Rescued")
end

function ENT:Initialize()
	local validList = {}
	for _, m in ipairs(HostageModels) do
		if (CSS_CFG and CSS_CFG.IsModelAvailable(m)) or util.IsValidModel(m) then
			table.insert(validList, m)
		end
	end
	local chosen = (#validList > 0) and validList[math.random(#validList)] or "models/Humans/Group01/male_02.mdl"
	self:SetModel(chosen)

	if SERVER then
		self:SetHullType(HULL_HUMAN)
		self:SetHullSizeNormal()
		self:PhysicsInitBox(Vector(-16, -16, 0), Vector(16, 16, 72))
		self:SetMoveType(MOVETYPE_STEP)
		self:SetSolid(SOLID_BBOX)
		self:SetCollisionGroup(COLLISION_GROUP_PASSABLE_DOOR)
		self:SetUseType(SIMPLE_USE)
		self:DropToFloor()
		self:SetHealth(100)
		self:SetMaxHealth(100)
	end

	local seq = self:LookupSequence("idle_subtle")
	if seq and seq >= 0 then self:ResetSequence(seq) end
end

if SERVER then
	function ENT:Use(ply)
		if self:GetRescued() then return end
		if not IsValid(ply) or not ply:IsPlayer() or not ply:Alive() then return end
		if GetConVar("css_rounds_enabled"):GetBool() and ply:Team() ~= TEAM_CT then
			ply:PrintMessage(HUD_PRINTCENTER, "Только Спецназ (CT) может выводить заложников!")
			return
		end

		if self:GetLeader() == ply then
			self:SetLeader(NULL)
		else
			self:SetLeader(ply)
			self:EmitSound("vo/npc/male01/letsgo0" .. math.random(1, 2) .. ".wav", 75, 100)
			if not self.TouchedBonusGiven and GAMEMODE and GAMEMODE.AddPlayerMoney then
				self.TouchedBonusGiven = true
				GAMEMODE:AddPlayerMoney(ply, 150, "Контакт с заложником")
			end
		end
	end

	function ENT:Think()
		if self:GetRescued() then return end

		local leader = self:GetLeader()
		if IsValid(leader) and leader:Alive() then
			local diff = leader:GetPos() - self:GetPos()
			local dist = diff:Length2D()

			if dist > 650 then
				self:SetLeader(NULL)
			elseif dist > 78 then
				local dir = Vector(diff.x, diff.y, 0):GetNormalized()
				self:SetAngles(Angle(0, dir:Angle().y, 0))
				self:SetLocalVelocity(dir * 215)
				local runSeq = self:LookupSequence("run_all")
				if runSeq and runSeq >= 0 and self:GetSequence() ~= runSeq then
					self:ResetSequence(runSeq)
				end
			else
				self:SetLocalVelocity(vector_origin)
				local idleSeq = self:LookupSequence("idle_subtle")
				if idleSeq and idleSeq >= 0 and self:GetSequence() ~= idleSeq then
					self:ResetSequence(idleSeq)
				end
			end

			if GAMEMODE and GAMEMODE.IsInRescueZone and GAMEMODE:IsInRescueZone(self:GetPos()) then
				self:SetRescued(true)
				self:SetNoDraw(true)
				self:SetNotSolid(true)
				if GAMEMODE.OnHostageRescued then
					GAMEMODE:OnHostageRescued(leader, self)
				end
			end
		else
			self:SetLocalVelocity(vector_origin)
		end

		self:NextThink(CurTime())
		return true
	end
end
