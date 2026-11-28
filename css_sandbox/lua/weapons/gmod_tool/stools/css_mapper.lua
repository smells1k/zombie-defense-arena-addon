TOOL.Category   = "Counter-Strike: Source"
TOOL.Name       = "#tool.css_mapper.name"
TOOL.Command    = nil
TOOL.ConfigName = ""

TOOL.ClientConVar["mode"]   = "spawn_t"
TOOL.ClientConVar["site"]   = "A"
TOOL.ClientConVar["radius"] = "200"

if CLIENT then
	language.Add("tool.css_mapper.name", "Разметка карты CS:S")
	language.Add("tool.css_mapper.desc", "Ставит спавны T/CT, пленты A/B и заложников на любой Sandbox-карте")
	language.Add("tool.css_mapper.0", "ЛКМ: Поставить маркер | ПКМ: Удалить ближайший | R: Сохранить разметку карты")
end

local ModeToClass = {
	spawn_t  = "ent_css_spawn_t",
	spawn_ct = "ent_css_spawn_ct",
	bombsite = "ent_css_bombsite",
	hostage  = "ent_css_hostage",
}

function TOOL:LeftClick(trace)
	if not trace.HitPos then return false end
	if CLIENT then return true end

	local ply = self:GetOwner()
	if not IsValid(ply) or not ply:IsAdmin() then
		if IsValid(ply) then ply:PrintMessage(HUD_PRINTTALK, "[CS:S] Только администратор может размечать карту.") end
		return false
	end

	local mode = self:GetClientInfo("mode")
	local cls = ModeToClass[mode] or "ent_css_spawn_t"

	local ent = ents.Create(cls)
	if not IsValid(ent) then return false end

	ent:SetPos(trace.HitPos + Vector(0, 0, 2))
	ent:SetAngles(Angle(0, ply:EyeAngles().y, 0))
	ent:Spawn()
	ent:Activate()
	if cls == "ent_css_bombsite" then
		local site = self:GetClientInfo("site")
		if site ~= "B" then site = "A" end
		ent:SetSiteName(site)
		ent:SetSiteRadius(math.Clamp(self:GetClientNumber("radius", 200), 80, 600))
	end

	undo.Create("CS:S Маркер")
		undo.AddEntity(ent)
		undo.SetPlayer(ply)
	undo.Finish()

	return true
end

function TOOL:RightClick(trace)
	if not trace.HitPos then return false end
	if CLIENT then return true end

	local ply = self:GetOwner()
	if not IsValid(ply) or not ply:IsAdmin() then return false end

	local best, bestDist = nil, 140 * 140
	for _, ent in ipairs(ents.FindInSphere(trace.HitPos, 140)) do
		local c = ent:GetClass()
		if c == "ent_css_spawn_t" or c == "ent_css_spawn_ct" or c == "ent_css_bombsite" or c == "ent_css_hostage" then
			local d = ent:GetPos():DistToSqr(trace.HitPos)
			if d < bestDist then
				best, bestDist = ent, d
			end
		end
	end

	if IsValid(best) then
		best:Remove()
		return true
	end
	return false
end

function TOOL:Reload(trace)
	if CLIENT then return true end
	local ply = self:GetOwner()
	if not IsValid(ply) or not ply:IsAdmin() then return false end

	if GAMEMODE and GAMEMODE.SaveCustomMapLayout then
		local count = GAMEMODE:SaveCustomMapLayout()
		ply:PrintMessage(HUD_PRINTTALK, string.format("[CS:S] Разметка для карты %s сохранена (%d объектов)!", game.GetMap(), count))
		return true
	end
	return false
end

function TOOL.BuildCPanel(panel)
	panel:AddControl("Header", {
		Description = "Превращает любую Sandbox-карту (например gm_construct или вашу постройку) в полноценную карту CS:S с раундами и бомбой!"
	})

	local combo = panel:ComboBox("Тип объекта:", "css_mapper_mode")
	combo:AddChoice("Спавн Террористов (T)", "spawn_t", true)
	combo:AddChoice("Спавн Спецназа (CT)", "spawn_ct")
	combo:AddChoice("Точка закладки бомбы (Плент)", "bombsite")
	combo:AddChoice("Заложник CS:S", "hostage")

	local siteCombo = panel:ComboBox("Буква плента:", "css_mapper_site")
	siteCombo:AddChoice("Плент A", "A", true)
	siteCombo:AddChoice("Плент B", "B")

	panel:NumSlider("Радиус плента", "css_mapper_radius", 80, 600, 0)
end
