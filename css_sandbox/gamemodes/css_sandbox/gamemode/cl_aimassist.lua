-- Ультра-быстрое и стабильное автонаведение (Aim Assist) для Android GDroid и геймпада (0 просадок FPS!):
-- 0 = Выкл, 1 = Мягкая (14° грудь), 2 = Сильная (26° грудь, без увода в пол), 3 = В голову (35°)
-- Защита от толпы ботов: союзники прозрачны для луча наводки, а гистерезис цели исключает дёрганье прицела между стоящими рядом врагами!

local cvAimMode      = CreateClientConVar("css_aim_assist", "1", true, false, "Автонаведение: 0 = Выкл, 1 = Мягкая, 2 = Сильная (корпус), 3 = В голову")
local cvAimFov       = CreateClientConVar("css_aim_fov", "0", true, false, "Кастомный угол захвата автонаводки в градусах (0 = авто по режиму)")
local cvAimIndicator = CreateClientConVar("css_aim_indicator", "1", true, false, "Показывать аккуратную метку захвата цели на экране (1/0)")

local NonCombatWeapons = {
	["weapon_css_c4"]           = true,
	["weapon_css_hegrenade"]    = true,
	["weapon_css_flashbang"]    = true,
	["weapon_css_smokegrenade"] = true,
	["weapon_physgun"]          = true,
	["weapon_physcannon"]       = true,
	["gmod_tool"]               = true,
	["gmod_camera"]             = true,
}

local ModeConfigs = {
	[1] = { fov = 14.0, idleSpeed = 95,  fireSpeed = 195, recoilComp = 0.38, headBone = false, needInput = true  },
	[2] = { fov = 26.0, idleSpeed = 270, fireSpeed = 470, recoilComp = 0.80, headBone = false, needInput = false },
	[3] = { fov = 35.0, idleSpeed = 440, fireSpeed = 760, recoilComp = 0.95, headBone = true,  needInput = false },
}

local CachedTarget       = nil
local NextTargetScan     = 0
local ActiveAimPoint     = nil
local ActiveLockAlpha    = 0

-- Кэшируем активные дымовые шашки и живых НПС всего 4 раза в секунду (0 вызовов ents.FindByClass внутри CreateMove!)
local ActiveSmokeCenters = {}
local CachedClientNPCs   = {}
local NextSmokeCacheAt   = 0

local IgnoredClientNPCs = {
	["ent_css_hostage"] = true,
	["npc_crow"]        = true,
	["npc_pigeon"]      = true,
	["npc_seagull"]     = true,
	["npc_bullseye"]    = true,
	["generic_actor"]   = true,
}

hook.Add("OnEntityCreated", "CSS_AimAssistTrackNPC", function(ent)
	timer.Simple(0.1, function()
		if IsValid(ent) and not ent:IsPlayer() and (ent:IsNPC() or (ent.IsNextBot and ent:IsNextBot())) then
			local cls = string.lower(ent:GetClass() or "")
			if not IgnoredClientNPCs[cls] then
				CachedClientNPCs[#CachedClientNPCs + 1] = ent
			end
		end
	end)
end)

local function RefreshSmokeCache(now)
	if now < NextSmokeCacheAt then return end
	NextSmokeCacheAt = now + 0.25

	local list = {}
	for _, sm in ipairs(ents.FindByClass("ent_css_smokegrenade")) do
		if IsValid(sm) and sm.GetDetonated and sm:GetDetonated() then
			list[#list + 1] = sm:GetPos() + Vector(0, 0, 45)
		end
	end
	ActiveSmokeCenters = list

	for i = #CachedClientNPCs, 1, -1 do
		local n = CachedClientNPCs[i]
		if not IsValid(n) or (n:Health() or 0) <= 0 then
			table.remove(CachedClientNPCs, i)
		end
	end
end

local function PointBlockedBySmoke(startPos, endPos)
	local n = #ActiveSmokeCenters
	if n == 0 then return false end

	local seg = endPos - startPos
	local segLenSqr = seg:LengthSqr()
	if segLenSqr < 1 then return false end

	for i = 1, n do
		local sc = ActiveSmokeCenters[i]
		local t = math.Clamp((sc - startPos):Dot(seg) / segLenSqr, 0, 1)
		local closest = startPos + seg * t
		if closest:DistToSqr(sc) <= (145 * 145) then
			return true
		end
	end
	return false
end

-- 100% надёжная точка наведения для игроков, ботов и любых НПС (НИКОГДА не возвращает Vector(0,0,0) и не тянет в пол!)
local function GetSafeTargetAimPos(enemy, wantHead)
	if not IsValid(enemy) then return nil end

	local feetPos = enemy:GetPos()
	local eyePos  = enemy:EyePos()

	if not enemy:IsPlayer() then
		local center = enemy.WorldSpaceCenter and enemy:WorldSpaceCenter() or (feetPos + Vector(0, 0, 34))
		local topPos = (eyePos and eyePos.z > feetPos.z + 6) and (eyePos - Vector(0, 0, 3)) or (center + Vector(0, 0, 12))
		return (wantHead and topPos or center), topPos
	end

	local isDuck  = enemy:Crouching()

	local eyeHeight = math.Clamp(eyePos.z - feetPos.z, 36, 72)
	local refChest  = Vector(feetPos.x, feetPos.y, feetPos.z + (isDuck and math.max(28, eyeHeight * 0.72) or math.max(46, eyeHeight * 0.76)))
	local refHead   = Vector(eyePos.x, eyePos.y, feetPos.z + math.max(isDuck and 40 or 59, eyeHeight - 3))
	local refPos    = wantHead and refHead or refChest
	local minValidZ = feetPos.z + (isDuck and 24 or 38)

	local boneName = wantHead and "ValveBiped.Bip01_Head1" or "ValveBiped.Bip01_Spine2"
	local boneID = enemy:LookupBone(boneName)
	if boneID and boneID >= 0 then
		local bPos = enemy:GetBonePosition(boneID)
		if bPos and bPos ~= vector_origin and bPos.z >= minValidZ and bPos:DistToSqr(refPos) <= (15 * 15) then
			return wantHead and (bPos + Vector(0, 0, 2)) or (bPos + Vector(0, 0, 3)), refHead
		end
	end

	return refPos, refHead
end

-- Фильтр трассировки: игнорирует самого игрока, ВСЕХ СОЮЗНИКОВ (чтобы толпа своих ботов на спавне не сбивала прицел!) и лежащее оружие!
local TraceIgnoreMe   = nil
local TraceIgnoreTeam = 0

local function AimAssistTraceFilter(ent)
	if ent == TraceIgnoreMe then return false end
	if IsValid(ent) then
		if ent:IsPlayer() and ent:Team() == TraceIgnoreTeam then
			return false
		end
		if ent:IsWeapon() then
			return false
		end
	end
	return true
end

local function TracePointVisible(me, enemy, eyePos, testPt)
	if PointBlockedBySmoke(eyePos, testPt) then return false end

	TraceIgnoreMe   = me
	TraceIgnoreTeam = me:Team()

	local tr = util.TraceLine({
		start  = eyePos,
		endpos = testPt,
		filter = AimAssistTraceFilter,
		mask   = MASK_SHOT
	})

	if not tr.Hit or tr.Entity == enemy or tr.Fraction > 0.95 then
		return true
	end
	-- Если два врага стоят вплотную друг к другу, касание соседнего врага у самой точки цели НЕ ломает захват!
	if IsValid(tr.Entity) and tr.Entity:IsPlayer() and tr.Entity:Alive()
		and tr.Entity:Team() ~= TraceIgnoreTeam
		and tr.HitPos:DistToSqr(testPt) <= (46 * 46) then
		return true
	end
	return false
end

local function ResolveVisibleAimPoint(me, enemy, wantHead)
	if not IsValid(enemy) or not enemy:Alive() or enemy:IsDormant() then return nil end
	local eTeam = enemy:Team()
	if eTeam == me:Team() or eTeam == TEAM_BUILD or eTeam == TEAM_SPECTATOR then return nil end

	local myEye = me:EyePos()
	local primaryPt, fallbackHead = GetSafeTargetAimPos(enemy, wantHead)
	if primaryPt and TracePointVisible(me, enemy, myEye, primaryPt) then
		return primaryPt
	end
	if not wantHead then
		local headPt = fallbackHead or GetSafeTargetAimPos(enemy, true)
		if headPt and TracePointVisible(me, enemy, myEye, headPt) then
			return headPt - Vector(0, 0, 3)
		end
	end
	return nil
end

local function GetAngularError(viewAng, eyePos, targetPos)
	local desired = (targetPos - eyePos):Angle()
	local dp = math.AngleDifference(desired.p, viewAng.p)
	local dy = math.AngleDifference(desired.y, viewAng.y)
	return math.sqrt(dp * dp + dy * dy), desired
end

local function FindBestAimAssistTarget(me, viewAng, maxFov, wantHead, maxDist)
	local now = CurTime()
	RefreshSmokeCache(now)

	local eyePos = me:EyePos()
	local myPos  = me:GetPos()
	local maxDistSqr = maxDist * maxDist

	-- Сильное удержание текущей цели (гистерезис): работает и для вражеских игроков/ботов, и для живых НПС!
	local cachedAlive = IsValid(CachedTarget) and not CachedTarget:IsDormant()
		and ((CachedTarget:IsPlayer() and CachedTarget:Alive() and CachedTarget:Team() ~= me:Team())
			or (not CachedTarget:IsPlayer() and (CachedTarget:Health() or 0) > 0))
	if cachedAlive and myPos:DistToSqr(CachedTarget:GetPos()) <= maxDistSqr then
		if now < NextTargetScan then
			local fastPt = GetSafeTargetAimPos(CachedTarget, wantHead)
			if fastPt then
				local angErr, desiredAng = GetAngularError(viewAng, eyePos, fastPt)
				if angErr <= (maxFov * 1.30) then
					return CachedTarget, fastPt, desiredAng, angErr
				end
			end
		else
			local visPt = ResolveVisibleAimPoint(me, CachedTarget, wantHead)
			if visPt then
				local angErr, desiredAng = GetAngularError(viewAng, eyePos, visPt)
				if angErr <= (maxFov * 1.30) then
					NextTargetScan = now + 0.08
					return CachedTarget, visPt, desiredAng, angErr
				end
			end
		end
	end

	if now < NextTargetScan then
		return nil, nil, nil, 1e9
	end

	NextTargetScan = now + 0.08
	local prevTarget = CachedTarget
	CachedTarget = nil

	local bestTarget, bestPt, bestAng, bestScore = nil, nil, nil, 1e9
	for _, ply in ipairs(player.GetAll()) do
		if IsValid(ply) and ply ~= me and ply:Alive() and not ply:IsDormant() then
			local pTeam = ply:Team()
			if pTeam ~= me:Team() and pTeam ~= TEAM_BUILD and pTeam ~= TEAM_SPECTATOR then
				local dSqr = myPos:DistToSqr(ply:GetPos())
				if dSqr <= maxDistSqr then
					-- Быстрый предварительный отсев по углу ДО запуска TraceLine (экономит 80% лучей на телефоне!)
					local approxAng = GetAngularError(viewAng, eyePos, ply:EyePos() - Vector(0, 0, 12))
					if approxAng <= (maxFov + 8.0) then
						local visPt = ResolveVisibleAimPoint(me, ply, wantHead)
						if visPt then
							local angErr, desiredAng = GetAngularError(viewAng, eyePos, visPt)
							if angErr <= maxFov then
								local stickBonus = (ply == prevTarget) and -5.5 or 0.0
								local score = angErr + math.sqrt(dSqr) * 0.0014 + stickBonus
								if score < bestScore then
									bestScore  = score
									bestTarget = ply
									bestPt     = visPt
									bestAng    = desiredAng
								end
							end
						end
					end
				end
			end
		end
	end

	for _, npc in ipairs(CachedClientNPCs) do
		if IsValid(npc) and (npc:Health() or 0) > 0 and not npc:IsDormant() then
			local dSqr = myPos:DistToSqr(npc:GetPos())
			if dSqr <= maxDistSqr then
				local center = npc.WorldSpaceCenter and npc:WorldSpaceCenter() or (npc:GetPos() + Vector(0, 0, 34))
				local approxAng = GetAngularError(viewAng, eyePos, center)
				if approxAng <= (maxFov + 10.0) then
					local visPt = ResolveVisibleAimPoint(me, npc, wantHead)
					if visPt then
						local angErr, desiredAng = GetAngularError(viewAng, eyePos, visPt)
						if angErr <= maxFov then
							local stickBonus = (npc == prevTarget) and -5.5 or 0.0
							local score = angErr + math.sqrt(dSqr) * 0.0014 + stickBonus
							if score < bestScore then
								bestScore  = score
								bestTarget = npc
								bestPt     = visPt
								bestAng    = desiredAng
							end
						end
					end
				end
			end
		end
	end

	CachedTarget = bestTarget
	return bestTarget, bestPt, bestAng, bestScore
end

hook.Add("CreateMove", "CSS_MobileAimAssist", function(cmd)
	ActiveAimPoint = nil

	local mode = math.Clamp(cvAimMode:GetInt(), 0, 3)
	if mode <= 0 then
		ActiveLockAlpha = 0
		return
	end

	local me = LocalPlayer()
	if not IsValid(me) or not me:Alive() then return end
	local myTeam = me:Team()
	if myTeam ~= TEAM_TERRORIST and myTeam ~= TEAM_CT and myTeam ~= TEAM_BUILD then return end

	if me:GetNWFloat("CSS_BlindedUntil", 0) > CurTime() then return end
	if me:GetNWBool("CSS_IsDefusing", false) or me:GetNWBool("CSS_IsPlanting", false) then return end

	local wep = me:GetActiveWeapon()
	if not IsValid(wep) then return end
	local cls = wep:GetClass()
	if NonCombatWeapons[cls] then return end

	local isKnife = (cls == "weapon_css_knife")
	local maxDist = isKnife and 165 or 3500

	local cfg = ModeConfigs[mode]
	local customFov = cvAimFov:GetFloat()
	local maxFov = (customFov > 1) and customFov or cfg.fov

	local curAng   = cmd:GetViewAngles()
	local buttons  = cmd:GetButtons()
	local isFiring = (bit.band(buttons, IN_ATTACK) ~= 0)
	local isADS    = (bit.band(buttons, IN_ATTACK2) ~= 0) or (wep.GetIronsights and wep:GetIronsights())

	local mouseMoving = (math.abs(cmd:GetMouseX()) > 0 or math.abs(cmd:GetMouseY()) > 0)
	local bodyMoving  = (math.abs(cmd:GetForwardMove()) > 5 or math.abs(cmd:GetSideMove()) > 5)

	if cfg.needInput and not (isFiring or isADS or mouseMoving or bodyMoving) then
		ActiveLockAlpha = math.Approach(ActiveLockAlpha, 0, FrameTime() * 6)
		return
	end

	local target, aimPt = FindBestAimAssistTarget(me, curAng, maxFov, cfg.headBone, maxDist)
	if not IsValid(target) or not aimPt then
		ActiveLockAlpha = math.Approach(ActiveLockAlpha, 0, FrameTime() * 6)
		return
	end

	-- Аккуратное горизонтальное упреждение с жёстким лимитом (не более ±3.5 юнитов, чтобы упёршийся в стену бот не дёргал прицел!)
	local tVel = target:GetVelocity()
	local lx = math.Clamp(tVel.x * 0.018, -3.5, 3.5)
	local ly = math.Clamp(tVel.y * 0.018, -3.5, 3.5)
	local leadPt = aimPt + Vector(lx, ly, 0)

	ActiveAimPoint  = leadPt
	ActiveLockAlpha = math.Approach(ActiveLockAlpha, 1, FrameTime() * 10)

	local rawGoalAng = (leadPt - me:EyePos()):Angle()

	if isFiring and not isKnife and cfg.recoilComp > 0 then
		local punch = me:GetViewPunchAngles()
		local compP = math.Clamp(punch.p * 1.60 * cfg.recoilComp, -14, 14)
		local compY = math.Clamp(punch.y * 1.60 * cfg.recoilComp, -10, 10)
		rawGoalAng.p = rawGoalAng.p - compP
		rawGoalAng.y = rawGoalAng.y - compY
	end

	local speed = (isFiring or isADS) and cfg.fireSpeed or cfg.idleSpeed
	local dt = math.Clamp(FrameTime(), 0.001, 0.05)
	local step = speed * dt

	local newP = math.ApproachAngle(curAng.p, math.Clamp(rawGoalAng.p, -89, 89), step)
	local newY = math.ApproachAngle(curAng.y, math.NormalizeAngle(rawGoalAng.y), step)

	cmd:SetViewAngles(Angle(math.Clamp(newP, -89, 89), newY, 0))
end)

hook.Add("HUDPaint", "CSS_AimAssistIndicator", function()
	if not cvAimIndicator:GetBool() then return end
	if not ActiveAimPoint or ActiveLockAlpha <= 0.05 then return end
	if gui.IsGameUIVisible() then return end

	local scr = ActiveAimPoint:ToScreen()
	if not scr.visible then return end

	local mode = math.Clamp(cvAimMode:GetInt(), 0, 3)
	local alpha = math.floor(185 * ActiveLockAlpha)
	local col = (mode == 3) and Color(255, 95, 75, alpha) or Color(255, 195, 65, alpha)

	local x, y = math.floor(scr.x), math.floor(scr.y)
	local r, len = 9, 4

	surface.SetDrawColor(col)
	surface.DrawRect(x - r, y - r, len, 2)
	surface.DrawRect(x - r, y - r, 2, len)
	surface.DrawRect(x + r - len + 1, y - r, len, 2)
	surface.DrawRect(x + r - 1, y - r, 2, len)
	surface.DrawRect(x - r, y + r - 1, len, 2)
	surface.DrawRect(x - r, y + r - len + 1, 2, len)
	surface.DrawRect(x + r - len + 1, y + r - 1, len, 2)
	surface.DrawRect(x + r - 1, y + r - len + 1, 2, len)
end)

function CSS_CycleAimAssistMode()
	local cur = math.Clamp(cvAimMode:GetInt(), 0, 3)
	local nxt = (cur + 1) % 4
	RunConsoleCommand("css_aim_assist", tostring(nxt))
	local names = {
		[0] = "ВЫКЛЮЧЕНА",
		[1] = "МЯГКАЯ (14° грудь)",
		[2] = "СИЛЬНАЯ (26° грудь)",
		[3] = "МАКС. В ГОЛОВУ (35°)",
	}
	chat.AddText(
		Color(255, 176, 0), "[CS:S Наводка] ",
		Color(235, 235, 235), "Режим автонаводки: ",
		Color(120, 255, 135), names[nxt] or ""
	)
end

function CSS_GetAimAssistShortLabel()
	local m = math.Clamp(cvAimMode:GetInt(), 0, 3)
	if m == 0 then return "НАВОДКА: ВЫКЛ"
	elseif m == 1 then return "НАВОДКА: МЯГКАЯ"
	elseif m == 2 then return "НАВОДКА: КОРПУС"
	else return "НАВОДКА: ГОЛОВА" end
end
