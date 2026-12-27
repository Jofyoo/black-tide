-- Bateau : embarquement, debarquement, navigation, limite de carte.
local GameState = require(script.Parent:WaitForChild("GameState"))
local Config = GameState.Config

local RunService = game:GetService("RunService")

local world = GameState.WaitForWorld()
local boat = world.Boat
local hull = boat.PrimaryPart
local Remotes = GameState.Remotes

local boatCF = hull.CFrame
local driver = nil
local inputForward = 0
local inputTurn = 0
local lastInput = 0
local lastBoundaryNotice = 0

local embarkPrompt = Instance.new("ProximityPrompt")
embarkPrompt.Name = "Embarquer"
embarkPrompt.ActionText = "Embarquer"
embarkPrompt.ObjectText = "Bateau pirate"
embarkPrompt.MaxActivationDistance = 15
embarkPrompt.RequiresLineOfSight = false
embarkPrompt.Parent = hull

local disembarkPrompt = Instance.new("ProximityPrompt")
disembarkPrompt.Name = "Debarquer"
disembarkPrompt.ActionText = "Debarquer"
disembarkPrompt.ObjectText = "Bateau pirate"
disembarkPrompt.MaxActivationDistance = 15
disembarkPrompt.RequiresLineOfSight = false
disembarkPrompt.Parent = hull

-- Vrai si le bateau est proche du port ou d'une ile, avec le point de debarquement.
local function nearLand()
	local p = boatCF.Position
	if (p - Config.PortPosition).Magnitude < 170 then
		return true, Config.SpawnCFrame
	end
	for _, isl in ipairs(world.Islands) do
		if (p - isl.Position).Magnitude < 170 then
			return true, CFrame.new(isl.Position.X, 8, isl.Position.Z)
		end
	end
	return false, nil
end

local function disembark(player, targetCF)
	local data = GameState.Data[player]
	local char = player.Character
	if char then
		if targetCF then
			GameState.MoveCharacter(char, targetCF)
		end
		GameState.SetCharacterAnchored(char, false)
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if humanoid and data then
			humanoid.WalkSpeed = data.OriginalWalkSpeed
			humanoid.JumpPower = data.OriginalJumpPower
		end
	end
	if data then
		data.AtHelm = false
	end
	GameState.Refresh(player)
	driver = nil
	inputForward = 0
	inputTurn = 0
end

embarkPrompt.Triggered:Connect(function(player)
	if driver ~= nil then
		GameState.Notice(player, "Le bateau est deja utilise.")
		return
	end
	local data = GameState.GetData(player)
	if not data or not data.Loaded then
		return
	end
	if data.InCombat then
		GameState.Notice(player, "Termine le combat d'abord !")
		return
	end
	local char = player.Character
	if not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not humanoid then
		return
	end

	driver = player
	data.AtHelm = true
	data.OriginalWalkSpeed = humanoid.WalkSpeed
	data.OriginalJumpPower = humanoid.JumpPower
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	GameState.SetCharacterAnchored(char, true)
	GameState.MoveCharacter(char, boatCF * CFrame.new(0, 4.5, -2))
	inputForward = 0
	inputTurn = 0
	lastInput = os.clock()
	GameState.Refresh(player)
	GameState.Notice(player, "Embarque ! ZQSD / fleches pour naviguer.")
end)

disembarkPrompt.Triggered:Connect(function(player)
	if driver ~= player then
		return
	end
	local ok, target = nearLand()
	if not ok then
		GameState.Notice(player, "Rapproche-toi d'une ile ou du port pour debarquer.")
		return
	end
	disembark(player, target)
	GameState.Notice(player, "Debarque.")
end)

Remotes.BoatInput.OnServerEvent:Connect(function(player, forward, turn)
	if player ~= driver then
		return
	end
	inputForward = math.clamp(tonumber(forward) or 0, -1, 1)
	inputTurn = math.clamp(tonumber(turn) or 0, -1, 1)
	lastInput = os.clock()
end)

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local now = os.clock()

	local canLand, _ = nearLand()
	disembarkPrompt.Enabled = driver ~= nil and canLand
	embarkPrompt.Enabled = driver == nil

	if driver == nil then
		return
	end

	local data = GameState.Data[driver]
	if not data then
		driver = nil
		return
	end

	if GameState.ForcePort[driver] then
		GameState.ForcePort[driver] = nil
		disembark(driver, Config.SpawnCFrame)
		GameState.Notice(driver, "Retour force au port !")
		return
	end

	if now - lastInput > 0.25 then
		inputForward = 0
		inputTurn = 0
	end

	local W = GameState.Weather
	local speed = Config.BaseSpeed + data.Upgrades.Voiles * Config.SpeedPerVoiles
	if W.CalmUntil > now then
		speed = speed * 0.5
	end
	local forward = boatCF.LookVector
	local windDot = forward.X * W.WindDirection.X + forward.Z * W.WindDirection.Z
	if W.CalmUntil <= now and windDot > 0.7 then
		speed = speed * 1.2
	end
	if W.FavorableUntil > now then
		speed = speed * 1.5
	end
	if inputForward < 0 then
		speed = speed * 0.5
	end

	boatCF = boatCF * CFrame.Angles(0, inputTurn * 1.1 * dt, 0)
	forward = boatCF.LookVector
	local newPos = boatCF.Position + forward * (speed * inputForward * dt) + W.Drift * dt

	local flat = Vector3.new(newPos.X, 0, newPos.Z)
	if flat.Magnitude > Config.SeaLimit then
		newPos = newPos - flat.Unit * (40 * dt)
		if now - lastBoundaryNotice > 5 then
			lastBoundaryNotice = now
			GameState.Notice(driver, "Tempete : rebrousse chemin !")
		end
	end

	boatCF = CFrame.new(newPos) * boatCF.Rotation
	boat:PivotTo(boatCF)

	-- Colle le joueur au pont pendant la navigation.
	local char = driver.Character
	if char then
		GameState.MoveCharacter(char, boatCF * CFrame.new(0, 4.5, -2))
	end
end)
