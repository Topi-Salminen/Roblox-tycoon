--[[
	Economy  (ModuleScript)
	Location: ReplicatedStorage > TycoonShared > Economy

	All the math: upgrade costs, gold per hit, swing speed, crit chance and
	castle bonus. Used by the server (to charge and pay) and by the UI
	(to show prices), so they can never disagree.
]]

local Config = require(script.Parent:WaitForChild("Config"))
local Format = require(script.Parent:WaitForChild("Format"))

local Economy = {}

local function tierList(upgradeId)
	if upgradeId == "RockTier" then
		return Config.RockTiers
	elseif upgradeId == "PeasantPickaxe" then
		return Config.PickaxeTiers
	elseif upgradeId == "PeasantOutfit" then
		return Config.Outfits
	elseif upgradeId == "SwordTier" then
		return Config.Swords
	end
	return nil
end

function Economy.GetMaxLevel(upgradeId)
	local def = Config.Upgrades[upgradeId]
	if not def then
		return 0
	end
	if def.Kind == "Tier" then
		return #tierList(upgradeId)
	end
	return def.MaxLevel
end

-- Cost to go from `level` to `level + 1`. Returns nil when maxed.
function Economy.GetCost(upgradeId, level)
	local def = Config.Upgrades[upgradeId]
	if not def or level >= Economy.GetMaxLevel(upgradeId) then
		return nil
	end
	if def.Kind == "Tier" then
		return tierList(upgradeId)[level + 1].Cost
	end
	return math.floor(def.BaseCost * def.CostGrowth ^ level)
end

function Economy.EnchantMultiplier(level)
	return 1 + Config.Upgrades.RockEnchant.BonusPerLevel * level
end

function Economy.SwingInterval(level)
	local def = Config.Upgrades.PeasantSpeed
	return math.max(def.MinInterval, def.BaseInterval * def.IntervalMultiplier ^ level)
end

function Economy.CritChance(level)
	return Config.Upgrades.PeasantLuck.ChancePerLevel * level
end

function Economy.CritMultiplier()
	return Config.Upgrades.PeasantLuck.CritMultiplier
end

function Economy.CastleMultiplier(stage)
	local multiplier = 1
	for i = 1, math.min(stage or 0, #Config.CastleStages) do
		multiplier += Config.CastleStages[i].Bonus
	end
	return multiplier
end

-- Bonus XP from monsters thanks to the peasant's outfit (0.1 = +10%)
function Economy.XPBonus(outfitTier)
	local outfit = Config.Outfits[outfitTier] or Config.Outfits[1]
	return outfit.XPBonus
end

-- XP needed to go from `level` to `level + 1`
function Economy.XPToNext(level)
	local l = Config.Leveling
	return math.floor(l.Base + l.Factor * level ^ l.Power)
end

-- Is the building an upgrade needs (e.g. the Blacksmith) already built?
function Economy.HasBuilding(stats, buildingId)
	if not buildingId then
		return true
	end
	local index = Config.StageIndex(buildingId)
	return index ~= nil and stats.CastleStage >= index
end

function Economy.SwordDamage(swordTier)
	local sword = Config.Swords[swordTier] or Config.Swords[1]
	return sword.Damage
end

-- Gold from one normal (non-crit) pickaxe hit
function Economy.GoldPerHit(stats)
	local rock = Config.RockTiers[stats.RockTier] or Config.RockTiers[1]
	local pickaxe = Config.PickaxeTiers[stats.PeasantPickaxe] or Config.PickaxeTiers[1]
	return rock.GoldPerHit
		* Economy.EnchantMultiplier(stats.RockEnchant)
		* pickaxe.Multiplier
		* Economy.CastleMultiplier(stats.CastleStage)
end

-- Average mining income per second (crits included)
function Economy.GoldPerSecond(stats)
	local averageCrit = 1 + Economy.CritChance(stats.PeasantLuck) * (Economy.CritMultiplier() - 1)
	return Economy.GoldPerHit(stats) * averageCrit / Economy.SwingInterval(stats.PeasantSpeed)
end

-- Text for the UI. Returns (currentText, nextText). nextText is nil when maxed.
function Economy.Describe(upgradeId, level)
	if upgradeId == "RockTier" then
		local function text(tier)
			return tier and string.format("%s (%s gold/hit)", tier.Name, Format.Number(tier.GoldPerHit)) or nil
		end
		return text(Config.RockTiers[level]), text(Config.RockTiers[level + 1])

	elseif upgradeId == "RockEnchant" then
		local def = Config.Upgrades.RockEnchant
		local function text(l)
			return string.format("+%d%% gold per hit", math.floor(def.BonusPerLevel * l * 100 + 0.5))
		end
		return text(level), (level < def.MaxLevel) and text(level + 1) or nil

	elseif upgradeId == "PeasantPickaxe" then
		local function text(tier)
			return tier and string.format("%s (x%g gold)", tier.Name, tier.Multiplier) or nil
		end
		return text(Config.PickaxeTiers[level]), text(Config.PickaxeTiers[level + 1])

	elseif upgradeId == "PeasantSpeed" then
		local def = Config.Upgrades.PeasantSpeed
		local function text(l)
			return string.format("1 swing every %.2fs", Economy.SwingInterval(l))
		end
		return text(level), (level < def.MaxLevel) and text(level + 1) or nil

	elseif upgradeId == "PeasantLuck" then
		local def = Config.Upgrades.PeasantLuck
		local function text(l)
			return string.format("%g%% chance of x%d gold", Economy.CritChance(l) * 100, def.CritMultiplier)
		end
		return text(level), (level < def.MaxLevel) and text(level + 1) or nil

	elseif upgradeId == "PeasantOutfit" then
		local function text(outfit)
			return outfit and string.format("%s (+%d%% XP)", outfit.Name, math.floor(outfit.XPBonus * 100 + 0.5)) or nil
		end
		return text(Config.Outfits[level]), text(Config.Outfits[level + 1])

	elseif upgradeId == "SwordTier" then
		local function text(sword)
			return sword and string.format("%s [%s] - %d damage", sword.Name, sword.Rarity, sword.Damage) or nil
		end
		return text(Config.Swords[level]), text(Config.Swords[level + 1])
	end
	return "", nil
end

return Economy
