-- Экономика Counter-Strike: Source ($800 старт, $16000 лимит, бонусы за серию поражений)

util.AddNetworkString("CSS_MoneyDelta")

GM.LossStreak = {
	[TEAM_TERRORIST] = 0,
	[TEAM_CT]        = 0,
}

function GM:GetPlayerMoney(ply)
	if not IsValid(ply) then return 0 end
	return ply:GetNWInt("CSS_Money", GetConVar("css_startmoney"):GetInt())
end

function GM:SetPlayerMoney(ply, amount)
	if not IsValid(ply) then return end
	local maxMoney = math.max(1000, GetConVar("css_maxmoney"):GetInt())
	local clamped = math.Clamp(math.floor(amount), 0, maxMoney)
	ply:SetNWInt("CSS_Money", clamped)
end

function GM:AddPlayerMoney(ply, delta, reason)
	if not IsValid(ply) then return end
	delta = math.floor(delta)
	if delta == 0 then return end

	local old = self:GetPlayerMoney(ply)
	self:SetPlayerMoney(ply, old + delta)
	local actual = self:GetPlayerMoney(ply) - old

	net.Start("CSS_MoneyDelta")
		net.WriteInt(delta, 16)
		net.WriteString(reason or "")
	net.Send(ply)

	return actual
end

function GM:RewardTeam(teamID, amount, reason, excludeTimeoutSavedTs)
	for _, ply in ipairs(team.GetPlayers(teamID)) do
		if IsValid(ply) then
			if excludeTimeoutSavedTs and ply:Alive() then
				net.Start("CSS_MoneyDelta")
					net.WriteInt(0, 16)
					net.WriteString("Время вышло: $0 за выживание T")
				net.Send(ply)
			else
				self:AddPlayerMoney(ply, amount, reason)
			end
		end
	end
end

function GM:PayRoundEndEconomy(winnerTeam, winReason)
	-- Начисление по правилам CS:S:
	-- Лузстрик: $1400 -> $1900 -> $2400 -> $2900 -> $3400
	if winnerTeam == TEAM_TERRORIST then
		self.LossStreak[TEAM_TERRORIST] = 0
		self.LossStreak[TEAM_CT] = math.min(4, (self.LossStreak[TEAM_CT] or 0) + 1)

		local winBonus = (winReason == "bomb_exploded") and 3500 or 3250
		local loseBonus = 1400 + self.LossStreak[TEAM_CT] * 500

		self:RewardTeam(TEAM_TERRORIST, winBonus, "Победа в раунде")
		self:RewardTeam(TEAM_CT, loseBonus, "Бонус за раунд")
	elseif winnerTeam == TEAM_CT then
		self.LossStreak[TEAM_CT] = 0
		self.LossStreak[TEAM_TERRORIST] = math.min(4, (self.LossStreak[TEAM_TERRORIST] or 0) + 1)

		local winBonus = 3250
		local loseBonus = 1400 + self.LossStreak[TEAM_TERRORIST] * 500
		local savedPenalty = (winReason == "time_expired_de")

		self:RewardTeam(TEAM_CT, winBonus, "Победа в раунде")
		self:RewardTeam(TEAM_TERRORIST, loseBonus, "Бонус за раунд", savedPenalty)
	end
end
