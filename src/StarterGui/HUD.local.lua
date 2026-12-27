-- InterfaceBlack Tide : stats, notifications, meteo, shop et mini-jeu d'abordage.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Values = ReplicatedStorage:WaitForChild("Values")

local gui = Instance.new("ScreenGui")
gui.Name = "BlackTideHUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function makeFrame(parent, pos, size, transparency)
	local f = Instance.new("Frame")
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
	f.BackgroundTransparency = transparency or 0.25
	f.Parent = parent
	return f
end

local function makeLabel(parent, text, pos, size)
	local l = Instance.new("TextLabel")
	l.Position = pos
	l.Size = size
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	l.Font = Enum.Font.GothamBold
	l.Parent = parent
	return l
end

local function makeButton(parent, text, pos, size, callback)
	local b = Instance.new("TextButton")
	b.Position = pos
	b.Size = size
	b.Text = text
	b.BackgroundColor3 = Color3.fromRGB(60, 90, 140)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.Parent = parent
	b.MouseButton1Click:Connect(callback)
	return b
end

-- Notifications
local noticeToken = 0
local noticeLabel = makeLabel(gui, "", UDim2.new(0.2, 0, 0, 10), UDim2.new(0.6, 0, 0, 40))
noticeLabel.TextScaled = false
noticeLabel.TextSize = 22

local function showNotice(text)
	noticeToken = noticeToken + 1
	local myToken = noticeToken
	noticeLabel.Text = text
	noticeLabel.TextTransparency = 0
	task.delay(4, function()
		if myToken == noticeToken then
			TweenService:Create(noticeLabel, TweenInfo.new(1), { TextTransparency = 1 }):Play()
		end
	end)
end

player:GetAttributeChangedSignal("NoticeId"):Connect(function()
	showNotice(tostring(player:GetAttribute("NoticeText") or ""))
end)

-- Meteo globale
local weatherLabel = makeLabel(gui, "", UDim2.new(0.2, 0, 0, 60), UDim2.new(0.6, 0, 0, 40))
weatherLabel.TextScaled = false
weatherLabel.TextSize = 20
weatherLabel.TextColor3 = Color3.fromRGB(255, 200, 120)
Values.Weather.Changed:Connect(function()
	weatherLabel.Text = Values.Weather.Value
end)
weatherLabel.Text = Values.Weather.Value

-- Stats joueur
local stats = makeFrame(gui, UDim2.new(0, 10, 0, 110), UDim2.new(0, 240, 0, 170), 0.35)
local statsLabels = {}
local rows = { "Or", "Niveau", "Coque", "Butin", "Equipage" }
for i, name in ipairs(rows) do
	statsLabels[name] = makeLabel(stats, "...", UDim2.new(0, 10, 0, 8 + (i - 1) * 32), UDim2.new(1, -20, 0, 28))
end

local function refreshStats()
	statsLabels.Or.Text = "Or : " .. tostring(player:GetAttribute("Or") or 0)
	statsLabels.Niveau.Text = "Niveau " .. tostring(player:GetAttribute("Niveau") or 1)
	statsLabels.Coque.Text = "Coque : " .. tostring(player:GetAttribute("Coque") or 0) .. " / " .. tostring(player:GetAttribute("CoqueMax") or 100)
	statsLabels.Butin.Text = "Butin : " .. tostring(player:GetAttribute("Butin") or "0/10")
	statsLabels.Equipage.Text = "Equipage : " .. tostring(player:GetAttribute("Crew") or "Aucun")
end

for _, attr in ipairs({ "Or", "Niveau", "Coque", "Butin", "Crew" }) do
	player:GetAttributeChangedSignal(attr):Connect(refreshStats)
end
refreshStats()

-- Shop du Quarter-maitre
local shop = makeFrame(gui, UDim2.new(0.5, -200, 0.5, -240), UDim2.new(0, 400, 0, 480), 0.1)
shop.Visible = false
makeLabel(shop, "Quarter-maitre", UDim2.new(0, 0, 0, 10), UDim2.new(1, 0, 0, 40))
local shopOr = makeLabel(shop, "", UDim2.new(0, 0, 0, 52), UDim2.new(1, 0, 0, 30))

local shopButtons = {}
local y = 92
local function addShopButton(text, action)
	local b = makeButton(shop, text, UDim2.new(0, 20, 0, y), UDim2.new(1, -40, 0, 40), function()
		Remotes.ShopAction:FireServer(action)
	end)
	table.insert(shopButtons, { Button = b, Action = action })
	y = y + 48
end

addShopButton("Vendre le butin", "SellLoot")
addShopButton("Reparer la coque", "Repair")
for _, branch in ipairs(Config.Branches) do
	addShopButton(Config.BranchLabels[branch], "Upgrade:" .. branch)
end
addShopButton("Equipage +2 places (" .. Config.CrewCapCost .. " or)", "BuyCrewCap")
makeButton(shop, "Fermer", UDim2.new(0, 20, 0, y), UDim2.new(1, -40, 0, 40), function()
	shop.Visible = false
end)

local function refreshShop()
	if not shop.Visible then
		return
	end
	shopOr.Text = "Or : " .. tostring(player:GetAttribute("Or") or 0)
	for _, entry in ipairs(shopButtons) do
		local action = entry.Action
		if string.sub(action, 1, 8) == "Upgrade:" then
			local branch = string.sub(action, 9)
			local lvl = player:GetAttribute("Up" .. branch) or 0
			if lvl >= Config.MaxUpgradeLevel then
				entry.Button.Text = Config.BranchLabels[branch] .. " : NIVEAU MAX"
			else
				entry.Button.Text = Config.BranchLabels[branch] .. " Niv." .. lvl .. " -> " .. (lvl + 1) .. " (" .. Config.UpgradeCost(lvl) .. " or)"
			end
		end
	end
end

Remotes.OpenShop.OnClientEvent:Connect(function()
	shop.Visible = true
	refreshShop()
end)

for _, attr in ipairs({ "Or", "UpVoiles", "UpCanons", "UpCoque", "UpCale" }) do
	player:GetAttributeChangedSignal(attr):Connect(refreshShop)
end

-- Mini-jeu d'abordage
local combatFrame = makeFrame(gui, UDim2.new(0.5, -200, 1, -190), UDim2.new(0, 400, 0, 170), 0.15)
combatFrame.Visible = false
makeLabel(combatFrame, "Abordage ! Clique quand le marqueur est dans la zone verte (Espace / Clic)", UDim2.new(0, 10, 0, 10), UDim2.new(1, -20, 0, 40))

local bar = makeFrame(combatFrame, UDim2.new(0, 20, 0, 60), UDim2.new(1, -40, 0, 40), 0)
bar.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
bar.ClipsChildren = true

local goodW = Config.Combat.GoodWindow * 2
local perfectW = Config.Combat.PerfectWindow * 2

local goodZone = Instance.new("Frame")
goodZone.Size = UDim2.new(goodW, 0, 1, 0)
goodZone.Position = UDim2.new(0.5 - goodW / 2, 0, 0, 0)
goodZone.BackgroundColor3 = Color3.fromRGB(60, 160, 80)
goodZone.BackgroundTransparency = 0.2
goodZone.Parent = bar

local perfectZone = Instance.new("Frame")
perfectZone.Size = UDim2.new(perfectW, 0, 1, 0)
perfectZone.Position = UDim2.new(0.5 - perfectW / 2, 0, 0, 0)
perfectZone.BackgroundColor3 = Color3.fromRGB(20, 110, 50)
perfectZone.Parent = bar

local marker = Instance.new("Frame")
marker.Size = UDim2.new(0, 4, 1, 0)
marker.BackgroundColor3 = Color3.new(1, 1, 1)
marker.Parent = bar

local combatResult = makeLabel(combatFrame, "", UDim2.new(0, 10, 0, 110), UDim2.new(1, -20, 0, 50))

local combatActive = false
local awaitingShot = false
local currentT = 0
local markerSpeed = 1.4

local function shoot()
	if not combatActive or awaitingShot then
		return
	end
	awaitingShot = true
	local offset = math.abs(currentT - 0.5)
	Remotes.CombatShot:FireServer(offset)
end

Remotes.CombatStart.OnClientEvent:Connect(function()
	combatActive = true
	awaitingShot = false
	combatResult.Text = ""
	combatFrame.Visible = true
end)

Remotes.CombatResult.OnClientEvent:Connect(function(text)
	combatResult.Text = text
	task.delay(1.2, function()
		if combatActive then
			awaitingShot = false
		end
	end)
end)

Remotes.CombatEnd.OnClientEvent:Connect(function(message)
	combatActive = false
	combatFrame.Visible = false
	showNotice(message)
end)

RunService.RenderStepped:Connect(function()
	if combatActive and not awaitingShot then
		local t = os.clock() * markerSpeed
		currentT = 1 - math.abs(t % 2 - 1)
		marker.Position = UDim2.new(currentT, -2, 0, 0)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not combatActive then
		return
	end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.E or input.UserInputType == Enum.UserInputType.MouseButton1 then
		shoot()
	end
end)
