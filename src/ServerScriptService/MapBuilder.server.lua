-- Construction de la map : ocean, port, PNJ, bateau joueur, iles, ennemis.
local GameState = require(script.Parent:WaitForChild("GameState"))
local Config = GameState.Config

local Workspace = game:GetService("Workspace")
assert(Workspace, "Black Tide : Workspace introuvable dans la place")

local function newPart(name, size, position, color, parent, collide)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Anchored = true
	p.CanCollide = collide == true
	p.Parent = parent or Workspace
	p.Position = position
	return p
end

-- Cree une part d'un modele de bateau a partir d'un CFrame de reference.
local function boatPart(model, refCF, name, size, relPos, color)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.Parent = model
	p.CFrame = refCF * CFrame.new(relPos)
	return p
end

local function createNPC(name, basePosition, promptText)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = Workspace
	local torso = newPart(name .. "Torso", Vector3.new(2, 3, 1), basePosition + Vector3.new(0, 1.5, 0), Color3.fromRGB(40, 60, 120), model, false)
	local head = newPart(name .. "Head", Vector3.new(1.2, 1.2, 1.2), basePosition + Vector3.new(0, 3.6, 0), Color3.fromRGB(220, 180, 150), model, false)

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 140, 0, 30)
	bb.StudsOffset = Vector3.new(0, 2, 0)
	bb.Parent = head
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = name
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextScaled = true
	lbl.Parent = bb

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = promptText
	prompt.ObjectText = name
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso
	return prompt
end

local world = { DigSpots = {}, Islands = {} }

-- Ocean (non collision : un joueur qui tombe a la mer est respawne au port).
local ocean = newPart("Ocean", Vector3.new(4000, 10, 4000), Vector3.new(0, -5, 0), Color3.fromRGB(30, 90, 160), Workspace, false)
ocean.Material = Enum.Material.Slate

-- Port
newPart("Quai", Vector3.new(60, 4, 20), Vector3.new(0, 2, 0), Color3.fromRGB(150, 110, 70), Workspace, true)
newPart("Entrepot", Vector3.new(12, 8, 10), Vector3.new(0, 8, -14), Color3.fromRGB(120, 90, 60), Workspace, false)
world.ShopPrompt = createNPC("Quarter-maitre", Vector3.new(-15, 4, -5), "Commerce")
world.RecruitPrompt = createNPC("Recruteur", Vector3.new(15, 4, -5), "Recruter")

-- Bateau du joueur. LookVector pointe vers +Z (au large, hors du port).
local boatCF = CFrame.lookAt(Config.BoatSpawn, Config.BoatSpawn + Vector3.new(0, 0, 1))
local boat = Instance.new("Model")
boat.Name = "Bateau"
boat.Parent = Workspace
local hull = boatPart(boat, boatCF, "Hull", Vector3.new(6, 2, 12), Vector3.new(0, 0, 0), Color3.fromRGB(90, 60, 30))
boatPart(boat, boatCF, "Pont", Vector3.new(6.4, 0.4, 12.4), Vector3.new(0, 1.2, 0), Color3.fromRGB(150, 110, 70))
boatPart(boat, boatCF, "Cabin", Vector3.new(4, 2.5, 4), Vector3.new(0, 2.65, -3.5), Color3.fromRGB(110, 75, 40))
boatPart(boat, boatCF, "Mast", Vector3.new(0.5, 10, 0.5), Vector3.new(0, 6.4, 1), Color3.fromRGB(110, 80, 45))
boatPart(boat, boatCF, "Voile", Vector3.new(0.3, 6, 5), Vector3.new(0, 7, 3.6), Color3.fromRGB(230, 230, 220))
boat.PrimaryPart = hull
world.Boat = boat

-- Iles
for _, info in ipairs(Config.Islands) do
	local pos = info.Position
	local islandModel = Instance.new("Model")
	islandModel.Name = info.Name
	islandModel.Parent = Workspace

	newPart(info.Name .. "Sable", Vector3.new(160, 6, 160), pos, Color3.fromRGB(230, 210, 150), islandModel, true)

	for _ = 1, 4 do
		local offset = Vector3.new(math.random(-60, 60), 0, math.random(-60, 60))
		local base = pos + offset + Vector3.new(0, 3, 0)
		newPart("Tronc", Vector3.new(1, 10, 1), base + Vector3.new(0, 5, 0), Color3.fromRGB(120, 90, 50), islandModel, false)
		newPart("Feuilles", Vector3.new(6, 2, 6), base + Vector3.new(0, 10, 0), Color3.fromRGB(40, 140, 60), islandModel, false)
	end

	if info.Type == "Tresor" then
		for _ = 1, 5 do
			local offset = Vector3.new(math.random(-55, 55), 0, math.random(-55, 55))
			local spot = newPart("PointFouille", Vector3.new(3, 0.6, 3), pos + offset + Vector3.new(0, 3.3, 0), Color3.fromRGB(160, 130, 90), islandModel, false)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Fouiller"
			prompt.ObjectText = "Point de fouille"
			prompt.MaxActivationDistance = 8
			prompt.RequiresLineOfSight = false
			prompt.Parent = spot
			table.insert(world.DigSpots, prompt)
		end
	elseif info.Type == "Fort" then
		for i = 1, 4 do
			local angle = (i - 1) * math.pi / 2
			local wallPos = pos + Vector3.new(math.cos(angle) * 40, 6, math.sin(angle) * 40)
			newPart("Mur", Vector3.new(30, 6, 4), wallPos, Color3.fromRGB(130, 130, 130), islandModel, false)
		end
		-- Vaisseau ennemi dans l'eau, a cote de l'ile.
		local shipCF = CFrame.lookAt(pos + Vector3.new(0, 1, 140), pos + Vector3.new(0, 1, 140) + Vector3.new(0, 0, 1))
		local enemy = Instance.new("Model")
		enemy.Name = "VaisseauEnnemi"
		enemy.Parent = Workspace
		local enemyHull = boatPart(enemy, shipCF, "Hull", Vector3.new(6, 2, 10), Vector3.new(0, 0, 0), Color3.fromRGB(50, 50, 60))
		boatPart(enemy, shipCF, "Cabin", Vector3.new(4, 2.5, 4), Vector3.new(0, 2.65, -2), Color3.fromRGB(60, 60, 70))
		enemy.PrimaryPart = enemyHull
		local enemyPrompt = Instance.new("ProximityPrompt")
		enemyPrompt.ActionText = "Aborder"
		enemyPrompt.ObjectText = "Vaisseau ennemi"
		enemyPrompt.MaxActivationDistance = 25
		enemyPrompt.RequiresLineOfSight = false
		enemyPrompt.Parent = enemyHull
		world.EnemyShip = { Model = enemy, Prompt = enemyPrompt }
	elseif info.Type == "Epave" then
		local wreck = newPart("Epave", Vector3.new(8, 3, 14), pos + Vector3.new(0, 2, 0), Color3.fromRGB(70, 55, 40), islandModel, false)
		wreck.CFrame = wreck.CFrame * CFrame.Angles(0.3, 0, 0.2)
		local wreckPrompt = Instance.new("ProximityPrompt")
		wreckPrompt.ActionText = "Fouiller l'epave"
		wreckPrompt.ObjectText = "Epave piegee"
		wreckPrompt.MaxActivationDistance = 10
		wreckPrompt.RequiresLineOfSight = false
		wreckPrompt.Parent = wreck
		world.WreckPrompt = wreckPrompt
	end

	table.insert(world.Islands, { Name = info.Name, Position = pos, Type = info.Type })
end

world.SpawnCFrame = Config.SpawnCFrame

world.ShopPrompt.Triggered:Connect(function(player)
	if not GameState.IsNearPort(player) then
		GameState.Notice(player, "Approche le comptoir du Quarter-maitre.")
		return
	end
	GameState.Remotes.OpenShop:FireClient(player)
end)

world.RecruitPrompt.Triggered:Connect(function(player)
	GameState.Recruit(player)
end)

GameState.World = world
print("Black Tide : map construite.")
