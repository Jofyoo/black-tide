-- Configuration partagee de Black Tide (serveur et client).
local Config = {}

Config.StartingOr = 250
Config.BaseSpeed = 20
Config.SpeedPerVoiles = 4
Config.BaseHull = 100
Config.HullPerCoque = 20
Config.BaseCale = 10
Config.CalePerLevel = 5
Config.BaseCrewCap = 4
Config.RecruitCost = 250
Config.CrewCapCost = 500
Config.SeaLimit = 1900
Config.MaxUpgradeLevel = 5

Config.SpawnCFrame = CFrame.new(0, 8, 0)
Config.PortPosition = Vector3.new(0, 0, 0)
Config.BoatSpawn = Vector3.new(0, 1, 24)

Config.Islands = {
	{ Name = "Ile au Tresor", Position = Vector3.new(1200, 0, -1200), Type = "Tresor" },
	{ Name = "Fort Redoute", Position = Vector3.new(-1400, 0, 600), Type = "Fort" },
	{ Name = "Epave du San Jose", Position = Vector3.new(1000, 0, 1400), Type = "Epave" },
}

Config.Branches = { "Voiles", "Canons", "Coque", "Cale" }
Config.BranchLabels = {
	Voiles = "Voiles (vitesse)",
	Canons = "Canons (degats)",
	Coque = "Coque (resistance)",
	Cale = "Cale (capacite butin)",
}

function Config.UpgradeCost(level)
	return 100 * (level + 1)
end

Config.Rarities = {
	{ Name = "Commun", Weight = 60, Value = 20 },
	{ Name = "Rare", Weight = 25, Value = 60 },
	{ Name = "Epique", Weight = 12, Value = 150 },
	{ Name = "Legendaire", Weight = 3, Value = 400 },
}

Config.CrewRoles = {
	{ Name = "Canonnier", Description = "+20% degats par canonnier" },
	{ Name = "Cartographe", Description = "Seconde chance d'obtenir un meilleur butin" },
	{ Name = "Moussaillon", Description = "Repare la coque en mer" },
	{ Name = "Chirurgeon", Description = "Soigne 15 coque apres un combat" },
	{ Name = "Second", Description = "+15% valeur du butin revend" },
}

Config.Combat = {
	PerfectWindow = 0.06,
	GoodWindow = 0.15,
	MaxExchanges = 3,
	EnemyHp = 100,
}

return Config
