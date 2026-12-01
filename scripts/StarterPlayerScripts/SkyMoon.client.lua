--[[
	SkyMoon  (LocalScript)
	Location: StarterPlayer > StarterPlayerScripts > SkyMoon

	Draws a big pixel-art moon in the sky. It is a grid of coloured squares
	on a BillboardGui that always stays the same distance from the camera,
	so it looks infinitely far away (like a real moon). No image uploads needed.

	Change its size, colours, position and pixel count in Config.Sky.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("TycoonShared"):WaitForChild("Config"))
local SKY = Config.Sky

local GRID = SKY.MoonPixels
local MOON_RADIUS = GRID * 0.34   -- in pixels
local GLOW_RADIUS = GRID * 0.48
local direction = SKY.MoonDirection.Unit

-- Craters: x, y offset from the centre and radius (in pixels, scaled to the grid)
local CRATERS = {
	{ -0.10, -0.08, 0.065 },
	{ 0.11, 0.06, 0.09 },
	{ -0.04, 0.15, 0.045 },
	{ 0.13, -0.15, 0.04 },
	{ -0.17, 0.05, 0.035 },
}

------------------------------------------------------------------------
-- Build the pixels once
------------------------------------------------------------------------
local anchor = Instance.new("Part")
anchor.Name = "PixelMoonAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.CastShadow = false
anchor.Transparency = 1
anchor.Size = Vector3.new(1, 1, 1)
anchor.Parent = workspace.CurrentCamera

local billboard = Instance.new("BillboardGui")
billboard.Name = "PixelMoon"
billboard.Size = UDim2.fromScale(SKY.MoonSize, SKY.MoonSize) -- scale = studs for BillboardGuis
billboard.LightInfluence = 0
billboard.Brightness = 1.4
billboard.AlwaysOnTop = false -- castles and trees can still cover it
billboard.MaxDistance = math.huge
billboard.Parent = anchor

local function band(value)
	-- 3 hard colour bands = pixel-art shading
	if value < 0.38 then
		return SKY.MoonLight
	elseif value < 0.68 then
		return SKY.MoonMid
	end
	return SKY.MoonDark
end

local pixelSize = 1 / GRID
local centre = (GRID - 1) / 2
for y = 0, GRID - 1 do
	for x = 0, GRID - 1 do
		local dx, dy = x - centre, y - centre
		local distance = math.sqrt(dx * dx + dy * dy)
		local color, transparency

		if distance <= MOON_RADIUS then
			-- light comes from the top-left
			local shade = math.clamp(((dx + dy) / (MOON_RADIUS * 2) + 0.5), 0, 1)
			local inCrater = false
			for _, crater in CRATERS do
				local cx, cy, r = crater[1] * GRID, crater[2] * GRID, crater[3] * GRID
				if (dx - cx) ^ 2 + (dy - cy) ^ 2 <= r * r then
					inCrater = true
					break
				end
			end
			if inCrater then
				shade += 0.32
			end
			if distance > MOON_RADIUS - 1 then
				shade += 0.2 -- darker rim
			end
			color = band(shade)
			transparency = 0
		elseif distance <= GLOW_RADIUS then
			-- dithered glow that fades out (checkerboard on the outer half)
			local t = (distance - MOON_RADIUS) / (GLOW_RADIUS - MOON_RADIUS)
			if t < 0.5 or (x + y) % 2 == 0 then
				color = SKY.MoonGlow
				transparency = 0.55 + t * 0.35
			end
		end

		if color then
			local pixel = Instance.new("Frame")
			pixel.BorderSizePixel = 0
			pixel.BackgroundColor3 = color
			pixel.BackgroundTransparency = transparency
			pixel.Position = UDim2.fromScale(x * pixelSize, y * pixelSize)
			pixel.Size = UDim2.fromScale(pixelSize + 0.002, pixelSize + 0.002) -- tiny overlap hides seams
			pixel.Parent = billboard
		end
	end
end

------------------------------------------------------------------------
-- Keep the moon at a fixed spot in the sky, relative to the camera
------------------------------------------------------------------------
RunService:BindToRenderStep("PixelMoon", Enum.RenderPriority.Camera.Value + 1, function()
	local camera = workspace.CurrentCamera
	if camera then
		if anchor.Parent ~= camera then
			anchor.Parent = camera
		end
		anchor.CFrame = CFrame.new(camera.CFrame.Position + direction * SKY.MoonDistance)
	end
end)
