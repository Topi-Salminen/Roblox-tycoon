--[[
	UpgradeService  (ModuleScript)
	Location: ServerScriptService > TycoonServer > UpgradeService

	Handles "Buy" clicks from the Rock and Peasant panels.
	The server always re-checks the price; the client can't cheat it.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))

local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)
local PlotBuilder = require(script.Parent.PlotBuilder)
local CombatService = require(script.Parent.CombatService)

local UpgradeService = {}

local lastRequest = {}

local function handleRequest(player, upgradeId)
	-- tiny rate limit against spam clicking
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.15 then
		return false, "Slow down!"
	end
	lastRequest[player] = now

	if typeof(upgradeId) ~= "string" or not Config.Upgrades[upgradeId] then
		return false, "Unknown upgrade."
	end
	local stats = PlayerData.Get(player)
	local plot = PlotManager.GetPlot(player)
	if not stats or not plot then
		return false, "You need a castle plot first."
	end

	local def = Config.Upgrades[upgradeId]
	if not Economy.HasBuilding(stats, def.RequiresBuilding) then
		local stage = Config.CastleStages[Config.StageIndex(def.RequiresBuilding)]
		return false, "Build the " .. (stage and stage.Name or def.RequiresBuilding) .. " first!"
	end
	local level = stats[upgradeId]
	local cost = Economy.GetCost(upgradeId, level)
	if not cost then
		return false, def.Name .. " is already maxed!"
	end
	if not PlayerData.TrySpend(player, cost) then
		return false, string.format("You need %s more gold.", Format.Number(cost - stats.Gold))
	end

	local newLevel = level + 1
	PlayerData.Set(player, upgradeId, newLevel)

	if upgradeId == "RockTier" then
		PlotBuilder.BuildRock(plot, newLevel, stats.RockEnchant, true)
		return true, "The rock awakens: " .. Config.RockTiers[newLevel].Name .. "!"
	elseif upgradeId == "RockEnchant" then
		PlotBuilder.BuildRock(plot, stats.RockTier, newLevel, false) -- grows a bit + new rune
	elseif upgradeId == "PeasantPickaxe" then
		PlotBuilder.SetPickaxe(plot, newLevel)
		return true, "Your peasant now wields a " .. Config.PickaxeTiers[newLevel].Name .. "!"
	elseif upgradeId == "PeasantOutfit" then
		PlotBuilder.BuildPeasant(plot, newLevel, true)
		local outfit = Config.Outfits[newLevel]
		return true, string.format("Your peasant is now a %s! (+%d%% XP from monsters)", outfit.Name, math.floor(outfit.XPBonus * 100 + 0.5))
	elseif upgradeId == "SwordTier" then
		CombatService.RefreshSword(player)
		local sword = Config.Swords[newLevel]
		return true, string.format("You forged the %s [%s]!", sword.Name, sword.Rarity)
	end
	return true, string.format("%s upgraded to level %d!", def.Name, newLevel)
end

function UpgradeService.Init()
	Remotes.RequestUpgrade.OnServerInvoke = function(player, upgradeId)
		local ok, success, message = pcall(handleRequest, player, upgradeId)
		if not ok then
			warn("[UpgradeService] " .. tostring(success))
			return false, "Something went wrong."
		end
		return success, message
	end
end

function UpgradeService.Forget(player)
	lastRequest[player] = nil
end

return UpgradeService
