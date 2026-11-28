AddCSLuaFile()

-- Аутентичная физика передвижения CS:S (с кэшированными ConVar и экономной синхронизацией стамины без лагов на Android!):
local cvRoundsMove = nil
local cvAirAccel   = nil
local cvBhop       = nil

function GM:IsCSSFighter(ply)
	if not IsValid(ply) then return false end
	local t = ply:Team()
	return t == TEAM_TERRORIST or t == TEAM_CT
end

function GM:SetupMove(ply, mv, cmd)
	self:CallBase("SetupMove", ply, mv, cmd)

	if not ply:Alive() or not self:IsCSSFighter(ply) then return end
	if ply:GetMoveType() ~= MOVETYPE_WALK then return end

	if not cvRoundsMove then cvRoundsMove = GetConVar("css_rounds_enabled") end
	if cvRoundsMove and cvRoundsMove:GetBool() and GetGlobalInt("CSS_RoundState", ROUND_WAITING) == ROUND_FREEZE then
		mv:SetMaxSpeed(1)
		mv:SetMaxClientSpeed(1)
		mv:SetForwardSpeed(0)
		mv:SetSideSpeed(0)
		mv:SetButtons(bit.band(mv:GetButtons(), bit.bnot(IN_JUMP)))
		local v = mv:GetVelocity()
		mv:SetVelocity(Vector(0, 0, math.min(0, v.z)))
		return
	end

	-- Плавное восстановление стамины CS:S без спама SetNWFloat каждый тик на ботах!
	local stamina = SERVER and (ply.CSS_StamVal or ply:GetNWFloat("CSS_Stamina", 100)) or ply:GetNWFloat("CSS_Stamina", 100)
	if stamina < 100 then
		stamina = math.min(100, stamina + FrameTime() * 38)
		if SERVER then
			ply.CSS_StamVal = stamina
			if stamina >= 100 or math.abs((ply.CSS_LastSyncedStam or 100) - stamina) >= 4.0 then
				ply.CSS_LastSyncedStam = stamina
				ply:SetNWFloat("CSS_Stamina", stamina)
			end
		end
	end

	local wep = ply:GetActiveWeapon()
	local maxSpeed = 250
	if IsValid(wep) then
		if wep.GetMaxMoveSpeed then
			maxSpeed = wep:GetMaxMoveSpeed()
		elseif wep.CSSMoveSpeed then
			maxSpeed = wep.CSSMoveSpeed
		end
	end

	if mv:KeyDown(IN_SPEED) and ply:OnGround() then
		maxSpeed = maxSpeed * 0.52
	end

	local stamMul = math.Clamp(0.42 + (stamina / 100) * 0.58, 0.42, 1.0)
	local finalSpeed = math.max(65, maxSpeed * stamMul)

	mv:SetMaxSpeed(finalSpeed)
	mv:SetMaxClientSpeed(finalSpeed)
end

function GM:Move(ply, mv)
	if ply:Alive() and self:IsCSSFighter(ply) and not ply:OnGround() and ply:GetMoveType() == MOVETYPE_WALK and ply:WaterLevel() < 2 then
		if not cvAirAccel then cvAirAccel = GetConVar("css_airaccelerate") end
		local aa = cvAirAccel and cvAirAccel:GetFloat() or 10
		if aa > 0 then
			local aim = mv:GetMoveAngles()
			local fwd = Angle(0, aim.y, 0):Forward()
			local right = Angle(0, aim.y, 0):Right()

			local fmove = mv:GetForwardSpeed()
			local smove = mv:GetSideSpeed()

			local wishvel = fwd * fmove + right * smove
			wishvel.z = 0

			local wishspeed = wishvel:Length()
			if wishspeed > 0 then
				local wishdir = wishvel / wishspeed
				local airWishCap = math.min(wishspeed, 30)
				local vel = mv:GetVelocity()
				local currentspeed = vel:Dot(wishdir)
				local addspeed = airWishCap - currentspeed

				if addspeed > 0 then
					local accelspeed = aa * wishspeed * FrameTime()
					if accelspeed > addspeed then
						accelspeed = addspeed
					end
					mv:SetVelocity(vel + wishdir * accelspeed)
				end
			end
		end
	end

	return self:CallBase("Move", ply, mv)
end

function GM:OnPlayerHitGround(ply, inWater, onFloater, speed)
	if self:IsCSSFighter(ply) and not inWater then
		if not cvBhop then cvBhop = GetConVar("css_bhop_uncurbed") end
		if not (cvBhop and cvBhop:GetBool()) then
			if SERVER then
				local cur = ply.CSS_StamVal or ply:GetNWFloat("CSS_Stamina", 100)
				local nextStam = math.max(35, cur - 32)
				ply.CSS_StamVal = nextStam
				ply.CSS_LastSyncedStam = nextStam
				ply:SetNWFloat("CSS_Stamina", nextStam)
			end
			local vel = ply:GetVelocity()
			if vel:Length2D() > 265 then
				local clamped = vel:GetNormalized() * 265
				ply:SetVelocity(Vector(clamped.x - vel.x, clamped.y - vel.y, 0))
			end
		end
	end

	return self:CallBase("OnPlayerHitGround", ply, inWater, onFloater, speed)
end

function GM:PlayerFootstep(ply, pos, foot, sound, volume, rf)
	if self:IsCSSFighter(ply) then
		if ply:Crouching() or ply:KeyDown(IN_SPEED) or ply:GetVelocity():Length2D() < 138 then
			return true
		end
	end
	return self:CallBase("PlayerFootstep", ply, pos, foot, sound, volume, rf)
end
