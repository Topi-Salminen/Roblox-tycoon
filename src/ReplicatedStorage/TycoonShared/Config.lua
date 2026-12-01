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
	PeasantOutfit = 1,
	CastleStage = 0,
	SwordTier = 1,
	Level = 1,
	XP = 0,              -- experience towards the next level
	-- lifetime counters (used by achievements)
	GoldEarned = 0,
	RatsKilled = 0,
	SkeletonsKilled = 0,
	Deaths = 0,
}

-- When you die you lose this share of the gold you are carrying
Config.DeathGoldLoss = 0.75

------------------------------------------------------------------------
-- THE MYSTERIOUS ROCK
-- Starts small and plain. Each tier makes it bigger and flashier.
--   Scale          size of the rock
--   BodyMaterial   stone look
--   Crystals       how many crystals stick out (3+ also adds a crown crystal)
--   CrystalMaterial Glass = dull, Neon = glowing
--   Light          glow brightness (0 = no glow)
--   Sparkles       sparkle particles per second (0 = none)
--   Halo           spinning ring of light above the rock
--   Orbiters       glowing shards circling the rock
--   Flames         the rock burns
------------------------------------------------------------------------
Config.RockTiers = {
	{ Name = "Plain Stone", Cost = 0, GoldPerHit = 2, Scale = 0.45,
		Body = Color3.fromRGB(128, 124, 118), BodyMaterial = Enum.Material.Rock, Glow = Color3.fromRGB(165, 158, 148),
		Crystals = 0, CrystalMaterial = Enum.Material.Slate, Light = 0, Sparkles = 0, Halo = false, Orbiters = 0, Flames = false },
	{ Name = "Amethyst Heart", Cost = 200, GoldPerHit = 8, Scale = 0.6,
		Body = Color3.fromRGB(104, 84, 122), BodyMaterial = Enum.Material.Slate, Glow = Color3.fromRGB(205, 130, 255),
		Crystals = 2, CrystalMaterial = Enum.Material.Glass, Light = 0.6, Sparkles = 0, Halo = false, Orbiters = 0, Flames = false },
	{ Name = "Emerald Monolith", Cost = 1200, GoldPerHit = 30, Scale = 0.75,
		Body = Color3.fromRGB(40, 100, 70), BodyMaterial = Enum.Material.Slate, Glow = Color3.fromRGB(90, 255, 150),
		Crystals = 3, CrystalMaterial = Enum.Material.Neon, Light = 1, Sparkles = 3, Halo = false, Orbiters = 0, Flames = false },
	{ Name = "Sunfire Crystal", Cost = 6000, GoldPerHit = 110, Scale = 0.9,
		Body = Color3.fromRGB(176, 96, 34), BodyMaterial = Enum.Material.Sandstone, Glow = Color3.fromRGB(255, 195, 60),
		Crystals = 5, CrystalMaterial = Enum.Material.Neon, Light = 1.6, Sparkles = 6, Halo = false, Orbiters = 0, Flames = false },
	{ Name = "Frostveil Shard", Cost = 30000, GoldPerHit = 400, Scale = 1.05,
		Body = Color3.fromRGB(110, 160, 200), BodyMaterial = Enum.Material.Glacier, Glow = Color3.fromRGB(150, 232, 255),
		Crystals = 6, CrystalMaterial = Enum.Material.Neon, Light = 2.2, Sparkles = 10, Halo = true, Orbiters = 0, Flames = false },
	{ Name = "Starfall Meteorite", Cost = 150000, GoldPerHit = 1500, Scale = 1.2,
		Body = Color3.fromRGB(42, 36, 62), BodyMaterial = Enum.Material.Basalt, Glow = Color3.fromRGB(255, 120, 220),
		Crystals = 7, CrystalMaterial = Enum.Material.Neon, Light = 2.8, Sparkles = 15, Halo = true, Orbiters = 3, Flames = false },
	{ Name = "Dragon's Heart", Cost = 800000, GoldPerHit = 6000, Scale = 1.35,
		Body = Color3.fromRGB(120, 20, 16), BodyMaterial = Enum.Material.CrackedLava, Glow = Color3.fromRGB(255, 80, 30),
		Crystals = 9, CrystalMaterial = Enum.Material.Neon, Light = 3.5, Sparkles = 22, Halo = true, Orbiters = 5, Flames = true },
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
-- PEASANT OUTFITS (each one looks more royal and gives bonus XP from monsters)
-- Hat styles: Straw, Cap, Leather, Helmet, PlumedHelm, CrownHelm, DarkHelm
------------------------------------------------------------------------
Config.Outfits = {
	{ Name = "Peasant", Cost = 0, XPBonus = 0,
		Shirt = Color3.fromRGB(150, 118, 78), ShirtMaterial = Enum.Material.Fabric,
		Pants = Color3.fromRGB(84, 62, 40), PantsMaterial = Enum.Material.Fabric,
		Belt = Color3.fromRGB(78, 52, 30), Hat = "Straw", HatColor = Color3.fromRGB(222, 192, 110) },
	{ Name = "Villager", Cost = 300, XPBonus = 0.05,
		Shirt = Color3.fromRGB(92, 120, 70), ShirtMaterial = Enum.Material.Fabric,
		Pants = Color3.fromRGB(90, 70, 50), PantsMaterial = Enum.Material.Fabric,
		Belt = Color3.fromRGB(70, 48, 28), Hat = "Cap", HatColor = Color3.fromRGB(128, 42, 42) },
	{ Name = "Squire", Cost = 1500, XPBonus = 0.10,
		Shirt = Color3.fromRGB(70, 90, 150), ShirtMaterial = Enum.Material.Fabric,
		Pants = Color3.fromRGB(62, 52, 46), PantsMaterial = Enum.Material.Fabric,
		Belt = Color3.fromRGB(50, 35, 25), Hat = "Leather", HatColor = Color3.fromRGB(112, 76, 46),
		Tabard = Color3.fromRGB(40, 60, 140) },
	{ Name = "Man-at-Arms", Cost = 6000, XPBonus = 0.15,
		Shirt = Color3.fromRGB(150, 152, 158), ShirtMaterial = Enum.Material.DiamondPlate,
		Pants = Color3.fromRGB(72, 72, 78), PantsMaterial = Enum.Material.Fabric,
		Belt = Color3.fromRGB(60, 40, 25), Hat = "Helmet", HatColor = Color3.fromRGB(125, 127, 135),
		Tabard = Color3.fromRGB(150, 32, 32) },
	{ Name = "Knight", Cost = 20000, XPBonus = 0.20,
		Shirt = Color3.fromRGB(190, 195, 205), ShirtMaterial = Enum.Material.Metal,
		Pants = Color3.fromRGB(160, 165, 175), PantsMaterial = Enum.Material.Metal,
		Belt = Color3.fromRGB(60, 40, 25), Hat = "PlumedHelm", HatColor = Color3.fromRGB(190, 195, 205),
		Plume = Color3.fromRGB(200, 30, 30), Tabard = Color3.fromRGB(30, 60, 150), Cape = Color3.fromRGB(30, 50, 130),
		Pauldrons = Color3.fromRGB(175, 180, 190) },
	{ Name = "Royal Guard", Cost = 75000, XPBonus = 0.25,
		Shirt = Color3.fromRGB(160, 22, 32), ShirtMaterial = Enum.Material.Fabric,
		Pants = Color3.fromRGB(32, 32, 38), PantsMaterial = Enum.Material.Fabric,
		Belt = Color3.fromRGB(230, 180, 50), Hat = "CrownHelm", HatColor = Color3.fromRGB(205, 205, 215),
		Tabard = Color3.fromRGB(230, 180, 50), Cape = Color3.fromRGB(140, 15, 25),
		Pauldrons = Color3.fromRGB(230, 180, 50) },
	{ Name = "Black Knight", Cost = 250000, XPBonus = 0.35,
		Shirt = Color3.fromRGB(32, 32, 36), ShirtMaterial = Enum.Material.Metal,
		Pants = Color3.fromRGB(26, 26, 30), PantsMaterial = Enum.Material.Metal,
		Belt = Color3.fromRGB(20, 20, 22), Hat = "DarkHelm", HatColor = Color3.fromRGB(28, 28, 32),
		VisorGlow = Color3.fromRGB(255, 40, 40), Cape = Color3.fromRGB(14, 14, 18),
		Pauldrons = Color3.fromRGB(40, 40, 46) },
}

------------------------------------------------------------------------
-- SWORDS (forged at the Blacksmith). Each sword has a rarity.
------------------------------------------------------------------------
Config.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }
Config.Rarities = {
	Common = Color3.fromRGB(185, 185, 185),
	Uncommon = Color3.fromRGB(90, 205, 90),
	Rare = Color3.fromRGB(70, 145, 255),
	Epic = Color3.fromRGB(175, 95, 255),
	Legendary = Color3.fromRGB(255, 170, 40),
	Mythic = Color3.fromRGB(255, 70, 110),
}

-- Look fields: BladeColor/Material, BladeLength, BladeWidth, Ridge (centre line colour),
-- Guard colour/material/width, Grip, Pommel, Glow (neon details + light), Gem, Sparkles
Config.Swords = {
	{ Name = "Wooden Sword", Rarity = "Common", Cost = 0, Damage = 25,
		BladeColor = Color3.fromRGB(176, 128, 78), BladeMaterial = Enum.Material.Wood, BladeLength = 3.6, BladeWidth = 0.55,
		Ridge = Color3.fromRGB(104, 70, 40), GuardColor = Color3.fromRGB(104, 70, 40), GuardMaterial = Enum.Material.WoodPlanks, GuardWidth = 1.5,
		GuardRope = Color3.fromRGB(196, 170, 120), Grip = Color3.fromRGB(70, 45, 28), Pommel = Color3.fromRGB(104, 70, 40) },
	{ Name = "Iron Sword", Rarity = "Uncommon", Cost = 1000, Damage = 40,
		BladeColor = Color3.fromRGB(150, 150, 156), BladeMaterial = Enum.Material.Metal, BladeLength = 3.8, BladeWidth = 0.5,
		Ridge = Color3.fromRGB(112, 112, 118), GuardColor = Color3.fromRGB(70, 70, 76), GuardMaterial = Enum.Material.Metal, GuardWidth = 1.6,
		Grip = Color3.fromRGB(82, 56, 36), Pommel = Color3.fromRGB(70, 70, 76) },
	{ Name = "Steel Longsword", Rarity = "Uncommon", Cost = 3000, Damage = 60,
		BladeColor = Color3.fromRGB(200, 205, 215), BladeMaterial = Enum.Material.Metal, BladeLength = 4.4, BladeWidth = 0.5,
		Ridge = Color3.fromRGB(160, 165, 175), GuardColor = Color3.fromRGB(160, 165, 175), GuardMaterial = Enum.Material.Metal, GuardWidth = 1.8,
		Grip = Color3.fromRGB(50, 35, 25), Pommel = Color3.fromRGB(160, 165, 175) },
	{ Name = "Knight's Blade", Rarity = "Rare", Cost = 8000, Damage = 85,
		BladeColor = Color3.fromRGB(215, 220, 230), BladeMaterial = Enum.Material.Metal, BladeLength = 4.5, BladeWidth = 0.55,
		Ridge = Color3.fromRGB(230, 180, 50), GuardColor = Color3.fromRGB(230, 180, 50), GuardMaterial = Enum.Material.Metal, GuardWidth = 1.9,
		Grip = Color3.fromRGB(40, 60, 140), Pommel = Color3.fromRGB(230, 180, 50) },
	{ Name = "Silver Moonblade", Rarity = "Rare", Cost = 20000, Damage = 120,
		BladeColor = Color3.fromRGB(228, 232, 248), BladeMaterial = Enum.Material.Metal, BladeLength = 4.5, BladeWidth = 0.6,
		Ridge = Color3.fromRGB(120, 170, 255), GuardColor = Color3.fromRGB(205, 205, 215), GuardMaterial = Enum.Material.Metal, GuardWidth = 1.9,
		Grip = Color3.fromRGB(30, 40, 90), Pommel = Color3.fromRGB(205, 205, 215), Glow = Color3.fromRGB(120, 170, 255) },
	{ Name = "Runeblade", Rarity = "Epic", Cost = 50000, Damage = 170,
		BladeColor = Color3.fromRGB(62, 62, 78), BladeMaterial = Enum.Material.Metal, BladeLength = 4.6, BladeWidth = 0.6,
		Ridge = Color3.fromRGB(175, 95, 255), GuardColor = Color3.fromRGB(36, 30, 42), GuardMaterial = Enum.Material.Metal, GuardWidth = 2,
		Grip = Color3.fromRGB(70, 30, 110), Pommel = Color3.fromRGB(36, 30, 42), Glow = Color3.fromRGB(175, 95, 255), Gem = Color3.fromRGB(175, 95, 255) },
	{ Name = "Dragonfang", Rarity = "Epic", Cost = 120000, Damage = 240,
		BladeColor = Color3.fromRGB(150, 34, 26), BladeMaterial = Enum.Material.Metal, BladeLength = 4.8, BladeWidth = 0.65,
		Ridge = Color3.fromRGB(255, 120, 40), GuardColor = Color3.fromRGB(232, 222, 200), GuardMaterial = Enum.Material.SmoothPlastic, GuardWidth = 2.1,
		Grip = Color3.fromRGB(26, 22, 22), Pommel = Color3.fromRGB(232, 222, 200), Glow = Color3.fromRGB(255, 120, 40), Gem = Color3.fromRGB(255, 120, 40) },
	{ Name = "Kingsguard Greatsword", Rarity = "Legendary", Cost = 300000, Damage = 340,
		BladeColor = Color3.fromRGB(236, 236, 242), BladeMaterial = Enum.Material.Metal, BladeLength = 5.2, BladeWidth = 0.7,
		Ridge = Color3.fromRGB(255, 210, 80), GuardColor = Color3.fromRGB(240, 190, 55), GuardMaterial = Enum.Material.Metal, GuardWidth = 2.4,
		Grip = Color3.fromRGB(150, 20, 30), Pommel = Color3.fromRGB(240, 190, 55), Glow = Color3.fromRGB(255, 210, 80), Gem = Color3.fromRGB(220, 30, 40), Sparkles = true },
	{ Name = "Excalibur", Rarity = "Mythic", Cost = 1000000, Damage = 500,
		BladeColor = Color3.fromRGB(245, 248, 255), BladeMaterial = Enum.Material.Metal, BladeLength = 5, BladeWidth = 0.65,
		Ridge = Color3.fromRGB(140, 225, 255), GuardColor = Color3.fromRGB(255, 210, 80), GuardMaterial = Enum.Material.Metal, GuardWidth = 2.2,
		Grip = Color3.fromRGB(30, 50, 150), Pommel = Color3.fromRGB(255, 210, 80), Glow = Color3.fromRGB(140, 225, 255), Gem = Color3.fromRGB(90, 170, 255),
		Sparkles = true, GoldenRunes = true },
}

------------------------------------------------------------------------
-- UPGRADES shown in the Rock, Peasant and Blacksmith panels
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
		Description = "+10% gold per hit. The rock grows, glows and gains a rune.",
		MaxLevel = 25, BaseCost = 30, CostGrowth = 1.32, BonusPerLevel = 0.10,
		-- looks: each level adds 1.2% size, a bit of glow and sparkles, and one rune on the ground
		GrowthPerLevel = 0.012, LightPerLevel = 0.05, SparklesPerLevel = 0.3,
		RuneColor = Color3.fromRGB(170, 110, 255),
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
	PeasantOutfit = {
		Category = "Peasant", Name = "Royal Wardrobe", Kind = "Tier",
		Description = "Finer clothes and a grander title. Bonus XP from monsters.",
	},
	SwordTier = {
		Category = "Blacksmith", Name = "Sword", Kind = "Tier", RequiresBuilding = "Blacksmith",
		Description = "Forge a stronger sword.",
	},
}

Config.UpgradeOrder = {
	Rock = { "RockTier", "RockEnchant" },
	Peasant = { "PeasantPickaxe", "PeasantSpeed", "PeasantLuck", "PeasantOutfit" },
	Blacksmith = { "SwordTier" },
}

------------------------------------------------------------------------
-- CASTLE STAGES (bought on the glowing build pad, in order)
-- Bonus = extra multiplier on ALL gold you earn (mining + monsters)
------------------------------------------------------------------------
Config.CastleStages = {
	{ Id = "Palisade",    Name = "Wooden Palisade",   Cost = 60,     Bonus = 0.05, Description = "Sharpened stakes around your camp." },
	{ Id = "StoneWalls",  Name = "Stone Walls",       Cost = 350,    Bonus = 0.10, Description = "Real walls. Your land turns green." },
	{ Id = "Watchtowers", Name = "Watchtowers",       Cost = 1500,   Bonus = 0.10, Description = "Four towers with banner-colored roofs." },
	{ Id = "Blacksmith",  Name = "Blacksmith",        Cost = 3500,   Bonus = 0.05, Description = "A forge in your yard. Unlocks sword upgrades." },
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
		MaxHealth = 40, Damage = 6, Reward = 10, XP = 10, KillStat = "RatsKilled",
		WalkSpeed = 15, WanderSpeed = 7, HipHeight = 1,
		AggroRange = 30, AttackRange = 5, AttackCooldown = 1.1,
		RespawnTime = 6, LungeOnAttack = true,
	},
	Skeleton = {
		DisplayName = "Skeleton Warrior",
		MaxHealth = 120, Damage = 14, Reward = 40, XP = 35, KillStat = "SkeletonsKilled",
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
-- SKY (purple night + pixel-art moon)
-- If the world feels too dark, raise OutdoorAmbient / Ambient.
-- ClockTime: 0-24. Around 18-19 = dusk, 21+ = night.
------------------------------------------------------------------------
Config.Sky = {
	ClockTime = 21,
	Brightness = 2,
	ExposureCompensation = 1,    -- +1 = everything on screen, the sky included, is twice as bright
	Ambient = Color3.fromRGB(95, 75, 125),
	OutdoorAmbient = Color3.fromRGB(150, 120, 190),
	AtmosphereColor = Color3.fromRGB(165, 95, 230),
	AtmosphereDecay = Color3.fromRGB(110, 50, 170),
	AtmosphereDensity = 0.35,
	AtmosphereHaze = 2,
	Tint = Color3.fromRGB(238, 222, 255),   -- gentle purple colour grade over everything
	StarCount = 3000,

	MoonDirection = Vector3.new(0.35, 0.5, -1), -- where the moon hangs (behind the castles)
	MoonDistance = 800,                           -- studs from the camera
	MoonSize = 95,                                -- studs across (incl. its pixel glow)
	MoonPixels = 24,                              -- pixel grid size (lower = chunkier)
	MoonLight = Color3.fromRGB(246, 238, 255),
	MoonMid = Color3.fromRGB(214, 198, 240),
	MoonDark = Color3.fromRGB(170, 146, 212),
	MoonGlow = Color3.fromRGB(200, 160, 255),
}

------------------------------------------------------------------------
-- ROAD LANTERNS
------------------------------------------------------------------------
Config.Lanterns = {
	Spacing = 30,          -- studs between lanterns on each side of the road
	LightRange = 22,
	LightBrightness = 1.8,
	LightColor = Color3.fromRGB(255, 180, 90),
}

------------------------------------------------------------------------
-- PLAYER SWORD
------------------------------------------------------------------------
Config.Sword = {
	-- Name and damage now come from Config.Swords (forged at the Blacksmith)
	GripTilt = -90,   -- how the sword sits in the hand. If the blade points DOWN, change to 90
	Cooldown = 0.5,
	Range = 8,
}

------------------------------------------------------------------------
-- EXPERIENCE (only from slaying monsters for now)
-- XP needed to go from `level` to `level + 1` = Base + Factor * level ^ Power
------------------------------------------------------------------------
Config.Leveling = { Base = 40, Factor = 60, Power = 1.5 }

------------------------------------------------------------------------
-- HELPERS
------------------------------------------------------------------------
function Config.StageIndex(stageId)
	for index, stage in Config.CastleStages do
		if stage.Id == stageId then
			return index
		end
	end
	return nil
end

local function firstSwordOfRarity(rarity)
	for index, sword in Config.Swords do
		if sword.Rarity == rarity then
			return index
		end
	end
	return #Config.Swords
end

------------------------------------------------------------------------
-- ACHIEVEMENTS (shown in the Chronicle book)
-- Each one completes when player stat `Stat` reaches `Target`.
------------------------------------------------------------------------
Config.Achievements = {
	{ Name = "First Coins", Description = "Earn 100 gold.", Stat = "GoldEarned", Target = 100 },
	{ Name = "Merchant", Description = "Earn 10,000 gold.", Stat = "GoldEarned", Target = 10000 },
	{ Name = "Gold Hoarder", Description = "Earn 250,000 gold.", Stat = "GoldEarned", Target = 250000 },
	{ Name = "Millionaire", Description = "Earn 1,000,000 gold.", Stat = "GoldEarned", Target = 1000000 },
	{ Name = "Rat Catcher", Description = "Slay 10 giant rats.", Stat = "RatsKilled", Target = 10 },
	{ Name = "Pest Control", Description = "Slay 100 giant rats.", Stat = "RatsKilled", Target = 100 },
	{ Name = "Bone Breaker", Description = "Slay 10 skeletons.", Stat = "SkeletonsKilled", Target = 10 },
	{ Name = "Grave Warden", Description = "Slay 100 skeletons.", Stat = "SkeletonsKilled", Target = 100 },
	{ Name = "Seasoned", Description = "Reach level 5.", Stat = "Level", Target = 5 },
	{ Name = "Veteran", Description = "Reach level 15.", Stat = "Level", Target = 15 },
	{ Name = "Living Legend", Description = "Reach level 30.", Stat = "Level", Target = 30 },
	{ Name = "Behind Stone Walls", Description = "Build the Stone Walls.", Stat = "CastleStage", Target = Config.StageIndex("StoneWalls") },
	{ Name = "Hammer & Anvil", Description = "Build the Blacksmith.", Stat = "CastleStage", Target = Config.StageIndex("Blacksmith") },
	{ Name = "Master Builder", Description = "Complete your castle.", Stat = "CastleStage", Target = #Config.CastleStages },
	{ Name = "Awakened Stone", Description = "Awaken the Emerald Monolith.", Stat = "RockTier", Target = 3 },
	{ Name = "Heart of the Dragon", Description = "Awaken the Dragon's Heart.", Stat = "RockTier", Target = #Config.RockTiers },
	{ Name = "Fresh From the Forge", Description = "Forge your first new sword.", Stat = "SwordTier", Target = 2 },
	{ Name = "Epic Arsenal", Description = "Forge an Epic sword.", Stat = "SwordTier", Target = firstSwordOfRarity("Epic") },
	{ Name = "The Once and Future King", Description = "Wield Excalibur.", Stat = "SwordTier", Target = #Config.Swords },
	{ Name = "Promoted", Description = "Give your peasant finer clothes.", Stat = "PeasantOutfit", Target = 2 },
	{ Name = "The Black Knight", Description = "Your peasant becomes the Black Knight.", Stat = "PeasantOutfit", Target = #Config.Outfits },
	{ Name = "Hard Lessons", Description = "Die for the first time.", Stat = "Deaths", Target = 1 },
}

return Config
