-- Advanced combat impact FX: every hit gets a flash, an expanding shockwave, directional spark spray that falls
-- under gravity, a few physical chips that bounce, and (for your own hits) a short camera kick that settles
-- like a spring. Finishers add a heavier shockwave, a ground ring and a brief screen flash.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local feedback = RS:WaitForChild("Remotes"):WaitForChild("CombatFeedback")

local fxFolder = Instance.new("Folder")
fxFolder.Name = "ImpactFxLocal"
fxFolder.Parent = workspace

local function isLow() return player:GetAttribute("PerformanceMode") == "Low" end

local function fxPart(name, shape, size, cf, color, transp)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Shape = shape
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Transparency = transp or 0
	p.Parent = fxFolder
	return p
end

-- ===== camera kick: a damped spring on Humanoid.CameraOffset (plays nicely with any camera script) =====
local kick = { x = 0, y = 0, vx = 0, vy = 0 }
local function addKick(strength)
	kick.vx += (math.random() - 0.5) * 2 * strength
	kick.vy += strength * 0.8
end
RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 1 / 20)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if math.abs(kick.x) + math.abs(kick.y) + math.abs(kick.vx) + math.abs(kick.vy) < 0.002 then
		if hum.CameraOffset ~= Vector3.zero and hum:GetAttribute("ImpactOffset") then
			hum.CameraOffset = Vector3.zero
			hum:SetAttribute("ImpactOffset", nil)
		end
		kick.x, kick.y, kick.vx, kick.vy = 0, 0, 0, 0
		return
	end
	kick.vx += (-180 * kick.x - 16 * kick.vx) * dt
	kick.vy += (-180 * kick.y - 16 * kick.vy) * dt
	kick.x += kick.vx * dt
	kick.y += kick.vy * dt
	hum:SetAttribute("ImpactOffset", true)
	hum.CameraOffset = Vector3.new(kick.x, kick.y, 0)
end)

local function impact(pos, finisher)
	if typeof(pos) ~= "Vector3" then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local away = root and (pos - root.Position) or Vector3.new(0, 0, -1)
	away = Vector3.new(away.X, 0, away.Z)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, -1)
	local hot = finisher and Color3.fromRGB(255, 155, 60) or Color3.fromRGB(255, 225, 150)
	local low = isLow()

	-- core flash: pops out fast, then eases away
	local size = finisher and 6.5 or 3.6
	local flash = fxPart("Flash", Enum.PartType.Ball, Vector3.one * 0.6, CFrame.new(pos), hot, 0.05)
	TweenService:Create(flash, TweenInfo.new(0.16, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
		{ Size = Vector3.one * size, Transparency = 1 }):Play()
	Debris:AddItem(flash, 0.2)

	-- shockwave faces the hit: a thin disc that expands quickly and slows
	local wave = fxPart("Shock", Enum.PartType.Cylinder, Vector3.new(0.12, 0.8, 0.8),
		CFrame.lookAt(pos, pos + away) * CFrame.Angles(0, math.pi / 2, 0), hot, 0.15)
	local r = finisher and 11 or 6.5
	TweenService:Create(wave, TweenInfo.new(finisher and 0.34 or 0.24, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.04, r, r), Transparency = 1 }):Play()
	Debris:AddItem(wave, 0.4)

	-- sparks: sprayed along the hit direction, stretched along their velocity, falling under gravity
	local holder = fxPart("Sparks", Enum.PartType.Block, Vector3.one * 0.2, CFrame.lookAt(pos, pos + away + Vector3.new(0, 0.35, 0)), hot, 1)
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(Color3.fromRGB(255, 250, 220), hot)
	em.LightEmission = 1
	em.Lifetime = NumberRange.new(0.25, 0.55)
	em.Speed = NumberRange.new(16, finisher and 42 or 30)
	em.SpreadAngle = Vector2.new(finisher and 55 or 38, finisher and 55 or 38)
	em.Acceleration = Vector3.new(0, -70, 0) -- real fall: sparks arc down
	em.Drag = 1.5
	em.Orientation = Enum.ParticleOrientation.VelocityParallel
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, finisher and 0.8 or 0.55), NumberSequenceKeypoint.new(1, 0) })
	em.Rate = 0
	em.EmissionDirection = Enum.NormalId.Front
	em.Parent = holder
	em:Emit(low and 8 or (finisher and 34 or 18))
	Debris:AddItem(holder, 0.8)

	-- physical chips (client-side physics: they bounce off the ground and settle)
	if not low then
		for _ = 1, finisher and 7 or 3 do
			local c = Instance.new("Part")
			c.Name = "Chip"
			c.Size = Vector3.new(0.25, 0.25, 0.25) * (0.7 + math.random() * 0.8)
			c.Material = Enum.Material.Slate
			c.Color = hot:Lerp(Color3.fromRGB(70, 60, 55), 0.55)
			c.CanQuery, c.CanTouch = false, false
			c.CustomPhysicalProperties = PhysicalProperties.new(0.05, 0.4, 0.45, 1, 1) -- featherweight: bounces, never shoves a player
			c.CollisionGroup = "Default"
			c.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0))
			c.AssemblyLinearVelocity = away * (6 + math.random() * 9) + Vector3.new((math.random() - 0.5) * 8, 9 + math.random() * 8, (math.random() - 0.5) * 8)
			c.AssemblyAngularVelocity = Vector3.new(math.random() * 20, math.random() * 20, math.random() * 20)
			c.Parent = fxFolder
			Debris:AddItem(c, 1.1)
			TweenService:Create(c, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.7), { Transparency = 1 }):Play()
		end
	end

	if finisher then
		local ring = fxPart("GroundRing", Enum.PartType.Cylinder, Vector3.new(0.1, 1, 1), CFrame.new(pos - Vector3.new(0, 2.4, 0)) * CFrame.Angles(0, 0, math.pi / 2), hot, 0.2)
		TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { Size = Vector3.new(0.05, 20, 20), Transparency = 1 }):Play()
		Debris:AddItem(ring, 0.55)
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "ImpactFlash"
		cc.Brightness, cc.Contrast, cc.Saturation = 0.2, 0.15, -0.15
		cc.Parent = Lighting
		TweenService:Create(cc, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0, Saturation = 0 }):Play()
		Debris:AddItem(cc, 0.22)
	end
	addKick(finisher and 0.22 or 0.07)
end

feedback.OnClientEvent:Connect(function(kind, damage, combo, fx, pos)
	if kind == "Hit" then
		impact(pos, fx == "Finisher")
		player:SetAttribute("LastImpactFX", os.clock())
	end
end)
player:SetAttribute("AdvancedImpactFXReady", true)
print("[Ascension] Advanced combat impact FX ready (spark spray, chips, shockwave, camera kick)")
