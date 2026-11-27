local Players = game:GetService("Players")

local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local AUTOSAVE_SECONDS = 60
local SHUTDOWN_SAVE_TIMEOUT = 20

local function safeSave(player)
	local ok, result = pcall(PlayerDataService.Save, player)
	if not ok then
		warn(("Player save crashed for %s: %s"):format(player.Name, tostring(result)))
		return false
	end
	return result == true
end

local function onPlayerAdded(player)
	PlayerDataService.Load(player)
end

local function onPlayerRemoving(player)
	safeSave(player)
	PlayerDataService.Release(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	local players = Players:GetPlayers()
	local pending = #players
	if pending == 0 then return end
	for _, player in ipairs(players) do
		task.spawn(function()
			safeSave(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + SHUTDOWN_SAVE_TIMEOUT
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
	if pending > 0 then
		warn(("Shutdown save timeout: %d player save(s) still pending"):format(pending))
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(safeSave, player)
		end
	end
end)
