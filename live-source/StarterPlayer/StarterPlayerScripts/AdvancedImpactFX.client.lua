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

-- ellipsoid made from a block + sphere mesh, so it can be squashed or stretched (a Ball part is always round)
local function blob(name, scale, cf, color, transp, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.one
	p.CFrame = cf
	p.Transparency = transp or 0
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Scale = scale
	m.Parent = p
	p.Parent = fxFolder
	return p, m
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

	-- volumetric shockwave: an expanding glass dome plus a squashed lens that sweeps out along the hit direction
	local faceCF = CFrame.lookAt(pos, pos + away)
	local r = finisher and 11 or 6.5
	local tShock = finisher and 0.34 or 0.24
	local dome = fxPart("ShockDome", Enum.PartType.Ball, Vector3.one * 0.8, CFrame.new(pos), hot, 0.45)
	dome.Material = Enum.Material.ForceField
	TweenService:Create(dome, TweenInfo.new(tShock, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
		{ Size = Vector3.one * r * 0.9, Transparency = 1 }):Play()
	Debris:AddItem(dome, tShock + 0.05)
	local lens, lensMesh = blob("ShockLens", Vector3.new(0.8, 0.8, 0.16), faceCF, hot, 0.2)
	TweenService:Create(lensMesh, TweenInfo.new(tShock, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
		{ Scale = Vector3.new(r, r, 0.05) }):Play()
	TweenService:Create(lens, TweenInfo.new(tShock, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(lens, tShock + 0.05)

	-- radial crystal spikes: thin shards fly out in a cone around the hit direction and shorten as they go
	if not low then
		for i = 1, finisher and 10 or 6 do
			local spread = finisher and 0.95 or 0.7
			local dir = (away + Vector3.new((math.random() - 0.5) * 2 * spread, (math.random() - 0.3) * spread, (math.random() - 0.5) * 2 * spread)).Unit
			local len = (finisher and 2.6 or 1.7) * (0.7 + math.random() * 0.6)
			local sh = fxPart("Spike", Enum.PartType.Block, Vector3.new(0.12, 0.12, len), CFrame.lookAt(pos + dir * (len * 0.5), pos + dir * len), hot, 0.1)
			local dist = (finisher and 6 or 4) * (0.7 + math.random() * 0.6)
			local goal = CFrame.lookAt(pos + dir * (dist + len * 0.15), pos + dir * (dist + len))
			TweenService:Create(sh, TweenInfo.new(0.22 + math.random() * 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CFrame = goal, Size = Vector3.new(0.03, 0.03, 0.15), Transparency = 1 }):Play()
			Debris:AddItem(sh, 0.4)
		end
	end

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
		local gpos = pos - Vector3.new(0, 2.4, 0)
		local ring, ringMesh = blob("GroundRing", Vector3.new(1, 0.25, 1), CFrame.new(gpos), hot, 0.25)
		TweenService:Create(ringMesh, TweenInfo.new(0.5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { Scale = Vector3.new(20, 0.7, 20) }):Play()
		TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		Debris:AddItem(ring, 0.55)
		local dust, dustMesh = blob("GroundDust", Vector3.new(1.5, 0.8, 1.5), CFrame.new(gpos + Vector3.new(0, 0.3, 0)), Color3.fromRGB(150, 130, 110), 0.55, Enum.Material.SmoothPlastic)
		TweenService:Create(dustMesh, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = Vector3.new(11, 3.2, 11) }):Play()
		TweenService:Create(dust, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		Debris:AddItem(dust, 0.75)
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
