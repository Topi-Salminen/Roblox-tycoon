--[[
	Remotes  (ModuleScript)
	Location: ServerScriptService > TycoonServer > Remotes

	Creates every RemoteEvent / RemoteFunction the game uses inside
	ReplicatedStorage > TycoonRemotes. You don't need to create them by hand.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = ReplicatedStorage:FindFirstChild("TycoonRemotes")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "TycoonRemotes"
	folder.Parent = ReplicatedStorage
end

local Remotes = {}

local function make(className, name)
	local remote = folder:FindFirstChild(name)
	if not remote then
		remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
	end
	Remotes[name] = remote
end

make("RemoteFunction", "RequestUpgrade") -- client -> server: buy a rock/peasant upgrade
make("RemoteEvent", "Notify")            -- server -> client: toast message
make("RemoteEvent", "MineHit")           -- server -> all: a peasant hit a rock (for animation)
make("RemoteEvent", "FloatText")         -- server -> client: floating number in the world
make("RemoteEvent", "OpenPanel")         -- server -> client: open the Rock / Peasant panel

return Remotes
