-- Meteo : vent directionnel et moussons annoncees 20 s a l'avance.
local GameState = require(script.Parent:WaitForChild("GameState"))

GameState.WaitForWorld()

local Weather = GameState.Weather
local weatherValue = GameState.Values.Weather

local angle = math.random() * math.pi * 2
Weather.WindDirection = Vector3.new(math.cos(angle), 0, math.sin(angle))

local function now()
	return os.clock()
end

task.spawn(function()
	while true do
		task.wait(math.random(60, 120))

		local roll = math.random(3)
		local kind = "Calme"
		if roll == 1 then
			kind = "Favorable"
		elseif roll == 2 then
			kind = "Tempete"
		end

		local telegraph = "Calme plat approche..."
		if kind == "Favorable" then
			telegraph = "Mousson favorable approche..."
		elseif kind == "Tempete" then
			telegraph = "TEMPETE APPROCHANTE ! Braque ou brave la mousson !"
		end
		weatherValue.Value = telegraph

		task.wait(20)

		local untilTime = now() + 15
		if kind == "Favorable" then
			Weather.FavorableUntil = untilTime
			weatherValue.Value = "Mousson favorable : vitesse +50% !"
		elseif kind == "Tempete" then
			Weather.TempestUntil = untilTime
			local sign = math.random(2) == 1 and 1 or -1
			Weather.Drift = Vector3.new(-Weather.WindDirection.Z, 0, Weather.WindDirection.X) * (12 * sign)
			weatherValue.Value = "TEMPETE ! Coque endommagee, derive !"

			task.spawn(function()
				for _ = 1, 15 do
					task.wait(1)
					if now() >= untilTime then
						break
					end
					for player, data in pairs(GameState.Data) do
						if data.AtHelm then
							GameState.DamageHull(player, 1)
						end
					end
				end
			end)
		else
			Weather.CalmUntil = untilTime
			weatherValue.Value = "Calme plat : vent nul, navigation reduite..."
		end

		task.wait(15)
		Weather.Drift = Vector3.new(0, 0, 0)
		weatherValue.Value = ""
	end
end)
