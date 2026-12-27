-- Combats d'abordage : le client envoie le timing de chaque salve,
-- le serveur resout les degats, les ripostes et les issues.
local GameState = require(script.Parent:WaitForChild("GameState"))
local Config = GameState.Config

local world = GameState.WaitForWorld()
local Remotes = GameState.Remotes

local function endCombat(player, message)
	local data = GameState.Data[player]
	if data then
		data.InCombat = false
	end
	GameState.Combats[player] = nil
	GameState.Refresh(player)
	Remotes.CombatEnd:FireClient(player, message)
end

if world.EnemyShip then
	world.EnemyShip.Prompt.Triggered:Connect(function(player)
		local data = GameState.GetData(player)
		if not data or not data.Loaded or data.InCombat then
			return
		end
		if not data.AtHelm then
			GameState.Notice(player, "Aborde le vaisseau depuis ton bateau !")
			return
		end
		data.InCombat = true
		GameState.Combats[player] = { EnemyHp = Config.Combat.EnemyHp, Exchanges = 0 }
		GameState.Refresh(player)
		Remotes.CombatStart:FireClient(player)
	end)
end

Remotes.CombatShot.OnServerEvent:Connect(function(player, offset)
	local data = GameState.Data[player]
	if not data or not data.InCombat then
		return
	end
	local combat = GameState.Combats[player]
	if not combat then
		return
	end
	offset = tonumber(offset) or 1

	local dmg = 0
	local text = "Salve ratee !"
	if offset <= Config.Combat.PerfectWindow then
		dmg = 34
		text = "Salve critique !"
	elseif offset <= Config.Combat.GoodWindow then
		dmg = 20
		text = "Salve touchee !"
	end

	if dmg > 0 then
		local mult = 1 + 0.2 * GameState.CrewCount(data, "Canonnier")
		dmg = math.floor(dmg * mult)
		combat.EnemyHp = combat.EnemyHp - dmg
	end

	-- Riposte de l'ennemi, reduite par la coque.
	local raw = math.random(6, 16)
	local defense = 1 + 0.15 * data.Upgrades.Coque
	local taken = math.max(1, math.floor(raw / defense))
	GameState.DamageHull(player, taken)
	combat.Exchanges = combat.Exchanges + 1

	text = text .. " Ennemi -" .. dmg .. " PV. Riposte : -" .. taken .. " coque."
	Remotes.CombatResult:FireClient(player, text)

	if combat.EnemyHp <= 0 then
		local reward = math.random(100, 200)
		GameState.AddOr(player, reward)
		local rarity = GameState.RollRarity()
		GameState.AddLoot(player, rarity)
		GameState.AddRenom(player, 20)
		if GameState.CrewCount(data, "Chirurgeon") > 0 then
			GameState.HealHull(player, 15)
		end
		endCombat(player, "Victoire ! +" .. reward .. " or, butin " .. rarity.Name .. " !")
	elseif data.Hull <= 0 then
		local loss = math.floor(data.Or * 0.1)
		data.Or = data.Or - loss
		data.Hull = math.floor(GameState.MaxHull(data) / 2)
		GameState.ForcePort[player] = true
		endCombat(player, "Ton navire a coule... sauvé de justesse ! -" .. loss .. " or.")
		GameState.Notice(player, "Retour force au port.")
	elseif combat.Exchanges >= Config.Combat.MaxExchanges then
		GameState.AddRenom(player, 5)
		endCombat(player, "L'ennemi se retire...")
	end
end)
