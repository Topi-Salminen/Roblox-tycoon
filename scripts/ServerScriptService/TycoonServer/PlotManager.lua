--[[
	PlotManager  (ModuleScript)
	Location: ServerScriptService > TycoonServer > PlotManager

	Creates the plots, gives each joining player a free plot, handles the
	build pad (castle purchases) and the Rock / Peasant prompts, and resets a
	plot when its owner leaves.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))

local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local PlotBuilder = require(script.Parent.PlotBuilder)
local CastleBuilder = require(script.Parent.CastleBuilder)

local PlotManager = {}

local plots = {}
local plotByPlayer = {}
local padCooldown = {}   -- [player] = os.clock() when the pad can be used again
local lastPadError = {}  -- [player] = os.clock() of the last "not enough gold" message

local function notify(player, text, kind)
	Remotes.Notify:FireClient(player, text, kind or "info")
end

local function playerFromHit(hit)
	local character = hit:FindFirstAncestorOfClass("Model")
	return character and Players:GetPlayerFromCharacter(character)
end

------------------------------------------------------------------------
-- CASTLE PURCHASES
------------------------------------------------------------------------
function PlotManager.TryBuyCastleStage(player)
	local plot = plotByPlayer[player]
	local stats = PlayerData.Get(player)
	if not plot or not stats then
		return false
	end

	local nextStage = stats.CastleStage + 1
	local def = Config.CastleStages[nextStage]
	if not def then
		return false
	end

	if not PlayerData.TrySpend(player, def.Cost) then
		local now = os.clock()
		if not lastPadError[player] or now - lastPadError[player] > 3 then
			lastPadError[player] = now
			notify(player, string.format("You need %s more gold to build the %s.",
				Format.Number(def.Cost - stats.Gold), def.Name), "error")
		end
		return false
	end

	PlayerData.Set(player, "CastleStage", nextStage)
	CastleBuilder.BuildStage(plot, nextStage, true)
	PlotBuilder.UpdateButton(plot, nextStage + 1)
	notify(player, string.format("%s built! All gold you earn is now %s.",
		def.Name, Format.Multiplier(Economy.CastleMultiplier(nextStage))), "success")
	return true
end

local function onPadTouched(plot, hit)
	local player = playerFromHit(hit)
	if not player or plot.Owner ~= player then
		return
	end
	local now = os.clock()
	if padCooldown[player] and now < padCooldown[player] then
		return
	end
	padCooldown[player] = now + 0.5
	if PlotManager.TryBuyCastleStage(player) then
		padCooldown[player] = now + 1.5 -- small pause so you don't buy two stages by accident
	end
end

------------------------------------------------------------------------
-- PROMPTS (E on the rock, F on the peasant)
------------------------------------------------------------------------
local function onPrompt(plot, player, panelName)
	if plot.Owner ~= player then
		if plot.Owner then
			notify(player, "This belongs to " .. plot.Owner.DisplayName .. ".", "error")
		else
			notify(player, "This plot has no owner.", "error")
		end
		return
	end
	Remotes.OpenPanel:FireClient(player, panelName)
end

------------------------------------------------------------------------
-- SETUP / CLAIM / RELEASE
------------------------------------------------------------------------
function PlotManager.Init()
	local folder = Instance.new("Folder")
	folder.Name = "Plots"
	folder.Parent = workspace

	for index = 1, Config.PlotCount do
		local plot = PlotBuilder.CreatePlot(index, folder)
		plots[index] = plot

		plot.ButtonPad.Touched:Connect(function(hit)
			onPadTouched(plot, hit)
		end)
		plot.RockPrompt.Triggered:Connect(function(player)
			onPrompt(plot, player, "Rock")
		end)
		-- The peasant and the blacksmith get rebuilt, so their prompts call these handlers
		plot.PromptHandlers = {
			Peasant = function(player)
				onPrompt(plot, player, "Peasant")
			end,
			Blacksmith = function(player)
				onPrompt(plot, player, "Blacksmith")
			end,
		}
	end
end

function PlotManager.Claim(player)
	for _, plot in plots do
		if not plot.Owner then
			plot.Owner = player
			plot.SwingTimer = 0
			plotByPlayer[player] = plot
			player:SetAttribute("PlotIndex", plot.Index)
			plot.Model:SetAttribute("OwnerUserId", player.UserId)

			-- make the plot match the player's stats
			local stats = PlayerData.Get(player)
			PlotBuilder.SetOwner(plot, player)
			PlotBuilder.BuildRock(plot, stats.RockTier, stats.RockEnchant, false)
			plot.PickaxeTier = stats.PeasantPickaxe
			PlotBuilder.BuildPeasant(plot, stats.PeasantOutfit, false)
			for stage = 1, stats.CastleStage do
				CastleBuilder.BuildStage(plot, stage, false)
			end
			PlotBuilder.UpdateButton(plot, stats.CastleStage + 1)
			return plot
		end
	end
	return nil
end

function PlotManager.Release(player)
	padCooldown[player] = nil
	lastPadError[player] = nil
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	plotByPlayer[player] = nil

	plot.Owner = nil
	plot.Model:SetAttribute("OwnerUserId", nil)
	CastleBuilder.Reset(plot)
	PlotBuilder.BuildCamp(plot, false)
	PlotBuilder.BuildRock(plot, 1, 0, false)
	plot.PickaxeTier = 1
	PlotBuilder.BuildPeasant(plot, 1, false)
	PlotBuilder.SetOwner(plot, nil)
	PlotBuilder.UpdateButton(plot, nil)
end

function PlotManager.GetPlot(player)
	return plotByPlayer[player]
end

function PlotManager.GetPlots()
	return plots
end

-- Puts a freshly spawned character at their castle gate
function PlotManager.TeleportToPlot(player, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	task.wait(0.1)
	if not character.Parent then
		return
	end
	local plot = plotByPlayer[player]
	if plot then
		character:PivotTo(plot.SpawnCFrame)
	else
		character:PivotTo(CFrame.new(Config.HubSpawn + Vector3.new(0, 4, 0)))
	end
end

return PlotManager
