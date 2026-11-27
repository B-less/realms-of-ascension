local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UITheme = {}

UITheme.Palette = {
	Background = Color3.fromRGB(15, 17, 21),
	Surface = Color3.fromRGB(24, 27, 33),
	SurfaceRaised = Color3.fromRGB(31, 35, 43),
	SurfaceHover = Color3.fromRGB(38, 43, 52),
	Accent = Color3.fromRGB(96, 132, 255),
	AccentHover = Color3.fromRGB(116, 148, 255),
	Text = Color3.fromRGB(241, 243, 247),
	TextMuted = Color3.fromRGB(158, 164, 176),
	Stroke = Color3.fromRGB(73, 80, 94),
	Positive = Color3.fromRGB(88, 196, 125),
	Warning = Color3.fromRGB(234, 182, 76),
	Danger = Color3.fromRGB(224, 92, 92),
	Gold = Color3.fromRGB(238, 196, 82),
	Scrim = Color3.fromRGB(7, 8, 11),
}

UITheme.Fonts = {
	Regular = Enum.Font.Gotham,
	Medium = Enum.Font.GothamMedium,
	Bold = Enum.Font.GothamBold,
	Black = Enum.Font.GothamBlack,
}

UITheme.Type = {
	Caption = 11,
	Body = 13,
	Button = 13,
	Subtitle = 16,
	Title = 22,
	Display = 30,
}

UITheme.Radius = {
	Small = 6,
	Medium = 10,
	Large = 14,
	Pill = 999,
}

UITheme.Spacing = {
	XS = 4,
	S = 8,
	M = 12,
	L = 16,
	XL = 24,
}

UITheme.Stroke = {
	Color = UITheme.Palette.Stroke,
	Transparency = 0.62,
	Thickness = 1,
}

UITheme.Tween = {
	Fast = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Open = TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Close = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
}

local activeTweens = setmetatable({}, { __mode = "k" })

local function cancelTween(instance)
	local tween = activeTweens[instance]
	if tween then
		tween:Cancel()
		activeTweens[instance] = nil
	end
end

local function ensureCorner(instance, radius)
	local corner = instance:FindFirstChildOfClass("UICorner")
	if not corner then
		corner = Instance.new("UICorner")
		corner.Parent = instance
	end
	corner.CornerRadius = UDim.new(0, radius or UITheme.Radius.Medium)
	return corner
end

local function ensureStroke(instance, transparency)
	local stroke = instance:FindFirstChildOfClass("UIStroke")
	if not stroke then
		stroke = Instance.new("UIStroke")
		stroke.Parent = instance
	end
	stroke.Color = UITheme.Stroke.Color
	stroke.Thickness = UITheme.Stroke.Thickness
	stroke.Transparency = transparency or UITheme.Stroke.Transparency
	return stroke
end

local function trackTween(instance, tween)
	cancelTween(instance)
	activeTweens[instance] = tween
	local connection
	connection = tween.Completed:Connect(function()
		if activeTweens[instance] == tween then
			activeTweens[instance] = nil
		end
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end)
	tween:Play()
	return tween
end

function UITheme.applyScreenGui(gui)
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = true
end

function UITheme.makeResponsiveScale(root, options)
	options = options or {}
	local scale = root:FindFirstChild("UIThemeScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "UIThemeScale"
		scale.Parent = root
	end

	local minScale = options.MinScale or 0.78
	local maxScale = options.MaxScale or 1
	local reference = options.Reference or Vector2.new(1280, 720)

	local connection
	local function update()
		local camera = Workspace.CurrentCamera
		local viewport = camera and camera.ViewportSize or reference
		local factor = math.min(viewport.X / reference.X, viewport.Y / reference.Y)
		scale.Scale = math.clamp(factor, minScale, maxScale)
	end

	local camera = Workspace.CurrentCamera
	if camera then
		connection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
	update()

	root.Destroying:Connect(function()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end)

	return scale
end

function UITheme.makePanel(parent, props)
	props = props or {}
	local panel = Instance.new("Frame")
	panel.Name = props.Name or "Panel"
	panel.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
	panel.Position = props.Position or UDim2.fromScale(0.5, 0.5)
	panel.Size = props.Size or UDim2.fromScale(0.9, 0.82)
	panel.BackgroundColor3 = props.BackgroundColor3 or UITheme.Palette.Surface
	panel.BackgroundTransparency = props.BackgroundTransparency or 0
	panel.BorderSizePixel = 0
	panel.Visible = props.Visible ~= false
	panel.Parent = parent
	ensureCorner(panel, props.Radius or UITheme.Radius.Large)
	ensureStroke(panel, props.StrokeTransparency)
	return panel
end

function UITheme.makeLabel(parent, props)
	props = props or {}
	local label = Instance.new("TextLabel")
	label.Name = props.Name or "Label"
	label.BackgroundTransparency = 1
	label.Text = props.Text or ""
	label.Font = props.Font or UITheme.Fonts.Regular
	label.TextSize = props.TextSize or UITheme.Type.Body
	label.TextColor3 = props.TextColor3 or UITheme.Palette.Text
	label.TextTransparency = props.TextTransparency or 0
	label.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	label.TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center
	label.TextWrapped = props.TextWrapped or false
	label.AnchorPoint = props.AnchorPoint or Vector2.zero
	label.Position = props.Position or UDim2.new()
	label.Size = props.Size or UDim2.new(1, 0, 0, 20)
	label.Visible = props.Visible ~= false
	label.ZIndex = props.ZIndex or 1
	label.Parent = parent
	return label
end

function UITheme.makeButton(parent, props)
	props = props or {}
	local button = Instance.new("TextButton")
	button.Name = props.Name or "Button"
	button.AutoButtonColor = false
	button.Text = props.Text or ""
	button.Font = props.Font or UITheme.Fonts.Bold
	button.TextSize = props.TextSize or UITheme.Type.Button
	button.TextColor3 = props.TextColor3 or UITheme.Palette.Text
	button.BackgroundColor3 = props.BackgroundColor3 or UITheme.Palette.Accent
	button.BackgroundTransparency = props.BackgroundTransparency or 0
	button.BorderSizePixel = 0
	button.AnchorPoint = props.AnchorPoint or Vector2.zero
	button.Position = props.Position or UDim2.new()
	button.Size = props.Size or UDim2.new(0, 120, 0, 36)
	button.Selectable = props.Selectable ~= false
	button.Visible = props.Visible ~= false
	button.ZIndex = props.ZIndex or 1
	button.Parent = parent
	ensureCorner(button, props.Radius or UITheme.Radius.Medium)
	ensureStroke(button, props.StrokeTransparency or 0.72)

	local scale = Instance.new("UIScale")
	scale.Name = "PressScale"
	scale.Parent = button

	local hoverColor = props.HoverColor3 or UITheme.Palette.AccentHover
	local hoverBaseColor = button.BackgroundColor3
	local pressTween
	local connections = {}

	local function tweenScale(value)
		if pressTween then
			pressTween:Cancel()
			pressTween = nil
		end
		pressTween = TweenService:Create(scale, UITheme.Tween.Fast, { Scale = value })
		pressTween:Play()
	end

	table.insert(connections, button.MouseEnter:Connect(function()
		hoverBaseColor = button.BackgroundColor3
		if button.Active then
			button.BackgroundColor3 = hoverColor
		end
	end))
	table.insert(connections, button.MouseLeave:Connect(function()
		button.BackgroundColor3 = hoverBaseColor
		tweenScale(1)
	end))
	table.insert(connections, button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA then
			tweenScale(0.96)
		end
	end))
	table.insert(connections, button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA then
			tweenScale(1)
		end
	end))
	button.Destroying:Connect(function()
		if pressTween then
			pressTween:Cancel()
			pressTween = nil
		end
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		table.clear(connections)
	end)

	return button
end

function UITheme.tweenOpen(panel)
	cancelTween(panel)
	panel.Visible = true
	local scale = panel:FindFirstChild("OpenScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "OpenScale"
		scale.Parent = panel
	end
	scale.Scale = 0.96
	panel.BackgroundTransparency = math.max(panel.BackgroundTransparency, 0.08)

	local tween = TweenService:Create(scale, UITheme.Tween.Open, { Scale = 1 })
	return trackTween(panel, tween)
end

function UITheme.tweenClose(panel, onClosed)
	cancelTween(panel)
	local scale = panel:FindFirstChild("OpenScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "OpenScale"
		scale.Parent = panel
	end

	local tween = TweenService:Create(scale, UITheme.Tween.Close, { Scale = 0.97 })
	activeTweens[panel] = tween
	local connection
	connection = tween.Completed:Connect(function()
		if activeTweens[panel] == tween then
			activeTweens[panel] = nil
		end
		panel.Visible = false
		scale.Scale = 1
		if connection then
			connection:Disconnect()
			connection = nil
		end
		if onClosed then
			onClosed()
		end
	end)
	tween:Play()
	return tween
end

function UITheme.cancelTween(instance)
	cancelTween(instance)
end

function UITheme.toHex(color)
	return string.format("#%02X%02X%02X", math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255))
end

function UITheme.applySurface(instance, raised)
	instance.BackgroundColor3 = raised and UITheme.Palette.SurfaceRaised or UITheme.Palette.Surface
	instance.BorderSizePixel = 0
	ensureCorner(instance, UITheme.Radius.Medium)
	ensureStroke(instance)
	return instance
end

return UITheme