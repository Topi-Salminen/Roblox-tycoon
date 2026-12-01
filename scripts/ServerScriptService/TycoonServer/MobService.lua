--[[
	MobService  (ModuleScript)
	Location: ServerScriptService > TycoonServer > MobService

	Spawns Giant Rats and Skeletons in their zones outside the castles,
	runs their simple AI (wander -> chase -> attack), pays gold to whoever
	lands the killing blow, and respawns them.

	Monsters never leave their zone, so castles are always safe.
]]

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))

local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local MobModels = require(script.Parent.MobModels)

local MobService = {}

local mobs = {}
local folder
local rng = Random.new()

local GOLD_TEXT = Color3.fromRGB(255, 215, 70)
local XP_TEXT = Color3.fromRGB(120, 200, 255)
local LEVEL_TEXT = Color3.fromRGB(150, 255, 150)
local DAMAGE_TEXT = Color3.fromRGB(255, 255, 255)
local HURT_TEXT = Color3.fromRGB(255, 80, 70)
local AI_TICK = 0.2

------------------------------------------------------------------------
-- ZONE HELPERS
------------------------------------------------------------------------
local function insideZone(position, zone, margin)
	return math.abs(position.X - zone.Center.X) <= zone.Size.X / 2 + margin
		and math.abs(position.Z - zone.Center.Z) <= zone.Size.Y / 2 + margin
end

local function clampToZone(position, zone, inset)
	local hx = zone.Size.X / 2 - inset
	local hz = zone.Size.Y / 2 - inset
	return Vector3.new(
		math.clamp(position.X, zone.Center.X - hx, zone.Center.X + hx),
		0,
		math.clamp(position.Z, zone.Center.Z - hz, zone.Center.Z + hz)
	)
end

local function randomPointInZone(zone)
	local point = Vector3.new(
		zone.Center.X + rng:NextNumber(-0.5, 0.5) * zone.Size.X,
		0,
		zone.Center.Z + rng:NextNumber(-0.5, 0.5) * zone.Size.Y
	)
	return clampToZone(point, zone, 6)
end

local function getCharacterTarget(player)
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return { Player = player, Character = character, Humanoid = humanoid, Root = root }
	end
	return nil
end

------------------------------------------------------------------------
-- SPAWN / DEATH
------------------------------------------------------------------------
local spawnMob

local function crumble(mob)
	for _, descendant in mob.Model:GetDescendants() do
		if descendant:IsA("WeldConstraint") then
			descendant:Destroy()
		end
	end
	for _, descendant in mob.Model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant ~= mob.Root then
			descendant.CanCollide = true
			descendant.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(8, 20), rng:NextNumber(-12, 12))
		end
	end
	local bar = mob.Model:FindFirstChild("HealthBar", true)
	if bar then
		bar.Enabled = false
	end
	Debris:AddItem(mob.Model, 3)
end

local function onDeath(mob)
	if mob.Dead then
		return
	end
	mob.Dead = true
	local index = table.find(mobs, mob)
	if index then
		table.remove(mobs, index)
	end

	local killer = mob.LastAttacker
	if killer and killer.Parent == Players and os.clock() - mob.LastHitTime < 20 then
		local stats = PlayerData.Get(killer)
		if stats then
			local position = mob.Root.Position
			local reward = mob.Def.Reward * Economy.CastleMultiplier(stats.CastleStage)
			PlayerData.AddGold(killer, reward)
			Remotes.FloatText:FireClient(killer, position + Vector3.new(0, 4.5, 0),
				"+" .. Format.Number(reward) .. " Gold", GOLD_TEXT, 1.3)

			-- Experience (bonus from the peasant's outfit)
			local xp = math.floor(mob.Def.XP * (1 + Economy.XPBonus(stats.PeasantOutfit)) + 0.5)
			local levelsGained = PlayerData.AddXP(killer, xp)
			Remotes.FloatText:FireClient(killer, position + Vector3.new(0, 2.8, 0), "+" .. xp .. " XP", XP_TEXT, 1)
			if mob.Def.KillStat then
				PlayerData.Increment(killer, mob.Def.KillStat, 1)
			end
			if levelsGained > 0 then
				local character = killer.Character
				local head = character and character:FindFirstChild("Head")
				if head then
					Remotes.FloatText:FireClient(killer, head.Position + Vector3.new(0, 2.5, 0), "LEVEL UP!", LEVEL_TEXT, 1.8)
				end
				Remotes.Notify:FireClient(killer, "Level up! You are now level " .. stats.Level .. ".", "success")
			end
		end
	end

	crumble(mob)
	task.delay(mob.Def.RespawnTime, spawnMob, mob.Zone)
end

spawnMob = function(zone)
	local def = Config.Mobs[zone.Mob]
	local model, rootY, healthFill = MobModels.Create(zone.Mob)
	local point = randomPointInZone(zone)
	model:PivotTo(CFrame.new(point.X, rootY + 0.3, point.Z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	model.Parent = folder

	local root = model.PrimaryPart
	pcall(function()
		root:SetNetworkOwner(nil) -- the server moves monsters, not players
	end)

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local mob = {
		Model = model,
		Root = root,
		Humanoid = humanoid,
		Def = def,
		Zone = zone,
		LastAttack = 0,
		LastAttacker = nil,
		LastHitTime = 0,
		NextWander = 0,
		Dead = false,
	}

	humanoid.HealthChanged:Connect(function(health)
		healthFill.Size = UDim2.fromScale(math.clamp(health / humanoid.MaxHealth, 0, 1), 1)
	end)
	humanoid.Died:Connect(function()
		onDeath(mob)
	end)

	table.insert(mobs, mob)
	return mob
end

------------------------------------------------------------------------
-- AI
------------------------------------------------------------------------
local function findTarget(mob)
	local myPosition = mob.Root.Position

	-- Fight back against whoever hit us recently
	if mob.LastAttacker and os.clock() - mob.LastHitTime < 8 then
		local target = getCharacterTarget(mob.LastAttacker)
		if target and insideZone(target.Root.Position, mob.Zone, 25) then
			return target, (target.Root.Position - myPosition).Magnitude
		end
	end

	local best, bestDistance = nil, mob.Def.AggroRange
	for _, player in Players:GetPlayers() do
		local target = getCharacterTarget(player)
		if target and insideZone(target.Root.Position, mob.Zone, 12) then
			local distance = (target.Root.Position - myPosition).Magnitude
			if distance < bestDistance then
				best, bestDistance = target, distance
			end
		end
	end
	return best, bestDistance
end

local function updateMob(mob, now)
	if mob.Dead or not mob.Root.Parent then
		return
	end
	local humanoid = mob.Humanoid
	if humanoid.Health <= 0 then
		return
	end

	local myPosition = mob.Root.Position
	local target, distance = findTarget(mob)

	if target then
		humanoid.WalkSpeed = mob.Def.WalkSpeed
		local targetPosition = target.Root.Position
		if distance > mob.Def.AttackRange then
			humanoid:MoveTo(targetPosition)
		else
			humanoid:MoveTo(myPosition)
			local flat = Vector3.new(targetPosition.X, myPosition.Y, targetPosition.Z)
			if (flat - myPosition).Magnitude > 0.1 then
				mob.Root.CFrame = CFrame.lookAt(myPosition, flat)
			end
			if now - mob.LastAttack >= mob.Def.AttackCooldown then
				mob.LastAttack = now
				if mob.Def.LungeOnAttack then
					humanoid.Jump = true
				end
				if not target.Character:FindFirstChildOfClass("ForceField") then
					target.Humanoid:TakeDamage(mob.Def.Damage)
					Remotes.FloatText:FireClient(target.Player, targetPosition + Vector3.new(0, 3, 0),
						"-" .. mob.Def.Damage, HURT_TEXT, 0.9)
				end
			end
		end
		mob.NextWander = now + 2
	else
		humanoid.WalkSpeed = mob.Def.WanderSpeed
		if not insideZone(myPosition, mob.Zone, 2) then
			humanoid:MoveTo(clampToZone(myPosition, mob.Zone, 10)) -- walk back home
		elseif now >= mob.NextWander then
			mob.NextWander = now + rng:NextNumber(3, 7)
			local offset = Vector3.new(rng:NextNumber(-25, 25), 0, rng:NextNumber(-25, 25))
			humanoid:MoveTo(clampToZone(myPosition + offset, mob.Zone, 6))
		end
	end
end

------------------------------------------------------------------------
-- PUBLIC
------------------------------------------------------------------------
function MobService.Start()
	folder = Instance.new("Folder")
	folder.Name = "Mobs"
	folder.Parent = workspace

	for _, zone in Config.MobZones do
		for _ = 1, zone.Count do
			spawnMob(zone)
		end
	end

	task.spawn(function()
		while true do
			local now = os.clock()
			for i = #mobs, 1, -1 do
				local mob = mobs[i]
				if mob then
					local ok, err = pcall(updateMob, mob, now)
					if not ok then
						warn("[MobService] " .. tostring(err))
					end
				end
			end
			task.wait(AI_TICK)
		end
	end)
end

function MobService.GetMobsNear(position, radius)
	local result = {}
	for _, mob in mobs do
		if not mob.Dead and (mob.Root.Position - position).Magnitude <= radius then
			table.insert(result, mob)
		end
	end
	return result
end

function MobService.DamageMob(mob, player, amount)
	if mob.Dead or mob.Humanoid.Health <= 0 then
		return
	end
	mob.LastAttacker = player
	mob.LastHitTime = os.clock()

	-- red flash
	local flash = Instance.new("Highlight")
	flash.FillColor = Color3.fromRGB(255, 60, 60)
	flash.FillTransparency = 0.35
	flash.OutlineTransparency = 1
	flash.Parent = mob.Model
	Debris:AddItem(flash, 0.15)

	-- knockback away from the player
	local character = player.Character
	local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
	if playerRoot then
		local away = mob.Root.Position - playerRoot.Position
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude > 0.01 then
			mob.Root.AssemblyLinearVelocity = away.Unit * 28 + Vector3.new(0, 12, 0)
		end
	end

	Remotes.FloatText:FireClient(player, mob.Root.Position + Vector3.new(rng:NextNumber(-1, 1), 3, 0),
		tostring(amount), DAMAGE_TEXT, 0.9)
	mob.Humanoid:TakeDamage(amount)
end

return MobService
