--[[
	MobModels  (ModuleScript)
	Location: ServerScriptService > TycoonServer > MobModels

	Builds the Giant Rat and Skeleton Warrior from blocks, with a Humanoid
	so they can walk. Later you can swap these for real models: just return
	a cloned model that has a Humanoid, a HumanoidRootPart and a Head.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("TycoonShared"):WaitForChild("Config"))
local Build = require(script.Parent.Build)

local C = Build.Colors
local M = Enum.Material

local MobModels = {}

local function newRig(name, rootSize, hipHeight)
	local model = Instance.new("Model")
	model.Name = name

	local rootY = hipHeight + rootSize.Y / 2
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = rootSize
	root.Transparency = 1
	root.CanCollide = true
	root.CFrame = CFrame.new(0, rootY, 0)
	root.Parent = model
	model.PrimaryPart = root

	local function add(partName, size, offset, color, material)
		local part = Instance.new("Part")
		part.Name = partName
		part.Size = size
		part.CFrame = root.CFrame * offset
		part.Color = color
		part.Material = material or M.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = false
		part.Massless = true
		part.Parent = model
		Build.Weld(root, part)
		return part
	end

	return model, add, rootY
end

local function addHealthBar(head, displayName, offsetY)
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Size = UDim2.fromOffset(110, 30)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.Parent = head

	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 14)
	nameLabel.Font = Enum.Font.SourceSansBold
	nameLabel.TextSize = 14
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.3
	nameLabel.Text = displayName
	nameLabel.Parent = gui

	local back = Instance.new("Frame")
	back.Position = UDim2.fromOffset(0, 17)
	back.Size = UDim2.new(1, 0, 0, 9)
	back.BackgroundColor3 = Color3.fromRGB(40, 20, 20)
	back.BorderSizePixel = 0
	back.Parent = gui
	local backCorner = Instance.new("UICorner")
	backCorner.CornerRadius = UDim.new(0, 4)
	backCorner.Parent = back

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(215, 55, 50)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = fill

	return fill
end

local function buildRat(def)
	local model, add, rootY = newRig("GiantRat", Vector3.new(2, 1.5, 3.5), def.HipHeight)
	local fur = Color3.fromRGB(104, 90, 80)
	local pink = Color3.fromRGB(214, 150, 150)

	add("Body", Vector3.new(2.6, 2, 4.4), CFrame.new(0, 0.3, 0), fur, M.Fabric)
	local head = add("Head", Vector3.new(1.8, 1.6, 2), CFrame.new(0, 0.5, -2.9), fur, M.Fabric)
	add("Snout", Vector3.new(1, 0.9, 1.1), CFrame.new(0, 0.25, -4.3), pink)
	add("Nose", Vector3.new(0.4, 0.35, 0.3), CFrame.new(0, 0.45, -4.9), Color3.fromRGB(40, 25, 25))
	add("Teeth", Vector3.new(0.5, 0.35, 0.15), CFrame.new(0, -0.25, -4.85), Color3.fromRGB(245, 240, 220))
	for _, side in { -1, 1 } do
		add("Ear", Vector3.new(0.8, 0.9, 0.2), CFrame.new(side * 0.75, 1.6, -2.5), pink)
		add("Eye", Vector3.new(0.3, 0.3, 0.2), CFrame.new(side * 0.5, 0.85, -3.9), Color3.fromRGB(255, 40, 40), M.Neon)
		for _, z in { -1.4, 1.4 } do
			add("Leg", Vector3.new(0.6, 1.2, 0.6), CFrame.new(side * 1, -1.1, z), fur)
		end
	end
	add("Tail", Vector3.new(0.35, 0.35, 4.5), CFrame.new(0, 0.1, 4.4) * CFrame.Angles(math.rad(12), 0, 0), pink)
	return model, head, rootY, 2
end

local function buildSkeleton(def)
	local model, add, rootY = newRig("Skeleton", Vector3.new(2, 2, 1), def.HipHeight)
	local dark = Color3.fromRGB(45, 40, 38)

	add("Torso", Vector3.new(1.8, 2, 0.9), CFrame.new(), C.Bone)
	for _, y in { 0.5, 0, -0.5 } do
		add("Rib", Vector3.new(1.4, 0.14, 0.05), CFrame.new(0, y, -0.47), dark)
	end
	local head = add("Head", Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 1.7, 0), C.Bone)
	add("Jaw", Vector3.new(0.9, 0.3, 0.1), CFrame.new(0, 1.3, -0.66), dark)
	for _, side in { -1, 1 } do
		add("Eye", Vector3.new(0.32, 0.32, 0.1), CFrame.new(side * 0.3, 1.85, -0.66), Color3.fromRGB(110, 255, 140), M.Neon)
		add("Arm", Vector3.new(0.45, 2, 0.45), CFrame.new(side * 1.2, -0.05, 0), C.Bone)
		add("Leg", Vector3.new(0.5, 2, 0.5), CFrame.new(side * 0.5, -2, 0), C.Bone)
	end
	add("RustyBlade", Vector3.new(0.2, 0.45, 3.2), CFrame.new(1.2, -1, -1.6), Color3.fromRGB(130, 100, 80), M.Metal)
	add("Shield", Vector3.new(0.25, 1.8, 1.5), CFrame.new(-1.55, -0.2, -0.2), C.Wood, M.WoodPlanks)
	return model, head, rootY, 1.8
end

-- Returns: model, rootHeight (how high the root must be above the ground), healthFill frame
function MobModels.Create(kind)
	local def = Config.Mobs[kind]
	local model, head, rootY, barOffset
	if kind == "GiantRat" then
		model, head, rootY, barOffset = buildRat(def)
	elseif kind == "Skeleton" then
		model, head, rootY, barOffset = buildSkeleton(def)
	else
		error("[MobModels] Unknown mob kind: " .. tostring(kind))
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.RigType = Enum.HumanoidRigType.R15
	humanoid.HipHeight = def.HipHeight
	humanoid.MaxHealth = def.MaxHealth
	humanoid.Health = def.MaxHealth
	humanoid.WalkSpeed = def.WanderSpeed
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.Parent = model
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)

	local fill = addHealthBar(head, def.DisplayName, barOffset)
	return model, rootY, fill
end

return MobModels
