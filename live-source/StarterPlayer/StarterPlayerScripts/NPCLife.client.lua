-- NPCLife: idle breathing, turning to face you, and each NPC's signature move (sword drill, hammering, bow, staff cast...).
-- Poses (radians): rs/ls = arm swing forward, ra/la = arm out to the side, rh/lh = leg swing, hy = head turn, hp = head up, ly = lean forward.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

local KEYS = { "rs", "ls", "ra", "la", "rh", "lh", "hy", "hp", "ly" }
local function zero()
	local t = {}
	for _, k in ipairs(KEYS) do t[k] = 0 end
	return t
end

-- ===== effects =====
local function emit(model, partName, n)
	local part = model:FindFirstChild(partName, true)
	local e = part and part:FindFirstChild("FxBurst")
	if e then e:Emit(n or 12) end
end

local function handPos(model, armName)
	local arm = model:FindFirstChild(armName)
	return arm and (arm.CFrame * CFrame.new(0, -1, -0.3)).Position or model:GetPivot().Position
end

local function neonPart(color, size, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	if shape then p.Shape = shape end
	p.Parent = Workspace
	return p
end

local function coinFlip(model)
	local start = handPos(model, "Right Arm")
	local coin = neonPart(Color3.fromRGB(255, 215, 80), Vector3.new(0.12, 0.9, 0.9), Enum.PartType.Cylinder)
	coin.Position = start
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local a = (os.clock() - t0) / 1.1
		if a >= 1 or not coin.Parent then
			conn:Disconnect()
			coin:Destroy()
			emit(model, "CoinPouch", 10)
			return
		end
		local h = math.sin(a * math.pi) * 5
		coin.CFrame = CFrame.new(start + Vector3.new(0, h + 0.5, 0)) * CFrame.Angles(a * 18, 0, math.pi / 2 * 0 + a * 6)
	end)
end

local function flare(model)
	local orb = model:FindFirstChild("Orb", true)
	if not orb then return end
	local light = orb:FindFirstChildOfClass("PointLight")
	local baseSize, baseBright = orb.Size, light and light.Brightness or 1
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 1.4 and orb.Parent do
			local a = (os.clock() - t0) / 1.4
			local k = 1 + math.sin(a * math.pi) * 0.8
			if light then light.Brightness = baseBright * (1 + k * 2) end
			RunService.RenderStepped:Wait()
		end
		if light then light.Brightness = baseBright end
	end)
end

local FX = {
	coin = coinFlip,
	flare = flare,
	blade = function(m) emit(m, "Blade", 14) end,
	scim = function(m) emit(m, "Scimitar", 16) end,
	hammer = function(m) emit(m, "HammerHead", 26) end,
	pick = function(m) emit(m, "PickHead", 18) end,
	axe = function(m) emit(m, "AxeHead", 14) end,
	orb = function(m) emit(m, "Orb", 34) end,
	breath = function(m) emit(m, "BreathPoint", 8) end,
	shot = function(m)
		emit(m, "Muzzle", 14)
		local muzzle = m:FindFirstChild("Muzzle", true)
		local root = m:FindFirstChild("HumanoidRootPart")
		if not (muzzle and root) then return end
		local origin = muzzle.Position
		local dir = root.CFrame.LookVector
		-- tracer: a hot streak that leaves the muzzle at bullet speed and fades
		local tr = Instance.new("Part")
		tr.Name = "Tracer"
		tr.Anchored = true
		tr.CanCollide, tr.CanQuery, tr.CanTouch, tr.CastShadow = false, false, false, false
		tr.Material = Enum.Material.Neon
		tr.Color = Color3.fromRGB(255, 220, 140)
		tr.Size = Vector3.new(0.07, 0.07, 5)
		tr.Parent = workspace
		task.spawn(function()
			local t0, life = os.clock(), 0.16
			while os.clock() - t0 < life and tr.Parent do
				local a = (os.clock() - t0) / life
				local head = origin + dir * (a * 70)
				tr.CFrame = CFrame.lookAt(head - dir * 2.5, head)
				tr.Transparency = a * a
				RunService.RenderStepped:Wait()
			end
			tr:Destroy()
		end)
		-- spent casing: flicks out to the right, tumbles, bounces on the ground (client physics, featherweight)
		local c = Instance.new("Part")
		c.Name = "Casing"
		c.Size = Vector3.new(0.12, 0.12, 0.34)
		c.Material = Enum.Material.Metal
		c.Color = Color3.fromRGB(212, 168, 70)
		c.CanQuery, c.CanTouch = false, false
		c.CustomPhysicalProperties = PhysicalProperties.new(0.05, 0.4, 0.5, 1, 1)
		c.CFrame = CFrame.new(origin - dir * 0.6)
		c.AssemblyLinearVelocity = root.CFrame.RightVector * 7 + Vector3.new(0, 6, 0) - dir * 1.5
		c.AssemblyAngularVelocity = Vector3.new(14, 22, 9)
		c.Parent = workspace
		game:GetService("Debris"):AddItem(c, 2)
	end,
}

-- ===== signature moves: { t = seconds to reach the pose, hold = seconds to stay, fx = effect at the start } =====
local MOVES = {
	Trainer = {
		{ t = 0.35, pose = { rs = 1.3, ra = 0.1, ls = 0.6, la = 0.4, ly = 0.08 } },
		{ t = 0.18, pose = { rs = 3.0, ls = 0.4, la = 0.5, ly = -0.1 } },
		{ t = 0.1, hold = 0.2, fx = "blade", pose = { rs = 0.3, ls = 0.4, la = 0.5, ly = 0.38, lh = 0.5, rh = -0.3 } },
		{ t = 0.25, pose = { rs = 1.3, ls = 0.6, la = 0.4, ly = 0.08 } },
		{ t = 0.12, hold = 0.12, fx = "blade", pose = { rs = 1.57, ls = 0.6, la = 0.4, ly = 0.3, rh = 0.5, lh = -0.3 } },
		{ t = 0.3, pose = { rs = 1.3, ls = 0.6, la = 0.4, ly = 0.08 } },
		{ t = 0.16, pose = { rs = 3.0, ls = 0.4, la = 0.5, ly = -0.1 } },
		{ t = 0.09, hold = 0.3, fx = "blade", pose = { rs = 0.2, ls = 0.4, la = 0.5, ly = 0.45, lh = 0.6, rh = -0.35 } },
		{ t = 0.5, pose = {} },
	},
	Gunslinger = {
		{ t = 0.25, pose = { rs = 1.2, ls = 0.2, ra = 0.15, hy = 0.15 } },
		{ t = 0.12, pose = { rs = 1.55, ls = 0.2, hp = 0.1 } },
		{ t = 0.05, fx = "shot", pose = { rs = 1.95, ls = 0.2, hp = 0.2, ly = -0.08 } },
		{ t = 0.2, hold = 0.15, pose = { rs = 1.55, ls = 0.2 } },
		{ t = 0.05, fx = "shot", pose = { rs = 1.95, ls = 0.2, hp = 0.2, ly = -0.08 } },
		{ t = 0.3, hold = 0.2, pose = { rs = 2.6, ls = 0.2, ra = 0.2, hp = 0.1 } },
		{ t = 0.5, pose = {} },
	},
	ShopKeeper = {
		{ t = 0.3, pose = { rs = 1.0, ra = 0.2, hy = 0.2, hp = 0.15 } },
		{ t = 0.12, fx = "coin", pose = { rs = 1.5, ra = 0.2, hp = 0.35 } },
		{ t = 0.5, hold = 0.5, pose = { rs = 1.0, ra = 0.2, hp = 0.1 } },
		{ t = 0.12, pose = { rs = 1.5, ra = 0.2, hp = 0.35 } },
		{ t = 0.45, pose = {} },
	},
	WeaponMerchant = {
		{ t = 0.3, pose = { rs = 2.9, ls = 0.7, la = 0.3, ly = -0.1 } },
		{ t = 0.1, fx = "hammer", pose = { rs = 0.5, ls = 0.7, la = 0.3, ly = 0.32 } },
		{ t = 0.25, pose = { rs = 2.9, ls = 0.7, la = 0.3, ly = -0.1 } },
		{ t = 0.1, fx = "hammer", pose = { rs = 0.5, ls = 0.7, la = 0.3, ly = 0.32 } },
		{ t = 0.25, pose = { rs = 2.9, ls = 0.7, la = 0.3, ly = -0.1 } },
		{ t = 0.1, hold = 0.2, fx = "hammer", pose = { rs = 0.4, ls = 0.7, la = 0.3, ly = 0.4 } },
		{ t = 0.5, pose = {} },
	},
	QuestGiver = {
		{ t = 0.6, fx = "flare", pose = { rs = 2.5, ls = 1.0, ra = 0.15, la = 0.5, hp = 0.35, ly = -0.1 } },
		{ t = 0.3, hold = 0.5, fx = "orb", pose = { rs = 3.0, ls = 2.0, ra = 0.15, la = 0.6, hp = 0.45, ly = -0.18 } },
		{ t = 0.15, fx = "orb", pose = { rs = 2.2, ls = 0.5, la = 0.3, hp = 0.1 } },
		{ t = 0.6, pose = {} },
	},
	QuestGiver_Cave = {
		{ t = 0.35, pose = { rs = 3.0, ly = -0.15, ls = 0.4, la = 0.3 } },
		{ t = 0.12, fx = "pick", pose = { rs = 0.4, ly = 0.42, ls = 0.4, la = 0.3, lh = 0.4 } },
		{ t = 0.35, pose = { rs = 2.9, ly = -0.15, ls = 0.4, la = 0.3 } },
		{ t = 0.12, hold = 0.25, fx = "pick", pose = { rs = 0.3, ly = 0.45, ls = 0.4, la = 0.3, lh = 0.4 } },
		{ t = 0.5, pose = {} },
	},
	QuestGiver_Snow = {
		{ t = 0.5, fx = "breath", pose = { rs = 1.2, ls = 1.2, ra = -0.25, la = -0.25, hp = -0.25, ly = 0.12 } },
		{ t = 0.25, pose = { rs = 1.45, ls = 1.0, ra = -0.25, la = -0.25, hp = -0.25, ly = 0.12 } },
		{ t = 0.25, pose = { rs = 1.0, ls = 1.45, ra = -0.25, la = -0.25, hp = -0.25, ly = 0.12 } },
		{ t = 0.25, fx = "breath", pose = { rs = 1.45, ls = 1.0, ra = -0.25, la = -0.25, hp = -0.2, ly = 0.12 } },
		{ t = 0.25, pose = { rs = 1.0, ls = 1.45, ra = -0.25, la = -0.25, hp = -0.25, ly = 0.12 } },
		{ t = 0.25, hold = 0.3, fx = "axe", pose = { rs = 2.4, ls = 0.4, hp = 0.1, ly = -0.1 } },
		{ t = 0.5, pose = {} },
	},
	QuestGiver_Desert = {
		{ t = 0.25, pose = { rs = 1.2, ra = 0.5, hy = 0.2 } },
		{ t = 0.2, pose = { rs = 3.0, ra = 0.2 } },
		{ t = 0.2, pose = { rs = 1.3, ra = 1.4, ly = 0.1 } },
		{ t = 0.2, pose = { rs = -0.9, ra = 0.6, ly = 0.15 } },
		{ t = 0.2, pose = { rs = 1.2, ra = 0.4 } },
		{ t = 0.14, hold = 0.25, fx = "scim", pose = { rs = 2.9, ra = 0.1, ly = 0.3, lh = 0.4 } },
		{ t = 0.5, pose = {} },
	},
	QuestGiver_Volcano = {
		{ t = 0.5, fx = "flare", pose = { rs = 2.9, ls = 2.9, ra = 0.35, la = 0.35, hp = 0.4, ly = -0.2 } },
		{ t = 0.4, hold = 0.6, fx = "orb", pose = { rs = 3.1, ls = 3.0, ra = 0.45, la = 0.45, hp = 0.5, ly = -0.25 } },
		{ t = 0.12, fx = "orb", pose = { rs = 1.3, ls = 2.0, ra = 0.2, la = 0.4, hp = -0.1, ly = 0.25 } },
		{ t = 0.6, pose = {} },
	},
}

local function ease(a) return a * a * (3 - 2 * a) end

-- ===== ARCHER (QuestGiver_Wilds): a real bow draw and release =====
-- The stock bow parts are hidden on this client and replaced by a bow that bends. Both arms are aimed with
-- simple IK so the right hand really holds the string and the left hand really holds the grip.
local ARCHER_NPC = "QuestGiver_Wilds"
local HAND_LOCAL = Vector3.new(0, -0.9, 0) -- the hand, in the arm part's own space
local BRACE = 0.12 -- string rests this far behind the grip when the bow is not drawn
local DRAW_NOCKED, DRAW_FULL = 0.25, 1.1 -- string distance behind the grip: arrow nocked / fully drawn
local ARROW_LEN = 2.0
local ARROW_TIP = 0.33 -- arrowhead sticks out this far past the shaft
local BOW_HALF = 1.45 -- half the bow's height
local LIMB_SEGS = 7
local WOOD = Color3.fromRGB(120, 80, 45)
local LEATHER = Color3.fromRGB(80, 55, 35)
local FEATHER = Color3.fromRGB(200, 60, 50)

local fxFolder = Workspace:FindFirstChild("NPCArrowFX")
if not fxFolder then
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "NPCArrowFX"
	fxFolder.Parent = Workspace
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function tween(duration, fn)
	local t0 = os.clock()
	while true do
		local a = math.clamp((os.clock() - t0) / duration, 0, 1)
		fn(a)
		if a >= 1 then break end
		RunService.PreSimulation:Wait()
	end
end

local function rotOnly(cf)
	return cf - cf.Position
end

-- Rotation that turns direction a into direction b (both unit vectors).
local function rotBetween(a, b)
	local d = math.clamp(a:Dot(b), -1, 1)
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-4 then
		if d > 0 then return CFrame.new() end
		local perp = a:Cross(Vector3.yAxis)
		if perp.Magnitude < 1e-3 then perp = a:Cross(Vector3.xAxis) end
		return CFrame.fromAxisAngle(perp.Unit, math.pi)
	end
	return CFrame.fromAxisAngle(axis.Unit, math.acos(d))
end

local function newPart(name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = fxFolder
	return p
end

-- Stretches a thin part between two points.
local function seg(part, a, b, thickness)
	local len = (b - a).Magnitude
	if len < 0.001 then return end
	part.Size = Vector3.new(thickness, thickness, len)
	part.CFrame = CFrame.lookAt((a + b) / 2, b)
end

-- ----- arrows -----
local function buildArrow()
	local arrow = {}
	arrow.shaft = newPart("Shaft", Vector3.new(0.07, 0.07, ARROW_LEN), Color3.fromRGB(225, 205, 150), Enum.Material.Wood)
	arrow.head = newPart("Head", Vector3.new(0.2, 0.2, 0.5), Color3.fromRGB(175, 180, 190), Enum.Material.Metal)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere -- squashed into a point by the part size
	mesh.Parent = arrow.head
	arrow.fa = newPart("FletchA", Vector3.new(0.02, 0.3, 0.6), FEATHER, Enum.Material.Fabric)
	arrow.fb = newPart("FletchB", Vector3.new(0.3, 0.02, 0.6), FEATHER, Enum.Material.Fabric)

	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.05, 0)
	a0.Parent = arrow.shaft
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.05, 0)
	a1.Parent = arrow.shaft
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.25
	trail.MinLength = 0.1
	trail.LightEmission = 0.3
	trail.Color = ColorSequence.new(Color3.fromRGB(235, 235, 220))
	trail.Transparency = NumberSequence.new(0.5, 1)
	trail.Enabled = false
	trail.Parent = arrow.shaft
	arrow.trail = trail
	return arrow
end

local function arrowParts(arrow)
	return { arrow.shaft, arrow.head, arrow.fa, arrow.fb }
end

local function destroyArrow(arrow)
	for _, p in ipairs(arrowParts(arrow)) do p:Destroy() end
end

local function setArrowAlpha(arrow, alpha)
	for _, p in ipairs(arrowParts(arrow)) do p.Transparency = 1 - alpha end
end

-- nock = position of the tail end, dir = unit vector the arrow points along
local function placeArrow(arrow, nock, dir)
	local cf = CFrame.lookAt(nock, nock + dir)
	arrow.shaft.CFrame = cf * CFrame.new(0, 0, -ARROW_LEN / 2)
	arrow.head.CFrame = cf * CFrame.new(0, 0, -ARROW_LEN - 0.08)
	arrow.fa.CFrame = cf * CFrame.new(0, 0, -0.35)
	arrow.fb.CFrame = cf * CFrame.new(0, 0, -0.35)
end

local function fadeAndDestroy(arrow)
	task.spawn(function()
		tween(0.6, function(a)
			for _, p in ipairs(arrowParts(arrow)) do
				if p.Parent then p.Transparency = a end
			end
		end)
		destroyArrow(arrow)
	end)
end

-- Flies a released arrow: it speeds out, drops a little, and sticks in whatever it hits and quivers.
local function flyArrow(arrow, nock, dir)
	local list = { fxFolder }
	local npcs = Workspace:FindFirstChild("NPCs")
	if npcs then table.insert(list, npcs) end
	if player.Character then table.insert(list, player.Character) end
	rayParams.FilterDescendantsInstances = list

	arrow.trail.Enabled = true
	local tipOffset = ARROW_LEN + ARROW_TIP
	local tip = nock + dir * tipOffset
	local vel = (dir + Vector3.new(0, 0.045, 0)).Unit * 105
	local born = os.clock()
	local conn
	conn = RunService.PreSimulation:Connect(function(dt)
		if not arrow.shaft.Parent then
			conn:Disconnect()
			return
		end
		vel += Vector3.new(0, -26 * dt, 0)
		local step = vel * dt
		local d = vel.Unit
		local hit = Workspace:Raycast(tip, step, rayParams)
		if hit then
			conn:Disconnect()
			tip = hit.Position + d * 0.35 -- sinks in a little
			arrow.trail.Enabled = false
			local axis = d:Cross(Vector3.yAxis)
			if axis.Magnitude < 0.01 then axis = Vector3.xAxis end
			axis = axis.Unit
			local t0 = os.clock()
			local c2
			c2 = RunService.PreSimulation:Connect(function()
				if not arrow.shaft.Parent then
					c2:Disconnect()
					return
				end
				local t = os.clock() - t0
				local wobble = 0.14 * math.exp(-6 * t) * math.sin(45 * t) -- quivers, then settles
				local dw = CFrame.fromAxisAngle(axis, wobble):VectorToWorldSpace(d)
				placeArrow(arrow, tip - dw * tipOffset, dw)
				if t > 3 then
					c2:Disconnect()
					fadeAndDestroy(arrow)
				end
			end)
			return
		end
		tip += step
		placeArrow(arrow, tip - d * tipOffset, d)
		if os.clock() - born > 3 then
			conn:Disconnect()
			destroyArrow(arrow)
		end
	end)
end

-- ----- the bow -----
local function newArcher(model)
	local ar = {
		model = model,
		w = 0, -- 0 = bow lowered at the side, 1 = raised and aimed
		ph = 0, -- 0 = arrow nocked, 1 = fully drawn
		tremble = 0,
		arrow = nil,
		arrowAlpha = 0,
		free = false, -- true while the string vibrates after release
		freeT0 = 0,
		dRel = BRACE,
		lastNock = Vector3.zero,
		lastDir = Vector3.new(0, 0, -1),
		topLimb = {}, botLimb = {},
	}
	-- hide the stock static bow (this client only)
	for _, n in ipairs({ "BowTop", "BowBottom", "BowString", "BowGrip" }) do
		local p = model:FindFirstChild(n)
		if p then p.LocalTransparencyModifier = 1 end
	end
	for i = 1, LIMB_SEGS do
		ar.topLimb[i] = newPart("LimbTop", Vector3.one * 0.1, WOOD, Enum.Material.Wood)
		ar.botLimb[i] = newPart("LimbBottom", Vector3.one * 0.1, WOOD, Enum.Material.Wood)
	end
	ar.grip = newPart("Grip", Vector3.new(0.24, 0.62, 0.24), LEATHER, Enum.Material.Leather)
	local cream = Color3.fromRGB(245, 238, 205)
	ar.stringA = newPart("StringTop", Vector3.one * 0.04, cream)
	ar.stringB = newPart("StringBottom", Vector3.one * 0.04, cream)
	return ar
end

local function destroyArcher(ar)
	for _, list in ipairs({ ar.topLimb, ar.botLimb }) do
		for _, p in ipairs(list) do p:Destroy() end
	end
	ar.grip:Destroy()
	ar.stringA:Destroy()
	ar.stringB:Destroy()
	if ar.arrow then destroyArrow(ar.arrow) end
end

-- Runs every frame after the normal NPC pose has been applied.
local function archerUpdate(ar, st)
	local j, root = st.j, st.root
	local jr, jl = j.rs, j.ls

	-- where the torso is this frame (calculated, so there is no one-frame lag)
	local torsoCF = root.CFrame * j.root.C0 * j.root.Transform * j.root.C1:Inverse()
	local Fv = root.CFrame.LookVector
	Fv = Vector3.new(Fv.X, 0, Fv.Z).Unit
	local Rv = Fv:Cross(Vector3.yAxis) -- the character's right
	local U = Vector3.yAxis

	local SR = (torsoCF * jr.C0).Position
	local SL = (torsoCF * jl.C0).Position
	local Sm = (SR + SL) / 2
	local s = math.max((SR - SL):Dot(Rv) / 2, 0.5)
	local rr = ((HAND_LOCAL - jr.C1.Position).Magnitude + (HAND_LOCAL - jl.C1.Position).Magnitude) / 2

	-- Both hands must sit on one line pointing forward, lam apart (hand on the string behind the hand on the grip),
	-- while each arm is a rigid stick of reach rr. Solve for how far forward that line sits.
	local lam = DRAW_NOCKED + (DRAW_FULL - DRAW_NOCKED) * ar.ph + ar.tremble
	local a = lam / (2 * s)
	local c = lam * lam / (4 * s)
	local b = c + s
	local disc = math.max(-b * b + (a * a + 1) * rr * rr, 0)
	local f = (-a * b + math.sqrt(disc)) / (a * a + 1)
	local x = -(a * f + c)
	local Np = Sm + Rv * x + Fv * f -- where the right hand must be
	local Gp = Np + Fv * lam -- where the left hand must be

	local function ik(joint, shoulder, target)
		local v = HAND_LOCAL - joint.C1.Position
		local Rd = rotBetween(v.Unit, (target - shoulder).Unit)
		return rotOnly(joint.C0):Inverse() * rotOnly(torsoCF):Inverse() * Rd * rotOnly(joint.C1)
	end
	local k = ease(ar.w)
	if k > 0 then
		jr.Transform = jr.Transform:Lerp(ik(jr, SR, Np), k)
		jl.Transform = jl.Transform:Lerp(ik(jl, SL, Gp), k)
	end

	local function handWorld(joint)
		return (torsoCF * joint.C0 * joint.Transform * joint.C1:Inverse()) * HAND_LOCAL
	end
	local G = handWorld(jl) -- bow grip
	local H = handWorld(jr) -- drawing hand

	-- string nock point
	local N
	if ar.free then
		local t = os.clock() - ar.freeT0
		local d = BRACE + (ar.dRel - BRACE) * math.exp(-8 * t) * math.cos(38 * t) -- snaps forward and shivers
		N = G - Fv * d
	else
		local rest = G - Fv * BRACE
		N = rest:Lerp(H, math.clamp((ar.w - 0.6) / 0.4, 0, 1))
	end
	local pull = (G - N):Dot(Fv)
	local flex = math.clamp((pull - BRACE) / (DRAW_FULL - BRACE), -0.4, 1)

	-- bow limbs bend back as it is drawn
	local tipBack = 0.12 + 0.45 * flex
	local tipUp = BOW_HALF - 0.16 * flex
	local function limb(parts, side)
		local P0 = G + U * side * 0.3
		local P1 = G + U * side * 0.85 + Fv * (0.34 - 0.18 * flex)
		local P2 = G + U * side * tipUp - Fv * tipBack
		local prev = P0
		for i, part in ipairs(parts) do
			local t = i / LIMB_SEGS
			local pt = P0 * ((1 - t) ^ 2) + P1 * (2 * (1 - t) * t) + P2 * (t * t)
			seg(part, prev, pt, 0.17 - 0.09 * t)
			prev = pt
		end
		return P2
	end
	local tipTop = limb(ar.topLimb, 1)
	local tipBot = limb(ar.botLimb, -1)
	seg(ar.stringA, tipTop, N, 0.04)
	seg(ar.stringB, N, tipBot, 0.04)
	ar.grip.CFrame = CFrame.fromMatrix(G, Rv, U, -Fv)

	-- the nocked arrow rides the string and points through the grip
	if ar.arrow then
		local toGrip = G - N
		local dir = toGrip.Magnitude > 0.25 and toGrip.Unit or Fv
		placeArrow(ar.arrow, N, dir)
		setArrowAlpha(ar.arrow, ar.arrowAlpha)
		ar.lastNock, ar.lastDir, ar.lastPull = N, dir, pull
	end
end

local function archerRelease(ar)
	if not ar.arrow or ar.free then return end
	local arrow = ar.arrow
	ar.arrow = nil
	ar.free = true
	ar.freeT0 = os.clock()
	ar.dRel = ar.lastPull or DRAW_FULL
	flyArrow(arrow, ar.lastNock, ar.lastDir)
	emit(ar.model, "BowGrip", 10)
end

-- The full shot: raise the bow, nock, draw back slowly, hold, aim, loose, follow through, lower.
local function archerShot(model, st)
	local ar = st.archer
	if not ar then return end
	ar.free = false
	ar.ph = 0
	ar.tremble = 0
	ar.arrow = buildArrow()
	ar.arrowAlpha = 0

	tween(0.8, function(a)
		ar.w = ease(a)
		ar.arrowAlpha = math.clamp((a - 0.5) * 2, 0, 1)
	end)
	task.wait(0.25)
	tween(1.3, function(a) ar.ph = ease(a) end) -- the draw
	local t0 = os.clock()
	while os.clock() - t0 < 0.7 do -- hold at full draw, arms tremble a little
		ar.tremble = math.sin((os.clock() - t0) * 38) * 0.012
		RunService.PreSimulation:Wait()
	end
	ar.tremble = 0

	archerRelease(ar)
	tween(0.5, function(a) ar.ph = 1 - ease(a) end) -- drawing hand opens and the bow kicks
	task.wait(0.35)
	tween(0.9, function(a) ar.w = 1 - ease(a) end)
	ar.free = false
	if ar.arrow then destroyArrow(ar.arrow) ar.arrow = nil end
end

-- Moves that are code-driven instead of a pose list.
local CUSTOM = { [ARCHER_NPC] = archerShot }

-- ===== per-NPC state =====
local states = {}

local function setup(model)
	if states[model] then return end
	local waited = 0
	while not model:GetAttribute("Styled") and waited < 12 do
		task.wait(0.25)
		waited += 0.25
	end
	task.wait(0.4)
	if states[model] then return end
	local root = model:WaitForChild("HumanoidRootPart", 10)
	local torso = model:WaitForChild("Torso", 10)
	if not root or not torso then return end
	local j = {
		rs = torso:WaitForChild("Right Shoulder", 10), ls = torso:WaitForChild("Left Shoulder", 10),
		rh = torso:WaitForChild("Right Hip", 10), lh = torso:WaitForChild("Left Hip", 10),
		neck = torso:WaitForChild("Neck", 10), root = root:WaitForChild("RootJoint", 10),
	}
	for _, v in pairs(j) do if not v then return end end
	local look = root.CFrame.LookVector
	local st = {
		j = j, root = root, pose = zero(), seed = math.random() * 10,
		baseYaw = math.atan2(-look.X, -look.Z), yaw = math.atan2(-look.X, -look.Z),
		base = root.Position, nextMove = os.clock() + 3 + math.random() * 6, playing = false,
	}
	states[model] = st
	if model.Name == ARCHER_NPC then st.archer = newArcher(model) end
end

local function playMove(model, st)
	local custom = CUSTOM[model.Name]
	if custom then
		st.playing = true
		task.spawn(function()
			local ok, err = pcall(custom, model, st)
			if not ok then
				warn("NPCLife move failed for " .. model.Name .. ": " .. tostring(err))
				local ar = st.archer
				if ar then
					ar.w, ar.ph, ar.free = 0, 0, false
					if ar.arrow then destroyArrow(ar.arrow) ar.arrow = nil end
				end
			end
			st.playing = false
			st.nextMove = os.clock() + 8 + math.random() * 8
		end)
		return
	end
	local frames = MOVES[model.Name]
	if not frames then return end
	st.playing = true
	task.spawn(function()
		for _, f in ipairs(frames) do
			if not model.Parent then return end
			local from = {}
			for _, k in ipairs(KEYS) do from[k] = st.pose[k] end
			if f.fx and FX[f.fx] then pcall(FX[f.fx], model) end
			local t0 = os.clock()
			while true do
				local a = math.clamp((os.clock() - t0) / f.t, 0, 1)
				local w = ease(a)
				for _, k in ipairs(KEYS) do
					st.pose[k] = from[k] + ((f.pose[k] or 0) - from[k]) * w
				end
				if a >= 1 then break end
				RunService.PreSimulation:Wait()
			end
			if f.hold then task.wait(f.hold) end
		end
		st.playing = false
		st.nextMove = os.clock() + 7 + math.random() * 8
	end)
end

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	local char = player.Character
	local me = char and char:FindFirstChild("HumanoidRootPart")
	for model, st in pairs(states) do
		if not model.Parent then
			if st.archer then destroyArcher(st.archer) end
			states[model] = nil
		else
			local root = st.root
			-- turn to face a nearby player, otherwise settle back to the original heading
			local wantYaw, headYaw = st.baseYaw, 0
			if me then
				local d = me.Position - root.Position
				local flat = Vector3.new(d.X, 0, d.Z)
				if flat.Magnitude < 22 and flat.Magnitude > 0.5 then
					wantYaw = math.atan2(-flat.X, -flat.Z)
				end
				if flat.Magnitude < 60 and not st.playing and now > st.nextMove - 0.01 and (MOVES[model.Name] or CUSTOM[model.Name]) and flat.Magnitude < 40 then
					playMove(model, st)
				end
			end
			if not (MOVES[model.Name] or CUSTOM[model.Name]) and now > st.nextMove then st.nextMove = now + 20 end
			local diff = (wantYaw - st.yaw + math.pi) % (2 * math.pi) - math.pi
			st.yaw += diff * (1 - math.exp(-dt * 4))
			root.CFrame = CFrame.new(st.base) * CFrame.Angles(0, st.yaw, 0)
			local p = st.pose
			local s = st.seed
			local breath = math.sin(now * 1.7 + s)
			local sway = math.sin(now * 0.6 + s * 2)
			local idleHead = st.playing and 0 or sway * 0.18
			local rs = p.rs + breath * 0.025
			local ls = p.ls - breath * 0.025
			local ra = p.ra + 0.07 + breath * 0.02
			local la = p.la + 0.07 - breath * 0.02
			local j = st.j
			j.rs.Transform = CFrame.Angles(-ra, 0, rs)
			j.ls.Transform = CFrame.Angles(-la, 0, -ls)
			j.rh.Transform = CFrame.Angles(0, 0, p.rh)
			j.lh.Transform = CFrame.Angles(0, 0, -p.lh)
			j.neck.Transform = CFrame.Angles(-p.hp - breath * 0.03, 0, p.hy + idleHead)
			j.root.Transform = CFrame.Angles(p.ly + breath * 0.01, 0, 0)
			if st.archer then archerUpdate(st.archer, st) end
		end
	end
end)

local folder = Workspace:WaitForChild("NPCs", 20)
if folder then
	for _, m in ipairs(folder:GetChildren()) do task.spawn(setup, m) end
	folder.ChildAdded:Connect(function(m) task.spawn(setup, m) end)
	-- streaming can deliver NPCs late, so check again now and then
	task.spawn(function()
		while true do
			task.wait(4)
			for _, m in ipairs(folder:GetChildren()) do
				if not states[m] then task.spawn(setup, m) end
			end
		end
	end)
end
