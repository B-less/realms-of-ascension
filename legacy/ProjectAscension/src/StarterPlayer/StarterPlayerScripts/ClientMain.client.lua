--[[
	ClientMain (LocalScript) -> StarterPlayer > StarterPlayerScripts
	All the on-screen stuff, built from code (no ScreenGui needed in Studio):
	  * HUD: health, XP, level, tier, role, gold, weapon, potions
	  * Quest tracker (right side)
	  * NPC window (talk to NPCs with the prompt, E by default)
	  * Messages (toasts)
	  * Click / tap to attack, H to drink a potion, attack effects
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local data = nil -- latest snapshot from the server
local currentNpc = nil -- name of the NPC whose window is open

-- ===== UI HELPERS =====
local PANEL = Color3.fromRGB(22, 24, 32)
local ACCENT = Color3.fromRGB(88, 140, 255)
local TEXT = Color3.fromRGB(235, 237, 245)
local MUTED = Color3.fromRGB(150, 156, 175)

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = inst
end

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextColor3 = props.Color or TEXT
	l.Font = props.Font or Enum.Font.Gotham
	l.TextSize = props.Size or 14
	l.TextXAlignment = props.AlignX or Enum.TextXAlignment.Left
	l.TextYAlignment = props.AlignY or Enum.TextYAlignment.Center
	l.TextWrapped = props.Wrap or false
	l.Text = props.Text or ""
	l.Position = props.Position or UDim2.new()
	l.Size = props.Size2 or UDim2.new(1, 0, 0, 18)
	l.Parent = parent
	return l
end

local function bar(parent, y, color)
	local back = Instance.new("Frame")
	back.Position = UDim2.new(0, 10, 0, y)
	back.Size = UDim2.new(1, -20, 0, 14)
	back.BackgroundColor3 = Color3.fromRGB(45, 48, 60)
	back.BorderSizePixel = 0
	back.Parent = parent
	corner(back, 7)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = back
	corner(fill, 7)

	local text = label(back, { Size = 11, AlignX = Enum.TextXAlignment.Center, Size2 = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold })
	return fill, text
end

local gui = Instance.new("ScreenGui")
gui.Name = "AscensionUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

-- ===== HUD =====
local hud = Instance.new("Frame")
hud.Position = UDim2.new(0, 12, 0, 12)
hud.Size = UDim2.new(0, 260, 0, 118)
hud.BackgroundColor3 = PANEL
hud.BackgroundTransparency = 0.15
hud.BorderSizePixel = 0
hud.Parent = gui
corner(hud, 10)

local titleLabel = label(hud, { Position = UDim2.new(0, 10, 0, 6), Size = 15, Font = Enum.Font.GothamBold, Text = "Loading...", Size2 = UDim2.new(1, -20, 0, 20) })
local hpFill, hpText = bar(hud, 32, Color3.fromRGB(220, 70, 70))
local xpFill, xpText = bar(hud, 52, ACCENT)
local goldLabel = label(hud, { Position = UDim2.new(0, 10, 0, 74), Size = 13, Text = "", Size2 = UDim2.new(1, -20, 0, 18), Color = Color3.fromRGB(255, 214, 90) })
local gearLabel = label(hud, { Position = UDim2.new(0, 10, 0, 94), Size = 13, Text = "", Size2 = UDim2.new(1, -20, 0, 18), Color = MUTED })

local hint = label(gui, {
	Text = "Click / tap: attack     H: drink potion     E: talk to NPCs",
	Size = 13, Color = MUTED, AlignX = Enum.TextXAlignment.Center,
	Position = UDim2.new(0, 0, 1, -28), Size2 = UDim2.new(1, 0, 0, 20),
})
hint.TextStrokeTransparency = 0.6

local function updateHealth()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hpFill.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
		hpText.Text = ("%d / %d"):format(math.ceil(hum.Health), hum.MaxHealth)
	end
end

local function connectCharacter(char)
	local hum = char:WaitForChild("Humanoid")
	hum.HealthChanged:Connect(updateHealth)
	hum:GetPropertyChangedSignal("MaxHealth"):Connect(updateHealth)
	updateHealth()
end
if player.Character then
	task.spawn(connectCharacter, player.Character)
end
player.CharacterAdded:Connect(connectCharacter)

-- ===== QUEST TRACKER =====
local tracker = Instance.new("Frame")
tracker.AnchorPoint = Vector2.new(1, 0)
tracker.Position = UDim2.new(1, -12, 0, 60) -- below the default leaderboard
tracker.Size = UDim2.new(0, 230, 0, 30)
tracker.AutomaticSize = Enum.AutomaticSize.Y
tracker.BackgroundColor3 = PANEL
tracker.BackgroundTransparency = 0.15
tracker.BorderSizePixel = 0
tracker.Visible = false
tracker.Parent = gui
corner(tracker, 10)

local trackerLayout = Instance.new("UIListLayout")
trackerLayout.Padding = UDim.new(0, 4)
trackerLayout.Parent = tracker
local trackerPad = Instance.new("UIPadding")
trackerPad.PaddingTop, trackerPad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
trackerPad.PaddingLeft, trackerPad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
trackerPad.Parent = tracker

local function updateTracker()
	for _, child in ipairs(tracker:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local any = false
	if data then
		for _, quest in ipairs(Config.Quests) do
			local state = data.Quests[quest.Id]
			if state and state.state == "active" then
				any = true
				local ready = state.progress >= quest.Count
				local l = label(tracker, {
					Text = ready and (quest.Name .. ": turn in!") or ("%s: %d/%d"):format(quest.Name, state.progress, quest.Count),
					Size = 13, Color = ready and Color3.fromRGB(120, 230, 140) or TEXT,
					Size2 = UDim2.new(1, 0, 0, 16),
				})
				l.LayoutOrder = 2
			end
		end
	end
	if any then
		local header = label(tracker, { Text = "QUESTS", Size = 11, Font = Enum.Font.GothamBold, Color = MUTED, Size2 = UDim2.new(1, 0, 0, 14) })
		header.LayoutOrder = 1
	end
	tracker.Visible = any
end

-- ===== TOASTS =====
local toastHolder = Instance.new("Frame")
toastHolder.AnchorPoint = Vector2.new(0.5, 0)
toastHolder.Position = UDim2.new(0.5, 0, 0, 16)
toastHolder.Size = UDim2.new(0, 420, 0, 10)
toastHolder.BackgroundTransparency = 1
toastHolder.Parent = gui
local toastLayout = Instance.new("UIListLayout")
toastLayout.Padding = UDim.new(0, 6)
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
toastLayout.Parent = toastHolder

local function toast(text)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 32)
	f.BackgroundColor3 = PANEL
	f.BackgroundTransparency = 0.1
	f.BorderSizePixel = 0
	f.Parent = toastHolder
	corner(f, 8)
	label(f, { Text = text, Size = 14, AlignX = Enum.TextXAlignment.Center, Size2 = UDim2.fromScale(1, 1), Wrap = true })
	task.delay(3.5, function()
		local t = TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
		t:Play()
		for _, d in ipairs(f:GetDescendants()) do
			if d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			end
		end
		t.Completed:Wait()
		f:Destroy()
	end)
end

-- ===== NPC WINDOW =====
local window = Instance.new("Frame")
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.5)
window.Size = UDim2.new(0, 480, 0, 400)
window.BackgroundColor3 = PANEL
window.BorderSizePixel = 0
window.Visible = false
window.Parent = gui
corner(window, 12)

local winTitle = label(window, { Position = UDim2.new(0, 16, 0, 10), Size = 20, Font = Enum.Font.GothamBold, Size2 = UDim2.new(1, -120, 0, 26) })
local winGold = label(window, { Position = UDim2.new(1, -150, 0, 10), Size = 14, AlignX = Enum.TextXAlignment.Right, Size2 = UDim2.new(0, 100, 0, 26), Color = Color3.fromRGB(255, 214, 90) })
local winText = label(window, { Position = UDim2.new(0, 16, 0, 38), Size = 14, Color = MUTED, Size2 = UDim2.new(1, -32, 0, 22), Wrap = true })

local closeButton = Instance.new("TextButton")
closeButton.Position = UDim2.new(1, -40, 0, 10)
closeButton.Size = UDim2.fromOffset(28, 28)
closeButton.BackgroundColor3 = Color3.fromRGB(60, 40, 44)
closeButton.Text = "X"
closeButton.TextColor3 = TEXT
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 14
closeButton.Parent = window
corner(closeButton, 6)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.new(0, 12, 0, 68)
list.Size = UDim2.new(1, -24, 1, -80)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = window
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.Parent = list

local function closeWindow()
	window.Visible = false
	currentNpc = nil
end
closeButton.Activated:Connect(closeWindow)

local function renderWindow(payload)
	currentNpc = payload.Npc
	winTitle.Text = payload.Title
	winText.Text = payload.Text
	winGold.Text = payload.Gold .. " gold"

	local scroll = list.CanvasPosition
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for i, row in ipairs(payload.Rows) do
		local f = Instance.new("Frame")
		f.LayoutOrder = i
		f.Size = UDim2.new(1, -8, 0, 78)
		f.BackgroundColor3 = Color3.fromRGB(33, 36, 48)
		f.BorderSizePixel = 0
		f.Parent = list
		corner(f, 8)

		label(f, { Position = UDim2.new(0, 12, 0, 6), Size = 15, Font = Enum.Font.GothamBold, Text = row.Title, Size2 = UDim2.new(1, -150, 0, 20) })
		label(f, {
			Position = UDim2.new(0, 12, 0, 26), Size = 12, Color = MUTED, Text = row.Text or "", Wrap = true,
			AlignY = Enum.TextYAlignment.Top, Size2 = UDim2.new(1, -150, 1, -30),
		})

		if row.Button then
			local enabled = row.Enabled ~= false and row.Action ~= nil
			local b = Instance.new("TextButton")
			b.AnchorPoint = Vector2.new(1, 0.5)
			b.Position = UDim2.new(1, -10, 0.5, 0)
			b.Size = UDim2.fromOffset(120, 34)
			b.BackgroundColor3 = enabled and ACCENT or Color3.fromRGB(60, 64, 78)
			b.AutoButtonColor = enabled
			b.Text = row.Button
			b.TextColor3 = enabled and Color3.new(1, 1, 1) or MUTED
			b.Font = Enum.Font.GothamBold
			b.TextSize = 13
			b.Parent = f
			corner(b, 6)
			if enabled then
				b.Activated:Connect(function()
					Remotes.NPCAction:FireServer(payload.Npc, row.Action, row.Arg, row.Qty)
				end)
			end
		end
	end
	list.CanvasPosition = scroll
	window.Visible = true
end

-- Close the window if you walk away from the NPC.
task.spawn(function()
	while true do
		task.wait(0.4)
		if currentNpc then
			local folder = Workspace:FindFirstChild("NPCs")
			local npc = folder and folder:FindFirstChild(currentNpc)
			local root = npc and npc:FindFirstChild("HumanoidRootPart")
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if not root or not hrp or (root.Position - hrp.Position).Magnitude > 22 then
				closeWindow()
			end
		end
	end
end)

-- ===== SERVER EVENTS =====
Remotes.DataUpdate.OnClientEvent:Connect(function(snapshot)
	data = snapshot
	titleLabel.Text = ("Lv %d  -  Tier %s  -  %s"):format(data.Level, data.Tier, data.Role == "None" and "No role" or data.Role)
	xpFill.Size = UDim2.fromScale(data.MaxLevel and 1 or math.clamp(data.XP / data.XPNeeded, 0, 1), 1)
	xpText.Text = data.MaxLevel and "MAX LEVEL" or ("%d / %d XP"):format(data.XP, data.XPNeeded)
	goldLabel.Text = "Gold: " .. data.Gold
	gearLabel.Text = ("%s  -  Potions: %d"):format(data.Equipped, data.Inventory.Potion or 0)
	updateHealth()
	updateTracker()
end)

Remotes.Notify.OnClientEvent:Connect(toast)
Remotes.OpenNPC.OnClientEvent:Connect(renderWindow)

-- ===== ATTACKING =====
local lastClick = 0

local function attack()
	if window.Visible or not data then
		return
	end
	local weapon = Config.Weapons[data.Equipped]
	local now = os.clock()
	if weapon and now - lastClick < weapon.Cooldown * 0.9 then
		return
	end
	lastClick = now
	Remotes.Attack:FireServer(mouse.Target, mouse.Hit.Position)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		attack()
	elseif input.KeyCode == Enum.KeyCode.H then
		Remotes.UseItem:FireServer("Potion")
	end
end)

-- ===== ATTACK EFFECTS =====
local FX = {
	Melee = { color = Color3.fromRGB(235, 235, 245), size = Vector3.new(0.25, 0.25, 4), speed = 60, length = 6 },
	Ranged = { color = Color3.fromRGB(190, 150, 90), size = Vector3.new(0.2, 0.2, 2.5), speed = 120, length = 1e9 },
	Magic = { color = Color3.fromRGB(110, 170, 255), size = Vector3.new(1.2, 1.2, 1.2), speed = 80, length = 1e9, ball = true },
}

Remotes.AttackFx.OnClientEvent:Connect(function(_userId, weaponType, origin, finish)
	local fx = FX[weaponType] or FX.Melee
	local offset = finish - origin
	if offset.Magnitude < 0.5 then
		return
	end
	local dir = offset.Unit
	local distance = math.min(offset.Magnitude, fx.length)

	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = fx.color
	p.Size = fx.size
	if fx.ball then
		p.Shape = Enum.PartType.Ball
	end
	p.CFrame = CFrame.lookAt(origin, origin + dir)
	p.Parent = Workspace
	Debris:AddItem(p, 1)

	local tween = TweenService:Create(p, TweenInfo.new(distance / fx.speed, Enum.EasingStyle.Linear), {
		CFrame = CFrame.lookAt(origin + dir * distance, origin + dir * (distance + 1)),
		Transparency = 0.6,
	})
	tween:Play()
	tween.Completed:Connect(function()
		p:Destroy()
	end)
end)
