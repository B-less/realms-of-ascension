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

local data = nil
local function modOf(key) -- admin-set account modifier (1 = normal)
	return data and data.Mods and data.Mods[key] or 1
end
local currentNpc = nil
local localWindow = nil
local Sfx = {} -- filled in near the bottom of this script
local Fx = {} -- floating damage numbers (set up in the UI section at the bottom)
local UI = {} -- window helpers shared between UI sections
UI.Theme = require(ReplicatedStorage:WaitForChild("UITheme"))
local Pref = { Shake = true, Numbers = true, Minimap = true, Hint = true } -- player settings (see the Options window)

local PANEL = UI.Theme.Palette.Surface
local ACCENT = UI.Theme.Palette.Accent
local TEXT = UI.Theme.Palette.Text
local MUTED = UI.Theme.Palette.TextMuted

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or UI.Theme.Radius.Medium)
	c.Parent = inst
end

local function label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.TextColor3 = props.Color or TEXT
	l.Font = props.Font or UI.Theme.Fonts.Regular
	l.TextSize = props.Size or UI.Theme.Type.Body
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
	back.BackgroundColor3 = UI.Theme.Palette.SurfaceHover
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
UI.Theme.applyScreenGui(gui)
gui.Parent = player:WaitForChild("PlayerGui")

local hud = Instance.new("Frame")
hud.Position = UDim2.new(0, 12, 0, 12)
hud.Size = UDim2.new(0, 260, 0, 118)
hud.BackgroundColor3 = PANEL
hud.BackgroundTransparency = 0.15
hud.BorderSizePixel = 0
hud.Parent = gui
corner(hud, UI.Theme.Radius.Large)
UI.Theme.makeResponsiveScale(hud, { MinScale = 0.78, MaxScale = 1 })

local titleLabel = label(hud, { Position = UDim2.new(0, 10, 0, 6), Size = 15, Font = Enum.Font.GothamBold, Text = "Loading...", Size2 = UDim2.new(1, -20, 0, 20) })
local hpFill, hpText = bar(hud, 32, UI.Theme.Palette.Danger)
local xpFill, xpText = bar(hud, 52, ACCENT)
local goldLabel = label(hud, { Position = UDim2.new(0, 10, 0, 74), Size = 13, Text = "", Size2 = UDim2.new(1, -20, 0, 18), Color = UI.Theme.Palette.Gold })
local gearLabel = label(hud, { Position = UDim2.new(0, 10, 0, 94), Size = 13, Text = "", Size2 = UDim2.new(1, -20, 0, 18), Color = MUTED })

local hint = label(gui, {
	Text = "Click attack  Q F R V skills  C dash  Shift sprint  X/RMB guard  K points  P pets  M ride  H potion  E talk",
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

local tracker = Instance.new("Frame")
tracker.AnchorPoint = Vector2.new(1, 0)
tracker.Position = UDim2.new(1, -12, 0, 60)
tracker.Size = UDim2.new(0, 230, 0, 30)
tracker.AutomaticSize = Enum.AutomaticSize.Y
tracker.BackgroundColor3 = PANEL
tracker.BackgroundTransparency = 0.15
tracker.BorderSizePixel = 0
tracker.Visible = false
tracker.Parent = gui
corner(tracker, UI.Theme.Radius.Large)

local trackerLayout = Instance.new("UIListLayout")
trackerLayout.Padding = UDim.new(0, 4)
trackerLayout.SortOrder = Enum.SortOrder.LayoutOrder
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

local function toastColor(text)
	if text:find("Level up") then
		return Color3.fromRGB(255, 210, 90)
	elseif text:find("Rare drop") or text:find("New pet") or text:find("New mount") then
		return Color3.fromRGB(185, 125, 255)
	elseif text:find("Quest") then
		return Color3.fromRGB(110, 220, 140)
	elseif text:find("Not enough") or text:find("can't") or text:find("needs level") or text:find("need level") or text:find("You need") then
		return Color3.fromRGB(240, 95, 95)
	elseif text:find("defeated") then
		return Color3.fromRGB(190, 195, 210)
	end
	return ACCENT
end

local function toast(text)
	Sfx.onToast(text)
	local col = toastColor(text)
	local kids = {}
	for _, c in ipairs(toastHolder:GetChildren()) do
		if c:IsA("Frame") then
			table.insert(kids, c)
		end
	end
	if #kids >= 5 then
		kids[1]:Destroy()
	end

	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 36)
	f.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Parent = toastHolder
	corner(f, 9)
	local stroke = Instance.new("UIStroke")
	stroke.Color = col
	stroke.Thickness = 1.5
	stroke.Transparency = 1
	stroke.Parent = f
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 4, 1, -12)
	bar.Position = UDim2.new(0, 8, 0, 6)
	bar.BackgroundColor3 = col
	bar.BorderSizePixel = 0
	bar.BackgroundTransparency = 1
	bar.Parent = f
	corner(bar, 2)
	local l = label(f, { Text = text, Size = 14, Font = Enum.Font.GothamMedium, AlignX = Enum.TextXAlignment.Center, Size2 = UDim2.new(1, -36, 1, 0), Position = UDim2.new(0, 22, 0, 0), Wrap = true })
	l.TextTransparency = 1

	local tin = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(f, tin, { BackgroundTransparency = 0.06 }):Play()
	TweenService:Create(stroke, tin, { Transparency = 0.35 }):Play()
	TweenService:Create(bar, tin, { BackgroundTransparency = 0 }):Play()
	TweenService:Create(l, tin, { TextTransparency = 0 }):Play()

	task.delay(3.6, function()
		if not f.Parent then
			return
		end
		local tout = TweenInfo.new(0.4)
		TweenService:Create(f, tout, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(stroke, tout, { Transparency = 1 }):Play()
		TweenService:Create(bar, tout, { BackgroundTransparency = 1 }):Play()
		local t = TweenService:Create(l, tout, { TextTransparency = 1 })
		t:Play()
		t.Completed:Wait()
		f:Destroy()
	end)
end

local window = Instance.new("Frame")
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.5)
window.Size = UDim2.new(0, 540, 0.8, 0)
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
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local function closeWindow()
	window.Visible = false
	currentNpc = nil
	localWindow = nil
end
closeButton.Activated:Connect(closeWindow)

local function renderWindow(payload)
	if not window.Visible then
		Sfx.play("click")
	end
	currentNpc = payload.Npc
	localWindow = payload.LocalKind
	winTitle.Text = payload.Title
	winText.Text = payload.Text
	winGold.Text = payload.GoldText or (payload.Gold .. " gold")

	local scroll = list.CanvasPosition
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for i, row in ipairs(payload.Rows) do
		local f = Instance.new("Frame")
		f.LayoutOrder = i
		f.Size = UDim2.new(1, -8, 0, math.max(72, 38 + 16 * (math.ceil(#(row.Text or "") / 48) + select(2, (row.Text or ""):gsub("\n", "")))))
		f.BackgroundColor3 = Color3.fromRGB(33, 36, 48)
		f.BorderSizePixel = 0
		f.Parent = list
		corner(f, 8)
		local stripColor = Color3.fromRGB(60, 64, 80)
		if row.Button == "Equipped" or row.Button == "Current" or row.Button == "Maxed" or row.Button == "Put away" then
			stripColor = Color3.fromRGB(90, 205, 125)
		elseif row.Button and row.Enabled ~= false and row.Action then
			stripColor = ACCENT
		end
		local strip = Instance.new("Frame")
		strip.Size = UDim2.new(0, 4, 1, -14)
		strip.Position = UDim2.new(0, 6, 0, 7)
		strip.BackgroundColor3 = stripColor
		strip.BorderSizePixel = 0
		strip.Parent = f
		corner(strip, 2)

		label(f, { Position = UDim2.new(0, 20, 0, 8), Size = 15, Font = Enum.Font.GothamBold, Text = row.Title, Size2 = UDim2.new(1, -150, 0, 20) })
		label(f, {
			Position = UDim2.new(0, 20, 0, 30), Size = 12, Color = MUTED, Text = row.Text or "", Wrap = true,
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
					if payload.Remote then
						Remotes[payload.Remote]:FireServer(row.Action, row.Arg)
					else
						Remotes.NPCAction:FireServer(payload.Npc, row.Action, row.Arg, row.Qty)
					end
				end)
			end
		end
	end
	list.CanvasPosition = scroll
	window.Visible = true
end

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

local refreshLocalWindow = nil

Remotes.DataUpdate.OnClientEvent:Connect(function(snapshot)
	data = snapshot
	titleLabel.Text = ("Lv %d  -  Tier %s  -  %s"):format(data.Level, data.Tier, data.Role == "None" and "No role" or data.Role)
	xpFill.Size = UDim2.fromScale(data.MaxLevel and 1 or math.clamp(data.XP / data.XPNeeded, 0, 1), 1)
	xpText.Text = data.MaxLevel and "MAX LEVEL" or ("%d / %d XP"):format(data.XP, data.XPNeeded)
	goldLabel.Text = "Gold: " .. data.Gold
	gearLabel.Text = ("%s  -  Potions: %d"):format(data.Equipped, data.Inventory.Potion or 0)
	updateHealth()
	updateTracker()
	if refreshLocalWindow then
		refreshLocalWindow()
	end
end)

Remotes.Notify.OnClientEvent:Connect(toast)
Remotes.OpenNPC.OnClientEvent:Connect(renderWindow)

local lastClick = 0

local function attack()
	if window.Visible or not data then
		return
	end
	local weapon = Config.Weapons[data.Equipped]
	local now = os.clock()
	if weapon and now - lastClick < weapon.Cooldown * 0.9 / ((player:GetAttribute("AtkSpeed") or 1) * modOf("AttackSpeed")) then
		return
	end
	lastClick = now
	Remotes.Attack:FireServer(mouse.Target, mouse.Hit.Position)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		attack()
	elseif input.KeyCode == Enum.KeyCode.H then
		Remotes.UseItem:FireServer("Potion")
	end
end)

-- ===== BODY ANIMATION (R15, every joint driven through its Transform) =====
-- Pose keys (angles in radians):
--   rx/rz right shoulder, lx/lz left shoulder (x = swing forward/up, z = out to the side)
--   re/le elbows (+ bend), rw/lw wrists
--   wx/wy waist (+x leans back, y twists), nx/ny neck (x looks up, y turns)
--   rh/lh hips (+ leg forward), rk/lk knees (- bends)
--   rp/ry whole-body pitch/yaw (root), dp = body dip in studs (crouch)
local POSE = {
	rx = { "RS", "X" }, rz = { "RS", "Z" }, lx = { "LS", "X" }, lz = { "LS", "Z" },
	re = { "RE", "X" }, le = { "LE", "X" }, rw = { "RW", "X" }, lw = { "LW", "X" },
	wx = { "W", "X" }, wy = { "W", "Y" }, nx = { "N", "X" }, ny = { "N", "Y" },
	rh = { "RH", "X" }, lh = { "LH", "X" }, rk = { "RK", "X" }, lk = { "LK", "X" },
	rp = { "RT", "X" }, ry = { "RT", "Y" }, dp = { "RT", "dy" },
}
local JOINT_NAMES = {
	RS = "RightShoulder", LS = "LeftShoulder", RE = "RightElbow", LE = "LeftElbow",
	RW = "RightWrist", LW = "LeftWrist", W = "Waist", N = "Neck",
	RH = "RightHip", LH = "LeftHip", RK = "RightKnee", LK = "LeftKnee", RT = "Root",
}
local RunSvc = game:GetService("RunService")

-- frame fields: t = seconds to reach pose, hold = seconds to stay, e = easing (out | in | io | snap)
local ANIMS = {
	-- Sword slash: wind back, raise, snap down, overshoot, settle
	Melee = {
		{ t = 0.07, e = "out", pose = { rx = -0.5, re = 0.3, wy = -0.4, wx = 0.1, dp = -0.3, rk = -0.3, lk = -0.3, rp = 0.1, ny = -0.2 } },
		{ t = 0.09, e = "out", pose = { rx = 2.9, re = 0.4, rw = -0.4, wy = 0.7, ny = 0.35, wx = 0.2, lh = 0.5, lk = -0.5, rh = -0.3, rp = 0.15, dp = -0.25 } },
		{ t = 0.07, e = "in", pose = { rx = 0.5, re = 0.7, rw = 0.6, wy = -0.9, wx = -0.4, ny = -0.4, lh = 1.0, lk = -0.4, rh = -0.5, rp = -0.25, ry = -0.3, dp = -0.45 } },
		{ t = 0.05, e = "snap", hold = 0.06, pose = { rx = 0.2, re = 0.5, rw = 0.3, wy = -1.0, wx = -0.45, ny = -0.45, lh = 1.05, lk = -0.45, rh = -0.55, rp = -0.3, ry = -0.35, dp = -0.5 } },
		{ t = 0.22, e = "io", pose = {} },
	},
	-- Combo finisher: big two-handed overhead smash
	Finisher = {
		{ t = 0.1, e = "out", pose = { rx = 1.2, lx = 1.2, re = 0.6, le = 0.6, wx = 0.3, rp = 0.2, dp = -0.5, rk = -0.6, lk = -0.6, rh = 0.3, lh = 0.3 } },
		{ t = 0.14, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.4, le = 0.4, wy = 1.0, wx = 0.45, ny = 0.4, rh = -0.4, lh = 0.2, rp = 0.3, dp = -0.15 } },
		{ t = 0.08, e = "in", pose = { rx = 0.3, lx = 0.5, re = 0.9, le = 0.9, rw = 0.5, lw = 0.5, wy = -0.9, wx = -0.65, ny = -0.4, lh = 1.1, lk = -0.7, rh = -0.5, rp = -0.35, dp = -0.8 } },
		{ t = 0.05, e = "snap", hold = 0.14, pose = { rx = 0.1, lx = 0.3, re = 1.0, le = 1.0, wy = -1.0, wx = -0.7, ny = -0.45, lh = 1.15, lk = -0.8, rh = -0.55, rp = -0.4, dp = -0.9 } },
		{ t = 0.3, e = "io", pose = {} },
	},
	-- Bow: turn side-on, extend, draw, hold, release with a recoil
	Ranged = {
		{ t = 0.1, e = "out", pose = { lx = 1.55, rx = 1.0, re = 0.8, wy = 0.4, ny = -0.4, rh = 0.15, lh = -0.15, dp = -0.1 } },
		{ t = 0.14, e = "io", hold = 0.04, pose = { lx = 1.55, rx = 1.5, re = 2.0, rw = -0.3, wy = 0.55, ny = -0.55, rh = 0.2, lh = -0.2, dp = -0.15, wx = 0.1 } }, -- draw, then a beat at anchor (PlayerBowFX looses at 0.30s)
		{ t = 0.05, e = "snap", hold = 0.1, pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, wx = 0.15, rp = 0.08 } },
		{ t = 0.24, e = "io", pose = {} },
	},
	-- Staff cast: crouch, raise, lean back, thrust
	Magic = {
		{ t = 0.1, e = "out", pose = { rx = 1.0, lx = 0.8, re = 0.6, le = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, dp = -0.4, wx = 0.1 } },
		{ t = 0.15, e = "out", pose = { rx = 2.9, lx = 2.2, re = 0.5, le = 0.5, wx = 0.3, ny = 0.2, nx = 0.2, rk = -0.2, lk = -0.2, rp = 0.15 } },
		{ t = 0.07, e = "in", hold = 0.1, pose = { rx = 1.5, lx = 1.5, re = 0.1, le = 0.1, rw = 0.4, lw = 0.4, wx = -0.4, lh = 0.6, lk = -0.4, rp = -0.2, dp = -0.3, nx = -0.1 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	-- Crouch, arms overhead, slam down hard
	Self = {
		{ t = 0.18, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.3, le = 0.3, wx = 0.4, rh = 0.55, lh = 0.55, rk = -0.95, lk = -0.95, dp = -1.0, nx = 0.25, rp = 0.2 } },
		{ t = 0.08, e = "in", pose = { rx = 0.2, lx = 0.2, re = 0.9, le = 0.9, rw = 0.5, lw = 0.5, wx = -0.65, rh = 0.8, lh = 0.8, rk = -1.1, lk = -1.1, dp = -1.3, nx = -0.3, rp = -0.45 } },
		{ t = 0.04, e = "snap", hold = 0.18, pose = { rx = 0.0, lx = 0.0, re = 1.0, le = 1.0, wx = -0.7, rh = 0.85, lh = 0.85, rk = -1.15, lk = -1.15, dp = -1.4, nx = -0.35, rp = -0.5 } },
		{ t = 0.35, e = "io", pose = {} },
	},
	Aim = {
		{ t = 0.1, e = "out", pose = { rx = -0.8, re = 0.6, wy = 0.8, wx = 0.15, ny = -0.3, rh = -0.2, lh = 0.3, dp = -0.3, rk = -0.3, lk = -0.3 } },
		{ t = 0.12, e = "out", pose = { rx = 2.8, re = 0.6, wy = 0.6, wx = 0.3, ny = -0.3, lh = 0.5, lk = -0.4, rp = 0.15, dp = -0.1 } },
		{ t = 0.07, e = "in", hold = 0.1, pose = { rx = 1.4, re = 0.1, rw = 0.5, wy = -0.7, wx = -0.45, ny = -0.3, lh = 0.9, lk = -0.5, rh = -0.3, rp = -0.3, dp = -0.5 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	Line = {
		{ t = 0.12, e = "out", pose = { lx = 1.55, rx = 1.0, re = 0.8, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2, rk = -0.3, lk = -0.2 } },
		{ t = 0.2, e = "io", pose = { lx = 1.55, rx = 1.5, re = 2.1, rw = -0.3, wy = 0.65, ny = -0.65, rh = 0.25, lh = -0.25, dp = -0.3, wx = 0.15, rk = -0.4, lk = -0.3 } },
		{ t = 0.05, e = "snap", hold = 0.16, pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.5, ny = -0.55, rh = 0.25, lh = -0.25, wx = 0.2, rp = 0.12, dp = -0.25 } },
		{ t = 0.22, e = "io", pose = {} },
	},
	Buff = {
		{ t = 0.12, e = "out", pose = { rx = 0.6, lx = 0.6, re = 1.8, le = 1.8, wx = -0.2, dp = -0.5, rk = -0.5, lk = -0.5, rh = 0.3, lh = 0.3 } },
		{ t = 0.2, e = "out", pose = { rz = 2.7, lz = -2.7, wx = 0.4, nx = 0.4, rk = -0.1, lk = -0.1, dp = 0.1, rp = 0.2 } },
		{ t = 0.1, e = "io", hold = 0.4, pose = { rz = 2.9, lz = -2.9, re = 0.8, le = 0.8, wx = 0.45, nx = 0.45, rp = 0.25, dp = 0.15 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	Dash = {
		{ t = 0.06, e = "out", pose = { wx = -0.3, rx = -0.6, lx = -0.6, dp = -0.3, rk = -0.4, lk = -0.4 } },
		{ t = 0.08, e = "out", pose = { rp = -0.5, wx = -0.5, rx = -1.4, lx = -1.4, re = 0.4, le = 0.4, rh = 0.9, lh = -0.5, lk = -1.0, rk = -0.2, dp = -0.4, nx = 0.2 } },
		{ t = 0.1, e = "io", hold = 0.05, pose = { rp = -0.5, wx = -0.5, rx = -1.4, lx = -1.4, re = 0.4, le = 0.4, rh = -0.5, lh = 0.9, rk = -1.0, lk = -0.2, dp = -0.4, nx = 0.2 } },
		{ t = 0.2, e = "io", pose = {} },
	},
}

-- One animation per skill (falls back to the shared ones above by skill kind)
local SKILL_ANIMS = {
	["Cleave"] = {
		{ t = 0.08, e = "out", pose = { rz = 0.8, rx = -0.4, re = 0.3, wy = -0.5, ny = -0.3, dp = -0.3, rk = -0.3, lk = -0.3, rh = -0.2 } },
		{ t = 0.1, e = "out", pose = { rz = 1.7, rx = 0.5, re = 0.2, wy = 1.3, ny = 0.55, lh = 0.5, lk = -0.4, rh = -0.3, ry = 0.3, dp = -0.3 } },
		{ t = 0.1, e = "in", pose = { rz = 0.2, rx = 1.5, rw = 0.5, wy = -1.5, wx = -0.25, ny = -0.55, lh = 0.8, lk = -0.5, rh = -0.4, ry = -0.5, rp = -0.2, dp = -0.5 } },
		{ t = 0.05, e = "snap", hold = 0.12, pose = { rz = 0.1, rx = 1.6, wy = -1.6, wx = -0.3, ny = -0.6, lh = 0.85, lk = -0.5, rh = -0.45, ry = -0.55, rp = -0.25, dp = -0.55 } },
		{ t = 0.28, e = "io", pose = {} },
	},
	["Ground Slam"] = ANIMS.Self,
	["Berserk"] = {
		{ t = 0.12, e = "out", pose = { rx = -0.4, lx = -0.4, re = 1.6, le = 1.6, wx = -0.3, dp = -0.5, rk = -0.5, lk = -0.5, rh = 0.3, lh = 0.3, ny = 0 } },
		{ t = 0.12, e = "out", pose = { rz = 1.0, lz = -1.0, re = 1.4, le = 1.4, rw = 0.5, lw = 0.5, wx = 0.5, nx = 0.5, rk = -0.3, lk = -0.3, rh = 0.2, lh = 0.2, rp = 0.25, dp = 0.1 } },
		{ t = 0.06, e = "snap", hold = 0.1, pose = { rz = 1.25, lz = -1.25, re = 1.75, le = 1.75, wx = 0.6, nx = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, rp = 0.3, dp = 0.15 } },
		{ t = 0.06, e = "snap", hold = 0.1, pose = { rz = 0.9, lz = -0.9, re = 1.4, le = 1.4, wx = 0.4, nx = 0.4, rk = -0.3, lk = -0.3, rh = 0.2, lh = 0.2, rp = 0.2, dp = 0.0 } },
		{ t = 0.06, e = "snap", hold = 0.2, pose = { rz = 1.25, lz = -1.25, re = 1.75, le = 1.75, wx = 0.6, nx = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, rp = 0.3, dp = 0.15 } },
		{ t = 0.3, e = "io", pose = {} },
	},
	["Power Shot"] = ANIMS.Line,
	["Arrow Volley"] = {
		{ t = 0.1, e = "out", pose = { lx = 1.5, rx = 1.0, re = 0.8, wx = 0.1, dp = -0.3, rk = -0.4, lk = -0.4, rh = 0.2, lh = 0.2 } },
		{ t = 0.16, e = "io", pose = { lx = 2.6, rx = 2.2, re = 2.0, rw = -0.3, wx = 0.45, nx = 0.4, ny = -0.2, rk = -0.2, lk = -0.2, rp = 0.25, dp = -0.1 } },
		{ t = 0.05, e = "snap", hold = 0.2, pose = { lx = 2.6, rx = 2.3, re = 0.2, rw = 0.5, wx = 0.5, nx = 0.45, rk = -0.2, lk = -0.2, rp = 0.3 } },
		{ t = 0.28, e = "io", pose = {} },
	},
	["Rapid Fire"] = {
		{ t = 0.08, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2 } },
		{ t = 0.04, e = "snap", pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1, dp = -0.15 } },
		{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2 } },
		{ t = 0.04, e = "snap", pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1, dp = -0.15 } },
		{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2 } },
		{ t = 0.04, e = "snap", pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1, dp = -0.15 } },
		{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2 } },
		{ t = 0.04, e = "snap", hold = 0.1, pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.12, dp = -0.15 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	["Fireball"] = {
		{ t = 0.1, e = "out", pose = { rx = 0.8, lx = 0.8, re = 0.5, le = 0.5, dp = -0.2, rk = -0.2, lk = -0.2 } },
		{ t = 0.12, e = "out", pose = { rx = -0.9, re = 0.7, rw = -0.4, lx = 1.0, wy = 0.9, wx = 0.2, ny = -0.35, rh = -0.2, lh = 0.3, dp = -0.35, rk = -0.3, lk = -0.4, rp = 0.15 } },
		{ t = 0.07, e = "in", pose = { rx = 1.65, re = 0.1, rw = 0.6, lx = 0.8, wy = -0.7, wx = -0.4, ny = -0.2, lh = 0.8, lk = -0.5, rh = -0.3, rp = -0.3, dp = -0.5 } },
		{ t = 0.04, e = "snap", hold = 0.12, pose = { rx = 1.75, re = 0.05, rw = 0.7, lx = 0.7, wy = -0.8, wx = -0.45, ny = -0.2, lh = 0.85, lk = -0.5, rh = -0.3, rp = -0.35, dp = -0.55 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	["Frost Nova"] = {
		{ t = 0.18, e = "out", pose = { rx = 1.3, lx = 1.3, rz = -0.7, lz = 0.7, re = 1.7, le = 1.7, rw = -0.3, lw = -0.3, wx = 0.25, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, dp = -0.5, nx = -0.1 } },
		{ t = 0.07, e = "snap", pose = { rz = 2.5, lz = -2.5, re = 0, le = 0, rw = 0.4, lw = 0.4, wx = -0.3, nx = 0.4, rk = -0.1, lk = -0.1, dp = 0.1, rp = 0.15 } },
		{ t = 0.1, e = "io", hold = 0.25, pose = { rz = 2.7, lz = -2.7, wx = -0.35, nx = 0.45, rp = 0.2, dp = 0.15 } },
		{ t = 0.32, e = "io", pose = {} },
	},
	["Meteor"] = {
		{ t = 0.15, e = "out", pose = { rx = 1.2, lx = 1.2, re = 0.6, le = 0.6, dp = -0.5, rk = -0.5, lk = -0.5, rh = 0.3, lh = 0.3 } },
		{ t = 0.25, e = "io", hold = 0.35, pose = { rx = 3.1, lx = 3.1, re = 0.2, le = 0.2, wx = 0.55, nx = 0.4, rk = -0.2, lk = -0.2, rp = 0.3, dp = 0.2 } },
		{ t = 0.08, e = "in", pose = { rx = 1.6, lx = 1.6, re = 0.1, le = 0.1, rw = 0.5, lw = 0.5, wx = -0.75, nx = -0.2, lh = 0.85, lk = -0.65, rh = -0.3, rp = -0.45, dp = -0.8 } },
		{ t = 0.04, e = "snap", hold = 0.18, pose = { rx = 1.7, lx = 1.7, wx = -0.8, lh = 0.9, lk = -0.7, rh = -0.3, rp = -0.5, dp = -0.9 } },
		{ t = 0.3, e = "io", pose = {} },
	},
}

-- ===== WEAPON STYLES: swing variants, draw + idle flourishes =====
ANIMS.Melee2 = { -- backhand sweep
	{ t = 0.07, e = "out", pose = { rx = 1.0, re = 0.5, rz = 0.2, wy = 0.9, ny = 0.5, dp = -0.2, rh = 0.2, lh = -0.1 } },
	{ t = 0.08, e = "in", pose = { rx = 1.5, rz = 1.0, rw = 0.3, wy = -1.3, ny = -0.6, lh = 0.7, lk = -0.4, rh = -0.3, ry = -0.4, dp = -0.4 } },
	{ t = 0.05, e = "snap", hold = 0.06, pose = { rx = 1.5, rz = 1.2, wy = -1.45, ny = -0.65, lh = 0.75, lk = -0.4, rh = -0.3, ry = -0.45, dp = -0.45 } },
	{ t = 0.22, e = "io", pose = {} },
}
-- Supplied visual references: anime void runner and lower wooden-katana guard.
-- Cosmetic-only procedural R15 poses; server combat remains unchanged.
ANIMS.VoidMelee={
 {t=.07,e="out",pose={rx=-.92,rz=-.28,re=.75,wy=.50,wx=-.42,rp=-.20,dp=-.40,rk=-.60,lk=-.40,lx=.65,le=.45}},
 {t=.065,e="snap",pose={rx=1.54,rz=.95,rw=.75,re=.16,wy=-1.00,wx=-.48,rp=-.25,dp=-.58,rh=-.44,lh=.65,lk=-.60}},
 {t=.06,e="snap",hold=.07,pose={rx=1.75,rz=1.12,rw=.92,wy=-1.18,wx=-.38,rp=-.18,dp=-.40,lh=.85,lk=-.57,lx=-.30}},
 {t=.17,e="io",pose={}},
}
ANIMS.VoidMelee2={
 {t=.07,e="out",pose={rx=1.68,rz=.85,re=.62,rw=-.55,wy=-.85,wx=-.35,dp=-.46,rk=-.48,lk=-.42}},
 {t=.07,e="in",pose={rx=-.34,rz=-1.16,re=.22,rw=.68,wy=1.18,wx=-.56,rp=-.33,dp=-.65,lh=.65,rh=-.44}},
 {t=.05,e="snap",hold=.075,pose={rx=-.70,rz=-1.28,wy=1.38,wx=-.60,rp=-.36,dp=-.64,lh=.75,rh=-.50}},
 {t=.20,e="io",pose={}},
}
ANIMS.VoidFinisher={
 {t=.12,e="out",pose={rx=-1.25,rz=-.45,lx=.55,re=.9,le=.25,wx=-.35,wy=.85,dp=-.80,rk=-.80,lk=-.80,rp=-.34}},
 {t=.12,e="out",pose={rx=2.7,lx=.8,re=.3,wy=-1.0,wx=-.15,dp=-.40,rh=-.40,lh=.9,rk=-.5,lk=-.75}},
 {t=.07,e="snap",hold=.13,pose={rx=.18,rz=1.3,rw=.95,re=.5,wy=-1.45,wx=-.75,rp=-.55,dp=-1.0,lh=1.1,lk=-.8,rh=-.65}},
 {t=.27,e="io",pose={}},
}
ANIMS.WoodMelee={
 {t=.12,e="out",pose={rx=.95,rz=-.24,re=.65,lx=.60,le=.6,wy=.34,dp=-.38,rk=-.65,lk=-.55}},
 {t=.075,e="in",pose={rx=1.9,rz=.30,re=.22,rw=.50,wy=-.70,wx=-.3,dp=-.50,lh=.68,lk=-.6}},
 {t=.06,e="snap",hold=.08,pose={rx=.8,rz=.50,wy=-.86,wx=-.50,rp=-.3,dp=-.75,lx=-.05}},
 {t=.20,e="io",pose={}},
}
ANIMS.WoodFinisher={
 {t=.14,e="out",pose={rx=1.5,lx=.75,re=.85,le=.70,wy=.45,wx=.24,dp=-.40,rk=-.70,lk=-.70}},
 {t=.10,e="in",pose={rx=3.0,lx=1.55,re=.22,le=.65,wy=-.45,wx=.12,dp=-.35,rh=-.35,lh=.68}},
 {t=.09,e="snap",hold=.12,pose={rx=.4,lx=.2,re=.85,le=.55,wy=-.80,wx=-.60,rp=-.45,dp=-.95,lh=.90,lk=-.85,rh=-.48}},
 {t=.28,e="io",pose={}},
}
ANIMS.Thrust = { -- lunge and stab
	{ t = 0.1, e = "out", pose = { rx = 1.2, re = 1.7, wy = 0.5, dp = -0.5, rk = -0.6, lk = -0.3, lh = -0.3, rh = 0.4, rp = 0.1, lx = -0.4 } },
	{ t = 0.06, e = "in", pose = { rx = 1.55, re = 0.05, rw = 0.2, wy = -0.3, wx = -0.5, lh = 1.1, lk = -0.2, rh = -0.8, rp = -0.4, dp = -0.7, lx = -0.7 } },
	{ t = 0.04, e = "snap", hold = 0.16, pose = { rx = 1.6, re = 0, wy = -0.35, wx = -0.55, lh = 1.2, lk = -0.2, rh = -0.85, rp = -0.45, dp = -0.75, lx = -0.8 } },
	{ t = 0.26, e = "io", pose = {} },
}
ANIMS.Spin = { -- spinning slash
	{ t = 0.1, e = "out", pose = { rx = 1.4, rz = 1.2, wy = 1.2, ry = 0.6, dp = -0.4, rk = -0.4, lk = -0.4, ny = 0.5 } },
	{ t = 0.14, e = "in", pose = { rx = 1.0, rz = 1.5, wy = -1.8, ry = -2.4, lh = 0.6, dp = -0.4, rk = -0.4, lk = -0.4, ny = -0.6 } },
	{ t = 0.06, e = "snap", hold = 0.08, pose = { rx = 0.9, rz = 1.6, wy = -2.0, ry = -3.0, lh = 0.6, dp = -0.4, ny = -0.6 } },
	{ t = 0.28, e = "io", pose = {} },
}
ANIMS.Heavy = { -- slow, weighty overhead cleave
	{ t = 0.14, e = "out", pose = { rx = 1.8, lx = 1.8, re = 0.8, le = 0.8, wx = 0.3, dp = -0.6, rk = -0.7, lk = -0.7, rh = 0.3, lh = 0.3 } },
	{ t = 0.18, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.3, le = 0.3, wx = 0.5, rp = 0.3, dp = -0.1, rh = -0.3, lh = -0.3 } },
	{ t = 0.08, e = "in", pose = { rx = 0.3, lx = 0.3, re = 1.0, le = 1.0, rw = 0.5, wx = -0.7, rp = -0.4, dp = -1.0, lh = 0.9, lk = -0.7, rh = -0.4 } },
	{ t = 0.04, e = "snap", hold = 0.16, pose = { rx = 0.2, lx = 0.2, re = 1.1, le = 1.1, wx = -0.75, rp = -0.45, dp = -1.1, lh = 0.95, lk = -0.75, rh = -0.45 } },
	{ t = 0.32, e = "io", pose = {} },
}
ANIMS.AirStrike = { -- airborne diving slash
	{ t = 0.08, e = "out", pose = { rx = 2.2, lx = 0.5, re = 0.6, wy = 0.7, wx = 0.25, rk = -0.7, lk = -0.3, rh = 0.6, lh = 0.2, dp = -0.2 } },
	{ t = 0.07, e = "in", pose = { rx = 0.3, lx = -0.5, re = 1.2, rw = 0.8, wy = -0.9, wx = -0.65, rk = 0.2, lk = 0.5, rh = -0.6, lh = -0.3, dp = -0.85 } },
	{ t = 0.04, e = "snap", hold = 0.09, pose = { rx = 0.1, lx = -0.7, re = 1.3, rw = 0.9, wy = -1.0, wx = -0.7, rk = 0.25, lk = 0.55, rh = -0.65, lh = -0.35, dp = -0.9 } },
	{ t = 0.22, e = "io", pose = {} },
}
ANIMS.Snap = { -- quick-draw bow
	{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.15 } },
	{ t = 0.04, e = "snap", hold = 0.05, pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1 } },
	{ t = 0.14, e = "io", pose = {} },
}
ANIMS.Slam = { -- staff driven down
	{ t = 0.12, e = "out", pose = { rx = 2.8, lx = 2.4, re = 0.4, wx = 0.3, dp = -0.2, nx = 0.2 } },
	{ t = 0.07, e = "in", pose = { rx = 0.8, lx = 0.8, re = 0.6, wx = -0.5, dp = -0.6, lh = 0.6, lk = -0.4, nx = -0.2 } },
	{ t = 0.04, e = "snap", hold = 0.15, pose = { rx = 0.7, lx = 0.7, wx = -0.55, dp = -0.65, lh = 0.65, lk = -0.45 } },
	{ t = 0.25, e = "io", pose = {} },
}
ANIMS.Twirl = { -- staff twirl into a cast
	{ t = 0.1, e = "out", pose = { rx = 1.2, re = 1.4, rw = -0.8, lx = 0.8, le = 1.0, wy = 0.5, dp = -0.1 } },
	{ t = 0.1, e = "io", pose = { rx = 1.6, re = 1.2, rw = 0.9, lx = 0.8, le = 0.8, wy = -0.6 } },
	{ t = 0.1, e = "io", pose = { rx = 1.2, re = 1.4, rw = -0.8, lx = 0.8, le = 1.0, wy = 0.5 } },
	{ t = 0.07, e = "in", hold = 0.1, pose = { rx = 1.6, lx = 1.5, re = 0.1, rw = 0.5, wx = -0.4, lh = 0.5, lk = -0.3, dp = -0.3 } },
	{ t = 0.25, e = "io", pose = {} },
}

-- which swing style each weapon uses (anything not listed uses its type's default)
local WEAPON_STYLE = {
	["Knight's Blade"] = "Heavy", ["Magma Edge"] = "Heavy",
	["Bone Blade"] = "Thrust", ["Frostbrand"] = "Thrust", ["Sun Scimitar"] = "Spin",
	["Bone Bow"] = "Snap", ["Glacier Bow"] = "Snap", ["Sandstorm Bow"] = "Snap", ["Inferno Bow"] = "Snap",
	["Oak Staff"] = "Twirl", ["Dragon Staff"] = "Twirl",
	["Bone Staff"] = "Slam", ["Frost Staff"] = "Slam", ["Scarab Staff"] = "Slam",
}
local function pickAnim(weaponType, fxType, weaponId, attackerChar)
 local held=attackerChar and attackerChar:FindFirstChild("HeldWeapon")
 local skin=held and held:GetAttribute("SwordReferenceSkin")
 local combatType=held and held:GetAttribute("SwordCombatFamily")
 if weaponType=="Melee" or (weaponId and Config.Weapons[weaponId] and Config.Weapons[weaponId].Type=="Melee") then
  if skin=="Void" or (combatType=="Abyssal" and not skin) then
   if fxType=="Finisher" then return ANIMS.VoidFinisher end
   return fxType=="Melee2" and ANIMS.VoidMelee2 or ANIMS.VoidMelee
  elseif weaponId=="Wooden Sword" then
   return fxType=="Finisher" and ANIMS.WoodFinisher or ANIMS.WoodMelee
  end
 end
	if fxType == "Finisher" then
		return ANIMS.Finisher
	elseif fxType == "AirStrike" then
		return ANIMS.AirStrike
	end
	local style = WEAPON_STYLE[weaponId]
	if style then
		return ANIMS[style]
	end
	return ANIMS[fxType] or ANIMS[weaponType] or ANIMS.Melee
end

local DRAW = { -- played when you equip a weapon
	Melee = {
		{ t = 0.1, e = "out", pose = { rx = -0.8, re = 0.4, wy = -0.5, dp = -0.2, ny = -0.2 } },
		{ t = 0.14, e = "out", pose = { rx = 2.0, re = 0.6, rw = -0.5, wy = 0.6, ny = 0.3, wx = 0.1 } },
		{ t = 0.1, e = "in", hold = 0.1, pose = { rx = 0.6, re = 0.9, wy = 0.1, lx = 0.25 } },
		{ t = 0.2, e = "io", pose = {} },
	},
	Ranged = {
		{ t = 0.12, e = "out", pose = { lx = 2.4, le = 1.2, lw = -1.0, wy = 0.3, ny = -0.2 } },
		{ t = 0.12, e = "io", hold = 0.08, pose = { lx = 1.2, le = 0.6, lw = 0.6, wy = 0.15 } },
		{ t = 0.2, e = "io", pose = {} },
	},
	Magic = {
		{ t = 0.14, e = "out", pose = { rx = 2.6, re = 0.5, rw = 0.3, wx = 0.2, nx = 0.2 } },
		{ t = 0.08, e = "in", hold = 0.14, pose = { rx = 0.5, re = 0.5, rw = 0.3, wx = -0.2, dp = -0.2 } },
		{ t = 0.22, e = "io", pose = {} },
	},
}
local FLOURISH = { -- played after standing still for a while
	Melee = {
		{ t = 0.14, e = "out", pose = { rx = 1.2, re = 1.0, rw = 0.8, wy = 0.5, lx = 0.3 } },
		{ t = 0.16, e = "io", pose = { rx = 2.9, rw = -0.8, wy = -0.4, ny = -0.3 } },
		{ t = 0.16, e = "io", pose = { rx = 0.4, re = 0.8, rw = 0.8, wy = 0.6, ny = 0.3 } },
		{ t = 0.12, e = "in", hold = 0.2, pose = { rx = 1.0, re = 0.9, rw = 0.3, wy = 0.1 } },
		{ t = 0.3, e = "io", pose = {} },
	},
	Ranged = {
		{ t = 0.15, e = "out", pose = { lx = 2.2, le = 1.4, lw = -1.2, wy = 0.3 } },
		{ t = 0.2, e = "io", pose = { lx = 2.0, le = 1.4, lw = 1.2, wy = 0.3 } },
		{ t = 0.15, e = "io", hold = 0.2, pose = { lx = 0.8, le = 0.5, lw = 0.2 } },
		{ t = 0.3, e = "io", pose = {} },
	},
	Magic = {
		{ t = 0.15, e = "out", pose = { rx = 0.9, re = 1.0, rw = 0.5 } },
		{ t = 0.07, e = "in", pose = { rx = 0.2, re = 0.4, rw = 0.3, dp = -0.2, wx = -0.2 } },
		{ t = 0.1, e = "out", hold = 0.25, pose = { rx = 0.35, re = 0.5, rw = 0.3, dp = -0.1 } },
		{ t = 0.3, e = "io", pose = {} },
	},
}

-- ===== COMBAT POSES v2 =====
-- Same frame format as above, rebuilt with real fighting mechanics:
--   anticipation (sink + counter-move) -> load on the back leg -> hips fire first, torso follows,
--   arm arrives last (kinetic chain) -> impact hold -> overshoot -> damped rebound -> recover.
-- Off-hand counterbalances every swing, and rebound frames are scaled copies of the strike pose
-- so the body decays into rest instead of snapping to neutral.
do
	local function sc(p, k, extra)
		local o = {}
		for key, v in pairs(p) do
			o[key] = v * k
		end
		if extra then
			for key, v in pairs(extra) do
				o[key] = v
			end
		end
		return o
	end

	-- one-handed sword slash
	local mS = { rx = 0.25, re = 0.5, rw = 0.3, wy = -1.0, wx = -0.45, ny = -0.45, lh = 1.05, lk = -0.45, rh = -0.55, rk = -0.2, rp = -0.3, ry = -0.35, dp = -0.5, lx = -0.45, lz = -0.2 }
	ANIMS.Melee = {
		{ t = 0.06, e = "out", pose = { rx = -0.35, re = 0.35, wy = -0.3, wx = 0.12, ny = -0.2, dp = -0.3, rk = -0.35, lk = -0.3, rh = 0.1, lh = -0.1, rp = 0.1, lx = 0.3 } },
		{ t = 0.09, e = "out", pose = { rx = 2.9, re = 0.4, rw = -0.4, wy = 0.75, wx = 0.22, ny = 0.35, lh = 0.5, lk = -0.5, rh = -0.3, rk = -0.15, rp = 0.15, dp = -0.25, lx = -0.3, lz = -0.3 } },
		{ t = 0.04, e = "io", pose = { rx = 2.6, re = 0.55, rw = -0.2, wy = 0.25, wx = 0.05, ny = 0.05, lh = 0.85, lk = -0.45, rh = -0.45, rk = -0.2, rp = 0, ry = -0.22, dp = -0.4, lx = -0.4, lz = -0.25 } },
		{ t = 0.055, e = "in", pose = sc(mS, 0.8, { rx = 1.0, re = 0.8, rw = 0.6 }) },
		{ t = 0.04, e = "snap", hold = 0.05, pose = mS },
		{ t = 0.07, e = "out", pose = sc(mS, 1.12, { rx = 0.1 }) },
		{ t = 0.07, e = "io", pose = sc(mS, 0.45) },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- backhand sweep, opposite twist with a follow-through spin of the shoulders
	local m2S = { rx = 1.5, rz = 1.2, rw = 0.3, wy = -1.45, wx = -0.2, ny = -0.65, lh = 0.75, lk = -0.4, rh = -0.3, ry = -0.45, dp = -0.45, lx = 0.4, lz = -0.5 }
	ANIMS.Melee2 = {
		{ t = 0.06, e = "out", pose = { rx = 1.0, re = 0.6, rz = 0.1, wy = 0.5, wx = 0.1, ny = 0.3, dp = -0.35, rk = -0.35, lk = -0.3, lx = -0.3 } },
		{ t = 0.08, e = "out", pose = { rx = 1.1, re = 0.5, rz = 0.3, rw = -0.3, wy = 1.0, ny = 0.55, lh = 0.2, rh = 0.25, ry = 0.25, dp = -0.25, lx = 0.3, lz = -0.2 } },
		{ t = 0.04, e = "io", pose = { rx = 1.3, rz = 0.7, wy = -0.2, ny = -0.1, lh = 0.55, lk = -0.4, rh = -0.15, ry = -0.2, dp = -0.4, lz = -0.35 } },
		{ t = 0.05, e = "snap", hold = 0.05, pose = m2S },
		{ t = 0.07, e = "out", pose = sc(m2S, 1.1) },
		{ t = 0.08, e = "io", pose = sc(m2S, 0.4) },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- big two-handed smash: coil high, drive through the legs, hammer down, rebound off the ground
	local fS = { rx = 0.1, lx = 0.3, re = 1.0, le = 1.0, rw = 0.4, lw = 0.4, wy = -1.0, wx = -0.7, ny = -0.45, lh = 1.15, lk = -0.8, rh = -0.55, rk = -0.2, rp = -0.4, ry = -0.2, dp = -0.9 }
	ANIMS.Finisher = {
		{ t = 0.09, e = "out", pose = { rx = 1.2, lx = 1.2, re = 0.7, le = 0.7, wx = 0.3, rp = 0.2, dp = -0.55, rk = -0.65, lk = -0.65, rh = 0.3, lh = 0.3, nx = 0.15 } },
		{ t = 0.13, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.35, le = 0.35, wy = 1.0, wx = 0.5, ny = 0.4, nx = 0.25, rh = -0.45, lh = 0.2, rk = -0.2, lk = -0.3, rp = 0.35, dp = -0.1 } },
		{ t = 0.05, e = "io", hold = 0.04, pose = { rx = 3.0, lx = 3.05, re = 0.4, le = 0.4, wy = 0.7, wx = 0.35, ny = 0.2, rh = -0.5, lh = 0.6, lk = -0.6, rp = 0.2, ry = -0.2, dp = -0.5 } },
		{ t = 0.07, e = "in", pose = sc(fS, 0.75, { rx = 1.2, lx = 1.3 }) },
		{ t = 0.045, e = "snap", hold = 0.1, pose = fS },
		{ t = 0.09, e = "out", pose = sc(fS, 0.8, { rp = -0.25, dp = -0.6, nx = 0.1 }) },
		{ t = 0.1, e = "io", pose = sc(fS, 0.55, { dp = -0.45 }) },
		{ t = 0.28, e = "io", pose = {} },
	}

	-- slow weighty cleave
	local hS = { rx = 0.2, lx = 0.2, re = 1.1, le = 1.1, rw = 0.5, wx = -0.75, wy = -0.3, rp = -0.45, dp = -1.1, lh = 0.95, lk = -0.75, rh = -0.45, rk = -0.25, ny = -0.2 }
	ANIMS.Heavy = {
		{ t = 0.14, e = "out", pose = { rx = 1.8, lx = 1.8, re = 0.9, le = 0.9, wx = 0.3, dp = -0.65, rk = -0.75, lk = -0.75, rh = 0.3, lh = 0.3, nx = 0.15 } },
		{ t = 0.17, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.3, le = 0.3, wx = 0.55, rp = 0.35, dp = -0.15, rh = -0.35, lh = -0.3, rk = -0.1, lk = -0.1, nx = 0.3, wy = 0.25 } },
		{ t = 0.05, e = "io", hold = 0.05, pose = { rx = 3.0, lx = 3.0, re = 0.4, le = 0.4, wx = 0.3, rp = 0.2, dp = -0.5, lh = 0.5, lk = -0.5, rh = -0.45, wy = 0.1 } },
		{ t = 0.07, e = "in", pose = sc(hS, 0.7, { rx = 1.4, lx = 1.4 }) },
		{ t = 0.04, e = "snap", hold = 0.14, pose = hS },
		{ t = 0.12, e = "out", pose = sc(hS, 0.85, { dp = -0.75 }) },
		{ t = 0.3, e = "io", pose = {} },
	}

	-- lunge and stab: back foot drives, whole body extends on one line
	local tS = { rx = 1.6, re = 0, rw = 0.2, wy = -0.35, wx = -0.55, lh = 1.2, lk = -0.2, rh = -0.85, rk = -0.1, rp = -0.45, dp = -0.75, lx = -0.8, lz = -0.2, ny = -0.2 }
	ANIMS.Thrust = {
		{ t = 0.1, e = "out", pose = { rx = 1.2, re = 1.9, wy = 0.6, wx = 0.1, dp = -0.55, rk = -0.65, lk = -0.35, lh = -0.3, rh = 0.4, rp = 0.1, lx = -0.4, ny = 0.3 } },
		{ t = 0.045, e = "io", hold = 0.03, pose = { rx = 1.3, re = 2.0, wy = 0.7, wx = 0.15, dp = -0.62, rk = -0.75, lk = -0.4, lh = -0.35, rh = 0.45, rp = 0.15, lx = -0.5, ny = 0.35 } },
		{ t = 0.055, e = "in", pose = sc(tS, 0.7, { rx = 1.5, re = 0.7, lh = 0.85, rh = -0.6 }) },
		{ t = 0.035, e = "snap", hold = 0.14, pose = tS },
		{ t = 0.08, e = "out", pose = sc(tS, 1.06, { re = 0.2 }) },
		{ t = 0.12, e = "io", pose = sc(tS, 0.4, { re = 0.6 }) },
		{ t = 0.24, e = "io", pose = {} },
	}

	-- spinning slash: wind the body one way, unwind through a full turn, brake with the lead leg
	ANIMS.Spin = {
		{ t = 0.1, e = "out", pose = { rx = 1.4, rz = 1.2, wy = 1.3, ry = 0.7, dp = -0.5, rk = -0.5, lk = -0.5, ny = 0.5, lx = 0.6, lz = -1.0, rp = -0.1 } },
		{ t = 0.07, e = "in", pose = { rx = 1.2, rz = 1.4, wy = -0.6, ry = -1.1, lh = 0.4, rh = -0.2, dp = -0.35, rk = -0.45, lk = -0.35, ny = -0.2, lx = 0.8, lz = -1.3, rp = -0.15 } },
		{ t = 0.08, e = "io", pose = { rx = 1.0, rz = 1.55, wy = -1.8, ry = -2.5, lh = 0.6, rh = -0.3, dp = -0.4, rk = -0.4, lk = -0.4, ny = -0.6, lx = 0.7, lz = -1.4, rp = -0.2 } },
		{ t = 0.05, e = "snap", hold = 0.08, pose = { rx = 0.9, rz = 1.6, wy = -2.0, ry = -3.0, lh = 0.6, rh = -0.3, dp = -0.5, rk = -0.5, lk = -0.4, ny = -0.6, lx = 0.5, lz = -1.0, rp = -0.25 } },
		{ t = 0.1, e = "out", pose = { rx = 0.8, rz = 1.2, wy = -1.4, ry = -3.25, lh = 0.4, rh = -0.2, dp = -0.55, rk = -0.5, lk = -0.4, ny = -0.4, lx = 0.3, lz = -0.6 } },
		{ t = 0.26, e = "io", pose = {} },
	}

	-- airborne dive: tuck, arch, then strike with the legs trailing
	local aS = { rx = 0.1, lx = -0.7, re = 1.3, rw = 0.9, wy = -1.0, wx = -0.7, rk = 0.25, lk = 0.55, rh = -0.65, lh = -0.35, dp = -0.9, rp = -0.35, ny = -0.4 }
	ANIMS.AirStrike = {
		{ t = 0.07, e = "out", pose = { rx = 2.4, lx = 0.7, re = 0.6, wy = 0.8, wx = 0.35, rk = -0.8, lk = -0.4, rh = 0.7, lh = 0.3, dp = -0.1, nx = 0.2, rp = 0.15 } },
		{ t = 0.06, e = "in", pose = sc(aS, 0.6, { rx = 1.4, wy = -0.2, rk = -0.2, lk = 0.1 }) },
		{ t = 0.04, e = "snap", hold = 0.08, pose = aS },
		{ t = 0.1, e = "out", pose = sc(aS, 0.8, { rk = -0.3, lk = -0.1, lh = 0.1 }) },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- bow: shoulders square to the target, bow arm locked, draw to the anchor, loose, bow arm drops
	local bS = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, wx = 0.18, rp = 0.08, dp = -0.15, rk = -0.2, lk = -0.1 }
	ANIMS.Ranged = {
		{ t = 0.09, e = "out", pose = { lx = 1.55, rx = 0.9, re = 0.9, wy = 0.4, ny = -0.4, rh = 0.15, lh = -0.15, dp = -0.15, rk = -0.2, lk = -0.1 } },
		{ t = 0.14, e = "io", hold = 0.04, pose = { lx = 1.55, rx = 1.5, re = 2.0, rw = -0.3, wy = 0.58, ny = -0.58, rh = 0.22, lh = -0.2, dp = -0.2, wx = 0.1, rk = -0.3, lk = -0.15 } }, -- PlayerBowFX looses at the anchor
		{ t = 0.045, e = "snap", hold = 0.09, pose = bS },
		{ t = 0.09, e = "out", pose = sc(bS, 0.8, { lx = 1.3, rx = 0.9, re = 0.9 }) },
		{ t = 0.2, e = "io", pose = {} },
	}
	ANIMS.Snap = {
		{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2, rk = -0.25, lk = -0.1 } },
		{ t = 0.04, e = "snap", hold = 0.05, pose = bS },
		{ t = 0.08, e = "out", pose = sc(bS, 0.7, { lx = 1.2 }) },
		{ t = 0.12, e = "io", pose = {} },
	}
	ANIMS.Line = {
		{ t = 0.12, e = "out", pose = { lx = 1.55, rx = 1.0, re = 0.8, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.25, rk = -0.35, lk = -0.2 } },
		{ t = 0.2, e = "io", pose = { lx = 1.55, rx = 1.5, re = 2.1, rw = -0.3, wy = 0.68, ny = -0.68, rh = 0.25, lh = -0.25, dp = -0.35, wx = 0.15, rk = -0.45, lk = -0.3 } },
		{ t = 0.045, e = "snap", hold = 0.16, pose = sc(bS, 1.1, { dp = -0.3, rp = 0.14 }) },
		{ t = 0.1, e = "out", pose = sc(bS, 0.7) },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- staff cast: gather, rise on the toes, thrust forward with a lean from the hips
	local cS = { rx = 1.5, lx = 1.5, re = 0.1, le = 0.1, rw = 0.4, lw = 0.4, wx = -0.45, lh = 0.6, lk = -0.4, rh = -0.25, rp = -0.2, dp = -0.35, nx = -0.1 }
	ANIMS.Magic = {
		{ t = 0.1, e = "out", pose = { rx = 1.0, lx = 0.8, re = 0.7, le = 0.7, rk = -0.45, lk = -0.45, rh = 0.25, lh = 0.25, dp = -0.45, wx = 0.1, nx = 0.1 } },
		{ t = 0.15, e = "out", pose = { rx = 2.9, lx = 2.3, re = 0.5, le = 0.5, wx = 0.35, ny = 0.2, nx = 0.25, rk = -0.1, lk = -0.1, rp = 0.2, dp = 0.05, rh = -0.1, lh = 0.1 } },
		{ t = 0.06, e = "in", pose = sc(cS, 0.6, { rx = 2.2, lx = 2.0 }) },
		{ t = 0.045, e = "snap", hold = 0.1, pose = cS },
		{ t = 0.1, e = "out", pose = sc(cS, 0.8, { rx = 1.8, lx = 1.8 }) },
		{ t = 0.24, e = "io", pose = {} },
	}

	-- staff driven into the ground, impact travels up through the knees
	local sS = { rx = 0.7, lx = 0.7, re = 0.1, wx = -0.55, dp = -0.65, lh = 0.65, lk = -0.45, rp = -0.3, nx = -0.2 }
	ANIMS.Slam = {
		{ t = 0.12, e = "out", pose = { rx = 2.8, lx = 2.4, re = 0.4, wx = 0.35, dp = -0.15, nx = 0.25, rp = 0.2, rk = -0.2, lk = -0.2 } },
		{ t = 0.06, e = "in", pose = sc(sS, 0.6, { rx = 1.6, lx = 1.5, dp = -0.5 }) },
		{ t = 0.04, e = "snap", hold = 0.14, pose = sS },
		{ t = 0.1, e = "out", pose = sc(sS, 0.8, { dp = -0.45 }) },
		{ t = 0.24, e = "io", pose = {} },
	}
	ANIMS.Twirl = {
		{ t = 0.1, e = "out", pose = { rx = 1.2, re = 1.4, rw = -0.8, lx = 0.8, le = 1.0, wy = 0.5, dp = -0.15, rk = -0.2, lk = -0.2 } },
		{ t = 0.1, e = "io", pose = { rx = 1.6, re = 1.2, rw = 0.9, lx = 0.8, le = 0.8, wy = -0.6, dp = -0.1, ry = -0.15 } },
		{ t = 0.1, e = "io", pose = { rx = 1.2, re = 1.4, rw = -0.8, lx = 0.8, le = 1.0, wy = 0.5, dp = -0.15, ry = 0.15 } },
		{ t = 0.06, e = "in", pose = { rx = 1.6, lx = 1.5, re = 0.1, rw = 0.5, wx = -0.4, lh = 0.5, lk = -0.35, dp = -0.35, rp = -0.2 } },
		{ t = 0.045, e = "snap", hold = 0.08, pose = { rx = 1.7, lx = 1.6, re = 0.05, rw = 0.6, wx = -0.45, lh = 0.55, lk = -0.4, dp = -0.4, rp = -0.25 } },
		{ t = 0.24, e = "io", pose = {} },
	}

	-- ground slam / self buff: deep squat, rise with the arms, crash down on one knee line
	local gS = { rx = 0.0, lx = 0.0, re = 1.0, le = 1.0, wx = -0.7, rh = 0.85, lh = 0.85, rk = -1.15, lk = -1.15, dp = -1.4, nx = -0.35, rp = -0.5 }
	ANIMS.Self = {
		{ t = 0.16, e = "out", pose = { rx = 0.8, lx = 0.8, re = 0.7, le = 0.7, wx = 0.1, rh = 0.6, lh = 0.6, rk = -1.0, lk = -1.0, dp = -1.1, nx = 0.1, rp = 0.1 } },
		{ t = 0.16, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.3, le = 0.3, wx = 0.45, rh = 0.1, lh = 0.1, rk = -0.2, lk = -0.2, dp = 0.1, nx = 0.3, rp = 0.25 } },
		{ t = 0.07, e = "in", pose = sc(gS, 0.55, { rx = 1.4, lx = 1.4, dp = -0.8 }) },
		{ t = 0.04, e = "snap", hold = 0.16, pose = gS },
		{ t = 0.1, e = "out", pose = sc(gS, 0.85, { dp = -1.2 }) },
		{ t = 0.33, e = "io", pose = {} },
	}
	SKILL_ANIMS["Ground Slam"] = ANIMS.Self

	-- dash: explosive lean, driving stride, long low glide, planted brake
	ANIMS.Dash = {
		{ t = 0.05, e = "out", pose = { wx = 0.2, rx = 0.5, lx = 0.5, dp = -0.4, rk = -0.5, lk = -0.5, rh = -0.1, lh = -0.1, rp = 0.1 } },
		{ t = 0.07, e = "out", pose = { rp = -0.55, wx = -0.55, rx = -1.5, lx = -1.5, re = 0.4, le = 0.4, rh = 0.95, lh = -0.55, lk = -1.05, rk = -0.2, dp = -0.45, nx = 0.3, wy = 0.15 } },
		{ t = 0.09, e = "io", pose = { rp = -0.6, wx = -0.55, rx = -1.5, lx = -1.4, re = 0.4, le = 0.4, rh = -0.55, lh = 0.95, rk = -1.05, lk = -0.2, dp = -0.45, nx = 0.3, wy = -0.15 } },
		{ t = 0.06, e = "io", hold = 0.03, pose = { rp = -0.45, wx = -0.35, rx = -1.2, lx = -1.0, re = 0.5, le = 0.5, rh = 0.5, lh = -0.2, rk = -0.5, lk = -0.4, dp = -0.5, nx = 0.25 } },
		{ t = 0.07, e = "out", pose = { rp = 0.1, wx = 0.2, rx = 0.4, lx = 0.8, rh = 0.5, lh = -0.3, rk = -0.5, lk = -0.2, dp = -0.55, nx = -0.1 } },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- ===== signature skills =====
	SKILL_ANIMS["Cleave"] = {
		{ t = 0.08, e = "out", pose = { rz = 0.8, rx = -0.4, re = 0.3, wy = -0.55, ny = -0.3, dp = -0.35, rk = -0.35, lk = -0.3, rh = -0.2, lx = 0.4 } },
		{ t = 0.09, e = "out", pose = { rz = 1.7, rx = 0.5, re = 0.2, wy = 1.35, ny = 0.55, lh = 0.5, lk = -0.4, rh = -0.3, ry = 0.3, dp = -0.3, lx = -0.4, lz = -0.5 } },
		{ t = 0.04, e = "io", pose = { rz = 1.4, rx = 0.8, wy = 0.4, lh = 0.65, lk = -0.45, rh = -0.35, ry = -0.2, dp = -0.4, lz = -0.4 } },
		{ t = 0.07, e = "in", pose = { rz = 0.4, rx = 1.45, rw = 0.5, wy = -1.2, wx = -0.2, ny = -0.5, lh = 0.8, lk = -0.5, rh = -0.4, ry = -0.45, rp = -0.18, dp = -0.5 } },
		{ t = 0.045, e = "snap", hold = 0.1, pose = { rz = 0.1, rx = 1.6, wy = -1.65, wx = -0.3, ny = -0.6, lh = 0.85, lk = -0.5, rh = -0.45, ry = -0.58, rp = -0.25, dp = -0.55, lx = 0.3, lz = -0.7 } },
		{ t = 0.1, e = "out", pose = { rz = 0.1, rx = 1.5, wy = -1.9, ny = -0.65, lh = 0.7, lk = -0.5, rh = -0.4, ry = -0.7, dp = -0.5, lx = 0.2, lz = -0.5 } },
		{ t = 0.28, e = "io", pose = {} },
	}
	SKILL_ANIMS["Berserk"] = {
		{ t = 0.12, e = "out", pose = { rx = -0.5, lx = -0.5, re = 1.7, le = 1.7, wx = -0.45, dp = -0.6, rk = -0.6, lk = -0.6, rh = 0.3, lh = 0.3, nx = -0.3, rp = -0.2 } },
		{ t = 0.1, e = "snap", pose = { rz = 1.1, lz = -1.1, re = 1.4, le = 1.4, rw = 0.5, lw = 0.5, wx = 0.55, nx = 0.55, rk = -0.3, lk = -0.3, rh = 0.15, lh = 0.15, rp = 0.28, dp = 0.12 } },
		{ t = 0.06, e = "snap", hold = 0.08, pose = { rz = 1.3, lz = -1.3, re = 1.8, le = 1.8, wx = 0.65, nx = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, rp = 0.32, dp = 0.18, wy = 0.1 } },
		{ t = 0.06, e = "snap", hold = 0.07, pose = { rz = 0.85, lz = -0.85, re = 1.4, le = 1.4, wx = 0.35, nx = 0.35, rk = -0.5, lk = -0.5, rh = 0.2, lh = 0.2, rp = 0.15, dp = -0.1, wy = -0.1 } },
		{ t = 0.06, e = "snap", hold = 0.07, pose = { rz = 1.3, lz = -1.3, re = 1.8, le = 1.8, wx = 0.65, nx = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, rp = 0.32, dp = 0.18, wy = 0.1 } },
		{ t = 0.06, e = "snap", hold = 0.12, pose = { rz = 0.85, lz = -0.85, re = 1.4, le = 1.4, wx = 0.35, nx = 0.35, rk = -0.5, lk = -0.5, rh = 0.2, lh = 0.2, rp = 0.15, dp = -0.1, wy = -0.1 } },
		{ t = 0.32, e = "io", pose = {} },
	}
	SKILL_ANIMS["Power Shot"] = ANIMS.Line
	SKILL_ANIMS["Arrow Volley"] = {
		{ t = 0.1, e = "out", pose = { lx = 1.5, rx = 1.0, re = 0.8, wx = 0.1, dp = -0.35, rk = -0.45, lk = -0.45, rh = 0.2, lh = 0.2 } },
		{ t = 0.16, e = "io", pose = { lx = 2.6, rx = 2.2, re = 2.0, rw = -0.3, wx = 0.5, nx = 0.45, ny = -0.2, rk = -0.25, lk = -0.2, rp = 0.28, dp = -0.1 } },
		{ t = 0.045, e = "snap", hold = 0.2, pose = { lx = 2.6, rx = 2.3, re = 0.2, rw = 0.5, wx = 0.55, nx = 0.5, rk = -0.2, lk = -0.2, rp = 0.34 } },
		{ t = 0.1, e = "out", pose = { lx = 2.2, rx = 1.6, re = 0.7, wx = 0.3, nx = 0.3, rp = 0.2, dp = -0.2, rk = -0.3, lk = -0.3 } },
		{ t = 0.26, e = "io", pose = {} },
	}
	do -- rapid fire: each shot recoils the bow shoulder, string hand re-anchors in a smaller arc
		local pull = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2, rk = -0.25, lk = -0.15 }
		local loose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1, dp = -0.15, wx = 0.1, rk = -0.2, lk = -0.1 }
		local fr = { { t = 0.08, e = "out", pose = pull } }
		for i = 1, 4 do
			fr[#fr + 1] = { t = 0.04, e = "snap", pose = sc(loose, 1 + i * 0.03) }
			if i < 4 then
				fr[#fr + 1] = { t = 0.07, e = "out", pose = pull }
			end
		end
		fr[#fr].hold = 0.08
		fr[#fr + 1] = { t = 0.1, e = "out", pose = sc(loose, 0.6) }
		fr[#fr + 1] = { t = 0.22, e = "io", pose = {} }
		SKILL_ANIMS["Rapid Fire"] = fr
	end
	SKILL_ANIMS["Fireball"] = {
		{ t = 0.1, e = "out", pose = { rx = 0.8, lx = 0.8, re = 0.5, le = 0.5, dp = -0.25, rk = -0.25, lk = -0.25, wx = 0.1 } },
		{ t = 0.11, e = "out", pose = { rx = -1.0, re = 0.7, rw = -0.4, lx = 1.0, wy = 0.95, wx = 0.2, ny = -0.35, rh = -0.25, lh = 0.3, dp = -0.4, rk = -0.35, lk = -0.4, rp = 0.15 } },
		{ t = 0.04, e = "io", pose = { rx = 0.3, re = 0.5, lx = 0.9, wy = 0.2, wx = 0.0, ny = -0.2, lh = 0.6, lk = -0.45, rh = -0.3, dp = -0.45, rp = -0.1 } },
		{ t = 0.05, e = "in", pose = { rx = 1.5, re = 0.15, rw = 0.5, lx = 0.8, wy = -0.65, wx = -0.4, ny = -0.2, lh = 0.8, lk = -0.5, rh = -0.3, rp = -0.3, dp = -0.5 } },
		{ t = 0.04, e = "snap", hold = 0.12, pose = { rx = 1.75, re = 0.05, rw = 0.75, lx = 0.7, wy = -0.8, wx = -0.45, ny = -0.2, lh = 0.85, lk = -0.5, rh = -0.3, rp = -0.35, dp = -0.55 } },
		{ t = 0.1, e = "out", pose = { rx = 1.5, re = 0.2, rw = 0.4, lx = 0.5, wy = -0.55, wx = -0.3, lh = 0.65, lk = -0.4, rh = -0.2, rp = -0.2, dp = -0.4 } },
		{ t = 0.24, e = "io", pose = {} },
	}
	SKILL_ANIMS["Frost Nova"] = {
		{ t = 0.18, e = "out", pose = { rx = 1.3, lx = 1.3, rz = -0.7, lz = 0.7, re = 1.7, le = 1.7, rw = -0.3, lw = -0.3, wx = 0.25, rk = -0.5, lk = -0.5, rh = 0.25, lh = 0.25, dp = -0.6, nx = -0.1 } },
		{ t = 0.05, e = "snap", pose = { rz = 2.5, lz = -2.5, re = 0, le = 0, rw = 0.4, lw = 0.4, wx = -0.3, nx = 0.4, rk = -0.1, lk = -0.1, dp = 0.12, rp = 0.15 } },
		{ t = 0.08, e = "io", hold = 0.22, pose = { rz = 2.7, lz = -2.7, wx = -0.35, nx = 0.45, rp = 0.2, dp = 0.15, rk = -0.05, lk = -0.05 } },
		{ t = 0.1, e = "out", pose = { rz = 2.0, lz = -2.0, re = 0.2, le = 0.2, wx = -0.2, nx = 0.25, rp = 0.1, dp = 0.0 } },
		{ t = 0.3, e = "io", pose = {} },
	}
	SKILL_ANIMS["Meteor"] = {
		{ t = 0.15, e = "out", pose = { rx = 1.2, lx = 1.2, re = 0.6, le = 0.6, dp = -0.55, rk = -0.55, lk = -0.55, rh = 0.3, lh = 0.3, wx = 0.1 } },
		{ t = 0.25, e = "io", hold = 0.35, pose = { rx = 3.1, lx = 3.1, re = 0.2, le = 0.2, wx = 0.6, nx = 0.45, rk = -0.1, lk = -0.1, rp = 0.35, dp = 0.25, rh = 0.0, lh = 0.0 } },
		{ t = 0.07, e = "in", pose = { rx = 1.7, lx = 1.7, re = 0.15, le = 0.15, rw = 0.5, lw = 0.5, wx = -0.5, nx = -0.1, lh = 0.6, lk = -0.5, rh = -0.2, rp = -0.3, dp = -0.5 } },
		{ t = 0.045, e = "snap", hold = 0.16, pose = { rx = 1.7, lx = 1.7, wx = -0.85, nx = -0.25, lh = 0.95, lk = -0.75, rh = -0.3, rp = -0.5, dp = -0.95 } },
		{ t = 0.12, e = "out", pose = { rx = 1.5, lx = 1.5, wx = -0.6, lh = 0.7, lk = -0.55, rp = -0.35, dp = -0.7 } },
		{ t = 0.3, e = "io", pose = {} },
	}
end

local function swingTrail(char, dur)
	local hw = char and char:FindFirstChild("HeldWeapon")
	if not hw then
		return
	end
	for _, d in ipairs(hw:GetDescendants()) do
		if d:IsA("Trail") then
			d.Enabled = true
			task.delay(dur, function()
				if d.Parent then
					d.Enabled = false
				end
			end)
		end
	end
end

local jointCache = setmetatable({}, { __mode = "k" })

local function getJoints(char)
	local cached = jointCache[char]
	if cached then
		return cached
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local j = { m = {}, token = 0, cur = {} }
	for key, name in pairs(JOINT_NAMES) do
		local joint = char:FindFirstChild(name, true)
		if not joint then
			return nil
		end
		j.m[key] = joint
	end
	for k in pairs(POSE) do
		j.cur[k] = 0
	end
	jointCache[char] = j
	return j
end

local function applyPose(j, pose)
	local angles = {}
	for key in pairs(JOINT_NAMES) do
		angles[key] = { X = 0, Y = 0, Z = 0, dy = 0 }
	end
	for k, map in pairs(POSE) do
		local axes = angles[map[1]]
		axes[map[2]] += pose[k] or 0
	end
	for key, joint in pairs(j.m) do
		local a = angles[key]
		local cf = CFrame.Angles(a.X, a.Y, a.Z)
		if key == "RT" then
			cf = CFrame.new(0, a.dy, 0) * cf
		end
		joint.Transform = cf
	end
end

local function ease(a, mode)
	if mode == "in" then
		return a * a
	elseif mode == "io" then
		return a * a * (3 - 2 * a)
	elseif mode == "snap" then
		return 1 - (1 - a) ^ 3
	end
	return 1 - (1 - a) * (1 - a)
end

local function playAnim(char, frames)
	local j = char and getJoints(char)
	if not j or not frames then
		return
	end
	j.token += 1
	local token = j.token
	j.busy = true
	task.spawn(function()
		for _, f in ipairs(frames) do
			local from = j.cur
			local to = {}
			for k in pairs(POSE) do
				to[k] = f.pose[k] or 0
			end
			local start = os.clock()
			while true do
				if j.token ~= token or not char.Parent then
					return
				end
				local a = math.clamp((os.clock() - start) / f.t, 0, 1)
				local w = ease(a, f.e)
				local cur = {}
				for k, v in pairs(to) do
					cur[k] = from[k] + (v - from[k]) * w
				end
				j.cur = cur
				applyPose(j, cur)
				if os.clock() - start >= f.t then
					break
				end
				RunSvc.PreSimulation:Wait()
			end
			local holdStart = os.clock()
			while f.hold and os.clock() - holdStart < f.hold do
				if j.token ~= token or not char.Parent then
					return
				end
				applyPose(j, j.cur)
				RunSvc.PreSimulation:Wait()
			end
		end
		if j.token == token then
			j.busy = false
		end
	end)
end

-- Screen shake (full strength for you, softer when someone nearby does a heavy move)
local shakeToken = 0
local function shake(mag, dur)
	if not Pref.Shake then
		return
	end
	shakeToken += 1
	local token = shakeToken
	task.spawn(function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then
			return
		end
		local start = os.clock()
		while os.clock() - start < dur and shakeToken == token do
			local k = 1 - (os.clock() - start) / dur
			hum.CameraOffset = Vector3.new((math.random() - 0.5) * mag * k, (math.random() - 0.5) * mag * k, 0)
			RunSvc.RenderStepped:Wait()
		end
		if shakeToken == token then
			hum.CameraOffset = Vector3.zero
		end
	end)
end

local function shakeFor(userId, mag, dur, delay)
	task.delay(delay or 0, function()
		if userId == player.UserId then
			shake(mag, dur)
		else
			local other = Players:GetPlayerByUserId(userId)
			local oh = other and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			local mh = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if oh and mh and (oh.Position - mh.Position).Magnitude < 45 then
				shake(mag * 0.4, dur)
			end
		end
	end)
end

-- Heavy moves: strength, duration, delay (when the hit lands)
local SHAKES = {
	Finisher = { 0.9, 0.3, 0.2 },
	["Cleave"] = { 0.5, 0.25, 0.2 },
	["Ground Slam"] = { 1.6, 0.5, 0.28 },
	["Frost Nova"] = { 0.7, 0.35, 0.3 },
	["Meteor"] = { 2.2, 0.7, 0.75 },
	["Fireball"] = { 0.6, 0.25, 0.3 },
	["Berserk"] = { 0.8, 0.5, 0.3 },
	["Arrow Volley"] = { 0.5, 0.25, 0.3 },
	["Power Shot"] = { 0.5, 0.2, 0.35 },
}

local function characterOf(userId)
	local plr = Players:GetPlayerByUserId(userId)
	return plr and plr.Character
end

local FX = {
	Melee = { color = Color3.fromRGB(235, 235, 245), size = Vector3.new(0.25, 0.25, 4), speed = 60, length = 6 },
	Finisher = { color = Color3.fromRGB(255, 170, 60), size = Vector3.new(0.5, 0.5, 7), speed = 70, length = 8 },
	AirStrike = { color = Color3.fromRGB(120, 205, 255), size = Vector3.new(0.45, 0.45, 6), speed = 82, length = 8 },
	Ranged = { color = Color3.fromRGB(190, 150, 90), size = Vector3.new(0.2, 0.2, 2.5), speed = 120, length = 1e9 },
	Magic = { color = Color3.fromRGB(110, 170, 255), size = Vector3.new(1.2, 1.2, 1.2), speed = 80, length = 1e9, ball = true },
}

Remotes.AttackFx.OnClientEvent:Connect(function(userId, weaponType, origin, finish, weaponId)
	local attackerChar = characterOf(userId)
	local wdef = weaponId and Config.Weapons[weaponId]
	playAnim(attackerChar, pickAnim(wdef and wdef.Type or weaponType, weaponType, weaponId, attackerChar))
 -- Melee swing trails are now controlled by the combat-confirmed ElementalSwordFX receiver.
 -- Do not also schedule the old 0.4-second disable timer over the new effect.
 if weaponType~="Melee" and weaponType~="Melee2" and weaponType~="Finisher" and weaponType~="AirStrike" then swingTrail(attackerChar, 0.4) end
	Sfx.attack(attackerChar, weaponType, weaponId)
	local sk = SHAKES[weaponType]
	if sk then
		shakeFor(userId, sk[1], sk[2], sk[3])
	end
	-- R15 archers get the full bow shot from PlayerBowFX (nocked arrow, draw, release, ballistic flight)
	if weaponType == "Ranged" and attackerChar then
		local hw = attackerChar:FindFirstChild("HeldWeapon")
		if hw and hw:FindFirstChild("UpperLimb") and attackerChar:FindFirstChild("RightHand") then
			return
		end
	end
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

-- ===== SKILL BAR (Q / F / R) AND DASH (C) =====
local RunService = game:GetService("RunService")

local skillReady = {}
local dashReady = 0

local skillBar = Instance.new("Frame")
skillBar.AnchorPoint = Vector2.new(0.5, 1)
skillBar.Position = UDim2.new(0.5, 0, 1, -44)
skillBar.Size = UDim2.fromOffset(350, 60)
skillBar.BackgroundTransparency = 1
skillBar.Parent = gui
local barLayout = Instance.new("UIListLayout")
barLayout.FillDirection = Enum.FillDirection.Horizontal
barLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
barLayout.Padding = UDim.new(0, 8)
barLayout.SortOrder = Enum.SortOrder.LayoutOrder
barLayout.Parent = skillBar

local slots = {}
for i, key in ipairs({ "Q", "F", "R", "V", "C" }) do
	local f = Instance.new("Frame")
	f.LayoutOrder = i
	f.Size = UDim2.fromOffset(60, 60)
	f.BackgroundColor3 = PANEL
	f.BackgroundTransparency = 0.1
	f.BorderSizePixel = 0
	f.ClipsDescendants = true
	f.Parent = skillBar
	corner(f, 8)
	label(f, { Text = key, Size = 12, Font = Enum.Font.GothamBold, Color = ACCENT, Position = UDim2.new(0, 5, 0, 2), Size2 = UDim2.new(0, 14, 0, 14) })
	local nameL = label(f, { Text = "-", Size = 10, AlignX = Enum.TextXAlignment.Center, Wrap = true, Position = UDim2.new(0, 2, 0, 18), Size2 = UDim2.new(1, -4, 0, 38) })
	local cd = Instance.new("Frame")
	cd.AnchorPoint = Vector2.new(0, 1)
	cd.Position = UDim2.fromScale(0, 1)
	cd.Size = UDim2.fromScale(1, 0)
	cd.BackgroundColor3 = Color3.new(0, 0, 0)
	cd.BackgroundTransparency = 0.45
	cd.BorderSizePixel = 0
	cd.Parent = f
	local timeL = label(f, { Text = "", Size = 15, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Center, Size2 = UDim2.fromScale(1, 1) })
	slots[i] = { name = nameL, cd = cd, time = timeL }
end
slots[5].name.Text = "Dash"

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local skills = data and Config.Skills[data.Role]
	for i = 1, 4 do
		local s, skill = slots[i], skills and skills[i]
		if not skill then
			s.name.Text = "-"
			s.time.Text = ""
			s.cd.Size = UDim2.fromScale(1, 1)
		elseif data.Level < skill.Level then
			s.name.Text = skill.Name
			s.name.TextColor3 = MUTED
			s.time.Text = "Lv " .. skill.Level
			s.cd.Size = UDim2.fromScale(1, 1)
		elseif skill.Key == "V" and (data.SkillRanks.V or 0) < 1 then
			s.name.Text = skill.Name
			s.name.TextColor3 = MUTED
			s.time.Text = "Learn (K)"
			s.time.TextSize = 11
			s.cd.Size = UDim2.fromScale(1, 1)
		else
			s.name.Text = skill.Name
			s.name.TextColor3 = skill.Color
			local remain = (skillReady[skill.Key] or 0) - now
			if remain > 0 then
				s.time.Text = ("%.1f"):format(remain)
				s.cd.Size = UDim2.fromScale(1, math.clamp(remain / (skill.Cooldown * (1 - Config.SkillRankCooldown * (data.SkillRanks[skill.Key] or 0)) * modOf("SkillCooldown")), 0, 1))
			else
				s.time.Text = ""
				s.cd.Size = UDim2.fromScale(1, 0)
			end
		end
	end
	local dashRemain = dashReady - now
	slots[5].time.Text = dashRemain > 0 and ("%.1f"):format(dashRemain) or ""
	slots[5].cd.Size = UDim2.fromScale(1, dashRemain > 0 and math.clamp(dashRemain / (Config.DashCooldown * modOf("DashCooldown")), 0, 1) or 0)
end)

local toggleSkillsWindow, togglePetsWindow

local function useSkill(key)
	if window.Visible or not data then
		return
	end
	for _, skill in ipairs(Config.Skills[data.Role] or {}) do
		if skill.Key == key then
			if data.Level < skill.Level then
				toast(skill.Name .. " unlocks at level " .. skill.Level)
				return
			end
			local rank = data.SkillRanks[key] or 0
			if key == "V" and rank < 1 then
				toast("Learn " .. skill.Name .. " in the skills window (K)")
				return
			end
			if (skillReady[key] or 0) > os.clock() then
				return
			end
			skillReady[key] = os.clock() + skill.Cooldown * (1 - Config.SkillRankCooldown * rank) * modOf("SkillCooldown")
			Remotes.UseSkill:FireServer(key, mouse.Hit.Position)
		end
	end
end

local function dash()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if window.Visible or not hrp or not hum or hum.Health <= 0 or os.clock() < dashReady then
		return
	end
	dashReady = os.clock() + Config.DashCooldown * modOf("DashCooldown")
	playAnim(char, ANIMS.Dash)
	Sfx.play("dash", { part = hrp })

	local dir = hum.MoveDirection
	if dir.Magnitude < 0.1 then
		dir = hrp.CFrame.LookVector
	end
	dir = Vector3.new(dir.X, 0, dir.Z)
	if dir.Magnitude < 0.01 then
		return
	end
	dir = dir.Unit

	Remotes:WaitForChild("DashRequest"):FireServer(dir)

	for i = 0, 3 do
		task.delay(i * 0.04, function()
			local g = Instance.new("Part")
			g.Anchored = true
			g.CanCollide = false
			g.CanQuery = false
			g.CanTouch = false
			g.Material = Enum.Material.Neon
			g.Color = ACCENT
			g.Transparency = 0.5
			g.Size = Vector3.new(2, 4.5, 1)
			g.CFrame = hrp.CFrame
			g.Parent = Workspace
			TweenService:Create(g, TweenInfo.new(0.35), { Transparency = 1 }):Play()
			Debris:AddItem(g, 0.4)
		end)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.Q then
		useSkill("Q")
	elseif k == Enum.KeyCode.F then
		useSkill("F")
	elseif k == Enum.KeyCode.R then
		useSkill("R")
	elseif k == Enum.KeyCode.V then
		useSkill("V")
	elseif k == Enum.KeyCode.K then
		toggleSkillsWindow()
	elseif k == Enum.KeyCode.P then
		togglePetsWindow()
	elseif k == Enum.KeyCode.M then
		Remotes.PetAction:FireServer("ToggleMount")
		Sfx.play("mount")
	elseif k == Enum.KeyCode.C then
		dash()
	end
end)

-- ===== SKILL EFFECTS =====
local function ring(pos, radius, color, duration)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.2
	p.Size = Vector3.new(0.4, 2, 2)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = Workspace
	TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.4, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(p, duration + 0.1)
end

Remotes.SkillFx.OnClientEvent:Connect(function(userId, kind, origin, finish, radius, color, skillName)
	playAnim(characterOf(userId), SKILL_ANIMS[skillName] or ANIMS[kind] or ANIMS.Self)
	swingTrail(characterOf(userId), 0.5)
	Sfx.skill(characterOf(userId), kind, skillName)
	local sk = SHAKES[skillName]
	if sk then
		shakeFor(userId, sk[1], sk[2], sk[3])
	end

	if player:GetAttribute("SkillFX3D") then
		-- volumetric version is drawn by SkillFX3D
	elseif kind == "Self" then
		task.delay(0.15, function()
			ring(origin, radius, color, 0.45)
			task.delay(0.1, function()
				ring(origin, radius * 0.6, color, 0.4)
			end)
		end)
	elseif kind == "Buff" then
		ring(origin + Vector3.new(0, 0.5, 0), radius, color, 0.5)
		task.delay(0.2, function()
			ring(origin + Vector3.new(0, 2.5, 0), radius * 0.7, color, 0.5)
		end)
	elseif kind == "Aim" then
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CanTouch = false
		ball.Material = Enum.Material.Neon
		ball.Color = color
		ball.Size = Vector3.one * math.max(2, radius * 0.5)
		ball.CFrame = CFrame.new(finish + Vector3.new(0, 45, 0))
		ball.Parent = Workspace
		local drop = TweenService:Create(ball, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = finish })
		task.delay(0.15, function()
			drop:Play()
		end)
		drop.Completed:Connect(function()
			ball:Destroy()
			ring(finish + Vector3.new(0, 0.3, 0), radius, color, 0.5)
			task.delay(0.08, function()
				ring(finish + Vector3.new(0, 0.3, 0), radius * 0.6, color, 0.4)
			end)
		end)
	elseif kind == "Line" then
		task.delay(0.12, function()
			local length = (finish - origin).Magnitude
			if length < 1 then
				return
			end
			local beam = Instance.new("Part")
			beam.Anchored = true
			beam.CanCollide = false
			beam.CanQuery = false
			beam.CanTouch = false
			beam.Material = Enum.Material.Neon
			beam.Color = color
			beam.Size = Vector3.new(1.4, 1.4, length)
			beam.CFrame = CFrame.lookAt(origin:Lerp(finish, 0.5), finish)
			beam.Parent = Workspace
			TweenService:Create(beam, TweenInfo.new(0.35), { Size = Vector3.new(0.15, 0.15, length), Transparency = 1 }):Play()
			Debris:AddItem(beam, 0.4)
		end)
	end
end)

-- ===== ZONES: banner, lighting, minimap, boss bar =====
local Lighting = game:GetService("Lighting")
local baseLight = { ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient, FogColor = Lighting.FogColor, FogEnd = Lighting.FogEnd }
local currentZoneId = "Village"

local bannerTitle = label(gui, { Text = "", Size = 36, Font = Enum.Font.GothamBlack, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 120), Size2 = UDim2.new(1, 0, 0, 44) })
local bannerSub = label(gui, { Text = "", Size = 16, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 162), Size2 = UDim2.new(1, 0, 0, 22), Color = MUTED })
bannerTitle.TextTransparency, bannerSub.TextTransparency = 1, 1
bannerTitle.TextStrokeTransparency, bannerSub.TextStrokeTransparency = 1, 1
local bannerToken = 0

local function showBanner(title, sub, color)
	bannerToken += 1
	local token = bannerToken
	bannerTitle.Text, bannerSub.Text = title, sub
	bannerTitle.TextColor3 = color or TEXT
	TweenService:Create(bannerTitle, TweenInfo.new(0.5), { TextTransparency = 0, TextStrokeTransparency = 0.4 }):Play()
	TweenService:Create(bannerSub, TweenInfo.new(0.5), { TextTransparency = 0, TextStrokeTransparency = 0.6 }):Play()
	task.delay(3, function()
		if bannerToken == token then
			TweenService:Create(bannerTitle, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			TweenService:Create(bannerSub, TweenInfo.new(0.8), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local lightToken = 0
local function blendLighting(target)
	lightToken += 1
	local token = lightToken
	task.spawn(function()
		local from = { ClockTime = Lighting.ClockTime, Ambient = Lighting.Ambient, FogColor = Lighting.FogColor, FogEnd = Lighting.FogEnd }
		local start = os.clock()
		while true do
			if lightToken ~= token then
				return
			end
			local a = math.clamp((os.clock() - start) / 2, 0, 1)
			Lighting.ClockTime = from.ClockTime + (target.ClockTime - from.ClockTime) * a
			Lighting.Ambient = from.Ambient:Lerp(target.Ambient, a)
			Lighting.FogColor = from.FogColor:Lerp(target.FogColor, a)
			Lighting.FogEnd = from.FogEnd + (target.FogEnd - from.FogEnd) * a
			if a >= 1 then
				return
			end
			task.wait()
		end
	end)
end

local function enterZone(zone)
	Sfx.zone(zone)
	if zone then
		currentZoneId = zone.Id
		showBanner(zone.Name, ("Level %d+"):format(zone.MinLevel), zone.Color)
		blendLighting(zone.Light)
	else
		currentZoneId = "Village"
		showBanner("Ascension Village", "Safe haven", Color3.fromRGB(255, 214, 90))
		blendLighting(baseLight)
	end
end

task.spawn(function()
	while true do
		task.wait(0.5)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local found = nil
			for _, zone in ipairs(Config.Zones) do
				local d = Vector3.new(hrp.Position.X - zone.Center.X, 0, hrp.Position.Z - zone.Center.Z).Magnitude
				if d < zone.Size / 2 + 20 then
					found = zone
					break
				end
			end
			local id = found and found.Id or "Village"
			if id ~= currentZoneId then
				enterZone(found)
			end
		end
	end
end)

-- minimap (rotates with the camera: up = where you look)
local MAP_RADIUS_STUDS, MAP_PX = 110, 150
local mapFrame = Instance.new("Frame")
mapFrame.Name = "Minimap"
mapFrame.AnchorPoint = Vector2.new(1, 0)
mapFrame.Position = UDim2.new(1, -14, 0, 14)
mapFrame.Size = UDim2.fromOffset(MAP_PX, MAP_PX)
mapFrame.BackgroundColor3 = PANEL
mapFrame.BackgroundTransparency = 0.15
mapFrame.BorderSizePixel = 0
mapFrame.ClipsDescendants = true
mapFrame.Parent = gui
corner(mapFrame, MAP_PX / 2)
local mapStroke = Instance.new("UIStroke")
mapStroke.Color = ACCENT
mapStroke.Thickness = 2
mapStroke.Parent = mapFrame
local mapName = label(gui, { Text = "", Size = 12, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 12, 1, -68), Size2 = UDim2.fromOffset(MAP_PX, 16), Color = MUTED })

local selfDot = Instance.new("Frame")
selfDot.AnchorPoint = Vector2.new(0.5, 0.5)
selfDot.Position = UDim2.fromScale(0.5, 0.5)
selfDot.Size = UDim2.fromOffset(8, 8)
selfDot.BackgroundColor3 = Color3.new(1, 1, 1)
selfDot.BorderSizePixel = 0
selfDot.ZIndex = 5
selfDot.Parent = mapFrame
corner(selfDot, 4)

local dotPool = {}
local function getDot(i)
	local d = dotPool[i]
	if not d then
		d = Instance.new("Frame")
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.BorderSizePixel = 0
		d.Parent = mapFrame
		corner(d, 4)
		dotPool[i] = d
	end
	return d
end

-- boss bar
local bossFrame = Instance.new("Frame")
bossFrame.AnchorPoint = Vector2.new(0.5, 1)
bossFrame.Position = UDim2.new(0.5, 0, 1, -190)
bossFrame.Size = UDim2.fromOffset(380, 38)
bossFrame.BackgroundColor3 = PANEL
bossFrame.BackgroundTransparency = 0.15
bossFrame.BorderSizePixel = 0
bossFrame.Visible = false
bossFrame.Parent = gui
corner(bossFrame, 8)
local bossName = label(bossFrame, { Text = "", Size = 14, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 2), Size2 = UDim2.new(1, 0, 0, 16), Color = Color3.fromRGB(255, 214, 90) })
local bossBack = Instance.new("Frame")
bossBack.Position = UDim2.new(0, 10, 0, 22)
bossBack.Size = UDim2.new(1, -20, 0, 10)
bossBack.BackgroundColor3 = Color3.fromRGB(45, 48, 60)
bossBack.BorderSizePixel = 0
bossBack.Parent = bossFrame
corner(bossBack, 5)
local bossFill = Instance.new("Frame")
bossFill.Size = UDim2.fromScale(1, 1)
bossFill.BackgroundColor3 = Color3.fromRGB(210, 60, 60)
bossFill.BorderSizePixel = 0
bossFill.Parent = bossBack
corner(bossFill, 5)

local enemiesFolder = Workspace:WaitForChild("Enemies")
task.spawn(function()
	while true do
		task.wait(0.1)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local cam = Workspace.CurrentCamera
		if hrp and cam then
			local look = cam.CFrame.LookVector
			local fwd = Vector3.new(look.X, 0, look.Z)
			if fwd.Magnitude < 0.01 then
				fwd = Vector3.new(0, 0, -1)
			end
			fwd = fwd.Unit
			local right = fwd:Cross(Vector3.yAxis)
			local scale = (MAP_PX / 2 - 6) / MAP_RADIUS_STUDS
			local used = 0

			local function plot(pos, color, size)
				local off = pos - hrp.Position
				local x, y = off:Dot(right) * scale, -off:Dot(fwd) * scale
				if x * x + y * y > (MAP_PX / 2 - 4) ^ 2 then
					return
				end
				used += 1
				local d = getDot(used)
				d.Visible = true
				d.BackgroundColor3 = color
				d.Size = UDim2.fromOffset(size, size)
				d.Position = UDim2.new(0.5, x, 0.5, y)
			end

			local bossModel, bossDist = nil, 90
			for _, m in ipairs(enemiesFolder:GetChildren()) do
				local r = m:FindFirstChild("HumanoidRootPart")
				local h = m:FindFirstChildOfClass("Humanoid")
				if r and h and h.Health > 0 then
					local isBoss = m:GetAttribute("Boss")
					plot(r.Position, isBoss and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(230, 70, 70), isBoss and 10 or 6)
					if isBoss then
						local dist = (r.Position - hrp.Position).Magnitude
						if dist < bossDist then
							bossModel, bossDist = m, dist
						end
					end
				end
			end
			local npcFolder = Workspace:FindFirstChild("NPCs")
			if npcFolder then
				for _, n in ipairs(npcFolder:GetChildren()) do
					local r = n:FindFirstChild("HumanoidRootPart")
					if r then
						plot(r.Position, Color3.fromRGB(255, 220, 90), 6)
					end
				end
			end
			local portalFolder = Workspace:FindFirstChild("Portals")
			if portalFolder then
				for _, p in ipairs(portalFolder:GetChildren()) do
					if p:IsA("BasePart") then
						plot(p.Position, p.Color, 7)
					end
				end
			end
			for i = used + 1, #dotPool do
				dotPool[i].Visible = false
			end

			if bossModel then
				local h = bossModel:FindFirstChildOfClass("Humanoid")
				if not bossFrame.Visible then
					Sfx.roar()
				end
				bossFrame.Visible = true
				bossName.Text = ("\u{2605} %s   Lv. %d   HP: %d / %d"):format(Config.EnemyDisplayNames[bossModel.Name] or bossModel.Name, bossModel:GetAttribute("Level") or 1, math.ceil(h.Health), math.ceil(h.MaxHealth))
				bossFill.Size = UDim2.fromScale(math.clamp(h.Health / h.MaxHealth, 0, 1), 1)
			else
				bossFrame.Visible = false
			end

			local z = Config.GetZone(currentZoneId)
			mapName.Text = z and z.Name or "Ascension Village"
		end
	end
end)

-- ===== ENEMY ANIMATION (walk cycle, attack swing, flinch, fade-out) =====
local enemyAnim = {}

local EA = {} -- enemy animation helpers (kept in one table to stay under the 200-local limit)
do
-- ===== ENEMY ANIMATION v2 =====
-- One controller for every enemy and pet. Gait is driven by distance travelled (no foot-skating), the body is
-- a spring-damped system (lean into acceleration, bank into turns, breathe, shift weight), attacks have real
-- anticipation -> strike -> follow-through -> recovery timed to the server's damage moment, hits knock the body
-- with a spring impulse, the head tracks its target, and death is a buckle-and-fall with a bounce.
-- Joint conventions: front is -Z, +pitch leans BACK, shoulder/hip +X rotation swings forward/up.
local PlayersSvc = game:GetService("Players")
local function newSpring(x) return { x = x or 0, v = 0 } end
local function stepSpring(sp, target, k, c, dt)
	sp.v += (k * (target - sp.x) - c * sp.v) * dt
	sp.x += sp.v * dt
end
local function smooth(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function damp(rate, dt) return 1 - math.exp(-rate * dt) end
local function lerp(a, b, t) return a + (b - a) * t end

local ROT_KINDS = { "sh", "hip", "quad", "neck", "tail", "rigid", "sway" }

local function newRig()
	local r = { seen = setmetatable({}, { __mode = "k" }) }
	for _, k in ipairs(ROT_KINDS) do r[k] = {} end
	return r
end

-- Collect every animatable joint. Models stream in piece by piece, so this runs repeatedly until stable.
local function scanRig(model, rig)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") and not rig.seen[d] then
			local n = string.lower(d.Name)
			local kind, e = nil, { m = d, c0 = d.C0, side = 1 }
			if n == "rshoulder" or n == "lshoulder" then
				kind, e.side = "sh", (n:sub(1, 1) == "r") and 1 or -1
			elseif n == "rhip" or n == "lhip" then
				kind, e.side = "hip", (n:sub(1, 1) == "r") and 1 or -1
			elseif n == "fl" or n == "fr" or n == "bl" or n == "br" then
				kind, e.side = "quad", (n:sub(2, 2) == "r") and 1 or -1
				e.front = n:sub(1, 1) == "f"
			elseif n:find("neck") then
				kind = "neck"
			elseif n:find("tail") then
				kind = "tail"
			elseif n == "rigid" then
				kind = "rigid"
			elseif d:GetAttribute("SwayF") then
				kind = "sway"
			end
			if kind then
				rig.seen[d] = true
				table.insert(rig[kind], e)
			end
		end
	end
end

-- Attack curve. t = seconds since the server started the attack; W = windup (server damage lands at t = W).
-- Returns raise (arm angle), lean (+back), twist, dip, lunge (+back), weight (how much it overrides the walk).
local function attackCurve(st, t)
	local W = st.atkW
	local heavy = st.heavy
	local S = heavy and 0.15 or 0.10
	local F = 0.14
	local R = heavy and 0.55 or 0.38
	if t < 0 or t > W + S + F + R then return nil end
	local peak = heavy and 3.0 or 2.5
	local low = heavy and 0.15 or 0.4
	if t < W then
		local u = t / W
		local e = 1 - (1 - u) ^ 2.2
		local quiver = heavy and math.sin(t * 38) * 0.05 * u or 0
		return peak * e + quiver, 0.28 * e, 0.3 * e, -0.10 * e, 0.15 * e, smooth(t / 0.1)
	elseif t < W + S then
		local u = (t - W) / S
		local e = u * u
		return lerp(peak, low, e), lerp(0.28, -0.38, e), lerp(0.3, -0.35, e), lerp(-0.10, -0.16, e), lerp(0.15, -0.55, e), 1
	elseif t < W + S + F then
		local u = (t - W - S) / F
		return low - 0.25 * math.sin(u * math.pi), -0.38, -0.35, -0.16, -0.55, 1
	end
	local u = smooth((t - W - S - F) / R)
	return lerp(low, 0, u), lerp(-0.38, 0, u), lerp(-0.35, 0, u), lerp(-0.16, 0, u), lerp(-0.55, 0, u), 1 - u
end

local function hurtImpulse(st, power, sign)
	st.hurtStart = os.clock()
	local s = st.scale
	st.pitch.v += 4.2 * power
	st.roll.v += 3.2 * power * sign
	st.yaw.v += 3.5 * power * -sign
	st.lift.v -= 1.6 * power * s
	st.kick.v += 9 * power
end

local function startDeath(model, st, now)
	st.dead = true
	st.deadStart = now
	st.fallSign = (st.seed > 5) and -1 or 1 -- most fall backwards (knocked), some pitch forward
	st.fadeParts = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(st.fadeParts, { p = p, t = p.Transparency })
		end
	end
	st.pitch.v += 2.5 * st.fallSign
end

local function animateEnemy(model, st, dt, now)
	local root = st.root
	local rig = st.rig
	local s = st.scale
	if now >= st.nextScan then
		scanRig(model, rig)
		st.nextScan = now + ((#rig.sh + #rig.hip + #rig.quad + #rig.rigid > 0) and 4 or 0.8)
	end

	-- ===== measured motion =====
	local vel = root.AssemblyLinearVelocity
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local speed = flat.Magnitude
	if speed < 0.4 then speed = 0 end
	local look = root.CFrame.LookVector
	local lookFlat = Vector3.new(look.X, 0, look.Z)
	local fwd = flat:Dot(look)
	st.acc += (((fwd - st.fwd) / dt) - st.acc) * damp(8, dt)
	st.fwd = fwd
	if st.lastLook and lookFlat.Magnitude > 0.01 then
		local ang = math.atan2(st.lastLook:Cross(lookFlat).Y, st.lastLook:Dot(lookFlat))
		st.yawRate += ((ang / dt) - st.yawRate) * damp(10, dt)
	end
	if lookFlat.Magnitude > 0.01 then st.lastLook = lookFlat.Unit end

	local state = model:GetAttribute("AIState") or "Idle"
	local t = now + st.seed

	-- ===== death: buckle, fall with gravity-like acceleration, bounce, fade =====
	if st.dead then
		local td = now - st.deadStart
		local FALL = 0.85
		local u = math.clamp(td / FALL, 0, 1)
		local ang = 1.5 * u * u * st.fallSign
		local bounce = 0
		if td > FALL then bounce = 0.09 * math.exp(-(td - FALL) * 7) * math.sin((td - FALL) * 22) * st.fallSign end
		local sink = -0.75 * s * u * u
		local B = CFrame.new(0, sink, 0) * CFrame.new(st.pivot) * CFrame.Angles(ang + bounce + st.pitch.x * (1 - u), st.yaw.x * (1 - u), st.roll.x * (1 - u)) * CFrame.new(-st.pivot)
		stepSpring(st.pitch, 0, 40, 10, dt); stepSpring(st.yaw, 0, 40, 10, dt); stepSpring(st.roll, 0, 40, 10, dt)
		stepSpring(st.kick, 1.0 * u, 60, 7, dt)
		local legFold = 1.0 * smooth(td / 0.45) * st.fallSign
		local armThrow = lerp(0.3, -0.5, u) + math.sin(td * 9) * 0.1 * (1 - u)
		for _, e in ipairs(rig.rigid) do e.m.C0 = B * e.c0 end
		for _, e in ipairs(rig.sh) do e.m.C0 = B * e.c0; e.m.Transform = CFrame.Angles(armThrow, 0, e.side * (0.2 + st.kick.x)) end
		for _, e in ipairs(rig.hip) do e.m.C0 = B * e.c0; e.m.Transform = CFrame.Angles(legFold * e.side * 0.6, 0, 0) end
		for _, e in ipairs(rig.quad) do e.m.C0 = B * e.c0; e.m.Transform = CFrame.Angles(legFold * 0.6 * (e.front and 1 or -1), 0, e.side * 0.35 * u) end
		for _, e in ipairs(rig.neck) do e.m.C0 = B * e.c0; e.m.Transform = CFrame.Angles(0.3 * u * st.fallSign, 0, 0) end
		for _, e in ipairs(rig.tail) do e.m.C0 = B * e.c0; e.m.Transform = CFrame.Angles(0, 0, 0) end
		for _, e in ipairs(rig.sway) do e.m.C0 = B * e.c0 end
		local k = smooth((td - 1.25) / 0.9)
		for _, f in ipairs(st.fadeParts) do
			if f.p.Parent then f.p.Transparency = f.t + (1 - f.t) * k end
		end
		st.hl.FillTransparency = 1
		return
	end

	-- ===== gait phase advances with DISTANCE travelled so feet match the ground speed =====
	st.gaitW += ((speed > 0.6 and 1 or 0) - st.gaitW) * damp(9, dt)
	st.gait += dt * math.clamp(speed * 2.4 / s, 0, 20)
	local amp = math.clamp(0.3 + speed / 18, 0.3, 0.85) * st.gaitW
	local sg = math.sin(st.gait)

	-- ===== spring targets: lean into acceleration, bank into turns, breathe, shift weight =====
	local breath = math.sin(t * 1.9)
	local pitchT = -math.clamp(st.fwd * 0.012, -0.1, 0.2) - math.clamp(st.acc * 0.004, -0.12, 0.12) + breath * 0.012
	local rollT = math.clamp(st.yawRate * speed * 0.01, -0.18, 0.18) + math.sin(t * 0.6) * 0.018 * (1 - st.gaitW) + sg * 0.035 * st.gaitW
	local yawT = sg * 0.09 * st.gaitW
	local liftT = math.abs(sg) * 0.07 * s * st.gaitW + breath * 0.015 * s

	-- ===== state-driven overlays =====
	local holdTarget, holdRaise = 0, 0
	local neckWobble = 0
	if state == "Stunned" or now - st.parryT < 0.5 then
		pitchT += 0.22
		neckWobble = math.sin(now * 9) * 0.25
		rollT += math.sin(now * 5) * 0.06
		holdTarget, holdRaise = 1, -0.2 + math.sin(now * 7) * 0.12
	elseif state == "BossAction" then
		holdTarget, holdRaise = 1, 2.1 + math.sin(now * 17) * 0.06
		pitchT += 0.1
	elseif state == "Evade" then
		pitchT -= 0.2
		liftT -= 0.08 * s
		rollT += math.sin(now * 12) * 0.08
	end
	st.hold += (holdTarget - st.hold) * damp(10, dt)

	-- attack / cast envelopes
	local aRaise, aLean, aTwist, aDip, aLunge, aW = 0, 0, 0, 0, 0, 0
	local lRaise = 0
	local r, l, tw, dp, lu, w = attackCurve(st, now - st.atkStart)
	if r then
		aRaise, aLean, aTwist, aDip, aLunge, aW = r, l, tw, dp * s, lu * s, w
		lRaise = attackCurve(st, now - st.atkStart - 0.035) or aRaise -- off-hand trails slightly
	end
	local cd = (now - st.castStart) / st.castDur
	if cd >= 0 and cd < 1.35 then
		if cd < 1 then
			local e = 1 - (1 - cd) ^ 2
			aRaise = 3.0 * e + math.sin(now * 40) * 0.05 * e
			lRaise = aRaise
			aLean, aDip, aW = 0.15 * e, 0.06 * s * e, math.max(aW, smooth(cd / 0.15))
			liftT += 0.35 * s * e
		else
			local u = smooth((cd - 1) / 0.35)
			aRaise = 0.1 -- slam: arms dropped, then the walk cycle takes back over as aW fades
			lRaise = aRaise
			aLean, aLunge, aW = -0.3 * (1 - u), -0.3 * s * (1 - u), 1 - u
		end
	end

	-- hurt flash
	local since = now - st.hurtStart
	st.hl.FillTransparency = since < 0.4 and (1 - 0.72 * math.exp(-since * 11)) or 1

	-- ===== springs =====
	stepSpring(st.pitch, pitchT, 90, 11, dt)
	stepSpring(st.roll, rollT, 90, 11, dt)
	stepSpring(st.yaw, yawT, 80, 10, dt)
	stepSpring(st.lift, liftT, 140, 14, dt)
	stepSpring(st.kick, 0, 80, 6.5, dt)

	-- ===== head tracking =====
	if now >= st.lookRefresh then
		st.lookRefresh = now + 0.2
		local uid = model:GetAttribute("TargetUserId")
		local plr = uid and PlayersSvc:GetPlayerByUserId(uid)
		local hrp = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		st.lookPos = hrp and hrp.Position or nil
		if not st.lookPos and now >= st.glanceAt then
			st.glanceAt = now + 2 + math.random() * 3
			st.glanceYaw = (math.random() - 0.5) * 1.0
		end
	end
	local lyT, lpT = 0, 0
	if st.lookPos then
		local rel = root.CFrame:PointToObjectSpace(st.lookPos)
		if rel.Magnitude < 60 then
			lyT = math.clamp(math.atan2(-rel.X, -rel.Z), -0.9, 0.9)
			lpT = math.clamp(math.atan2(rel.Y + 1, math.max(Vector3.new(rel.X, 0, rel.Z).Magnitude, 1)), -0.4, 0.4)
		end
	else
		lyT = st.glanceYaw
	end
	stepSpring(st.lookYaw, lyT, 60, 9, dt)
	stepSpring(st.lookPitch, lpT, 60, 9, dt)

	-- ===== final body transform (pivot at the hips; legs stay planted) =====
	local pitch = st.pitch.x + aLean
	local B = CFrame.new(0, st.lift.x + aDip, aLunge + 0) * CFrame.new(st.pivot) * CFrame.Angles(pitch, st.yaw.x + aTwist, st.roll.x) * CFrame.new(-st.pivot)
	local kick = st.kick.x

	if st.flyer then
		-- bats: asymmetric wing beat (fast down-stroke), hover bob, nose-down when travelling
		local p = now * (13 + speed * 0.4) + st.seed
		local flap = math.sin(p) + 0.3 * math.sin(2 * p + 0.6)
		local hover = math.sin(now * 3.1 + st.seed) * 0.18 * s
		B = CFrame.new(0, hover, 0) * CFrame.new(st.pivot) * CFrame.Angles(-math.clamp(speed * 0.02, 0, 0.3) + st.pitch.x, st.yaw.x, st.roll.x) * CFrame.new(-st.pivot)
		for _, e in ipairs(rig.sh) do e.m.C0 = B * e.c0; e.m.Transform = CFrame.Angles(0, 0, e.side * (0.9 + flap * 0.8)) end
		for _, e in ipairs(rig.hip) do e.m.C0 = B * e.c0; e.m.Transform = CFrame.Angles(0.3, 0, 0) end
	else
		for _, e in ipairs(rig.sh) do
			local walk = -e.side * sg * amp * 0.8 + math.sin(t * 1.8) * 0.05 * (1 - st.gaitW)
			local raise = (e.side == 1) and aRaise or lRaise
			local a = lerp(walk, raise, aW)
			a = lerp(a, holdRaise, st.hold)
			e.m.C0 = B * e.c0
			e.m.Transform = CFrame.Angles(a, 0, e.side * (0.08 + kick + 0.15 * aW))
		end
		for _, e in ipairs(rig.hip) do
			e.m.C0 = e.c0
			e.m.Transform = CFrame.Angles(e.side * sg * amp, 0, 0)
		end
	end

	-- quadrupeds trot: diagonal pairs move together
	for _, e in ipairs(rig.quad) do
		local off = ((e.front and e.side < 0) or (not e.front and e.side > 0)) and 0 or math.pi
		e.m.C0 = e.c0
		e.m.Transform = CFrame.Angles(math.sin(st.gait + off) * amp * 0.9, 0, 0)
	end

	for _, e in ipairs(rig.rigid) do e.m.C0 = B * e.c0 end
	for _, e in ipairs(rig.neck) do
		e.m.C0 = B * e.c0
		-- the head stays more level than the body (stabilisation) and looks where it wants to
		e.m.Transform = CFrame.Angles(-st.lookPitch.x + pitch * 0.5 + math.sin(t * 1.6) * 0.03, st.lookYaw.x + neckWobble - (st.yaw.x + aTwist) * 0.5, -st.roll.x * 0.5)
	end
	for _, e in ipairs(rig.tail) do
		local wag = math.sin(now * 3.2 + st.seed) * (0.3 + speed * 0.015) - st.yawRate * 0.06
		e.m.C0 = B * e.c0
		e.m.Transform = CFrame.Angles(-pitch * 0.7, wag, wag * 0.25)
	end
	for _, e in ipairs(rig.sway) do
		local d = e.m
		local wv = math.sin(now * (d:GetAttribute("SwayF") or 1) + (d:GetAttribute("SwayPhase") or 0))
		d.C0 = B * e.c0
		d.Transform = CFrame.Angles((d:GetAttribute("SwayX") or 0) * wv, (d:GetAttribute("SwayY") or 0) * wv, (d:GetAttribute("SwayZ") or 0) * wv)
	end
end

EA.newRig, EA.newSpring, EA.hurtImpulse, EA.startDeath, EA.animate = newRig, newSpring, hurtImpulse, startDeath, animateEnemy
end

local function setupEnemyOnce(model)
	if enemyAnim[model] then
		return true
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	local hum = model:WaitForChild("Humanoid", 5)
	if not root or not hum then
		return
	end
	local hl = Instance.new("Highlight")
	hl.FillColor = Color3.new(1, 1, 1)
	hl.FillTransparency = 1
	hl.OutlineTransparency = 1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model

	local sc = math.max(root.Size.Y / 2, 0.5)
	local st = {
		root = root, hum = hum, hl = hl, rig = EA.newRig(), scale = sc,
		pivot = Vector3.new(0, -root.Size.Y * 0.4, 0),
		seed = math.random() * 10,
		gait = math.random() * 6, gaitW = 0, fwd = 0, acc = 0, yawRate = 0, hold = 0,
		pitch = EA.newSpring(), roll = EA.newSpring(), yaw = EA.newSpring(), lift = EA.newSpring(), kick = EA.newSpring(),
		lookYaw = EA.newSpring(), lookPitch = EA.newSpring(), lookRefresh = 0, glanceAt = 0, glanceYaw = 0,
		atkStart = -10, atkW = 0.22, heavy = false, hurtStart = -10, parryT = -10,
		castStart = -10, castDur = 1, nextScan = 0, accDt = 0, tick = 0,
		lastHealth = hum.Health, dead = false, deadStart = 0,
		flyer = model.Name == "Bat",
	}
	enemyAnim[model] = st

	model:GetAttributeChangedSignal("Cast"):Connect(function()
		st.castStart = os.clock()
		st.castDur = math.max(0.3, model:GetAttribute("CastDur") or 1)
		Sfx.roar()
	end)
	model:GetAttributeChangedSignal("AtkT"):Connect(function()
		st.atkStart = os.clock()
		-- the server applies damage at AttackWindup; make the strike land on that exact moment
		local w = (model:GetAttribute("AttackWindup") or 0) - (model:GetAttribute("AtkT") or 0)
		st.atkW = (w > 0.05 and w < 1.2) and w or 0.22
		st.heavy = model:GetAttribute("AttackPattern") == "Heavy"
		Sfx.enemyAttack(model, st.root)
	end)
	model:GetAttributeChangedSignal("ParriedAt"):Connect(function()
		st.parryT = os.clock()
		EA.hurtImpulse(st, 1.3, 1)
	end)
	hum.HealthChanged:Connect(function(h)
		if h < st.lastHealth and h > 0 then
			local dmg = st.lastHealth - h
			EA.hurtImpulse(st, math.clamp(dmg / math.max(hum.MaxHealth, 1) * 8, 0.5, 1.6), math.random() < 0.5 and -1 or 1)
			Sfx.hit(model, st.root)
			Fx.damage(st.root, dmg, st.hum.MaxHealth)
		end
		st.lastHealth = h
	end)
	hum.Died:Connect(function()
		EA.startDeath(model, st, os.clock())
		Sfx.death(model, st.root)
	end)
	return true
end

-- Streaming loads far-away models piece by piece, so keep retrying until all the joints exist.
local function setupEnemy(model)
	for _ = 1, 20 do
		if not model.Parent or setupEnemyOnce(model) then
			return
		end
		task.wait(1.5)
	end
end

for _, m in ipairs(enemiesFolder:GetChildren()) do
	task.spawn(setupEnemy, m)
end
task.spawn(function()
	local petsFolder = Workspace:WaitForChild("Pets", 15)
	if petsFolder then
		for _, m in ipairs(petsFolder:GetChildren()) do
			task.spawn(setupEnemy, m)
		end
		petsFolder.ChildAdded:Connect(function(m)
			task.spawn(setupEnemy, m)
		end)
	end
end)
enemiesFolder.ChildAdded:Connect(function(m)
	task.spawn(setupEnemy, m)
end)

RunSvc.RenderStepped:Connect(function(dt)
	local now = os.clock()
	local cam = Workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for model, st in pairs(enemyAnim) do
		if not model.Parent then
			enemyAnim[model] = nil
		elseif not st.root.Parent then
			enemyAnim[model] = nil
		else
			local d = camPos and (camPos - st.root.Position).Magnitude or 0
			st.accDt += dt
			st.tick += 1
			-- level of detail: full rate near the camera, half rate mid-range, frozen far away
			if d < 280 and (d < 110 or st.tick % 2 == 0 or st.dead) then
				local step = math.min(st.accDt, 1 / 20)
				st.accDt = 0
				local ok, err = pcall(EA.animate, model, st, step, now)
				if not ok and not st.warned then
					st.warned = true
					warn("[Ascension] enemy animation error: " .. tostring(err))
				end
			elseif d >= 280 then
				st.accDt = 0
			end
		end
	end
end)


-- ===== PLAYER LOCOMOTION v2 =====
-- Replaces the fixed-cadence run cycle (which slid the feet and only existed for YOU with a weapon equipped)
-- with one biomechanical model used for every R15 player, with or without a weapon:
--   * gait phase advances with DISTANCE covered, so strides match ground speed at any speed (no foot skating)
--   * walk -> run -> sprint is one continuous curve (stride length, hip/knee/elbow flexion, lean, bounce)
--   * pelvis drops and rolls, torso counter-rotates against the pelvis, head stays level (stabilised)
--   * lean into acceleration, lean back when braking, bank into turns, lean with the slope under you
--   * idle: breathing, weight shift, relaxed asymmetric arms, head looks where the camera looks
--   * air: lead-leg leap, arms up on the way up and spread on the way down, legs extend for the landing
--   * landing: knees and hips absorb the impact (feet stay planted), depth scales with fall speed, then recover
--   * a held weapon's stance is blended in so a sword arm stays ready while the other arm swings
-- Returns true when it wrote the joints this frame (false = leave the joints to the default animator).
local PL = {}
do
	local function newSp() return { x = 0, v = 0 } end
	local function stepSp(s, target, k, c, dt)
		s.v += (k * (target - s.x) - c * s.v) * dt
		s.x += s.v * dt
	end
	local function sm(u)
		u = math.clamp(u, 0, 1)
		return u * u * (3 - 2 * u)
	end
	local function damp(rate, dt) return 1 - math.exp(-rate * dt) end
	local function lerp(a, b, t) return a + (b - a) * t end
	local TAU = math.pi * 2

	local groundRay = RaycastParams.new()
	groundRay.FilterType = Enum.RaycastFilterType.Exclude
	groundRay.IgnoreWater = true
	groundRay.RespectCanCollide = true

	local KEYS = { "RT", "W", "N", "RS", "LS", "RE", "LE", "RW", "LW", "RH", "LH", "RK", "LK" }

	local function state(j, seed)
		local st = j.pl
		if not st then
			st = {
				phase = 0, mw = 0, a = 0, air = 0, airT = 0, fallV = 0, wasAir = false, lead = 1,
				fwd = 0, acc = 0, yawRate = 0, lastLook = nil, seed = seed % 10,
				pitch = newSp(), roll = newSp(), crouch = newSp(), slope = newSp(),
				lookYaw = newSp(), lookPitch = newSp(), strafe = newSp(), yawTw = newSp(),
				pose = {},
			}
			for _, k in ipairs(KEYS) do st.pose[k] = { x = 0, y = 0, z = 0, dy = 0 } end
			j.pl = st
		end
		return st
	end

	function PL.update(plr, char, j, dt, now, stance, hw)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health <= 0 or hum.Sit then return false end
		if char:GetAttribute("Mounted") or char:GetAttribute("Flying") then return false end
		for _, k in ipairs(KEYS) do
			if not j.m[k] then return false end
		end
		local hs = hum:GetState()
		if hs == Enum.HumanoidStateType.Climbing or hs == Enum.HumanoidStateType.Swimming
			or hs == Enum.HumanoidStateType.Ragdoll or hs == Enum.HumanoidStateType.FallingDown
			or hs == Enum.HumanoidStateType.PlatformStanding or hs == Enum.HumanoidStateType.Seated then
			return false
		end
		local isMe = plr == player
		local cam = Workspace.CurrentCamera
		if not isMe and cam and (cam.CFrame.Position - root.Position).Magnitude > 140 then return false end -- far away: default animator

		dt = math.min(dt, 1 / 20)
		local st = state(j, plr.UserId)
		local t = now + st.seed

		-- ===== measure =====
		local vel = root.AssemblyLinearVelocity
		local flat = Vector3.new(vel.X, 0, vel.Z)
		local speed = flat.Magnitude
		if speed < 0.5 then speed = 0 end
		local look = root.CFrame.LookVector
		local fwd = flat:Dot(look)
		local lateral = flat:Dot(root.CFrame.RightVector)
		st.acc += (((fwd - st.fwd) / dt) - st.acc) * damp(7, dt)
		st.fwd = fwd
		local lookFlat = Vector3.new(look.X, 0, look.Z)
		if st.lastLook and lookFlat.Magnitude > 0.01 then
			local ang = math.atan2(st.lastLook:Cross(lookFlat).Y, st.lastLook:Dot(lookFlat))
			st.yawRate += ((ang / dt) - st.yawRate) * damp(9, dt)
		end
		if lookFlat.Magnitude > 0.01 then st.lastLook = lookFlat.Unit end

		-- one short ray down serves two jobs: is there ground under the feet (works for remote players too, where
		-- Humanoid.FloorMaterial is not reliable), and what is the ground's slope
		groundRay.FilterDescendantsInstances = { char }
		local reach = hum.HipHeight + root.Size.Y / 2 + 1.6
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), groundRay)
		local inAir = hit == nil
		st.airT = inAir and (st.airT + dt) or 0
		local airborne = inAir and st.airT > 0.09 -- debounce: stepping off a kerb is not a fall
		st.air += ((airborne and 1 or 0) - st.air) * damp(16, dt)
		if airborne then
			st.fallV = math.max(st.fallV, -vel.Y)
			if not st.wasAir then st.lead = (math.sin(st.phase) >= 0) and 1 or -1 end -- the leg that was leading keeps leading
		elseif st.wasAir then
			-- landing: depth scales with fall speed; the crouch spring then recovers
			local depth = sm((st.fallV - 16) / 60)
			if depth > 0.04 then st.crouch.x = math.max(st.crouch.x, 0.18 + 0.82 * depth) end
			if isMe then player:SetAttribute("PlayerLandDepth", depth) end
			-- hard landings kick up a ring of dust at the feet
			if depth > 0.25 and hit then
				local puff = Instance.new("Part")
				puff.Anchored, puff.CanCollide, puff.CanQuery, puff.CanTouch, puff.CastShadow = true, false, false, false, false
				puff.Transparency = 1
				puff.Size = Vector3.new(2, 0.2, 2)
				puff.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.15, 0))
				local em = Instance.new("ParticleEmitter")
				em.Texture = "rbxasset://textures/particles/smoke_main.dds"
				local ground = hit.Instance:IsA("Terrain") and Color3.fromRGB(150, 140, 120) or hit.Instance.Color
				em.Color = ColorSequence.new(ground:Lerp(Color3.fromRGB(190, 180, 165), 0.6))
				em.Lifetime = NumberRange.new(0.5, 0.9)
				em.Speed = NumberRange.new(5, 9 + 6 * depth)
				em.SpreadAngle = Vector2.new(85, 85)
				em.EmissionDirection = Enum.NormalId.Top
				em.Acceleration = Vector3.new(0, 1.5, 0)
				em.Drag = 3
				em.Rate = 0
				em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2 + depth * 1.5) })
				em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
				em.Parent = puff
				puff.Parent = Workspace
				em:Emit(6 + math.floor(depth * 12))
				game:GetService("Debris"):AddItem(puff, 1.2)
			end
			st.fallV = 0
		end
		st.wasAir = airborne

		-- ===== slope under the player =====
		local slopeT = 0
		if hit and not airborne then
			local nl = root.CFrame:VectorToObjectSpace(hit.Normal)
			slopeT = math.clamp(math.atan2(nl.Z, nl.Y), -0.7, 0.7) -- + = uphill in front of you
		end
		stepSp(st.slope, slopeT, 60, 12, dt)

		-- ===== gait =====
		local a = sm((speed - 2) / 22) -- 0 = amble, 1 = full sprint
		st.a += (a - st.a) * damp(6, dt)
		a = st.a
		st.mw += (((speed > 0.8 and not airborne) and 1 or 0) - st.mw) * damp(11, dt)
		local mw = st.mw
		local idleW = (1 - mw) * (1 - st.air)
		local slopeShorten = 1 - math.clamp(math.abs(st.slope.x), 0, 0.5) * 0.35
		local cycleLen = math.clamp(4.5 + speed * 0.28, 5, 11.5) * slopeShorten -- studs per full stride cycle
		local dir = fwd >= -0.5 and 1 or -0.8 -- backpedal plays the cycle reversed and a bit slower
		if not airborne then st.phase = (st.phase + dt * speed * dir / cycleLen * TAU) % TAU end
		local ph = st.phase
		local s, c = math.sin(ph), math.cos(ph)

		local hipAmp = lerp(0.42, 0.98, a) * mw
		local kneeSw = lerp(0.55, 1.55, a) * mw
		local k0 = lerp(0.05, 0.34, a) * mw
		local armAmp = lerp(0.38, 1.1, a) * mw
		local elbow0 = lerp(0.14, 1.25, a) * mw
		local leanT = lerp(0.03, 0.30, a) * mw
		local bobAmp = lerp(0.014, 0.085, a) * mw
		local yawAmp = lerp(0.05, 0.15, a) * mw

		-- ===== body springs: lean to acceleration, bank into turns, slope =====
		local pitchT = leanT + math.clamp(st.acc * 0.0065, -0.2, 0.22) + st.slope.x * 0.7 * mw -- + = leaning FORWARD here
		local rollT = math.clamp(st.yawRate * speed * 0.0016, -0.17, 0.17) * mw + math.sin(t * 0.33) * 0.022 * idleW
		stepSp(st.pitch, pitchT, 85, 11, dt)
		stepSp(st.roll, rollT, 85, 11, dt)
		stepSp(st.crouch, 0, 72, 10.5, dt) -- landing recovery
		stepSp(st.strafe, math.clamp(lateral * 0.012, -0.15, 0.15), 70, 10, dt)

		-- ===== camera-driven head look (you) / idle glances (others) =====
		local lyT, lpT = 0, 0
		if isMe and cam then
			local rel = root.CFrame:VectorToObjectSpace(cam.CFrame.LookVector)
			lyT = math.clamp(math.atan2(-rel.X, -rel.Z) * 0.55, -0.9, 0.9)
			lpT = math.clamp(math.asin(math.clamp(rel.Y, -1, 1)) * 0.5, -0.5, 0.5)
		else
			lyT = (math.sin(t * 0.37) * 0.12 + math.sin(t * 0.93) * 0.05) * idleW
		end
		stepSp(st.lookYaw, lyT, 55, 9, dt)
		stepSp(st.lookPitch, lpT, 55, 9, dt)

		-- ===== assemble the pose =====
		local p = st.pose
		for _, k in ipairs(KEYS) do
			local e = p[k]
			e.x, e.y, e.z, e.dy = 0, 0, 0, 0
		end
		local leanF = st.pitch.x -- + forward
		local bob = bobAmp * math.cos(2 * ph)
		local pelvisYaw = -yawAmp * s
		local pelvisRoll = lerp(0.02, 0.05, a) * mw * s + st.roll.x

		-- legs
		local hipR = -s * hipAmp
		local hipL = s * hipAmp
		local kneeR = -(k0 + kneeSw * math.max(0, -c) ^ 1.4)
		local kneeL = -(k0 + kneeSw * math.max(0, c) ^ 1.4)
		-- idle: the relaxed leg softens, standing weight shifts
		local shift = math.sin(t * 0.33)
		kneeR += -0.05 * (0.5 + 0.5 * shift) * idleW
		kneeL += -0.05 * (0.5 - 0.5 * shift) * idleW
		p.RH.x, p.LH.x, p.RK.x, p.LK.x = hipR, hipL, kneeR, kneeL

		-- arms (swing opposite the legs; elbows flex more as you speed up)
		local armOff = -0.08 * mw + (-0.04) * idleW
		local breath = math.sin(t * 1.75)
		p.RS.x = s * armAmp + armOff + breath * 0.012 * idleW
		p.LS.x = -s * armAmp + armOff + breath * 0.012 * idleW
		p.RS.z = 0.05 * idleW + 0.06 * a * mw
		p.LS.z = -0.05 * idleW - 0.06 * a * mw
		p.RE.x = elbow0 + 0.3 * a * math.max(0, s) + 0.2 * idleW
		p.LE.x = elbow0 + 0.3 * a * math.max(0, -s) + 0.13 * idleW
		p.RW.x = 0.12 * s * a * mw
		p.LW.x = -0.12 * s * a * mw

		-- torso: counter-rotates the pelvis; breathes; leans
		p.W.y = (yawAmp * 1.8) * s
		p.W.x = -leanF * 0.65 + breath * 0.016 * idleW
		p.W.z = -pelvisRoll * 0.6
		p.RT.dy = bob
		p.RT.x = -leanF * 0.35
		p.RT.y = pelvisYaw
		p.RT.z = pelvisRoll + st.strafe.x * 0.5

		-- head: stays level (cancels torso lean and roll), then looks
		p.N.x = leanF * 0.5 + st.lookPitch.x + math.sin(t * 1.1) * 0.012 * idleW
		p.N.y = st.lookYaw.x - (pelvisYaw + p.W.y) * 0.5
		p.N.z = -(pelvisRoll) * 0.6

		-- ===== air pose =====
		local air = st.air
		if air > 0.01 then
			local rising = sm(vel.Y / 30)
			local fall = sm(-vel.Y / 55)
			local hSpd = sm(speed / 14)
			local lead = st.lead
			local function mix(e, x, y, z, dy)
				e.x = lerp(e.x, x or e.x, air)
				if y then e.y = lerp(e.y, y, air) end
				if z then e.z = lerp(e.z, z, air) end
				if dy then e.dy = lerp(e.dy, dy, air) end
			end
			-- legs: leaping stride when moving, tucked when standing; extend as the ground approaches
			local reach = fall * 0.5
			local hLead = lerp(0.3, 0.85, hSpd) * (1 - reach * 0.4)
			local hTrail = lerp(0.3, -0.45, hSpd) * (1 - reach)
			local kLead = lerp(-0.5, -0.95, hSpd) * (1 - reach * 0.7)
			local kTrail = lerp(-0.55, -0.55, hSpd) * (1 - reach * 0.6) - 0.15
			mix(p.RH, lead > 0 and hLead or hTrail)
			mix(p.LH, lead > 0 and hTrail or hLead)
			mix(p.RK, lead > 0 and kLead or kTrail)
			mix(p.LK, lead > 0 and kTrail or kLead)
			-- arms: drive up on the way up, spread out on the way down
			local armX = lerp(0.35, 1.5, rising) * (1 - fall) + 0.25 * fall
			mix(p.RS, armX * (lead > 0 and -0.3 or 1) + 0.2, nil, 0.1 + 0.95 * fall)
			mix(p.LS, armX * (lead > 0 and 1 or -0.3) + 0.2, nil, -(0.1 + 0.95 * fall))
			mix(p.RE, 0.55 - 0.25 * fall)
			mix(p.LE, 0.55 - 0.25 * fall)
			mix(p.W, -0.04)
			mix(p.RT, nil, 0, 0)
			p.RT.x = lerp(p.RT.x, -0.05 - 0.08 * hSpd, air)
			p.RT.z = lerp(p.RT.z, 0, air)
			p.N.x = lerp(p.N.x, st.lookPitch.x - 0.05 + 0.1 * fall, air)
		end

		-- ===== landing / crouch: pelvis drops and the knees + hips absorb it so the feet stay planted =====
		local cr = math.clamp(st.crouch.x, 0, 1)
		if math.abs(cr) > 0.003 then
			local drop = cr * 1.15 -- studs the pelvis sinks
			local kappa = 2 * math.acos(math.clamp(1 - drop / 2.2, -1, 1))
			p.RT.dy -= drop
			p.RH.x += kappa * 0.5
			p.LH.x += kappa * 0.5
			p.RK.x -= kappa
			p.LK.x -= kappa
			p.W.x -= cr * 0.28 -- chest drops forward over the knees
			p.N.x += cr * 0.22
			local armSwing = cr * 0.55
			p.RS.x += armSwing
			p.LS.x += armSwing
			p.RE.x += cr * 0.3
			p.LE.x += cr * 0.3
		end

		-- ===== held-weapon stance (the weapon arm stays ready; the free arm keeps swinging) =====
		if stance and hw then
			local w = (j.sw or 1) * lerp(0.8, 0.5, a * mw)
			for key, ang in pairs(stance) do
				local e = p[key]
				if e then
					e.x = e.x + ((ang.x or 0) - e.x) * w
					e.y = e.y + ((ang.y or 0) - e.y) * w
					e.z = e.z + ((ang.z or 0) - e.z) * w
				end
			end
		end

		-- ===== write =====
		local m = j.m
		for _, k in ipairs(KEYS) do
			local e = p[k]
			local cf = CFrame.Angles(e.x, e.y, e.z)
			if k == "RT" then cf = CFrame.new(0, e.dy, 0) * cf end
			m[k].Transform = cf
		end
		j.runWeight = 0
		return true
	end
end


local plWarned = false
function PL.safe(...)
	local ok, res = pcall(PL.update, ...)
	if not ok then
		if not plWarned then
			plWarned = true
			warn("[Ascension] player locomotion error: " .. tostring(res))
		end
		return false
	end
	return res
end

-- ===== HELD WEAPON: ready stance, draw on equip, idle flourish, glow pulse =====
UI.RunTuning = {
 Walk = {Lean=3, Arm=20, Hip=25, Knee=20, Bob=.03, Cadence=1.5, Blend=.18},
 Run = {Lean=10, Arm=38, Hip=42, Knee=45, Bob=.07, Cadence=2.2, Blend=.15},
 Sprint = {Lean=18, Arm=52, Hip=55, Knee=65, Bob=.11, Cadence=2.8, Blend=.12},
}
function UI.heroicRun(j, char, dt)
 local hum = j.hum
 if not hum then hum=char:FindFirstChildOfClass("Humanoid"); j.hum=hum end
 if not hum or hum.Health<=0 or hum.FloorMaterial==Enum.Material.Air or hum.Sit or char:GetAttribute("Mounted") or player:GetAttribute("CurrentEmote") then j.runWeight=0; return false end
 local move=hum.MoveDirection.Magnitude
 local v=char:FindFirstChild("HumanoidRootPart")
 local speed=v and Vector3.new(v.AssemblyLinearVelocity.X,0,v.AssemblyLinearVelocity.Z).Magnitude or 0
 local t=player:GetAttribute("Sprinting") and UI.RunTuning.Sprint or (speed<8 and UI.RunTuning.Walk or UI.RunTuning.Run)
 local a=1-math.exp(-dt*3/t.Blend)
 j.runWeight=(j.runWeight or 0)+((move>.05 and speed>.5 and 1 or 0)-(j.runWeight or 0))*a
 if j.runWeight<.015 then j.runWeight=0; return false end
 j.runLean=(j.runLean or 0)+(t.Lean-(j.runLean or 0))*a
 j.runArm=(j.runArm or 0)+(t.Arm-(j.runArm or 0))*a
 j.runHip=(j.runHip or 0)+(t.Hip-(j.runHip or 0))*a
 j.runKnee=(j.runKnee or 0)+(t.Knee-(j.runKnee or 0))*a
 j.runBob=(j.runBob or 0)+(t.Bob-(j.runBob or 0))*a
 j.runHz=(j.runHz or t.Cadence)+(t.Cadence-(j.runHz or t.Cadence))*a
 j.runPhase=((j.runPhase or 0)+dt*j.runHz*2*math.pi)%(2*math.pi)
 local s=math.sin(j.runPhase); local w=j.runWeight
 local lean=math.rad(j.runLean)*w; local arm=math.rad(j.runArm)*w; local hip=math.rad(j.runHip)*w; local knee=math.rad(j.runKnee)*w
 j.m.RT.Transform=j.m.RT.Transform:Lerp(CFrame.new(0,j.runBob*math.cos(j.runPhase*2),0)*CFrame.Angles(-lean*.35,0,0),w)
 j.m.W.Transform=j.m.W.Transform:Lerp(CFrame.Angles(-lean*.65,s*.08,0),w)
 j.m.N.Transform=j.m.N.Transform:Lerp(CFrame.Angles(lean*.45,0,0),w)
 j.m.RS.Transform=j.m.RS.Transform:Lerp(CFrame.Angles(s*arm-.18,0,0),w)
 j.m.LS.Transform=j.m.LS.Transform:Lerp(CFrame.Angles(-s*arm-.18,0,0),w)
 j.m.RE.Transform=j.m.RE.Transform:Lerp(CFrame.Angles(.6+math.max(0,-s)*.35,0,0),w)
 j.m.LE.Transform=j.m.LE.Transform:Lerp(CFrame.Angles(.6+math.max(0,s)*.35,0,0),w)
 j.m.RH.Transform=j.m.RH.Transform:Lerp(CFrame.Angles(-s*hip,0,0),w)
 j.m.LH.Transform=j.m.LH.Transform:Lerp(CFrame.Angles(s*hip,0,0),w)
 j.m.RK.Transform=j.m.RK.Transform:Lerp(CFrame.Angles(-math.max(0,s)*knee,0,0),w)
 j.m.LK.Transform=j.m.LK.Transform:Lerp(CFrame.Angles(-math.max(0,-s)*knee,0,0),w)
 return true
end
player.CharacterRemoving:Connect(function(char) jointCache[char]=nil end)
local STANCE = {
	Melee = { RS = { x = 0.55 }, RE = { x = 0.9 }, RW = { x = -0.2 }, LS = { x = 0.25 }, LE = { x = 0.5 }, W = { y = 0.15 } },
	Ranged = { LS = { x = 0.5 }, LE = { x = 0.2 }, LW = { x = 0.1 }, W = { y = 0.1 } },
	Magic = { RS = { x = 0.35 }, RE = { x = 0.5 }, RW = { x = 0.3 }, W = { y = -0.08 } },
}
-- Anime reference movement: sword trails behind the shoulder in a crouched sprint.
-- This replaces only the local cosmetic joint poses, not character movement or server speed.
STANCE.WoodenReference={
 RS={x=.96,z=-.15},RE={x=.70},RW={z=.10},
 LS={x=.55,z=.12},LE={x=.66},W={x=-.16,y=-.10},N={x=.07},
 RH={x=.15},LH={x=-.11},RK={x=-.32},LK={x=-.32},
}
STANCE.VoidReference={
 RS={x=-.56,z=-.42},RE={x=.52},RW={z=-.42},
 LS={x=.48,z=.22},LE={x=.75},W={x=-.20,y=.13},N={x=.12},
 RH={x=.12},LH={x=-.15},RK={x=-.38},LK={x=-.32},
}
STANCE.VoidRunState=setmetatable({}, {__mode="k"})
STANCE.VoidRunner=function(plr,char,j,now)
 local held=char:FindFirstChild("HeldWeapon")
 local skin=held and held:GetAttribute("SwordReferenceSkin")
 local combat=held and held:GetAttribute("SwordCombatFamily")
 local active=skin=="Void" or (not skin or skin=="") and combat=="Abyssal"
 local root=char:FindFirstChild("HumanoidRootPart")
 local hum=char:FindFirstChildOfClass("Humanoid")
 local speed=root and Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude or 0
 local moving=active and hum and hum.Health>0 and speed>5 and not hum.Sit and not char:GetAttribute("Mounted")
 if not moving then
  if STANCE.VoidRunState[char] then
   STANCE.VoidRunState[char]=nil
   if j.m.RT then j.m.RT.Transform=CFrame.identity end
   if plr==player then player:SetAttribute("VoidSwordRunActive",false) end
  end
  return false
 end
 if not STANCE.VoidRunState[char] then
  STANCE.VoidRunState[char]=true
  if plr==player then player:SetAttribute("VoidSwordRunActive",true) end
 end
 local a=math.clamp(speed/17,0,1)
 local cycle=now*(7.5+math.min(speed,28)*.29)
 local stride=math.sin(cycle)
 local bounce=.035*math.sin(cycle*2)
 j.m.W.Transform=CFrame.Angles(-.36*a,.10*stride*a,.06*math.cos(cycle)*a)
 j.m.N.Transform=CFrame.Angles(.17*a,-.065*stride*a,0)
 -- Right hand trails the violet blade; left arm drives the run, matching the provided six-frame GIF.
 j.m.RS.Transform=CFrame.Angles((-.88+.18*stride)*a,(-.22+.1*stride)*a,-.32*a)
 j.m.RE.Transform=CFrame.Angles((.36+.18*stride)*a,0,.05*a)
 j.m.RW.Transform=CFrame.Angles(-.12*a,0,-.42*a)
 j.m.LS.Transform=CFrame.Angles((.48+.58*stride)*a,.10*a,.14*a)
 j.m.LE.Transform=CFrame.Angles((.55+.20*stride)*a,0,0)
 j.m.RH.Transform=CFrame.Angles(-stride*.72*a,0,0)
 j.m.LH.Transform=CFrame.Angles(stride*.72*a,0,0)
 j.m.RK.Transform=CFrame.Angles((-.25-math.max(0,stride)*.66)*a,0,0)
 j.m.LK.Transform=CFrame.Angles((-.25-math.max(0,-stride)*.66)*a,0,0)
 j.m.RT.Transform=CFrame.new(0,(-.10+bounce)*a,0)*CFrame.Angles(-.19*a,0,0)
 return true
end
local lastWeapon = setmetatable({}, { __mode = "k" })

RunSvc.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local id = char and char:GetAttribute("WeaponId")
		local w = id and Config.Weapons[id]
		local j = getJoints(char) -- every R15 player gets locomotion, with or without a weapon
		if j then
			-- Restore the Void-run ROOT offset before an attack, guard, emote, flight
			-- or mount takes ownership of joints. Otherwise the crouched root can
			-- linger because those higher-priority branches skip VoidRunner().
			if STANCE.VoidRunState[char] and (char:GetAttribute("Flying") or char:GetAttribute("Mounted")
				or j.busy or plr:GetAttribute("Blocking")
				or plr:GetAttribute("CurrentEmote")) then
				STANCE.VoidRunState[char] = nil
				if j.m.RT then j.m.RT.Transform = CFrame.identity end
				if plr == player then player:SetAttribute("VoidSwordRunActive", false) end
			end
			if w and lastWeapon[char] and lastWeapon[char] ~= id then
				playAnim(char, DRAW[w.Type])
				Sfx.play("draw", { part = char:FindFirstChild("HumanoidRootPart"), vol = plr == player and 1 or 0.5 })
			end
			lastWeapon[char] = id

			if char:GetAttribute("Flying") then
				j.sw = 0
				j.idleT = 0
			elseif j.busy or plr:GetAttribute("CurrentEmote") then
				j.runWeight = 0
				j.sw = 0
				j.idleT = 0
			else
				j.sw = math.min(1, (j.sw or 0) + dt * 5)
				if char:GetAttribute("Mounted") then
					j.m.RH.Transform = CFrame.Angles(1.0, 0, 0)
					j.m.LH.Transform = CFrame.Angles(1.0, 0, 0)
					j.m.RK.Transform = CFrame.Angles(-0.9, 0, 0)
					j.m.LK.Transform = CFrame.Angles(-0.9, 0, 0)
				end
				local breath = math.sin(now * 1.8) * 0.04
				local curStance = nil
				if w then
					local heldW = char:FindFirstChild("HeldWeapon")
					local skinRef = heldW and heldW:GetAttribute("SwordReferenceSkin")
					local combatRef = heldW and heldW:GetAttribute("SwordCombatFamily")
					curStance = STANCE[w.Type]
					if w.Type == "Melee" then
						if skinRef == "Void" or ((not skinRef or skinRef == "") and combatRef == "Abyssal") then curStance = STANCE.VoidReference
						elseif id == "Wooden Sword" then curStance = STANCE.WoodenReference end
					end
				end
				if plr:GetAttribute("Blocking") then
					j.runWeight = 0
					j.m.RS.Transform = CFrame.Angles(1.15, 0.15, -0.25)
					j.m.LS.Transform = CFrame.Angles(1.05, -0.15, 0.25)
					j.m.RE.Transform = CFrame.Angles(1.15, 0, 0.15)
					j.m.LE.Transform = CFrame.Angles(1.05, 0, -0.15)
					j.m.W.Transform = CFrame.Angles(-0.12, 0, 0)
					j.m.N.Transform = CFrame.Angles(0.08, 0, 0)
				elseif STANCE.VoidRunner(plr,char,j,now) then
     -- Shadow-blade run reference: crouch, low trailing weapon, alternate knees.
				elseif PL.safe(plr, char, j, dt, now, curStance, w) then
					-- Player Locomotion v2 owns the joints (gait, lean, idle, air, landing) and blends the weapon stance in.
				elseif w then
					-- special states PL declines (e.g. far away): hold the plain weapon stance
					for key, ang in pairs(curStance or {}) do
						local cf = CFrame.Angles((ang.x or 0) + (key == "RS" and breath or 0), ang.y or 0, ang.z or 0)
						j.m[key].Transform = CFrame.new():Lerp(cf, j.sw)
					end
				end
				local hrp = char:FindFirstChild("HumanoidRootPart")
				local v = hrp and hrp.AssemblyLinearVelocity or Vector3.zero
				if Vector3.new(v.X, 0, v.Z).Magnitude < 0.5 then
					j.idleT = (j.idleT or 0) + dt
				else
					j.idleT = 0
				end
				if w and j.idleT > 9 then
					j.idleT = 0
					playAnim(char, FLOURISH[w.Type])
				end
			end

			local hw = char:FindFirstChild("HeldWeapon")
			if hw then
				local pulse = 0.05 + 0.2 * (0.5 + 0.5 * math.sin(now * 3 + plr.UserId % 7))
				for _, n in ipairs({ "Edge", "Orb", "Gem" }) do
					local p = hw:FindFirstChild(n)
					if p then
						p.Transparency = pulse
					end
				end
			end
		end
	end
end)


-- ===== SKILL POINTS WINDOW (K), PETS AND MOUNTS WINDOW (P), MOUNT LEGS =====
SKILL_ANIMS["Whirlwind"] = ANIMS.Spin
SKILL_ANIMS["Shadow Barrage"] = SKILL_ANIMS["Rapid Fire"]
SKILL_ANIMS["Lightning Storm"] = SKILL_ANIMS["Meteor"]
SHAKES["Whirlwind"] = { 0.9, 0.4, 0.25 }
SHAKES["Lightning Storm"] = { 1.4, 0.5, 0.4 }

local function pct(x)
	return math.floor(x * 100 + 0.5)
end

local function skillsPayload()
	local skills = Config.Skills[data.Role]
	if not skills then
		return { Title = "Skills", Text = "Choose a role at the Trainer first.", GoldText = "", Rows = {}, LocalKind = "skills" }
	end
	local rows = {}
	local bonus = ("Each rank: +%d%% damage, -%d%% cooldown."):format(pct(Config.SkillRankDamage), pct(Config.SkillRankCooldown))
	for _, skill in ipairs(skills) do
		local rank = data.SkillRanks[skill.Key] or 0
		local row = { Title = ("[%s] %s  -  rank %d/%d"):format(skill.Key, skill.Name, rank, Config.MaxSkillRank) }
		if data.Level < skill.Level then
			row.Text = ("Unlocks at level %d."):format(skill.Level)
			row.Button, row.Enabled = "Locked", false
		elseif skill.Key == "V" and rank == 0 then
			row.Text = ("A 4th skill. Costs %d points to learn."):format(Config.UnlockSkillCost)
			row.Button, row.Action, row.Arg = ("Learn (%d)"):format(Config.UnlockSkillCost), "Rank", skill.Key
			row.Enabled = data.SkillPoints >= Config.UnlockSkillCost
		elseif rank >= Config.MaxSkillRank then
			row.Text = bonus .. "\nMax rank."
			row.Button, row.Enabled = "Maxed", false
		else
			row.Text = bonus
			row.Button, row.Action, row.Arg = "Rank up (1)", "Rank", skill.Key
			row.Enabled = data.SkillPoints >= 1
		end
		table.insert(rows, row)
	end
	table.insert(rows, { Title = "Reset", Text = "Refund every point so you can spend them again.", Button = "Reset", Action = "Reset", Arg = "" })
	return { Title = "Skills", Text = "You earn 1 skill point per level.", GoldText = data.SkillPoints .. " points", Rows = rows, Remote = "SpendSkill", LocalKind = "skills" }
end

local function petsPayload()
	local rows = {}
	for _, id in ipairs(Config.PetOrder) do
		local def = Config.Pets[id]
		local row = { Title = "Pet: " .. def.Name }
		row.Text = ("+%d health, +%d%% damage. Dropped by %s."):format(def.Health, pct(def.Damage), Config.EnemyDisplayNames[def.Boss] or def.Boss)
		if not data.OwnedPets[id] then
			row.Text = row.Text .. "\nNot found yet."
			row.Button, row.Enabled = "Locked", false
		elseif data.Pet == id then
			row.Button, row.Action, row.Arg = "Put away", "UnequipPet", ""
		else
			row.Button, row.Action, row.Arg = "Summon", "EquipPet", id
		end
		table.insert(rows, row)
	end
	for _, id in ipairs(Config.MountOrder) do
		local def = Config.Mounts[id]
		local row = { Title = "Mount: " .. def.Name }
		row.Text = ("Speed x%.2f. Dropped by %s. Press M to ride."):format(def.Speed, Config.EnemyDisplayNames[def.Boss] or def.Boss)
		if not data.OwnedMounts[id] then
			row.Text = row.Text .. "\nNot found yet."
			row.Button, row.Enabled = "Locked", false
		elseif data.Mount == id then
			row.Button, row.Action, row.Arg = "Put away", "UnequipMount", ""
		else
			row.Button, row.Action, row.Arg = "Equip", "EquipMount", id
		end
		table.insert(rows, row)
	end
	return { Title = "Pets & Mounts", Text = "Bosses drop pets and mounts. Press M to ride.", GoldText = "", Rows = rows, Remote = "PetAction", LocalKind = "pets" }
end

toggleSkillsWindow = function()
	if not data then
		return
	end
	if window.Visible and localWindow == "skills" then
		closeWindow()
	else
		renderWindow(skillsPayload())
	end
end
togglePetsWindow = function()
	if not data then
		return
	end
	if window.Visible and localWindow == "pets" then
		closeWindow()
	else
		renderWindow(petsPayload())
	end
end
refreshLocalWindow = function()
	if not window.Visible then
		return
	end
	if localWindow == "skills" then
		renderWindow(skillsPayload())
	elseif localWindow == "pets" then
		renderWindow(petsPayload())
	end
end

-- mount legs: diagonal pairs swing with how fast the rider is going
local mountPhase = setmetatable({}, { __mode = "k" })
local mountLast = setmetatable({}, { __mode = "k" })
RunSvc.PreSimulation:Connect(function(dt)
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local mm = char and char:FindFirstChild("MountModel")
		local body = mm and mm:FindFirstChild("Body")
		if body then
			local fl, fr, bl, br = body:FindFirstChild("FL"), body:FindFirstChild("FR"), body:FindFirstChild("BL"), body:FindFirstChild("BR")
			if fl and fr and bl and br then
				local hrp = char:FindFirstChild("HumanoidRootPart")
				local pos = hrp and hrp.Position or body.Position
				local last = mountLast[mm]
				mountLast[mm] = pos
				local speed = 0
				if last and dt > 0 then
					speed = Vector3.new(pos.X - last.X, 0, pos.Z - last.Z).Magnitude / dt
				end
				local amp = math.clamp(speed / 10, 0, 1)
				mountPhase[mm] = (mountPhase[mm] or 0) + dt * (4 + speed * 0.5)
				local sw = math.sin(mountPhase[mm]) * 0.7 * amp
				fl.Transform = CFrame.Angles(sw, 0, 0)
				br.Transform = CFrame.Angles(sw, 0, 0)
				fr.Transform = CFrame.Angles(-sw, 0, 0)
				bl.Transform = CFrame.Angles(-sw, 0, 0)
			end
		end
	end
end)


-- ===== SOUND (built-in Roblox sounds; no uploads needed) =====
local SoundService = game:GetService("SoundService")
-- name = { file, volume, speed }
local SFX_DEF = {
	swing = { "swordslash.wav", 0.6, 1.0 },
	heavy = { "swordlunge.wav", 0.9, 0.8 },
	draw = { "unsheath.wav", 0.6, 1.0 },
	bow = { "snap.mp3", 0.9, 0.9 },
	cast = { "electronicpingshort.wav", 0.18, 0.6 },
	flash = { "flashbulb.wav", 0.1, 0.8 },
	thud = { "collide.wav", 0.45, 0.8 },
	bass = { "bass.wav", 0.4, 0.8 },
	beam = { "Rocket shot.wav", 0.12, 2.2 },
	glass = { "glassbreak.wav", 0.12, 1.0 },
	dash = { "action_jump.mp3", 0.6, 1.5 },
	hit = { "hit.wav", 0.55, 1.0 },
	metal = { "metal.mp3", 0.6, 0.9 },
	splat = { "splat.wav", 0.6, 1.0 },
	victory = { "victory.wav", 0.45, 1.0 },
	ping = { "electronicpingshort.wav", 0.22, 1.2 },
	chime = { "button.wav", 0.25, 1.3 },
	click = { "clickfast.wav", 0.45, 1.0 },
	mount = { "action_get_up.mp3", 0.6, 1.1 },
	portal = { "flashbulb.wav", 0.08, 0.6 },
	growl = { "uuhhh.mp3", 0.4, 0.5 },
}
local sfxGroup = Instance.new("SoundGroup")
sfxGroup.Name = "SFX"
sfxGroup.Volume = Config.SfxVolume
sfxGroup.Parent = SoundService
local ambGroup = Instance.new("SoundGroup")
ambGroup.Name = "Ambience"
ambGroup.Parent = SoundService

local function soundId(file)
	return "rbxasset://sounds/" .. file
end

-- opts: part (3D at that part), vol, speed, delay, dur (stop after n seconds)
function Sfx.play(name, opts)
	opts = opts or {}
	local def = SFX_DEF[name]
	if not def then
		return
	end
	local snd = Instance.new("Sound")
	snd.SoundId = Config.SfxOverride[name] or soundId(def[1])
	snd.Volume = def[2] * (opts.vol or 1)
	snd.PlaybackSpeed = (opts.speed or def[3]) * (1 + (math.random() - 0.5) * 0.08)
	snd.RollOffMinDistance = 12
	snd.RollOffMaxDistance = 90
	snd.SoundGroup = sfxGroup
	snd.Parent = opts.part or SoundService
	task.delay(opts.delay or 0, function()
		if not snd.Parent then
			return
		end
		snd:Play()
		Debris:AddItem(snd, (opts.dur or 4) + 0.2)
		if opts.dur then
			task.delay(opts.dur, function()
				snd:Stop()
			end)
		end
	end)
end

local function hrpOf(char)
	return char and char:FindFirstChild("HumanoidRootPart")
end
local function mineOrFar(char)
	return (char == player.Character) and 1 or 0.5
end

function Sfx.attack(char, fxType, weaponId)
	local hrp = hrpOf(char)
	if not hrp then
		return
	end
	local v = mineOrFar(char)
	if fxType == "Finisher" or WEAPON_STYLE[weaponId] == "Heavy" then
		Sfx.play("heavy", { part = hrp, vol = v })
		Sfx.play("thud", { part = hrp, vol = v, delay = 0.22 })
	elseif fxType == "Ranged" then
		Sfx.play("bow", { part = hrp, vol = v, delay = 0.3 }) -- on the release (PlayerBowFX looses at 0.30s)
	elseif fxType == "Magic" then
		Sfx.play("cast", { part = hrp, vol = v, delay = 0.15 })
		Sfx.play("flash", { part = hrp, vol = v, delay = 0.25 })
	else
		Sfx.play("swing", { part = hrp, vol = v, delay = 0.12 })
	end
end

function Sfx.skill(char, kind, name)
	local hrp = hrpOf(char)
	if not hrp then
		return
	end
	local v = mineOrFar(char)
	if kind == "Self" then
		Sfx.play("thud", { part = hrp, vol = v, delay = 0.28 })
		Sfx.play("bass", { part = hrp, vol = v, delay = 0.28, speed = 0.45 })
	elseif kind == "Aim" then
		Sfx.play("beam", { part = hrp, vol = v, delay = 0.12, dur = 0.7 })
		Sfx.play("thud", { part = hrp, vol = v, delay = 0.5, speed = 0.5 })
		if name == "Meteor" or name == "Fireball" or name == "Lightning Storm" then
			Sfx.play("glass", { part = hrp, vol = v * 0.8, delay = 0.5 })
		end
	elseif kind == "Line" then
		Sfx.play("beam", { part = hrp, vol = v, delay = 0.12, dur = 0.9, speed = 2.6 })
	else
		Sfx.play("victory", { part = hrp, vol = v * 0.6, speed = 0.8 })
		Sfx.play("bass", { part = hrp, vol = v, speed = 0.5 })
	end
end

local BONY = { Skeleton = true, SkeletonKing = true, IceGolem = true, LavaGolem = true, Mummy = true }
function Sfx.hit(model, root)
	Sfx.play(BONY[model.Name] and "metal" or "hit", { part = root })
end
function Sfx.death(model, root)
	Sfx.play("splat", { part = root })
	if model:GetAttribute("Boss") then
		Sfx.play("bass", { part = root, speed = 0.35, vol = 1.2 })
		Sfx.play("glass", { part = root, delay = 0.15 })
		Sfx.play("victory", { vol = 0.6, delay = 0.6 })
	end
end
function Sfx.enemyAttack(model, root)
	if model:GetAttribute("Boss") then
		Sfx.play("thud", { part = root, speed = 0.45, vol = 1 })
	else
		Sfx.play("swing", { part = root, vol = 0.35, speed = 1.4 })
	end
end
function Sfx.roar()
	Sfx.play("bass", { speed = 0.4, vol = 1.3 })
	Sfx.play("growl", { speed = 0.35 })
	Sfx.play("bass", { speed = 0.55, vol = 1, delay = 0.25 })
end
function Sfx.onToast(text)
	if type(text) ~= "string" then
		return
	end
	if text:find("Level up") then
		Sfx.play("victory", { vol = 0.9 })
	elseif text:find("Rare drop") or text:find("New pet") or text:find("New mount") then
		Sfx.play("ping", { vol = 1 })
		Sfx.play("chime", { delay = 0.15 })
		Sfx.play("chime", { delay = 0.32, speed = 1.6 })
	elseif text:find("Quest complete") then
		Sfx.play("victory", { vol = 0.6 })
	elseif text:find("Learned") or text:find("rank ") then
		Sfx.play("ping", { vol = 0.8, speed = 1.5 })
	end
end

-- zone ambience: a low looping rumble per zone, plus optional music tracks from Config.ZoneMusic
local AMBIENCE = {
	Village = { vol = 0, speed = 0.5, reverb = Enum.ReverbType.NoReverb },
	Wilds = { vol = 0, speed = 0.5, reverb = Enum.ReverbType.NoReverb },
	Cave = { vol = 0.22, speed = 0.28, reverb = Enum.ReverbType.Cave },
	Snow = { vol = 0.1, speed = 0.45, reverb = Enum.ReverbType.Mountains },
	Desert = { vol = 0.1, speed = 0.4, reverb = Enum.ReverbType.Arena },
	Volcano = { vol = 0.3, speed = 0.25, reverb = Enum.ReverbType.Hallway },
}
local amb = Instance.new("Sound")
amb.Name = "AmbienceLoop"
amb.SoundId = soundId("bass.wav")
amb.Looped = true
amb.Volume = 0
amb.PlaybackSpeed = 0.5
amb.SoundGroup = ambGroup
amb.Parent = SoundService
amb:Play()

local music = Instance.new("Sound")
music.Name = "ZoneMusic"
music.Looped = true
music.Volume = 0
music.SoundGroup = ambGroup
music.Parent = SoundService

local ambToken = 0
local function fadeTo(target)
	ambToken += 1
	local token = ambToken
	task.spawn(function()
		local fromV, fromS = amb.Volume, amb.PlaybackSpeed
		local fromM = music.Volume
		local start = os.clock()
		while ambToken == token do
			local a = math.clamp((os.clock() - start) / 2, 0, 1)
			amb.Volume = fromV + (target.ambVol - fromV) * a
			amb.PlaybackSpeed = fromS + (target.speed - fromS) * a
			music.Volume = fromM + (target.musicVol - fromM) * a
			if a >= 1 then
				return
			end
			task.wait()
		end
	end)
end

function Sfx.zone(zone)
	local id = zone and zone.Id or "Village"
	local def = AMBIENCE[id] or AMBIENCE.Village
	SoundService.AmbientReverb = Config.AmbienceVolume > 0 and def.reverb or Enum.ReverbType.NoReverb
	local track = Config.ZoneMusic[id] or ""
	if track ~= "" then
		if music.SoundId ~= track then
			music.SoundId = track
			music:Play()
		end
		fadeTo({ ambVol = 0, speed = def.speed, musicVol = 0.35 })
	else
		music:Stop()
		music.SoundId = ""
		fadeTo({ ambVol = def.vol * Config.AmbienceVolume, speed = def.speed, musicVol = 0 })
	end
	Sfx.play("portal")
end

-- N turns ambience and music on/off
local ambMuted = false
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.N then
		ambMuted = not ambMuted
		ambGroup.Volume = ambMuted and 0 or 1
		sfxGroup.Volume = ambMuted and 0 or Config.SfxVolume
		toast(ambMuted and "Sound off" or "Sound on")
	end
end)


-- ===== UI THEME: HUD, skill bar, windows, tracker, minimap, damage numbers, menu buttons =====
do
	local PANEL_DARK = UI.Theme.Palette.Surface
	local EDGE = UI.Theme.Palette.Stroke
	local GOOD = UI.Theme.Palette.Positive
	local GOLD = UI.Theme.Palette.Gold
	local TIER_COLORS = {
		F = Color3.fromRGB(150, 155, 170), E = Color3.fromRGB(110, 200, 120), D = Color3.fromRGB(90, 160, 255),
		C = Color3.fromRGB(70, 210, 210), B = Color3.fromRGB(170, 110, 255), A = Color3.fromRGB(255, 150, 60), S = Color3.fromRGB(255, 205, 70),
	}
	local function stroke(parent, color, thickness, transparency)
		local st = Instance.new("UIStroke")
		st.Color = color
		st.Thickness = thickness or 1.5
		st.Transparency = transparency or 0.25
		st.Parent = parent
		return st
	end
	local function gradient(parent, c0, c1, rotation)
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(c0, c1)
		g.Rotation = rotation or 90
		g.Parent = parent
		return g
	end
	local function commas(n)
		local str = tostring(math.floor(n))
		local out = str:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (out:gsub("^,", ""))
	end
	toastHolder.ZIndex = 60
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- ---- HUD panel ----
	hud.Size = UDim2.fromOffset(318, 114)
	hud.Name = "PlayerHUD"
	hud.Position = UDim2.new(0, 14, 0, 64)
	hud.BackgroundColor3 = PANEL_DARK
	hud.BackgroundTransparency = 0.06
	stroke(hud, EDGE, UI.Theme.Stroke.Thickness, UI.Theme.Stroke.Transparency)
	local badge = Instance.new("Frame")
	badge.Size = UDim2.fromOffset(54, 54)
	badge.Position = UDim2.new(0, 10, 0, 10)
	badge.BackgroundColor3 = UI.Theme.Palette.SurfaceRaised
	badge.BorderSizePixel = 0
	badge.Parent = hud
	corner(badge, 27)
	local badgeStroke = stroke(badge, TIER_COLORS.F, 3, 0)
	local badgeNum = label(badge, { Text = "1", Size = 22, Font = Enum.Font.GothamBlack, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 12), Size2 = UDim2.new(1, 0, 0, 28) })
	label(badge, { Text = "LV", Size = 9, Font = Enum.Font.GothamBold, Color = MUTED, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 5), Size2 = UDim2.new(1, 0, 0, 10) })
	local tierLabel = label(hud, { Text = "", Size = 11, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 10, 0, 66), Size2 = UDim2.fromOffset(54, 14) })

	titleLabel.Position = UDim2.new(0, 74, 0, 7)
	titleLabel.Size = UDim2.new(1, -84, 0, 20)
	titleLabel.TextSize = 16
	local hpBack, xpBack = hpFill.Parent, xpFill.Parent
	hpBack.Position = UDim2.new(0, 74, 0, 31)
	hpBack.Size = UDim2.new(1, -86, 0, 19)
	xpBack.Position = UDim2.new(0, 74, 0, 55)
	xpBack.Size = UDim2.new(1, -86, 0, 11)
	hpText.TextSize = 12
	xpText.TextSize = 9
	hpText.TextStrokeTransparency = 0.5
	xpText.TextStrokeTransparency = 0.6
	hpFill.BackgroundColor3 = Color3.new(1, 1, 1)
	xpFill.BackgroundColor3 = Color3.new(1, 1, 1)
	local hpGrad = gradient(hpFill, Color3.fromRGB(255, 110, 120), Color3.fromRGB(190, 40, 55), 90)
	gradient(xpFill, Color3.fromRGB(130, 180, 255), Color3.fromRGB(70, 110, 230), 90)
	goldLabel.Position = UDim2.new(0, 74, 0, 72)
	goldLabel.Size = UDim2.new(1, -84, 0, 18)
	goldLabel.TextSize = 14
	goldLabel.Font = Enum.Font.GothamBold
	gearLabel.Position = UDim2.new(0, 74, 0, 91)
	gearLabel.Size = UDim2.new(1, -84, 0, 16)
	gearLabel.TextSize = 12

	Remotes.DataUpdate.OnClientEvent:Connect(function(snap)
		badgeNum.Text = tostring(snap.Level)
		badgeNum.TextSize = snap.Level >= 100 and 16 or 22
		local tc = TIER_COLORS[snap.Tier] or TIER_COLORS.F
		badgeStroke.Color = tc
		tierLabel.Text = "TIER " .. snap.Tier
		tierLabel.TextColor3 = tc
		titleLabel.Text = snap.Role == "None" and "Adventurer" or snap.Role
		goldLabel.Text = commas(snap.Gold) .. " gold"
		gearLabel.Text = ("%s   -   Potions %d"):format(snap.Equipped, snap.Inventory.Potion or 0)
	end)

	-- low health pulse
	task.spawn(function()
		while true do
			task.wait(0.1)
			local ratio = hpFill.Size.X.Scale
			if ratio > 0 and ratio < 0.3 then
				local k = 0.5 + 0.5 * math.sin(os.clock() * 8)
				hpGrad.Color = ColorSequence.new(Color3.fromRGB(255, 110 + 100 * k, 120 + 100 * k), Color3.fromRGB(190, 40, 55))
			else
				hpGrad.Color = ColorSequence.new(Color3.fromRGB(255, 110, 120), Color3.fromRGB(190, 40, 55))
			end
		end
	end)

	-- ---- Skill bar ----
	skillBar.Size = UDim2.fromOffset(352, 64)
	skillBar.Name = "AbilityBar"
	skillBar.Position = UDim2.new(0.5, 0, 1, -36)
	local slotKeys = { "Q", "F", "R", "V" }
	for i, sl in ipairs(slots) do
		local f = sl.name.Parent
		f.Size = UDim2.fromOffset(64, 64)
		f.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
		f.BackgroundTransparency = 0.05
		sl.stroke = stroke(f, ACCENT, 2, 0.15)
		sl.icon = label(f, { Text = "", Size = 28, Font = Enum.Font.GothamBlack, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 8), Size2 = UDim2.new(1, 0, 0, 30) })
		sl.name.Position = UDim2.new(0, 2, 1, -17)
		sl.name.Size = UDim2.new(1, -4, 0, 15)
		sl.name.TextSize = 10
		sl.name.TextWrapped = false
		sl.name.TextTruncate = Enum.TextTruncate.AtEnd
		sl.time.Size = UDim2.fromScale(1, 1)
		sl.time.ZIndex = 5
		sl.time.TextStrokeTransparency = 0.3
		local btn = Instance.new("TextButton")
		btn.BackgroundTransparency = 1
		btn.Text = ""
		btn.Size = UDim2.fromScale(1, 1)
		btn.ZIndex = 8
		btn.Parent = f
		btn.Activated:Connect(function()
			if i <= 4 then
				useSkill(slotKeys[i])
			else
				dash()
			end
		end)
	end
	slots[5].icon.Text = ">>"
	slots[5].icon.TextSize = 22
	slots[5].icon.TextColor3 = ACCENT
	slots[5].name.TextColor3 = MUTED

	RunSvc.RenderStepped:Connect(function()
		local skills = data and Config.Skills[data.Role]
		for i = 1, 4 do
			local sl, skill = slots[i], skills and skills[i]
			if skill and data then
				local locked = data.Level < skill.Level or (skill.Key == "V" and (data.SkillRanks.V or 0) < 1)
				local words = {}
				for w in skill.Name:gmatch("%a+") do
					table.insert(words, w)
				end
				sl.icon.Text = #words > 1 and (words[1]:sub(1, 1) .. words[2]:sub(1, 1)) or (skill.Name:sub(1, 1) .. skill.Name:sub(2, 2):lower())
				sl.icon.TextColor3 = locked and Color3.fromRGB(95, 100, 120) or skill.Color
				if not sl.flashing then
					sl.stroke.Color = locked and Color3.fromRGB(55, 60, 78) or skill.Color
				end
			else
				sl.icon.Text = ""
				sl.stroke.Color = Color3.fromRGB(55, 60, 78)
			end
		end
		for i = 1, 5 do
			local sl = slots[i]
			sl.time.TextSize = (#sl.time.Text > 4) and 11 or 22
			local onCd = tonumber(sl.time.Text) ~= nil
			sl.icon.TextTransparency = onCd and 0.8 or 0
			if sl.wasCd and not onCd and not sl.flashing then
				sl.flashing = true
				sl.stroke.Color = Color3.new(1, 1, 1)
				sl.stroke.Thickness = 5
				TweenService:Create(sl.stroke, TweenInfo.new(0.4), { Thickness = 2 }):Play()
				task.delay(0.4, function()
					sl.flashing = false
				end)
			end
			sl.wasCd = onCd
		end
	end)

	-- ---- Windows: backdrop, stroke, size limits, Esc to close ----
	window.ZIndex = 30
	window.BackgroundColor3 = Color3.fromRGB(18, 20, 30)
	stroke(window, EDGE, 2, 0.1)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(560, 640)
	limit.MinSize = Vector2.new(360, 320)
	limit.Parent = window
	local headLine = Instance.new("Frame")
	headLine.Size = UDim2.new(1, -32, 0, 2)
	headLine.Position = UDim2.new(0, 16, 0, 64)
	headLine.BackgroundColor3 = ACCENT
	headLine.BackgroundTransparency = 0.4
	headLine.BorderSizePixel = 0
	headLine.Parent = window
	list.Position = UDim2.new(0, 12, 0, 74)
	list.Size = UDim2.new(1, -24, 1, -86)
	winTitle.TextSize = 22
	winGold.TextColor3 = GOLD
	winGold.TextSize = 15
	closeButton.BackgroundColor3 = Color3.fromRGB(70, 42, 50)
	-- windows and toasts live in their own full-screen layers so the dimming covers everything
	local winGui = Instance.new("ScreenGui")
	winGui.Name = "AscensionWindows"
	winGui.ResetOnSpawn = false
	winGui.IgnoreGuiInset = true
	winGui.DisplayOrder = 20
	winGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	winGui.Parent = player:WaitForChild("PlayerGui")
	window.Parent = winGui
	local toastGui = Instance.new("ScreenGui")
	toastGui.Name = "AscensionToasts"
	toastGui.ResetOnSpawn = false
	toastGui.DisplayOrder = 30
	UI.Theme.applyScreenGui(toastGui)
	toastGui.Parent = player:WaitForChild("PlayerGui")
	toastHolder.Parent = toastGui
	toastHolder.Size = UDim2.new(0, 300, 0, 10)
	toastHolder.Position = UDim2.new(0.5, 0, 0, 142)
	local backdrop = Instance.new("TextButton")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = 0.55
	backdrop.AutoButtonColor = false
	backdrop.Text = ""
	backdrop.Visible = false
	backdrop.ZIndex = 29
	backdrop.Parent = winGui
	backdrop.Activated:Connect(closeWindow)
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		backdrop.Visible = window.Visible
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape and window.Visible then
			closeWindow()
		end
	end)

	-- ---- Quest tracker ----
	tracker.Name = "QuestTracker"
	tracker.AnchorPoint = Vector2.zero
	tracker.Position = UDim2.fromOffset(14, 186)
	tracker.Size = UDim2.new(0, 260, 0, 30)
	tracker.BackgroundColor3 = PANEL_DARK
	tracker.BackgroundTransparency = 0.08
	stroke(tracker, EDGE, 1.5, 0.3)
	updateTracker = function()
		for _, c in ipairs(tracker:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local n = 0
		if data then
			for _, quest in ipairs(Config.Quests) do
				local st = data.Quests[quest.Id]
				if st and st.state == "active" then
					n += 1
					local ready = st.progress >= quest.Count
					local row = Instance.new("Frame")
					row.LayoutOrder = n
					row.Size = UDim2.new(1, 0, 0, 36)
					row.BackgroundTransparency = 1
					row.Parent = tracker
					label(row, { Text = quest.Name, Size = 13, Font = Enum.Font.GothamBold, Color = ready and GOOD or TEXT, Size2 = UDim2.new(1, -70, 0, 16) })
					label(row, { Text = ready and "Turn in!" or (st.progress .. "/" .. quest.Count), Size = 12, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Right, Color = ready and GOOD or MUTED, Position = UDim2.new(1, -70, 0, 0), Size2 = UDim2.new(0, 70, 0, 16) })
					local back = Instance.new("Frame")
					back.Position = UDim2.new(0, 0, 0, 22)
					back.Size = UDim2.new(1, 0, 0, 6)
					back.BackgroundColor3 = Color3.fromRGB(38, 42, 58)
					back.BorderSizePixel = 0
					back.Parent = row
					corner(back, 3)
					local fill = Instance.new("Frame")
					fill.Size = UDim2.fromScale(math.clamp(st.progress / quest.Count, 0, 1), 1)
					fill.BackgroundColor3 = ready and GOOD or ACCENT
					fill.BorderSizePixel = 0
					fill.Parent = back
					corner(fill, 3)
				end
			end
		end
		if n > 0 then
			local header = label(tracker, { Text = "QUESTS", Size = 11, Font = Enum.Font.GothamBold, Color = MUTED, Size2 = UDim2.new(1, 0, 0, 14) })
			header.LayoutOrder = 0
		end
		tracker.Visible = n > 0
	end
	updateTracker()

	-- ---- Boss bar ----
	bossFrame.Size = UDim2.fromOffset(440, 46)
	bossFrame.Position = UDim2.new(0.5, 0, 1, -128)
	bossFrame.BackgroundColor3 = PANEL_DARK
	stroke(bossFrame, Color3.fromRGB(200, 160, 70), 2, 0.15)
	bossName.TextSize = 16
	bossName.Position = UDim2.new(0, 0, 0, 3)
	bossBack.Position = UDim2.new(0, 12, 0, 26)
	bossBack.Size = UDim2.new(1, -24, 0, 13)
	bossFill.BackgroundColor3 = Color3.new(1, 1, 1)
	gradient(bossFill, Color3.fromRGB(255, 100, 100), Color3.fromRGB(170, 30, 40), 90)

	-- ---- Minimap: zone colour, north marker ----
	mapName.Name = "MinimapTitle"
	mapName.AnchorPoint = Vector2.new(1, 0)
	mapName.Position = UDim2.new(1, -14, 0, 168)
	mapName.TextSize = 13
	mapName.TextStrokeTransparency = 0.4
	mapName.TextColor3 = TEXT
	local north = label(mapFrame, { Text = "N", Size = 13, Font = Enum.Font.GothamBlack, AlignX = Enum.TextXAlignment.Center, Size2 = UDim2.fromOffset(16, 16), Color = Color3.fromRGB(255, 120, 120) })
	north.AnchorPoint = Vector2.new(0.5, 0.5)
	north.ZIndex = 6
	task.spawn(function()
		while true do
			task.wait(0.1)
			local cam = Workspace.CurrentCamera
			if cam then
				local look = cam.CFrame.LookVector
				local fwd = Vector3.new(look.X, 0, look.Z)
				if fwd.Magnitude > 0.01 then
					fwd = fwd.Unit
					local right = fwd:Cross(Vector3.yAxis)
					local n = Vector3.new(0, 0, -1)
					local x, y = n:Dot(right), -n:Dot(fwd)
					north.Position = UDim2.new(0.5, x * 62, 0.5, y * 62)
				end
			end
			local z = Config.GetZone(currentZoneId)
			mapStroke.Color = z and z.Color or ACCENT
		end
	end)

	-- ---- Controls hint fades, and a ? button brings it back ----
	hint.Name = "ControlHint"
	hint.TextSize = 11
	hint.TextWrapped = true
	hint.AnchorPoint = Vector2.new(.5, 1)
	hint.Position = UDim2.new(.5, 0, 1, -5)
	hint.Size = UDim2.new(.48, 0, 0, 26)
	hint.TextTransparency = 0.1
	hint.TextStrokeTransparency = 0.3
	hint.TextColor3 = TEXT
	local hintToken = 0
	local function showHint(seconds)
		hintToken += 1
		local token = hintToken
		hint.TextTransparency = 0.1
		hint.TextStrokeTransparency = 0.3
		task.delay(seconds, function()
			if hintToken == token then
				TweenService:Create(hint, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			end
		end)
	end
	showHint(25)

	-- ---- Round menu buttons (bottom right) ----
	local function roundButton(index, text, callback)
		local b = Instance.new("TextButton")
		b.AnchorPoint = Vector2.new(1, 1)
		b.Position = UDim2.new(1, -14, 0, 194)
		b:SetAttribute("AscensionNavKey", text)
		b.Size = UDim2.fromOffset(46, 46)
		b.BackgroundColor3 = PANEL_DARK
		b.BackgroundTransparency = 0.06
		b.Text = text
		b.TextColor3 = TEXT
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.AutoButtonColor = true
		b.Parent = gui
		corner(b, 23)
		stroke(b, EDGE, 1.5, 0.15)
		b.Activated:Connect(callback)
		return b
	end
	local potionBtn = roundButton(1, "H", function()
		Remotes.UseItem:FireServer("Potion")
	end)
	roundButton(2, "M", function()
		Remotes.PetAction:FireServer("ToggleMount")
		Sfx.play("mount")
	end)
	roundButton(3, "P", function()
		togglePetsWindow()
	end)
	roundButton(4, "K", function()
		toggleSkillsWindow()
	end)
	roundButton(5, "?", function()
		showHint(8)
	end)
	local potionCount = label(potionBtn, { Text = "0", Size = 11, Font = Enum.Font.GothamBold, Color = GOLD, AlignX = Enum.TextXAlignment.Right, Position = UDim2.new(0, 0, 1, -14), Size2 = UDim2.new(1, -2, 0, 12) })
	potionCount.ZIndex = 3
	Remotes.DataUpdate.OnClientEvent:Connect(function(snap)
		potionCount.Text = tostring(snap.Inventory.Potion or 0)
	end)

	-- ---- Floating damage numbers ----
	local floaters = {}
	local function spawnNumber(part, text, color, size, offsetY)
		if not Pref.Numbers or not part or not part.Parent then
			return
		end
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromOffset(150, 46)
		g.AlwaysOnTop = true
		g.MaxDistance = 150
		g.Adornee = part
		local base = Vector3.new((math.random() - 0.5) * 2.5, offsetY, 0)
		g.StudsOffset = base
		g.Parent = part
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextColor3 = color
		l.Font = Enum.Font.GothamBlack
		l.TextSize = size
		l.TextStrokeTransparency = 0.25
		l.Parent = g
		table.insert(floaters, { gui = g, label = l, base = base, t0 = os.clock() })
	end
	function Fx.damage(part, amount, maxHp)
		if amount < 1 or not maxHp or maxHp <= 0 then
			return
		end
		local frac = amount / maxHp
		local big = frac > 0.12 or amount >= 150
		spawnNumber(part, commas(amount), big and GOLD or Color3.new(1, 1, 1), math.clamp(18 + frac * 140, 18, 40), 3 + part.Size.Y * 0.5)
	end
	RunSvc.RenderStepped:Connect(function()
		local now = os.clock()
		for i = #floaters, 1, -1 do
			local f = floaters[i]
			local age = (now - f.t0) / 0.9
			if age >= 1 or not f.gui.Parent then
				f.gui:Destroy()
				table.remove(floaters, i)
			else
				f.gui.StudsOffset = f.base + Vector3.new(0, age * 3.5, 0)
				local fade = age > 0.55 and (age - 0.55) / 0.45 or 0
				f.label.TextTransparency = fade
				f.label.TextStrokeTransparency = 0.25 + 0.75 * fade
			end
		end
	end)

	-- your own damage (red) and healing (green)
	local function watchSelf(char)
		local hum = char:WaitForChild("Humanoid")
		local root = char:WaitForChild("HumanoidRootPart")
		local last = hum.Health
		hum.HealthChanged:Connect(function(h)
			local diff = h - last
			last = h
			if diff <= -1 then
				spawnNumber(root, "-" .. commas(-diff), Color3.fromRGB(255, 95, 95), 22, 3.5)
			elseif diff >= 5 then
				spawnNumber(root, "+" .. commas(diff), GOOD, 22, 3.5)
			end
		end)
	end
	if player.Character then
		task.spawn(watchSelf, player.Character)
	end
	player.CharacterAdded:Connect(watchSelf)
end


-- ===== SHOP, AVATAR, SETTINGS, STATS, DAILY REWARD =====
do
	local winGui = player:WaitForChild("PlayerGui"):WaitForChild("AscensionWindows")
	local GOLD = UI.Theme.Palette.Gold
	local GOOD = UI.Theme.Palette.Positive
	local EDGE = UI.Theme.Palette.Stroke
	local DARK = UI.Theme.Palette.Surface
	local CARD = UI.Theme.Palette.SurfaceRaised
	local GreyBtn = UI.Theme.Palette.SurfaceHover

	local function commas(n)
		local str = tostring(math.floor(n))
		local out = str:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (out:gsub("^,", ""))
	end
	local function stroke(parent, color, thickness, transparency)
		local st = Instance.new("UIStroke")
		st.Color = color
		st.Thickness = thickness or 1.5
		st.Transparency = transparency or 0.2
		st.Parent = parent
		return st
	end
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end
	local function button(parent, text, size, enabled, color)
		local b = Instance.new("TextButton")
		b.Size = size
		b.BackgroundColor3 = enabled and (color or ACCENT) or GreyBtn
		b.AutoButtonColor = enabled
		b.Text = text
		b.TextColor3 = enabled and UI.Theme.Palette.Text or MUTED
		b.Font = UI.Theme.Fonts.Bold
		b.TextSize = UI.Theme.Type.Button
		b.Parent = parent
		corner(b, 7)
		return b
	end
	local function newList(parent)
		local sf = Instance.new("ScrollingFrame")
		sf.Size = UDim2.fromScale(1, 1)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 5
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.CanvasSize = UDim2.new()
		sf.Parent = parent
		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 8)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Parent = sf
		task.defer(function()
			sf.CanvasPosition = Vector2.zero
		end)
		return sf
	end
	local function card(parent, height)
		local f = Instance.new("Frame")
		f.LayoutOrder = nextOrder()
		f.Size = UDim2.new(1, -8, 0, height)
		f.BackgroundColor3 = CARD
		f.BorderSizePixel = 0
		f.Parent = parent
		corner(f, 9)
		return f
	end

	-- ---------- modal windows ----------
	local modals = {}
	local backdrop = Instance.new("TextButton")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
	backdrop.BackgroundTransparency = 0.55
	backdrop.AutoButtonColor = false
	backdrop.Text = ""
	backdrop.Visible = false
	backdrop.ZIndex = 28
	backdrop.Parent = winGui
	local function closeModals()
		for _, m in pairs(modals) do
			m.frame.Visible = false
		end
		backdrop.Visible = false
	end
	backdrop.Activated:Connect(closeModals)
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.Visible then
			closeModals()
		end
	end)
	local rollOverlay -- set below; Esc must not close a roll in progress
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape and not (rollOverlay and rollOverlay.Visible) then
			closeModals()
		end
	end)

	local function makeModal(name, title, width, height)
		local f = Instance.new("Frame")
		f.Name = name
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.new(0, width, 0.86, 0)
		f.BackgroundColor3 = DARK
		f.BorderSizePixel = 0
		f.ZIndex = 31
		f.Visible = false
		f.Parent = winGui
		corner(f, 12)
		stroke(f, EDGE, 2, 0.1)
		local lim = Instance.new("UISizeConstraint")
		lim.MaxSize = Vector2.new(width, height)
		lim.MinSize = Vector2.new(360, 320)
		lim.Parent = f
		local t = label(f, { Text = title, Size = 22, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 18, 0, 14), Size2 = UDim2.new(1, -140, 0, 30) })
		local right = label(f, { Text = "", Size = 14, Font = Enum.Font.GothamBold, Color = GOLD, AlignX = Enum.TextXAlignment.Right, Position = UDim2.new(1, -160, 0, 14), Size2 = UDim2.fromOffset(110, 30) })
		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, -32, 0, 2)
		line.Position = UDim2.new(0, 16, 0, 54)
		line.BackgroundColor3 = ACCENT
		line.BackgroundTransparency = 0.4
		line.BorderSizePixel = 0
		line.Parent = f
		local x = Instance.new("TextButton")
		x.Position = UDim2.new(1, -44, 0, 12)
		x.Size = UDim2.fromOffset(30, 30)
		x.BackgroundColor3 = Color3.fromRGB(70, 42, 50)
		x.Text = "X"
		x.TextColor3 = TEXT
		x.Font = Enum.Font.GothamBold
		x.TextSize = 14
		x.Parent = f
		corner(x, 8)
		local content = Instance.new("Frame")
		content.Position = UDim2.new(0, 12, 0, 66)
		content.Size = UDim2.new(1, -24, 1, -78)
		content.BackgroundTransparency = 1
		content.ClipsDescendants = true
		content.Parent = f
		local m = { frame = f, content = content, right = right }
		modals[name] = m
		x.Activated:Connect(closeModals)
		return m
	end
	local function openModal(m)
		closeWindow()
		closeModals()
		m.frame.Visible = true
		backdrop.Visible = true
		Sfx.play("click")
	end
	local function modalOpen(m)
		return m.frame.Visible
	end

	-- ---------- 3D previews: each skin is shown as the real weapon model, slowly spinning ----------
	local previewsFolder = ReplicatedStorage:WaitForChild("SkinPreviews", 15)
	local spinners, shimmer = {}, {}
	local BASE = CFrame.Angles(math.rad(90), 0, math.rad(18))
	local function previewType()
		local role = data and data.Role
		return role == "Archer" and "Ranged" or role == "Mage" and "Magic" or "Melee"
	end
	local function previewViewport(parent, skinId, locked)
		local src = previewsFolder and previewsFolder:FindFirstChild(skinId)
		src = src and src:FindFirstChild(previewType())
		if not src then
			return nil
		end
		local vf = Instance.new("ViewportFrame")
		vf.BackgroundTransparency = 1
		vf.Size = UDim2.new(0.84, 0, 0.6, 0)
		vf.Position = UDim2.new(0.08, 0, 0.03, 0)
		vf.Ambient = Color3.fromRGB(165, 165, 180)
		vf.LightColor = Color3.fromRGB(255, 250, 240)
		vf.LightDirection = Vector3.new(-1, -1.2, -0.8)
		vf.Parent = parent
		local model = src:Clone()
		if locked then
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Color = Color3.fromRGB(30, 33, 46)
					d.Material = Enum.Material.SmoothPlastic
				elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") or d:IsA("Trail") then
					d:Destroy()
				end
			end
		end
		model.Parent = vf
		local _, extent = model:GetBoundingBox()
		model:PivotTo(BASE)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 32
		cam.CFrame = CFrame.new(0, 0, math.max(extent.X, extent.Y, extent.Z) * 1.0 + 1.5)
		cam.Parent = vf
		vf.CurrentCamera = cam
		table.insert(spinners, { model = model, vf = vf, t = math.random() * 6 })
		return vf
	end
	RunSvc.RenderStepped:Connect(function(dt)
		for i = #spinners, 1, -1 do
			local sp = spinners[i]
			if not sp.vf.Parent or not sp.vf:IsDescendantOf(game) then
				table.remove(spinners, i)
			else
				sp.t += dt * 0.9
				sp.model:PivotTo(CFrame.Angles(0, sp.t, 0) * BASE)
			end
		end
		for i = #shimmer, 1, -1 do
			local g = shimmer[i]
			if not g.Parent then
				table.remove(shimmer, i)
			else
				g.Rotation = (g.Rotation + dt * 40) % 360
			end
		end
	end)

	-- ---------- skin tiles ----------
	local function rarityColor(r)
		return Config.Rarities[r].Color
	end
	local function skinTile(parent, skin, size, owned, equipped)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(size, size)
		f.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
		f.BorderSizePixel = 0
		f.Parent = parent
		corner(f, 10)
		local rc = rarityColor(skin.Rarity)
		stroke(f, owned == false and Color3.fromRGB(60, 64, 80) or rc, equipped and 3.5 or 2, owned == false and 0.3 or 0.05)
		-- rarity-tinted background; Epic and Legendary tiles slowly shimmer
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		local grad = Instance.new("UIGradient")
		local tint = owned == false and Color3.fromRGB(34, 37, 50) or rc:Lerp(Color3.fromRGB(14, 16, 24), 0.72)
		grad.Color = ColorSequence.new(tint, Color3.fromRGB(14, 16, 22))
		grad.Rotation = 90
		grad.Parent = f
		if owned ~= false and (skin.Rarity == "Legendary" or skin.Rarity == "Epic") then
			table.insert(shimmer, grad)
		end
		if skin.Glow and owned ~= false then
			local halo = Instance.new("Frame")
			halo.AnchorPoint = Vector2.new(0.5, 0.5)
			halo.Position = UDim2.new(0.5, 0, 0.33, 0)
			halo.Size = UDim2.fromScale(0.62, 0.62)
			halo.SizeConstraint = Enum.SizeConstraint.RelativeXX
			halo.BackgroundColor3 = skin.Glow
			halo.BackgroundTransparency = 0.82
			halo.BorderSizePixel = 0
			halo.Parent = f
			corner(halo, 100)
		end
		local vf = previewViewport(f, skin.Id, owned == false)
		if not vf then
			local orb = Instance.new("Frame")
			orb.AnchorPoint = Vector2.new(0.5, 0.5)
			orb.Position = UDim2.new(0.5, 0, 0.35, 0)
			orb.Size = UDim2.fromScale(0.5, 0.5)
			orb.SizeConstraint = Enum.SizeConstraint.RelativeXX
			orb.BackgroundColor3 = owned == false and Color3.fromRGB(45, 48, 62) or skin.Main
			orb.BorderSizePixel = 0
			orb.Parent = f
			corner(orb, 100)
		end
		label(f, { Text = owned == false and "???" or skin.Name, Size = math.max(10, math.floor(size * 0.11)), Font = Enum.Font.GothamBold, Color = owned == false and MUTED or TEXT, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 2, 1, -(size * 0.26)), Size2 = UDim2.new(1, -4, 0, size * 0.14) })
		label(f, { Text = skin.Rarity:upper(), Size = math.max(8, math.floor(size * 0.085)), Font = Enum.Font.GothamBold, Color = rc, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 2, 1, -(size * 0.14)), Size2 = UDim2.new(1, -4, 0, size * 0.1) })
		if equipped then
			local tag = label(f, { Text = "EQUIPPED", Size = 9, Font = Enum.Font.GothamBold, Color = GOOD, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 4), Size2 = UDim2.new(1, 0, 0, 12) })
			tag.ZIndex = 3
		end
		return f
	end

	-- ---------- roll animation ----------
	rollOverlay = Instance.new("Frame")
	rollOverlay.Size = UDim2.fromScale(1, 1)
	rollOverlay.BackgroundColor3 = Color3.new(0, 0, 0)
	rollOverlay.BackgroundTransparency = 0.25
	rollOverlay.Visible = false
	rollOverlay.ZIndex = 45
	rollOverlay.Parent = winGui
	local rollPanel = Instance.new("Frame")
	rollPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	rollPanel.Position = UDim2.fromScale(0.5, 0.5)
	rollPanel.Size = UDim2.fromOffset(620, 380)
	rollPanel.BackgroundColor3 = DARK
	rollPanel.BorderSizePixel = 0
	rollPanel.ZIndex = 46
	rollPanel.Parent = rollOverlay
	corner(rollPanel, 14)
	stroke(rollPanel, GOLD, 2, 0.3)
	local rolling = false
	local rebuildShop -- forward
	local totalWeight = 0
	for _, n in ipairs(Config.RarityOrder) do
		totalWeight += Config.Rarities[n].Weight
	end
	local function randomSkin()
		local roll = math.random() * totalWeight
		local chosen = "Common"
		for _, n in ipairs(Config.RarityOrder) do
			roll -= Config.Rarities[n].Weight
			if roll <= 0 then
				chosen = n
				break
			end
		end
		local pool = {}
		for _, sk in ipairs(Config.Skins) do
			if sk.Rarity == chosen then
				table.insert(pool, sk)
			end
		end
		return pool[math.random(1, #pool)]
	end
	local function clearPanel()
		for _, c in ipairs(rollPanel:GetChildren()) do
			if not c:IsA("UICorner") and not c:IsA("UIStroke") then
				c:Destroy()
			end
		end
	end
	local function finishRoll()
		rollOverlay.Visible = false
		rolling = false
		if rebuildShop then
			rebuildShop()
		end
	end
	local function revealSound(rarity)
		if rarity == "Legendary" then
			Sfx.play("victory", { vol = 1 })
		elseif rarity == "Epic" then
			Sfx.play("ping", { vol = 1 })
			Sfx.play("chime", { delay = 0.15 })
		else
			Sfx.play("click")
		end
	end
	local function showSingle(res)
		clearPanel()
		local skin = Config.SkinById[res.Id]
		local rc = rarityColor(res.Rarity)
		label(rollPanel, { Text = res.New and "NEW SKIN!" or "DUPLICATE", Size = 24, Font = Enum.Font.GothamBlack, Color = res.New and GOOD or MUTED, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 22), Size2 = UDim2.new(1, 0, 0, 32) }).ZIndex = 47
		local tile = skinTile(rollPanel, skin, 170, true, false)
		tile.AnchorPoint = Vector2.new(0.5, 0)
		tile.Position = UDim2.new(0.5, 0, 0, 70)
		tile.ZIndex = 47
		local pop = Instance.new("UIScale")
		pop.Scale = 0.2
		pop.Parent = tile
		TweenService:Create(pop, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		label(rollPanel, { Text = res.Rarity:upper(), Size = 16, Font = Enum.Font.GothamBlack, Color = rc, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 250), Size2 = UDim2.new(1, 0, 0, 22) }).ZIndex = 47
		local note = res.New and "Added to your collection." or ("Already owned: +" .. commas(res.Refund) .. " gold")
		label(rollPanel, { Text = note, Size = 14, Color = res.Refund > 0 and GOLD or TEXT, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 274), Size2 = UDim2.new(1, 0, 0, 20) }).ZIndex = 47
		local ok = button(rollPanel, "OK", UDim2.fromOffset(120, 36), true)
		ok.AnchorPoint = Vector2.new(0.5, 0)
		ok.Position = UDim2.new(res.New and 0.62 or 0.5, 0, 0, 316)
		ok.ZIndex = 47
		ok.Activated:Connect(finishRoll)
		if res.New then
			local eq = button(rollPanel, "Equip now", UDim2.fromOffset(120, 36), true, GOOD)
			eq.AnchorPoint = Vector2.new(0.5, 0)
			eq.Position = UDim2.new(0.38, 0, 0, 316)
			eq.ZIndex = 47
			eq.Activated:Connect(function()
				Remotes.ShopAction:FireServer("EquipSkin", res.Id)
				finishRoll()
			end)
		end
		revealSound(res.Rarity)
	end
	local function showMany(results)
		clearPanel()
		label(rollPanel, { Text = "10 ROLL RESULTS", Size = 22, Font = Enum.Font.GothamBlack, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 14), Size2 = UDim2.new(1, 0, 0, 30) }).ZIndex = 47
		local best, newCount, refund = 1, 0, 0
		for i, res in ipairs(results) do
			local col, row = (i - 1) % 5, math.floor((i - 1) / 5)
			local tile = skinTile(rollPanel, Config.SkinById[res.Id], 104, true, false)
			tile.Position = UDim2.new(0, 30 + col * 114, 0, 56 + row * 114)
			tile.ZIndex = 47
			tile.BackgroundTransparency = 1
			local fade = TweenService:Create(tile, TweenInfo.new(0.3), { BackgroundTransparency = 0 })
			task.delay(0.12 * (i - 1), function()
				fade:Play()
				Sfx.play("click", { vol = 0.5, speed = 1 + i * 0.05 })
			end)
			if res.New then
				newCount += 1
				local n = label(tile, { Text = "NEW", Size = 10, Font = Enum.Font.GothamBlack, Color = GOOD, Position = UDim2.new(0, 6, 0, 4), Size2 = UDim2.fromOffset(30, 12) })
				n.ZIndex = 3
			else
				refund += res.Refund
			end
			if Config.RarityOrder[1] and table.find(Config.RarityOrder, res.Rarity) > best then
				best = table.find(Config.RarityOrder, res.Rarity)
			end
		end
		label(rollPanel, { Text = ("%d new   |   +%s gold from duplicates"):format(newCount, commas(refund)), Size = 14, Color = TEXT, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 296), Size2 = UDim2.new(1, 0, 0, 20) }).ZIndex = 47
		local ok = button(rollPanel, "OK", UDim2.fromOffset(120, 36), true)
		ok.AnchorPoint = Vector2.new(0.5, 0)
		ok.Position = UDim2.new(0.5, 0, 0, 326)
		ok.ZIndex = 47
		ok.Activated:Connect(finishRoll)
		task.delay(1.4, function()
			revealSound(Config.RarityOrder[best])
		end)
	end
	local function playRoll(payload)
		local results = payload.Results
		rolling = true
		rollOverlay.Visible = true
		clearPanel()
		if #results > 1 then
			showMany(results)
			return
		end
		local res = results[1]
		label(rollPanel, { Text = "Opening crate...", Size = 20, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 24), Size2 = UDim2.new(1, 0, 0, 28) }).ZIndex = 47
		local TILE, STRIDE, COUNT, WIN = 100, 108, 46, 38
		local clip = Instance.new("Frame")
		clip.AnchorPoint = Vector2.new(0.5, 0)
		clip.Position = UDim2.new(0.5, 0, 0, 100)
		clip.Size = UDim2.fromOffset(560, 130)
		clip.BackgroundColor3 = Color3.fromRGB(12, 14, 20)
		clip.BorderSizePixel = 0
		clip.ClipsDescendants = true
		clip.ZIndex = 47
		clip.Parent = rollPanel
		corner(clip, 10)
		local strip = Instance.new("Frame")
		strip.Size = UDim2.fromOffset(COUNT * STRIDE, 130)
		strip.BackgroundTransparency = 1
		strip.ZIndex = 47
		strip.Parent = clip
		for i = 0, COUNT - 1 do
			local sk = i == WIN and Config.SkinById[res.Id] or randomSkin()
			local tile = skinTile(strip, sk, TILE, true, false)
			tile.Position = UDim2.fromOffset(i * STRIDE + 4, 15)
			tile.ZIndex = 47
		end
		local marker = Instance.new("Frame")
		marker.AnchorPoint = Vector2.new(0.5, 0)
		marker.Position = UDim2.new(0.5, 0, 0, 0)
		marker.Size = UDim2.new(0, 3, 1, 0)
		marker.BackgroundColor3 = GOLD
		marker.BorderSizePixel = 0
		marker.ZIndex = 50
		marker.Parent = clip
		local jitter = math.random(-28, 28)
		local startX = 280 - (TILE / 2 + 4)
		local finalX = 280 - (WIN * STRIDE + TILE / 2 + 4) + jitter
		strip.Position = UDim2.fromOffset(startX, 0)
		local tw = TweenService:Create(strip, TweenInfo.new(4.6, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(finalX, 0) })
		tw:Play()
		task.spawn(function()
			local lastIdx = -1
			while tw.PlaybackState == Enum.PlaybackState.Playing do
				local idx = math.floor((280 - strip.Position.X.Offset) / STRIDE)
				if idx ~= lastIdx then
					lastIdx = idx
					Sfx.play("click", { vol = 0.35, speed = 1.3 })
				end
				task.wait()
			end
		end)
		tw.Completed:Connect(function()
			task.wait(0.5)
			if rollOverlay.Visible then
				showSingle(res)
			end
		end)
	end
	Remotes.ShopResult.OnClientEvent:Connect(function(kind, payload)
		if kind == "Roll" then
			playRoll(payload)
		end
	end)

	-- ---------- sliders and toggles ----------
	local function slider(parent, text, min, max, value, fmt, onChange)
		local row = card(parent, 58)
		label(row, { Text = text, Size = 14, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 14, 0, 6), Size2 = UDim2.new(0.6, 0, 0, 20) })
		local val = label(row, { Text = fmt(value), Size = 14, Font = Enum.Font.GothamBold, Color = GOLD, AlignX = Enum.TextXAlignment.Right, Position = UDim2.new(1, -90, 0, 6), Size2 = UDim2.fromOffset(76, 20) })
		local hit = Instance.new("TextButton")
		hit.Position = UDim2.new(0, 14, 0, 30)
		hit.Size = UDim2.new(1, -28, 0, 22)
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.AutoButtonColor = false
		hit.Parent = row
		local track = Instance.new("Frame")
		track.AnchorPoint = Vector2.new(0, 0.5)
		track.Position = UDim2.new(0, 0, 0.5, 0)
		track.Size = UDim2.new(1, 0, 0, 6)
		track.BackgroundColor3 = Color3.fromRGB(45, 49, 66)
		track.BorderSizePixel = 0
		track.Parent = hit
		corner(track, 3)
		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = ACCENT
		fill.BorderSizePixel = 0
		fill.Parent = track
		corner(fill, 3)
		local knob = Instance.new("Frame")
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Size = UDim2.fromOffset(18, 18)
		knob.BackgroundColor3 = Color3.new(1, 1, 1)
		knob.BorderSizePixel = 0
		knob.Parent = track
		corner(knob, 9)
		local current = value
		local function visual(v)
			current = v
			local a = (v - min) / (max - min)
			fill.Size = UDim2.fromScale(a, 1)
			knob.Position = UDim2.new(a, 0, 0.5, 0)
			val.Text = fmt(v)
		end
		visual(value)
		local dragging = false
		local function fromX(x)
			local w = track.AbsoluteSize.X
			local a = math.clamp((x - track.AbsolutePosition.X) / math.max(w, 1), 0, 1)
			local v = min + (max - min) * a
			visual(v)
			return v
		end
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				onChange(fromX(input.Position.X), false)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				onChange(fromX(input.Position.X), false)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
				dragging = false
				onChange(current, true)
			end
		end)
		return row
	end
	local function toggle(parent, text, value, onChange)
		local row = card(parent, 44)
		label(row, { Text = text, Size = 14, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 14, 0, 0), Size2 = UDim2.new(0.7, 0, 1, 0) })
		local sw = Instance.new("TextButton")
		sw.AnchorPoint = Vector2.new(1, 0.5)
		sw.Position = UDim2.new(1, -14, 0.5, 0)
		sw.Size = UDim2.fromOffset(54, 26)
		sw.Text = ""
		sw.AutoButtonColor = false
		sw.Parent = row
		corner(sw, 13)
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0, 0.5)
		dot.Size = UDim2.fromOffset(20, 20)
		dot.BackgroundColor3 = Color3.new(1, 1, 1)
		dot.BorderSizePixel = 0
		dot.Parent = sw
		corner(dot, 10)
		local state = value
		local function visual()
			sw.BackgroundColor3 = state and GOOD or GreyBtn
			dot.Position = UDim2.new(0, state and 31 or 3, 0.5, 0)
		end
		visual()
		sw.Activated:Connect(function()
			state = not state
			visual()
			Sfx.play("click")
			onChange(state)
		end)
		return row
	end

	-- ---------- SETTINGS ----------
	local settingsM = makeModal("Settings", "Options", 520, 640)
	local localSettings = nil
	local guiScale = Instance.new("UIScale")
	guiScale.Parent = gui
	local winScale = Instance.new("UIScale")
	winScale.Parent = winGui
	local sendTimer = 0
	local function sendSettings()
		sendTimer += 1
		local mine = sendTimer
		task.delay(0.8, function()
			if mine == sendTimer and localSettings then
				Remotes.ShopAction:FireServer("SetSettings", localSettings)
			end
		end)
	end
	local function applySettings()
		local st = localSettings
		if not st then
			return
		end
		Pref.Shake, Pref.Numbers, Pref.Minimap, Pref.Hint = st.Shake, st.Numbers, st.Minimap, st.Hint
		sfxGroup.Volume = Config.SfxVolume * st.Master * st.Effects
		ambGroup.Volume = st.Master
		Config.AmbienceVolume = st.Ambience
		local def = AMBIENCE[currentZoneId] or AMBIENCE.Village
		if (Config.ZoneMusic[currentZoneId] or "") == "" then
			fadeTo({ ambVol = def.vol * Config.AmbienceVolume, speed = def.speed, musicVol = 0 })
		end
		SoundService.AmbientReverb = Config.AmbienceVolume > 0 and def.reverb or Enum.ReverbType.NoReverb
		guiScale.Scale = st.Scale
		winScale.Scale = st.Scale
		mapFrame.Visible = st.Minimap
		mapName.Visible = st.Minimap
		hint.Visible = st.Hint
	end
	local settingsList
	local function buildSettings()
		if settingsList then
			settingsList:Destroy()
		end
		order = 0
		settingsList = newList(settingsM.content)
		local st = localSettings
		local function pctText(v) return math.floor(v * 100 + 0.5) .. "%" end
		slider(settingsList, "Master volume", 0, 1, st.Master, pctText, function(v, final) st.Master = v applySettings() if final then sendSettings() end end)
		slider(settingsList, "Effects volume", 0, 1, st.Effects, pctText, function(v, final) st.Effects = v applySettings() if final then sendSettings() end end)
		slider(settingsList, "Ambience (low rumble)", 0, 1, st.Ambience, pctText, function(v, final) st.Ambience = v applySettings() if final then sendSettings() end end)
		slider(settingsList, "UI size", 0.8, 1.3, st.Scale, pctText, function(v, final) st.Scale = v if final then applySettings() sendSettings() end end)
		toggle(settingsList, "Screen shake", st.Shake, function(v) st.Shake = v applySettings() sendSettings() end)
		toggle(settingsList, "Damage numbers", st.Numbers, function(v) st.Numbers = v applySettings() sendSettings() end)
		toggle(settingsList, "Minimap", st.Minimap, function(v) st.Minimap = v applySettings() sendSettings() end)
		toggle(settingsList, "Controls hint", st.Hint, function(v) st.Hint = v applySettings() sendSettings() end)
		local reset = card(settingsList, 50)
		local rb = button(reset, "Reset to defaults", UDim2.fromOffset(170, 34), true, Color3.fromRGB(190, 70, 80))
		rb.AnchorPoint = Vector2.new(0.5, 0.5)
		rb.Position = UDim2.fromScale(0.5, 0.5)
		rb.Activated:Connect(function()
			localSettings = { Master = 1, Effects = 1, Ambience = 0, Shake = true, Numbers = true, Minimap = true, Hint = true, Scale = 1 }
			applySettings()
			sendSettings()
			buildSettings()
		end)
		local keys = card(settingsList, 150)
		label(keys, { Text = "Controls\nClick: attack     Q F R V: skills     C: dash     H: potion\nK: skill points   P: pets   M: ride   B: shop   L: look   I: stats   O: options\nN: mute   Esc: close windows", Size = 12, Color = MUTED, Wrap = true, AlignY = Enum.TextYAlignment.Top, Position = UDim2.new(0, 14, 0, 10), Size2 = UDim2.new(1, -28, 1, -20) })
	end

	-- ---------- SHOP ----------
	local shopM = makeModal("Shop", "Shop", 680, 640)
	local shopTab = "Crate"
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, 0, 0, 38)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = shopM.content
	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.Parent = tabBar
	local shopBody = Instance.new("Frame")
	shopBody.Position = UDim2.new(0, 0, 0, 46)
	shopBody.Size = UDim2.new(1, 0, 1, -46)
	shopBody.BackgroundTransparency = 1
	shopBody.ClipsDescendants = true
	shopBody.Parent = shopM.content
	local tabButtons = {}
	for _, name in ipairs({ "Crate", "Cosmetics", "Items" }) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(150, 34)
		b.Text = name == "Crate" and "Skin Crate" or name
		b.Font = Enum.Font.GothamBold
		b.TextSize = 14
		b.TextColor3 = TEXT
		b.BorderSizePixel = 0
		b.Parent = tabBar
		corner(b, 8)
		tabButtons[name] = b
		b.Activated:Connect(function()
			shopTab = name
			Sfx.play("click")
			rebuildShop()
		end)
	end
	local shopList
	rebuildShop = function()
		if not data then
			return
		end
		for name, b in pairs(tabButtons) do
			b.BackgroundColor3 = name == shopTab and ACCENT or Color3.fromRGB(36, 40, 56)
		end
		shopM.right.Text = commas(data.Gold) .. " gold"
		if shopList then
			shopList:Destroy()
		end
		order = 0
		shopList = newList(shopBody)
		if shopTab == "Crate" then
			local head = card(shopList, 160)
			label(head, { Text = "Weapon Skin Crate", Size = 20, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 16, 0, 10), Size2 = UDim2.new(1, -32, 0, 26) })
			label(head, { Text = "Skins change how your weapon looks. They never change its stats.", Size = 12, Color = MUTED, Position = UDim2.new(0, 16, 0, 38), Size2 = UDim2.new(1, -32, 0, 18) })
			local pe = Config.Shop.PityEpic - data.Pity.Epic
			local pl = Config.Shop.PityLegendary - data.Pity.Legend
			label(head, { Text = ("Epic or better guaranteed in %d roll%s   |   Legendary guaranteed in %d"):format(pe, pe == 1 and "" or "s", pl), Size = 12, Color = GOLD, Position = UDim2.new(0, 16, 0, 58), Size2 = UDim2.new(1, -32, 0, 18) })
			local odds = {}
			for _, n in ipairs(Config.RarityOrder) do
				table.insert(odds, ("%s %d%%"):format(n, Config.Rarities[n].Weight))
			end
			label(head, { Text = "Odds:  " .. table.concat(odds, "   "), Size = 11, Color = MUTED, Position = UDim2.new(0, 16, 0, 78), Size2 = UDim2.new(1, -32, 0, 16) })
			local free = data.FreeRolls > 0
			local b1 = button(head, free and ("Free roll (%d)"):format(data.FreeRolls) or ("Roll x1   " .. commas(Config.Shop.RollCost) .. "g"), UDim2.fromOffset(190, 40), not rolling and (free or data.Gold >= Config.Shop.RollCost), free and GOOD or nil)
			b1.Position = UDim2.new(0, 16, 1, -52)
			b1.TextSize = 14
			b1.Activated:Connect(function()
				if not rolling then
					Remotes.ShopAction:FireServer("Roll", 1)
				end
			end)
			local b10 = button(head, "Roll x10   " .. commas(Config.Shop.Roll10Cost) .. "g", UDim2.fromOffset(200, 40), not rolling and data.Gold >= Config.Shop.Roll10Cost, Color3.fromRGB(150, 90, 220))
			b10.Position = UDim2.new(0, 218, 1, -52)
			b10.TextSize = 14
			b10.Activated:Connect(function()
				if not rolling then
					Remotes.ShopAction:FireServer("Roll", 10)
				end
			end)
			local owned = 0
			for _ in pairs(data.Skins) do owned += 1 end
			local col = card(shopList, 40)
			label(col, { Text = ("Collection  %d / %d"):format(owned, #Config.Skins), Size = 15, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 16, 0, 0), Size2 = UDim2.new(0.6, 0, 1, 0) })
			label(col, { Text = "Click a skin to equip it", Size = 12, Color = MUTED, AlignX = Enum.TextXAlignment.Right, Position = UDim2.new(1, -216, 0, 0), Size2 = UDim2.fromOffset(200, 40) })
			local gridCard = card(shopList, math.ceil(#Config.Skins / 4) * 132 + 12)
			local grid = Instance.new("UIGridLayout")
			grid.CellSize = UDim2.fromOffset(120, 120)
			grid.CellPadding = UDim2.fromOffset(10, 10)
			grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
			grid.Parent = gridCard
			local pad = Instance.new("UIPadding")
			pad.PaddingTop = UDim.new(0, 8)
			pad.Parent = gridCard
			for _, sk in ipairs(Config.Skins) do
				local has = data.Skins[sk.Id] == true
				local holder = Instance.new("TextButton")
				holder.BackgroundTransparency = 1
				holder.Text = ""
				holder.Parent = gridCard
				skinTile(holder, sk, 120, has, data.Skin == sk.Id).Position = UDim2.new()
				holder.Activated:Connect(function()
					if has then
						Remotes.ShopAction:FireServer("EquipSkin", data.Skin == sk.Id and "" or sk.Id)
						Sfx.play("click")
					end
				end)
			end
		elseif shopTab == "Cosmetics" then
			for _, slot in ipairs({ "Hat", "Cape", "Aura" }) do
				local h = card(shopList, 34)
				h.BackgroundTransparency = 1
				label(h, { Text = slot == "Hat" and "HATS" or slot == "Cape" and "CAPES" or "AURAS", Size = 13, Font = Enum.Font.GothamBold, Color = MUTED, Position = UDim2.new(0, 6, 0, 0), Size2 = UDim2.new(1, 0, 1, 0) })
				for _, it in ipairs(Config.Cosmetics[slot]) do
					local row = card(shopList, 56)
					local dot = Instance.new("Frame")
					dot.Position = UDim2.new(0, 14, 0.5, -12)
					dot.Size = UDim2.fromOffset(24, 24)
					dot.BackgroundColor3 = it.Color
					dot.BorderSizePixel = 0
					dot.Parent = row
					corner(dot, 12)
					label(row, { Text = it.Name, Size = 15, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 52, 0, 0), Size2 = UDim2.new(0.5, 0, 1, 0) })
					local has = data.OwnedCosmetics[it.Id] == true
					local b = button(row, has and "Owned" or ("Buy  " .. commas(it.Price) .. "g"), UDim2.fromOffset(130, 34), not has and data.Gold >= it.Price)
					b.AnchorPoint = Vector2.new(1, 0.5)
					b.Position = UDim2.new(1, -14, 0.5, 0)
					if has then
						b.BackgroundColor3 = Color3.fromRGB(46, 90, 62)
						b.TextColor3 = GOOD
					end
					b.Activated:Connect(function()
						if not has then
							Remotes.ShopAction:FireServer("BuyCosmetic", slot, it.Id)
						end
					end)
				end
			end
			local tip = card(shopList, 40)
			tip.BackgroundTransparency = 1
			label(tip, { Text = "Equip what you own in the Look window (L).", Size = 12, Color = MUTED, Position = UDim2.new(0, 6, 0, 0), Size2 = UDim2.new(1, 0, 1, 0) })
		else
			local info = card(shopList, 44)
			label(info, { Text = ("You have %d potion%s. Press H to drink one."):format(data.Inventory.Potion or 0, (data.Inventory.Potion or 0) == 1 and "" or "s"), Size = 14, Position = UDim2.new(0, 16, 0, 0), Size2 = UDim2.new(1, -32, 1, 0) })
			for i, pack in ipairs(Config.ItemPacks) do
				local row = card(shopList, 60)
				label(row, { Text = ("Health Potion x%d"):format(pack.Qty), Size = 15, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 16, 0, 8), Size2 = UDim2.new(0.5, 0, 0, 20) })
				label(row, { Text = ("Heals %d health each. %d gold per potion."):format(Config.Items.Potion.Heal, math.floor(pack.Price / pack.Qty)), Size = 12, Color = MUTED, Position = UDim2.new(0, 16, 0, 30), Size2 = UDim2.new(0.6, 0, 0, 18) })
				local b = button(row, "Buy  " .. commas(pack.Price) .. "g", UDim2.fromOffset(130, 36), data.Gold >= pack.Price)
				b.AnchorPoint = Vector2.new(1, 0.5)
				b.Position = UDim2.new(1, -14, 0.5, 0)
				b.Activated:Connect(function()
					Remotes.ShopAction:FireServer("BuyItem", i)
				end)
			end
		end
	end

	-- ---------- AVATAR (LOOK) ----------
	local avatarM = makeModal("Avatar", "Look", 800, 680)
	local preview = Instance.new("ViewportFrame")
	preview.Size = UDim2.new(0, 250, 1, 0)
	preview.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
	preview.BorderSizePixel = 0
	preview.Ambient = Color3.fromRGB(190, 190, 200)
	preview.LightColor = Color3.fromRGB(255, 245, 230)
	preview.Parent = avatarM.content
	corner(preview, 10)
	local pvWorld = Instance.new("WorldModel")
	pvWorld.Parent = preview
	local pvCam = Instance.new("Camera")
	preview.CurrentCamera = pvCam
	pvCam.Parent = preview
	local pvClone = nil
	local pvAngle = 0
	local function refreshPreview()
		if pvClone then
			pvClone:Destroy()
			pvClone = nil
		end
		local char = player.Character
		if not char or not char:FindFirstChild("HumanoidRootPart") then
			return
		end
		char.Archivable = true
		local clone = char:Clone()
		for _, d in ipairs(clone:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Animator") then
				d:Destroy()
			elseif d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Trail") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		clone.Parent = pvWorld
		local mount = clone:FindFirstChild("MountModel")
		if mount then
			mount:Destroy()
		end
		pvClone = clone
	end
	RunSvc.RenderStepped:Connect(function(dt)
		if pvClone and pvClone.Parent and avatarM.frame.Visible then
			pvAngle += dt * 0.8
			local hrp = pvClone:FindFirstChild("HumanoidRootPart")
			if hrp then
				local pos = hrp.Position
				pvClone:PivotTo(CFrame.new(pos) * CFrame.Angles(0, pvAngle, 0))
				pvCam.CFrame = CFrame.lookAt(pos + Vector3.new(0, 1.2, -9.5), pos + Vector3.new(0, 0.6, 0))
			end
		end
	end)
	local avList
	local function sendAvatar(patch)
		local av = {}
		for k, v in pairs(data.Avatar) do
			av[k] = v
		end
		for k, v in pairs(patch) do
			av[k] = v
		end
		Remotes.ShopAction:FireServer("SetAvatar", av)
		task.delay(1.2, function()
			if avatarM.frame.Visible then
				refreshPreview()
			end
		end)
	end
	local function swatchRow(parent, titleText, colors, selected, allowNone, onPick)
		local row = card(parent, 40 + math.ceil((#colors + (allowNone and 1 or 0)) / 9) * 40)
		label(row, { Text = titleText, Size = 13, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 14, 0, 6), Size2 = UDim2.new(1, -28, 0, 18) })
		local holder = Instance.new("Frame")
		holder.Position = UDim2.new(0, 10, 0, 30)
		holder.Size = UDim2.new(1, -20, 1, -34)
		holder.BackgroundTransparency = 1
		holder.Parent = row
		local g = Instance.new("UIGridLayout")
		g.CellSize = UDim2.fromOffset(34, 34)
		g.CellPadding = UDim2.fromOffset(6, 6)
		g.Parent = holder
		if allowNone then
			local nb = Instance.new("TextButton")
			nb.Text = "-"
			nb.TextColor3 = MUTED
			nb.Font = Enum.Font.GothamBold
			nb.TextSize = 18
			nb.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
			nb.LayoutOrder = 0
			nb.Parent = holder
			corner(nb, 17)
			stroke(nb, selected == 0 and Color3.new(1, 1, 1) or EDGE, selected == 0 and 3 or 1, 0.1)
			nb.Activated:Connect(function() onPick(0) end)
		end
		for i, c in ipairs(colors) do
			local b = Instance.new("TextButton")
			b.Text = ""
			b.BackgroundColor3 = c
			b.LayoutOrder = i
			b.Parent = holder
			corner(b, 17)
			stroke(b, selected == i and Color3.new(1, 1, 1) or Color3.fromRGB(20, 22, 30), selected == i and 3 or 1.5, selected == i and 0 or 0.3)
			b.Activated:Connect(function() onPick(i) end)
		end
		return row
	end
	local function cosmeticRow(parent, slot, title, current)
		local row = card(parent, 82)
		label(row, { Text = title, Size = 13, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 14, 0, 6), Size2 = UDim2.new(1, -28, 0, 18) })
		local holder = Instance.new("Frame")
		holder.Position = UDim2.new(0, 10, 0, 30)
		holder.Size = UDim2.new(1, -20, 0, 44)
		holder.BackgroundTransparency = 1
		holder.Parent = row
		local lay = Instance.new("UIListLayout")
		lay.FillDirection = Enum.FillDirection.Horizontal
		lay.Padding = UDim.new(0, 6)
		lay.Parent = holder
		local function chip(text, active, enabled, cb)
			local b = button(holder, text, UDim2.fromOffset(86, 34), enabled, active and GOOD or nil)
			b.TextSize = 11
			b.TextWrapped = true
			b.Activated:Connect(cb)
		end
		chip("None", current == "", true, function() sendAvatar({ [slot] = "" }) end)
		for _, it in ipairs(Config.Cosmetics[slot]) do
			local has = data.OwnedCosmetics[it.Id] == true
			chip(has and it.Name or (it.Name .. "\n(shop)"), current == it.Id, has, function() sendAvatar({ [slot] = it.Id }) end)
		end
	end
	local function buildAvatar()
		if avList then
			avList:Destroy()
		end
		order = 0
		local wrap = Instance.new("Frame")
		wrap.Position = UDim2.new(0, 262, 0, 0)
		wrap.Size = UDim2.new(1, -262, 1, 0)
		wrap.BackgroundTransparency = 1
		wrap.Parent = avatarM.content
		avList = wrap
		local list = newList(wrap)
		local av = data.Avatar
		toggle(list, "Use custom look (off = my Roblox outfit)", av.Custom, function(v) sendAvatar({ Custom = v }) end)
		swatchRow(list, "Skin tone", Config.SkinTones, av.SkinIdx, false, function(i) sendAvatar({ SkinIdx = i, Custom = true }) end)
		local outfit = {}
		for _, o in ipairs(Config.OutfitColors) do table.insert(outfit, o.Color) end
		swatchRow(list, "Shirt colour", outfit, av.ShirtIdx, true, function(i) sendAvatar({ ShirtIdx = i, Custom = true }) end)
		swatchRow(list, "Pants colour", outfit, av.PantsIdx, true, function(i) sendAvatar({ PantsIdx = i, Custom = true }) end)
		slider(list, "Height", Config.AvatarScale.Min, Config.AvatarScale.Max, av.Scale, function(v) return string.format("%.2fx", v) end, function(v, final)
			if final then sendAvatar({ Scale = v, Custom = true }) end
		end)
		cosmeticRow(list, "Hat", "Hat", av.Hat)
		cosmeticRow(list, "Cape", "Cape", av.Cape)
		cosmeticRow(list, "Aura", "Aura", av.Aura)
		local skinCard = card(list, 50)
		label(skinCard, { Text = "Weapon skin: " .. (data.Skin ~= "" and Config.SkinById[data.Skin].Name or "none") .. "   (change it in the Shop)", Size = 13, Color = MUTED, Position = UDim2.new(0, 14, 0, 0), Size2 = UDim2.new(1, -28, 1, 0) })
	end

	-- ---------- STATS + ACHIEVEMENTS ----------
	local statsM = makeModal("Stats", "Character", 620, 640)
	local statsTab = "Stats"
	local sTabBar = Instance.new("Frame")
	sTabBar.Size = UDim2.new(1, 0, 0, 38)
	sTabBar.BackgroundTransparency = 1
	sTabBar.Parent = statsM.content
	local sLay = Instance.new("UIListLayout")
	sLay.FillDirection = Enum.FillDirection.Horizontal
	sLay.Padding = UDim.new(0, 8)
	sLay.Parent = sTabBar
	local sBody = Instance.new("Frame")
	sBody.Position = UDim2.new(0, 0, 0, 46)
	sBody.Size = UDim2.new(1, 0, 1, -46)
	sBody.BackgroundTransparency = 1
	sBody.ClipsDescendants = true
	sBody.Parent = statsM.content
	local sButtons = {}
	for _, name in ipairs({ "Stats", "Achievements" }) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(150, 34)
		b.Text = name
		b.Font = Enum.Font.GothamBold
		b.TextSize = 14
		b.TextColor3 = TEXT
		b.BorderSizePixel = 0
		b.Parent = sTabBar
		corner(b, 8)
		sButtons[name] = b
		b.Activated:Connect(function()
			statsTab = name
			Sfx.play("click")
			if statsM.rebuild then statsM.rebuild() end
		end)
	end
	local function countOf(t)
		local n = 0
		for _ in pairs(t) do n += 1 end
		return n
	end
	local ACHIEVEMENTS = {
		{ "First Blood", "Defeat 1 enemy", function(d) return d.Kills end, 1 },
		{ "Monster Hunter", "Defeat 100 enemies", function(d) return d.Kills end, 100 },
		{ "Slayer", "Defeat 1,000 enemies", function(d) return d.Kills end, 1000 },
		{ "Legend of the Wilds", "Defeat 5,000 enemies", function(d) return d.Kills end, 5000 },
		{ "Adventurer", "Reach level 10", function(d) return d.Level end, 10 },
		{ "Ready to Travel", "Reach level 20", function(d) return d.Level end, 20 },
		{ "Veteran", "Reach level 50", function(d) return d.Level end, 50 },
		{ "Ascended", "Reach level 100", function(d) return d.Level end, 100 },
		{ "Collector", "Own 6 weapon skins", function(d) return countOf(d.Skins) end, 6 },
		{ "Master Collector", "Own all 12 weapon skins", function(d) return countOf(d.Skins) end, #Config.Skins },
		{ "Best Friend", "Find a pet", function(d) return countOf(d.OwnedPets) end, 1 },
		{ "Rider", "Find a mount", function(d) return countOf(d.OwnedMounts) end, 1 },
		{ "Fashionista", "Own 5 cosmetics", function(d) return countOf(d.OwnedCosmetics) end, 5 },
		{ "Regular", "Reach a 7 day login streak", function(d) return d.Streak end, 7 },
	}
	local sList
	statsM.rebuild = function()
		if not data then return end
		for name, b in pairs(sButtons) do
			b.BackgroundColor3 = name == statsTab and ACCENT or Color3.fromRGB(36, 40, 56)
		end
		if sList then sList:Destroy() end
		order = 0
		sList = newList(sBody)
		if statsTab == "Stats" then
			local role = Config.Roles[data.Role]
			local gearDmg, gearHp = 0, 0
			for slot, items in pairs(Config.Gear) do
				local g = items[data.Gear[slot]]
				if g then gearDmg += g.Damage gearHp += g.Health end
			end
			local pet = Config.Pets[data.Pet]
			if pet then gearDmg += pet.Damage gearHp += pet.Health end
			local dmg = (role and role.DamageMult or 1) * (1 + Config.DamagePerLevel * (data.Level - 1)) * (1 + gearDmg)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local weapon = Config.Weapons[data.Equipped]
			local rows = {
				{ "Level", ("%d   (Tier %s)"):format(data.Level, data.Tier) },
				{ "Experience", data.MaxLevel and "MAX" or (commas(data.XP) .. " / " .. commas(data.XPNeeded)) },
				{ "Role", data.Role == "None" and "None yet" or data.Role },
				{ "Max health", hum and tostring(math.floor(hum.MaxHealth)) or "-" },
				{ "Damage multiplier", string.format("x%.2f", dmg) },
				{ "Weapon", data.Equipped .. (weapon and ("   (" .. weapon.Damage .. " base damage)") or "") },
				{ "Weapon skin", data.Skin ~= "" and Config.SkinById[data.Skin].Name or "None" },
				{ "Armor / Accessory", (data.Gear.Armor ~= "" and data.Gear.Armor or "-") .. "  /  " .. (data.Gear.Accessory ~= "" and data.Gear.Accessory or "-") },
				{ "Pet / Mount", (data.Pet ~= "" and Config.Pets[data.Pet].Name or "-") .. "  /  " .. (data.Mount ~= "" and Config.Mounts[data.Mount].Name or "-") },
				{ "Skill points", tostring(data.SkillPoints) },
				{ "Enemies defeated", commas(data.Kills) },
				{ "Gold", commas(data.Gold) },
				{ "Login streak", data.Streak .. " day" .. (data.Streak == 1 and "" or "s") },
			}
			for _, r in ipairs(rows) do
				local row = card(sList, 38)
				label(row, { Text = r[1], Size = 13, Color = MUTED, Position = UDim2.new(0, 16, 0, 0), Size2 = UDim2.new(0.4, 0, 1, 0) })
				label(row, { Text = r[2], Size = 14, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Right, Position = UDim2.new(0.4, 0, 0, 0), Size2 = UDim2.new(0.6, -16, 1, 0) })
			end
		else
			local done = 0
			for _, a in ipairs(ACHIEVEMENTS) do
				if a[3](data) >= a[4] then done += 1 end
			end
			local head = card(sList, 38)
			label(head, { Text = ("%d / %d completed"):format(done, #ACHIEVEMENTS), Size = 15, Font = Enum.Font.GothamBold, Color = GOLD, Position = UDim2.new(0, 16, 0, 0), Size2 = UDim2.new(1, -32, 1, 0) })
			for _, a in ipairs(ACHIEVEMENTS) do
				local value = a[3](data)
				local ok = value >= a[4]
				local row = card(sList, 58)
				label(row, { Text = a[1], Size = 14, Font = Enum.Font.GothamBold, Color = ok and GOOD or TEXT, Position = UDim2.new(0, 16, 0, 6), Size2 = UDim2.new(0.6, 0, 0, 18) })
				label(row, { Text = a[2], Size = 12, Color = MUTED, Position = UDim2.new(0, 16, 0, 24), Size2 = UDim2.new(0.6, 0, 0, 16) })
				label(row, { Text = ok and "DONE" or (commas(math.min(value, a[4])) .. " / " .. commas(a[4])), Size = 12, Font = Enum.Font.GothamBold, Color = ok and GOOD or MUTED, AlignX = Enum.TextXAlignment.Right, Position = UDim2.new(1, -110, 0, 6), Size2 = UDim2.fromOffset(94, 18) })
				local back = Instance.new("Frame")
				back.Position = UDim2.new(0, 16, 1, -14)
				back.Size = UDim2.new(1, -32, 0, 6)
				back.BackgroundColor3 = Color3.fromRGB(38, 42, 58)
				back.BorderSizePixel = 0
				back.Parent = row
				corner(back, 3)
				local fill = Instance.new("Frame")
				fill.Size = UDim2.fromScale(math.clamp(value / a[4], 0, 1), 1)
				fill.BackgroundColor3 = ok and GOOD or ACCENT
				fill.BorderSizePixel = 0
				fill.Parent = back
				corner(fill, 3)
			end
		end
	end

	-- ---------- DAILY REWARD ----------
	local dailyM = makeModal("Daily", "Daily Reward", 640, 360)
	local function buildDaily()
		for _, c in ipairs(dailyM.content:GetChildren()) do c:Destroy() end
		label(dailyM.content, { Text = "Log in every day for bigger rewards. Day 7 also gives a free skin roll!", Size = 13, Color = MUTED, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 4), Size2 = UDim2.new(1, 0, 0, 20) })
		local nextDay = data.NextDay or 1
		for day = 1, 7 do
			local f = Instance.new("Frame")
			f.Position = UDim2.new(0.5, -294 + (day - 1) * 84, 0, 40)
			f.Size = UDim2.fromOffset(78, 130)
			local isNext = data.DailyReady and day == nextDay
			local claimed = day < nextDay or (not data.DailyReady and day <= data.Streak)
			f.BackgroundColor3 = isNext and Color3.fromRGB(46, 58, 96) or CARD
			f.BorderSizePixel = 0
			f.Parent = dailyM.content
			corner(f, 10)
			stroke(f, isNext and GOLD or EDGE, isNext and 2.5 or 1, isNext and 0 or 0.4)
			label(f, { Text = "DAY " .. day, Size = 12, Font = Enum.Font.GothamBold, Color = MUTED, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 8), Size2 = UDim2.new(1, 0, 0, 16) })
			label(f, { Text = day == 7 and "ROLL" or "G", Size = day == 7 and 18 or 26, Font = Enum.Font.GothamBlack, Color = day == 7 and Color3.fromRGB(190, 130, 255) or GOLD, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 34), Size2 = UDim2.new(1, 0, 0, 34) })
			label(f, { Text = commas(Config.DailyRewards[day]), Size = 14, Font = Enum.Font.GothamBold, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 76), Size2 = UDim2.new(1, 0, 0, 20) })
			if claimed then
				label(f, { Text = "CLAIMED", Size = 10, Font = Enum.Font.GothamBold, Color = GOOD, AlignX = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 1, -22), Size2 = UDim2.new(1, 0, 0, 14) })
			end
		end
		local claim = button(dailyM.content, data.DailyReady and "Claim reward" or "Come back tomorrow", UDim2.fromOffset(200, 42), data.DailyReady, GOOD)
		claim.AnchorPoint = Vector2.new(0.5, 0)
		claim.Position = UDim2.new(0.5, 0, 0, 200)
		claim.TextSize = 15
		claim.Activated:Connect(function()
			if data.DailyReady then
				Remotes.ShopAction:FireServer("ClaimDaily")
				Sfx.play("victory", { vol = 0.8 })
				task.delay(0.6, closeModals)
			end
		end)
	end

	-- ---------- opening / refreshing ----------
	local function show(name)
		if not data then return end
		local m = modals[name]
		if modalOpen(m) then
			closeModals()
			return
		end
		if name == "Shop" then rebuildShop() openModal(m)
		elseif name == "Settings" then buildSettings() openModal(m)
		elseif name == "Avatar" then buildAvatar() refreshPreview() openModal(m)
		elseif name == "Stats" then m.rebuild() openModal(m)
		elseif name == "Daily" then buildDaily() openModal(m) end
	end
	-- Keep daily rewards accessible without forcing a modal over gameplay on spawn.
	local dailyLauncher=Instance.new("TextButton")
	dailyLauncher.Name="DailyRewardLauncher"
	dailyLauncher.AnchorPoint=Vector2.new(0,1)
	dailyLauncher.Position=UDim2.new(0,14,1,-134)
	dailyLauncher.Size=UDim2.fromOffset(116,36)
	dailyLauncher.Font=Enum.Font.GothamBold
	dailyLauncher.TextSize=12
	dailyLauncher.TextColor3=Color3.fromRGB(245,240,213)
	dailyLauncher.Text="DAILY REWARDS"
	dailyLauncher.BackgroundColor3=GreyBtn
	dailyLauncher.ZIndex=12
	dailyLauncher.Parent=gui
	corner(dailyLauncher,8)
	dailyLauncher.Activated:Connect(function()show("Daily")end)
	Remotes.DataUpdate.OnClientEvent:Connect(function(snap)
		if not localSettings then
			localSettings = {}
			for k, v in pairs(snap.Settings) do localSettings[k] = v end
			applySettings()
		end
		if modalOpen(shopM) and not rolling then rebuildShop() end
		if modalOpen(avatarM) then buildAvatar() end
		if modalOpen(statsM) then statsM.rebuild() end
		if modalOpen(dailyM) then buildDaily() end
		dailyLauncher.Text=snap.DailyReady and "GIFT READY!" or "DAILY REWARDS"
		dailyLauncher.BackgroundColor3=snap.DailyReady and Color3.fromRGB(52,110,78) or GreyBtn
	end)

	-- ---------- second menu row + keys ----------
	local function roundButton2(index, text, callback)
		local b = Instance.new("TextButton")
		b.AnchorPoint = Vector2.new(1, 1)
		b.Position = UDim2.new(1, -14, 0, 194)
		b:SetAttribute("AscensionNavKey", text)
		b.Size = UDim2.fromOffset(46, 46)
		b.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
		b.BackgroundTransparency = 0.06
		b.Text = text
		b.TextColor3 = TEXT
		b.Font = Enum.Font.GothamBold
		b.TextSize = 15
		b.Parent = gui
		corner(b, 23)
		stroke(b, EDGE, 1.5, 0.15)
		b.Activated:Connect(callback)
		return b
	end
	roundButton2(1, "B", function() show("Shop") end)
	roundButton2(2, "L", function() show("Avatar") end)
	roundButton2(3, "I", function() show("Stats") end)
	roundButton2(4, "O", function() show("Settings") end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		local k = input.KeyCode
		if k == Enum.KeyCode.B then show("Shop")
		elseif k == Enum.KeyCode.L then show("Avatar")
		elseif k == Enum.KeyCode.I then show("Stats")
		elseif k == Enum.KeyCode.O then show("Settings") end
	end)

	UI.makeModal, UI.openModal, UI.modalOpen, UI.closeModals = makeModal, openModal, modalOpen, closeModals
	UI.newList, UI.card, UI.button, UI.toggle, UI.slider, UI.stroke, UI.commas = newList, card, button, toggle, slider, stroke, commas
	UI.resetOrder = function()
		order = 0
	end
	UI.nextOrder = nextOrder
end


-- ===== ADMIN PANEL (only shown if the server says you are an admin) =====
do
	local adminAction = Remotes:WaitForChild("AdminAction", 20)
	local adminData = Remotes:WaitForChild("AdminData", 20)
	if not adminAction or not adminData then
		return
	end
	local GOOD = UI.Theme.Palette.Positive
	local BAD = UI.Theme.Palette.Danger
	local GOLD = UI.Theme.Palette.Gold
	local CARD = UI.Theme.Palette.SurfaceRaised
	local isAdmin, info, selected = false, nil, nil
	local built = false

	local function send(action, a, b, c, d, e)
		adminAction:FireServer(action, a, b, c, d, e)
	end
	local function textBox(parent, placeholder, width)
		local tb = Instance.new("TextBox")
		tb.Size = UDim2.fromOffset(width, 34)
		tb.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
		tb.PlaceholderText = placeholder
		tb.PlaceholderColor3 = MUTED
		tb.Text = ""
		tb.TextColor3 = TEXT
		tb.Font = Enum.Font.Gotham
		tb.TextSize = 13
		tb.ClearTextOnFocus = false
		tb.BorderSizePixel = 0
		tb.Parent = parent
		corner(tb, 7)
		UI.stroke(tb, Color3.fromRGB(70, 78, 110), 1, 0.4)
		return tb
	end
	local function fmtTime(sec)
		return ("%dh %02dm"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60))
	end

	local function build()
		built = true
		local m = UI.makeModal("Admin", "Admin Panel", 820, 700)
		m.right.Text = "ADMIN"
		m.right.TextColor3 = BAD
		local tabs, bodies, tabBtns = { "Players", "Editor", "Tools", "Server" }, {}, {}
		local onTabShown = nil
		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(1, 0, 0, 38)
		bar.BackgroundTransparency = 1
		bar.Parent = m.content
		local barLay = Instance.new("UIListLayout")
		barLay.FillDirection = Enum.FillDirection.Horizontal
		barLay.Padding = UDim.new(0, 8)
		barLay.Parent = bar
		local function showTab(name)
			for n, b in pairs(bodies) do
				b.Visible = n == name
				tabBtns[n].BackgroundColor3 = n == name and ACCENT or Color3.fromRGB(36, 40, 56)
			end
		end
		for _, name in ipairs(tabs) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(140, 34)
			b.Text = name
			b.Font = Enum.Font.GothamBold
			b.TextSize = 14
			b.TextColor3 = TEXT
			b.BorderSizePixel = 0
			b.Parent = bar
			corner(b, 8)
			tabBtns[name] = b
			local body = Instance.new("Frame")
			body.Position = UDim2.new(0, 0, 0, 46)
			body.Size = UDim2.new(1, 0, 1, -46)
			body.BackgroundTransparency = 1
			body.ClipsDescendants = true
			body.Visible = false
			body.Parent = m.content
			bodies[name] = body
			b.Activated:Connect(function()
				showTab(name)
				if name == "Editor" and onTabShown then
					onTabShown()
				end
			end)
		end

		-- ================= PLAYERS =================
		local pBody = bodies.Players
		local listFrame = Instance.new("ScrollingFrame")
		listFrame.Size = UDim2.new(1, 0, 0, 110)
		listFrame.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
		listFrame.BorderSizePixel = 0
		listFrame.ScrollBarThickness = 5
		listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
		listFrame.CanvasSize = UDim2.new()
		listFrame.Parent = pBody
		corner(listFrame, 8)
		local listLay = Instance.new("UIListLayout")
		listLay.Padding = UDim.new(0, 3)
		listLay.Parent = listFrame
		local selLabel = label(pBody, { Text = "Select a player above", Size = 14, Font = Enum.Font.GothamBold, Color = GOLD, Position = UDim2.new(0, 4, 0, 116), Size2 = UDim2.new(1, -8, 0, 22) })
		local actions = Instance.new("ScrollingFrame")
		actions.Position = UDim2.new(0, 0, 0, 142)
		actions.Size = UDim2.new(1, 0, 1, -142)
		actions.BackgroundTransparency = 1
		actions.BorderSizePixel = 0
		actions.ScrollBarThickness = 5
		actions.AutomaticCanvasSize = Enum.AutomaticSize.Y
		actions.CanvasSize = UDim2.new()
		actions.Parent = pBody
		local aLay = Instance.new("UIListLayout")
		aLay.Padding = UDim.new(0, 8)
		aLay.SortOrder = Enum.SortOrder.LayoutOrder
		aLay.Parent = actions
		local function needSel()
			if not selected then
				toast("Select a player first.")
				return false
			end
			return true
		end
		local function actionRow(order)
			local row = Instance.new("Frame")
			row.LayoutOrder = order
			row.Size = UDim2.new(1, -8, 0, 36)
			row.BackgroundTransparency = 1
			row.Parent = actions
			local lay = Instance.new("UIListLayout")
			lay.FillDirection = Enum.FillDirection.Horizontal
			lay.Padding = UDim.new(0, 6)
			lay.Parent = row
			return row
		end
		local function act(row, text, color, fn)
			local b = UI.button(row, text, UDim2.fromOffset(112, 34), true, color)
			b.TextSize = 12
			b.Activated:Connect(function()
				if needSel() then
					fn()
				end
			end)
			return b
		end
		local r1 = actionRow(1)
		act(r1, "Go to", nil, function() send("Goto", selected) end)
		act(r1, "Bring", nil, function() send("Bring", selected) end)
		act(r1, "Heal", GOOD, function() send("Heal", selected) end)
		act(r1, "Freeze / thaw", nil, function() send("Freeze", selected) end)
		local r2 = actionRow(2)
		act(r2, "All skins", Color3.fromRGB(150, 90, 220), function() send("GiveAllSkins", selected) end)
		act(r2, "All cosmetics", Color3.fromRGB(150, 90, 220), function() send("GiveAllCosmetics", selected) end)
		act(r2, "Random pet", Color3.fromRGB(150, 90, 220), function()
			local ids = {}
			for id in pairs(Config.Pets) do table.insert(ids, id) end
			send("GivePet", selected, ids[math.random(1, #ids)])
		end)
		act(r2, "Random mount", Color3.fromRGB(150, 90, 220), function()
			local ids = {}
			for id in pairs(Config.Mounts) do table.insert(ids, id) end
			send("GiveMount", selected, ids[math.random(1, #ids)])
		end)
		local r3 = actionRow(3)
		local lvBox = textBox(r3, "level", 90)
		act(r3, "Set level", nil, function() send("SetLevel", selected, tonumber(lvBox.Text)) end)
		local goldBox = textBox(r3, "gold", 110)
		act(r3, "Give gold", GOLD and Color3.fromRGB(190, 150, 40), function() send("GiveGold", selected, tonumber(goldBox.Text)) end)
		local r4 = actionRow(4)
		local reasonBox = textBox(r4, "reason (for kick / ban)", 300)
		act(r4, "Kick", Color3.fromRGB(210, 130, 50), function() send("Kick", selected, reasonBox.Text) end)
		act(r4, "Ban", BAD, function() send("Ban", selected, reasonBox.Text ~= "" and reasonBox.Text or "No reason given") end)
		local r5 = actionRow(5)
		local resetBtn
		resetBtn = act(r5, "Reset progress", BAD, function()
			if resetBtn.Text == "Reset progress" then
				resetBtn.Text = "Click again to confirm"
				task.delay(3, function() resetBtn.Text = "Reset progress" end)
			else
				resetBtn.Text = "Reset progress"
				send("ResetData", selected)
			end
		end)
		resetBtn.Size = UDim2.fromOffset(180, 34)

		local function refreshPlayers()
			for _, c in ipairs(listFrame:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			if not info then return end
			for i, p in ipairs(info.Players) do
				local b = Instance.new("TextButton")
				b.LayoutOrder = i
				b.Size = UDim2.new(1, -8, 0, 30)
				b.BackgroundColor3 = selected == p.UserId and Color3.fromRGB(46, 58, 96) or CARD
				b.BorderSizePixel = 0
				b.Text = ("  %s    Lv %d  %s    %s    %s gold%s%s"):format(p.Name, p.Level, p.Role, p.Zone, UI.commas(p.Gold), p.God and "   [GOD]" or "", p.Frozen and "   [FROZEN]" or "")
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.TextColor3 = TEXT
				b.Font = Enum.Font.Gotham
				b.TextSize = 13
				b.Parent = listFrame
				corner(b, 6)
				b.Activated:Connect(function()
					selected = p.UserId
					selLabel.Text = "Selected: " .. p.Name
					send("GetAccount", p.UserId)
					refreshPlayers()
				end)
			end
		end

		-- ================= TOOLS =================
		local tList = UI.newList(bodies.Tools)
		UI.resetOrder()
		UI.toggle(tList, "God mode (cannot be hurt)", false, function(v) send("God", v) end)
		local flyOn = false
		local flyVel, flyAtt, flyAlign, flyConn, flyChar
		local FLY_SPEED = 85
		local function setFly(on)
			flyOn = on
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if flyConn then flyConn:Disconnect() flyConn = nil end
			if flyVel then flyVel:Destroy() flyVel = nil end
			if flyAlign then flyAlign:Destroy() flyAlign = nil end
			if flyAtt then flyAtt:Destroy() flyAtt = nil end
			if flyChar and flyChar.Parent then
				flyChar:SetAttribute("Flying", nil)
				local fh = flyChar:FindFirstChildOfClass("Humanoid")
				if fh then fh.PlatformStand = false fh.AutoRotate = true end
				local fj = getJoints(flyChar)
				if fj then
					local zero = {}
					for key in pairs(POSE) do zero[key] = 0 end
					fj.cur = zero
					applyPose(fj, zero)
				end
			end
			flyChar = nil
			if not (on and hrp and hum) then
				flyOn = false
				return
			end
			flyChar = char
			char:SetAttribute("Flying", true)
			flyAtt = Instance.new("Attachment")
			flyAtt.Parent = hrp
			flyVel = Instance.new("LinearVelocity")
			flyVel.Attachment0 = flyAtt
			flyVel.MaxForce = 1e7
			flyVel.RelativeTo = Enum.ActuatorRelativeTo.World
			flyVel.VectorVelocity = Vector3.zero
			flyVel.Parent = hrp
			flyAlign = Instance.new("AlignOrientation")
			flyAlign.Mode = Enum.OrientationAlignmentMode.OneAttachment
			flyAlign.Attachment0 = flyAtt
			flyAlign.RigidityEnabled = false
			flyAlign.MaxTorque = 1e7
			flyAlign.Responsiveness = 22
			flyAlign.CFrame = hrp.CFrame.Rotation
			flyAlign.Parent = hrp
			hum.PlatformStand = true
			hum.AutoRotate = false

			local vel = Vector3.zero
			local yaw = math.atan2(-hrp.CFrame.LookVector.X, -hrp.CFrame.LookVector.Z)
			local lean, fwdSpeed = 0, 0
			local pose = {}
			local t0 = os.clock()
			local stopT = 0
			flyConn = RunSvc.PreSimulation:Connect(function(dt)
				if not char.Parent or hum.Health <= 0 or not hrp.Parent then
					setFly(false)
					return
				end
				-- stop the default animations so they cannot fight the flight pose
				stopT -= dt
				if stopT <= 0 then
					stopT = 0.25
					local animator = hum:FindFirstChildOfClass("Animator")
					if animator then
						for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do tr:Stop(0.1) end
					end
					if not hum.PlatformStand then hum.PlatformStand = true end
				end
				local cam = Workspace.CurrentCamera
				local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
				local v = Vector3.zero
				local typing = UserInputService:GetFocusedTextBox() ~= nil
				if not typing then
					if UserInputService:IsKeyDown(Enum.KeyCode.W) then v += look end
					if UserInputService:IsKeyDown(Enum.KeyCode.S) then v -= look end
					if UserInputService:IsKeyDown(Enum.KeyCode.D) then v += right end
					if UserInputService:IsKeyDown(Enum.KeyCode.A) then v -= right end
					if UserInputService:IsKeyDown(Enum.KeyCode.Space) then v += Vector3.yAxis end
					if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then v -= Vector3.yAxis end
				end
				local target = v.Magnitude > 0 and v.Unit * FLY_SPEED or Vector3.zero
				-- smooth acceleration so starting and stopping never jerks
				vel = vel:Lerp(target, 1 - math.exp(-dt * 7))
				flyVel.VectorVelocity = vel

				local speed = vel.Magnitude
				local flat = Vector3.new(vel.X, 0, vel.Z)
				-- face the camera direction while moving, keep the last heading when hovering
				local wantYaw = yaw
				if flat.Magnitude > 4 then
					local f = Vector3.new(look.X, 0, look.Z)
					if f.Magnitude > 0.05 then wantYaw = math.atan2(-f.X, -f.Z) end
				end
				local diff = (wantYaw - yaw + math.pi) % (2 * math.pi) - math.pi
				yaw += diff * (1 - math.exp(-dt * 8))
				-- pitch the whole body forward in the direction of travel (superman lean)
				local fwd = CFrame.Angles(0, yaw, 0).LookVector
				local along = vel:Dot(fwd) / FLY_SPEED
				local wantLean = math.clamp(along, -0.5, 1) * 1.15
				lean += (wantLean - lean) * (1 - math.exp(-dt * 6))
				fwdSpeed += (math.clamp(speed / FLY_SPEED, 0, 1) - fwdSpeed) * (1 - math.exp(-dt * 6))
				flyAlign.CFrame = CFrame.Angles(0, yaw, 0) * CFrame.Angles(-lean, 0, 0)

				-- limb pose: hover = relaxed with a gentle bob, flying = arms forward, legs trailing
				local j = getJoints(char)
				if j and not j.busy then
					local tt = os.clock() - t0
					local s = fwdSpeed
					local want = {
						rx = 0.25 + s * 2.65, lx = 0.25 + s * 2.65,
						rz = 0.35 * (1 - s), lz = -0.35 * (1 - s),
						re = 0.25 * (1 - s), le = 0.25 * (1 - s),
						nx = -0.35 * s,
						rh = -0.1 - 0.35 * s + math.sin(tt * 2.2) * 0.05 * (1 - s),
						lh = 0.1 - 0.15 * s - math.sin(tt * 2.2) * 0.05 * (1 - s),
						rk = -0.2 - 0.25 * s, lk = -0.35 - 0.1 * s,
						dp = math.sin(tt * 2.0) * 0.15 * (1 - s),
					}
					local k = 1 - math.exp(-dt * 9)
					for key in pairs(POSE) do
						pose[key] = (pose[key] or 0) + ((want[key] or 0) - (pose[key] or 0)) * k
					end
					j.cur = pose
					applyPose(j, pose)
				end
			end)
		end
		UI.toggle(tList, "Fly   (W A S D, Space up, Shift down)", false, setFly)
		player.CharacterAdded:Connect(function()
			if flyOn then setFly(false) end
		end)
		UI.slider(tList, "Walk speed", 16, 120, 16, function(v) return math.floor(v) end, function(v, final)
			if final then send("Speed", v) end
		end)
		local function gridCard(titleText, items, height, cb)
			local c = UI.card(tList, height)
			label(c, { Text = titleText, Size = 13, Font = Enum.Font.GothamBold, Color = MUTED, Position = UDim2.new(0, 14, 0, 6), Size2 = UDim2.new(1, -28, 0, 18) })
			local holder = Instance.new("Frame")
			holder.Position = UDim2.new(0, 10, 0, 30)
			holder.Size = UDim2.new(1, -20, 1, -34)
			holder.BackgroundTransparency = 1
			holder.Parent = c
			local g = Instance.new("UIGridLayout")
			g.CellSize = UDim2.fromOffset(120, 32)
			g.CellPadding = UDim2.fromOffset(6, 6)
			g.Parent = holder
			for _, it in ipairs(items) do
				local b = UI.button(holder, it.text, UDim2.fromOffset(120, 32), true)
				b.TextSize = 11
				b.TextWrapped = true
				b.Activated:Connect(function() cb(it.id) end)
			end
		end
		local zones = { { id = "Village", text = "Village" } }
		for _, z in ipairs(Config.Zones) do table.insert(zones, { id = z.Id, text = z.Name }) end
		gridCard("Teleport (ignores the level gate)", zones, 40 + math.ceil(#zones / 6) * 38, function(id) send("Teleport", id) end)
		local enemyIds = {}
		for id in pairs(Config.Enemies) do table.insert(enemyIds, id) end
		table.sort(enemyIds)
		local enemies = {}
		for _, id in ipairs(enemyIds) do table.insert(enemies, { id = id, text = (Config.EnemyDisplayNames[id] or id) .. (Config.Enemies[id].Boss and " (boss)" or "") }) end
		gridCard("Spawn an enemy in front of you", enemies, 40 + math.ceil(#enemies / 6) * 38, function(id) send("Spawn", id) end)
		local kill = UI.card(tList, 52)
		local kb = UI.button(kill, "Defeat every enemy on the server", UDim2.fromOffset(280, 36), true, BAD)
		kb.AnchorPoint = Vector2.new(0, 0.5)
		kb.Position = UDim2.new(0, 14, 0.5, 0)
		kb.Activated:Connect(function() send("KillEnemies") end)

		-- ================= SERVER =================
		local sList = UI.newList(bodies.Server)
		UI.resetOrder()
		local statCard = UI.card(sList, 110)
		local statLabel = label(statCard, { Text = "Loading...", Size = 13, Wrap = true, AlignY = Enum.TextYAlignment.Top, Position = UDim2.new(0, 14, 0, 10), Size2 = UDim2.new(1, -28, 1, -20) })
		local annCard = UI.card(sList, 56)
		local annBox = textBox(annCard, "Announcement shown to every player", 470)
		annBox.Position = UDim2.new(0, 14, 0.5, -17)
		local annBtn = UI.button(annCard, "Announce", UDim2.fromOffset(120, 34), true, GOOD)
		annBtn.Position = UDim2.new(0, 496, 0.5, -17)
		annBtn.Activated:Connect(function()
			if annBox.Text ~= "" then send("Announce", annBox.Text) annBox.Text = "" end
		end)
		local xpCard = UI.card(sList, 90)
		label(xpCard, { Text = "Bonus XP event (applies to everyone)", Size = 13, Font = Enum.Font.GothamBold, Color = MUTED, Position = UDim2.new(0, 14, 0, 6), Size2 = UDim2.new(1, -28, 0, 18) })
		local xpRow = Instance.new("Frame")
		xpRow.Position = UDim2.new(0, 10, 0, 34)
		xpRow.Size = UDim2.new(1, -20, 0, 40)
		xpRow.BackgroundTransparency = 1
		xpRow.Parent = xpCard
		local xl = Instance.new("UIListLayout")
		xl.FillDirection = Enum.FillDirection.Horizontal
		xl.Padding = UDim.new(0, 6)
		xl.Parent = xpRow
		for _, e in ipairs({ { "2x for 10 min", 2, 10 }, { "3x for 10 min", 3, 10 }, { "5x for 30 min", 5, 30 }, { "End event", 1, 0 } }) do
			local b = UI.button(xpRow, e[1], UDim2.fromOffset(130, 36), true, e[3] == 0 and BAD or nil)
			b.Activated:Connect(function() send("XPEvent", e[2], e[3]) end)
		end
		UI.toggle(sList, "Test mode: nobody's progress is saved on this server", false, function(v) send("TestMode", v) end)
		local banCard = UI.card(sList, 56)
		local banBox = textBox(banCard, "UserId to unban", 200)
		banBox.Position = UDim2.new(0, 14, 0.5, -17)
		local unb = UI.button(banCard, "Unban", UDim2.fromOffset(100, 34), true)
		unb.Position = UDim2.new(0, 224, 0.5, -17)
		unb.Activated:Connect(function()
			local id = tonumber(banBox.Text)
			if id then send("Unban", id) banBox.Text = "" end
		end)
		local logCard = UI.card(sList, 260)
		label(logCard, { Text = "Recent admin actions", Size = 13, Font = Enum.Font.GothamBold, Color = MUTED, Position = UDim2.new(0, 14, 0, 6), Size2 = UDim2.new(1, -28, 0, 18) })
		local logLabel = label(logCard, { Text = "-", Size = 12, Wrap = true, Color = TEXT, AlignY = Enum.TextYAlignment.Top, Position = UDim2.new(0, 14, 0, 28), Size2 = UDim2.new(1, -28, 1, -36) })

		local function refreshServer()
			if not info then return end
			local en = {}
			for k, v in pairs(info.Enemies) do table.insert(en, (Config.EnemyDisplayNames[k] or k) .. " " .. v) end
			table.sort(en)
			statLabel.Text = ("Players %d   |   Uptime %s   |   Memory %d MB   |   Place version %s\nEnemies alive: %d   (%s)\nXP event: %s   |   Saving: %s\nBans seen on this server: %d"):format(
				#info.Players, fmtTime(info.Uptime), info.Memory, tostring(info.PlaceVersion), info.EnemyTotal, table.concat(en, ", "):sub(1, 230),
				info.XPMult > 1 and (info.XPMult .. "x, " .. math.ceil(info.XPLeft / 60) .. " min left") or "none", info.NoSave and "OFF (test mode)" or "on", #info.Bans)
			logLabel.Text = #info.Log > 0 and table.concat(info.Log, "\n") or "Nothing yet."
		end

		-- ================= EDITOR =================
		local eBody = bodies.Editor
		local eHead = label(eBody, { Text = "Select a player in the Players tab, then edit their account here.", Size = 14, Font = Enum.Font.GothamBold, Color = GOLD, Position = UDim2.new(0, 4, 0, 0), Size2 = UDim2.new(1, -8, 0, 24) })
		local eHolder = Instance.new("Frame")
		eHolder.Position = UDim2.new(0, 0, 0, 28)
		eHolder.Size = UDim2.new(1, 0, 1, -28)
		eHolder.BackgroundTransparency = 1
		eHolder.ClipsDescendants = true
		eHolder.Parent = eBody
		local eList = nil
		local acct = nil
		local ON, OFF = Color3.fromRGB(46, 120, 76), Color3.fromRGB(44, 48, 64)
		onTabShown = function()
			if selected then
				send("GetAccount", selected)
			end
		end

		local function header(text)
			local h = UI.card(eList, 34)
			h.BackgroundTransparency = 1
			label(h, { Text = text, Size = 14, Font = Enum.Font.GothamBold, Color = GOLD, Position = UDim2.new(0, 6, 0, 8), Size2 = UDim2.new(1, -12, 0, 20) })
		end
		local function numberRow(labelText, value, hint, onSet)
			local row = UI.card(eList, 46)
			label(row, { Text = labelText, Size = 13, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 14, 0, 4), Size2 = UDim2.new(0.55, 0, 0, 20) })
			if hint then
				label(row, { Text = hint, Size = 11, Color = MUTED, Position = UDim2.new(0, 14, 0, 24), Size2 = UDim2.new(0.55, 0, 0, 16) })
			end
			local tb = textBox(row, "", 110)
			tb.Position = UDim2.new(1, -250, 0.5, -17)
			tb.Text = tostring(value)
			local set = UI.button(row, "Set", UDim2.fromOffset(70, 34), true)
			set.Position = UDim2.new(1, -130, 0.5, -17)
			local function commit()
				local n = tonumber(tb.Text)
				if n then onSet(n) end
			end
			set.Activated:Connect(commit)
			tb.FocusLost:Connect(function(enter)
				if enter then commit() end
			end)
		end
		local function chipGrid(titleText, options, isOn, onClick, cell)
			cell = cell or 150
			local perRow = math.max(1, math.floor(700 / (cell + 6)))
			local rows = math.max(1, math.ceil(#options / perRow))
			local card = UI.card(eList, 34 + rows * 38)
			label(card, { Text = titleText, Size = 13, Font = Enum.Font.GothamBold, Color = MUTED, Position = UDim2.new(0, 14, 0, 6), Size2 = UDim2.new(1, -28, 0, 18) })
			local holder = Instance.new("Frame")
			holder.Position = UDim2.new(0, 10, 0, 30)
			holder.Size = UDim2.new(1, -20, 1, -34)
			holder.BackgroundTransparency = 1
			holder.Parent = card
			local g = Instance.new("UIGridLayout")
			g.CellSize = UDim2.fromOffset(cell, 32)
			g.CellPadding = UDim2.fromOffset(6, 6)
			g.SortOrder = Enum.SortOrder.LayoutOrder
			g.Parent = holder
			for i, o in ipairs(options) do
				local on = isOn(o.id)
				local b = UI.button(holder, o.text, UDim2.fromOffset(cell, 32), true, on and ON or OFF)
				b.LayoutOrder = i
				b.TextSize = 11
				b.TextWrapped = true
				b.TextColor3 = on and Color3.fromRGB(170, 255, 200) or MUTED
				b.Activated:Connect(function() onClick(o.id, on) end)
			end
		end
		local function edit(kind, key, value, extra)
			send("Edit", acct.UserId, kind, key, value, extra)
		end
		local function sortedKeys(t)
			local k = {}
			for id in pairs(t) do table.insert(k, id) end
			table.sort(k)
			return k
		end
		local function withNone(opts)
			local out = { { id = "", text = "None" } }
			for _, o in ipairs(opts) do table.insert(out, o) end
			return out
		end

		local function buildEditor()
			if not acct then return end
			local keep = eList and eList.CanvasPosition
			if eList then eList:Destroy() end
			UI.resetOrder()
			eList = UI.newList(eHolder)
			if keep then
				task.defer(function() eList.CanvasPosition = keep end)
			end
			eHead.Text = ("Editing %s   (UserId %d)   -   changes apply instantly"):format(acct.Name, acct.UserId)

			header("PROGRESS")
			numberRow("Level", acct.Level, "1 - " .. Config.MaxLevel .. " (resets XP)", function(n) edit("num", "Level", n) end)
			numberRow("XP", acct.XP, nil, function(n) edit("num", "XP", n) end)
			numberRow("Gold", acct.Gold, nil, function(n) edit("num", "Gold", n) end)
			numberRow("Enemies defeated", acct.Kills, nil, function(n) edit("num", "Kills", n) end)
			numberRow("Free skin rolls", acct.FreeRolls, nil, function(n) edit("num", "FreeRolls", n) end)
			numberRow("Crate pity: rolls since last Epic", acct.Pity.Epic, "Epic is guaranteed at " .. Config.Shop.PityEpic - 1, function(n) edit("pity", "Epic", n) end)
			numberRow("Crate pity: rolls since last Legendary", acct.Pity.Legend, "Legendary is guaranteed at " .. Config.Shop.PityLegendary - 1, function(n) edit("pity", "Legend", n) end)
			chipGrid("Role", { { id = "None", text = "None" }, { id = "Warrior", text = "Warrior" }, { id = "Archer", text = "Archer" }, { id = "Mage", text = "Mage" } },
				function(id) return acct.Role == id end, function(id) edit("role", nil, id) end, 120)

			header("ACCOUNT MODIFIERS  (cooldowns and power, 1 = normal)")
			for _, def in ipairs(Config.ModDefs) do
				numberRow(def.Label, acct.Mods[def.Key] or 1, def.Hint .. ("   (%.1f - %.0f)"):format(def.Min, def.Max), function(n) edit("mod", def.Key, n) end)
			end

			header("SKILL RANKS  (0 - " .. Config.MaxSkillRank .. ")")
			for _, k in ipairs({ "Q", "F", "R", "V" }) do
				numberRow("Skill " .. k, acct.SkillRanks[k] or 0, k == "V" and "4th skill: 1 or more = learned" or nil, function(n) edit("rank", k, n) end)
			end

			header("WEAPON SKINS")
			local skinOpts = {}
			for _, sk in ipairs(Config.Skins) do table.insert(skinOpts, { id = sk.Id, text = sk.Name .. " (" .. sk.Rarity:sub(1, 1) .. ")" }) end
			chipGrid("Owned  (click to give / remove)", skinOpts, function(id) return acct.Skins[id] == true end, function(id, on) edit("toggle", "Skins", not on, id) end)
			local ownedSkin = {}
			for _, o in ipairs(skinOpts) do if acct.Skins[o.id] then table.insert(ownedSkin, o) end end
			chipGrid("Equipped skin", withNone(ownedSkin), function(id) return acct.Skin == id end, function(id) edit("equip", "Skin", id) end)

			header("COSMETICS")
			for _, slot in ipairs({ "Hat", "Cape", "Aura" }) do
				local opts = {}
				for _, it in ipairs(Config.Cosmetics[slot]) do table.insert(opts, { id = it.Id, text = it.Name }) end
				chipGrid(slot .. "s owned", opts, function(id) return acct.OwnedCosmetics[id] == true end, function(id, on) edit("toggle", "OwnedCosmetics", not on, id) end)
				chipGrid("Equipped " .. slot:lower(), withNone(opts), function(id) return acct.Avatar[slot] == id end, function(id) edit("equip", slot, id) end)
			end

			header("PETS AND MOUNTS")
			local petOpts, mountOpts = {}, {}
			for _, id in ipairs(Config.PetOrder) do table.insert(petOpts, { id = id, text = Config.Pets[id].Name }) end
			for _, id in ipairs(Config.MountOrder) do table.insert(mountOpts, { id = id, text = Config.Mounts[id].Name }) end
			chipGrid("Pets owned", petOpts, function(id) return acct.OwnedPets[id] == true end, function(id, on) edit("toggle", "OwnedPets", not on, id) end)
			chipGrid("Active pet", withNone(petOpts), function(id) return acct.Pet == id end, function(id) edit("equip", "Pet", id) end)
			chipGrid("Mounts owned", mountOpts, function(id) return acct.OwnedMounts[id] == true end, function(id, on) edit("toggle", "OwnedMounts", not on, id) end)
			chipGrid("Active mount", withNone(mountOpts), function(id) return acct.Mount == id end, function(id) edit("equip", "Mount", id) end)

			header("WEAPONS AND GEAR")
			local weaponOpts = {}
			for _, id in ipairs(sortedKeys(Config.Weapons)) do table.insert(weaponOpts, { id = id, text = id }) end
			chipGrid("Weapons owned", weaponOpts, function(id) return acct.Weapons[id] == true end, function(id, on) edit("toggle", "Weapons", not on, id) end)
			chipGrid("Equipped weapon", weaponOpts, function(id) return acct.Equipped == id end, function(id) edit("equip", "Weapon", id) end)
			for _, slot in ipairs({ "Armor", "Accessory" }) do
				local opts = {}
				for _, id in ipairs(sortedKeys(Config.Gear[slot])) do table.insert(opts, { id = id, text = id }) end
				chipGrid(slot .. " owned", opts, function(id) return acct.OwnedGear[id] == true end, function(id, on) edit("toggle", "OwnedGear", not on, id) end)
				chipGrid("Equipped " .. slot:lower(), withNone(opts), function(id) return acct.Gear[slot] == id end, function(id) edit("equip", slot, id) end)
			end

			header("QUESTS")
			for _, q in ipairs(Config.Quests) do
				local st = acct.Quests[q.Id]
				local row = UI.card(eList, 50)
				label(row, { Text = q.Name .. (q.Zone and ("  (" .. q.Zone .. ")") or ""), Size = 13, Font = Enum.Font.GothamBold, Position = UDim2.new(0, 14, 0, 4), Size2 = UDim2.new(0.4, 0, 0, 20) })
				label(row, { Text = st and (st.state .. " " .. st.progress .. "/" .. q.Count) or ("not started   goal " .. q.Count), Size = 11, Color = MUTED, Position = UDim2.new(0, 14, 0, 26), Size2 = UDim2.new(0.4, 0, 0, 16) })
				local holder = Instance.new("Frame")
				holder.Position = UDim2.new(0.42, 0, 0.5, -17)
				holder.Size = UDim2.new(0.58, -10, 0, 34)
				holder.BackgroundTransparency = 1
				holder.Parent = row
				local lay = Instance.new("UIListLayout")
				lay.FillDirection = Enum.FillDirection.Horizontal
				lay.Padding = UDim.new(0, 5)
				lay.Parent = holder
				local pbox = textBox(holder, "prog", 56)
				pbox.Text = st and tostring(st.progress) or ""
				for _, opt in ipairs({ { "none", "None" }, { "active", "Active" }, { "done", "Done" } }) do
					local cur = (st and st.state or "none") == opt[1]
					local b = UI.button(holder, opt[2], UDim2.fromOffset(62, 34), true, cur and ON or OFF)
					b.TextSize = 11
					b.Activated:Connect(function() edit("quest", q.Id, opt[1], tonumber(pbox.Text)) end)
				end
			end

			header("QUICK ACTIONS")
			local bulk = UI.card(eList, 56)
			local holder = Instance.new("Frame")
			holder.Position = UDim2.new(0, 10, 0.5, -17)
			holder.Size = UDim2.new(1, -20, 0, 34)
			holder.BackgroundTransparency = 1
			holder.Parent = bulk
			local lay = Instance.new("UIListLayout")
			lay.FillDirection = Enum.FillDirection.Horizontal
			lay.Padding = UDim.new(0, 8)
			lay.Parent = holder
			for _, q in ipairs({ { "Unlock everything", "UnlockAll" }, { "Max all skills", "MaxSkills" }, { "Complete all quests", "CompleteQuests" }, { "Reset modifiers", "ResetMods" } }) do
				local b = UI.button(holder, q[1], UDim2.fromOffset(160, 34), true, Color3.fromRGB(150, 90, 220))
				b.TextSize = 12
				b.Activated:Connect(function() edit("bulk", q[2]) end)
			end
		end

		adminData.OnClientEvent:Connect(function(kind, payload)
			if kind == "Account" and payload then
				-- only show the player you selected
				if selected == nil or payload.UserId == selected then
					selected = payload.UserId
					acct = payload
					buildEditor()
				end
			end
		end)

		adminData.OnClientEvent:Connect(function(kind, payload)
			if kind == "Info" then
				info = payload
				refreshPlayers()
				refreshServer()
			end
		end)
		showTab("Players")
		-- poll the server while the panel is open
		task.spawn(function()
			while true do
				task.wait(2)
				if UI.modalOpen(m) then
					send("Info")
				end
			end
		end)
		return m
	end

	local adminModal
	local function toggleAdmin()
		if not isAdmin then
			return
		end
		local firstOpen = not built
		if firstOpen then
			adminModal = build()
			local frame = adminModal.frame
			local layer = frame.Parent
			frame:GetPropertyChangedSignal("Visible"):Connect(function()
				layer:SetAttribute("AdminModalOpen", frame.Visible and isAdmin)
				if player:GetAttribute("Immersive3D") then layer.Enabled = frame.Visible and isAdmin end
			end)
		end
		if not firstOpen and UI.modalOpen(adminModal) and adminModal.frame.Parent.Enabled then
			UI.closeModals()
		else
			UI.openModal(adminModal)
			adminModal.frame.Parent:SetAttribute("AdminModalOpen", true)
			if player:GetAttribute("Immersive3D") then adminModal.frame.Parent.Enabled = true end
			send("Info")
		end
	end

	adminData.OnClientEvent:Connect(function(kind, payload)
		if kind == "Role" and payload == true and not isAdmin then
			isAdmin = true
			local gui2 = gui
			local b = Instance.new("TextButton")
			b.AnchorPoint = Vector2.new(1, 1)
			b.Position = UDim2.new(1, -14, 0, 194)
			b:SetAttribute("AscensionNavKey", "ADM")
			b.Size = UDim2.fromOffset(46, 46)
			b.BackgroundColor3 = Color3.fromRGB(70, 28, 36)
			b.Text = "ADM"
			b.TextColor3 = TEXT
			b.Font = Enum.Font.GothamBold
			b.TextSize = 12
			b.Parent = gui2
			corner(b, 23)
			UI.stroke(b, BAD, 1.5, 0.1)
			b.Activated:Connect(toggleAdmin)
			local launcher = Instance.new("ScreenGui")
			launcher.Name = "AscensionAdminLauncher"
			launcher.ResetOnSpawn = false
			launcher.DisplayOrder = 19
			local button = Instance.new("TextButton")
			button.Name = "AdminLaunch"
			button.AnchorPoint = Vector2.new(1,0)
			button.Position = UDim2.new(1,-16,0,14)
			button.Size = UDim2.fromOffset(98,36)
			button.BackgroundColor3 = Color3.fromRGB(70,28,36)
			button.TextColor3 = TEXT
			button.Text = "ADMIN  F2"
			button.Font = Enum.Font.GothamBold
			button.TextSize = 12
			corner(button,9)
			button.Parent = launcher
			button.Activated:Connect(toggleAdmin)
			local function syncLauncher()
				button.Visible = isAdmin and player:GetAttribute("Immersive3D")==true
			end
			player:GetAttributeChangedSignal("Immersive3D"):Connect(syncLauncher)
			syncLauncher()
			launcher.Parent = player:WaitForChild("PlayerGui")
			toast("Admin tools unlocked (F2 or the ADM button).")
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F2 then
			toggleAdmin()
		end
	end)
	task.delay(4, function()
		send("Hello") -- the server only answers if you really are an admin
	end)
end
