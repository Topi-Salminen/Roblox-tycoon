--[[
	Config  (ModuleScript)
	Location: ReplicatedStorage > TycoonShared > Config

	EVERY balance number in the game lives here. Change prices, rewards,
	mob stats or upgrade strength in this file only - the server and the
	UI both read from it, so they always agree.
]]

local Config = {}

Config.GameName = "Castle Tycoon"
Config.CurrencyName = "Gold"

------------------------------------------------------------------------
-- WORLD LAYOUT
------------------------------------------------------------------------
Config.PlotCount = 4          -- how many castles fit in one server
Config.PlotSize = 84          -- studs (square)
Config.PlotSpacing = 110      -- distance between plot centres
Config.PlotRowZ = 0           -- plots sit in a row along X at this Z
Config.PlotFloorY = 0.2       -- top of the plot floor
Config.PlotColors = {
	Color3.fromRGB(176, 38, 38),   -- Crimson
	Color3.fromRGB(32, 92, 176),   -- Azure
	Color3.fromRGB(38, 130, 62),   -- Emerald
	Color3.fromRGB(214, 150, 30),  -- Amber
}
Config.HubSpawn = Vector3.new(0, 0.5, -95) -- fallback spawn if all plots are taken

------------------------------------------------------------------------
-- STARTING STATS (every stat a player has)
------------------------------------------------------------------------
Config.DefaultStats = {
	Gold = 0,
	RockTier = 1,
	RockEnchant = 0,
	PeasantPickaxe = 1,
	PeasantSpeed = 0,
	PeasantLuck = 0,
	CastleStage = 0,
}

------------------------------------------------------------------------
-- THE MYSTERIOUS ROCK
-- Each tier changes the rock's look and its base gold per pickaxe hit.
------------------------------------------------------------------------
Config.RockTiers = {
	{ Name = "Mysterious Stone",   Cost = 0,      GoldPerHit = 2,    Body = Color3.fromRGB(78, 64, 110),  Glow = Color3.fromRGB(170, 110, 255), Scale = 1.00 },
	{ Name = "Amethyst Heart",     Cost = 200,    GoldPerHit = 8,    Body = Color3.fromRGB(112, 52, 150), Glow = Color3.fromRGB(225, 125, 255), Scale = 1.05 },
	{ Name = "Emerald Monolith",   Cost = 1200,   GoldPerHit = 30,   Body = Color3.fromRGB(32, 110, 72),  Glow = Color3.fromRGB(90, 255, 150),  Scale = 1.10 },
	{ Name = "Sunfire Crystal",    Cost = 6000,   GoldPerHit = 110,  Body = Color3.fromRGB(170, 82, 24),  Glow = Color3.fromRGB(255, 195, 60),  Scale = 1.15 },
	{ Name = "Frostveil Shard",    Cost = 30000,  GoldPerHit = 400,  Body = Color3.fromRGB(62, 120, 168), Glow = Color3.fromRGB(150, 232, 255), Scale = 1.20 },
	{ Name = "Starfall Meteorite", Cost = 150000, GoldPerHit = 1500, Body = Color3.fromRGB(42, 36, 62),   Glow = Color3.fromRGB(255, 120, 220), Scale = 1.25 },
	{ Name = "Dragon's Heart",     Cost = 800000, GoldPerHit = 6000, Body = Color3.fromRGB(120, 16, 16),  Glow = Color3.fromRGB(255, 70, 30),   Scale = 1.30 },
}

------------------------------------------------------------------------
-- THE PEASANT'S PICKAXE (multiplies gold per hit)
------------------------------------------------------------------------
Config.PickaxeTiers = {
	{ Name = "Wooden Pickaxe",      Cost = 0,      Multiplier = 1,    Color = Color3.fromRGB(150, 105, 60),  Material = Enum.Material.Wood },
	{ Name = "Stone Pickaxe",       Cost = 120,    Multiplier = 1.5,  Color = Color3.fromRGB(125, 125, 125), Material = Enum.Material.Slate },
	{ Name = "Iron Pickaxe",        Cost = 800,    Multiplier = 2.25, Color = Color3.fromRGB(165, 170, 180), Material = Enum.Material.Metal },
	{ Name = "Golden Pickaxe",      Cost = 4000,   Multiplier = 3.5,  Color = Color3.fromRGB(240, 190, 40),  Material = Enum.Material.Metal },
	{ Name = "Mithril Pickaxe",     Cost = 20000,  Multiplier = 5.5,  Color = Color3.fromRGB(190, 230, 255), Material = Enum.Material.Metal },
	{ Name = "Runic Pickaxe",       Cost = 100000, Multiplier = 8.5,  Color = Color3.fromRGB(90, 200, 255),  Material = Enum.Material.Neon },
	{ Name = "Dragonglass Pickaxe", Cost = 500000, Multiplier = 13,   Color = Color3.fromRGB(255, 70, 40),   Material = Enum.Material.Neon },
}

------------------------------------------------------------------------
-- UPGRADES shown in the Rock and Peasant panels
-- Kind "Tier"  = uses one of the tier lists above
-- Kind "Level" = cost = BaseCost * CostGrowth ^ currentLevel
------------------------------------------------------------------------
Config.Upgrades = {
	RockTier = {
		Category = "Rock", Name = "Rock Tier", Kind = "Tier",
		Description = "Awaken a rarer stone. Big jump in gold per hit.",
	},
	RockEnchant = {
		Category = "Rock", Name = "Arcane Enchantment", Kind = "Level",
		Description = "Runes carved into the rock. +10% gold per hit each level.",
		MaxLevel = 25, BaseCost = 30, CostGrowth = 1.32, BonusPerLevel = 0.10,
	},
	PeasantPickaxe = {
		Category = "Peasant", Name = "Pickaxe", Kind = "Tier",
		Description = "A better pickaxe multiplies every hit.",
	},
	PeasantSpeed = {
		Category = "Peasant", Name = "Swing Speed", Kind = "Level",
		Description = "Hearty stew makes your peasant swing faster.",
		MaxLevel = 15, BaseCost = 50, CostGrowth = 1.55,
		BaseInterval = 2.0, IntervalMultiplier = 0.9, MinInterval = 0.4,
	},
	PeasantLuck = {
		Category = "Peasant", Name = "Lucky Strike", Kind = "Level",
		Description = "A chance for a critical hit worth 5x gold.",
		MaxLevel = 16, BaseCost = 100, CostGrowth = 1.5,
		ChancePerLevel = 0.025, CritMultiplier = 5,
	},
}

Config.UpgradeOrder = {
	Rock = { "RockTier", "RockEnchant" },
	Peasant = { "PeasantPickaxe", "PeasantSpeed", "PeasantLuck" },
}

------------------------------------------------------------------------
-- CASTLE STAGES (bought on the glowing build pad, in order)
-- Bonus = extra multiplier on ALL gold you earn (mining + monsters)
------------------------------------------------------------------------
Config.CastleStages = {
	{ Id = "Palisade",    Name = "Wooden Palisade",   Cost = 60,     Bonus = 0.05, Description = "Sharpened stakes around your camp." },
	{ Id = "StoneWalls",  Name = "Stone Walls",       Cost = 350,    Bonus = 0.10, Description = "Real walls. Your land turns green." },
	{ Id = "Watchtowers", Name = "Watchtowers",       Cost = 1500,   Bonus = 0.10, Description = "Four towers with banner-colored roofs." },
	{ Id = "Gatehouse",   Name = "Gatehouse",         Cost = 5000,   Bonus = 0.15, Description = "A proper gate with a portcullis." },
	{ Id = "Keep",        Name = "Great Keep",        Cost = 20000,  Bonus = 0.20, Description = "Your hall replaces the old tent." },
	{ Id = "Banners",     Name = "Banners & Torches", Cost = 75000,  Bonus = 0.15, Description = "Flags, torches and braziers." },
	{ Id = "Spire",       Name = "Wizard's Spire",    Cost = 300000, Bonus = 0.25, Description = "A glowing arcane tower." },
}

------------------------------------------------------------------------
-- MONSTERS
------------------------------------------------------------------------
Config.Mobs = {
	GiantRat = {
		DisplayName = "Giant Rat",
		MaxHealth = 40, Damage = 6, Reward = 10,
		WalkSpeed = 15, WanderSpeed = 7, HipHeight = 1,
		AggroRange = 30, AttackRange = 5, AttackCooldown = 1.1,
		RespawnTime = 6, LungeOnAttack = true,
	},
	Skeleton = {
		DisplayName = "Skeleton Warrior",
		MaxHealth = 120, Damage = 14, Reward = 40,
		WalkSpeed = 12, WanderSpeed = 5, HipHeight = 2,
		AggroRange = 40, AttackRange = 5.5, AttackCooldown = 1.6,
		RespawnTime = 10, LungeOnAttack = false,
	},
}

-- Where monsters live (outside the castles, across the road)
Config.MobZones = {
	{ Id = "RatWarrens", DisplayName = "Rat Warrens", Mob = "GiantRat", Count = 8,
		Center = Vector3.new(-105, 0, 175), Size = Vector2.new(170, 130) },
	{ Id = "Graveyard", DisplayName = "Cursed Graveyard", Mob = "Skeleton", Count = 6,
		Center = Vector3.new(105, 0, 175), Size = Vector2.new(170, 130) },
}

------------------------------------------------------------------------
-- PLAYER SWORD
------------------------------------------------------------------------
Config.Sword = {
	Name = "Knight's Sword",
	Damage = 25,
	Cooldown = 0.5,
	Range = 8,
}

return Config
