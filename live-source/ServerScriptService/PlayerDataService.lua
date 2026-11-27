local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))

local store = DataStoreService:GetDataStore("PlayerData_v1")

local PlayerDataService = {}
local sessions = {}
local saveState = {}

local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "Remotes"
	remotesFolder.Parent = ReplicatedStorage
end

PlayerDataService.Remotes = {}
for _, name in ipairs({ "DataUpdate", "Notify", "OpenNPC", "NPCAction", "Attack", "AttackFx", "UseItem", "UseSkill", "SkillFx", "SpendSkill", "PetAction", "ShopAction", "ShopResult", "AdminAction", "AdminData" }) do
	local remote = remotesFolder:FindFirstChild(name)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = remotesFolder
	end
	PlayerDataService.Remotes[name] = remote
end
local Remotes = PlayerDataService.Remotes

local changedEvent = Instance.new("BindableEvent")
PlayerDataService.Changed = changedEvent.Event

local DEFAULT_SETTINGS = { Master = 1, Effects = 1, Ambience = 0, Shake = true, Numbers = true, Minimap = true, Hint = true, Scale = 1 }
local DEFAULT_MODS = { SkillCooldown = 1, DashCooldown = 1, AttackSpeed = 1, Damage = 1, Health = 1, MoveSpeed = 1, XP = 1, Gold = 1 }
local DEFAULT_AVATAR = { Custom = false, SkinIdx = 1, ShirtIdx = 0, PantsIdx = 0, Scale = 1, Hat = "", Cape = "", Aura = "" }

local function fillDefaults(target, defaults)
	for k, v in pairs(defaults) do
		if type(target[k]) ~= type(v) then
			target[k] = v
		end
	end
end

local function newData()
	return {
		Level = 1,
		XP = 0,
		Role = "None",
		Gold = 0,
		Inventory = { Potion = 2 },
		Weapons = { [Config.StartingWeapon] = true },
		Equipped = Config.StartingWeapon,
		Quests = {},
		OwnedGear = {},
		Gear = { Armor = "", Accessory = "" },
		SkillRanks = { Q = 0, F = 0, R = 0, V = 0 },
		OwnedPets = {},
		Pet = "",
		OwnedMounts = {},
		Mount = "",
		Skins = {},
		Skin = "",
		Pity = { Epic = 0, Legend = 0 },
		FreeRolls = 0,
		Settings = { Master = 1, Effects = 1, Ambience = 0, Shake = true, Numbers = true, Minimap = true, Hint = true, Scale = 1 },
		Avatar = { Custom = false, SkinIdx = 1, ShirtIdx = 0, PantsIdx = 0, Scale = 1, Hat = "", Cape = "", Aura = "" },
		OwnedCosmetics = {},
		Daily = { Last = 0, Streak = 0 },
		Kills = 0,
		Dungeons = {},
		GamepassClaims = {},
		RoleEvolution = { Warrior = 0, Archer = 0, Mage = 0 },
		Guild = { Id = "", Rank = "" },
		AvatarPresets = {},
		Resources = {},
		Reputation = {},
		ReputationClaims = {},
		Achievements = {},
		Title = "",
		Story = { Counters = {}, Completed = {}, Path = "" },
		Season = { Day = 0, Counters = {}, Claimed = {}, Month = 0, MonthXP = 0, MonthClaims = {} },
		Crafting = { Made = 0, Forged = 0 },
		WeaponMastery = {},
		WeaponAffinities = {},
		_Meta = { Revision = 0, UpdatedAt = 0 },
		Mods = { SkillCooldown = 1, DashCooldown = 1, AttackSpeed = 1, Damage = 1, Health = 1, MoveSpeed = 1, XP = 1, Gold = 1 },
	}
end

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
		Gear = copyTable(data.Gear),
		OwnedGear = copyTable(data.OwnedGear),
		SkillRanks = copyTable(data.SkillRanks),
		SkillPoints = PlayerDataService.SkillPoints(data),
		OwnedPets = copyTable(data.OwnedPets),
		Pet = data.Pet,
		OwnedMounts = copyTable(data.OwnedMounts),
		Mount = data.Mount,
		Mounted = data.Mounted == true,
		Skins = copyTable(data.Skins),
		Skin = data.Skin,
		Pity = copyTable(data.Pity),
		FreeRolls = data.FreeRolls,
		Settings = copyTable(data.Settings),
		Avatar = copyTable(data.Avatar),
		OwnedCosmetics = copyTable(data.OwnedCosmetics),
		Streak = data.Daily.Streak,
		NextDay = (data.Daily.Last == math.floor(os.time() / 86400) - 1) and (data.Daily.Streak % 7) + 1 or 1,
		DailyReady = data.Daily.Last ~= math.floor(os.time() / 86400),
		Kills = data.Kills,
		Dungeons = copyTable(data.Dungeons or {}),
		RoleEvolution = copyTable(data.RoleEvolution or {}),
		Guild = copyTable(data.Guild or { Id = "", Rank = "" }),
		AvatarPresets = copyTable(data.AvatarPresets or {}),
		Resources = copyTable(data.Resources or {}),
		Reputation = copyTable(data.Reputation or {}),
		ReputationClaims = copyTable(data.ReputationClaims or {}),
		Achievements = copyTable(data.Achievements or {}),
		Title = type(data.Title)=="string" and data.Title or "",
		Story = copyTable(data.Story or {}),
		Season = copyTable(data.Season or {}),
		Crafting = copyTable(data.Crafting or {}),
		WeaponMastery = copyTable(data.WeaponMastery or {}),
		WeaponAffinities = copyTable(data.WeaponAffinities or {}),
		Mods = copyTable(data.Mods),
	}
end

function PlayerDataService.Push(player)
	updateLeaderstats(player)
	local snapshot = PlayerDataService.Snapshot(player)
	changedEvent:Fire(player, "Push")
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

function PlayerDataService.AddXP(player, amount)
	local data = sessions[player]
	if not data or type(amount) ~= "number" or amount <= 0 then
		return
	end
	if (workspace:GetAttribute("XPUntil") or 0) > os.time() then
		amount = math.floor(amount * (workspace:GetAttribute("XPMult") or 1))
	end
	amount = math.max(1, math.floor(amount * (data.Mods and data.Mods.XP or 1) * (player:GetAttribute("GP_XP") or 1)))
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
			("Level up! Level %d (Tier %s). Skill points: %d (press K)"):format(data.Level, Config.TierForLevel(data.Level), PlayerDataService.SkillPoints(data))
		)
		changedEvent:Fire(player, "LevelUp")
	end
	PlayerDataService.Push(player)
end

function PlayerDataService.AddGold(player, amount)
	local data = sessions[player]
	if not data or type(amount) ~= "number" or amount <= 0 or amount ~= amount or amount == math.huge then
		return
	end
	local gold = data.Gold
	if type(gold) ~= "number" or gold < 0 or gold ~= gold or gold == math.huge then return end
	local grant = math.floor(amount)
	if grant < 1 then return end
	-- Gold is stored as an exact integer; never let rewards overflow safe numeric precision.
	data.Gold = math.min(9007199254740991, gold + grant)
	PlayerDataService.Push(player)
end

function PlayerDataService.SpendGold(player, amount)
	local data = sessions[player]
	if not data or type(amount) ~= "number" or amount < 0 or amount ~= amount or amount == math.huge
		or amount % 1 ~= 0 or data.Gold < amount then
		return false
	end
	data.Gold -= math.floor(amount)
	PlayerDataService.Push(player)
	return true
end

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
	local weapon = Config.Weapons[data.Equipped]
	if not weapon or not weapon.Roles[role] then
		data.Equipped = Config.StartingWeapon
	end
	PlayerDataService.Push(player)
	changedEvent:Fire(player, "Role")
end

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
	-- Only server-controlled actions invoke ReportEvent; expansion features
	-- listen for genuine combat/quest activity, never client-reported kills.
	changedEvent:Fire(player, "Activity", kind, target)
end

-- Returns (bonusHealth, bonusDamageFraction) from equipped gear.
function PlayerDataService.GearBonus(data)
	local health, damage = 0, 0
	for slot, items in pairs(Config.Gear) do
		local def = items[data.Gear[slot]]
		if def then
			health += def.Health
			damage += def.Damage
		end
	end
	local pet = Config.Pets[data.Pet]
	if pet then
		health += pet.Health
		damage += pet.Damage
	end
	return health, damage
end

function PlayerDataService.SkillPoints(data)
	return math.max(0, (data.Level - 1) - Config.SkillCost(data.SkillRanks))
end

-- kind: "Pet" or "Mount"; id "" puts it away
function PlayerDataService.SetCompanion(player, kind, id)
	local data = sessions[player]
	if not data then
		return
	end
	if kind == "Pet" then
		if id ~= "" and not data.OwnedPets[id] then
			return
		end
		data.Pet = id
	elseif kind == "Mount" then
		if id ~= "" and not data.OwnedMounts[id] then
			return
		end
		data.Mount = id
		if id == "" then
			data.Mounted = false
		end
	end
	PlayerDataService.Push(player)
	changedEvent:Fire(player, "Gear")
	changedEvent:Fire(player, "Companion")
end

function PlayerDataService.SetGear(player, slot, id)
	local data = sessions[player]
	if not data or not Config.Gear[slot] or not Config.Gear[slot][id] or not data.OwnedGear[id] then
		return
	end
	data.Gear[slot] = id
	PlayerDataService.Push(player)
	changedEvent:Fire(player, "Gear")
end

function PlayerDataService.GrantDrop(player, kind, id)
	local data = sessions[player]
	if not data then
		return
	end
	if kind == "Weapon" and Config.Weapons[id] then
		if data.Weapons[id] then
			return
		end
		data.Weapons[id] = true
	elseif kind == "Gear" and Config.FindGear(id) then
		if data.OwnedGear[id] then
			return
		end
		data.OwnedGear[id] = true
	elseif kind == "Pet" and Config.Pets[id] then
		if data.OwnedPets[id] then
			return
		end
		data.OwnedPets[id] = true
	elseif kind == "Mount" and Config.Mounts[id] then
		if data.OwnedMounts[id] then
			return
		end
		data.OwnedMounts[id] = true
	else
		return
	end
	local label = (kind == "Pet" and Config.Pets[id].Name) or (kind == "Mount" and Config.Mounts[id].Name) or id
	PlayerDataService.Notify(player, (kind == "Pet" and "New pet: " or kind == "Mount" and "New mount: " or "Rare drop: ") .. label .. "!")
	PlayerDataService.Push(player)
end

-- admin: wipe a player's progress back to a brand-new character
function PlayerDataService.ResetData(player)
	if not sessions[player] then
		return
	end
	sessions[player] = newData()
	PlayerDataService.Push(player)
	changedEvent:Fire(player, "Role")
	changedEvent:Fire(player, "Gear")
	changedEvent:Fire(player, "Avatar")
	changedEvent:Fire(player, "Companion")
end

-- lets other services announce a change ("Avatar", ...)
function PlayerDataService.Fire(player, reason)
	changedEvent:Fire(player, reason)
end

function PlayerDataService.Load(player)
	createLeaderstats(player)

	local key = "Player_" .. player.UserId
	local result

	if RunService:IsStudio() and workspace:GetAttribute("NoSave") then
		result = newData()
		player:SetAttribute("DataLoadFallback", true)
	else
		for attempt = 1, 3 do
			local ok, value = pcall(function()
				return store:GetAsync(key)
			end)
			if ok then
				result = value or {}
				break
			end
			warn("Load failed for " .. player.Name .. " (attempt " .. attempt .. "): " .. tostring(value))
			task.wait(2)
		end
	end

	if result == nil then
		if RunService:IsStudio() then
			result = newData()
			player:SetAttribute("DataLoadFallback", true)
			warn("DataStore unavailable in Studio for " .. player.Name .. "; using a temporary in-memory session.")
		else
			player:Kick("Could not load your data. Please rejoin.")
			return
		end
	else
		player:SetAttribute("DataLoadFallback", nil)
	end

	if not player.Parent then
		return
	end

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
	for slot in pairs(Config.Gear) do
		if type(result.Gear[slot]) ~= "string" or (result.Gear[slot] ~= "" and not result.OwnedGear[result.Gear[slot]]) then
			result.Gear[slot] = ""
		end
	end
	for _, k in ipairs({ "Q", "F", "R", "V" }) do
		if type(result.SkillRanks[k]) ~= "number" then
			result.SkillRanks[k] = 0
		end
	end
	if result.Pet ~= "" and not result.OwnedPets[result.Pet] then
		result.Pet = ""
	end
	if result.Mount ~= "" and not result.OwnedMounts[result.Mount] then
		result.Mount = ""
	end
	fillDefaults(result.Settings, DEFAULT_SETTINGS)
	fillDefaults(result.Mods, DEFAULT_MODS)
	fillDefaults(result.Avatar, DEFAULT_AVATAR)
	fillDefaults(result.Pity, { Epic = 0, Legend = 0 })
	fillDefaults(result.Daily, { Last = 0, Streak = 0 })
	fillDefaults(result.RoleEvolution, { Warrior = 0, Archer = 0, Mage = 0 })
	fillDefaults(result.Guild, { Id = "", Rank = "" })
	fillDefaults(result.Story, { Counters = {}, Completed = {}, Path = "" })
	fillDefaults(result.Season, { Day = 0, Counters = {}, Claimed = {}, Month = 0, MonthXP = 0, MonthClaims = {} })
	fillDefaults(result.Crafting, { Made = 0, Forged = 0 })
	fillDefaults(result._Meta, { Revision = 0, UpdatedAt = 0 })
	result._Meta.Revision = math.max(0, math.floor(tonumber(result._Meta.Revision) or 0))
	result._Meta.UpdatedAt = math.max(0, math.floor(tonumber(result._Meta.UpdatedAt) or 0))
	if result.Skin ~= "" and not result.Skins[result.Skin] then
		result.Skin = ""
	end
	if result.Role ~= "None" and not Config.Roles[result.Role] then
		result.Role = "None"
	end

	sessions[player] = result
	saveState[player] = { baseRevision = result._Meta.Revision, busy = false }
	player:SetAttribute("DataRevision", result._Meta.Revision)
	player:SetAttribute("DataSaveConflict", nil)
	PlayerDataService.Push(player)
	changedEvent:Fire(player, "Loaded")
end

function PlayerDataService.Save(player)
	local data = sessions[player]
	if not data then
		return false
	end
	if workspace:GetAttribute("NoSave") then
		return true -- test mode: playtests never overwrite the saved character
	end

	local state = saveState[player]
	if not state then
		state = { baseRevision = (data._Meta and data._Meta.Revision) or 0, busy = false }
		saveState[player] = state
	end
	if state.busy then
		local deadline = os.clock() + 8
		while state.busy and os.clock() < deadline do
			task.wait(0.1)
		end
		if state.busy then
			warn("Save timed out waiting for an existing save for " .. player.Name)
			return false
		end
	end

	state.busy = true
	local expectedRevision = state.baseRevision
	local snapshot = copyTable(data)
	snapshot.Mounted = false
	snapshot._Meta = snapshot._Meta or {}
	snapshot._Meta.Revision = expectedRevision + 1
	snapshot._Meta.UpdatedAt = os.time()
	snapshot._Meta.ServerJobId = game.JobId
	local key = "Player_" .. player.UserId
	local saved, conflict, lastErr = false, false, nil

	for attempt = 1, 3 do
		conflict = false
		local ok, value = pcall(function()
			return store:UpdateAsync(key, function(old)
				local oldRevision = 0
				if type(old) == "table" and type(old._Meta) == "table" then
					oldRevision = math.max(0, math.floor(tonumber(old._Meta.Revision) or 0))
				end
				if oldRevision ~= expectedRevision then
					conflict = true
					return nil
				end
				return snapshot
			end)
		end)
		if ok and not conflict then
			saved = true
			break
		end
		lastErr = value
		if conflict then
			break
		end
		warn(("Save failed for %s (attempt %d): %s"):format(player.Name, attempt, tostring(value)))
		task.wait(attempt)
	end

	if saved then
		state.baseRevision = expectedRevision + 1
		data._Meta = copyTable(snapshot._Meta)
		player:SetAttribute("DataRevision", state.baseRevision)
		player:SetAttribute("DataSaveConflict", nil)
	elseif conflict then
		player:SetAttribute("DataSaveConflict", true)
		warn(("Save conflict for %s: expected revision %d. Newer stored data was preserved."):format(player.Name, expectedRevision))
	else
		warn("Save failed for " .. player.Name .. " after retries: " .. tostring(lastErr))
	end

	state.busy = false
	return saved
end

function PlayerDataService.Release(player)
	sessions[player] = nil
	saveState[player] = nil
end

return PlayerDataService
