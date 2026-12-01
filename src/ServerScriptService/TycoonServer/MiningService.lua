--[[
	MiningService  (ModuleScript)
	Location: ServerScriptService > TycoonServer > MiningService

	The "conveyor" of this tycoon: every owned plot's peasant hits the rock
	on a timer. Each hit pays gold (sometimes a critical hit) and tells all
	clients to play the swing animation.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Economy = require(ReplicatedStorage:WaitForChild("TycoonShared"):WaitForChild("Economy"))

local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local PlotManager = require(script.Parent.PlotManager)

local MiningService = {}

local rng = Random.new()

function MiningService.Start()
	RunService.Heartbeat:Connect(function(deltaTime)
		for _, plot in PlotManager.GetPlots() do
			local owner = plot.Owner
			local stats = owner and PlayerData.Get(owner)
			if stats then
				local interval = Economy.SwingInterval(stats.PeasantSpeed)
				plot.SwingTimer += deltaTime
				if plot.SwingTimer >= interval then
					plot.SwingTimer = math.min(plot.SwingTimer - interval, interval)

					local amount = Economy.GoldPerHit(stats)
					local isCrit = rng:NextNumber() < Economy.CritChance(stats.PeasantLuck)
					if isCrit then
						amount *= Economy.CritMultiplier()
					end
					PlayerData.AddGold(owner, amount)
					Remotes.MineHit:FireAllClients(plot.Index, amount, isCrit)
				end
			end
		end
	end)
end

return MiningService
