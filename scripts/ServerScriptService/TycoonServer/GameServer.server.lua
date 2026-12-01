--[[
	GameServer  (Script)  <-- the only server Script; everything else is a ModuleScript
	Location: ServerScriptService > TycoonServer > GameServer

	Starts every system in the right order and wires up joining / leaving players.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))

local modules = script.Parent
local Remotes = require(modules.Remotes)
local PlayerData = require(modules.PlayerData)
local WorldBuilder = require(modules.WorldBuilder)
local PlotManager = require(modules.PlotManager)
local UpgradeService = require(modules.UpgradeService)
local MiningService = require(modules.MiningService)
local MobService = require(modules.MobService)
local CombatService = require(modules.CombatService)

WorldBuilder.Build()
PlotManager.Init()
UpgradeService.Init()
MiningService.Start()
MobService.Start()

-- Dying costs you most of the gold you are carrying
local function onDied(player)
	local stats = PlayerData.Get(player)
	if not stats then
		return
	end
	local lost = math.floor(stats.Gold * Config.DeathGoldLoss)
	PlayerData.Set(player, "Gold", stats.Gold - lost)
	PlayerData.Increment(player, "Deaths", 1)
	Remotes.Notify:FireClient(player, string.format("You died and lost %s gold (%d%%)!",
		Format.Number(lost), math.floor(Config.DeathGoldLoss * 100 + 0.5)), "error")
end

local function onCharacterAdded(player, character)
	task.spawn(CombatService.GiveSword, player)
	task.spawn(function()
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			humanoid.Died:Once(function()
				onDied(player)
			end)
		end
	end)
	PlotManager.TeleportToPlot(player, character)
end

local function onPlayerAdded(player)
	PlayerData.Init(player)
	local plot = PlotManager.Claim(player)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end

	if plot then
		Remotes.Notify:FireClient(player,
			"Welcome, " .. player.DisplayName .. "! Your peasant is mining the mysterious rock. Step on the golden pad to build your castle.",
			"success")
	else
		Remotes.Notify:FireClient(player, "All castles are taken! You can still hunt monsters for gold.", "error")
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	PlotManager.Release(player)
	UpgradeService.Forget(player)
	PlayerData.Remove(player)
end)

print("[Castle Tycoon] Server ready.")
