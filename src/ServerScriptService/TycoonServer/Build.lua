--[[
	Build  (ModuleScript)
	Location: ServerScriptService > TycoonServer > Build

	Helpers for creating parts from code, plus the "rise from the ground"
	animation used when a castle stage is built.
]]

local TweenService = game:GetService("TweenService")

local Build = {}

local function safeFont(name, fallback)
	local ok, font = pcall(function()
		return Enum.Font[name]
	end)
	return (ok and font) or fallback
end

Build.TitleFont = safeFont("Fondamento", Enum.Font.Fantasy)

Build.Colors = {
	Mud = Color3.fromRGB(112, 88, 62),
	Grass = Color3.fromRGB(92, 134, 60),
	Stone = Color3.fromRGB(150, 146, 138),
	StoneDark = Color3.fromRGB(102, 98, 94),
	Wood = Color3.fromRGB(124, 86, 52),
	WoodDark = Color3.fromRGB(78, 52, 30),
	Roof = Color3.fromRGB(84, 64, 72),
	Gold = Color3.fromRGB(232, 182, 48),
	Iron = Color3.fromRGB(62, 62, 68),
	Canvas = Color3.fromRGB(214, 196, 150),
	Skin = Color3.fromRGB(234, 184, 146),
	Tunic = Color3.fromRGB(150, 118, 78),
	Pants = Color3.fromRGB(84, 62, 40),
	Straw = Color3.fromRGB(222, 192, 110),
	Bone = Color3.fromRGB(232, 226, 204),
	Fire = Color3.fromRGB(255, 150, 50),
	Window = Color3.fromRGB(255, 204, 110),
	Path = Color3.fromRGB(130, 105, 75),
}

-- Build.Part(parent, { Size = ..., CFrame = ..., Color = ..., ... })
-- Parts are Anchored by default. Use ClassName = "WedgePart" etc. for other types.
function Build.Part(parent, props)
	local part = Instance.new(props.ClassName or "Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		part.Shape = props.Shape
	end
	if props.Size then
		part.Size = props.Size
	end
	for key, value in props do
		if key ~= "ClassName" and key ~= "Shape" and key ~= "Size" then
			part[key] = value
		end
	end
	part.Parent = parent
	return part
end

-- Upright cylinder. `cframe` is the centre of the cylinder.
function Build.VCyl(parent, cframe, height, diameter, props)
	props = props or {}
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(height, diameter, diameter)
	props.CFrame = cframe * CFrame.Angles(0, 0, math.rad(90))
	return Build.Part(parent, props)
end

function Build.Weld(part0, part1)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part0
	weld.Part1 = part1
	weld.Parent = part1
	return weld
end

function Build.Light(parent, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range or 12
	light.Brightness = brightness or 1.5
	light.Shadows = false
	light.Parent = parent
	return light
end

function Build.Fire(parent, size)
	local fire = Instance.new("Fire")
	fire.Size = size or 3
	fire.Heat = 7
	fire.Color = Color3.fromRGB(255, 120, 40)
	fire.SecondaryColor = Color3.fromRGB(255, 215, 90)
	fire.Parent = parent
	return fire
end

function Build.Sparkles(parent, color, rate)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Sparkles"
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 1
	emitter.Rate = rate or 6
	emitter.Lifetime = NumberRange.new(1.2, 2.2)
	emitter.Speed = NumberRange.new(1.5, 3.5)
	emitter.SpreadAngle = Vector2.new(60, 60)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Parent = parent
	return emitter
end

-- Wooden signpost. The board's readable side faces cframe.LookVector.
function Build.Signpost(parent, cframe, titleText, subText)
	local C = Build.Colors
	local model = Instance.new("Model")
	model.Name = "Signpost"
	model.Parent = parent

	Build.Part(model, {
		Name = "Post", Size = Vector3.new(0.6, 7, 0.6), CFrame = cframe * CFrame.new(0, 3.5, 0.45),
		Material = Enum.Material.Wood, Color = C.WoodDark,
	})
	local board = Build.Part(model, {
		Name = "Board", Size = Vector3.new(10, 3.4, 0.3), CFrame = cframe * CFrame.new(0, 5.6, 0),
		Material = Enum.Material.WoodPlanks, Color = C.Wood,
	})

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -20, subText and 0.6 or 1, -6)
	title.Position = UDim2.fromOffset(10, 4)
	title.Font = Build.TitleFont
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(250, 232, 185)
	title.TextStrokeTransparency = 0.4
	title.Text = titleText
	title.Parent = gui

	local sub
	if subText then
		sub = Instance.new("TextLabel")
		sub.BackgroundTransparency = 1
		sub.Size = UDim2.new(1, -20, 0.36, 0)
		sub.Position = UDim2.new(0, 10, 0.6, 0)
		sub.Font = Enum.Font.SourceSansBold
		sub.TextScaled = true
		sub.TextColor3 = Color3.fromRGB(235, 215, 170)
		sub.Text = subText
		sub.Parent = gui
	end
	return model, title, sub
end

-- Makes every anchored part in `model` rise out of the ground one by one.
function Build.AnimateIn(model, duration)
	duration = duration or 1.2
	local parts = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Anchored then
			table.insert(parts, descendant)
		end
	end
	local count = math.max(#parts, 1)
	for i, part in parts do
		local targetCFrame = part.CFrame
		local targetTransparency = part.Transparency
		part.CFrame = targetCFrame - Vector3.new(0, 4, 0)
		part.Transparency = 1
		task.delay(duration * (i - 1) / count, function()
			if part.Parent then
				TweenService:Create(
					part,
					TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ CFrame = targetCFrame, Transparency = targetTransparency }
				):Play()
			end
		end)
	end
end

-- Sinks and fades a model, then destroys it.
function Build.AnimateOut(model, duration)
	duration = duration or 0.5
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			TweenService:Create(
				descendant,
				TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Transparency = 1, CFrame = descendant.CFrame - Vector3.new(0, 3, 0) }
			):Play()
		elseif descendant:IsA("Light") or descendant:IsA("Fire") or descendant:IsA("ParticleEmitter") then
			descendant.Enabled = false
		elseif descendant:IsA("LayerCollector") then
			descendant.Enabled = false
		elseif descendant:IsA("ProximityPrompt") then
			descendant.Enabled = false
		end
	end
	task.delay(duration + 0.1, function()
		model:Destroy()
	end)
end

return Build
