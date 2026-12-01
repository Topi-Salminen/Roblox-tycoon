--[[
	CombatService  (ModuleScript)
	Location: ServerScriptService > TycoonServer > CombatService

	Gives every player a Wooden Sword each time they spawn.
	Hits are checked on the server: any monster in front of you and within
	range takes damage. No player-vs-player damage.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("TycoonShared"):WaitForChild("Config"))
local Build = require(script.Parent.Build)
local MobService = require(script.Parent.MobService)

local CombatService = {}

local SWORD = Config.Sword
local LIGHT_WOOD = Color3.fromRGB(176, 128, 78)
local DARK_WOOD = Color3.fromRGB(104, 70, 40)
local LEATHER = Color3.fromRGB(70, 45, 28)
local ROPE = Color3.fromRGB(196, 170, 120)

local function createSword(player)
	local tool = Instance.new("Tool")
	tool.Name = SWORD.Name
	tool.ToolTip = "Click to swing. Slay rats and skeletons for gold!"
	tool.CanBeDropped = false
	tool.RequiresHandle = true

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.38, 0.38, 1.3)
	handle.Color = LEATHER
	handle.Material = Enum.Material.Fabric -- leather-wrapped grip
	handle.CanCollide = false
	handle.CFrame = CFrame.new(0, 500, 0)
	handle.Parent = tool

	local function piece(name, size, offset, color, material)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = handle.CFrame * offset
		part.Color = color
		part.Material = material
		part.CanCollide = false
		part.Massless = true
		part.Parent = tool
		Build.Weld(handle, part)
		return part
	end
	-- A simple training sword carved from wood. The blade points along the handle's -Z (upwards when held)
	piece("Guard", Vector3.new(1.5, 0.3, 0.35), CFrame.new(0, 0, -0.78), DARK_WOOD, Enum.Material.WoodPlanks)
	piece("GuardRope", Vector3.new(0.45, 0.42, 0.42), CFrame.new(0, 0, -0.78), ROPE, Enum.Material.Fabric)
	piece("Blade", Vector3.new(0.22, 0.55, 3.6), CFrame.new(0, 0, -2.75), LIGHT_WOOD, Enum.Material.Wood)
	piece("BladeRidge", Vector3.new(0.26, 0.12, 3.4), CFrame.new(0, 0, -2.75), DARK_WOOD, Enum.Material.Wood)
	piece("Tip", Vector3.new(0.2, 0.36, 0.45), CFrame.new(0, 0, -4.75) * CFrame.Angles(0, 0, math.rad(45)), LIGHT_WOOD, Enum.Material.Wood)
	piece("Pommel", Vector3.new(0.45, 0.45, 0.35), CFrame.new(0, 0, 0.8), DARK_WOOD, Enum.Material.Wood)

	local slashSound = Instance.new("Sound")
	slashSound.Name = "Slash"
	slashSound.SoundId = "rbxasset://sounds/swordslash.wav"
	slashSound.Volume = 0.45
	slashSound.PlaybackSpeed = 0.8 -- a bit duller, less "metal"
	slashSound.Parent = handle

	local lastSwing = 0
	tool.Activated:Connect(function()
		local now = os.clock()
		if now - lastSwing < SWORD.Cooldown then
			return
		end
		lastSwing = now

		local character = tool.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then
			return
		end

		-- The default Animate script plays the slash animation when it sees this value
		local anim = Instance.new("StringValue")
		anim.Name = "toolanim"
		anim.Value = "Slash"
		anim.Parent = tool
		slashSound:Play()

		task.delay(0.12, function()
			if not root.Parent then
				return
			end
			local look = root.CFrame.LookVector
			local flatLook = Vector3.new(look.X, 0, look.Z).Unit
			for _, mob in MobService.GetMobsNear(root.Position, SWORD.Range + 3) do
				local offset = mob.Root.Position - root.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				local distance = flat.Magnitude
				if distance <= SWORD.Range and (distance < 3 or flat.Unit:Dot(flatLook) > 0.2) then
					MobService.DamageMob(mob, player, SWORD.Damage)
				end
			end
		end)
	end)

	return tool
end

function CombatService.GiveSword(player)
	task.wait(0.2) -- let the new Backpack appear after respawning
	local backpack = player:FindFirstChildOfClass("Backpack") or player:WaitForChild("Backpack", 5)
	if not backpack or backpack:FindFirstChild(SWORD.Name) then
		return
	end
	local character = player.Character
	if character and character:FindFirstChild(SWORD.Name) then
		return
	end
	createSword(player).Parent = backpack
end

return CombatService
