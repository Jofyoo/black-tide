-- Etat central du serveur : donnees joueurs, ressources, economy, sauvegarde.
-- Module require oleh les autres scripts serveur.
local GameState = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Config"))
GameState.Config = Config

GameState.Data = {}      -- [Player] -> table de donnees
GameState.Combats = {}   -- [Player] -> etat du combat en cours
GameState.ForcePort = {} -- [Player] -> retour force au port demande
GameState.World = nil    -- renseigne par MapBuilder
GameState.Weather = {
	WindDirection = Vector3.new(1, 0, 0),
	FavorableUntil = 0,
	TempestUntil = 0,
	CalmUntil = 0,
	Drift = Vector3.new(0, 0, 0),
}

-- RemoteEvents repartis dans ReplicatedStorage.Remotes
local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = ReplicatedStorage
end
GameState.Remotes = {}
local remoteNames = { "BoatInput", "ShopAction", "OpenShop", "CombatStart", "CombatShot", "CombatResult", "CombatEnd" }
for _, name in ipairs(remoteNames) do
	local r = remotesFolder:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
	end
	GameState.Remotes[name] = r
end

-- Valeurs globales reparties dans ReplicatedStorage.Values
local valuesFolder = ReplicatedStorage:FindFirstChild("Values")
if not valuesFolder then
	valuesFolder = Instance.new("Folder")
	valuesFolder.Name = "Values"
	valuesFolder.Parent = ReplicatedStorage
end
local weatherValue = valuesFolder:FindFirstChild("Weather")
if not weatherValue then
	weatherValue = Instance.new("StringValue")
	weatherValue.Name = "Weather"
	weatherValue.Parent = valuesFolder
end
weatherValue.Value = ""
GameState.Values = { Weather = weatherValue }

function GameState.WaitForWorld()
	while not GameState.World do
		task.wait(0.1)
	end
	return GameState.World
end

-- Deplace tout le character en bloc en conservant la formation des parts.
function GameState.MoveCharacter(char, newRootCF)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local delta = newRootCF * hrp.CFrame:Inverse()
	for _, part in ipairs(char:GetChildren()) do
		if part:IsA("BasePart") then
			part.CFrame = delta * part.CFrame
		end
	end
end

function GameState.SetCharacterAnchored(char, anchored)
	for _, part in ipairs(char:GetChildren()) do
		if part:IsA("BasePart") then
			part.Anchored = anchored
		end
	end
end

function GameState.NewData()
	return {
		Or = Config.StartingOr,
		Renom = 0,
		Upgrades = { Voiles = 0, Canons = 0, Coque = 0, Cale = 0 },
		Inventory = {},
		Crew = {},
		Hull = Config.BaseHull,
		CrewCap = Config.BaseCrewCap,
		AtHelm = false,
		InCombat = false,
		Loaded = false,
		NoticeId = 0,
		OriginalWalkSpeed = 16,
		OriginalJumpPower = 50,
	}
end

function GameState.Level(data)
	return 1 + math.floor(data.Renom / 100)
end

function GameState.MaxHull(data)
	return Config.BaseHull + data.Upgrades.Coque * Config.HullPerCoque
end

function GameState.CaleCapacity(data)
	return Config.BaseCale + data.Upgrades.Cale * Config.CalePerLevel
end

function GameState.CrewCount(data, roleName)
	local n = 0
	for _, member in ipairs(data.Crew) do
		if member.Name == roleName then
			n = n + 1
		end
	end
	return n
end

function GameState.CrewText(data)
	if #data.Crew == 0 then
		return "Aucun"
	end
	local parts = {}
	for _, m in ipairs(data.Crew) do
		table.insert(parts, m.Name)
	end
	return table.concat(parts, ", ")
end

-- Repercute toutes les donnees dans les attributs du joueur (lus par le HUD).
function GameState.Refresh(player)
	local data = GameState.Data[player]
	if not data then
		return
	end
	player:SetAttribute("Or", data.Or)
	player:SetAttribute("Renom", data.Renom)
	player:SetAttribute("Niveau", GameState.Level(data))
	player:SetAttribute("Coque", data.Hull)
	player:SetAttribute("CoqueMax", GameState.MaxHull(data))
	player:SetAttribute("Butin", #data.Inventory .. "/" .. GameState.CaleCapacity(data))
	player:SetAttribute("Crew", GameState.CrewText(data))
	player:SetAttribute("CrewCap", data.CrewCap)
	player:SetAttribute("UpVoiles", data.Upgrades.Voiles)
	player:SetAttribute("UpCanons", data.Upgrades.Canons)
	player:SetAttribute("UpCoque", data.Upgrades.Coque)
	player:SetAttribute("UpCale", data.Upgrades.Cale)
	player:SetAttribute("AtHelm", data.AtHelm)
	player:SetAttribute("InCombat", data.InCombat)
end

function GameState.Notice(player, text)
	local data = GameState.Data[player]
	if not data then
		return
	end
	data.NoticeId = data.NoticeId + 1
	player:SetAttribute("NoticeId", data.NoticeId)
	player:SetAttribute("NoticeText", text)
end

function GameState.GetData(player)
	return GameState.Data[player]
end

function GameState.AddOr(player, amount)
	local data = GameState.Data[player]
	if not data then
		return
	end
	data.Or = data.Or + amount
	GameState.Refresh(player)
end

function GameState.AddRenom(player, amount)
	local data = GameState.Data[player]
	if not data then
		return
	end
	data.Renom = data.Renom + amount
	GameState.Refresh(player)
end

function GameState.DamageHull(player, amount)
	local data = GameState.Data[player]
	if not data then
		return
	end
	data.Hull = math.max(0, data.Hull - amount)
	GameState.Refresh(player)
end

function GameState.HealHull(player, amount)
	local data = GameState.Data[player]
	if not data then
		return
	end
	data.Hull = math.min(GameState.MaxHull(data), data.Hull + amount)
	GameState.Refresh(player)
end

function GameState.IsNearPort(player, radius)
	radius = radius or 120
	local char = player.Character
	if not char then
		return false
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return false
	end
	return (hrp.Position - Config.PortPosition).Magnitude <= radius
end

function GameState.RollRarity()
	local total = 0
	for _, r in ipairs(Config.Rarities) do
		total = total + r.Weight
	end
	local roll = math.random(total)
	local acc = 0
	for _, r in ipairs(Config.Rarities) do
		acc = acc + r.Weight
		if roll <= acc then
			return r
		end
	end
	return Config.Rarities[1]
end

function GameState.RarityRank(name)
	for i, r in ipairs(Config.Rarities) do
		if r.Name == name then
			return i
		end
	end
	return 1
end

function GameState.AddLoot(player, rarity)
	local data = GameState.Data[player]
	if not data then
		return false
	end
	if #data.Inventory >= GameState.CaleCapacity(data) then
		GameState.Notice(player, "Cale pleine ! Vends ton butin au port.")
		return false
	end
	table.insert(data.Inventory, { Name = rarity.Name, Value = rarity.Value })
	GameState.Refresh(player)
	return true
end

function GameState.BuyUpgrade(player, branch)
	local data = GameState.Data[player]
	if not data then
		return
	end
	if not GameState.IsNearPort(player) then
		GameState.Notice(player, "Approche le Quarter-maitre au port.")
		return
	end
	local valid = false
	for _, b in ipairs(Config.Branches) do
		if b == branch then
			valid = true
		end
	end
	if not valid then
		return
	end
	local level = data.Upgrades[branch]
	if level >= Config.MaxUpgradeLevel then
		GameState.Notice(player, branch .. " est deja au niveau max.")
		return
	end
	local cost = Config.UpgradeCost(level)
	if data.Or < cost then
		GameState.Notice(player, "Pas assez d'or : " .. cost .. " necessaires.")
		return
	end
	data.Or = data.Or - cost
	data.Upgrades[branch] = level + 1
	if branch == "Coque" then
		data.Hull = data.Hull + Config.HullPerCoque
	end
	GameState.Refresh(player)
	GameState.Notice(player, branch .. " niveau " .. (level + 1) .. " ! (-" .. cost .. " or)")
end

function GameState.SellLoot(player)
	local data = GameState.Data[player]
	if not data then
		return
	end
	if not GameState.IsNearPort(player) then
		GameState.Notice(player, "Approche le Quarter-maitre au port.")
		return
	end
	if #data.Inventory == 0 then
		GameState.Notice(player, "Ton butin est vide.")
		return
	end
	local total = 0
	for _, item in ipairs(data.Inventory) do
		total = total + item.Value
	end
	total = math.floor(total * (1 + 0.15 * GameState.CrewCount(data, "Second")))
	local count = #data.Inventory
	data.Inventory = {}
	data.Or = data.Or + total
	data.Renom = data.Renom + count * 2
	GameState.Refresh(player)
	GameState.Notice(player, "Butin vendu : +" .. total .. " or !")
end

function GameState.Repair(player)
	local data = GameState.Data[player]
	if not data then
		return
	end
	if not GameState.IsNearPort(player) then
		GameState.Notice(player, "Approche le Quarter-maitre au port.")
		return
	end
	local maxHull = GameState.MaxHull(data)
	if data.Hull >= maxHull then
		GameState.Notice(player, "La coque est deja reparee.")
		return
	end
	local cost = math.ceil((maxHull - data.Hull) * 2)
	if data.Or < cost then
		GameState.Notice(player, "Reparation : " .. cost .. " or necessaires.")
		return
	end
	data.Or = data.Or - cost
	data.Hull = maxHull
	GameState.Refresh(player)
	GameState.Notice(player, "Coque reparee (-" .. cost .. " or).")
end

function GameState.BuyCrewCapacity(player)
	local data = GameState.Data[player]
	if not data then
		return
	end
	if not GameState.IsNearPort(player) then
		GameState.Notice(player, "Approche le Quarter-maitre au port.")
		return
	end
	if data.Or < Config.CrewCapCost then
		GameState.Notice(player, "Pas assez d'or : " .. Config.CrewCapCost .. " necessaires.")
		return
	end
	data.Or = data.Or - Config.CrewCapCost
	data.CrewCap = data.CrewCap + 2
	GameState.Refresh(player)
	GameState.Notice(player, "Capacite equipage : " .. data.CrewCap .. " !")
end

function GameState.Recruit(player)
	local data = GameState.Data[player]
	if not data then
		return
	end
	if not GameState.IsNearPort(player) then
		GameState.Notice(player, "Approche le Recruteur au port.")
		return
	end
	if #data.Crew >= data.CrewCap then
		GameState.Notice(player, "Equipage au complet ! Achiete +2 places au comptoir.")
		return
	end
	if data.Or < Config.RecruitCost then
		GameState.Notice(player, "Pas assez d'or : " .. Config.RecruitCost .. " necessaires.")
		return
	end
	data.Or = data.Or - Config.RecruitCost
	local role = Config.CrewRoles[math.random(#Config.CrewRoles)]
	table.insert(data.Crew, { Name = role.Name })
	GameState.Refresh(player)
	GameState.Notice(player, "Recrue : " .. role.Name .. " ! " .. role.Description)
end

-- Sauvegarde / chargement
local store = DataStoreService:GetDataStore("BlackTide_v1")

function GameState.SavePlayer(player)
	local data = GameState.Data[player]
	if not data or not data.Loaded then
		return
	end
	local tbl = {
		Or = data.Or,
		Renom = data.Renom,
		Upgrades = data.Upgrades,
		Inventory = data.Inventory,
		Crew = data.Crew,
		Hull = data.Hull,
		CrewCap = data.CrewCap,
	}
	local ok, err = pcall(function()
		store:SetAsync(tostring(player.UserId), tbl)
	end)
	if not ok then
		warn("BlackTide save failed: " .. tostring(err))
	end
end

function GameState.LoadPlayer(player)
	local data = GameState.Data[player]
	if not data then
		return
	end
	local ok, result = pcall(function()
		return store:GetAsync(tostring(player.UserId))
	end)
	if ok and type(result) == "table" then
		data.Or = result.Or or Config.StartingOr
		data.Renom = result.Renom or 0
		data.Upgrades = result.Upgrades or data.Upgrades
		data.Inventory = result.Inventory or {}
		data.Crew = result.Crew or {}
		data.Hull = result.Hull or Config.BaseHull
		data.CrewCap = result.CrewCap or Config.BaseCrewCap
	end
	data.Loaded = true
	GameState.Refresh(player)
end

Players.PlayerAdded:Connect(function(player)
	local data = GameState.NewData()
	GameState.Data[player] = data
	GameState.Refresh(player)

	player.CharacterAdded:Connect(function(char)
		task.wait(0.5)
		local d = GameState.Data[player]
		if d and not d.AtHelm then
			GameState.MoveCharacter(char, Config.SpawnCFrame)
		end
	end)

	task.spawn(function()
		GameState.LoadPlayer(player)
	end)

	player.PlayerRemoving:Connect(function()
		GameState.SavePlayer(player)
		GameState.Data[player] = nil
		GameState.Combats[player] = nil
		GameState.ForcePort[player] = nil
	end)
end)

-- Actions du shop (validees cote serveur, proximity au port obligatoire).
GameState.Remotes.ShopAction.OnServerEvent:Connect(function(player, action)
	if type(action) ~= "string" then
		return
	end
	if action == "SellLoot" then
		GameState.SellLoot(player)
	elseif action == "Repair" then
		GameState.Repair(player)
	elseif action == "BuyCrewCap" then
		GameState.BuyCrewCapacity(player)
	elseif string.sub(action, 1, 8) == "Upgrade:" then
		GameState.BuyUpgrade(player, string.sub(action, 9))
	end
end)

-- Boucle globale : noyade, reparation moussaillon, auto-save.
task.spawn(function()
	local tick = 0
	while true do
		task.wait(1)
		tick = tick + 1
		for player, data in pairs(GameState.Data) do
			if not data.AtHelm then
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if hrp and hrp.Position.Y < -8 then
					GameState.MoveCharacter(char, Config.SpawnCFrame)
					GameState.DamageHull(player, 5)
					GameState.Notice(player, "Tu as failli noyer !")
				end
			end
			if tick % 5 == 0 then
				local moussaillon = GameState.CrewCount(data, "Moussaillon")
				if moussaillon > 0 and data.Hull < GameState.MaxHull(data) then
					data.Hull = math.min(GameState.MaxHull(data), data.Hull + moussaillon)
					GameState.Refresh(player)
				end
			end
		end
		if tick % 30 == 0 then
			for player, _ in pairs(GameState.Data) do
				GameState.SavePlayer(player)
			end
		end
	end
end)

game:BindToClose(function()
	for player, _ in pairs(GameState.Data) do
		GameState.SavePlayer(player)
	end
end)

print("Black Tide : GameState charge.")
return GameState
