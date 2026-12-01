--[[
	PlayerData  (ModuleScript)
	Location: ServerScriptService > TycoonServer > PlayerData

	Holds each player's stats while they are in the server.
	Stats are mirrored to Player attributes so the client UI can read them,
	and Gold / Castle are shown on the leaderboard.

	NOTE: Nothing is saved yet (no DataStore) - this build is for testing.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Economy = require(Shared:WaitForChild("Economy"))

local PlayerData = {}
local profiles = {}

function PlayerData.Init(player)
	local stats = table.clone(Config.DefaultStats)
	profiles[player] = stats

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local goldValue = Instance.new("StringValue")
	goldValue.Name = "Gold"
	goldValue.Value = Format.Number(stats.Gold)
	goldValue.Parent = leaderstats

	local levelValue = Instance.new("IntValue")
	levelValue.Name = "Level"
	levelValue.Value = stats.Level
	levelValue.Parent = leaderstats

	local castleValue = Instance.new("IntValue")
	castleValue.Name = "Castle"
	castleValue.Value = stats.CastleStage
	castleValue.Parent = leaderstats

	leaderstats.Parent = player

	for key, value in stats do
		player:SetAttribute(key, value)
	end
	return stats
end

function PlayerData.Get(player)
	return profiles[player]
end

function PlayerData.Set(player, key, value)
	local stats = profiles[player]
	if not stats then
		return
	end
	stats[key] = value
	player:SetAttribute(key, value)

	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		if key == "Gold" then
			leaderstats.Gold.Value = Format.Number(value)
		elseif key == "CastleStage" then
			leaderstats.Castle.Value = value
		elseif key == "Level" then
			leaderstats.Level.Value = value
		end
	end
end

function PlayerData.AddGold(player, amount)
	local stats = profiles[player]
	if stats then
		PlayerData.Set(player, "Gold", stats.Gold + amount)
		if amount > 0 then
			PlayerData.Set(player, "GoldEarned", stats.GoldEarned + amount)
		end
	end
end

function PlayerData.Increment(player, key, amount)
	local stats = profiles[player]
	if stats then
		PlayerData.Set(player, key, (stats[key] or 0) + (amount or 1))
	end
end

-- Adds experience and handles level-ups. Returns how many levels were gained.
function PlayerData.AddXP(player, amount)
	local stats = profiles[player]
	if not stats then
		return 0
	end
	local xp = stats.XP + amount
	local level = stats.Level
	local gained = 0
	while xp >= Economy.XPToNext(level) do
		xp -= Economy.XPToNext(level)
		level += 1
		gained += 1
	end
	if gained > 0 then
		PlayerData.Set(player, "Level", level)
	end
	PlayerData.Set(player, "XP", xp)
	return gained
end

-- Returns true and takes the gold if the player can afford it
function PlayerData.TrySpend(player, cost)
	local stats = profiles[player]
	if not stats or stats.Gold < cost then
		return false
	end
	PlayerData.Set(player, "Gold", stats.Gold - cost)
	return true
end

function PlayerData.Remove(player)
	profiles[player] = nil
end

return PlayerData
