-- Классический янтарный HUD Counter-Strike: Source (адаптивный под любое разрешение экрана) + Радар + Камера наблюдения + ПНВ

local HiddenHUD = {
	CHudHealth = true,
	CHudBattery = true,
	CHudAmmo = true,
	CHudSecondaryAmmo = true,
}

function GM:HUDShouldDraw(name)
	if HiddenHUD[name] then return false end
	local res = self:CallBase("HUDShouldDraw", name)
	if res ~= nil then return res end
	return true
end

-- Отключаем стандартный текстовый HL2-киллфид, чтобы работал наш аутентичный CS:S-киллфид с иконками оружия, ХЕДШОТА и ДОМИНИРОВАНИЯ!
function GM:DrawDeathNotice(x, y)
	return
end

local MoneyPopups = {}
local AmmoPopups = {}
local KnownBombsites = {}
local ActiveBanner = nil
local DomAlert = nil
local KillFeedItems = {}
local FlashState = { endTime = 0, peak = 0, duration = 1 }

CSS_ActiveDominations = CSS_ActiveDominations or {}

function CSS_GetDominationRelation(plyAIdx, plyBIdx)
	if not plyAIdx or not plyBIdx then return nil end
	if CSS_ActiveDominations[plyAIdx] and CSS_ActiveDominations[plyAIdx][plyBIdx] then
		return "dominating"
	end
	if CSS_ActiveDominations[plyBIdx] and CSS_ActiveDominations[plyBIdx][plyAIdx] then
		return "nemesis"
	end
	return nil
end

net.Receive("CSS_SyncDominations", function()
	CSS_ActiveDominations = {}
	local count = net.ReadUInt(7)
	for i = 1, count do
		local a = net.ReadUInt(10)
		local v = net.ReadUInt(10)
		CSS_ActiveDominations[a] = CSS_ActiveDominations[a] or {}
		CSS_ActiveDominations[a][v] = true
	end
end)

net.Receive("CSS_KillFeed", function()
	local attName    = net.ReadString()
	local attTeam    = net.ReadUInt(8)
	local attIdx     = net.ReadUInt(10)
	local vicName    = net.ReadString()
	local vicTeam    = net.ReadUInt(8)
	local vicIdx     = net.ReadUInt(10)
	local wepCls     = net.ReadString()
	local iconLetter = net.ReadString()
	local isHeadshot = net.ReadBool()
	local domState   = net.ReadUInt(2) -- 0 = обычно, 1 = новое доминирование, 2 = серия доминирования, 3 = МЕСТЬ!

	local me = LocalPlayer()
	local myIdx = IsValid(me) and me:EntIndex() or -1
	local involvesMe = (attIdx == myIdx) or (vicIdx == myIdx)

	local shortWep = "УБИТ"
	if CSS_CFG and CSS_CFG.ClassLookup and CSS_CFG.ClassLookup[wepCls] then
		shortWep = CSS_CFG.ClassLookup[wepCls].short or CSS_CFG.ClassLookup[wepCls].name or "ОРУЖИЕ"
	elseif wepCls == "ent_css_hegrenade" then
		shortWep = "ОСКОЛ."
	elseif wepCls == "ent_css_c4_planted" then
		shortWep = "C4"
	elseif wepCls == "weapon_css_knife" then
		shortWep = "НОЖ"
	end

	table.insert(KillFeedItems, 1, {
		attName    = attName,
		attTeam    = attTeam,
		attIdx     = attIdx,
		vicName    = vicName,
		vicTeam    = vicTeam,
		vicIdx     = vicIdx,
		iconLetter = iconLetter,
		shortWep   = shortWep,
		isHeadshot = isHeadshot,
		domState   = domState,
		involvesMe = involvesMe,
		born       = CurTime(),
	})
	if #KillFeedItems > 6 then
		table.remove(KillFeedItems)
	end

	-- Персональное оповещение CS:S о Доминировании или Мести!
	if domState == 1 then
		if attIdx == myIdx then
			DomAlert = {
				title = "ДОМИНИРОВАНИЕ!",
				sub   = "Вы доминируете над «" .. vicName .. "»  (+$200)",
				col   = Color(255, 200, 55),
				untilTime = CurTime() + 3.6
			}
			surface.PlaySound("buttons/bell1.wav")
		elseif vicIdx == myIdx then
			DomAlert = {
				title = "ВАС ПОДАВЛЯЮТ!",
				sub   = "«" .. attName .. "» доминирует над вами — отомстите ему (бонус +$300)!",
				col   = Color(255, 75, 65),
				untilTime = CurTime() + 4.0
			}
			surface.PlaySound("buttons/button10.wav")
		end
	elseif domState == 3 then
		if attIdx == myIdx then
			DomAlert = {
				title = "МЕСТЬ СВЕРШИЛАСЬ!",
				sub   = "Вы отомстили доминатору «" .. vicName .. "»  (+$300)",
				col   = Color(105, 250, 130),
				untilTime = CurTime() + 3.8
			}
			surface.PlaySound("buttons/bell1.wav")
		elseif vicIdx == myIdx then
			DomAlert = {
				title = "МЕСТЬ ПРОТИВНИКА",
				sub   = "«" .. attName .. "» прервал ваше доминирование!",
				col   = Color(255, 150, 60),
				untilTime = CurTime() + 3.4
			}
		end
	end
end)

net.Receive("CSS_AmmoScavenged", function()
	local amount = net.ReadUInt(10)
	local label  = net.ReadString()
	if amount <= 0 then return end
	-- Суммируем быстрый подряд идущий подбор за последние 0.8 сек в одну аккуратную строчку
	if #AmmoPopups > 0 and AmmoPopups[1].label == label and (CurTime() - AmmoPopups[1].time < 0.8) then
		AmmoPopups[1].amount = AmmoPopups[1].amount + amount
		AmmoPopups[1].time   = CurTime()
		return
	end
	table.insert(AmmoPopups, 1, {
		amount = amount,
		label  = label,
		time   = CurTime()
	})
	if #AmmoPopups > 3 then
		table.remove(AmmoPopups)
	end
end)

net.Receive("CSS_MoneyDelta", function()
	local delta = net.ReadInt(16)
	local reason = net.ReadString()
	table.insert(MoneyPopups, 1, {
		delta = delta,
		reason = reason,
		time = CurTime()
	})
	if #MoneyPopups > 4 then
		table.remove(MoneyPopups)
	end
end)

net.Receive("CSS_SyncBombsites", function()
	KnownBombsites = {}
	local count = net.ReadUInt(4)
	for i = 1, count do
		local name = net.ReadString()
		local pos = net.ReadVector()
		table.insert(KnownBombsites, { name = name, pos = pos })
	end
end)

net.Receive("CSS_RoundBanner", function()
	local title = net.ReadString()
	local sub   = net.ReadString()
	local win   = net.ReadUInt(8)
	ActiveBanner = {
		title = title,
		sub = sub,
		winner = win,
		untilTime = CurTime() + 4.2
	}
end)

net.Receive("CSS_FlashEffect", function()
	local intensity = net.ReadFloat()
	local duration  = net.ReadFloat()
	local newEnd = CurTime() + duration
	if newEnd > FlashState.endTime then
		FlashState.endTime = newEnd
		FlashState.peak = math.Clamp(intensity, 0, 1)
		FlashState.duration = math.max(0.2, duration)
	end
end)

local ColPanel    = Color(10, 12, 14, 182)
local ColBorder   = Color(255, 176, 0, 75)
local ColAmber    = Color(255, 176, 0, 240)
local ColAmberDim = Color(255, 176, 0, 150)
local ColDanger   = Color(255, 55, 45, 245)
local ColGreen    = Color(95, 240, 105, 240)

local function FormatClock(sec)
	sec = math.max(0, math.floor(sec))
	local m = math.floor(sec / 60)
	local s = sec % 60
	return string.format("%02d:%02d", m, s)
end

local function DrawFramedBox(x, y, w, h, col, borderCol)
	draw.RoundedBox(6, x, y, w, h, col or ColPanel)
	surface.SetDrawColor(borderCol or ColBorder)
	surface.DrawOutlinedRect(x, y, w, h, 1)
end

local function DrawBadgePill(x, y, text, bgCol, txtCol, s)
	surface.SetFont("CSS_HUD_Small")
	local tw, th = surface.GetTextSize(text)
	local padX = math.floor(10 * s)
	local bh   = math.max(th + math.floor(8 * s), math.floor(24 * s))
	local bw   = tw + padX * 2
	draw.RoundedBox(5, x, y, bw, bh, bgCol)
	draw.SimpleText(text, "CSS_HUD_Small", x + bw * 0.5, y + bh * 0.5, txtCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	return bw + math.floor(8 * s)
end

local cvRoundsHUD = GetConVar("css_rounds_enabled")

-- 5 Гц фоновый кэш HUD (0 вызовов TraceLine, ents.FindByClass и team.GetPlayers внутри HUDPaint -> стабильные 60 FPS на телефоне!)
local HUDCache = {
	nextAt     = 0,
	plantedC4  = nil,
	radarDots  = {},
	nemesisEnt = nil,
	aliveT     = 0,
	aliveCT    = 0,
	alliedBot  = nil,
}

local function RefreshClientHUDCache(ply)
	local now = CurTime()
	if now < HUDCache.nextAt then return end
	HUDCache.nextAt = now + 0.20

	HUDCache.plantedC4 = nil
	for _, c4 in ipairs(ents.FindByClass("ent_css_c4_planted")) do
		if IsValid(c4) and not c4:GetDefused() then
			HUDCache.plantedC4 = c4
			break
		end
	end

	local aliveT, aliveCT = 0, 0
	local dots = {}
	local nemesisVis = nil
	local alliedBot = nil
	local myIdx  = IsValid(ply) and ply:EntIndex() or -1
	local myTeam = IsValid(ply) and ply:Team() or 0
	local myEye  = (IsValid(ply) and ply:Alive()) and ply:EyePos() or nil

	for _, other in ipairs(player.GetAll()) do
		if IsValid(other) and other:Alive() then
			local ot = other:Team()
			if ot == TEAM_TERRORIST then
				aliveT = aliveT + 1
			elseif ot == TEAM_CT then
				aliveCT = aliveCT + 1
			end

			if not alliedBot and other:IsBot() and ot == myTeam then
				alliedBot = other
			end

			if myEye and other ~= ply and (ot == TEAM_TERRORIST or ot == TEAM_CT) then
				local sameTeam = (ot == myTeam)
				local visible = sameTeam
				if not sameTeam and not other:IsDormant() then
					local tr = util.TraceLine({
						start  = myEye,
						endpos = other:EyePos(),
						filter = { ply, other },
						mask   = MASK_VISIBLE
					})
					visible = not tr.Hit
					if visible and CSS_GetDominationRelation(myIdx, other:EntIndex()) == "nemesis" then
						nemesisVis = other
					end
				end
				if visible then
					dots[#dots + 1] = { ent = other, sameTeam = sameTeam, team = ot }
				end
			end
		end
	end

	HUDCache.aliveT     = aliveT
	HUDCache.aliveCT    = aliveCT
	HUDCache.radarDots  = dots
	HUDCache.nemesisEnt = nemesisVis
	HUDCache.alliedBot  = alliedBot
end

-- Тактический радар CS:S (слева сверху) с конусом обзора (0 трассировок в кадре!)
local function DrawCSSRadar(ply, s)
	local size = math.floor(168 * s)
	local rx, ry = math.floor(18 * s), math.floor(18 * s)
	local cx, cy = rx + size * 0.5, ry + size * 0.5
	local half = size * 0.5 - math.floor(8 * s)
	local range = 2200

	draw.RoundedBox(8, rx, ry, size, size, Color(10, 22, 15, 190))
	surface.SetDrawColor(95, 195, 115, 105)
	surface.DrawOutlinedRect(rx, ry, size, size, 1)

	surface.SetDrawColor(80, 165, 95, 45)
	surface.DrawLine(cx - half, cy, cx + half, cy)
	surface.DrawLine(cx, cy - half, cx, cy + half)
	surface.SetDrawColor(130, 230, 145, 70)
	surface.DrawLine(cx, cy, cx - half * 0.72, cy - half)
	surface.DrawLine(cx, cy, cx + half * 0.72, cy - half)

	local myPos = ply:GetPos()
	local yawRad = math.rad(ply:EyeAngles().y - 90)
	local cosY, sinY = math.cos(yawRad), math.sin(yawRad)

	local function WorldToRadar(wpos)
		local dx = (wpos.x - myPos.x) / range
		local dy = (wpos.y - myPos.y) / range
		local px = dx * cosY + dy * sinY
		local py = dx * sinY - dy * cosY
		local len = math.sqrt(px * px + py * py)
		if len > 0.90 then
			px = px / len * 0.90
			py = py / len * 0.90
		end
		return cx + px * half, cy + py * half
	end

	for i = 1, #KnownBombsites do
		local site = KnownBombsites[i]
		local sx, sy = WorldToRadar(site.pos)
		draw.SimpleTextOutlined(site.name, "CSS_HUD_Small", sx, sy, Color(255, 205, 55, 240), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 1, Color(0, 0, 0, 220))
	end

	local c4 = HUDCache.plantedC4
	if IsValid(c4) and not c4:GetDefused() then
		local bx, by = WorldToRadar(c4:GetPos())
		local pulse = math.abs(math.sin(CurTime() * 8))
		local dot = math.max(5, math.floor(6 * s))
		draw.RoundedBox(3, bx - dot, by - dot, dot * 2, dot * 2, Color(255, 40, 40, math.floor(150 + 105 * pulse)))
	end

	local dotR = math.max(3, math.floor(3.5 * s))
	local dots = HUDCache.radarDots
	for i = 1, #dots do
		local d = dots[i]
		if IsValid(d.ent) and d.ent:Alive() then
			local ox, oy = WorldToRadar(d.ent:GetPos())
			local col = d.sameTeam
				and ((d.team == TEAM_CT) and Color(90, 185, 255) or Color(255, 195, 70))
				or Color(255, 55, 55)
			draw.RoundedBox(dotR, ox - dotR, oy - dotR, dotR * 2, dotR * 2, col)
		end
	end

	draw.RoundedBox(dotR, cx - dotR, cy - dotR, dotR * 2, dotR * 2, Color(255, 255, 255, 245))
end

function GM:HUDPaint()
	self:CallBase("HUDPaint")

	local ply = LocalPlayer()
	if not IsValid(ply) then return end

	RefreshClientHUDCache(ply)

	local w, h = ScrW(), ScrH()
	local s = CSS_UIScale and CSS_UIScale() or 1.0

	-- 1. ВЕРХНЯЯ ПАНЕЛЬ СЧЁТА КОМАНД И ЖИВЫХ БОЙЦОВ
	if not cvRoundsHUD then cvRoundsHUD = GetConVar("css_rounds_enabled") end
	local roundsOn = cvRoundsHUD and cvRoundsHUD:GetBool() or false
	local state    = GetGlobalInt("CSS_RoundState", ROUND_WAITING)
	local endTime  = GetGlobalFloat("CSS_RoundEndTime", 0)
	local bombOn   = GetGlobalBool("CSS_BombPlanted", false)

	local tScore   = team.GetScore(TEAM_TERRORIST)
	local ctScore  = team.GetScore(TEAM_CT)
	local aliveT   = HUDCache.aliveT
	local aliveCT  = HUDCache.aliveCT

	local topW = math.floor(290 * s)
	local topH = math.floor(54 * s)
	local topX = math.floor((w - topW) * 0.5)
	local topY = math.floor(12 * s)
	DrawFramedBox(topX, topY, topW, topH, ColPanel)

	local sideW = math.floor(78 * s)
	local pad   = math.floor(5 * s)

	-- Блок Террористов (слева)
	draw.RoundedBox(5, topX + pad, topY + pad, sideW, topH - pad * 2, Color(175, 48, 38, 175))
	draw.SimpleText("T  " .. tScore, "CSS_HUD_Medium", topX + pad + sideW * 0.5, topY + math.floor(17 * s), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(aliveT .. " жив.", "CSS_HUD_Small", topX + pad + sideW * 0.5, topY + math.floor(37 * s), Color(255, 215, 205), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- Блок Спецназа (справа)
	draw.RoundedBox(5, topX + topW - sideW - pad, topY + pad, sideW, topH - pad * 2, Color(42, 108, 195, 175))
	draw.SimpleText(ctScore .. "  CT", "CSS_HUD_Medium", topX + topW - pad - sideW * 0.5, topY + math.floor(17 * s), color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(aliveCT .. " жив.", "CSS_HUD_Small", topX + topW - pad - sideW * 0.5, topY + math.floor(37 * s), Color(205, 230, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- Таймер и номер раунда в центре
	local clockStr = roundsOn and FormatClock(endTime - CurTime()) or "SANDBOX"
	local clockCol = ColAmber
	local subLabel = roundsOn and ("РАУНД " .. math.max(1, GetGlobalInt("CSS_RoundNumber", 1))) or "СВОБОДНАЯ СТРОЙКА"

	if bombOn then
		local pulse = math.abs(math.sin(CurTime() * 7))
		clockCol = Color(255, math.floor(45 + 85 * pulse), 45)
		subLabel = "C4 ЗАЛОЖЕНА!"
	elseif state == ROUND_FREEZE then
		clockCol = Color(125, 215, 255)
		subLabel = "ЗАКУПКА [B]"
	end

	draw.SimpleText(clockStr, "CSS_HUD_Large", w * 0.5, topY + math.floor(18 * s), clockCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(subLabel, "CSS_HUD_Small", w * 0.5, topY + math.floor(39 * s), ColAmberDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- 1Б. АУТЕНТИЧНЫЙ ПРАВЫЙ ВЕРХНИЙ КИЛЛФИД CS:S С ИКОНКОЙ ХЕДШОТА И ДОМИНИРОВАНИЯ/МЕСТИ!
	do
		local kfRight = w - math.floor(18 * s)
		local kfY     = math.floor(16 * s)
		local rowH    = math.floor(28 * s)
		local gapY    = math.floor(5 * s)

		for i = #KillFeedItems, 1, -1 do
			if (CurTime() - KillFeedItems[i].born) > 7.5 then
				table.remove(KillFeedItems, i)
			end
		end

		for i = 1, #KillFeedItems do
			local it = KillFeedItems[i]
			local age = CurTime() - it.born
			local fade = math.Clamp((7.5 - age) / 1.2, 0, 1)
			local a = math.floor(245 * fade)

			local attCol = (it.attTeam == TEAM_TERRORIST) and Color(255, 110, 95, a)
				or ((it.attTeam == TEAM_CT) and Color(135, 195, 255, a) or Color(220, 220, 220, a))
			local vicCol = (it.vicTeam == TEAM_TERRORIST) and Color(255, 110, 95, a)
				or ((it.vicTeam == TEAM_CT) and Color(135, 195, 255, a) or Color(220, 220, 220, a))

			local domTag = nil
			local domCol = nil
			if it.domState == 1 or it.domState == 2 then
				domTag = "ДОМ"
				domCol = Color(255, 200, 50, a)
			elseif it.domState == 3 then
				domTag = "МЕСТЬ!"
				domCol = Color(95, 245, 125, a)
			end

			surface.SetFont("CSS_HUD_Small")
			local attW = (it.attName ~= "") and surface.GetTextSize(it.attName) or 0
			local vicW = surface.GetTextSize(it.vicName or "")
			local domW = domTag and (surface.GetTextSize(domTag) + math.floor(14 * s)) or 0
			local wepW = math.floor(48 * s)
			if not it.iconLetter or it.iconLetter == "" then
				wepW = surface.GetTextSize("[" .. (it.shortWep or "УБИТ") .. "]") + math.floor(10 * s)
			end
			local hsW  = it.isHeadshot and math.floor(24 * s) or 0
			local pad  = math.floor(10 * s)

			local totalW = pad * 2 + domW + ((attW > 0) and (attW + math.floor(8 * s)) or 0) + wepW + hsW + math.floor(8 * s) + vicW
			local rx = kfRight - totalW
			local ry = kfY + (i - 1) * (rowH + gapY)

			local bgCol = it.involvesMe and Color(38, 18, 16, math.floor(215 * fade)) or Color(10, 12, 16, math.floor(188 * fade))
			draw.RoundedBox(5, rx, ry, totalW, rowH, bgCol)
			if it.involvesMe then
				surface.SetDrawColor(235, 95, 45, math.floor(210 * fade))
				surface.DrawOutlinedRect(rx, ry, totalW, rowH, 1)
			end

			local curX = rx + pad
			local midY = ry + rowH * 0.5

			if domTag then
				local pillW = domW - math.floor(6 * s)
				draw.RoundedBox(4, curX, ry + math.floor(4 * s), pillW, rowH - math.floor(8 * s), Color(45, 36, 12, math.floor(220 * fade)))
				draw.SimpleText(domTag, "CSS_HUD_Small", curX + pillW * 0.5, midY, domCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				curX = curX + domW
			end

			if attW > 0 then
				draw.SimpleText(it.attName, "CSS_HUD_Small", curX, midY, attCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
				curX = curX + attW + math.floor(8 * s)
			end

			local wepCol = it.isHeadshot and Color(255, 195, 65, a) or Color(240, 235, 225, a)
			if it.iconLetter and it.iconLetter ~= "" then
				draw.SimpleText(it.iconLetter, "CSS_Icons_Row", curX + wepW * 0.5, midY + math.floor(4 * s), wepCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			else
				draw.SimpleText("[" .. (it.shortWep or "УБИТ") .. "]", "CSS_HUD_Small", curX + wepW * 0.5, midY, wepCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			curX = curX + wepW

			-- Чёткая иконка ХЕДШОТА CS:S (силуэт головы + красный прицел пробития виска, видна на любом экране!)
			if it.isHeadshot then
				local hx = math.floor(curX + hsW * 0.5)
				local hy = math.floor(midY)
				local hr = math.max(4, math.floor(5 * s))
				-- Силуэт головы и плеч
				draw.RoundedBox(hr, hx - hr, hy - hr - math.floor(2 * s), hr * 2, hr * 2, Color(255, 72, 52, a))
				surface.SetDrawColor(255, 72, 52, a)
				surface.DrawRect(hx - hr - 2, hy + hr - math.floor(1 * s), hr * 2 + 4, math.max(2, math.floor(3 * s)))
				-- Белое перекрестие и линия выстрела в голову
				surface.SetDrawColor(255, 245, 215, a)
				surface.DrawRect(hx - hr - 4, hy - math.floor(2 * s), hr * 2 + 8, math.max(1, math.floor(2 * s)))
				surface.DrawRect(hx - 1, hy - hr - 4, math.max(1, math.floor(2 * s)), hr * 2 + 6)
				curX = curX + hsW
			end

			curX = curX + math.floor(6 * s)
			draw.SimpleText(it.vicName or "", "CSS_HUD_Small", curX, midY, vicCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		end
	end

	-- 1В. ОПОВЕЩЕНИЕ О ДОМИНИРОВАНИИ / МЕСТИ
	if DomAlert and CurTime() < DomAlert.untilTime then
		local remain = DomAlert.untilTime - CurTime()
		local a = math.Clamp(remain * 255, 0, 245)
		local c = DomAlert.col or ColAmber
		surface.SetFont("CSS_HUD_Small")
		local tw = surface.GetTextSize(DomAlert.sub or "")
		local bw = math.max(math.floor(350 * s), tw + math.floor(40 * s))
		local bh = math.floor(48 * s)
		local bx = math.floor((w - bw) * 0.5)
		local by = topY + topH + math.floor(10 * s)
		draw.RoundedBox(6, bx, by, bw, bh, Color(14, 16, 20, math.floor(a * 0.90)))
		surface.SetDrawColor(c.r, c.g, c.b, a)
		surface.DrawOutlinedRect(bx, by, bw, bh, 1)
		draw.SimpleText(DomAlert.title or "", "CSS_HUD_Medium", w * 0.5, by + math.floor(16 * s), Color(c.r, c.g, c.b, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(DomAlert.sub or "", "CSS_HUD_Small", w * 0.5, by + math.floor(35 * s), Color(235, 235, 235, a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- 2. ИНДИКАТОР АКТИВНОГО РАЗМИНИРОВАНИЯ C4 (0 вызовов ents.FindByClass!)
	do
		local c4 = HUDCache.plantedC4
		if IsValid(c4) and not c4:GetDefused() and IsValid(c4:GetDefuser()) then
			local defPly = c4:GetDefuser()
			local dur = math.max(1, c4:GetDefuseDuration())
			local frac = math.Clamp((CurTime() - c4:GetDefuseStart()) / dur, 0, 1)

			local bw, bh = math.floor(310 * s), math.floor(34 * s)
			local bx, by = math.floor((w - bw) * 0.5), math.floor(h * 0.64)
			DrawFramedBox(bx, by, bw, bh, Color(10, 15, 22, 225), Color(90, 185, 255, 190))
			draw.RoundedBox(4, bx + 4, by + 4, math.floor((bw - 8) * frac), bh - 8, Color(65, 165, 250, 220))
			local label = (defPly == ply) and string.format("ОБЕЗВРЕЖИВАНИЕ C4... %.1fс", math.max(0, dur - (CurTime() - c4:GetDefuseStart()))) or ("Сапёр: " .. defPly:Nick())
			draw.SimpleText(label, "CSS_HUD_Small", w * 0.5, by + bh * 0.5, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	-- 3. ЦЕНТРАЛЬНЫЙ БАННЕР ИТОГОВ РАУНДА
	if ActiveBanner and CurTime() < ActiveBanner.untilTime then
		local remain = ActiveBanner.untilTime - CurTime()
		local alpha = math.Clamp(remain * 255, 0, 245)
		local accent = Color(255, 180, 35, alpha)
		if ActiveBanner.winner == TEAM_TERRORIST then
			accent = Color(240, 75, 55, alpha)
		elseif ActiveBanner.winner == TEAM_CT then
			accent = Color(80, 170, 255, alpha)
		end

		surface.SetFont("CSS_HUD_Large")
		local tw1 = surface.GetTextSize(ActiveBanner.title or "")
		surface.SetFont("CSS_HUD_Small")
		local tw2 = surface.GetTextSize(ActiveBanner.sub or "")
		local bw = math.max(math.floor(420 * s), tw1 + math.floor(56 * s), tw2 + math.floor(56 * s))
		local bh = math.floor(68 * s)
		local bx, by = math.floor((w - bw) * 0.5), math.floor(h * 0.19)

		draw.RoundedBox(8, bx, by, bw, bh, Color(10, 12, 16, math.floor(alpha * 0.88)))
		surface.SetDrawColor(accent.r, accent.g, accent.b, alpha)
		surface.DrawOutlinedRect(bx, by, bw, bh, 2)

		draw.SimpleText(ActiveBanner.title, "CSS_HUD_Large", w * 0.5, by + math.floor(23 * s), accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText(ActiveBanner.sub, "CSS_HUD_Small", w * 0.5, by + math.floor(48 * s), Color(235, 235, 235, alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	-- 4. ПАНЕЛЬ КАМЕРЫ НАБЛЮДЕНИЯ + ПЕРЕХВАТ СОЮЗНОГО БОТА [E] / «РУКА»!
	if not ply:Alive() or ply:Team() == TEAM_SPECTATOR then
		local obsTarget = ply:GetObserverTarget()
		local specTitle = "КАМЕРА НАБЛЮДЕНИЯ"
		if IsValid(obsTarget) and obsTarget:IsPlayer() then
			specTitle = string.format("Наблюдение за: %s   (HP: %d  |  Броня: %d)", obsTarget:Nick(), math.max(0, obsTarget:Health()), obsTarget:GetNWInt("CSS_Kevlar", 0))
		end

		local sbW, sbH = math.floor(560 * s), math.floor(52 * s)
		local sbX, sbY = math.floor((w - sbW) * 0.5), h - sbH - math.floor(68 * s)

		local takeoverBot = nil
		if (ply:Team() == TEAM_TERRORIST or ply:Team() == TEAM_CT) and (state == ROUND_FREEZE or state == ROUND_ACTIVE) then
			if IsValid(obsTarget) and obsTarget:IsPlayer() and obsTarget:IsBot() and obsTarget:Alive() and obsTarget:Team() == ply:Team() then
				takeoverBot = obsTarget
			elseif IsValid(HUDCache.alliedBot) and HUDCache.alliedBot:Alive() then
				takeoverBot = HUDCache.alliedBot
			end
		end

		if IsValid(takeoverBot) then
			local tbH = math.floor(32 * s)
			local tbY = sbY - tbH - math.floor(6 * s)
			DrawFramedBox(sbX, tbY, sbW, tbH, Color(16, 48, 24, 232), Color(95, 245, 115, 215))
			local tbTxt = string.format("УПРАВЛЯТЬ БОТОМ «%s»: нажмите [E] или зелёную кнопку «РУКА»!", takeoverBot:Nick())
			draw.SimpleText(tbTxt, "CSS_HUD_Small", w * 0.5, tbY + tbH * 0.5, Color(145, 255, 155), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		DrawFramedBox(sbX, sbY, sbW, sbH, Color(10, 12, 16, 215))
		draw.SimpleText(specTitle, "CSS_HUD_Medium", w * 0.5, sbY + math.floor(17 * s), ColAmber, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		-- Подсказка зависит от команды: мгновенный респавн по клавише — только у Строителей Sandbox!
		local isBuilder = (ply:Team() == TEAM_BUILD)
		local deathHint
		if isBuilder then
			deathHint = "[ЛКМ / ПРОБЕЛ] Возродиться   |   [E / РУКА] Играть за бота   |   [ПКМ] Сменить камеру"
		elseif GetConVar("css_rounds_enabled") and not GetConVar("css_rounds_enabled"):GetBool() then
			deathHint = "[ЛКМ / ПРОБЕЛ] Возродиться (Deathmatch)   |   [E / РУКА] Играть за бота   |   [ПКМ] Сменить камеру"
		else
			deathHint = "Ждите конца раунда   |   [E / РУКА] Играть за бота СВОЕЙ команды   |   [ПКМ] Сменить камеру"
		end
		draw.SimpleText(deathHint, "CSS_HUD_Small", w * 0.5, sbY + math.floor(37 * s), Color(215, 225, 215), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		return
	end

	-- Радар рисуется живым бойцам
	DrawCSSRadar(ply, s)

	local squadOrd = GetGlobalString("CSS_SquadOrder_" .. ply:Team(), "")
	if squadOrd ~= "" then
		draw.SimpleText("ОТРЯД БОТОВ: " .. squadOrd, "CSS_HUD_Small", math.floor(18 * s), math.floor((18 + 168 + 6) * s), Color(145, 235, 255, 225), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	end

	-- Надголовная метка «ДОМИНАТОР» из 5 Гц кэша (0 лучей в кадре!)
	if IsValid(HUDCache.nemesisEnt) and HUDCache.nemesisEnt:Alive() then
		local scr = (HUDCache.nemesisEnt:EyePos() + Vector(0, 0, 16)):ToScreen()
		if scr.visible then
			draw.SimpleText("☠ ДОМИНАТОР", "CSS_HUD_Small", scr.x, scr.y, Color(255, 75, 65, 230), TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM)
		end
	end

	-- 5. НИЖНИЙ ЛЕВЫЙ БЛОК CS:S: ЗДОРОВЬЕ + БРОНЯ + СТАТУС-БЕЙДЖИ
	local margin = math.floor(20 * s)
	local boxH   = math.floor(50 * s)
	local baseY  = h - margin - boxH

	local hp    = math.max(0, ply:Health())
	local armor = math.max(0, ply:GetNWInt("CSS_Kevlar", 0))
	local hpCol = (hp <= 25) and ColDanger or ColAmber

	-- Панель HP
	local hpW = math.floor(146 * s)
	DrawFramedBox(margin, baseY, hpW, boxH)
	draw.SimpleText("+", "CSS_HUD_Digits", margin + math.floor(22 * s), baseY + boxH * 0.48, hpCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText("HP", "CSS_HUD_Small", margin + math.floor(46 * s), baseY + boxH * 0.54, ColAmberDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(tostring(hp), "CSS_HUD_Digits", margin + hpW - math.floor(14 * s), baseY + boxH * 0.50, hpCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- Панель Брони + Шлема
	local armX = margin + hpW + math.floor(10 * s)
	local armW = math.floor(172 * s)
	DrawFramedBox(armX, baseY, armW, boxH)
	local hasHelm = ply:GetNWBool("CSS_HasHelmet", false)
	draw.SimpleText(hasHelm and "БРОНЯ+Ш" or "БРОНЯ", "CSS_HUD_Small", armX + math.floor(14 * s), baseY + boxH * 0.52, hasHelm and Color(255, 205, 80) or ColAmberDim, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	draw.SimpleText(tostring(armor), "CSS_HUD_Digits", armX + armW - math.floor(14 * s), baseY + boxH * 0.50, ColAmber, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- Динамические статус-значки над полоской HP/Брони
	local badgeY = baseY - math.floor(32 * s)
	local badgeX = margin

	local ctrlBot = ply:GetNWString("CSS_ControlledBot", "")
	if ctrlBot ~= "" then
		badgeX = badgeX + DrawBadgePill(badgeX, badgeY, "БОТ: " .. ctrlBot, Color(24, 66, 44, 215), ColGreen, s)
	end
	if ply:GetNWBool("CSS_InBuyZone", false) then
		badgeX = badgeX + DrawBadgePill(badgeX, badgeY, "[B] ЗОНА ЗАКУПКИ", Color(18, 68, 24, 210), ColGreen, s)
	end
	if ply:GetNWBool("CSS_HasDefuser", false) then
		badgeX = badgeX + DrawBadgePill(badgeX, badgeY, "НАБОР САПЁРА (5с)", Color(18, 52, 92, 210), Color(115, 205, 255), s)
	end
	if ply:HasWeapon("weapon_css_c4") then
		badgeX = badgeX + DrawBadgePill(badgeX, badgeY, "БОМБА C4", Color(92, 30, 20, 215), Color(255, 140, 65), s)
	end
	if ply:Team() == TEAM_BUILD then
		DrawBadgePill(badgeX, badgeY, "СТРОИТЕЛЬ SANDBOX", Color(24, 78, 36, 215), ColGreen, s)
	end

	-- 6. НИЖНИЙ ПРАВЫЙ БЛОК CS:S: ДЕНЬГИ ($) + ПАТРОНЫ + СИЛУЭТ ОРУЖИЯ
	local ammoW = math.floor(228 * s)
	local ammoX = w - margin - ammoW

	local cashW = math.floor(182 * s)
	local cashH = math.floor(40 * s)
	local cashX = w - margin - cashW
	local cashY = baseY - cashH - math.floor(10 * s)

	local money = ply:GetNWInt("CSS_Money", 800)
	DrawFramedBox(cashX, cashY, cashW, cashH)
	draw.SimpleText("$", "CSS_HUD_Large", cashX + math.floor(18 * s), cashY + cashH * 0.50, ColGreen, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText(string.Comma(money), "CSS_HUD_Large", cashX + cashW - math.floor(14 * s), cashY + cashH * 0.50, ColAmber, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

	-- Всплывающая история изменения денег (+$300 / -$2500)
	for i = #MoneyPopups, 1, -1 do
		local pop = MoneyPopups[i]
		local age = CurTime() - pop.time
		if age > 3.5 then
			table.remove(MoneyPopups, i)
		else
			local a = math.Clamp((3.5 - age) * 180, 0, 245)
			local isPos = pop.delta >= 0
			local sign = isPos and "+" or "-"
			local col = isPos and Color(95, 245, 105, a) or Color(255, 80, 70, a)
			local txt = string.format("%s$%s  %s", sign, string.Comma(math.abs(pop.delta)), pop.reason or "")
			draw.SimpleText(txt, "CSS_HUD_Small", w - margin - 4, cashY - math.floor(14 * s) - (i - 1) * math.floor(18 * s), col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	-- Патроны и силуэт текущего оружия CS:S
	local wep = ply:GetActiveWeapon()
	if IsValid(wep) then
		local clip = wep:Clip1()
		local ammoType = wep:GetPrimaryAmmoType()
		local reserve = (ammoType >= 0) and ply:GetAmmoCount(ammoType) or -1

		DrawFramedBox(ammoX, baseY, ammoW, boxH)

		-- Иконка текущего ствола шрифтом csd
		local iconLetter = wep.IconLetter or (CSS_CFG.ClassLookup[wep:GetClass()] and CSS_CFG.ClassLookup[wep:GetClass()].iconLetter)
		if iconLetter then
			draw.SimpleText(iconLetter, "CSS_Icons_HUD", ammoX + math.floor(48 * s), baseY + boxH * 0.60, Color(255, 176, 0, 195), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		if clip >= 0 then
			local clipCol = (clip == 0) and ColDanger or ColAmber
			draw.SimpleText(tostring(clip), "CSS_HUD_Digits", ammoX + ammoW - math.floor(78 * s), baseY + boxH * 0.50, clipCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			draw.SimpleText("|", "CSS_HUD_Large", ammoX + ammoW - math.floor(64 * s), baseY + boxH * 0.48, ColAmberDim, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			draw.SimpleText(tostring(math.max(0, reserve)), "CSS_HUD_Large", ammoX + ammoW - math.floor(14 * s), baseY + boxH * 0.52, ColAmber, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		elseif reserve >= 0 then
			draw.SimpleText("x " .. tostring(reserve), "CSS_HUD_Digits", ammoX + ammoW - math.floor(16 * s), baseY + boxH * 0.50, ColAmber, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText(wep:GetPrintName() or "ОРУЖИЕ", "CSS_HUD_Small", ammoX + ammoW - math.floor(14 * s), baseY + boxH * 0.50, ColAmber, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end

		-- Всплывающие уведомления о подобранных с земли патронах (+30 патр.) слева от блока патронов (не перекрывая блок денег!)
		for i = #AmmoPopups, 1, -1 do
			local pop = AmmoPopups[i]
			local age = CurTime() - pop.time
			if age > 2.6 then
				table.remove(AmmoPopups, i)
			else
				local a = math.Clamp((2.6 - age) * 200, 0, 245)
				local txt = string.format("+%d патр. (%s)", pop.amount, pop.label or "")
				draw.SimpleText(txt, "CSS_HUD_Small", ammoX - math.floor(12 * s), baseY + boxH * 0.50 - (i - 1) * math.floor(18 * s), Color(255, 215, 90, a), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			end
		end

		-- Подсказка активного режима стрельбы / прицела прямо под панелью патронов
		if wep.HasIronSights then
			local modeTag = wep:GetIronsights() and "[ПРИЦЕЛ ВКЛ]" or "[ПКМ] Прицел"
			if wep.HasSilencer then
				local silTxt = "  •  [E+R] Глушитель"
				if wep.GetPendingSilencer and wep:GetPendingSilencer() == 1 then
					silTxt = "  •  [НАКРУЧИВАЕТСЯ...]"
				elseif wep.GetPendingSilencer and wep:GetPendingSilencer() == 2 then
					silTxt = "  •  [СКРУЧИВАЕТСЯ...]"
				elseif wep:GetSilenced() then
					silTxt = "  •  [E+R] Глушитель: ВКЛ"
				end
				modeTag = modeTag .. silTxt
			elseif wep.HasBurst then
				modeTag = modeTag .. (wep:GetBurstMode() and "  •  [E+R] Очередь: 3 патр." or "  •  [E+R] Одиночный")
			end
			draw.SimpleText(modeTag, "CSS_HUD_Small", w - margin, h - math.floor(10 * s), Color(255, 215, 140, 205), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
	end

	-- 7. ЭФФЕКТ ОСЛЕПЛЕНИЯ ОТ СВЕТОШУМОВОЙ ГРАНАТЫ (FLASHBANG)
	if CurTime() < FlashState.endTime then
		local left = FlashState.endTime - CurTime()
		local frac = math.Clamp(left / FlashState.duration, 0, 1)
		local alpha = math.Clamp(frac * 1.65 * FlashState.peak * 255, 0, 255)
		surface.SetDrawColor(255, 255, 255, math.floor(alpha))
		surface.DrawRect(0, 0, w, h)
	end
end

-- Прибор ночного видения CS:S (клавиша N)
hook.Add("RenderScreenspaceEffects", "CSS_NightvisionShader", function()
	local ply = LocalPlayer()
	if not IsValid(ply) or not ply:Alive() then return end
	if not ply:GetNWBool("CSS_NVGActive", false) then return end

	DrawColorModify({
		["$pp_colour_addr"] = 0.0,
		["$pp_colour_addg"] = 0.16,
		["$pp_colour_addb"] = 0.02,
		["$pp_colour_brightness"] = 0.12,
		["$pp_colour_contrast"] = 1.25,
		["$pp_colour_colour"] = 0.35,
		["$pp_colour_mulr"] = 0,
		["$pp_colour_mulg"] = 1.2,
		["$pp_colour_mulb"] = 0,
	})

	local dlight = DynamicLight(ply:EntIndex())
	if dlight then
		dlight.pos = ply:EyePos()
		dlight.r = 40
		dlight.g = 220
		dlight.b = 60
		dlight.brightness = 2
		dlight.Decay = 1000
		dlight.Size = 950
		dlight.DieTime = CurTime() + 0.1
	end
end)
