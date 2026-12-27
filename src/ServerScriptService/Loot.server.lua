-- Butin : points de fouille sur les iles et epave piegee.
local GameState = require(script.Parent:WaitForChild("GameState"))

local world = GameState.WaitForWorld()

local function grantLoot(player, trapChance)
	local data = GameState.GetData(player)
	if not data or not data.Loaded then
		return
	end
	if data.AtHelm then
		GameState.Notice(player, "Debarque d'abord pour fouiller.")
		return
	end

	local rarity = GameState.RollRarity()
	if GameState.CrewCount(data, "Cartographe") > 0 then
		local second = GameState.RollRarity()
		if GameState.RarityRank(second.Name) > GameState.RarityRank(rarity.Name) then
			rarity = second
		end
	end

	local trapped = math.random(100) <= trapChance
	if trapped then
		GameState.DamageHull(player, 10)
		GameState.Notice(player, "Piege ! -10 coque, mais butin recupere : " .. rarity.Name)
	else
		GameState.Notice(player, "Butin trouve : " .. rarity.Name .. " !")
	end

	if GameState.AddLoot(player, rarity) then
		GameState.AddRenom(player, 5)
	end
end

for _, prompt in ipairs(world.DigSpots) do
	prompt.Triggered:Connect(function(player)
		grantLoot(player, 0)
		prompt.Enabled = false
		task.delay(60, function()
			if prompt.Parent then
				prompt.Enabled = true
			end
		end)
	end)
end

if world.WreckPrompt then
	world.WreckPrompt.Triggered:Connect(function(player)
		grantLoot(player, 30)
	end)
end
