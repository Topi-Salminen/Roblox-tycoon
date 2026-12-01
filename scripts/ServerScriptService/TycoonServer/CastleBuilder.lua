--[[
	CastleBuilder  (ModuleScript)
	Location: ServerScriptService > TycoonServer > CastleBuilder

	One builder function per castle stage (matching the Id in
	Config.CastleStages). Each stage is its own Model inside Plot > Castle,
	so it is easy to replace a stage with your own hand-made model later:
	just make the builder clone your model instead of building parts.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("TycoonShared"):WaitForChild("Config"))
local Build = require(script.Parent.Build)

local C = Build.Colors
local M = Enum.Material

local CastleBuilder = {}

local HALF = 40          -- walls sit 40 studs from the plot centre
local WALL_HEIGHT = 12
local WALL_THICK = 2.5
local GATE_HALF = 8      -- gate opening is 16 studs wide
local KEEP_Z = -27

local SEGMENTS = {
	{ A = Vector2.new(-HALF, -HALF), B = Vector2.new(HALF, -HALF), ExtA = 1.25, ExtB = 1.25 },     -- back
	{ A = Vector2.new(-HALF, -HALF), B = Vector2.new(-HALF, HALF), ExtA = 1.25, ExtB = 1.25 },     -- left
	{ A = Vector2.new(HALF, -HALF), B = Vector2.new(HALF, HALF), ExtA = 1.25, ExtB = 1.25 },       -- right
	{ A = Vector2.new(-HALF, HALF), B = Vector2.new(-GATE_HALF, HALF), ExtA = 1.25, ExtB = 0 },    -- front left
	{ A = Vector2.new(GATE_HALF, HALF), B = Vector2.new(HALF, HALF), ExtA = 0, ExtB = 1.25 },      -- front right
}

local CORNERS = {
	Vector2.new(-HALF, -HALF), Vector2.new(HALF, -HALF),
	Vector2.new(-HALF, HALF), Vector2.new(HALF, HALF),
}

local function at(plot, x, y, z)
	return plot.Origin * CFrame.new(x, y, z)
end

local function merlon(model, cframe, size)
	return Build.Part(model, { Name = "Merlon", Size = size, CFrame = cframe, Material = M.Cobblestone, Color = C.Stone })
end

local function torch(model, cframe)
	Build.Part(model, {
		Name = "TorchStick", Size = Vector3.new(0.35, 1.8, 0.35), CFrame = cframe,
		Material = M.Wood, Color = C.WoodDark, CanCollide = false,
	})
	local flame = Build.Part(model, {
		Name = "TorchFlame", Shape = Enum.PartType.Ball, Size = Vector3.new(0.7, 0.7, 0.7),
		CFrame = cframe * CFrame.new(0, 1.15, 0), Material = M.Neon, Color = C.Fire, CanCollide = false,
	})
	Build.Fire(flame, 2.2)
	Build.Light(flame, C.Fire, 14, 1.6)
end

local function brazier(model, cframe)
	Build.VCyl(model, cframe * CFrame.new(0, 1.5, 0), 3, 0.6, { Name = "BrazierStand", Material = M.Metal, Color = C.Iron })
	Build.VCyl(model, cframe * CFrame.new(0, 3.2, 0), 0.8, 2.2, { Name = "BrazierBowl", Material = M.Metal, Color = C.Iron })
	local flame = Build.Part(model, {
		Name = "BrazierFire", Size = Vector3.new(1, 1, 1), CFrame = cframe * CFrame.new(0, 3.9, 0),
		Transparency = 1, CanCollide = false, CanQuery = false,
	})
	Build.Fire(flame, 3)
	Build.Light(flame, C.Fire, 18, 2)
end

local builders = {}

------------------------------------------------------------------------
-- 1. Wooden Palisade
------------------------------------------------------------------------
function builders.Palisade(plot, model)
	local rng = Random.new(plot.Index * 101)
	for _, seg in SEGMENTS do
		local length = (seg.B - seg.A).Magnitude
		local count = math.max(1, math.floor(length / 1.9))
		for i = 0, count do
			local p = seg.A:Lerp(seg.B, i / count)
			local h = 7 + rng:NextNumber(-0.6, 0.9)
			Build.VCyl(model, at(plot, p.X, h / 2 - 0.4, p.Y) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), h, 1.7,
				{ Name = "Stake", Material = M.Wood, Color = C.Wood })
		end
		-- two cross beams on the inside
		local mid = (seg.A + seg.B) / 2
		local alongX = math.abs(seg.B.X - seg.A.X) > 0.1
		local inward = alongX and Vector2.new(0, -math.sign(mid.Y)) or Vector2.new(-math.sign(mid.X), 0)
		local beamPos = mid + inward * 1.1
		for _, y in { 2, 5 } do
			Build.Part(model, {
				Name = "Beam",
				Size = alongX and Vector3.new(length, 0.5, 0.4) or Vector3.new(0.4, 0.5, length),
				CFrame = at(plot, beamPos.X, y, beamPos.Y),
				Material = M.Wood, Color = C.WoodDark,
			})
		end
	end
end

------------------------------------------------------------------------
-- 2. Stone Walls (replaces the palisade, land turns green)
------------------------------------------------------------------------
function builders.StoneWalls(plot, model, animate)
	local palisade = plot.CastleFolder:FindFirstChild("Palisade")
	if palisade then
		if animate then
			Build.AnimateOut(palisade, 0.6)
		else
			palisade:Destroy()
		end
	end

	for _, seg in SEGMENTS do
		local dir = (seg.B - seg.A).Unit
		local a = seg.A - dir * seg.ExtA
		local b = seg.B + dir * seg.ExtB
		local mid = (a + b) / 2
		local length = (b - a).Magnitude
		local alongX = math.abs(dir.X) > 0.5
		local function sized(l, h, t)
			return alongX and Vector3.new(l, h, t) or Vector3.new(t, h, l)
		end

		Build.Part(model, {
			Name = "Wall", Size = sized(length, WALL_HEIGHT + 0.5, WALL_THICK),
			CFrame = at(plot, mid.X, WALL_HEIGHT / 2 - 0.25, mid.Y), Material = M.Cobblestone, Color = C.Stone,
		})
		Build.Part(model, {
			Name = "WallCap", Size = sized(length, 0.6, WALL_THICK + 0.6),
			CFrame = at(plot, mid.X, WALL_HEIGHT + 0.3, mid.Y), Material = M.Slate, Color = C.StoneDark,
		})
		local count = math.floor(length / 3.6)
		for i = 0, count - 1 do
			local p = a:Lerp(b, (i + 0.5) / count)
			merlon(model, at(plot, p.X, WALL_HEIGHT + 1.6, p.Y), sized(1.8, 2, WALL_THICK + 0.2))
		end
	end

	-- cobblestone path from the gate to the rock
	Build.Part(model, {
		Name = "Path", Size = Vector3.new(8, 0.15, 31), CFrame = at(plot, 0, 0.075, 26.5),
		Material = M.Cobblestone, Color = C.StoneDark, CanCollide = false,
	})

	plot.Floor.Material = M.Grass
	plot.Floor.Color = C.Grass
end

------------------------------------------------------------------------
-- 3. Watchtowers
------------------------------------------------------------------------
function builders.Watchtowers(plot, model)
	for _, corner in CORNERS do
		local base = at(plot, corner.X, 0, corner.Y)
		Build.VCyl(model, base * CFrame.new(0, 10, 0), 22, 10, { Name = "Tower", Material = M.Cobblestone, Color = C.Stone })
		Build.VCyl(model, base * CFrame.new(0, 21, 0), 1, 11, { Name = "TowerBand", Material = M.Slate, Color = C.StoneDark })
		for i, diameter in { 12, 9.5, 7, 4.5, 2 } do
			Build.VCyl(model, base * CFrame.new(0, 21.5 + (i - 0.5) * 1.6, 0), 1.6, diameter,
				{ Name = "TowerRoof", Material = M.Slate, Color = plot.Color })
		end

		local outward = Vector3.new(math.sign(corner.X), 0, math.sign(corner.Y)).Unit
		for _, y in { 7, 14 } do
			local p = base.Position + Vector3.new(0, y, 0) + outward * 4.95
			Build.Part(model, {
				Name = "ArrowSlit", Size = Vector3.new(0.6, 2.4, 0.3), CFrame = CFrame.lookAt(p, p + outward),
				Color = Color3.fromRGB(28, 22, 20), CanCollide = false,
			})
		end
		local inward = -outward
		local doorPos = base.Position + Vector3.new(0, 2.5, 0) + inward * 4.95
		Build.Part(model, {
			Name = "TowerDoor", Size = Vector3.new(2.6, 5, 0.3), CFrame = CFrame.lookAt(doorPos, doorPos + inward),
			Material = M.WoodPlanks, Color = C.WoodDark, CanCollide = false,
		})
	end
end

------------------------------------------------------------------------
-- Blacksmith (left side of the courtyard as you walk in through the gate)
-- Walk up to the anvil and press E to forge swords.
------------------------------------------------------------------------
function builders.Blacksmith(plot, model)
	local origin = at(plot, -27, 0, 8).Position
	local bc = CFrame.lookAt(origin, origin + Vector3.new(1, 0, 0)) -- open side faces the courtyard
	local function L(x, y, z)
		return bc * CFrame.new(x, y, z)
	end
	local soot = Color3.fromRGB(72, 66, 62)
	local steel = Color3.fromRGB(175, 178, 186)

	-- floor, back wall and low side walls
	Build.Part(model, { Name = "ForgeFloor", Size = Vector3.new(12.5, 0.6, 10.5), CFrame = L(0, 0.3, 0), Material = M.Cobblestone, Color = C.StoneDark })
	Build.Part(model, { Name = "BackWall", Size = Vector3.new(12, 10, 0.8), CFrame = L(0, 5.6, 4.85), Material = M.Cobblestone, Color = C.Stone })
	for _, sx in { -5.85, 5.85 } do
		Build.Part(model, { Name = "SideWall", Size = Vector3.new(0.8, 3, 9.2), CFrame = L(sx, 2.1, 0.2), Material = M.Cobblestone, Color = C.Stone })
	end

	-- front posts and a sloped plank roof (high at the back)
	for _, sx in { -5.6, 5.6 } do
		Build.Part(model, { Name = "Post", Size = Vector3.new(0.7, 8, 0.7), CFrame = L(sx, 4.6, -4.6), Material = M.Wood, Color = C.WoodDark })
	end
	local rise, run = 2, 10.2
	Build.Part(model, {
		Name = "Roof", Size = Vector3.new(13.6, 0.5, math.sqrt(rise * rise + run * run) + 1),
		CFrame = L(0, 9.85, 0.1) * CFrame.Angles(-math.atan2(rise, run), 0, 0),
		Material = M.WoodPlanks, Color = Color3.fromRGB(110, 70, 45),
	})

	-- forge with glowing coals, fire and a smoking chimney
	Build.Part(model, { Name = "Forge", Size = Vector3.new(4, 3, 3.4), CFrame = L(-3.3, 2.1, 2.6), Material = M.Cobblestone, Color = soot })
	local coals = Build.Part(model, {
		Name = "Coals", Size = Vector3.new(3.2, 0.3, 2), CFrame = L(-3.3, 3.7, 2.0),
		Material = M.Neon, Color = Color3.fromRGB(255, 110, 30),
	})
	Build.Fire(coals, 3)
	Build.Light(coals, C.Fire, 20, 2.5)
	Build.Part(model, { Name = "Chimney", Size = Vector3.new(2.2, 9, 1.4), CFrame = L(-3.3, 8, 3.7), Material = M.Brick, Color = Color3.fromRGB(120, 70, 55) })
	local vent = Build.Part(model, {
		Name = "SmokeVent", Size = Vector3.new(1, 1, 1), CFrame = L(-3.3, 12.8, 3.7),
		Transparency = 1, CanCollide = false, CanQuery = false,
	})
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(90, 85, 95)
	smoke.Opacity = 0.15
	smoke.RiseVelocity = 4
	smoke.Size = 2
	smoke.Parent = vent

	-- anvil on a stump, with a glowing hot blade and a hammer
	local anvil = L(2, 0, -0.8)
	Build.Part(model, { Name = "AnvilStump", Size = Vector3.new(1.4, 1.2, 1.4), CFrame = anvil * CFrame.new(0, 1.2, 0), Material = M.Wood, Color = C.WoodDark })
	Build.Part(model, { Name = "AnvilBody", Size = Vector3.new(0.8, 0.6, 0.6), CFrame = anvil * CFrame.new(0, 2.1, 0), Material = M.Metal, Color = C.Iron })
	local anvilTop = Build.Part(model, { Name = "AnvilTop", Size = Vector3.new(2.2, 0.5, 0.9), CFrame = anvil * CFrame.new(0, 2.65, 0), Material = M.Metal, Color = C.Iron })
	Build.Part(model, { Name = "AnvilHorn", Size = Vector3.new(0.9, 0.35, 0.5), CFrame = anvil * CFrame.new(1.5, 2.7, 0), Material = M.Metal, Color = C.Iron })
	Build.Part(model, {
		Name = "HotBlade", Size = Vector3.new(1.8, 0.08, 0.25), CFrame = anvil * CFrame.new(-0.1, 2.94, 0),
		Material = M.Neon, Color = Color3.fromRGB(255, 140, 40), CanCollide = false,
	})
	Build.Part(model, { Name = "HammerHandle", Size = Vector3.new(0.2, 0.2, 1.3), CFrame = anvil * CFrame.new(0.6, 2.99, 0.55) * CFrame.Angles(0, math.rad(30), 0), Material = M.Wood, Color = C.Wood, CanCollide = false })
	Build.Part(model, { Name = "HammerHead", Size = Vector3.new(0.55, 0.35, 0.35), CFrame = anvil * CFrame.new(0.85, 3.05, 0.0) * CFrame.Angles(0, math.rad(30), 0), Material = M.Metal, Color = C.Iron, CanCollide = false })

	-- water barrel for quenching
	Build.VCyl(model, L(4.4, 1.5, 3.2), 1.8, 1.8, { Name = "Barrel", Material = M.WoodPlanks, Color = C.Wood })
	Build.VCyl(model, L(4.4, 2.42, 3.2), 0.05, 1.6, { Name = "Water", Material = M.Glass, Color = Color3.fromRGB(60, 110, 160), CanCollide = false })

	-- weapon rack on the back wall
	Build.Part(model, { Name = "RackRod", Size = Vector3.new(6, 0.25, 0.25), CFrame = L(2, 6.5, 4.3), Material = M.Wood, Color = C.WoodDark, CanCollide = false })
	for _, x in { 0.5, 2, 3.5 } do
		Build.Part(model, { Name = "RackBlade", Size = Vector3.new(0.4, 3, 0.12), CFrame = L(x, 4.8, 4.3), Material = M.Metal, Color = steel, CanCollide = false })
		Build.Part(model, { Name = "RackGuard", Size = Vector3.new(1, 0.2, 0.2), CFrame = L(x, 6.3, 4.3), Material = M.Metal, Color = C.Iron, CanCollide = false })
	end

	-- hanging sign under the front of the roof
	for _, x in { -2.5, 2.5 } do
		Build.Part(model, { Name = "SignChain", Size = Vector3.new(0.1, 0.6, 0.1), CFrame = L(x, 8.55, -4.75), Material = M.Metal, Color = C.Iron, CanCollide = false })
	end
	local board = Build.Part(model, { Name = "SignBoard", Size = Vector3.new(6, 1.6, 0.25), CFrame = L(0, 7.5, -4.75), Material = M.WoodPlanks, Color = C.Wood, CanCollide = false })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -16, 1, -8)
	label.Position = UDim2.fromOffset(8, 4)
	label.Font = Build.TitleFont
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(250, 232, 185)
	label.TextStrokeTransparency = 0.4
	label.Text = "Blacksmith"
	label.Parent = gui

	-- the prompt (PlotManager decides what it does)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Forge Swords"
	prompt.ObjectText = "Blacksmith"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = anvilTop
	prompt.Triggered:Connect(function(player)
		local handler = plot.PromptHandlers and plot.PromptHandlers.Blacksmith
		if handler then
			handler(player)
		end
	end)
end

------------------------------------------------------------------------
-- 4. Gatehouse
------------------------------------------------------------------------
function builders.Gatehouse(plot, model)
	for _, sx in { -11, 11 } do
		Build.Part(model, {
			Name = "GatePillar", Size = Vector3.new(6, 21, 8), CFrame = at(plot, sx, 10, HALF),
			Material = M.Cobblestone, Color = C.Stone,
		})
		for _, dx in { -1.6, 1.6 } do
			for _, dz in { -3, 3 } do
				merlon(model, at(plot, sx + dx, 21.5, HALF + dz), Vector3.new(1.6, 2, 1.6))
			end
		end
		-- open wooden gate doors resting against the inside of the pillars
		Build.Part(model, {
			Name = "GateDoor", Size = Vector3.new(0.4, 12, 7), CFrame = at(plot, math.sign(sx) * 7.7, 6, HALF - 7.5),
			Material = M.WoodPlanks, Color = C.WoodDark,
		})
	end

	Build.Part(model, {
		Name = "GateArch", Size = Vector3.new(16, 6, 8), CFrame = at(plot, 0, 17.5, HALF),
		Material = M.Cobblestone, Color = C.Stone,
	})
	for x = -6, 6, 4 do
		for _, dz in { -3, 3 } do
			merlon(model, at(plot, x, 21.5, HALF + dz), Vector3.new(1.6, 2, 1.6))
		end
	end

	-- raised portcullis
	Build.Part(model, {
		Name = "PortcullisBar", Size = Vector3.new(15.6, 0.4, 0.4), CFrame = at(plot, 0, 14.2, HALF),
		Material = M.Metal, Color = C.Iron,
	})
	for x = -7, 7, 2 do
		Build.Part(model, {
			Name = "PortcullisSpike", Size = Vector3.new(0.35, 1.6, 0.35), CFrame = at(plot, x, 13.8, HALF),
			Material = M.Metal, Color = C.Iron, CanCollide = false,
		})
	end

	-- emblem in your plot colour above the gate
	local facing = CFrame.Angles(0, math.rad(90), 0)
	Build.Part(model, {
		Name = "EmblemRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 5.2, 5.2),
		CFrame = at(plot, 0, 17.5, HALF + 4.1) * facing, Material = M.Metal, Color = C.Gold, CanCollide = false,
	})
	Build.Part(model, {
		Name = "Emblem", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 4.4, 4.4),
		CFrame = at(plot, 0, 17.5, HALF + 4.25) * facing, Material = M.SmoothPlastic, Color = plot.Color, CanCollide = false,
	})
end

------------------------------------------------------------------------
-- 5. Great Keep (replaces the tent camp)
------------------------------------------------------------------------
function builders.Keep(plot, model, animate)
	if plot.Camp then
		local camp = plot.Camp
		plot.Camp = nil
		if animate then
			Build.AnimateOut(camp, 0.6)
		else
			camp:Destroy()
		end
	end

	Build.Part(model, {
		Name = "KeepBase", Size = Vector3.new(31, 1.5, 17), CFrame = at(plot, 0, 0.25, KEEP_Z),
		Material = M.Slate, Color = C.StoneDark,
	})
	Build.Part(model, {
		Name = "Keep", Size = Vector3.new(30, 18, 16), CFrame = at(plot, 0, 8.5, KEEP_Z),
		Material = M.Cobblestone, Color = C.Stone,
	})

	-- pitched roof made of two tilted slabs
	local rise, run = 7.5, 9
	local angle = math.atan2(rise, run)
	local slope = math.sqrt(rise * rise + run * run)
	Build.Part(model, {
		Name = "Roof", Size = Vector3.new(32, 0.8, slope + 0.8),
		CFrame = at(plot, 0, 17.5 + rise / 2, KEEP_Z + run / 2) * CFrame.Angles(angle, 0, 0),
		Material = M.Slate, Color = C.Roof,
	})
	Build.Part(model, {
		Name = "Roof", Size = Vector3.new(32, 0.8, slope + 0.8),
		CFrame = at(plot, 0, 17.5 + rise / 2, KEEP_Z - run / 2) * CFrame.Angles(-angle, 0, 0),
		Material = M.Slate, Color = C.Roof,
	})
	Build.Part(model, {
		Name = "RoofRidge", Size = Vector3.new(32.4, 0.9, 0.9),
		CFrame = at(plot, 0, 17.5 + rise + 0.2, KEEP_Z) * CFrame.Angles(math.rad(45), 0, 0),
		Material = M.Slate, Color = C.StoneDark,
	})
	-- stepped gables on both ends
	for _, gx in { -14.6, 14.6 } do
		for i = 0, 4 do
			Build.Part(model, {
				Name = "Gable", Size = Vector3.new(0.8, 1.5, 16 * (1 - i / 5)),
				CFrame = at(plot, gx, 17.5 + i * 1.5 + 0.75, KEEP_Z), Material = M.Cobblestone, Color = C.Stone,
			})
		end
	end

	-- door, steps, glowing windows
	Build.Part(model, {
		Name = "KeepDoor", Size = Vector3.new(5, 8, 0.4), CFrame = at(plot, 0, 4, KEEP_Z + 8.1),
		Material = M.WoodPlanks, Color = C.WoodDark, CanCollide = false,
	})
	Build.Part(model, {
		Name = "DoorFrame", Size = Vector3.new(6.2, 0.8, 0.5), CFrame = at(plot, 0, 8.3, KEEP_Z + 8.15),
		Material = M.Slate, Color = C.StoneDark,
	})
	Build.Part(model, {
		Name = "Steps", Size = Vector3.new(8, 0.6, 2.4), CFrame = at(plot, 0, 0.3, KEEP_Z + 9.2),
		Material = M.Slate, Color = C.StoneDark,
	})
	for _, wx in { -10.5, -5.5, 5.5, 10.5 } do
		for _, wy in { 6, 13 } do
			Build.Part(model, {
				Name = "Window", Size = Vector3.new(1.6, 2.6, 0.3), CFrame = at(plot, wx, wy, KEEP_Z + 8.05),
				Material = M.Neon, Color = C.Window, CanCollide = false,
			})
		end
	end

	Build.Part(model, {
		Name = "Path", Size = Vector3.new(6, 0.15, 11), CFrame = at(plot, 0, 0.075, -13),
		Material = M.Cobblestone, Color = C.StoneDark, CanCollide = false,
	})
end

------------------------------------------------------------------------
-- 6. Banners & Torches
------------------------------------------------------------------------
function builders.Banners(plot, model)
	local function banner(cframe, width, height)
		Build.Part(model, {
			Name = "BannerRod", Size = Vector3.new(width + 0.6, 0.3, 0.3), CFrame = cframe * CFrame.new(0, height / 2 + 0.2, 0),
			Material = M.Wood, Color = C.WoodDark, CanCollide = false,
		})
		Build.Part(model, {
			Name = "Banner", Size = Vector3.new(width, height, 0.15), CFrame = cframe,
			Material = M.Fabric, Color = plot.Color, CanCollide = false,
		})
		Build.Part(model, {
			Name = "BannerTrim", Size = Vector3.new(width + 0.1, 0.4, 0.2), CFrame = cframe * CFrame.new(0, -height / 2 + 0.3, 0),
			Material = M.Metal, Color = C.Gold, CanCollide = false,
		})
	end

	for _, bx in { -32, -18, 18, 32 } do
		banner(at(plot, bx, 8, HALF + 1.4), 3.2, 6) -- outside of the front wall
	end
	for _, bx in { -8, 8 } do
		banner(at(plot, bx, 12, KEEP_Z + 8.15), 3, 7) -- front of the keep
	end

	-- flags on top of the towers
	for _, corner in CORNERS do
		local top = at(plot, corner.X, 29.5, corner.Y)
		Build.VCyl(model, top * CFrame.new(0, 2, 0), 4, 0.25, { Name = "FlagPole", Material = M.Metal, Color = C.Iron })
		Build.Part(model, {
			Name = "Flag", Size = Vector3.new(2.6, 1.6, 0.12), CFrame = top * CFrame.new(1.4, 3.1, 0),
			Material = M.Fabric, Color = plot.Color, CanCollide = false,
		})
	end

	for _, sx in { -11, 11 } do
		torch(model, at(plot, sx, 9, HALF + 4.5))
	end
	for _, sx in { -3.6, 3.6 } do
		torch(model, at(plot, sx, 6, KEEP_Z + 8.6))
	end
	for _, sx in { -6.5, 6.5 } do
		brazier(model, at(plot, sx, 0, 16))
	end
end

------------------------------------------------------------------------
-- 7. Wizard's Spire
------------------------------------------------------------------------
function builders.Spire(plot, model)
	local base = at(plot, 25, 0, -28)
	local stone = Color3.fromRGB(96, 88, 124)
	local arcane = Color3.fromRGB(176, 110, 255)

	Build.VCyl(model, base * CFrame.new(0, 0.5, 0), 2, 10, { Name = "SpireBase", Material = M.Slate, Color = C.StoneDark })
	Build.VCyl(model, base * CFrame.new(0, 16.5, 0), 34, 8, { Name = "Spire", Material = M.Slate, Color = stone })
	for _, y in { 9, 18, 27 } do
		Build.VCyl(model, base * CFrame.new(0, y, 0), 0.6, 8.5, { Name = "RuneRing", Material = M.Neon, Color = arcane })
	end
	for i, diameter in { 10, 8, 6, 4, 2.2 } do
		Build.VCyl(model, base * CFrame.new(0, 33.5 + (i - 0.5) * 1.8, 0), 1.8, diameter,
			{ Name = "SpireRoof", Material = M.Slate, Color = Color3.fromRGB(80, 40, 120) })
	end
	for _, y in { 13, 22 } do
		Build.Part(model, {
			Name = "SpireWindow", Size = Vector3.new(1.2, 2.2, 0.3), CFrame = base * CFrame.new(0, y, 4.05),
			Material = M.Neon, Color = arcane, CanCollide = false,
		})
	end

	local orb = Build.Part(model, {
		Name = "Orb", Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), CFrame = base * CFrame.new(0, 46, 0),
		Material = M.Neon, Color = arcane, CanCollide = false,
	})
	Build.Light(orb, arcane, 30, 3)
	Build.Sparkles(orb, arcane, 12)
end

------------------------------------------------------------------------
-- PUBLIC
------------------------------------------------------------------------
function CastleBuilder.BuildStage(plot, stageIndex, animate)
	local def = Config.CastleStages[stageIndex]
	if not def then
		return nil
	end
	local builder = builders[def.Id]
	if not builder then
		warn("[CastleBuilder] No builder for stage: " .. tostring(def.Id))
		return nil
	end

	local existing = plot.CastleFolder:FindFirstChild(def.Id)
	if existing then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = def.Id
	model.Parent = plot.CastleFolder
	builder(plot, model, animate)
	if animate then
		Build.AnimateIn(model, 1.4)
	end
	return model
end

-- Removes the whole castle and turns the land back to mud
function CastleBuilder.Reset(plot)
	plot.CastleFolder:ClearAllChildren()
	plot.Floor.Material = M.Ground
	plot.Floor.Color = C.Mud
end

return CastleBuilder
