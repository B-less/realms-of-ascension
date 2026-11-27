-- GamepassUI: the "Passes" store window (button at the top of the screen, or press G), plus the chat tag for VIPs.
-- It builds its own ScreenGui, so it does not depend on ClientMain.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")

local GP = require(ReplicatedStorage:WaitForChild("GamepassConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local DataRemote = Remotes:WaitForChild("GamepassData")
local ActionRemote = Remotes:WaitForChild("GamepassAction")

local player = Players.LocalPlayer

local PANEL = Color3.fromRGB(22, 24, 32)
local CARD = Color3.fromRGB(32, 35, 46)
local TEXT = Color3.fromRGB(235, 237, 245)
local MUTED = Color3.fromRGB(150, 156, 175)
local GOLD = Color3.fromRGB(255, 214, 90)
local GREEN = Color3.fromRGB(70, 170, 110)
local GREY = Color3.fromRGB(70, 74, 90)
local BLUE = Color3.fromRGB(88, 140, 255)

local owned, boosts, studio = {}, {}, false
local prices, forSale = {}, {}
local cards = {}

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function newLabel(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = props.Font or Enum.Font.Gotham
	l.TextSize = props.TextSize or 14
	l.TextColor3 = props.Color or TEXT
	l.TextXAlignment = props.AlignX or Enum.TextXAlignment.Left
	l.TextYAlignment = props.AlignY or Enum.TextYAlignment.Center
	l.TextWrapped = props.Wrap or false
	l.Text = props.Text or ""
	l.Position = props.Position or UDim2.new()
	l.Size = props.Size or UDim2.new(1, 0, 0, 18)
	l.Parent = parent
	return l
end

local function newButton(parent, props)
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBold
	b.TextSize = props.TextSize or 14
	b.TextColor3 = props.Color or TEXT
	b.BackgroundColor3 = props.Background or BLUE
	b.BorderSizePixel = 0
	b.Text = props.Text or ""
	b.AnchorPoint = props.AnchorPoint or Vector2.new()
	b.Position = props.Position or UDim2.new()
	b.Size = props.Size or UDim2.new(0, 100, 0, 30)
	b.Parent = parent
	corner(b, 8)
	return b
end

-- ===== window =====
local gui = Instance.new("ScreenGui")
gui.Name = "GamepassUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local openButton = newButton(gui, {
	Text = "Passes [G]", Background = PANEL, Color = GOLD, TextSize = 13,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0, 120, 0, 28),
})
openButton.BackgroundTransparency = 0.1

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.92, 0.86)
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
corner(panel, 12)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(700, 500)
limit.Parent = panel

newLabel(panel, { Text = "Game Passes", Font = Enum.Font.GothamBold, TextSize = 22, Position = UDim2.new(0, 16, 0, 10), Size = UDim2.new(1, -70, 0, 28) })
local boostLabel = newLabel(panel, { Text = "", TextSize = 13, Color = GOLD, Position = UDim2.new(0, 16, 0, 40), Size = UDim2.new(1, -32, 0, 34), Wrap = true, AlignY = Enum.TextYAlignment.Top })
local closeButton = newButton(panel, {
	Text = "X", Background = GREY, TextSize = 14,
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.new(0, 34, 0, 28),
})

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.new(0, 12, 0, 78)
list.Size = UDim2.new(1, -24, 1, -90)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

-- ===== one card per pass =====
for index, pass in ipairs(GP.Passes) do
	local card = Instance.new("Frame")
	card.LayoutOrder = index
	card.Size = UDim2.new(1, -6, 0, 108)
	card.BackgroundColor3 = CARD
	card.BorderSizePixel = 0
	card.Parent = list
	corner(card, 10)

	local icon = Instance.new("Frame")
	icon.Position = UDim2.new(0, 12, 0, 18)
	icon.Size = UDim2.new(0, 72, 0, 72)
	icon.BackgroundColor3 = pass.Color
	icon.BorderSizePixel = 0
	icon.Parent = card
	corner(icon, 12)
	newLabel(icon, { Text = pass.Icon or "?", Font = Enum.Font.GothamBold, TextSize = 26, AlignX = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Color = Color3.fromRGB(20, 20, 28) })
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Visible = false
	image.Parent = icon
	corner(image, 12)

	newLabel(card, { Text = pass.Name, Font = Enum.Font.GothamBold, TextSize = 17, Position = UDim2.new(0, 96, 0, 8), Size = UDim2.new(1, -240, 0, 22) })
	newLabel(card, { Text = pass.Description or "", TextSize = 12, Color = MUTED, Wrap = true, AlignY = Enum.TextYAlignment.Top, Position = UDim2.new(0, 96, 0, 30), Size = UDim2.new(1, -240, 0, 30) })
	newLabel(card, { Text = table.concat(GP.DescribePerks(pass), "  |  "), TextSize = 12, Color = pass.Color, Wrap = true, AlignY = Enum.TextYAlignment.Top, Position = UDim2.new(0, 96, 0, 62), Size = UDim2.new(1, -240, 0, 40) })

	local buy = newButton(card, { Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 16), Size = UDim2.new(0, 120, 0, 42) })
	buy.Activated:Connect(function()
		if not owned[pass.Key] or owned[pass.Key] == "test" then
			ActionRemote:FireServer("Prompt", pass.Key)
		end
	end)

	local test = newButton(card, { Text = "", TextSize = 11, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 66), Size = UDim2.new(0, 120, 0, 26) })
	test.Visible = false
	test.Activated:Connect(function()
		ActionRemote:FireServer("StudioToggle", pass.Key)
	end)

	cards[pass.Key] = { buy = buy, test = test, image = image }
end

-- ===== refresh =====
local BOOST_LABELS = { { "XP", "XP" }, { "Gold", "Gold" }, { "Health", "Health" }, { "Speed", "Speed" }, { "Daily", "Daily reward" } }

local function refreshCards()
	for _, pass in ipairs(GP.Passes) do
		local c = cards[pass.Key]
		local state = owned[pass.Key]
		local price = prices[pass.Key] or pass.FallbackPrice
		if state == "owned" then
			c.buy.Text, c.buy.BackgroundColor3, c.buy.AutoButtonColor = "OWNED", GREEN, false
		elseif pass.Id <= 0 then
			c.buy.Text, c.buy.BackgroundColor3, c.buy.AutoButtonColor = "Coming soon", GREY, false
		elseif forSale[pass.Key] == false then
			c.buy.Text, c.buy.BackgroundColor3, c.buy.AutoButtonColor = "Not for sale", GREY, false
		else
			c.buy.Text = price and ("Buy  R$ %s"):format(tostring(price)) or "Buy"
			c.buy.BackgroundColor3, c.buy.AutoButtonColor = BLUE, true
		end
		c.test.Visible = studio and state ~= "owned"
		c.test.Text = state == "test" and "Test: ON (click to turn off)" or "Test: OFF"
		c.test.BackgroundColor3 = state == "test" and GREEN or GREY
	end

	local parts = {}
	for _, entry in ipairs(BOOST_LABELS) do
		local v = boosts[entry[1]]
		if v and v > 1.001 then
			table.insert(parts, ("%s x%.2f"):format(entry[2], v))
		end
	end
	boostLabel.Text = #parts > 0 and ("Active boosts:  " .. table.concat(parts, "   ")) or "No active boosts yet. Pick up a pass below!"
end

-- price, sale status and icon come live from Roblox
for _, pass in ipairs(GP.Passes) do
	if pass.Id > 0 then
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(pass.Id, Enum.InfoType.GamePass)
			end)
			if ok and type(info) == "table" then
				prices[pass.Key] = info.PriceInRobux
				forSale[pass.Key] = info.IsForSale
				local iconId = info.IconImageAssetId
				if iconId and iconId ~= 0 then
					cards[pass.Key].image.Image = "rbxassetid://" .. tostring(iconId)
					cards[pass.Key].image.Visible = true
				end
				refreshCards()
			end
		end)
	end
end

DataRemote.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	owned = payload.Owned or {}
	boosts = payload.Boosts or {}
	studio = payload.Studio == true
	refreshCards()
end)

-- ===== open / close =====
local function setOpen(open)
	panel.Visible = open
	if open then
		ActionRemote:FireServer("Refresh")
	end
end

openButton.Activated:Connect(function()
	setOpen(not panel.Visible)
end)
closeButton.Activated:Connect(function()
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.G then
		setOpen(not panel.Visible)
	end
end)

refreshCards()
ActionRemote:FireServer("Refresh")

-- ===== chat tag for pass owners (e.g. [VIP]) =====
pcall(function()
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		return
	end
	TextChatService.OnIncomingMessage = function(message)
		local props = Instance.new("TextChatMessageProperties")
		local source = message.TextSource
		local sender = source and Players:GetPlayerByUserId(source.UserId)
		local tag = sender and sender:GetAttribute("GP_Tag")
		if tag then
			local color = sender:GetAttribute("GP_TagColor") or "#FFD25A"
			props.PrefixText = ("<font color=\"%s\">[%s]</font> %s"):format(color, tag, message.PrefixText)
		end
		return props
	end
end)
