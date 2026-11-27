--[[
	PlayerDataService (ModuleScript) -> ServerScriptService
	Owns every player's data on the SERVER: level/XP/tier, role, gold, inventory, weapons, quests.
	Other scripts call the functions below; clients can never change data themselves.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))

local store = DataStoreService:GetDataStore("PlayerData_v1") -- same store as before, old saves still load

local PlayerDataService = {}
local sessions = {} -- sessions[player] = data table

-- ===== REMOTES =====
local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = ReplicatedStorage
end

PlayerDataService.Remotes = {}
for _, name in ipairs({ "DataUpdate", "Notify", "OpenNPC", "NPCAction", "Attack", "AttackFx", "UseItem" }) do
	local remote = remotesFolder:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = remotesFolder
	end
	PlayerDataService.Remotes[name] = remote
end
local Remotes = PlayerDataService.Remotes

-- Fires (player, reason) when something important changes: "Loaded", "Role", "LevelUp".
local changedEvent = Instance.new("BindableEvent")
PlayerDataService.Changed = changedEvent.Event

-- ===== DEFAULTS =====
local function newData()
	return {
		Level = 1,
		XP = 0,
		Role = "None",
		Gold = 0,
		Inventory = { Potion = 2 },
		Weapons = { [Config.StartingWeapon] = true },
		Equipped = Config.StartingWeapon,
		Quests = {}, -- Quests[id] = { state = "active" | "done", progress = n }
	}
end

-- ===== LEADERSTATS =====
local function createLeaderstats(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"

	local function add(className, name)
		local v = Instance.new(className)
		v.Name = name
		v.Parent = stats
	end
	add("IntValue", "Level")
	add("IntValue", "XP")
	add("StringValue", "Tier")
	add("IntValue", "Gold")

	stats.Parent = player
end

local function updateLeaderstats(player)
	local data = sessions[player]
	local stats = player:FindFirstChild("leaderstats")
	if not data or not stats then
		return
	end
	stats.Level.Value = data.Level
	stats.XP.Value = data.XP
	stats.Tier.Value = Config.TierForLevel(data.Level)
	stats.Gold.Value = data.Gold
end

-- ===== CLIENT SYNC =====
local function copyTable(t)
	local out = {}
	for k, v in pairs(t) do
		out[k] = type(v) == "table" and copyTable(v) or v
	end
	return out
end

function PlayerDataService.Snapshot(player)
	local data = sessions[player]
	if not data then
		return nil
	end
	return {
		Level = data.Level,
		XP = data.XP,
		XPNeeded = Config.XPToNext(data.Level),
		MaxLevel = data.Level >= Config.MaxLevel,
		Tier = Config.TierForLevel(data.Level),
		Role = data.Role,
		Gold = data.Gold,
		Inventory = copyTable(data.Inventory),
		Weapons = copyTable(data.Weapons),
		Equipped = data.Equipped,
		Quests = copyTable(data.Quests),
	}
end

-- Updates the leaderboard and sends the latest data to that player's screen.
function PlayerDataService.Push(player)
	updateLeaderstats(player)
	local snapshot = PlayerDataService.Snapshot(player)
	if snapshot then
		Remotes.DataUpdate:FireClient(player, snapshot)
	end
end

function PlayerDataService.Notify(player, text)
	Remotes.Notify:FireClient(player, text)
end

function PlayerDataService.Get(player)
	return sessions[player]
end

-- ===== XP / GOLD =====
function PlayerDataService.AddXP(player, amount)
	local data = sessions[player]
	if not data or type(amount) ~= "number" or amount <= 0 then
		return
	end
	if data.Level >= Config.MaxLevel then
		return
	end

	data.XP += amount
	local leveled = false
	while data.Level < Config.MaxLevel and data.XP >= Config.XPToNext(data.Level) do
		data.XP -= Config.XPToNext(data.Level)
		data.Level += 1
		leveled = true
	end
	if data.Level >= Config.MaxLevel then
		data.XP = 0
	end

	if leveled then
		PlayerDataService.Notify(
			player,
			("Level up! You are now level %d (Tier %s)"):format(data.Level, Config.TierForLevel(data.Level))
		)
		changedEvent:Fire(player, "LevelUp")
	end
	PlayerDataService.Push(player)
end

function PlayerDataService.AddGold(player, amount)
	local data = sessions[player]
	if not data or type(amount) ~= "number" or amount <= 0 then
		return
	end
	data.Gold += math.floor(amount)
	PlayerDataService.Push(player)
end

-- Returns true if the player had enough gold and it was taken.
function PlayerDataService.SpendGold(player, amount)
	local data = sessions[player]
	if not data or type(amount) ~= "number" or amount < 0 or data.Gold < amount then
		return false
	end
	data.Gold -= math.floor(amount)
	PlayerDataService.Push(player)
	return true
end

-- ===== INVENTORY =====
function PlayerDataService.GiveItem(player, itemId, amount)
	local data = sessions[player]
	if not data or not Config.Items[itemId] then
		return
	end
	data.Inventory[itemId] = (data.Inventory[itemId] or 0) + (amount or 1)
	PlayerDataService.Push(player)
end

function PlayerDataService.TakeItem(player, itemId, amount)
	local data = sessions[player]
	amount = amount or 1
	if not data or (data.Inventory[itemId] or 0) < amount then
		return false
	end
	data.Inventory[itemId] -= amount
	if data.Inventory[itemId] <= 0 then
		data.Inventory[itemId] = nil
	end
	PlayerDataService.Push(player)
	return true
end

function PlayerDataService.SetRole(player, role)
	local data = sessions[player]
	if not data or not Config.Roles[role] then
		return
	end
	data.Role = role
	-- If the current weapon doesn't suit the new role, fall back to the starter weapon.
	local weapon = Config.Weapons[data.Equipped]
	if not weapon or not weapon.Roles[role] then
		data.Equipped = Config.StartingWeapon
	end
	PlayerDataService.Push(player)
	changedEvent:Fire(player, "Role")
end

-- ===== QUEST PROGRESS =====
-- Combat scripts call this: ReportEvent(player, "kill", "Goblin") or ReportEvent(player, "hit", "Dummy").
function PlayerDataService.ReportEvent(player, kind, target)
	local data = sessions[player]
	if not data then
		return
	end
	local changed = false
	for _, quest in ipairs(Config.Quests) do
		local state = data.Quests[quest.Id]
		if state and state.state == "active" and quest.Kind == kind and quest.Target == target and state.progress < quest.Count then
			state.progress += 1
			changed = true
			if state.progress >= quest.Count then
				PlayerDataService.Notify(player, "Quest ready: " .. quest.Name .. " - return to the Quest Giver!")
			end
		end
	end
	if changed then
		PlayerDataService.Push(player)
	end
end

-- ===== LOAD / SAVE =====
function PlayerDataService.Load(player)
	createLeaderstats(player)

	local key = "Player_" .. player.UserId
	local result

	for attempt = 1, 3 do
		local ok, value = pcall(function()
			return store:GetAsync(key)
		end)
		if ok then
			result = value or {} -- nil means a brand-new player
			break
		end
		warn("Load failed for " .. player.Name .. " (attempt " .. attempt .. "): " .. tostring(value))
		task.wait(2)
	end

	if result == nil then
		-- Kick instead of playing with blank data, otherwise a later save could wipe their real progress.
		player:Kick("Could not load your data. Please rejoin.")
		return
	end

	if not player.Parent then
		return -- they left while loading
	end

	-- Fill in anything missing (old saves only had Level, XP, Role, Gold).
	for field, defaultValue in pairs(newData()) do
		if result[field] == nil or type(result[field]) ~= type(defaultValue) then
			result[field] = defaultValue
		end
	end
	if not result.Weapons[Config.StartingWeapon] then
		result.Weapons[Config.StartingWeapon] = true
	end
	if not result.Weapons[result.Equipped] then
		result.Equipped = Config.StartingWeapon
	end
	if result.Role ~= "None" and not Config.Roles[result.Role] then
		result.Role = "None"
	end

	sessions[player] = result
	PlayerDataService.Push(player)
	changedEvent:Fire(player, "Loaded")
end

function PlayerDataService.Save(player)
	local data = sessions[player]
	if not data then
		return
	end
	local key = "Player_" .. player.UserId
	local ok, err = pcall(function()
		store:SetAsync(key, data)
	end)
	if not ok then
		warn("Save failed for " .. player.Name .. ": " .. tostring(err))
	end
end

function PlayerDataService.Release(player)
	sessions[player] = nil
end

return PlayerDataService
