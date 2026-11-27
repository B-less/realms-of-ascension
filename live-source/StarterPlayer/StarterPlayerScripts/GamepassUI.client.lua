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
local Theme = require(ReplicatedStorage:WaitForChild("UITheme"))

local PANEL = Theme.Palette.Surface
local CARD = Theme.Palette.SurfaceRaised
local TEXT = Theme.Palette.Text
local MUTED = Theme.Palette.TextMuted
local GOLD = Theme.Palette.Gold
local GREEN = Theme.Palette.Positive
local GREY = Theme.Palette.SurfaceHover
local BLUE = Theme.Palette.Accent

local owned, boosts, studio = {}, {}, false
local prices, forSale = {}, {}
local cards = {}

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or Theme.Radius.Medium)
	c.Parent = inst
end

local function newLabel(parent, props)
	return Theme.makeLabel(parent, {
		Text = props.Text or "",
		Font = props.Font or Theme.Fonts.Regular,
		TextSize = props.TextSize or Theme.Type.Body,
		TextColor3 = props.Color or TEXT,
		TextXAlignment = props.AlignX or Enum.TextXAlignment.Left,
		TextYAlignment = props.AlignY or Enum.TextYAlignment.Center,
		TextWrapped = props.Wrap or false,
		Position = props.Position or UDim2.new(),
		Size = props.Size or UDim2.new(1, 0, 0, 18),
	})
end

local function newButton(parent, props)
	return Theme.makeButton(parent, {
		Text = props.Text or "",
		Font = Theme.Fonts.Bold,
		TextSize = props.TextSize or Theme.Type.Button,
		TextColor3 = props.Color or TEXT,
		BackgroundColor3 = props.Background or BLUE,
		HoverColor3 = props.Hover or Theme.Palette.AccentHover,
		AnchorPoint = props.AnchorPoint or Vector2.new(),
		Position = props.Position or UDim2.new(),
		Size = props.Size or UDim2.new(0, 100, 0, 30),
		Radius = Theme.Radius.Medium,
	})
end

-- ===== window =====
local gui = Instance.new("ScreenGui")
gui.Name = "GamepassUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
Theme.applyScreenGui(gui)
gui.Parent = player:WaitForChild("PlayerGui")

local openButton = newButton(gui, {
	Text = "Passes [G]", Background = PANEL, Color = GOLD, TextSize = Theme.Type.Button,
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0, 120, 0, 28),
})
openButton.BackgroundTransparency = 0.1

local panel = Theme.makePanel(gui, {
	Name = "Panel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.92, 0.86),
	BackgroundColor3 = PANEL,
	Visible = false,
	Radius = Theme.Radius.Large,
})
local limit = Instance.new("UISizeConstraint")
limit.MinSize = Vector2.new(300, 360)
limit.MaxSize = Vector2.new(760, 540)
limit.Parent = panel

newLabel(panel, { Text = "Game Passes", Font = Theme.Fonts.Bold, TextSize = Theme.Type.Title, Position = UDim2.new(0, 16, 0, 10), Size = UDim2.new(1, -70, 0, 28) })
local boostLabel = newLabel(panel, { Text = "", TextSize = Theme.Type.Body, Color = GOLD, Position = UDim2.new(0, 16, 0, 40), Size = UDim2.new(1, -32, 0, 34), Wrap = true, AlignY = Enum.TextYAlignment.Top })
local closeButton = newButton(panel, {
	Text = "X", Background = GREY, TextSize = Theme.Type.Button,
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
	corner(card, Theme.Radius.Medium)

	local icon = Instance.new("Frame")
	icon.Position = UDim2.new(0, 12, 0, 18)
	icon.Size = UDim2.new(0, 72, 0, 72)
	icon.BackgroundColor3 = pass.Color
	icon.BorderSizePixel = 0
	icon.Parent = card
	corner(icon, Theme.Radius.Large)
	newLabel(icon, { Text = pass.Icon or "?", Font = Theme.Fonts.Bold, TextSize = Theme.Type.Title, AlignX = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Color = Theme.Palette.Background })
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Visible = false
	image.Parent = icon
	corner(image, Theme.Radius.Large)

	local titleLabel = newLabel(card, { Text = pass.Name, Font = Theme.Fonts.Bold, TextSize = Theme.Type.Subtitle, Position = UDim2.new(0, 96, 0, 8), Size = UDim2.new(1, -240, 0, 22) })
	local descriptionLabel = newLabel(card, { Text = pass.Description or "", TextSize = Theme.Type.Caption, Color = MUTED, Wrap = true, AlignY = Enum.TextYAlignment.Top, Position = UDim2.new(0, 96, 0, 30), Size = UDim2.new(1, -240, 0, 30) })
	local perksLabel = newLabel(card, { Text = table.concat(GP.DescribePerks(pass), "  |  "), TextSize = Theme.Type.Caption, Color = pass.Color, Wrap = true, AlignY = Enum.TextYAlignment.Top, Position = UDim2.new(0, 96, 0, 62), Size = UDim2.new(1, -240, 0, 40) })

	local buy = newButton(card, { Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 16), Size = UDim2.new(0, 120, 0, 42) })
	buy.Activated:Connect(function()
		if not owned[pass.Key] or owned[pass.Key] == "test" then
			ActionRemote:FireServer("Prompt", pass.Key)
		end
	end)

	local test = newButton(card, { Text = "", TextSize = Theme.Type.Caption, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 66), Size = UDim2.new(0, 120, 0, 26) })
	test.Visible = false
	test.Activated:Connect(function()
		ActionRemote:FireServer("StudioToggle", pass.Key)
	end)

	cards[pass.Key] = { buy = buy, test = test, image = image, card = card, icon = icon, title = titleLabel, description = descriptionLabel, perks = perksLabel }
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
			c.buy.Active = false
		elseif pass.Id <= 0 then
			c.buy.Text, c.buy.BackgroundColor3, c.buy.AutoButtonColor = "Coming soon", GREY, false
			c.buy.Active = false
		elseif forSale[pass.Key] == false then
			c.buy.Text, c.buy.BackgroundColor3, c.buy.AutoButtonColor = "Not for sale", GREY, false
			c.buy.Active = false
		else
			c.buy.Text = price and ("Buy  R$ %s"):format(tostring(price)) or "Buy"
			c.buy.BackgroundColor3, c.buy.AutoButtonColor = BLUE, true
			c.buy.Active = true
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
	if open then
		ActionRemote:FireServer("Refresh")
		Theme.tweenOpen(panel)
	else
		Theme.tweenClose(panel)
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

local viewportConnection
local function applyResponsiveCards()
	local camera = workspace.CurrentCamera
	local width = camera and camera.ViewportSize.X or 1280
	local narrow = width < 620
	for _, pass in ipairs(GP.Passes) do
		local c = cards[pass.Key]
		if narrow then
			c.card.Size = UDim2.new(1, -6, 0, 154)
			c.icon.Position = UDim2.new(0, 12, 0, 12)
			c.icon.Size = UDim2.new(0, 52, 0, 52)
			c.title.Position = UDim2.new(0, 76, 0, 8)
			c.title.Size = UDim2.new(1, -88, 0, 22)
			c.description.Position = UDim2.new(0, 76, 0, 32)
			c.description.Size = UDim2.new(1, -88, 0, 38)
			c.perks.Position = UDim2.new(0, 12, 0, 74)
			c.perks.Size = UDim2.new(1, -24, 0, 30)
			c.buy.Position = UDim2.new(1, -12, 1, -46)
			c.buy.Size = UDim2.new(0, 112, 0, 34)
			c.test.Position = UDim2.new(0, 12, 1, -42)
			c.test.Size = UDim2.new(1, -140, 0, 26)
		else
			c.card.Size = UDim2.new(1, -6, 0, 108)
			c.icon.Position = UDim2.new(0, 12, 0, 18)
			c.icon.Size = UDim2.new(0, 72, 0, 72)
			c.title.Position = UDim2.new(0, 96, 0, 8)
			c.title.Size = UDim2.new(1, -240, 0, 22)
			c.description.Position = UDim2.new(0, 96, 0, 30)
			c.description.Size = UDim2.new(1, -240, 0, 30)
			c.perks.Position = UDim2.new(0, 96, 0, 62)
			c.perks.Size = UDim2.new(1, -240, 0, 40)
			c.buy.Position = UDim2.new(1, -12, 0, 16)
			c.buy.Size = UDim2.new(0, 120, 0, 42)
			c.test.Position = UDim2.new(1, -12, 0, 66)
			c.test.Size = UDim2.new(0, 120, 0, 26)
		end
	end
end

local camera = workspace.CurrentCamera
if camera then
	viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsiveCards)
end
gui.Destroying:Connect(function()
	Theme.cancelTween(panel)
	if viewportConnection then
		viewportConnection:Disconnect()
		viewportConnection = nil
	end
end)

applyResponsiveCards()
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
			local color = sender:GetAttribute("GP_TagColor") or Theme.toHex(Theme.Palette.Gold)
			props.PrefixText = ("<font color=\"%s\">[%s]</font> %s"):format(color, tag, message.PrefixText)
		end
		return props
	end
end)
