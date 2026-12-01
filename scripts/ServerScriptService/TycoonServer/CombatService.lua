--[[
	CombatService  (ModuleScript)
	Location: ServerScriptService > TycoonServer > CombatService

	Gives every player their current sword (Config.Swords[SwordTier]) each
	time they spawn, and swaps it when they forge a new one at the Blacksmith.
	Hits are checked on the server: any monster in front of you and within
	range takes damage. No player-vs-player damage.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))

local Build = require(script.Parent.Build)
local PlayerData = require(script.Parent.PlayerData)
local MobService = require(script.Parent.MobService)

local CombatService = {}

local SWORD = Config.Sword
local GOLD_RUNES = Color3.fromRGB(255, 210, 80)

local function buildSword(player, tier)
	local data = Config.Swords[tier] or Config.Swords[1]
	local isWood = data.BladeMaterial == Enum.Material.Wood
	local metal = isWood and Enum.Material.Wood or Enum.Material.Metal

	local tool = Instance.new("Tool")
	tool.Name = data.Name
	tool.ToolTip = string.format("[%s] %d damage", data.Rarity, data.Damage)
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	-- Stand the blade upright in the hand (see Config.Sword.GripTilt)
	tool.Grip = CFrame.Angles(math.rad(SWORD.GripTilt), 0, 0)
	tool:SetAttribute("IsSword", true)
	tool:SetAttribute("SwordTier", tier)
	tool:SetAttribute("Rarity", data.Rarity)

	-- The handle is the grip. The blade points along the handle's -Z.
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.38, 0.38, 1.3)
	handle.Color = data.Grip
	handle.Material = Enum.Material.Fabric
	handle.CanCollide = false
	handle.CFrame = CFrame.new(0, 500, 0)
	handle.Parent = tool

	local function piece(name, size, offset, color, material, shape)
		local part = Instance.new("Part")
		part.Name = name
		if shape then
			part.Shape = shape
		end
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

	local length, width = data.BladeLength, data.BladeWidth
	local bladeCentre = -(0.95 + length / 2)
	local bladeEnd = -(0.95 + length)

	piece("Guard", Vector3.new(data.GuardWidth, 0.3, 0.35), CFrame.new(0, 0, -0.78), data.GuardColor, data.GuardMaterial)
	if data.GuardRope then
		piece("GuardRope", Vector3.new(0.45, 0.42, 0.42), CFrame.new(0, 0, -0.78), data.GuardRope, Enum.Material.Fabric)
	end
	local blade = piece("Blade", Vector3.new(0.2, width, length), CFrame.new(0, 0, bladeCentre), data.BladeColor, data.BladeMaterial)
	piece("Ridge", Vector3.new(0.24, 0.12, length - 0.3), CFrame.new(0, 0, bladeCentre), data.Ridge,
		data.Glow and Enum.Material.Neon or data.BladeMaterial)
	-- a two-step tip so the blade looks pointed
	piece("Tip", Vector3.new(0.18, width * 0.6, 0.4), CFrame.new(0, 0, bladeEnd - 0.2), data.BladeColor, data.BladeMaterial)
	piece("Tip", Vector3.new(0.16, width * 0.25, 0.3), CFrame.new(0, 0, bladeEnd - 0.55), data.BladeColor, data.BladeMaterial)
	piece("Pommel", Vector3.new(0.45, 0.45, 0.35), CFrame.new(0, 0, 0.8), data.Pommel, metal)

	if data.Gem then
		piece("Gem", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, 0, -0.78), data.Gem, Enum.Material.Neon, Enum.PartType.Ball)
		piece("Gem", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0, 1.0), data.Gem, Enum.Material.Neon, Enum.PartType.Ball)
	end
	if data.GoldenRunes then
		for i = 1, 4 do
			local z = -(0.95 + length * (i / 5))
			local y = (i % 2 == 0) and width * 0.3 or -width * 0.3
			piece("Rune", Vector3.new(0.26, 0.1, 0.2), CFrame.new(0, y, z), GOLD_RUNES, Enum.Material.Neon)
		end
	end
	if data.Glow then
		Build.Light(blade, data.Glow, 10, 1.5)
	end
	if data.Sparkles then
		local emitter = Build.Sparkles(blade, data.Glow or Color3.new(1, 1, 1), 10)
		emitter.Lifetime = NumberRange.new(0.5, 0.9)
		emitter.Speed = NumberRange.new(0.3, 0.8)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.22),
			NumberSequenceKeypoint.new(1, 0),
		})
	end

	local slashSound = Instance.new("Sound")
	slashSound.Name = "Slash"
	slashSound.SoundId = "rbxasset://sounds/swordslash.wav"
	slashSound.Volume = 0.5
	slashSound.PlaybackSpeed = isWood and 0.8 or 1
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

		local stats = PlayerData.Get(player)
		local damage = Economy.SwordDamage(stats and stats.SwordTier or tier)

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
					MobService.DamageMob(mob, player, damage)
				end
			end
		end)
	end)

	return tool
end

local function findSwords(player)
	local found = {}
	for _, container in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if container then
			for _, child in container:GetChildren() do
				if child:IsA("Tool") and child:GetAttribute("IsSword") then
					table.insert(found, child)
				end
			end
		end
	end
	return found
end

function CombatService.GiveSword(player)
	task.wait(0.2) -- let the new Backpack appear after respawning
	local backpack = player:FindFirstChildOfClass("Backpack") or player:WaitForChild("Backpack", 5)
	if not backpack or #findSwords(player) > 0 then
		return nil
	end
	local stats = PlayerData.Get(player)
	local tool = buildSword(player, stats and stats.SwordTier or 1)
	tool.Parent = backpack
	return tool
end

-- Swap the old sword for the newly forged one (re-equips it if you were holding it)
function CombatService.RefreshSword(player)
	local character = player.Character
	local wasEquipped = false
	for _, sword in findSwords(player) do
		if character and sword.Parent == character then
			wasEquipped = true
		end
		sword:Destroy()
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local stats = PlayerData.Get(player)
	local tool = buildSword(player, stats and stats.SwordTier or 1)
	tool.Parent = backpack
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if wasEquipped and humanoid and humanoid.Health > 0 then
		humanoid:EquipTool(tool)
	end
end

return CombatService
