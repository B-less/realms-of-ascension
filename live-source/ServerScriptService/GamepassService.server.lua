-- GamepassService: checks which passes each player owns, handles purchases, and applies the perks.
-- Perks are published as player attributes (GP_XP, GP_Gold, GP_Health, GP_Speed, GP_Daily) that the other
-- services read when they hand out rewards or compute stats. Pass IDs live in ReplicatedStorage.GamepassConfig.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local GP = require(ReplicatedStorage:WaitForChild("GamepassConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local Security = require(script.Parent:WaitForChild("SecurityService"))

local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local function makeRemote(name)
	local r = remotesFolder:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
	end
	return r
end
local DataRemote = makeRemote("GamepassData") -- server -> client: what you own, current boosts
local ActionRemote = makeRemote("GamepassAction") -- client -> server: "Refresh", "Prompt", "StudioToggle"

local owned = {} -- [player] = { [passKey] = true }  real ownership (Roblox is the source of truth)
local bought = {} -- [player] = { [passKey] = true } bought this session (ownership lookups can lag right after a purchase)
local testOwned = {} -- [player] = { [passKey] = true } Studio-only test toggles, never grants items
local lastPrompt, lastRefresh = {}, {}

local function isOwned(player, key)
	return (owned[player] and owned[player][key]) or (testOwned[player] and testOwned[player][key]) or false
end

-- true / false, or nil when Roblox could not be reached (the caller keeps the old answer)
local function checkOwnership(player, pass)
	if pass.Id <= 0 then
		return false
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
		end)
		if ok then
			return result == true
		end
		warn(("Gamepass check failed for %s / %s (attempt %d): %s"):format(player.Name, pass.Key, attempt, tostring(result)))
		task.wait(1.5 * attempt)
		if not player.Parent then
			return nil
		end
	end
	return nil
end

local function computeBoosts(player)
	local b = { XP = 1, Gold = 1, Health = 1, Speed = 1, Daily = 1 }
	local tag
	for _, pass in ipairs(GP.Passes) do
		if isOwned(player, pass.Key) then
			for key, value in pairs(pass.Perks or {}) do
				if b[key] then
					b[key] += value
				end
			end
			tag = tag or pass.ChatTag
		end
	end
	for key, cap in pairs(GP.MaxMultiplier) do
		if b[key] then
			b[key] = math.min(b[key], cap)
		end
	end
	return b, tag
end

local function applyPerks(player)
	local b, tag = computeBoosts(player)
	local statsChanged = player:GetAttribute("GP_Health") ~= b.Health or player:GetAttribute("GP_Speed") ~= b.Speed
	player:SetAttribute("GP_XP", b.XP)
	player:SetAttribute("GP_Gold", b.Gold)
	player:SetAttribute("GP_Health", b.Health)
	player:SetAttribute("GP_Speed", b.Speed)
	player:SetAttribute("GP_Daily", b.Daily)
	player:SetAttribute("GP_Tag", tag and tag.Text or nil)
	player:SetAttribute("GP_TagColor", tag and tag.Color or nil)
	if statsChanged then
		PDS.Fire(player, "Gear") -- CombatService recalculates max health and walk speed on this
	end
	return b
end

local function sendData(player)
	local b = computeBoosts(player)
	local map = {}
	for _, pass in ipairs(GP.Passes) do
		if owned[player] and owned[player][pass.Key] then
			map[pass.Key] = "owned"
		elseif testOwned[player] and testOwned[player][pass.Key] then
			map[pass.Key] = "test"
		end
	end
	DataRemote:FireClient(player, { Owned = map, Boosts = b, Studio = RunService:IsStudio() and GP.StudioTestButtons })
end

-- Weapons are re-checked every time; gold and items are delivered once and remembered in the save.
local function claimGrants(player)
	local data = PDS.Get(player)
	if not data or not owned[player] then
		return
	end
	data.GamepassClaims = data.GamepassClaims or {}
	for _, pass in ipairs(GP.Passes) do
		local grants = pass.Grants
		if grants and owned[player][pass.Key] then
			for _, weapon in ipairs(grants.Weapons or {}) do
				if Config.Weapons[weapon] and not data.Weapons[weapon] then
					PDS.GrantDrop(player, "Weapon", weapon)
				end
			end
			if not data.GamepassClaims[pass.Key] then
				data.GamepassClaims[pass.Key] = true -- mark first so a double call can never pay twice
				if grants.Gold then
					PDS.AddGold(player, grants.Gold)
				end
				for item, qty in pairs(grants.Items or {}) do
					PDS.GiveItem(player, item, qty)
				end
				PDS.Notify(player, pass.Name .. " bonus delivered!")
			end
		end
	end
end

local function refreshOwnership(player)
	owned[player] = owned[player] or {}
	for _, pass in ipairs(GP.Passes) do
		if not player.Parent then
			return
		end
		local result = checkOwnership(player, pass)
		if result ~= nil then
			local keep = result or (bought[player] and bought[player][pass.Key])
			owned[player][pass.Key] = keep and true or nil
		end
	end
	applyPerks(player)
	claimGrants(player)
	sendData(player)
end

local function onPlayerAdded(player)
	owned[player] = {}
	lastRefresh[player] = os.clock() -- the join check counts as a refresh
	task.spawn(refreshOwnership, player)
end

local function onPlayerRemoving(player)
	owned[player], bought[player], testOwned[player] = nil, nil, nil
	lastPrompt[player], lastRefresh[player] = nil, nil
end

-- Save data finished loading: deliver any grants that were waiting for it.
PDS.Changed:Connect(function(player, reason)
	if reason == "Loaded" then
		claimGrants(player)
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	local pass = GP.ById[passId]
	if not pass or not player.Parent then
		return
	end
	if not wasPurchased then
		sendData(player)
		return
	end
	bought[player] = bought[player] or {}
	bought[player][pass.Key] = true
	owned[player] = owned[player] or {}
	owned[player][pass.Key] = true
	applyPerks(player)
	claimGrants(player)
	sendData(player)
	PDS.Notify(player, ("Thank you! %s unlocked."):format(pass.Name))
end)

ActionRemote.OnServerEvent:Connect(function(player, action, key)
	if not Security.Allow(player, "GamepassAction", 8, 5) then return end
	if type(action) ~= "string" then
		return
	end
	local now = os.clock()

	if action == "Refresh" then
		-- picks up passes bought on the website; throttled because it calls Roblox once per pass
		if (lastRefresh[player] or -100) + 10 > now then
			sendData(player)
			return
		end
		lastRefresh[player] = now
		task.spawn(refreshOwnership, player)

	elseif action == "Prompt" then
		local pass = type(key) == "string" and GP.ByKey[key]
		if not pass or (lastPrompt[player] or -100) + 1.5 > now then
			return
		end
		lastPrompt[player] = now
		if pass.Id <= 0 then
			PDS.Notify(player, pass.Name .. " isn't available yet.")
		elseif owned[player] and owned[player][pass.Key] then
			PDS.Notify(player, "You already own " .. pass.Name .. ".")
		else
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		end

	elseif action == "StudioToggle" then
		if not (RunService:IsStudio() and GP.StudioTestButtons) then
			return
		end
		local pass = type(key) == "string" and GP.ByKey[key]
		if not pass then
			return
		end
		testOwned[player] = testOwned[player] or {}
		testOwned[player][pass.Key] = (not testOwned[player][pass.Key]) and true or nil
		applyPerks(player)
		sendData(player)
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end
