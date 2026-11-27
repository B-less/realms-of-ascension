--[[
	PlayerData (Script) -> ServerScriptService   (replaces the old PlayerData script)
	Project Ascension. Keeps the save/load lifecycle; all the real logic is in PlayerDataService.

	  * Loads data when a player joins (DataStoreService)
	  * Saves when they leave, every 60 seconds, and when the server shuts down
]]

local Players = game:GetService("Players")

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local AUTOSAVE_SECONDS = 60

local function onPlayerAdded(player)
	PlayerDataService.Load(player)
end

local function onPlayerRemoving(player)
	PlayerDataService.Save(player)
	PlayerDataService.Release(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Covers players who joined before this script finished starting.
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

-- Save everyone if the server shuts down.
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		PlayerDataService.Save(player)
	end
end)

-- Autosave loop.
task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for _, player in ipairs(Players:GetPlayers()) do
			PlayerDataService.Save(player)
		end
	end
end)
