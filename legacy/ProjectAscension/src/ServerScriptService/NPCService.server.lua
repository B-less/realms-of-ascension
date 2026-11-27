--[[
	NPCService (Script) -> ServerScriptService
	Makes the four NPCs in Workspace.NPCs interactive (hold E / tap the prompt):
	  QuestGiver     -> accept and turn in quests
	  Trainer        -> choose / change your role (Warrior, Archer, Mage)
	  WeaponMerchant -> buy and equip weapons
	  ShopKeeper     -> buy potions
	The server builds each window as a list of rows; the client just draws them.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local Remotes = PDS.Remotes

local TALK_DISTANCE = 16

local NPC_INFO = {
	QuestGiver = { Kind = "Quest", Display = "Quest Giver", Greeting = "Brave adventurer! The village needs your help." },
	Trainer = { Kind = "Trainer", Display = "Trainer", Greeting = "Pick a path. Then hit the dummies to get started." },
	WeaponMerchant = { Kind = "Weapons", Display = "Weapon Merchant", Greeting = "Fine steel, string and staves. Take a look." },
	ShopKeeper = { Kind = "Shop", Display = "Shop Keeper", Greeting = "Supplies for the road. Potions are half off... never." },
}

local function listJoin(set)
	local names = {}
	for name in pairs(set) do
		if name ~= "None" then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return table.concat(names, "/")
end

-- ===== WINDOW BUILDERS =====
local function questRows(data)
	local rows = {}
	for _, quest in ipairs(Config.Quests) do
		local state = data.Quests[quest.Id]
		local reward = ("Reward: %d XP, %d gold"):format(quest.RewardXP, quest.RewardGold)
		local row = { Title = quest.Name }

		if state and state.state == "done" then
			row.Text = "Completed."
		elseif state and state.state == "active" then
			if state.progress >= quest.Count then
				row.Text = ("%s\nDone! %s"):format(quest.Description, reward)
				row.Button, row.Action, row.Arg = "Turn in", "TurnIn", quest.Id
			else
				row.Text = ("%s\nProgress: %d/%d"):format(quest.Description, state.progress, quest.Count)
			end
		else
			local requiredQuest = quest.Requires and Config.GetQuest(quest.Requires)
			if data.Level < (quest.MinLevel or 1) then
				row.Text = ("Requires level %d."):format(quest.MinLevel)
				row.Button, row.Enabled = "Locked", false
			elseif requiredQuest and not (data.Quests[quest.Requires] and data.Quests[quest.Requires].state == "done") then
				row.Text = ("Finish \"%s\" first."):format(requiredQuest.Name)
				row.Button, row.Enabled = "Locked", false
			else
				row.Text = ("%s\n%s"):format(quest.Description, reward)
				row.Button, row.Action, row.Arg = "Accept", "AcceptQuest", quest.Id
			end
		end
		table.insert(rows, row)
	end
	return rows
end

local function trainerRows(data)
	local rows = {}
	for _, roleName in ipairs(Config.RoleOrder) do
		local role = Config.Roles[roleName]
		local row = {
			Title = roleName,
			Text = ("%s\nHealth %d, damage x%.2f"):format(role.Description, role.MaxHealth, role.DamageMult),
		}
		if data.Role == roleName then
			row.Button, row.Enabled = "Current", false
		elseif data.Role == "None" then
			row.Button, row.Action, row.Arg = "Choose (free)", "ChooseRole", roleName
		else
			row.Button, row.Action, row.Arg = ("Switch (%dg)"):format(Config.RoleChangeCost), "ChooseRole", roleName
			row.Enabled = data.Gold >= Config.RoleChangeCost
		end
		table.insert(rows, row)
	end
	table.insert(rows, { Title = "Tip", Text = "Hit the Training Dummies for XP until level " .. Config.Dummy.MaxLevel .. ", then head into the forest." })
	return rows
end

local function weaponRows(data)
	local rows = {}
	for _, id in ipairs(Config.WeaponOrder) do
		if id ~= Config.StartingWeapon then
			local w = Config.Weapons[id]
			local info = ("Damage %d, range %d, level %d. For: %s"):format(w.Damage, w.Range, w.MinLevel, listJoin(w.Roles))
			local row = { Title = id, Text = info }
			local roleOk = w.Roles[data.Role] == true

			if data.Weapons[id] then
				if data.Equipped == id then
					row.Button, row.Enabled = "Equipped", false
				else
					row.Button, row.Action, row.Arg = "Equip", "Equip", id
					row.Enabled = roleOk
					if not roleOk then
						row.Text = info .. "\nYour role can't use this."
					end
				end
			else
				row.Button, row.Action, row.Arg = ("Buy (%dg)"):format(w.Price), "BuyWeapon", id
				if not roleOk then
					row.Enabled = false
					row.Text = info .. "\nNeeds the right role."
				elseif data.Level < w.MinLevel then
					row.Enabled = false
					row.Text = info .. "\nNeeds level " .. w.MinLevel .. "."
				else
					row.Enabled = data.Gold >= w.Price
				end
			end
			table.insert(rows, row)
		end
	end
	-- Always allow going back to the starter weapon.
	if data.Equipped ~= Config.StartingWeapon then
		table.insert(rows, { Title = Config.StartingWeapon, Text = "Your trusty starter weapon.", Button = "Equip", Action = "Equip", Arg = Config.StartingWeapon })
	end
	return rows
end

local function shopRows(data)
	local potion = Config.Items.Potion
	local have = data.Inventory.Potion or 0
	return {
		{ Title = "Potion", Text = ("%s\nYou have %d."):format(potion.Description, have),
			Button = ("Buy 1 (%dg)"):format(potion.Price), Action = "BuyItem", Arg = "Potion", Qty = 1, Enabled = data.Gold >= potion.Price },
		{ Title = "Potion x5", Text = "A bundle of five.",
			Button = ("Buy 5 (%dg)"):format(potion.Price * 5), Action = "BuyItem", Arg = "Potion", Qty = 5, Enabled = data.Gold >= potion.Price * 5 },
	}
end

local BUILDERS = { Quest = questRows, Trainer = trainerRows, Weapons = weaponRows, Shop = shopRows }

local function openWindow(player, npcName)
	local data = PDS.Get(player)
	local info = NPC_INFO[npcName]
	if not data or not info then
		return
	end
	Remotes.OpenNPC:FireClient(player, {
		Npc = npcName,
		Title = info.Display,
		Text = info.Greeting,
		Gold = data.Gold,
		Rows = BUILDERS[info.Kind](data),
	})
end

-- ===== HELPERS =====
local function npcModel(npcName)
	local folder = Workspace:FindFirstChild("NPCs")
	return folder and folder:FindFirstChild(npcName)
end

local function isNear(player, npcName)
	local model = npcModel(npcName)
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	return root ~= nil and hrp ~= nil and (root.Position - hrp.Position).Magnitude <= TALK_DISTANCE
end

-- ===== ACTIONS =====
local ACTIONS = {}

function ACTIONS.AcceptQuest(player, data, questId)
	local quest = Config.GetQuest(questId)
	if not quest or data.Quests[questId] then
		return
	end
	if data.Level < (quest.MinLevel or 1) then
		return
	end
	if quest.Requires and not (data.Quests[quest.Requires] and data.Quests[quest.Requires].state == "done") then
		return
	end
	data.Quests[questId] = { state = "active", progress = 0 }
	PDS.Notify(player, "Quest accepted: " .. quest.Name)
end

function ACTIONS.TurnIn(player, data, questId)
	local quest = Config.GetQuest(questId)
	local state = data.Quests[questId]
	if not quest or not state or state.state ~= "active" or state.progress < quest.Count then
		return
	end
	state.state = "done"
	state.progress = quest.Count
	PDS.Notify(player, ("Quest complete: %s (+%d XP, +%d gold)"):format(quest.Name, quest.RewardXP, quest.RewardGold))
	PDS.AddGold(player, quest.RewardGold)
	PDS.AddXP(player, quest.RewardXP)
end

function ACTIONS.ChooseRole(player, data, roleName)
	if not Config.Roles[roleName] or data.Role == roleName then
		return
	end
	if data.Role ~= "None" and not PDS.SpendGold(player, Config.RoleChangeCost) then
		PDS.Notify(player, "Not enough gold.")
		return
	end
	PDS.SetRole(player, roleName)
	PDS.Notify(player, "You are now a " .. roleName .. ".")
end

function ACTIONS.BuyWeapon(player, data, weaponId)
	local w = Config.Weapons[weaponId]
	if not w or data.Weapons[weaponId] then
		return
	end
	if not w.Roles[data.Role] then
		PDS.Notify(player, "Your role can't use that weapon.")
		return
	end
	if data.Level < w.MinLevel then
		PDS.Notify(player, "You need level " .. w.MinLevel .. ".")
		return
	end
	if not PDS.SpendGold(player, w.Price) then
		PDS.Notify(player, "Not enough gold.")
		return
	end
	data.Weapons[weaponId] = true
	data.Equipped = weaponId
	PDS.Notify(player, "Bought and equipped " .. weaponId .. ".")
end

function ACTIONS.Equip(player, data, weaponId)
	local w = Config.Weapons[weaponId]
	if not w or not data.Weapons[weaponId] or not w.Roles[data.Role] then
		return
	end
	data.Equipped = weaponId
	PDS.Notify(player, "Equipped " .. weaponId .. ".")
end

function ACTIONS.BuyItem(player, data, itemId, qty)
	local item = Config.Items[itemId]
	if not item or (qty ~= 1 and qty ~= 5) then
		return
	end
	if not PDS.SpendGold(player, item.Price * qty) then
		PDS.Notify(player, "Not enough gold.")
		return
	end
	PDS.GiveItem(player, itemId, qty)
	PDS.Notify(player, ("Bought %d %s."):format(qty, itemId))
end

-- Which actions each NPC kind may run (so a client can't buy weapons from the Quest Giver).
local ALLOWED = {
	Quest = { AcceptQuest = true, TurnIn = true },
	Trainer = { ChooseRole = true },
	Weapons = { BuyWeapon = true, Equip = true },
	Shop = { BuyItem = true },
}

Remotes.NPCAction.OnServerEvent:Connect(function(player, npcName, action, arg, qty)
	if type(npcName) ~= "string" or type(action) ~= "string" then
		return
	end
	local info = NPC_INFO[npcName]
	local data = PDS.Get(player)
	if not info or not data or not isNear(player, npcName) then
		return
	end

	if action ~= "Open" then
		if not ALLOWED[info.Kind][action] or type(arg) ~= "string" then
			return
		end
		ACTIONS[action](player, data, arg, qty)
		PDS.Push(player)
	end
	openWindow(player, npcName) -- refresh the window with the new state
end)

-- ===== SET UP NPCs =====
local function setupNpc(model)
	local info = NPC_INFO[model.Name]
	local root = model:FindFirstChild("HumanoidRootPart")
	if not info or not root or root:FindFirstChild("TalkPrompt") then
		return
	end

	root.Anchored = true -- NPCs stand still

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayName = info.Display
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		humanoid.NameDisplayDistance = 30
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = "Talk"
	prompt.ObjectText = info.Display
	prompt.MaxActivationDistance = 10
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		openWindow(player, model.Name)
	end)
end

task.spawn(function()
	local folder = Workspace:WaitForChild("NPCs", 15)
	if not folder then
		warn("NPCService: no NPCs folder in Workspace.")
		return
	end
	for _, model in ipairs(folder:GetChildren()) do
		setupNpc(model)
	end
	folder.ChildAdded:Connect(setupNpc)
end)
