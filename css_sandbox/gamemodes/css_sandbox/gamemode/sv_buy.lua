-- Серверная система закупки CS:S: меню B, автозакупка (F3), повторная закупка (F4) и закупка для ботов!

util.AddNetworkString("CSS_BuyItem")
util.AddNetworkString("CSS_BuyAmmo")
util.AddNetworkString("CSS_AutoBuy")
util.AddNetworkString("CSS_ReBuy")

function GM:CanPlayerBuyNow(ply, notify)
	if not IsValid(ply) or not ply:Alive() then return false end

	if ply:Team() == TEAM_SPECTATOR then
		if notify then ply:PrintMessage(HUD_PRINTCENTER, "Наблюдатели не могут закупаться!") end
		return false
	end

	if not self:IsPlayerInBuyZone(ply) then
		if notify then ply:PrintMessage(HUD_PRINTCENTER, "Вы находитесь вне зоны закупки!") end
		return false
	end

	if GetConVar("css_rounds_enabled"):GetBool() then
		local st = GetGlobalInt("CSS_RoundState", ROUND_WAITING)
		if st == ROUND_ACTIVE then
			local buyLimit = GetConVar("css_buytime"):GetFloat()
			local elapsed = CurTime() - GetGlobalFloat("CSS_RoundActiveStart", CurTime())
			if elapsed > buyLimit then
				if notify then
					ply:PrintMessage(HUD_PRINTCENTER, string.format("Время на закупку (%.0f сек) истекло!", buyLimit))
				end
				return false
			end
		end
	end

	return true
end

function GM:FindWeaponInCSSSlot(ply, slot)
	for _, wep in ipairs(ply:GetWeapons()) do
		if IsValid(wep) then
			local s = wep.CSSSlot or (CSS_CFG.ClassLookup[wep:GetClass()] and CSS_CFG.ClassLookup[wep:GetClass()].slot)
			if s == slot then
				return wep
			end
		end
	end
	return nil
end

function GM:PurchaseItem(ply, itemKey, silent)
	if not self:CanPlayerBuyNow(ply, not silent) then return false end

	local item = CSS_CFG.Items[itemKey]
	if not item then return false end

	-- Проверка доступности для команды T / CT (для Строителей доступно всё)
	local t = ply:Team()
	if (t == TEAM_TERRORIST or t == TEAM_CT) and item.teams and not item.teams[t] then
		if not silent then ply:PrintMessage(HUD_PRINTCENTER, "Это оружие недоступно для вашей команды!") end
		return false
	end

	local money = self:GetPlayerMoney(ply)
	local price = item.price or 0

	-- Особая логика снаряжения CS:S (Броня, Шлем, Дефьюзер, ПНВ)
	if item.isEquipment then
		local curKevlar = self:GetPlayerKevlar(ply)
		if item.id == "kevlar" then
			if curKevlar >= 100 then
				if not silent then ply:PrintMessage(HUD_PRINTCENTER, "У вас уже есть полный бронежилет!") end
				return false
			end
			if money < price then
				if not silent then ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!") end
				return false
			end
			self:AddPlayerMoney(ply, -price, "Kevlar")
			self:SetPlayerKevlar(ply, 100)
			ply:EmitSound("items/ammopickup.wav", 70, 100)
			return true

		elseif item.id == "assaultsuit" then
			local hasHelmet = ply:GetNWBool("CSS_HasHelmet", false)
			if curKevlar >= 100 and hasHelmet then
				if not silent then ply:PrintMessage(HUD_PRINTCENTER, "У вас уже есть бронежилет и шлем!") end
				return false
			end
			-- В CS:S если броня уже 100%, докупка шлема стоит всего $350!
			local actualPrice = (curKevlar >= 100 and not hasHelmet) and 350 or price
			if money < actualPrice then
				if not silent then ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!") end
				return false
			end
			self:AddPlayerMoney(ply, -actualPrice, "Kevlar + Helmet")
			self:SetPlayerKevlar(ply, 100)
			ply:SetNWBool("CSS_HasHelmet", true)
			ply:EmitSound("items/ammopickup.wav", 70, 100)
			return true

		elseif item.id == "defuser" then
			if ply:GetNWBool("CSS_HasDefuser", false) then
				if not silent then ply:PrintMessage(HUD_PRINTCENTER, "У вас уже есть набор сапёра!") end
				return false
			end
			if money < price then
				if not silent then ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!") end
				return false
			end
			self:AddPlayerMoney(ply, -price, "Defuse Kit")
			ply:SetNWBool("CSS_HasDefuser", true)
			ply:EmitSound("items/itempickup.wav", 70, 100)
			return true

		elseif item.id == "nvg" then
			if ply:GetNWBool("CSS_HasNVG", false) then
				if not silent then ply:PrintMessage(HUD_PRINTCENTER, "У вас уже есть ПНВ (клавиша N)!") end
				return false
			end
			if money < price then
				if not silent then ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!") end
				return false
			end
			self:AddPlayerMoney(ply, -price, "Nightvision")
			ply:SetNWBool("CSS_HasNVG", true)
			ply:EmitSound("items/nvg_on.wav", 70, 100)
			return true
		end
	end

	-- Гранаты CS:S (лимит: 1 HE, 2 Flashbang, 1 Smoke)
	if item.slot == CSS_SLOT_GRENADE then
		local curCount = ply:GetAmmoCount(item.ammo)
		local maxCarry = item.maxCarry or 1
		if curCount >= maxCarry then
			if not silent then ply:PrintMessage(HUD_PRINTCENTER, "Вы не можете нести больше гранат этого типа!") end
			return false
		end
		if money < price then
			if not silent then ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!") end
			return false
		end
		self:AddPlayerMoney(ply, -price, item.short)
		if not ply:HasWeapon(item.class) then
			ply:Give(item.class, true)
		end
		ply:GiveAmmo(1, item.ammo, false)
		return true
	end

	-- Огнестрельное оружие (Слот 1 / Слот 2)
	if ply:HasWeapon(item.class) then
		if not silent then ply:PrintMessage(HUD_PRINTCENTER, "У вас уже есть это оружие!") end
		return false
	end

	if money < price then
		if not silent then ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств!") end
		return false
	end

	-- Выбрасываем текущее оружие в этом слоте на землю, как в CS:S!
	if item.slot == CSS_SLOT_PRIMARY or item.slot == CSS_SLOT_SECONDARY then
		local existing = self:FindWeaponInCSSSlot(ply, item.slot)
		if IsValid(existing) then
			self:DropCSSWeapon(ply, existing)
		end
	end

	self:AddPlayerMoney(ply, -price, item.short)
	local newWep = ply:Give(item.class)
	if IsValid(newWep) and item.ammo and CSS_CFG.AmmoTypes[item.ammo] then
		-- В CS:S после обновления Source оружие закупается сразу с полным боезапасом
		local maxReserve = CSS_CFG.AmmoTypes[item.ammo].max
		ply:SetAmmo(maxReserve, item.ammo)
	end
	ply:SelectWeapon(item.class)

	-- Запоминаем для повторной закупки F4
	ply.LastBoughtHistory = ply.LastBoughtHistory or {}
	if item.slot == CSS_SLOT_PRIMARY then
		ply.LastBoughtHistory.primary = itemKey
	elseif item.slot == CSS_SLOT_SECONDARY then
		ply.LastBoughtHistory.secondary = itemKey
	end

	return true
end

function GM:PurchaseAmmoForSlot(ply, slot)
	if not self:CanPlayerBuyNow(ply, true) then return false end
	local wep = self:FindWeaponInCSSSlot(ply, slot)
	if not IsValid(wep) or not wep.Primary or not wep.Primary.Ammo then return false end

	local ammoType = wep.Primary.Ammo
	local ammoInfo = CSS_CFG.AmmoTypes[ammoType]
	if not ammoInfo then return false end

	local cur = ply:GetAmmoCount(ammoType)
	if cur >= ammoInfo.max then
		ply:PrintMessage(HUD_PRINTCENTER, "Боезапас уже полон!")
		return false
	end

	if self:GetPlayerMoney(ply) < ammoInfo.price then
		ply:PrintMessage(HUD_PRINTCENTER, "Недостаточно средств на патроны!")
		return false
	end

	self:AddPlayerMoney(ply, -ammoInfo.price, "Патроны")
	local giveAmt = math.min(ammoInfo.box, ammoInfo.max - cur)
	ply:GiveAmmo(giveAmt, ammoType, false)
	return true
end

function GM:PerformAutoBuy(ply)
	if not self:CanPlayerBuyNow(ply, true) then return end

	local t = ply:Team()
	local money = self:GetPlayerMoney(ply)
	local primOrder

	if ply:IsBot() then
		-- Разнообразные закупки ботов в зависимости от экономики, как в настоящей CS:S!
		local roll = math.random()
		if money >= 5500 and roll < 0.22 then
			primOrder = { "awp", (t == TEAM_CT) and "m4a1" or "ak47" }
		elseif money >= 4400 and roll < 0.42 then
			primOrder = (t == TEAM_CT)
				and { "aug", "m4a1", "famas" }
				or  { "sg552", "ak47", "galil" }
		elseif money >= 3200 and roll < 0.20 then
			primOrder = { "p90", "xm1014", "ump45", "mp5" }
		else
			primOrder = (t == TEAM_CT)
				and { "m4a1", "famas", "p90", "ump45", "mp5", "tmp" }
				or  { "ak47", "galil", "p90", "ump45", "mp5", "mac10" }
		end
	else
		primOrder = (t == TEAM_CT)
			and { "m4a1", "famas", "mp5", "tmp" }
			or  { "ak47", "galil", "mp5", "mac10" }
	end

	self:PurchaseItem(ply, "assaultsuit", true)
	self:PurchaseItem(ply, "kevlar", true)

	if not IsValid(self:FindWeaponInCSSSlot(ply, CSS_SLOT_PRIMARY)) then
		for _, k in ipairs(primOrder) do
			if self:PurchaseItem(ply, k, true) then break end
		end
	end

	-- На пистолетке или при хорошем балансе боты докупают Deagle / Five-SeveN / Dual Elites
	if ply:IsBot() and not IsValid(self:FindWeaponInCSSSlot(ply, CSS_SLOT_PRIMARY)) and self:GetPlayerMoney(ply) >= 650 and math.random() < 0.45 then
		local pistols = (t == TEAM_CT) and { "deagle", "fiveseven", "p228" } or { "deagle", "elite", "p228" }
		self:PurchaseItem(ply, pistols[math.random(#pistols)], true)
	end

	if t == TEAM_CT then
		self:PurchaseItem(ply, "defuser", true)
	end
	self:PurchaseItem(ply, "hegrenade", true)
	self:PurchaseItem(ply, "flashbang", true)

	-- 50% ботов Спецназа надевают глушитель на M4A1 / USP!
	if ply:IsBot() and math.random() < 0.5 then
		for _, w in ipairs(ply:GetWeapons()) do
			if IsValid(w) and w.HasSilencer and w.SetSilenced then
				w:SetSilenced(true)
				if w.UpdateSilencerWorldModel then w:UpdateSilencerWorldModel() end
			end
		end
	end
end

function GM:PerformReBuy(ply)
	if not self:CanPlayerBuyNow(ply, true) then return end
	local hist = ply.LastBoughtHistory
	if not hist then
		self:PerformAutoBuy(ply)
		return
	end
	self:PurchaseItem(ply, "assaultsuit", true)
	self:PurchaseItem(ply, "kevlar", true)
	if hist.primary then self:PurchaseItem(ply, hist.primary, true) end
	if hist.secondary then self:PurchaseItem(ply, hist.secondary, true) end
	if ply:Team() == TEAM_CT then self:PurchaseItem(ply, "defuser", true) end
	self:PurchaseItem(ply, "hegrenade", true)
	self:PurchaseItem(ply, "flashbang", true)
	self:PurchaseItem(ply, "smokegrenade", true)
end

net.Receive("CSS_BuyItem", function(_, ply)
	local key = net.ReadString()
	GAMEMODE:PurchaseItem(ply, key, false)
end)

net.Receive("CSS_BuyAmmo", function(_, ply)
	local slot = net.ReadUInt(4)
	GAMEMODE:PurchaseAmmoForSlot(ply, slot)
end)

net.Receive("CSS_AutoBuy", function(_, ply)
	GAMEMODE:PerformAutoBuy(ply)
end)

net.Receive("CSS_ReBuy", function(_, ply)
	GAMEMODE:PerformReBuy(ply)
end)
