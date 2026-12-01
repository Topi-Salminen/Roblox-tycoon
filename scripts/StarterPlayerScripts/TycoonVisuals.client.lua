--[[
	TycoonVisuals  (LocalScript)
	Location: StarterPlayer > StarterPlayerScripts > TycoonVisuals

	Purely visual effects, run on each player's computer so they are smooth:
	  - the peasant's pickaxe swing
	  - rock shake + sparks on every hit
	  - floating "+gold" / "CRIT!" / damage numbers
	  - spinning halo and orbiting shards on high-tier rocks
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Format = require(ReplicatedStorage:WaitForChild("TycoonShared"):WaitForChild("Format"))
local Remotes = ReplicatedStorage:WaitForChild("TycoonRemotes")
local MineHit = Remotes:WaitForChild("MineHit")
local FloatTextRemote = Remotes:WaitForChild("FloatText")
local plotsFolder = workspace:WaitForChild("Plots")

local REST_ANGLE = math.rad(40)
local RAISED_ANGLE = math.rad(195)
local STRIKE_ANGLE = math.rad(80)
local VISIBLE_DISTANCE = 200

local GOLD_COLOR = Color3.fromRGB(255, 215, 70)
local CRIT_COLOR = Color3.fromRGB(255, 140, 40)

local function safeFont(name, fallback)
	local ok, font = pcall(function()
		return Enum.Font[name]
	end)
	return (ok and font) or fallback
end
local POP_FONT = safeFont("FredokaOne", Enum.Font.SourceSansBold)

------------------------------------------------------------------------
-- FLOATING TEXT
------------------------------------------------------------------------
local function floatText(position, text, color, scale)
	scale = scale or 1
	local attachment = Instance.new("Attachment")
	attachment.Position = position -- Terrain sits at the world origin
	attachment.Parent = workspace.Terrain

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(180 * scale, 44 * scale)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 120
	billboard.Parent = attachment

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = POP_FONT
	label.TextScaled = true
	label.TextColor3 = color or GOLD_COLOR
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = billboard

	TweenService:Create(attachment, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = position + Vector3.new(0, 4, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.6),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1.2, function()
		attachment:Destroy()
	end)
end

------------------------------------------------------------------------
-- PEASANT SWING
------------------------------------------------------------------------
local swinging = setmetatable({}, { __mode = "k" })
local shaking = setmetatable({}, { __mode = "k" })

local function tweenPivot(pivot, angle, duration, style, direction)
	local base = pivot:GetAttribute("BaseCFrame")
	local tween = TweenService:Create(pivot, TweenInfo.new(duration, style, direction), { CFrame = base * CFrame.Angles(angle, 0, 0) })
	tween:Play()
	return tween
end

-- Yields until the pickaxe strikes the rock
local function swing(peasant)
	local pivot = peasant and peasant:FindFirstChild("ArmPivot")
	if not pivot or not pivot:GetAttribute("BaseCFrame") or swinging[pivot] then
		return
	end
	swinging[pivot] = true
	tweenPivot(pivot, RAISED_ANGLE, 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out).Completed:Wait()
	tweenPivot(pivot, STRIKE_ANGLE, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
	task.delay(0.06, function()
		if pivot.Parent then
			tweenPivot(pivot, REST_ANGLE, 0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.Out).Completed:Wait()
		end
		swinging[pivot] = nil
	end)
end

local function shake(rock)
	if shaking[rock] then
		return
	end
	shaking[rock] = true
	local origin = rock:GetPivot()
	for _ = 1, 3 do
		rock:PivotTo(origin * CFrame.new((math.random() - 0.5) * 0.4, (math.random() - 0.5) * 0.25, (math.random() - 0.5) * 0.4))
		task.wait(0.03)
	end
	rock:PivotTo(origin)
	shaking[rock] = nil
end

local function impact(plotModel, amount, isCrit)
	local rock = plotModel:FindFirstChild("Rock")
	if not rock or not rock.PrimaryPart then
		return
	end
	local sparks = rock:FindFirstChild("HitSparks", true)
	if sparks then
		sparks:Emit(isCrit and 30 or 12)
	end
	task.spawn(shake, rock)

	local pivotPosition = rock:GetPivot().Position
	local topY = rock:GetAttribute("TopY") or (pivotPosition.Y + 8)
	local top = Vector3.new(pivotPosition.X, topY + 1.5, pivotPosition.Z)
		+ Vector3.new(math.random(-20, 20) / 10, math.random(0, 10) / 10, math.random(-20, 20) / 10)
	if isCrit then
		floatText(top, "CRIT! +" .. Format.Number(amount), CRIT_COLOR, 1.4)
	else
		floatText(top, "+" .. Format.Number(amount), GOLD_COLOR, 1)
	end
end

MineHit.OnClientEvent:Connect(function(plotIndex, amount, isCrit)
	local plotModel = plotsFolder:FindFirstChild("Plot" .. tostring(plotIndex))
	if not plotModel then
		return
	end
	local camera = workspace.CurrentCamera
	if camera and (plotModel:GetPivot().Position - camera.CFrame.Position).Magnitude > VISIBLE_DISTANCE then
		return -- too far away to see, skip the effects
	end
	task.spawn(function()
		swing(plotModel:FindFirstChild("Peasant"))
		impact(plotModel, amount, isCrit)
	end)
end)

FloatTextRemote.OnClientEvent:Connect(function(position, text, color, scale)
	if typeof(position) == "Vector3" then
		floatText(position, tostring(text), color, scale)
	end
end)

------------------------------------------------------------------------
-- SPIN THE HALO / ORBITING SHARDS (Frostveil Shard tier and above)
------------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for _, plotModel in plotsFolder:GetChildren() do
		local rock = plotModel:FindFirstChild("Rock")
		local orbit = rock and rock:FindFirstChild("OrbitPivot")
		local base = orbit and orbit:GetAttribute("BaseCFrame")
		if base then
			orbit.CFrame = base * CFrame.Angles(0, now * (orbit:GetAttribute("SpinSpeed") or 1), 0)
		end
	end
end)
