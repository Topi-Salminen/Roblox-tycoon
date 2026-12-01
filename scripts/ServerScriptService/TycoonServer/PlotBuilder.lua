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
		Name = "RockPrompt", Size = Vector3.new(1, 1, 1), CFrame = at(plot, 0, 2, 0),
		Transparency = 1, CanCollide = false, CanTouch = false,
	})
	plot.RockPrompt = makePrompt(plot.RockPromptPart, "Upgrade Rock", "Mysterious Rock", Enum.KeyCode.E)

	PlotBuilder.BuildRock(plot, 1, 0, false)
	PlotBuilder.BuildPeasant(plot, 1, false)
	PlotBuilder.BuildCamp(plot, false)
	PlotBuilder.BuildSign(plot)
	PlotBuilder.BuildButton(plot)
	PlotBuilder.UpdateButton(plot, nil)
	return plot
end

------------------------------------------------------------------------
-- THE MYSTERIOUS ROCK
-- Starts as a small plain stone. Every Rock Tier makes it bigger and adds
-- more flash (crystals, light, sparkles, halo, orbiting shards, flames).
-- Every Arcane Enchantment level makes it grow a little, glow a little
-- brighter and adds one glowing rune to the magic circle on the ground.
------------------------------------------------------------------------
local ENCHANT = Config.Upgrades.RockEnchant

function PlotBuilder.RockScale(tierIndex, enchantLevel)
	local tier = Config.RockTiers[tierIndex] or Config.RockTiers[1]
	return tier.Scale * (1 + ENCHANT.GrowthPerLevel * (enchantLevel or 0))
end

-- How far from the rock centre the peasant stands so the pickaxe reaches the surface
local function peasantDistance(scale)
	return 4.5 * scale + 5
end

function PlotBuilder.BuildRock(plot, tierIndex, enchantLevel, animate)
	local tier = Config.RockTiers[tierIndex] or Config.RockTiers[1]
	enchantLevel = enchantLevel or 0
	local s = PlotBuilder.RockScale(tierIndex, enchantLevel)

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

	local base = at(plot, 0, 0, 0)
	local rng = Random.new(7) -- same seed = same shape every time

	-- Stone body
	local core
	for i, chunk in ROCK_CHUNKS do
		local part = Build.Part(rock, {
			Name = (i == 1) and "Core" or "Chunk",
			Size = chunk.Size * s,
			CFrame = base * CFrame.new(chunk.Offset * s)
				* CFrame.Angles(math.rad(chunk.Rot.X), math.rad(chunk.Rot.Y), math.rad(chunk.Rot.Z)),
			Material = tier.BodyMaterial,
			Color = tier.Body,
		})
		if i == 1 then
			core = part
		end
	end
	rock.PrimaryPart = core

	-- Crystals (never on the peasant's side, so they don't poke through him)
	local crystalCount = tier.Crystals
	local isGlass = tier.CrystalMaterial == M.Glass
	for i = 1, crystalCount do
		local angle = math.rad(35 + (i - 0.5) / crystalCount * 290) + rng:NextNumber(-0.1, 0.1)
		local direction = Vector3.new(math.cos(angle), rng:NextNumber(0.5, 1.1), math.sin(angle)).Unit
		local root = base.Position + Vector3.new(0, (4 + rng:NextNumber(0, 2.5)) * s, 0)
		local length = rng:NextNumber(3, 5) * s
		local centre = root + direction * (2.4 * s + length / 2)
		Build.Part(rock, {
			Name = "Crystal",
			Size = Vector3.new(0.9 * s, 0.9 * s, length),
			CFrame = CFrame.lookAt(centre, centre + direction) * CFrame.Angles(0, 0, math.rad(45)),
			Material = tier.CrystalMaterial, Color = tier.Glow, CanCollide = false,
			Transparency = isGlass and 0.3 or 0,
		})
	end
	local topHeight = 10.5 * s
	if crystalCount >= 3 then
		Build.Part(rock, {
			Name = "Crystal",
			Size = Vector3.new(1.4 * s, 4.5 * s, 1.4 * s),
			CFrame = CFrame.new(base.Position + Vector3.new(0, 9.5 * s, 0)) * CFrame.Angles(0, math.rad(45), math.rad(8)),
			Material = tier.CrystalMaterial, Color = tier.Glow, CanCollide = false,
		})
		topHeight = 12 * s
	end

	-- Light and sparkles (tier base + a bit more per enchant level)
	local brightness = tier.Light + ENCHANT.LightPerLevel * enchantLevel
	if brightness > 0 then
		Build.Light(core, tier.Glow, 10 + 10 * s, brightness)
	end
	local sparkleRate = tier.Sparkles + ENCHANT.SparklesPerLevel * enchantLevel
	if sparkleRate > 0 then
		local topAttachment = Instance.new("Attachment")
		topAttachment.Name = "TopAttachment"
		topAttachment.Parent = core
		topAttachment.WorldCFrame = CFrame.new(base.Position + Vector3.new(0, 8 * s, 0))
		Build.Sparkles(topAttachment, tier.Glow, sparkleRate)
	end

	-- Dragon fire
	if tier.Flames then
		local fire = Build.Fire(core, 9)
		fire.Heat = 14
		fire.Color = Color3.fromRGB(255, 90, 30)
		fire.SecondaryColor = Color3.fromRGB(255, 200, 60)
	end

	-- Magic rune circle: one glowing rune per enchant level
	local runeRadius = 5 * s + 1.6
	for i = 1, enchantLevel do
		local angle = math.pi + (i - 1) / ENCHANT.MaxLevel * math.pi * 2 -- starts opposite the peasant
		Build.Part(rock, {
			Name = "Rune",
			Size = Vector3.new(0.9, 0.1, 0.9),
			CFrame = base * CFrame.new(math.cos(angle) * runeRadius, 0.06, math.sin(angle) * runeRadius)
				* CFrame.Angles(0, -angle + math.rad(45), 0),
			Material = M.Neon, Color = ENCHANT.RuneColor, CanCollide = false, CanQuery = false,
		})
	end

	-- Halo + orbiting shards, welded to a pivot that the client spins
	if tier.Halo or tier.Orbiters > 0 then
		local pivot = Build.Part(rock, {
			Name = "OrbitPivot", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = base,
			Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
		})
		pivot:SetAttribute("BaseCFrame", base)
		pivot:SetAttribute("SpinSpeed", 0.9)

		local function orbitPart(props)
			props.Anchored = false
			props.CanCollide = false
			props.CanQuery = false
			props.Massless = true
			props.Material = M.Neon
			props.Color = tier.Glow
			local part = Build.Part(rock, props)
			Build.Weld(pivot, part)
			return part
		end

		if tier.Halo then
			local segments = 16
			local radius = 2.6 * s
			local y = 13 * s
			local segmentLength = 2 * math.pi * radius / segments * 1.1
			for i = 1, segments do
				local a = (i / segments) * math.pi * 2
				local position = base.Position + Vector3.new(math.cos(a) * radius, y, math.sin(a) * radius)
				local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
				orbitPart({ Name = "Halo", Size = Vector3.new(0.35 * s, 0.35 * s, segmentLength), CFrame = CFrame.lookAt(position, position + tangent) })
			end
			topHeight = math.max(topHeight, 13.5 * s)
		end
		for i = 1, tier.Orbiters do
			local a = (i / tier.Orbiters) * math.pi * 2
			local radius = 6.5 * s
			local position = base.Position + Vector3.new(math.cos(a) * radius, (5 + math.sin(a * 2) * 1.5) * s, math.sin(a) * radius)
			orbitPart({
				Name = "Orbiter", Size = Vector3.new(0.8, 0.8, 0.8) * s,
				CFrame = CFrame.new(position) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
			})
		end
	end

	-- Burst emitter the client fires every time the pickaxe hits
	local hitPosition = (base * CFrame.new(4.5 * s, 3.1, 0)).Position
	local hitAttachment = Instance.new("Attachment")
	hitAttachment.Name = "HitPoint"
	hitAttachment.Parent = core
	hitAttachment.WorldCFrame = CFrame.lookAt(hitPosition, hitPosition + base.RightVector)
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
	local labelOffset = topHeight - 3.5 * s + 1.5
	local nameGui = makeBillboard(core, UDim2.fromOffset(260, 36), Vector3.new(0, labelOffset, 0), 90)
	makeLabel(nameGui, { Text = tier.Name, TextColor3 = tier.Glow })

	rock:SetAttribute("TopY", base.Position.Y + topHeight) -- used by the client for floating numbers
	plot.Rock = rock
	plot.RockScale = s
	if plot.RockPrompt then
		plot.RockPrompt.ObjectText = tier.Name
	end
	if plot.Peasant then
		PlotBuilder.PlacePeasant(plot)
	end
	if animate then
		Build.AnimateIn(rock, 0.5)
	end
	return rock
end

------------------------------------------------------------------------
-- THE PEASANT
-- Rebuilt whenever the Royal Wardrobe upgrade changes his outfit.
------------------------------------------------------------------------
local function peasantCFrame(plot, distance)
	local position = (plot.Origin * CFrame.new(distance, 0, 0)).Position
	return CFrame.lookAt(position, plot.Origin.Position) -- faces the rock
end

local GOLD_TRIM = Color3.fromRGB(230, 180, 50)
local FULL_HELMS = { PlumedHelm = true, CrownHelm = true, DarkHelm = true }

function PlotBuilder.BuildPeasant(plot, outfitTier, animate)
	outfitTier = outfitTier or 1
	local outfit = Config.Outfits[outfitTier] or Config.Outfits[1]
	plot.OutfitTier = outfitTier

	local existing = plot.Model:FindFirstChild("Peasant")
	if existing then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "Peasant"
	model.Parent = plot.Model -- parent first so the arm welds work

	local pc = peasantCFrame(plot, peasantDistance(plot.RockScale or 1))
	plot.PeasantCFrame = pc

	local function body(name, size, offset, color, material, extra)
		local props = {
			Name = name, Size = size, CFrame = pc * offset,
			Color = color, Material = material or M.SmoothPlastic,
		}
		for key, value in extra or {} do
			props[key] = value
		end
		return Build.Part(model, props)
	end
	local noCollide = { CanCollide = false }

	-- Body
	body("LeftLeg", Vector3.new(1, 2, 1), CFrame.new(-0.5, 1, 0), outfit.Pants, outfit.PantsMaterial)
	body("RightLeg", Vector3.new(1, 2, 1), CFrame.new(0.5, 1, 0), outfit.Pants, outfit.PantsMaterial)
	local torso = body("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), outfit.Shirt, outfit.ShirtMaterial)
	body("Belt", Vector3.new(2.05, 0.35, 1.05), CFrame.new(0, 2.15, 0), outfit.Belt)
	body("LeftArm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 3, 0), outfit.Shirt, outfit.ShirtMaterial)
	local head = body("Head", Vector3.new(1.25, 1.25, 1.25), CFrame.new(0, 4.63, 0), C.Skin)
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head

	-- Tabard (coloured cloth over the chest and legs)
	if outfit.Tabard then
		body("Tabard", Vector3.new(1.2, 1.7, 0.08), CFrame.new(0, 2.95, -0.54), outfit.Tabard, M.Fabric, noCollide)
		body("Tabard", Vector3.new(1.1, 1.0, 0.08), CFrame.new(0, 1.55, -0.54), outfit.Tabard, M.Fabric, noCollide)
	end
	-- Cape
	if outfit.Cape then
		body("Cape", Vector3.new(2, 3.6, 0.12), CFrame.new(0, 2.55, 0.62) * CFrame.Angles(math.rad(-6), 0, 0), outfit.Cape, M.Fabric, noCollide)
	end
	-- Left shoulder armour (the right one is on the swinging arm below)
	if outfit.Pauldrons then
		body("Pauldron", Vector3.new(1.3, 0.5, 1.2), CFrame.new(-1.5, 4.05, 0), outfit.Pauldrons, M.Metal, noCollide)
	end

	-- Headwear
	local hat = outfit.Hat
	local hatColor = outfit.HatColor
	if hat == "Straw" then
		Build.VCyl(model, pc * CFrame.new(0, 5.32, 0), 0.15, 2.7, { Name = "Hat", Color = hatColor, Material = M.Fabric })
		Build.VCyl(model, pc * CFrame.new(0, 5.7, 0), 0.7, 1.4, { Name = "Hat", Color = hatColor, Material = M.Fabric })
	elseif hat == "Cap" then
		body("Hat", Vector3.new(1.35, 0.45, 1.35), CFrame.new(0, 5.4, 0), hatColor, M.Fabric)
		body("HatBrim", Vector3.new(1.35, 0.12, 0.6), CFrame.new(0, 5.22, -0.85), hatColor, M.Fabric, noCollide)
	elseif hat == "Leather" then
		body("Hat", Vector3.new(1.4, 0.6, 1.4), CFrame.new(0, 5.35, 0), hatColor, M.Fabric)
		for _, side in { -1, 1 } do
			body("EarFlap", Vector3.new(0.15, 0.7, 0.9), CFrame.new(side * 0.72, 4.9, 0), hatColor, M.Fabric, noCollide)
		end
	elseif hat == "Helmet" then
		body("Helmet", Vector3.new(1.45, 1.0, 1.45), CFrame.new(0, 5.0, 0), hatColor, M.Metal)
		body("NoseGuard", Vector3.new(0.2, 0.6, 0.1), CFrame.new(0, 4.75, -0.76), hatColor, M.Metal, noCollide)
	elseif FULL_HELMS[hat] then
		local size = (hat == "DarkHelm") and 1.5 or 1.45
		body("Helmet", Vector3.new(size, size, size), CFrame.new(0, 4.63, 0), hatColor, M.Metal)
		local visorColor = outfit.VisorGlow or Color3.fromRGB(20, 20, 22)
		local visor = body("Visor", Vector3.new(1.0, 0.15, 0.05), CFrame.new(0, 4.8, -size / 2 - 0.02), visorColor,
			outfit.VisorGlow and M.Neon or M.SmoothPlastic, noCollide)
		if outfit.VisorGlow then
			Build.Light(visor, outfit.VisorGlow, 6, 1.5)
		end
		if hat == "PlumedHelm" then
			body("Plume", Vector3.new(0.3, 0.9, 1.4), CFrame.new(0, 5.75, 0.1), outfit.Plume or GOLD_TRIM, M.Fabric, noCollide)
		elseif hat == "CrownHelm" then
			body("Crown", Vector3.new(1.55, 0.25, 1.55), CFrame.new(0, 5.35, 0), GOLD_TRIM, M.Metal, noCollide)
			for _, corner in { Vector3.new(0.65, 0, 0.65), Vector3.new(-0.65, 0, 0.65), Vector3.new(0.65, 0, -0.65), Vector3.new(-0.65, 0, -0.65) } do
				body("CrownSpike", Vector3.new(0.25, 0.45, 0.25), CFrame.new(corner + Vector3.new(0, 5.65, 0)), GOLD_TRIM, M.Metal, noCollide)
			end
		elseif hat == "DarkHelm" then
			for _, side in { -1, 1 } do
				body("Horn", Vector3.new(0.25, 0.9, 0.25),
					CFrame.new(side * 0.7, 5.55, 0) * CFrame.Angles(0, 0, math.rad(-25 * side)), Color3.fromRGB(60, 55, 50), M.SmoothPlastic, noCollide)
			end
		end
	end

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

	armPart("RightArm", Vector3.new(1, 2, 1), Vector3.new(0, -1, 0), outfit.Shirt, outfit.ShirtMaterial)
	if outfit.Pauldrons then
		armPart("Pauldron", Vector3.new(1.3, 0.5, 1.2), Vector3.new(0, 0.05, 0), outfit.Pauldrons, M.Metal)
	end
	armPart("PickaxeHandle", Vector3.new(0.3, 3.4, 0.3), Vector3.new(0, -3.4, 0), C.Wood, M.Wood)
	armPart("PickaxeHead", Vector3.new(0.4, 0.5, 3.2), Vector3.new(0, -5.0, 0), C.Wood)
	armPart("PickaxeHead", Vector3.new(0.28, 0.32, 0.7), Vector3.new(0, -5.0, -1.9), C.Wood)
	armPart("PickaxeHead", Vector3.new(0.28, 0.32, 0.7), Vector3.new(0, -5.0, 1.9), C.Wood)

	pivot.CFrame = base * CFrame.Angles(REST_ANGLE, 0, 0) -- resting pose

	-- Name tag shows the current title
	local tagColor = (outfitTier == #Config.Outfits) and Color3.fromRGB(255, 90, 90) or Color3.fromRGB(240, 225, 180)
	local tag = makeBillboard(head, UDim2.fromOffset(160, 28), Vector3.new(0, 2.1, 0), 50)
	makeLabel(tag, { Text = outfit.Name, TextColor3 = tagColor })

	-- Prompt (the handler is set by PlotManager, so rebuilding keeps it working)
	local prompt = makePrompt(torso, "Upgrade", outfit.Name, Enum.KeyCode.F)
	prompt.Triggered:Connect(function(player)
		local handler = plot.PromptHandlers and plot.PromptHandlers.Peasant
		if handler then
			handler(player)
		end
	end)

	plot.Peasant = model
	plot.PeasantPrompt = prompt
	PlotBuilder.SetPickaxe(plot, plot.PickaxeTier or 1)
	if animate then
		Build.AnimateIn(model, 0.6)
	end
	return model
end

-- Moves the peasant so he stands right at the edge of the rock (the rock grows!)
function PlotBuilder.PlacePeasant(plot)
	local peasant = plot.Peasant
	if not peasant or not plot.PeasantCFrame then
		return
	end
	local target = peasantCFrame(plot, peasantDistance(plot.RockScale or 1))
	local delta = target * plot.PeasantCFrame:Inverse()
	peasant:PivotTo(delta * peasant:GetPivot())
	local pivot = peasant:FindFirstChild("ArmPivot")
	if pivot then
		pivot:SetAttribute("BaseCFrame", delta * pivot:GetAttribute("BaseCFrame"))
	end
	plot.PeasantCFrame = target
end

function PlotBuilder.SetPickaxe(plot, tierIndex)
	local tier = Config.PickaxeTiers[tierIndex] or Config.PickaxeTiers[1]
	plot.PickaxeTier = tierIndex
	if plot.Peasant then
		for _, descendant in plot.Peasant:GetDescendants() do
			if descendant:IsA("BasePart") and descendant.Name == "PickaxeHead" then
				descendant.Color = tier.Color
				descendant.Material = tier.Material
			end
		end
	end
	if plot.PeasantPrompt then
		local outfit = Config.Outfits[plot.OutfitTier or 1] or Config.Outfits[1]
		plot.PeasantPrompt.ObjectText = outfit.Name .. " - " .. tier.Name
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
