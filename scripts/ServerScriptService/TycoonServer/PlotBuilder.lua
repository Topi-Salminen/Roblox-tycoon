--[[
	PlotBuilder  (ModuleScript)
	Location: ServerScriptService > TycoonServer > PlotBuilder

	Builds everything on a plot that is NOT a castle stage:
	floor, the mysterious rock, the peasant, the starting camp, the owner
	sign and the glowing build pad. Everything is made from code, so you
	don't need to model anything in Studio.

	Plot-local coordinates: (0,0,0) is the centre of the plot floor.
	+Z is the FRONT of the plot (the gate side, facing the monster lands).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Format = require(Shared:WaitForChild("Format"))
local Build = require(script.Parent.Build)

local C = Build.Colors
local M = Enum.Material

local PlotBuilder = {}

local PEASANT_OFFSET = Vector3.new(9.5, 0, 0)
local BUTTON_OFFSET = Vector3.new(-16, 0, 24)
local REST_ANGLE = math.rad(40)

-- Big rough chunks that make up the rock (scaled by tier)
local ROCK_CHUNKS = {
	{ Size = Vector3.new(8, 7, 8), Offset = Vector3.new(0, 3.5, 0), Rot = Vector3.new(10, 25, 5) },
	{ Size = Vector3.new(6, 6, 6), Offset = Vector3.new(-2.2, 5.4, 1), Rot = Vector3.new(30, 10, 20) },
	{ Size = Vector3.new(5.5, 5, 6), Offset = Vector3.new(1.8, 6, -1.5), Rot = Vector3.new(-15, 40, 10) },
	{ Size = Vector3.new(4, 4, 4), Offset = Vector3.new(0.4, 8.2, 0.4), Rot = Vector3.new(45, 45, 0) },
}

local function at(plot, x, y, z)
	return plot.Origin * CFrame.new(x, y, z)
end
PlotBuilder.At = at

local function makeBillboard(parent, size, offset, maxDistance)
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffsetWorldSpace = offset
	gui.MaxDistance = maxDistance or 80
	gui.LightInfluence = 0
	gui.Parent = parent
	return gui
end

local function makeLabel(parent, props)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	label.Font = Build.TitleFont
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	for key, value in props or {} do
		label[key] = value
	end
	label.Parent = parent
	return label
end

local function makePrompt(parent, actionText, objectText, keyCode)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = keyCode
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	return prompt
end

------------------------------------------------------------------------
-- PLOT
------------------------------------------------------------------------
function PlotBuilder.CreatePlot(index, parentFolder)
	local x = (index - (Config.PlotCount + 1) / 2) * Config.PlotSpacing
	local origin = CFrame.new(x, Config.PlotFloorY, Config.PlotRowZ)

	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	model:SetAttribute("PlotIndex", index)
	model.Parent = parentFolder

	local plot = {
		Index = index,
		Model = model,
		Origin = origin,
		Color = Config.PlotColors[((index - 1) % #Config.PlotColors) + 1],
		Owner = nil,
		SwingTimer = 0,
		SpawnCFrame = origin * CFrame.new(0, 4, 30), -- just inside the gate, facing the rock
	}

	local size = Config.PlotSize
	local half = size / 2
	plot.Floor = Build.Part(model, {
		Name = "Floor", Size = Vector3.new(size, 0.4, size), CFrame = at(plot, 0, -0.2, 0),
		Material = M.Ground, Color = C.Mud,
	})
	-- Coloured border so each plot is easy to tell apart
	local trims = {
		{ 0, half - 0.5, size, 1 },
		{ 0, -half + 0.5, size, 1 },
		{ half - 0.5, 0, 1, size },
		{ -half + 0.5, 0, 1, size },
	}
	for _, t in trims do
		Build.Part(model, {
			Name = "Trim", Size = Vector3.new(t[3], 0.12, t[4]), CFrame = at(plot, t[1], 0.06, t[2]),
			Material = M.SmoothPlastic, Color = plot.Color, CanCollide = false,
		})
	end

	plot.CastleFolder = Instance.new("Folder")
	plot.CastleFolder.Name = "Castle"
	plot.CastleFolder.Parent = model

	-- Invisible anchor for the rock's prompt (so the prompt survives rock rebuilds)
	plot.RockPromptPart = Build.Part(model, {
		Name = "RockPrompt", Size = Vector3.new(1, 1, 1), CFrame = at(plot, 0, 4, 0),
		Transparency = 1, CanCollide = false, CanTouch = false,
	})
	plot.RockPrompt = makePrompt(plot.RockPromptPart, "Upgrade Rock", "Mysterious Rock", Enum.KeyCode.E)

	PlotBuilder.BuildRock(plot, 1, false)
	PlotBuilder.BuildPeasant(plot)
	PlotBuilder.BuildCamp(plot, false)
	PlotBuilder.BuildSign(plot)
	PlotBuilder.BuildButton(plot)
	PlotBuilder.UpdateButton(plot, nil)
	return plot
end

------------------------------------------------------------------------
-- THE MYSTERIOUS ROCK
------------------------------------------------------------------------
function PlotBuilder.BuildRock(plot, tierIndex, animate)
	local tier = Config.RockTiers[tierIndex] or Config.RockTiers[1]

	local old = plot.Model:FindFirstChild("Rock")
	if old then
		old.Name = "RockOld"
		if animate then
			Build.AnimateOut(old, 0.4)
		else
			old:Destroy()
		end
	end

	local rock = Instance.new("Model")
	rock.Name = "Rock"
	rock.Parent = plot.Model

	local s = tier.Scale
	local base = at(plot, 0, 0, 0)
	local rng = Random.new(7) -- same seed = same shape every time

	local core
	for i, chunk in ROCK_CHUNKS do
		local part = Build.Part(rock, {
			Name = (i == 1) and "Core" or "Chunk",
			Size = chunk.Size * s,
			CFrame = base * CFrame.new(chunk.Offset * s)
				* CFrame.Angles(math.rad(chunk.Rot.X), math.rad(chunk.Rot.Y), math.rad(chunk.Rot.Z)),
			Material = M.Slate,
			Color = tier.Body,
		})
		if i == 1 then
			core = part
		end
	end
	rock.PrimaryPart = core

	-- Glowing crystals poking out of the rock
	for i = 1, 7 do
		local angle = (i / 7) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local direction = Vector3.new(math.cos(angle), rng:NextNumber(0.5, 1.1), math.sin(angle)).Unit
		local root = base.Position + Vector3.new(0, (4 + rng:NextNumber(0, 2.5)) * s, 0)
		local length = rng:NextNumber(3, 5) * s
		local centre = root + direction * (2.4 * s + length / 2)
		Build.Part(rock, {
			Name = "Crystal",
			Size = Vector3.new(0.9 * s, 0.9 * s, length),
			CFrame = CFrame.lookAt(centre, centre + direction) * CFrame.Angles(0, 0, math.rad(45)),
			Material = M.Neon, Color = tier.Glow, CanCollide = false,
		})
	end
	Build.Part(rock, {
		Name = "Crystal",
		Size = Vector3.new(1.4 * s, 4.5 * s, 1.4 * s),
		CFrame = CFrame.new(base.Position + Vector3.new(0, 9.5 * s, 0)) * CFrame.Angles(0, math.rad(45), math.rad(8)),
		Material = M.Neon, Color = tier.Glow, CanCollide = false,
	})

	Build.Light(core, tier.Glow, 18 * s, 2)

	-- Ambient sparkles rising from the top
	local topAttachment = Instance.new("Attachment")
	topAttachment.Name = "TopAttachment"
	topAttachment.Parent = core
	topAttachment.WorldCFrame = CFrame.new(base.Position + Vector3.new(0, 8 * s, 0))
	Build.Sparkles(topAttachment, tier.Glow, 8)

	-- Burst emitter used by the client every time the pickaxe hits
	local hitPosition = (base * CFrame.new(3.6 * s, 4.5, 0)).Position
	local hitAttachment = Instance.new("Attachment")
	hitAttachment.Name = "HitPoint"
	hitAttachment.Parent = core
	hitAttachment.WorldCFrame = CFrame.lookAt(hitPosition, hitPosition + (base.RightVector))
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "HitSparks"
	sparks.Rate = 0
	sparks.Color = ColorSequence.new(tier.Glow)
	sparks.LightEmission = 0.8
	sparks.Lifetime = NumberRange.new(0.3, 0.6)
	sparks.Speed = NumberRange.new(10, 18)
	sparks.SpreadAngle = Vector2.new(45, 45)
	sparks.Acceleration = Vector3.new(0, -40, 0)
	sparks.EmissionDirection = Enum.NormalId.Front
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Parent = hitAttachment

	-- Floating name above the rock
	local nameGui = makeBillboard(core, UDim2.fromOffset(260, 36), Vector3.new(0, 7.5 * s, 0), 90)
	makeLabel(nameGui, { Text = tier.Name, TextColor3 = tier.Glow })

	plot.Rock = rock
	if plot.RockPrompt then
		plot.RockPrompt.ObjectText = tier.Name
	end
	if animate then
		Build.AnimateIn(rock, 0.5)
	end
	return rock
end

------------------------------------------------------------------------
-- THE PEASANT
------------------------------------------------------------------------
function PlotBuilder.BuildPeasant(plot)
	local model = Instance.new("Model")
	model.Name = "Peasant"
	model.Parent = plot.Model -- parent first so the arm welds work

	local position = (plot.Origin * CFrame.new(PEASANT_OFFSET)).Position
	local pc = CFrame.lookAt(position, plot.Origin.Position) -- faces the rock

	local function body(name, size, offset, color, material)
		return Build.Part(model, {
			Name = name, Size = size, CFrame = pc * CFrame.new(offset),
			Color = color, Material = material or M.SmoothPlastic,
		})
	end

	body("LeftLeg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), C.Pants)
	body("RightLeg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), C.Pants)
	local torso = body("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), C.Tunic, M.Fabric)
	body("Belt", Vector3.new(2.05, 0.35, 1.05), Vector3.new(0, 2.15, 0), C.WoodDark)
	body("LeftArm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), C.Tunic, M.Fabric)
	local head = body("Head", Vector3.new(1.25, 1.25, 1.25), Vector3.new(0, 4.63, 0), C.Skin)

	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	Build.VCyl(model, pc * CFrame.new(0, 5.32, 0), 0.15, 2.7, { Name = "HatBrim", Color = C.Straw, Material = M.Fabric })
	Build.VCyl(model, pc * CFrame.new(0, 5.7, 0), 0.7, 1.4, { Name = "HatTop", Color = C.Straw, Material = M.Fabric })

	-- Swinging arm: everything is welded to an anchored "ArmPivot" at the shoulder.
	-- The client rotates ArmPivot to animate the swing.
	local base = pc * CFrame.new(1.5, 4, 0)
	local pivot = Build.Part(model, {
		Name = "ArmPivot", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = base,
		Transparency = 1, CanCollide = false, CanTouch = false, CanQuery = false,
	})
	pivot:SetAttribute("BaseCFrame", base)

	local function armPart(name, size, offset, color, material)
		local part = Build.Part(model, {
			Name = name, Size = size, CFrame = base * CFrame.new(offset),
			Color = color, Material = material or M.SmoothPlastic,
			Anchored = false, CanCollide = false, Massless = true,
		})
		Build.Weld(pivot, part)
		return part
	end

	armPart("RightArm", Vector3.new(1, 2, 1), Vector3.new(0, -1, 0), C.Tunic, M.Fabric)
	armPart("PickaxeHandle", Vector3.new(0.3, 3.4, 0.3), Vector3.new(0, -3.4, 0), C.Wood, M.Wood)
	armPart("PickaxeHead", Vector3.new(0.4, 0.5, 3.2), Vector3.new(0, -5.0, 0), C.Wood)
	armPart("PickaxeHead", Vector3.new(0.28, 0.32, 0.7), Vector3.new(0, -5.0, -1.9), C.Wood)
	armPart("PickaxeHead", Vector3.new(0.28, 0.32, 0.7), Vector3.new(0, -5.0, 1.9), C.Wood)

	pivot.CFrame = base * CFrame.Angles(REST_ANGLE, 0, 0) -- resting pose

	local tag = makeBillboard(head, UDim2.fromOffset(120, 26), Vector3.new(0, 1.9, 0), 50)
	makeLabel(tag, { Text = "Peasant", TextColor3 = Color3.fromRGB(240, 225, 180) })

	plot.Peasant = model
	plot.PeasantPrompt = makePrompt(torso, "Upgrade Peasant", "Peasant", Enum.KeyCode.F)
	PlotBuilder.SetPickaxe(plot, 1)
	return model
end

function PlotBuilder.SetPickaxe(plot, tierIndex)
	local tier = Config.PickaxeTiers[tierIndex] or Config.PickaxeTiers[1]
	if plot.Peasant then
		for _, descendant in plot.Peasant:GetDescendants() do
			if descendant:IsA("BasePart") and descendant.Name == "PickaxeHead" then
				descendant.Color = tier.Color
				descendant.Material = tier.Material
			end
		end
	end
	if plot.PeasantPrompt then
		plot.PeasantPrompt.ObjectText = "Peasant - " .. tier.Name
	end
end

------------------------------------------------------------------------
-- STARTING CAMP (tent + campfire, replaced when the Keep is built)
------------------------------------------------------------------------
function PlotBuilder.BuildCamp(plot, animate)
	local existing = plot.Model:FindFirstChild("Camp")
	if existing then
		existing:Destroy()
	end

	local camp = Instance.new("Model")
	camp.Name = "Camp"
	camp.Parent = plot.Model

	-- A-frame tent made of two tilted canvas sheets
	local tent = at(plot, -22, 0, -16)
	local rise, run = 5, 4
	local angle = math.atan2(rise, run)
	local slope = math.sqrt(rise * rise + run * run)
	Build.Part(camp, {
		Name = "TentSheet", Size = Vector3.new(8, 0.3, slope + 0.3),
		CFrame = tent * CFrame.new(0, rise / 2, run / 2) * CFrame.Angles(angle, 0, 0),
		Material = M.Fabric, Color = C.Canvas,
	})
	Build.Part(camp, {
		Name = "TentSheet", Size = Vector3.new(8, 0.3, slope + 0.3),
		CFrame = tent * CFrame.new(0, rise / 2, -run / 2) * CFrame.Angles(-angle, 0, 0),
		Material = M.Fabric, Color = C.Canvas,
	})
	Build.Part(camp, {
		Name = "TentRidge", Size = Vector3.new(8.6, 0.4, 0.4), CFrame = tent * CFrame.new(0, rise + 0.1, 0),
		Material = M.Wood, Color = C.WoodDark,
	})
	for _, px in { -4.2, 4.2 } do
		Build.Part(camp, {
			Name = "TentPole", Size = Vector3.new(0.3, 5.2, 0.3), CFrame = tent * CFrame.new(px, 2.6, 0),
			Material = M.Wood, Color = C.WoodDark,
		})
	end
	Build.Part(camp, {
		Name = "Bedroll", Size = Vector3.new(5, 0.35, 1.8), CFrame = tent * CFrame.new(0, 0.18, 0),
		Material = M.Fabric, Color = Color3.fromRGB(150, 60, 50), CanCollide = false,
	})

	-- Campfire
	local fireCFrame = at(plot, -12, 0, -8)
	for i = 1, 7 do
		local a = (i / 7) * math.pi * 2
		Build.Part(camp, {
			Name = "FireStone", Size = Vector3.new(0.9, 0.6, 0.9),
			CFrame = fireCFrame * CFrame.new(math.cos(a) * 1.6, 0.3, math.sin(a) * 1.6) * CFrame.Angles(0, a, 0),
			Material = M.Slate, Color = C.StoneDark, CanCollide = false,
		})
	end
	for _, r in { 35, -35 } do
		Build.Part(camp, {
			Name = "Log", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2.6, 0.5, 0.5),
			CFrame = fireCFrame * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, math.rad(r), 0),
			Material = M.Wood, Color = C.WoodDark, CanCollide = false,
		})
	end
	local flame = Build.Part(camp, {
		Name = "FireCore", Size = Vector3.new(0.5, 0.5, 0.5), CFrame = fireCFrame * CFrame.new(0, 0.6, 0),
		Transparency = 1, CanCollide = false, CanQuery = false,
	})
	Build.Fire(flame, 4)
	Build.Light(flame, C.Fire, 16, 2)

	Build.Part(camp, {
		Name = "Crate", Size = Vector3.new(2.2, 2.2, 2.2),
		CFrame = at(plot, -28, 1.1, -8) * CFrame.Angles(0, math.rad(20), 0),
		Material = M.WoodPlanks, Color = C.Wood,
	})

	plot.Camp = camp
	if animate then
		Build.AnimateIn(camp, 0.6)
	end
	return camp
end

------------------------------------------------------------------------
-- OWNER SIGN
------------------------------------------------------------------------
function PlotBuilder.BuildSign(plot)
	local cframe = at(plot, 25, 0, 42) * CFrame.Angles(0, math.pi, 0) -- faces outward (+Z)
	local _, title = Build.Signpost(plot.Model, cframe, "Unclaimed Land", nil)
	plot.SignLabel = title
end

function PlotBuilder.SetOwner(plot, player)
	if plot.SignLabel then
		plot.SignLabel.Text = player and (player.DisplayName .. "'s Castle") or "Unclaimed Land"
	end
end

------------------------------------------------------------------------
-- BUILD PAD (step on it to buy the next castle stage)
------------------------------------------------------------------------
function PlotBuilder.BuildButton(plot)
	local pad = Instance.new("Model")
	pad.Name = "BuildPad"
	pad.Parent = plot.Model

	local cframe = plot.Origin * CFrame.new(BUTTON_OFFSET)
	local ring = Build.Part(pad, {
		Name = "Ring", Size = Vector3.new(7.5, 0.4, 7.5), CFrame = cframe * CFrame.new(0, 0.2, 0),
		Material = M.Slate, Color = C.WoodDark,
	})
	local button = Build.Part(pad, {
		Name = "Button", Size = Vector3.new(5.5, 0.5, 5.5), CFrame = cframe * CFrame.new(0, 0.45, 0),
		Material = M.Neon, Color = C.Gold,
	})

	local gui = makeBillboard(button, UDim2.fromOffset(260, 96), Vector3.new(0, 5, 0), 70)
	local title = makeLabel(gui, {
		Size = UDim2.new(1, 0, 0.45, 0), Text = "Build",
		TextColor3 = Color3.fromRGB(255, 230, 150),
	})
	local cost = makeLabel(gui, {
		Size = UDim2.new(1, 0, 0.3, 0), Position = UDim2.fromScale(0, 0.45), Text = "",
		Font = Enum.Font.SourceSansBold, TextColor3 = Color3.fromRGB(255, 210, 70),
	})
	local bonus = makeLabel(gui, {
		Size = UDim2.new(1, 0, 0.25, 0), Position = UDim2.fromScale(0, 0.75), Text = "",
		Font = Enum.Font.SourceSansBold, TextColor3 = Color3.fromRGB(200, 240, 200),
	})

	plot.ButtonPad = button
	plot.ButtonRing = ring
	plot.ButtonGui = gui
	plot.ButtonLabels = { Title = title, Cost = cost, Bonus = bonus }
end

-- Shows the pad for `stageIndex`, or hides it (nil / castle finished / no owner)
function PlotBuilder.UpdateButton(plot, stageIndex)
	local def = stageIndex and Config.CastleStages[stageIndex]
	local visible = (def ~= nil) and (plot.Owner ~= nil)

	plot.ButtonPad.Transparency = visible and 0 or 1
	plot.ButtonRing.Transparency = visible and 0 or 1
	plot.ButtonPad.CanTouch = visible
	plot.ButtonPad.CanCollide = visible
	plot.ButtonRing.CanCollide = visible
	plot.ButtonGui.Enabled = visible

	if def then
		plot.ButtonLabels.Title.Text = "Build: " .. def.Name
		plot.ButtonLabels.Cost.Text = Format.Number(def.Cost) .. " Gold"
		plot.ButtonLabels.Bonus.Text = string.format("+%d%% to all gold you earn", math.floor(def.Bonus * 100 + 0.5))
	end
end

return PlotBuilder
