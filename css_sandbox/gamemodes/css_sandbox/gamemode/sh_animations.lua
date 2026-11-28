AddCSLuaFile()

-- Система анимаций персонажей в стиле Counter-Strike: Source:
-- 1) Точный порог шага (Shift <= 138 u/s) и бега (> 138 u/s)
-- 2) Честные 8-направленные стрейфы ногами (move_x / move_y) и наклон корпуса по прицелу (aim_pitch) у игроков и ботов
-- 3) Стойки закладки и разминирования C4 от 3-го лица
-- 4) Дёрганье головы/корпуса при попадании пуль (Flinch / Headshot dink) и жест ослепления от Flashbang!

if SERVER then
	util.AddNetworkString("CSS_HitFlinch")

	function GM:BroadcastHitFlinch(ply, hitgroup)
		if not IsValid(ply) or not ply:Alive() then return end
		if ply.NextCSSFlinch and CurTime() < ply.NextCSSFlinch then return end
		ply.NextCSSFlinch = CurTime() + 0.14

		net.Start("CSS_HitFlinch")
			net.WriteEntity(ply)
			net.WriteUInt(hitgroup or 0, 4)
		net.Broadcast()
	end
else
	net.Receive("CSS_HitFlinch", function()
		local ply = net.ReadEntity()
		local hg  = net.ReadUInt(4)
		if not IsValid(ply) or not ply:IsPlayer() or not ply.AnimRestartGesture then return end

		local act = ACT_FLINCH_PHYSICS
		if hg == HITGROUP_HEAD and ACT_FLINCH_HEAD then
			act = ACT_FLINCH_HEAD
		elseif hg == HITGROUP_STOMACH and ACT_FLINCH_STOMACH then
			act = ACT_FLINCH_STOMACH
		elseif hg == HITGROUP_LEFTARM and ACT_FLINCH_LEFTARM then
			act = ACT_FLINCH_LEFTARM
		elseif hg == HITGROUP_RIGHTARM and ACT_FLINCH_RIGHTARM then
			act = ACT_FLINCH_RIGHTARM
		end

		if act then
			ply:AnimRestartGesture(GESTURE_SLOT_FLINCH, act, true)
		end
	end)
end

function GM:CalcMainActivity(ply, velocity)
	local ideal, seqOverride = self:CallBase("CalcMainActivity", ply, velocity)
	ideal = ideal or ACT_MP_STAND_IDLE
	seqOverride = seqOverride or -1

	if not self:IsCSSFighter(ply) or not ply:Alive() or ply:InVehicle() then
		return ideal, seqOverride
	end

	-- Во время закладки или разминирования бомбы C4 боец сидит в низкой тактической стойке у бомбы
	if ply:GetNWBool("CSS_IsPlanting", false) or ply:GetNWBool("CSS_IsDefusing", false) then
		local slamCrouch = ply:LookupSequence("cidle_slam")
		if slamCrouch and slamCrouch > 0 then
			return ACT_MP_CROUCH_IDLE, slamCrouch
		end
		return ACT_MP_CROUCH_IDLE, -1
	end

	-- Точное разделение бесшумного шага CS:S (Shift) и тактического бега
	if ply:IsOnGround() and not ply:IsFlagSet(FL_ANIMDUCKING) and (ideal == ACT_MP_WALK or ideal == ACT_MP_RUN or ideal == ACT_MP_STAND_IDLE) then
		local speed2D = velocity:Length2D()
		if speed2D > 138 and not ply:KeyDown(IN_SPEED) then
			ideal = ACT_MP_RUN
		elseif speed2D > 1.5 then
			ideal = ACT_MP_WALK
		else
			ideal = ACT_MP_STAND_IDLE
		end
	end

	-- Аккуратная стойка с ножом в приседе
	local wep = ply:GetActiveWeapon()
	if ideal == ACT_MP_CROUCH_IDLE and IsValid(wep) and wep:GetHoldType() == "knife" then
		local seq = ply:LookupSequence("cidle_knife")
		if seq and seq > 0 then
			seqOverride = seq
		end
	end

	return ideal, seqOverride
end

function GM:UpdateAnimation(ply, velocity, maxSeqGroundSpeed)
	self:CallBase("UpdateAnimation", ply, velocity, maxSeqGroundSpeed)

	if not IsValid(ply) or not ply:Alive() or not self:IsCSSFighter(ply) or ply:InVehicle() then
		return
	end

	-- Выравниваем 8-направленные параметры ног (move_x / move_y), чтобы боты при стрейфах перебирали ногами в сторону движения, а не скользили!
	local refYaw = ply:IsBot() and ply:GetNWFloat("CSS_BotYaw", ply:EyeAngles().y) or ply:EyeAngles().y
	local flatAng = Angle(0, refYaw, 0)
	local fwd   = flatAng:Forward()
	local right = flatAng:Right()
	local maxSpd = math.max(120, maxSeqGroundSpeed or 240)

	local moveX = math.Clamp(velocity:Dot(fwd) / maxSpd, -1, 1)
	local moveY = math.Clamp(velocity:Dot(right) / maxSpd, -1, 1)
	ply:SetPoseParameter("move_x", moveX)
	ply:SetPoseParameter("move_y", moveY)

	-- Фиксируем честный вертикальный наклон взгляда ботов (защита от C++ NextBotPlayerBody::Upkeep SnapEyeAngles в пол!)
	if ply:IsBot() then
		local botPitch = math.Clamp(ply:GetNWFloat("CSS_BotPitch", 0), -89, 89)
		ply:SetPoseParameter("aim_pitch", botPitch)
		ply:SetPoseParameter("body_pitch", botPitch)
		ply:SetPoseParameter("aim_yaw", 0)
		ply:SetPoseParameter("head_pitch", math.Clamp(botPitch * 0.5, -35, 35))
		ply:SetPoseParameter("head_yaw", 0)
		if CLIENT then
			ply:SetRenderAngles(flatAng)
		end
	end

	-- Принудительно гарантируем актуальный HoldType оружия на клиенте (особенно для ботов!)
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) and wep.HoldType and wep.SetWeaponHoldType and wep.CurrentAppliedHoldType ~= wep.HoldType then
		wep:SetWeaponHoldType(wep.HoldType)
		wep.CurrentAppliedHoldType = wep.HoldType
	end

	-- Жест ослепления от светошумовой гранаты (Flashbang), как в CS:S!
	local blindUntil = ply:GetNWFloat("CSS_BlindedUntil", 0)
	if blindUntil > CurTime() and ply.AnimRestartGesture then
		if not ply.NextBlindGesture or CurTime() >= ply.NextBlindGesture then
			ply.NextBlindGesture = CurTime() + 1.05
			local blindAct = ACT_GMOD_GESTURE_MELEE_SHOVE_1HAND or ACT_FLINCH_HEAD
			if blindAct then
				ply:AnimRestartGesture(GESTURE_SLOT_CUSTOM, blindAct, true)
			end
		end
	end
end

if CLIENT then
	-- Применяем честный наклон корпуса и поворот ботов НЕПОСРЕДСТВЕННО ПЕРЕД ОТРИСОВКОЙ МОДЕЛИ
	-- (после того как C++ m_PlayerAnimState->Update отработал), чтобы боты НИКОГДА не смотрели вниз в пол!
	function GM:PrePlayerDraw(ply)
		if not IsValid(ply) or not ply:IsBot() or not ply:Alive() or not self:IsCSSFighter(ply) then
			return
		end
		local botPitch = math.Clamp(ply:GetNWFloat("CSS_BotPitch", 0), -89, 89)
		local botYaw   = ply:GetNWFloat("CSS_BotYaw", ply:EyeAngles().y)

		ply:SetRenderAngles(Angle(0, botYaw, 0))
		ply:SetPoseParameter("aim_pitch", botPitch)
		ply:SetPoseParameter("body_pitch", botPitch)
		ply:SetPoseParameter("aim_yaw", 0)
		ply:SetPoseParameter("head_pitch", math.Clamp(botPitch * 0.5, -30, 30))
		ply:SetPoseParameter("head_yaw", 0)

		if math.abs((ply.CSS_LastBonePitch or -999) - botPitch) > 0.6
			or math.abs(math.AngleDifference(ply.CSS_LastBoneYaw or -999, botYaw)) > 1.2 then
			ply.CSS_LastBonePitch = botPitch
			ply.CSS_LastBoneYaw   = botYaw
			ply:InvalidateBoneCache()
		end
	end
end

