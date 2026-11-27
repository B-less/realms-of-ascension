local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local Security = require(script.Parent:WaitForChild("SecurityService"))
local Remotes = PDS.Remotes
local rng = Random.new()

local function pickRarity(data)
	local pity = data.Pity
	local result
	if pity.Legend >= Config.Shop.PityLegendary - 1 then
		result = "Legendary"
	elseif pity.Epic >= Config.Shop.PityEpic - 1 then
		-- guaranteed Epic or better; Legendary keeps its normal share of that pool
		local e, l = Config.Rarities.Epic.Weight, Config.Rarities.Legendary.Weight
		result = rng:NextNumber() * (e + l) < l and "Legendary" or "Epic"
	else
		local total = 0
		for _, name in ipairs(Config.RarityOrder) do
			total += Config.Rarities[name].Weight
		end
		local roll = rng:NextNumber() * total
		for _, name in ipairs(Config.RarityOrder) do
			roll -= Config.Rarities[name].Weight
			if roll <= 0 then
				result = name
				break
			end
		end
		result = result or "Common"
	end
	if result == "Legendary" then
		pity.Legend, pity.Epic = 0, 0
	elseif result == "Epic" then
		pity.Epic = 0
		pity.Legend += 1
	else
		pity.Epic += 1
		pity.Legend += 1
	end
	return result
end

local function skinOfRarity(rarity)
	local list = {}
	for _, sk in ipairs(Config.Skins) do
		if sk.Rarity == rarity then
			table.insert(list, sk)
		end
	end
	return list[rng:NextInteger(1, #list)]
end

local function doRoll(player, data, count)
	count = count == 10 and 10 or 1
	local usedFree = false
	if count == 1 and data.FreeRolls > 0 then
		data.FreeRolls -= 1
		usedFree = true
	else
		local cost = count == 10 and Config.Shop.Roll10Cost or Config.Shop.RollCost
		if not PDS.SpendGold(player, cost) then
			PDS.Notify(player, "Not enough gold.")
			return
		end
	end
	local results = {}
	for _ = 1, count do
		local rarity = pickRarity(data)
		local skin = skinOfRarity(rarity)
		local isNew = not data.Skins[skin.Id]
		local refund = 0
		if isNew then
			data.Skins[skin.Id] = true
		else
			refund = Config.Rarities[rarity].Refund
			PDS.AddGold(player, refund)
		end
		table.insert(results, { Id = skin.Id, Rarity = rarity, New = isNew, Refund = refund })
	end
	PDS.Push(player)
	Remotes.ShopResult:FireClient(player, "Roll", { Results = results, Pity = { Epic = data.Pity.Epic, Legend = data.Pity.Legend }, Free = usedFree })
end

local function clampNumber(v, lo, hi)
	if type(v) ~= "number" or v ~= v then
		return nil
	end
	return math.clamp(v, lo, hi)
end

local SETTING_RULES = {
	Master = { 0, 1 }, Effects = { 0, 1 }, Ambience = { 0, 1 }, Scale = { 0.8, 1.3 },
}
local SETTING_FLAGS = { Shake = true, Numbers = true, Minimap = true, Hint = true }

Remotes.ShopAction.OnServerEvent:Connect(function(player, action, a, b)
	if not Security.Allow(player, "ShopAction", 15, 3) then return end
	local data = PDS.Get(player)
	if not data or type(action) ~= "string" then
		return
	end

	if action == "Roll" then
		doRoll(player, data, a)

	elseif action == "EquipSkin" then
		if a == "" or (type(a) == "string" and data.Skins[a]) then
			data.Skin = a
			PDS.Push(player)
		end

	elseif action == "BuyItem" then
		local pack = type(a) == "number" and Config.ItemPacks[a]
		if pack and PDS.SpendGold(player, pack.Price) then
			PDS.GiveItem(player, "Potion", pack.Qty)
			PDS.Notify(player, ("Bought %d potion%s."):format(pack.Qty, pack.Qty > 1 and "s" or ""))
		elseif pack then
			PDS.Notify(player, "Not enough gold.")
		end

	elseif action == "BuyCosmetic" then
		local slot, id = a, b
		local def = type(slot) == "string" and type(id) == "string" and Config.CosmeticById[slot] and Config.CosmeticById[slot][id]
		if not def or data.OwnedCosmetics[id] then
			return
		end
		if PDS.SpendGold(player, def.Price) then
			data.OwnedCosmetics[id] = true
			PDS.Notify(player, "Bought " .. def.Name .. "!")
			PDS.Push(player)
		else
			PDS.Notify(player, "Not enough gold.")
		end

	elseif action == "SetAvatar" and type(a) == "table" then
		local av = data.Avatar
		if type(a.Custom) == "boolean" then av.Custom = a.Custom end
		if type(a.SkinIdx) == "number" and Config.SkinTones[math.floor(a.SkinIdx)] then av.SkinIdx = math.floor(a.SkinIdx) end
		if type(a.ShirtIdx) == "number" and (a.ShirtIdx == 0 or Config.OutfitColors[math.floor(a.ShirtIdx)]) then av.ShirtIdx = math.floor(a.ShirtIdx) end
		if type(a.PantsIdx) == "number" and (a.PantsIdx == 0 or Config.OutfitColors[math.floor(a.PantsIdx)]) then av.PantsIdx = math.floor(a.PantsIdx) end
		local sc = clampNumber(a.Scale, Config.AvatarScale.Min, Config.AvatarScale.Max)
		if sc then av.Scale = sc end
		for _, slot in ipairs({ "Hat", "Cape", "Aura" }) do
			local v = a[slot]
			if v == "" or (type(v) == "string" and Config.CosmeticById[slot][v] and data.OwnedCosmetics[v]) then
				av[slot] = v
			end
		end
		PDS.Push(player)
		PDS.Fire(player, "Avatar")

	elseif action == "SetSettings" and type(a) == "table" then
		local st = data.Settings
		for key, range in pairs(SETTING_RULES) do
			local v = clampNumber(a[key], range[1], range[2])
			if v then st[key] = v end
		end
		for key in pairs(SETTING_FLAGS) do
			if type(a[key]) == "boolean" then st[key] = a[key] end
		end
		PDS.Push(player)

	elseif action == "ClaimDaily" then
		local today = math.floor(os.time() / 86400)
		if data.Daily.Last == today then
			return
		end
		data.Daily.Streak = (data.Daily.Last == today - 1) and (data.Daily.Streak % 7) + 1 or 1
		data.Daily.Last = today
		local day = data.Daily.Streak
		local gold = math.floor(Config.DailyRewards[day] * (player:GetAttribute("GP_Daily") or 1))
		PDS.AddGold(player, gold)
		local text = ("Daily reward, day %d: +%d gold"):format(day, gold)
		if day == 7 then
			data.FreeRolls += 1
			text ..= " and a free skin roll!"
		end
		PDS.Notify(player, text)
		PDS.Push(player)
	end
end)
