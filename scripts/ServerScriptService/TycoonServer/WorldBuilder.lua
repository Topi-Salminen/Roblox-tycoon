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

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(135, 128, 118)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.3
		atmosphere.Offset = 0.2
		atmosphere.Color = Color3.fromRGB(205, 196, 180)
		atmosphere.Decay = Color3.fromRGB(120, 108, 92)
		atmosphere.Glare = 0
		atmosphere.Haze = 1.4
		atmosphere.Parent = Lighting
	end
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
