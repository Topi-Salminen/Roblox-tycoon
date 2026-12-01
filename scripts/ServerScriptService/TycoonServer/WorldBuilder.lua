--[[
	WorldBuilder  (ModuleScript)
	Location: ServerScriptService > TycoonServer > WorldBuilder

	Builds the world around the castles when the server starts:
	grass ground, lighting, the road, the Rat Warrens, the Cursed Graveyard,
	trees and signposts. Everything here is decoration - swap it for your own
	hand-built map whenever you like.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("TycoonShared"):WaitForChild("Config"))
local Build = require(script.Parent.Build)

local C = Build.Colors
local M = Enum.Material

local WorldBuilder = {}

local world -- Folder in workspace

local function zoneEdges(zone)
	local hx, hz = zone.Size.X / 2, zone.Size.Y / 2
	return zone.Center.X - hx, zone.Center.X + hx, zone.Center.Z - hz, zone.Center.Z + hz
end

local function setupGround()
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		for _, child in baseplate:GetChildren() do
			if child:IsA("Texture") or child:IsA("Decal") then
				child:Destroy()
			end
		end
		baseplate.Material = M.Grass
		baseplate.Color = C.Grass
	else
		Build.Part(workspace, {
			Name = "Ground", Size = Vector3.new(1200, 4, 1200), CFrame = CFrame.new(0, -2, 0),
			Material = M.Grass, Color = C.Grass,
		})
	end

	-- Remove template spawns; players are teleported to their castle instead
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(Config.HubSpawn) * CFrame.Angles(0, math.pi, 0) -- face north, toward the castles
	spawn.Anchored = true
	spawn.Material = M.Slate
	spawn.Color = C.StoneDark
	spawn.Duration = 5
	spawn.Neutral = true
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = world
	Build.Signpost(world, CFrame.new(Config.HubSpawn + Vector3.new(0, -0.5, 9)),
		Config.GameName, "Head north to the castles!")
end

-- Purple night sky. The pixel moon itself is drawn on each player's screen by SkyMoon.
local function setupLighting()
	local sky = Config.Sky
	Lighting.ClockTime = sky.ClockTime
	Lighting.Brightness = sky.Brightness
	Lighting.ExposureCompensation = sky.ExposureCompensation or 0
	Lighting.Ambient = sky.Ambient
	Lighting.OutdoorAmbient = sky.OutdoorAmbient

	-- Sky: keep the stars, hide Roblox's own sun and moon
	local skyObject = Lighting:FindFirstChildOfClass("Sky")
	if not skyObject then
		skyObject = Instance.new("Sky")
		skyObject.Parent = Lighting
	end
	skyObject.CelestialBodiesShown = false
	skyObject.StarCount = sky.StarCount

	-- Atmosphere paints the sky and horizon purple
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = Lighting
	end
	atmosphere.Density = sky.AtmosphereDensity
	atmosphere.Offset = 0.25
	atmosphere.Color = sky.AtmosphereColor
	atmosphere.Decay = sky.AtmosphereDecay
	atmosphere.Glare = 0
	atmosphere.Haze = sky.AtmosphereHaze

	-- Gentle purple colour grade over the whole picture
	local tint = Lighting:FindFirstChild("PurpleTint")
	if not tint then
		tint = Instance.new("ColorCorrectionEffect")
		tint.Name = "PurpleTint"
		tint.Parent = Lighting
	end
	tint.TintColor = sky.Tint
	tint.Saturation = 0.1
	tint.Contrast = 0.05
end

local function tree(parent, position, rng)
	local height = rng:NextNumber(8, 12)
	Build.VCyl(parent, CFrame.new(position + Vector3.new(0, height / 2, 0)), height, 1.6,
		{ Name = "Trunk", Material = M.Wood, Color = C.WoodDark })
	local leafColor = Color3.fromRGB(58, 112 + rng:NextInteger(-10, 15), 46)
	for _, leaf in { { 0, 0, 0, 8 }, { 1.8, -1.2, 1, 6 }, { -1.6, -0.8, -1.2, 6 } } do
		Build.Part(parent, {
			Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.new(leaf[4], leaf[4], leaf[4]),
			CFrame = CFrame.new(position + Vector3.new(leaf[1], height + 1.5 + leaf[2], leaf[3])),
			Material = M.LeafyGrass, Color = leafColor, CanCollide = false,
		})
	end
end

local function buildRoads()
	Build.Part(world, {
		Name = "KingsRoad", Size = Vector3.new(470, 0.2, 16), CFrame = CFrame.new(0, 0.1, 68),
		Material = M.Ground, Color = C.Path, CanCollide = false,
	})
	for index = 1, Config.PlotCount do
		local x = (index - (Config.PlotCount + 1) / 2) * Config.PlotSpacing
		Build.Part(world, {
			Name = "PlotPath", Size = Vector3.new(10, 0.2, 20), CFrame = CFrame.new(x, 0.1, 51),
			Material = M.Ground, Color = C.Path, CanCollide = false,
		})
	end
	for _, zone in Config.MobZones do
		Build.Part(world, {
			Name = "ZonePath", Size = Vector3.new(12, 0.2, 36), CFrame = CFrame.new(zone.Center.X, 0.1, 93),
			Material = M.Ground, Color = C.Path, CanCollide = false,
		})
	end
end

-- Hanging lanterns on wooden posts along both sides of the King's Road
local ROAD_Z = 68
local ROAD_HALF_WIDTH = 8

local function lantern(parent, x, z)
	local cfg = Config.Lanterns
	local towardRoad = (ROAD_Z > z) and 1 or -1
	local iron = Color3.fromRGB(40, 38, 42)
	local model = Instance.new("Model")
	model.Name = "Lantern"
	model.Parent = parent

	Build.Part(model, { Name = "Base", Size = Vector3.new(1.4, 0.6, 1.4), CFrame = CFrame.new(x, 0.3, z), Material = M.Cobblestone, Color = C.StoneDark })
	Build.Part(model, { Name = "Post", Size = Vector3.new(0.55, 9, 0.55), CFrame = CFrame.new(x, 4.5, z), Material = M.Wood, Color = C.WoodDark })
	Build.Part(model, { Name = "Arm", Size = Vector3.new(0.35, 0.35, 2.6), CFrame = CFrame.new(x, 8.6, z + towardRoad * 1.1), Material = M.Wood, Color = C.WoodDark, CanCollide = false })
	Build.Part(model, { Name = "Brace", Size = Vector3.new(0.25, 0.25, 1.6),
		CFrame = CFrame.new(x, 7.9, z + towardRoad * 0.55) * CFrame.Angles(-math.rad(45) * towardRoad, 0, 0),
		Material = M.Wood, Color = C.WoodDark, CanCollide = false })

	local hangZ = z + towardRoad * 2.1
	Build.Part(model, { Name = "Chain", Size = Vector3.new(0.12, 0.7, 0.12), CFrame = CFrame.new(x, 8.1, hangZ), Material = M.Metal, Color = iron, CanCollide = false })
	Build.Part(model, { Name = "Roof", Size = Vector3.new(0.8, 0.3, 0.8), CFrame = CFrame.new(x, 7.75, hangZ) * CFrame.Angles(0, math.rad(45), 0), Material = M.Metal, Color = iron, CanCollide = false })
	Build.Part(model, { Name = "Cap", Size = Vector3.new(1.3, 0.25, 1.3), CFrame = CFrame.new(x, 7.5, hangZ), Material = M.Metal, Color = iron, CanCollide = false })
	local glass = Build.Part(model, {
		Name = "Flame", Size = Vector3.new(0.85, 1.2, 0.85), CFrame = CFrame.new(x, 6.75, hangZ),
		Material = M.Neon, Color = cfg.LightColor, Transparency = 0.1, CanCollide = false,
	})
	Build.Part(model, { Name = "Bottom", Size = Vector3.new(1.1, 0.25, 1.1), CFrame = CFrame.new(x, 6.0, hangZ), Material = M.Metal, Color = iron, CanCollide = false })
	for _, offset in { Vector3.new(0.5, 0, 0.5), Vector3.new(-0.5, 0, 0.5), Vector3.new(0.5, 0, -0.5), Vector3.new(-0.5, 0, -0.5) } do
		Build.Part(model, { Name = "Bar", Size = Vector3.new(0.12, 1.3, 0.12), CFrame = CFrame.new(Vector3.new(x, 6.75, hangZ) + offset), Material = M.Metal, Color = iron, CanCollide = false })
	end
	Build.Light(glass, cfg.LightColor, cfg.LightRange, cfg.LightBrightness)
end

local function buildLanterns()
	local folder = Instance.new("Folder")
	folder.Name = "RoadLanterns"
	folder.Parent = world

	-- x positions of paths that cross each side of the road (keep them clear)
	local plotSidePaths, zoneSidePaths = {}, {}
	for index = 1, Config.PlotCount do
		table.insert(plotSidePaths, (index - (Config.PlotCount + 1) / 2) * Config.PlotSpacing)
	end
	for _, zone in Config.MobZones do
		table.insert(zoneSidePaths, zone.Center.X)
	end
	local function blocked(x, paths)
		for _, px in paths do
			if math.abs(x - px) < 10 then
				return true
			end
		end
		return false
	end

	local spacing = Config.Lanterns.Spacing
	local halfLength = 225
	-- castle side of the road
	for x = -halfLength, halfLength, spacing do
		if not blocked(x, plotSidePaths) then
			lantern(folder, x, ROAD_Z - ROAD_HALF_WIDTH - 1.5)
		end
	end
	-- monster side, offset by half a gap so they zig-zag
	for x = -halfLength + spacing / 2, halfLength, spacing do
		if not blocked(x, zoneSidePaths) then
			lantern(folder, x, ROAD_Z + ROAD_HALF_WIDTH + 1.5)
		end
	end
end

local function zoneSign(zone)
	local minZ = zone.Center.Z - zone.Size.Y / 2
	local mobDef = Config.Mobs[zone.Mob]
	Build.Signpost(world, CFrame.new(zone.Center.X + 14, 0, minZ - 2),
		zone.DisplayName, string.format("%ss - %d gold each", mobDef.DisplayName, mobDef.Reward))
end

local function buildRatWarrens(zone)
	local model = Instance.new("Model")
	model.Name = zone.Id
	model.Parent = world
	local rng = Random.new(11)
	local minX, maxX, minZ, maxZ = zoneEdges(zone)
	local function randomSpot(inset)
		return Vector3.new(rng:NextNumber(minX + inset, maxX - inset), 0, rng:NextNumber(minZ + inset, maxZ - inset))
	end

	Build.Part(model, {
		Name = "Ground", Size = Vector3.new(zone.Size.X, 0.2, zone.Size.Y), CFrame = CFrame.new(zone.Center.X, 0.1, zone.Center.Z),
		Material = M.Mud, Color = Color3.fromRGB(96, 80, 60), CanCollide = false,
	})
	for _ = 1, 10 do -- rat holes
		local p = randomSpot(8)
		Build.VCyl(model, CFrame.new(p + Vector3.new(0, 0.25, 0)), 0.1, rng:NextNumber(3, 5),
			{ Name = "RatHole", Color = Color3.fromRGB(22, 18, 14), CanCollide = false })
	end
	for _ = 1, 12 do -- dirt mounds
		local p = randomSpot(6)
		local d = rng:NextNumber(4, 8)
		Build.Part(model, {
			Name = "Mound", Shape = Enum.PartType.Ball, Size = Vector3.new(d, d, d), CFrame = CFrame.new(p - Vector3.new(0, d * 0.3, 0)),
			Material = M.Ground, Color = Color3.fromRGB(110, 86, 60), CanCollide = false,
		})
	end
	for _ = 1, 8 do -- boulders
		local p = randomSpot(6)
		local s = rng:NextNumber(2, 4)
		Build.Part(model, {
			Name = "Boulder", Size = Vector3.new(s * 1.3, s, s), CFrame = CFrame.new(p + Vector3.new(0, s * 0.35, 0))
				* CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 6), rng:NextNumber(0, 1)),
			Material = M.Slate, Color = Color3.fromRGB(110, 106, 100), CanCollide = false,
		})
	end
	for _ = 1, 12 do -- scattered bones
		local p = randomSpot(6)
		Build.Part(model, {
			Name = "Bone", Size = Vector3.new(0.35, 0.35, rng:NextNumber(1.2, 2.2)),
			CFrame = CFrame.new(p + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
			Color = C.Bone, CanCollide = false,
		})
	end
	for _ = 1, 5 do -- broken crates
		local p = randomSpot(8)
		Build.Part(model, {
			Name = "BrokenCrate", Size = Vector3.new(2.4, 1.4, 2.4),
			CFrame = CFrame.new(p + Vector3.new(0, 0.6, 0)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
			Material = M.WoodPlanks, Color = C.Wood, CanCollide = false,
		})
	end
	zoneSign(zone)
end

local function buildGraveyard(zone)
	local model = Instance.new("Model")
	model.Name = zone.Id
	model.Parent = world
	local rng = Random.new(23)
	local minX, maxX, minZ, maxZ = zoneEdges(zone)

	Build.Part(model, {
		Name = "Ground", Size = Vector3.new(zone.Size.X, 0.2, zone.Size.Y), CFrame = CFrame.new(zone.Center.X, 0.1, zone.Center.Z),
		Material = M.Grass, Color = Color3.fromRGB(62, 76, 52), CanCollide = false,
	})

	-- rows of tombstones
	for z = minZ + 18, maxZ - 12, 17 do
		for x = minX + 14, maxX - 10, 15 do
			if rng:NextNumber() < 0.65 then
				local p = Vector3.new(x + rng:NextNumber(-3, 3), 0, z + rng:NextNumber(-3, 3))
				local tilt = CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), math.rad(rng:NextNumber(-10, 10)), math.rad(rng:NextNumber(-6, 6)))
				local stoneColor = Color3.fromRGB(116, 116, 122)
				if rng:NextNumber() < 0.75 then
					Build.Part(model, {
						Name = "Tombstone", Size = Vector3.new(2.4, 3.2, 0.6), CFrame = CFrame.new(p + Vector3.new(0, 1.5, 0)) * tilt,
						Material = M.Slate, Color = stoneColor, CanCollide = false,
					})
					Build.Part(model, {
						Name = "TombstoneTop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 2.4, 2.4),
						CFrame = CFrame.new(p + Vector3.new(0, 1.5, 0)) * tilt * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, math.rad(90), 0),
						Material = M.Slate, Color = stoneColor, CanCollide = false,
					})
				else
					Build.Part(model, {
						Name = "Cross", Size = Vector3.new(0.5, 4, 0.5), CFrame = CFrame.new(p + Vector3.new(0, 2, 0)) * tilt,
						Material = M.Wood, Color = C.WoodDark, CanCollide = false,
					})
					Build.Part(model, {
						Name = "Cross", Size = Vector3.new(2.2, 0.5, 0.5), CFrame = CFrame.new(p + Vector3.new(0, 2, 0)) * tilt * CFrame.new(0, 0.9, 0),
						Material = M.Wood, Color = C.WoodDark, CanCollide = false,
					})
				end
			end
		end
	end

	-- dead trees
	for _ = 1, 7 do
		local p = Vector3.new(rng:NextNumber(minX + 8, maxX - 8), 0, rng:NextNumber(minZ + 8, maxZ - 8))
		local height = rng:NextNumber(9, 13)
		Build.VCyl(model, CFrame.new(p + Vector3.new(0, height / 2, 0)), height, 1.4,
			{ Name = "DeadTree", Material = M.Wood, Color = Color3.fromRGB(70, 55, 45), CanCollide = false })
		for b = 1, 3 do
			local branchY = height * (0.55 + b * 0.12)
			Build.Part(model, {
				Name = "Branch", Size = Vector3.new(0.5, 4, 0.5),
				CFrame = CFrame.new(p + Vector3.new(0, branchY, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(35, 60))) * CFrame.new(0, 1.8, 0),
				Material = M.Wood, Color = Color3.fromRGB(70, 55, 45), CanCollide = false,
			})
		end
	end

	-- ghostly wisps
	for _ = 1, 6 do
		local p = Vector3.new(rng:NextNumber(minX + 10, maxX - 10), rng:NextNumber(3, 5), rng:NextNumber(minZ + 10, maxZ - 10))
		local wisp = Build.Part(model, {
			Name = "Wisp", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), CFrame = CFrame.new(p),
			Material = M.Neon, Color = Color3.fromRGB(120, 255, 150), CanCollide = false, CanQuery = false,
		})
		Build.Light(wisp, Color3.fromRGB(120, 255, 150), 12, 1.5)
	end

	-- low iron fence around the graveyard (open at the front)
	local fenceColor = Color3.fromRGB(45, 45, 50)
	local sides = {
		{ Vector2.new(minX, maxZ), Vector2.new(maxX, maxZ) },
		{ Vector2.new(minX, minZ), Vector2.new(minX, maxZ) },
		{ Vector2.new(maxX, minZ), Vector2.new(maxX, maxZ) },
		{ Vector2.new(minX, minZ), Vector2.new(zone.Center.X - 10, minZ) },
		{ Vector2.new(zone.Center.X + 10, minZ), Vector2.new(maxX, minZ) },
	}
	for _, side in sides do
		local a, b = side[1], side[2]
		local length = (b - a).Magnitude
		local mid = (a + b) / 2
		local alongX = math.abs(b.X - a.X) > 0.1
		Build.Part(model, {
			Name = "FenceRail", Size = alongX and Vector3.new(length, 0.3, 0.3) or Vector3.new(0.3, 0.3, length),
			CFrame = CFrame.new(mid.X, 3, mid.Y), Material = M.Metal, Color = fenceColor, CanCollide = false,
		})
		local count = math.floor(length / 6)
		for i = 0, count do
			local p = a:Lerp(b, i / math.max(count, 1))
			Build.Part(model, {
				Name = "FencePost", Size = Vector3.new(0.35, 3.6, 0.35), CFrame = CFrame.new(p.X, 1.8, p.Y),
				Material = M.Metal, Color = fenceColor, CanCollide = false,
			})
		end
	end
	zoneSign(zone)
end

local function buildForest()
	local model = Instance.new("Model")
	model.Name = "Forest"
	model.Parent = world
	local rng = Random.new(5)
	for x = -240, 240, 30 do
		tree(model, Vector3.new(x + rng:NextNumber(-6, 6), 0, -64 + rng:NextNumber(-6, 6)), rng)
	end
	for z = -40, 250, 30 do
		tree(model, Vector3.new(-262 + rng:NextNumber(-6, 6), 0, z), rng)
		tree(model, Vector3.new(262 + rng:NextNumber(-6, 6), 0, z), rng)
	end
end

function WorldBuilder.Build()
	world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = workspace

	setupGround()
	setupLighting()
	buildRoads()
	buildLanterns()
	buildForest()
	for _, zone in Config.MobZones do
		if zone.Mob == "GiantRat" then
			buildRatWarrens(zone)
		else
			buildGraveyard(zone)
		end
	end
end

return WorldBuilder
