--[[
	TycoonUI  (LocalScript)
	Location: StarterPlayer > StarterPlayerScripts > TycoonUI

	Builds the whole interface from code:
	  - Gold counter, income per second, castle bonus and "next build" goal
	  - Rock / Peasant / Castle buttons on the left
	  - Upgrade panels with Buy buttons
	  - Toast notifications
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("TycoonShared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = ReplicatedStorage:WaitForChild("TycoonRemotes")
local RequestUpgrade = Remotes:WaitForChild("RequestUpgrade")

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
	White = Color3.new(1, 1, 1),
}

local PANELS = {
	Rock = { Title = "The Mysterious Rock", Subtitle = "Tip: press E next to your rock to open this.", Accent = COLORS.Rock },
	Peasant = { Title = "Your Loyal Peasant", Subtitle = "Tip: press F next to your peasant to open this.", Accent = COLORS.Peasant },
	Castle = { Title = "Castle Plans", Subtitle = "Step on the golden build pad in your courtyard to build.", Accent = COLORS.Castle },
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
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.fromOffset(14, 14),
	BackgroundColor3 = COLORS.Gold,
	Parent = goldFrame,
}, { create("UICorner", { CornerRadius = UDim.new(1, 0) }), stroke(Color3.fromRGB(170, 120, 20), 3) })
create("TextLabel", {
	BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "G", Font = FONT_TITLE,
	TextScaled = true, TextColor3 = Color3.fromRGB(150, 100, 10), Parent = coin,
})

local goldLabel = create("TextLabel", {
	Name = "Amount",
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(70, 4),
	Size = UDim2.new(1, -80, 0, 40),
	Font = FONT_TITLE,
	TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = COLORS.Gold,
	Text = "0",
	Parent = goldFrame,
})
local rateLabel = create("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(70, 44),
	Size = UDim2.new(1, -80, 0, 20),
	Font = FONT_BOLD,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = COLORS.Parchment,
	Text = "",
	Parent = goldFrame,
})

-- "Next build" goal under the gold bar
local goalLabel = create("TextLabel", {
	Name = "Goal",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 86),
	Size = UDim2.fromOffset(320, 26),
	BackgroundColor3 = COLORS.Wood,
	BackgroundTransparency = 0.15,
	Font = FONT_BOLD,
	TextSize = 16,
	TextColor3 = COLORS.Parchment,
	Text = "",
	Parent = gui,
}, { corner(8) })

------------------------------------------------------------------------
-- SIDE MENU
------------------------------------------------------------------------
local menu = create("Frame", {
	Name = "Menu",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(140, 3 * 48 + 2 * 10),
	BackgroundTransparency = 1,
	Parent = gui,
}, { create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })

local function menuButton(text, color, order)
	return create("TextButton", {
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = color,
		Text = text,
		Font = FONT_TITLE,
		TextSize = 26,
		TextColor3 = COLORS.White,
		TextStrokeTransparency = 0.5,
		LayoutOrder = order,
		Parent = menu,
	}, { corner(10), stroke(COLORS.WoodDark, 3) })
end

local rockButton = menuButton("Rock", COLORS.Rock, 1)
local peasantButton = menuButton("Peasant", COLORS.Peasant, 2)
local castleButton = menuButton("Castle", COLORS.Castle, 3)

------------------------------------------------------------------------
-- PANEL
------------------------------------------------------------------------
local panel = create("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.53),
	Size = UDim2.fromOffset(480, 440),
	BackgroundColor3 = COLORS.Parchment,
	Visible = false,
	Parent = gui,
}, { corner(12), stroke(COLORS.Wood, 5) })
local panelScale = create("UIScale", { Parent = panel })

local panelAccent = create("Frame", {
	Size = UDim2.new(1, 0, 0, 8),
	BackgroundColor3 = COLORS.Rock,
	BorderSizePixel = 0,
	Parent = panel,
}, { corner(12) })

local panelTitle = create("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(20, 12),
	Size = UDim2.new(1, -80, 0, 40),
	Font = FONT_TITLE,
	TextSize = 34,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = COLORS.Ink,
	Text = "",
	Parent = panel,
})
local panelSubtitle = create("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(20, 52),
	Size = UDim2.new(1, -40, 0, 20),
	Font = FONT_BODY,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = COLORS.Ink,
	TextTransparency = 0.3,
	Text = "",
	Parent = panel,
})
local closeButton = create("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 14),
	Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = COLORS.Red,
	Text = "X",
	Font = FONT_BOLD,
	TextSize = 22,
	TextColor3 = COLORS.White,
	Parent = panel,
}, { corner(8), stroke(COLORS.WoodDark, 2) })

local list = create("ScrollingFrame", {
	Position = UDim2.fromOffset(14, 84),
	Size = UDim2.new(1, -28, 1, -98),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	ScrollBarImageColor3 = COLORS.Wood,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Parent = panel,
}, {
	create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	create("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingRight = UDim.new(0, 8) }),
})

------------------------------------------------------------------------
-- NOTIFICATIONS
------------------------------------------------------------------------
local toastHolder = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -110),
	Size = UDim2.fromOffset(480, 220),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}),
})

local toastCount = 0
local function notify(text, kind)
	if not text or text == "" then
		return
	end
	toastCount += 1
	local color = COLORS.Wood
	if kind == "success" then
		color = COLORS.Green
	elseif kind == "error" then
		color = COLORS.Red
	end

	local toastStroke = stroke(COLORS.WoodDark, 2)
	local toast = create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.08,
		Font = FONT_BOLD,
		TextSize = 18,
		TextWrapped = true,
		TextColor3 = COLORS.White,
		TextStrokeTransparency = 0.6,
		Text = text,
		LayoutOrder = toastCount,
		Parent = toastHolder,
	}, { corner(8), toastStroke, create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })

	-- keep at most 4 toasts on screen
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

	task.delay(3.5, function()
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
-- UPGRADE CARDS
------------------------------------------------------------------------
local currentPanel = nil
local cards = {}
local buying = false

local function makeCard(order, accent)
	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 108),
		BackgroundColor3 = COLORS.ParchmentDark,
		LayoutOrder = order,
		Parent = list,
	}, { corner(10), stroke(COLORS.Wood, 2) })

	create("Frame", {
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.new(0, 6, 1, -20),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		Parent = card,
	}, { corner(3) })

	local function line(y, height, font, size, color, transparency)
		return create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(22, y),
			Size = UDim2.new(1, -170, 0, height),
			Font = font,
			TextSize = size,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = color,
			TextTransparency = transparency or 0,
			Text = "",
			Parent = card,
		})
	end

	local buy = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(132, 66),
		BackgroundColor3 = COLORS.Green,
		Font = FONT_BOLD,
		TextSize = 19,
		TextWrapped = true,
		TextColor3 = COLORS.White,
		TextStrokeTransparency = 0.6,
		Text = "",
		Parent = card,
	}, { corner(10), stroke(COLORS.WoodDark, 2) })

	return {
		Frame = card,
		Title = line(6, 28, FONT_TITLE, 24, COLORS.Ink),
		Description = line(34, 20, FONT_BODY, 14, COLORS.Ink, 0.25),
		Now = line(58, 20, FONT_BOLD, 16, COLORS.Ink),
		Next = line(80, 20, FONT_BOLD, 16, COLORS.Green),
		Buy = buy,
	}
end

local function refreshCards()
	if not currentPanel then
		return
	end
	local stats = getStats()

	if currentPanel == "Castle" then
		for index, def in Config.CastleStages do
			local card = cards[index]
			if card then
				card.Title.Text = string.format("%d. %s", index, def.Name)
				card.Description.Text = def.Description
				card.Now.Text = "Cost: " .. Format.Number(def.Cost) .. " Gold"
				card.Next.Text = string.format("Bonus: +%d%% to all gold", math.floor(def.Bonus * 100 + 0.5))
				if stats.CastleStage >= index then
					card.Buy.Text = "BUILT"
					card.Buy.BackgroundColor3 = COLORS.Green
				elseif stats.CastleStage + 1 == index then
					card.Buy.Text = "NEXT\nuse build pad"
					card.Buy.BackgroundColor3 = (stats.Gold >= def.Cost) and COLORS.Gold or COLORS.Wood
				else
					card.Buy.Text = "Locked"
					card.Buy.BackgroundColor3 = COLORS.Gray
				end
			end
		end
		return
	end

	for _, upgradeId in Config.UpgradeOrder[currentPanel] do
		local card = cards[upgradeId]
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

local function buildCards(panelName)
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	table.clear(cards)
	local accent = PANELS[panelName].Accent

	if panelName == "Castle" then
		for index in Config.CastleStages do
			local card = makeCard(index, accent)
			card.Buy.AutoButtonColor = false
			card.Buy.Active = false
			cards[index] = card
		end
		return
	end

	for order, upgradeId in Config.UpgradeOrder[panelName] do
		local card = makeCard(order, accent)
		cards[upgradeId] = card
		card.Buy.MouseButton1Click:Connect(function()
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
			refreshCards()
		end)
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
	buildCards(panelName)
	refreshCards()

	panel.Visible = true
	local baseScale = panelScale:GetAttribute("BaseScale") or 1
	panelScale.Scale = baseScale * 0.85
	TweenService:Create(panelScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = baseScale }):Play()
end

rockButton.MouseButton1Click:Connect(function()
	openPanel("Rock")
end)
peasantButton.MouseButton1Click:Connect(function()
	openPanel("Peasant")
end)
castleButton.MouseButton1Click:Connect(function()
	openPanel("Castle")
end)
closeButton.MouseButton1Click:Connect(closePanel)

-- Shrink the panel on small screens (phones)
local camera = workspace.CurrentCamera
local function fitToScreen()
	local viewport = camera.ViewportSize
	local scale = math.clamp(math.min(viewport.Y / 560, viewport.X / 600), 0.55, 1)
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

	local hasPlot = player:GetAttribute("PlotIndex") ~= nil
	if hasPlot then
		rateLabel.Text = string.format("%s gold/sec   |   Castle bonus %s",
			Format.Rate(Economy.GoldPerSecond(stats)), Format.Multiplier(Economy.CastleMultiplier(stats.CastleStage)))
	else
		rateLabel.Text = "No castle - hunt monsters for gold!"
	end

	local nextStage = Config.CastleStages[stats.CastleStage + 1]
	if not hasPlot then
		goalLabel.Visible = false
	elseif nextStage then
		goalLabel.Visible = true
		goalLabel.Text = string.format("Next build: %s  -  %s Gold", nextStage.Name, Format.Number(nextStage.Cost))
	else
		goalLabel.Visible = true
		goalLabel.Text = "Your castle is complete, my liege!"
	end

	if stats.Gold > lastGold then
		goldScale.Scale = 1.07
		TweenService:Create(goldScale, TweenInfo.new(0.15), { Scale = 1 }):Play()
	end
	lastGold = stats.Gold
end

player.AttributeChanged:Connect(function(attribute)
	if Config.DefaultStats[attribute] ~= nil or attribute == "PlotIndex" then
		refreshHud()
		if panel.Visible then
			refreshCards()
		end
	end
end)

Remotes:WaitForChild("Notify").OnClientEvent:Connect(notify)
Remotes:WaitForChild("OpenPanel").OnClientEvent:Connect(openPanel)

refreshHud()
