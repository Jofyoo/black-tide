-- Controles du bateau : n'envoie les inputs que si le joueur est au barreau.
-- Supporte ZQSD (AZERTY), WASD (QWERTY) et les fleches.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local keys = { forward = false, back = false, left = false, right = false }

local function setKey(key, down)
	if key == Enum.KeyCode.W or key == Enum.KeyCode.Z or key == Enum.KeyCode.Up then
		keys.forward = down
	elseif key == Enum.KeyCode.S or key == Enum.KeyCode.Down then
		keys.back = down
	elseif key == Enum.KeyCode.A or key == Enum.KeyCode.Q or key == Enum.KeyCode.Left then
		keys.left = down
	elseif key == Enum.KeyCode.D or key == Enum.KeyCode.Right then
		keys.right = down
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed then
		setKey(input.KeyCode, true)
	end
end)

UserInputService.InputEnded:Connect(function(input, processed)
	if not processed then
		setKey(input.KeyCode, false)
	end
end)

local wasAtHelm = false
RunService.RenderStepped:Connect(function()
	local atHelm = player:GetAttribute("AtHelm") == true
	if atHelm then
		local forward = (keys.forward and 1 or 0) - (keys.back and 1 or 0)
		local turn = (keys.left and 1 or 0) - (keys.right and 1 or 0)
		Remotes.BoatInput:FireServer(forward, turn)
	elseif wasAtHelm then
		Remotes.BoatInput:FireServer(0, 0)
	end
	wasAtHelm = atHelm
end)
