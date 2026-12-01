--[[
	TycoonUI  (LocalScript)
	Location: StarterPlayer > StarterPlayerScripts > TycoonUI

	Builds the whole interface from code:
	  - Gold counter, income per second, castle bonus and "next build" goal (top)
	  - Health bar + level/XP bar (bottom left, always visible)
	  - The Chronicle book button (left): goals and achievements
	  - Rock / Peasant upgrade panels (opened with E / F at the rock and peasant)
	  - Blacksmith sword panel (opened with E at the anvil)
	  - Toast notifications
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = ReplicatedStorage:WaitForChild("TycoonRemotes")
local RequestUpgrade = Remotes:WaitForChild("RequestUpgrade")

-- We draw our own health bar, so hide Roblox's
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

------------------------------------------------------------------------
-- STYLE
------------------------------------------------------------------------
local function safeFont(name, fallback)
	local ok, font = pcall(function()
		return Enum.Font[name]
	end)
	return (ok and font) or fallback
end

local FONT_TITLE = safeFont("Fondamento", Enum.Font.Fantasy)
local FONT_BODY = safeFont("Merriweather", Enum.Font.Garamond)
local FONT_BOLD = Enum.Font.SourceSansBold

local COLORS = {
	Parchment = Color3.fromRGB(238, 222, 184),
	ParchmentDark = Color3.fromRGB(216, 192, 146),
	Wood = Color3.fromRGB(92, 60, 34),
	WoodDark = Color3.fromRGB(58, 37, 20),
	Ink = Color3.fromRGB(52, 34, 20),
	Gold = Color3.fromRGB(255, 206, 64),
	Green = Color3.fromRGB(64, 140, 58),
	Red = Color3.fromRGB(165, 55, 42),
	Gray = Color3.fromRGB(125, 116, 104),
	Rock = Color3.fromRGB(128, 82, 205),
	Peasant = Color3.fromRGB(92, 140, 64),
	Castle = Color3.fromRGB(132, 124, 116),
	Forge = Color3.fromRGB(210, 105, 40),
	Chronicle = Color3.fromRGB(140, 50, 40),
	XP = Color3.fromRGB(110, 150, 255),
	BarBack = Color3.fromRGB(40, 28, 18),
	White = Color3.new(1, 1, 1),
}

local HEALTH_COLORS = {
	Full = Color3.fromRGB(60, 190, 70),        -- above 75%
	Light = Color3.fromRGB(150, 230, 110),     -- 75% and below: light green
	Orange = Color3.fromRGB(240, 150, 40),     -- 50% and below: orange
	Red = Color3.fromRGB(220, 50, 45),         -- 25% and below: red
}

local PANELS = {
	Rock = { Title = "The Mysterious Rock", Subtitle = "Press E next to your rock to open this.", Accent = COLORS.Rock },
	Peasant = { Title = "Your Loyal Servant", Subtitle = "Press F next to your peasant to open this.", Accent = COLORS.Peasant },
	Blacksmith = { Title = "The Blacksmith's Forge", Subtitle = "Forge a stronger sword. Rarer blades hit harder.", Accent = COLORS.Forge },
	Chronicle = { Title = "The Royal Chronicle", Subtitle = "Your goals and great deeds.", Accent = COLORS.Chronicle },
}

local function create(className, props, children)
	local instance = Instance.new(className)
	for key, value in props or {} do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
end

local function stroke(color, thickness)
	return create("UIStroke", { Color = color, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function getStats()
	local stats = {}
	for key, default in Config.DefaultStats do
		local value = player:GetAttribute(key)
		if value == nil then
			value = default
		end
		stats[key] = value
	end
	return stats
end

local function hasPlot()
	return player:GetAttribute("PlotIndex") ~= nil
end

------------------------------------------------------------------------
-- SCREEN
------------------------------------------------------------------------
local gui = create("ScreenGui", {
	Name = "TycoonUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})

------------------------------------------------------------------------
-- PROGRESS BARS
------------------------------------------------------------------------
local function progressBar(parent, position, size, textSize)
	local back = create("Frame", {
		Position = position, Size = size, BackgroundColor3 = COLORS.BarBack, BorderSizePixel = 0, Parent = parent,
	}, { corner(6) })
	local fill = create("Frame", {
		Size = UDim2.fromScale(0, 1), BackgroundColor3 = COLORS.Green, BorderSizePixel = 0, Parent = back,
	}, { corner(6) })
	local text = create("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT_BOLD, TextSize = textSize or 14,
		TextColor3 = COLORS.White, TextStrokeTransparency = 0.4, ZIndex = 2, Text = "", Parent = back,
	})
	return { Back = back, Fill = fill, Text = text }
end

local function setProgress(bar, current, target, color)
	local ratio = (target and target > 0) and math.clamp(current / target, 0, 1) or 1
	bar.Fill.Size = UDim2.fromScale(ratio, 1)
	bar.Fill.Visible = ratio > 0.001
	if color then
		bar.Fill.BackgroundColor3 = color
	end
	return ratio
end

------------------------------------------------------------------------
-- GOLD BAR (top centre)
------------------------------------------------------------------------
local goldFrame = create("Frame", {
	Name = "GoldBar",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(320, 72),
	BackgroundColor3 = COLORS.WoodDark,
	Parent = gui,
}, { corner(12), stroke(COLORS.Gold, 3) })
local goldScale = create("UIScale", { Parent = goldFrame })

local coin = create("Frame", {
	Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(14, 14), BackgroundColor3 = COLORS.Gold, Parent = goldFrame,
}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(Color3.fromRGB(170, 120, 20), 3) })
create("TextLabel", {
	BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "G", Font = FONT_TITLE,
	TextScaled = true, TextColor3 = Color3.fromRGB(150, 100, 10), Parent = coin,
})

local goldLabel = create("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromOffset(70, 4), Size = UDim2.new(1, -80, 0, 40),
	Font = FONT_TITLE, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = COLORS.Gold, Text = "0", Parent = goldFrame,
})
local rateLabel = create("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromOffset(70, 44), Size = UDim2.new(1, -80, 0, 20),
	Font = FONT_BOLD, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = COLORS.Parchment, Text = "", Parent = goldFrame,
})
local goalLabel = create("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 86), Size = UDim2.fromOffset(320, 26),
	BackgroundColor3 = COLORS.Wood, BackgroundTransparency = 0.15, Font = FONT_BOLD, TextSize = 16,
	TextColor3 = COLORS.Parchment, Text = "", Parent = gui,
}, { corner(8) })

------------------------------------------------------------------------
-- VITALS: health + level (bottom left, always visible)
------------------------------------------------------------------------
local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local vitals = create("Frame", {
	Name = "Vitals",
	AnchorPoint = Vector2.new(0, 1),
	Position = isPhone and UDim2.new(0, 12, 1, -170) or UDim2.new(0, 12, 1, -12),
	Size = UDim2.fromOffset(300, 84),
	BackgroundColor3 = COLORS.WoodDark,
	BackgroundTransparency = 0.1,
	Parent = gui,
}, { corner(12), stroke(COLORS.Gold, 2) })

create("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(50, 26),
	Font = FONT_TITLE, TextSize = 22, TextColor3 = Color3.fromRGB(255, 120, 110), Text = "HP", Parent = vitals,
})
local healthBar = progressBar(vitals, UDim2.fromOffset(64, 10), UDim2.new(1, -76, 0, 26), 16)

local levelBadge = create("TextLabel", {
	BackgroundColor3 = COLORS.XP, Position = UDim2.fromOffset(10, 46), Size = UDim2.fromOffset(46, 28),
	Font = FONT_BOLD, TextSize = 16, TextColor3 = COLORS.White, TextStrokeTransparency = 0.5, Text = "Lv 1", Parent = vitals,
}, { corner(8) })
local xpBar = progressBar(vitals, UDim2.fromOffset(64, 48), UDim2.new(1, -76, 0, 24), 14)
xpBar.Fill.BackgroundColor3 = COLORS.XP

local healthConnection
local healthPulse

local function healthColor(ratio)
	if ratio > 0.75 then
		return HEALTH_COLORS.Full
	elseif ratio > 0.5 then
		return HEALTH_COLORS.Light
	elseif ratio > 0.25 then
		return HEALTH_COLORS.Orange
	end
	return HEALTH_COLORS.Red
end

local function updateHealth(humanoid)
	local maxHealth = math.max(humanoid.MaxHealth, 1)
	local health = math.max(humanoid.Health, 0)
	local ratio = math.clamp(health / maxHealth, 0, 1)
	TweenService:Create(healthBar.Fill, TweenInfo.new(0.25), {
		Size = UDim2.fromScale(ratio, 1),
		BackgroundColor3 = healthColor(ratio),
	}):Play()
	healthBar.Fill.Visible = ratio > 0.001
	healthBar.Text.Text = string.format("%d / %d", math.ceil(health), math.floor(maxHealth))

	-- pulse the bar when you are close to death
	if ratio <= 0.25 and ratio > 0 then
		if not healthPulse then
			healthPulse = TweenService:Create(healthBar.Fill,
				TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.45 })
			healthPulse:Play()
		end
	elseif healthPulse then
		healthPulse:Cancel()
		healthPulse = nil
		healthBar.Fill.BackgroundTransparency = 0
	end
end

local function watchCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	if healthConnection then
		healthConnection:Disconnect()
	end
	healthConnection = humanoid.HealthChanged:Connect(function()
		updateHealth(humanoid)
	end)
	updateHealth(humanoid)
end
player.CharacterAdded:Connect(watchCharacter)
if player.Character then
	task.spawn(watchCharacter, player.Character)
end

------------------------------------------------------------------------
-- THE CHRONICLE BOOK BUTTON (left side)
------------------------------------------------------------------------
local bookButton = create("TextButton", {
	Name = "ChronicleButton",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 16, 0.5, -20),
	Size = UDim2.fromOffset(74, 92),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	Parent = gui,
})
local book = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = bookButton })
-- pages peeking out at the right and bottom
create("Frame", {
	Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -8, 1, -6),
	BackgroundColor3 = Color3.fromRGB(240, 228, 198), Parent = book,
}, { corner(6), stroke(Color3.fromRGB(170, 150, 110), 1) })
-- leather cover
local cover = create("Frame", {
	Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = Color3.fromRGB(128, 50, 38), Parent = book,
}, { corner(6), stroke(Color3.fromRGB(60, 22, 16), 2) })
create("Frame", {
	Size = UDim2.new(0, 12, 1, 0), BackgroundColor3 = Color3.fromRGB(88, 32, 24), BorderSizePixel = 0, Parent = cover,
}, { corner(6) })
for _, y in { 0.18, 0.82 } do -- straps on the spine
	create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, y), Size = UDim2.new(0, 12, 0, 4),
		BackgroundColor3 = COLORS.Gold, BorderSizePixel = 0, Parent = cover,
	})
end
for _, pos in { Vector2.new(1, 0), Vector2.new(1, 1) } do -- metal corner caps
	create("Frame", {
		AnchorPoint = pos, Position = UDim2.fromScale(pos.X, pos.Y), Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = COLORS.Gold, BorderSizePixel = 0, Parent = cover,
	})
end
-- gold emblem in the middle
create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 6, 0.42, 0), Size = UDim2.fromOffset(24, 24),
	Rotation = 45, BackgroundColor3 = COLORS.Gold, Parent = cover,
}, { stroke(Color3.fromRGB(150, 100, 20), 2) })
create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 6, 0.42, 0), Size = UDim2.fromOffset(10, 10),
	BackgroundColor3 = Color3.fromRGB(200, 40, 40), Parent = cover,
}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }) })
create("TextLabel", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 6, 0.68, 0),
	Size = UDim2.new(1, -16, 0, 14), Font = FONT_TITLE, TextScaled = true, TextColor3 = COLORS.Gold, Text = "Deeds", Parent = cover,
})
create("TextLabel", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 4),
	Size = UDim2.fromOffset(110, 22), Font = FONT_TITLE, TextSize = 20, TextColor3 = COLORS.Gold,
	TextStrokeTransparency = 0.3, Text = "Chronicle", Parent = bookButton,
})
local badge = create("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = Color3.fromRGB(210, 40, 40), Font = FONT_BOLD, TextSize = 15, TextColor3 = COLORS.White,
	Text = "0", Visible = false, ZIndex = 3, Parent = bookButton,
}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(COLORS.White, 2) })

bookButton.MouseEnter:Connect(function()
	TweenService:Create(book, TweenInfo.new(0.15), { Rotation = -6 }):Play()
end)
bookButton.MouseLeave:Connect(function()
	TweenService:Create(book, TweenInfo.new(0.15), { Rotation = 0 }):Play()
end)

------------------------------------------------------------------------
-- PANEL SHELL (shared by all panels)
------------------------------------------------------------------------
local panel = create("Frame", {
	Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.53),
	Size = UDim2.fromOffset(500, 460), BackgroundColor3 = COLORS.Parchment, Visible = false, Parent = gui,
}, { corner(12), stroke(COLORS.Wood, 5) })
local panelScale = create("UIScale", { Parent = panel })
local panelAccent = create("Frame", {
	Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = COLORS.Rock, BorderSizePixel = 0, Parent = panel,
}, { corner(12) })
local panelTitle = create("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 12), Size = UDim2.new(1, -80, 0, 40),
	Font = FONT_TITLE, TextSize = 34, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = COLORS.Ink, Text = "", Parent = panel,
})
local panelSubtitle = create("TextLabel", {
	BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 52), Size = UDim2.new(1, -40, 0, 20),
	Font = FONT_BODY, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = COLORS.Ink,
	TextTransparency = 0.3, Text = "", Parent = panel,
})
local closeButton = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 14), Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = COLORS.Red, Text = "X", Font = FONT_BOLD, TextSize = 22, TextColor3 = COLORS.White, Parent = panel,
}, { corner(8), stroke(COLORS.WoodDark, 2) })

-- Tabs (only used by the Chronicle)
local tabBar = create("Frame", {
	Position = UDim2.fromOffset(14, 80), Size = UDim2.new(1, -28, 0, 36), BackgroundTransparency = 1, Visible = false, Parent = panel,
}, { create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }) })
local function tabButton(text)
	return create("TextButton", {
		Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = COLORS.ParchmentDark, Font = FONT_TITLE, TextSize = 20,
		TextColor3 = COLORS.Ink, Text = text, Parent = tabBar,
	}, { corner(8), stroke(COLORS.Wood, 2) })
end
local goalsTab = tabButton("Goals")
local achievementsTab = tabButton("Achievements")

local list = create("ScrollingFrame", {
	Position = UDim2.fromOffset(14, 84), Size = UDim2.new(1, -28, 1, -98), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 6, ScrollBarImageColor3 = COLORS.Wood, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = panel,
}, {
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	create("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 8) }),
})

local function clearList()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

------------------------------------------------------------------------
-- NOTIFICATIONS
------------------------------------------------------------------------
local toastHolder = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.fromOffset(480, 220),
	BackgroundTransparency = 1, Parent = gui,
}, {
	create("UIListLayout", {
		Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}),
})

local toastCount = 0
local function notify(text, kind)
	if not text or text == "" then
		return
	end
	toastCount += 1
	local color, textColor = COLORS.Wood, COLORS.White
	if kind == "success" then
		color = COLORS.Green
	elseif kind == "error" then
		color = COLORS.Red
	elseif kind == "achievement" then
		color, textColor = COLORS.Gold, COLORS.Ink
	end

	local toastStroke = stroke(COLORS.WoodDark, 2)
	local toast = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = color, BackgroundTransparency = 0.08,
		Font = (kind == "achievement") and FONT_TITLE or FONT_BOLD, TextSize = (kind == "achievement") and 22 or 18,
		TextWrapped = true, TextColor3 = textColor, TextStrokeTransparency = (kind == "achievement") and 1 or 0.6,
		Text = text, LayoutOrder = toastCount, Parent = toastHolder,
	}, { corner(8), toastStroke, create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })

	local toasts = {}
	for _, child in toastHolder:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(toasts, child)
		end
	end
	table.sort(toasts, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #toasts > 4 do
		table.remove(toasts, 1):Destroy()
	end

	task.delay((kind == "achievement") and 4.5 or 3.5, function()
		if not toast.Parent then
			return
		end
		local info = TweenInfo.new(0.4)
		TweenService:Create(toast, info, { BackgroundTransparency = 1, TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(toastStroke, info, { Transparency = 1 }):Play()
		task.wait(0.45)
		toast:Destroy()
	end)
end

------------------------------------------------------------------------
-- BUYING
------------------------------------------------------------------------
local buying = false
local refreshPanel -- defined below

local function buy(upgradeId)
	if buying then
		return
	end
	buying = true
	local callOk, success, message = pcall(function()
		return RequestUpgrade:InvokeServer(upgradeId)
	end)
	buying = false
	if callOk then
		notify(message, success and "success" or "error")
	else
		notify("Could not reach the server.", "error")
	end
	refreshPanel()
end

------------------------------------------------------------------------
-- ROCK / PEASANT UPGRADE CARDS
------------------------------------------------------------------------
local currentPanel = nil
local upgradeCards = {}

local function makeUpgradeCard(order, accent)
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 108), BackgroundColor3 = COLORS.ParchmentDark, LayoutOrder = order, Parent = list,
	}, { corner(10), stroke(COLORS.Wood, 2) })
	local accentBar = create("Frame", {
		Position = UDim2.fromOffset(8, 10), Size = UDim2.new(0, 6, 1, -20), BackgroundColor3 = accent, BorderSizePixel = 0, Parent = card,
	}, { corner(3) })

	local function line(y, height, font, size, color, transparency)
		return create("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(22, y), Size = UDim2.new(1, -170, 0, height),
			Font = font, TextSize = size, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = color, TextTransparency = transparency or 0, Text = "", Parent = card,
		})
	end

	local buyButton = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(132, 66),
		BackgroundColor3 = COLORS.Green, Font = FONT_BOLD, TextSize = 19, TextWrapped = true,
		TextColor3 = COLORS.White, TextStrokeTransparency = 0.6, Text = "", Parent = card,
	}, { corner(10), stroke(COLORS.WoodDark, 2) })

	return {
		Frame = card,
		Accent = accentBar,
		Title = line(6, 28, FONT_TITLE, 24, COLORS.Ink),
		Description = line(34, 20, FONT_BODY, 14, COLORS.Ink, 0.25),
		Now = line(58, 20, FONT_BOLD, 16, COLORS.Ink),
		Next = line(80, 20, FONT_BOLD, 16, COLORS.Green),
		Buy = buyButton,
	}
end

local function buildUpgradePanel(panelName)
	local accent = PANELS[panelName].Accent
	for order, upgradeId in Config.UpgradeOrder[panelName] do
		local card = makeUpgradeCard(order, accent)
		upgradeCards[upgradeId] = card
		card.Buy.MouseButton1Click:Connect(function()
			buy(upgradeId)
		end)
	end
end

local function refreshUpgradePanel(panelName, stats)
	for _, upgradeId in Config.UpgradeOrder[panelName] do
		local card = upgradeCards[upgradeId]
		if card then
			local def = Config.Upgrades[upgradeId]
			local level = stats[upgradeId]
			local maxLevel = Economy.GetMaxLevel(upgradeId)
			local nowText, nextText = Economy.Describe(upgradeId, level)
			local cost = Economy.GetCost(upgradeId, level)

			if def.Kind == "Tier" then
				card.Title.Text = string.format("%s  (%d/%d)", def.Name, level, maxLevel)
			else
				card.Title.Text = string.format("%s  (Lv %d/%d)", def.Name, level, maxLevel)
			end
			card.Description.Text = def.Description
			card.Now.Text = "Now: " .. nowText
			if cost then
				card.Next.Text = "Next: " .. (nextText or "")
				card.Buy.Text = "Buy\n" .. Format.Number(cost) .. " Gold"
				card.Buy.BackgroundColor3 = (stats.Gold >= cost) and COLORS.Green or COLORS.Red
			else
				card.Next.Text = "Fully upgraded!"
				card.Buy.Text = "MAXED"
				card.Buy.BackgroundColor3 = COLORS.Gray
			end
		end
	end
end

------------------------------------------------------------------------
-- BLACKSMITH: every sword with its rarity
------------------------------------------------------------------------
local swordCards = {}

local function buildBlacksmithPanel()
	for index, sword in Config.Swords do
		local rarityColor = Config.Rarities[sword.Rarity] or COLORS.Gray
		local card = makeUpgradeCard(index, rarityColor)
		local tag = create("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -150, 0, 8), Size = UDim2.fromOffset(88, 22),
			BackgroundColor3 = rarityColor, Font = FONT_BOLD, TextSize = 14, TextColor3 = COLORS.White,
			TextStrokeTransparency = 0.4, Text = string.upper(sword.Rarity), Parent = card.Frame,
		}, { corner(6) })
		card.Title.Size = UDim2.new(1, -250, 0, 28)
		card.Rarity = tag
		card.Buy.MouseButton1Click:Connect(function()
			local stats = getStats()
			if index == stats.SwordTier + 1 then
				buy("SwordTier")
			end
		end)
		swordCards[index] = card
	end
end

local function refreshBlacksmithPanel(stats)
	for index, sword in Config.Swords do
		local card = swordCards[index]
		if card then
			local rarityColor = Config.Rarities[sword.Rarity] or COLORS.Gray
			card.Title.Text = sword.Name
			card.Title.TextColor3 = (index == #Config.Swords) and Color3.fromRGB(150, 30, 70) or COLORS.Ink
			card.Description.Text = string.format("%s blade", sword.Rarity)
			card.Now.Text = string.format("Damage: %d", sword.Damage)
			card.Next.Text = (sword.Glow and "Glowing details" or "")
			card.Next.TextColor3 = rarityColor
			card.Buy.Active = true
			card.Buy.AutoButtonColor = true

			if index == stats.SwordTier then
				card.Buy.Text = "EQUIPPED"
				card.Buy.BackgroundColor3 = COLORS.Green
			elseif index < stats.SwordTier then
				card.Buy.Text = "Forged"
				card.Buy.BackgroundColor3 = COLORS.Gray
			elseif index == stats.SwordTier + 1 then
				card.Buy.Text = "Forge\n" .. Format.Number(sword.Cost) .. " Gold"
				card.Buy.BackgroundColor3 = (stats.Gold >= sword.Cost) and COLORS.Green or COLORS.Red
			else
				card.Buy.Text = "Locked"
				card.Buy.BackgroundColor3 = COLORS.Gray
				card.Buy.AutoButtonColor = false
			end
		end
	end
end

------------------------------------------------------------------------
-- CHRONICLE: goals + achievements
------------------------------------------------------------------------
local chronicleTab = "Goals"
local goalCards = {}
local achievementCards = {}
local completed = {}
local unseen = 0
local achievementsReady = false

local function makeProgressCard(order, height)
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, height or 92), BackgroundColor3 = COLORS.ParchmentDark, LayoutOrder = order, Parent = list,
	}, { corner(10) })
	local cardStroke = stroke(COLORS.Wood, 2)
	cardStroke.Parent = card
	local accent = create("Frame", {
		Position = UDim2.fromOffset(8, 10), Size = UDim2.new(0, 6, 1, -20), BackgroundColor3 = COLORS.Gold, BorderSizePixel = 0, Parent = card,
	}, { corner(3) })
	local title = create("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 6), Size = UDim2.new(1, -120, 0, 28),
		Font = FONT_TITLE, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = COLORS.Ink, Text = "", Parent = card,
	})
	local status = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), BackgroundTransparency = 1, Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(100, 24),
		Font = FONT_BOLD, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = COLORS.Green, Text = "", Parent = card,
	})
	local detail = create("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(22, 34), Size = UDim2.new(1, -34, 0, 20),
		Font = FONT_BODY, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = COLORS.Ink, TextTransparency = 0.2, Text = "", Parent = card,
	})
	local bar = progressBar(card, UDim2.fromOffset(22, 60), UDim2.new(1, -34, 0, 20), 14)
	return { Frame = card, Stroke = cardStroke, Accent = accent, Title = title, Status = status, Detail = detail, Bar = bar }
end

local function getGoals(stats)
	local goals = {}
	if hasPlot() then
		local nextStage = Config.CastleStages[stats.CastleStage + 1]
		if nextStage then
			table.insert(goals, {
				Title = "Build the " .. nextStage.Name,
				Detail = "Step on the golden build pad. " .. nextStage.Description,
				Current = stats.Gold, Target = nextStage.Cost, Unit = "Gold", Color = COLORS.Castle,
			})
		end
		local rockCost = Economy.GetCost("RockTier", stats.RockTier)
		if rockCost then
			table.insert(goals, {
				Title = "Awaken the " .. Config.RockTiers[stats.RockTier + 1].Name,
				Detail = "Press E at your rock to upgrade it.",
				Current = stats.Gold, Target = rockCost, Unit = "Gold", Color = COLORS.Rock,
			})
		end
		local blacksmithIndex = Config.StageIndex("Blacksmith")
		if not Economy.HasBuilding(stats, "Blacksmith") then
			table.insert(goals, {
				Title = "Raise a Blacksmith",
				Detail = "Keep building your castle to unlock sword upgrades.",
				Current = stats.CastleStage, Target = blacksmithIndex, Unit = "castle stages", Color = COLORS.Forge,
			})
		else
			local swordCost = Economy.GetCost("SwordTier", stats.SwordTier)
			if swordCost then
				local sword = Config.Swords[stats.SwordTier + 1]
				table.insert(goals, {
					Title = "Forge the " .. sword.Name,
					Detail = sword.Rarity .. " sword. Press E at your Blacksmith's anvil.",
					Current = stats.Gold, Target = swordCost, Unit = "Gold", Color = Config.Rarities[sword.Rarity],
				})
			end
		end
		local outfitCost = Economy.GetCost("PeasantOutfit", stats.PeasantOutfit)
		if outfitCost then
			local outfit = Config.Outfits[stats.PeasantOutfit + 1]
			table.insert(goals, {
				Title = "Dress your servant as a " .. outfit.Name,
				Detail = string.format("+%d%% XP from monsters. Press F at your peasant.", math.floor(outfit.XPBonus * 100 + 0.5)),
				Current = stats.Gold, Target = outfitCost, Unit = "Gold", Color = COLORS.Peasant,
			})
		end
	end
	table.insert(goals, {
		Title = "Reach level " .. (stats.Level + 1),
		Detail = "Slay giant rats and skeletons beyond the road.",
		Current = stats.XP, Target = Economy.XPToNext(stats.Level), Unit = "XP", Color = COLORS.XP,
	})
	-- the next unfinished achievement
	for index, achievement in Config.Achievements do
		if not completed[index] then
			table.insert(goals, {
				Title = "Achievement: " .. achievement.Name,
				Detail = achievement.Description,
				Current = stats[achievement.Stat] or 0, Target = achievement.Target, Unit = "", Color = COLORS.Gold,
			})
			break
		end
	end
	return goals
end

local function progressText(current, target, unit)
	if current >= target then
		return "Ready!"
	end
	local suffix = (unit ~= "") and (" " .. unit) or ""
	return Format.Number(current) .. " / " .. Format.Number(target) .. suffix
end

local function refreshGoals(stats)
	local goals = getGoals(stats)
	for index, goal in goals do
		local card = goalCards[index]
		if not card then
			card = makeProgressCard(index)
			goalCards[index] = card
		end
		card.Frame.Visible = true
		card.Title.Text = goal.Title
		card.Detail.Text = goal.Detail
		card.Accent.BackgroundColor3 = goal.Color or COLORS.Gold
		local ratio = setProgress(card.Bar, goal.Current, goal.Target, goal.Color)
		card.Bar.Text.Text = progressText(goal.Current, goal.Target, goal.Unit)
		card.Status.Text = (ratio >= 1) and "READY" or string.format("%d%%", math.floor(ratio * 100))
	end
	for index = #goals + 1, #goalCards do
		goalCards[index].Frame.Visible = false
	end
end

local function refreshAchievements(stats)
	for index, achievement in Config.Achievements do
		local card = achievementCards[index]
		if not card then
			card = makeProgressCard(index)
			achievementCards[index] = card
		end
		local current = stats[achievement.Stat] or 0
		local done = completed[index] == true
		card.Title.Text = achievement.Name
		card.Detail.Text = achievement.Description
		setProgress(card.Bar, current, achievement.Target, done and COLORS.Gold or COLORS.Green)
		card.Bar.Text.Text = done and "Completed" or progressText(current, achievement.Target, "")
		card.Status.Text = done and "COMPLETE" or ""
		card.Status.TextColor3 = Color3.fromRGB(170, 120, 20)
		card.Stroke.Color = done and COLORS.Gold or COLORS.Wood
		card.Stroke.Thickness = done and 3 or 2
		card.Frame.BackgroundColor3 = done and Color3.fromRGB(235, 210, 140) or COLORS.ParchmentDark
		card.Accent.BackgroundColor3 = done and COLORS.Gold or COLORS.Gray
	end
end

local function countCompleted()
	local count = 0
	for _ in completed do
		count += 1
	end
	return count
end

local function updateBadge()
	badge.Visible = unseen > 0
	badge.Text = tostring(math.min(unseen, 99))
	achievementsTab.Text = string.format("Achievements (%d/%d)", countCompleted(), #Config.Achievements)
end

local function checkAchievements()
	local stats = getStats()
	for index, achievement in Config.Achievements do
		if not completed[index] and (stats[achievement.Stat] or 0) >= achievement.Target then
			completed[index] = true
			if achievementsReady then
				unseen += 1
				notify("Achievement unlocked: " .. achievement.Name, "achievement")
			end
		end
	end
	updateBadge()
end

local function selectTab(tabName)
	chronicleTab = tabName
	clearList()
	table.clear(goalCards)
	table.clear(achievementCards)
	goalsTab.BackgroundColor3 = (tabName == "Goals") and COLORS.Gold or COLORS.ParchmentDark
	achievementsTab.BackgroundColor3 = (tabName == "Achievements") and COLORS.Gold or COLORS.ParchmentDark
	list.CanvasPosition = Vector2.zero
	if tabName == "Achievements" then
		unseen = 0
		updateBadge()
	end
	refreshPanel()
end
goalsTab.MouseButton1Click:Connect(function()
	selectTab("Goals")
end)
achievementsTab.MouseButton1Click:Connect(function()
	selectTab("Achievements")
end)

------------------------------------------------------------------------
-- OPEN / CLOSE / REFRESH
------------------------------------------------------------------------
refreshPanel = function()
	if not currentPanel or not panel.Visible then
		return
	end
	local stats = getStats()
	if currentPanel == "Rock" or currentPanel == "Peasant" then
		refreshUpgradePanel(currentPanel, stats)
	elseif currentPanel == "Blacksmith" then
		refreshBlacksmithPanel(stats)
	elseif currentPanel == "Chronicle" then
		if chronicleTab == "Goals" then
			refreshGoals(stats)
		else
			refreshAchievements(stats)
		end
	end
end

local function closePanel()
	currentPanel = nil
	panel.Visible = false
end

local function openPanel(panelName)
	if not PANELS[panelName] then
		return
	end
	if currentPanel == panelName and panel.Visible then
		closePanel()
		return
	end
	currentPanel = panelName
	local info = PANELS[panelName]
	panelTitle.Text = info.Title
	panelSubtitle.Text = info.Subtitle
	panelAccent.BackgroundColor3 = info.Accent

	clearList()
	table.clear(upgradeCards)
	table.clear(swordCards)
	table.clear(goalCards)
	table.clear(achievementCards)

	local isChronicle = panelName == "Chronicle"
	tabBar.Visible = isChronicle
	list.Position = UDim2.fromOffset(14, isChronicle and 124 or 84)
	list.Size = UDim2.new(1, -28, 1, isChronicle and -138 or -98)
	list.CanvasPosition = Vector2.zero

	panel.Visible = true
	if panelName == "Rock" or panelName == "Peasant" then
		buildUpgradePanel(panelName)
		refreshPanel()
	elseif panelName == "Blacksmith" then
		buildBlacksmithPanel()
		refreshPanel()
	elseif isChronicle then
		selectTab(chronicleTab)
	end

	local baseScale = panelScale:GetAttribute("BaseScale") or 1
	panelScale.Scale = baseScale * 0.85
	TweenService:Create(panelScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale }):Play()
end

bookButton.MouseButton1Click:Connect(function()
	openPanel("Chronicle")
end)
closeButton.MouseButton1Click:Connect(closePanel)

-- Shrink the panel on small screens (phones)
local camera = workspace.CurrentCamera
local function fitToScreen()
	local viewport = camera.ViewportSize
	local scale = math.clamp(math.min(viewport.Y / 580, viewport.X / 620), 0.55, 1)
	panelScale:SetAttribute("BaseScale", scale)
	panelScale.Scale = scale
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToScreen)
fitToScreen()

------------------------------------------------------------------------
-- HUD REFRESH
------------------------------------------------------------------------
local lastGold = 0
local function refreshHud()
	local stats = getStats()
	goldLabel.Text = Format.Number(stats.Gold)

	if hasPlot() then
		rateLabel.Text = string.format("%s gold/sec   |   Castle bonus %s",
			Format.Rate(Economy.GoldPerSecond(stats)), Format.Multiplier(Economy.CastleMultiplier(stats.CastleStage)))
	else
		rateLabel.Text = "No castle - hunt monsters for gold!"
	end

	local nextStage = Config.CastleStages[stats.CastleStage + 1]
	if not hasPlot() then
		goalLabel.Visible = false
	elseif nextStage then
		goalLabel.Visible = true
		goalLabel.Text = string.format("Next build: %s  -  %s Gold", nextStage.Name, Format.Number(nextStage.Cost))
	else
		goalLabel.Visible = true
		goalLabel.Text = "Your castle is complete, my liege!"
	end

	-- level bar
	local needed = Economy.XPToNext(stats.Level)
	levelBadge.Text = "Lv " .. stats.Level
	setProgress(xpBar, stats.XP, needed)
	xpBar.Text.Text = string.format("%s / %s XP", Format.Number(stats.XP), Format.Number(needed))

	if stats.Gold > lastGold then
		goldScale.Scale = 1.07
		TweenService:Create(goldScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end
	lastGold = stats.Gold
end

local panelDirty = false
player.AttributeChanged:Connect(function(attribute)
	if Config.DefaultStats[attribute] ~= nil or attribute == "PlotIndex" then
		refreshHud()
		panelDirty = true
		if attribute ~= "Gold" and attribute ~= "GoldEarned" then
			checkAchievements()
		end
	end
end)

-- Refresh the open panel a few times per second (gold changes very often)
task.spawn(function()
	local lastAchievementCheck = 0
	while true do
		task.wait(0.25)
		if panelDirty and panel.Visible then
			panelDirty = false
			refreshPanel()
		end
		if os.clock() - lastAchievementCheck > 1 then
			lastAchievementCheck = os.clock()
			checkAchievements() -- gold achievements
		end
	end
end)

Remotes:WaitForChild("Notify").OnClientEvent:Connect(notify)
Remotes:WaitForChild("OpenPanel").OnClientEvent:Connect(openPanel)

refreshHud()
-- Record achievements that are already done without announcing them
task.delay(2, function()
	checkAchievements()
	achievementsReady = true
end)
