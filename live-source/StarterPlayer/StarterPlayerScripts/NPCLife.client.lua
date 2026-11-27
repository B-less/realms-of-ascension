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

local function loose(model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local origin = handPos(model, "Left Arm") + root.CFrame.LookVector * 1.5
	local arrow = neonPart(Color3.fromRGB(190, 255, 170), Vector3.new(0.15, 0.15, 2.6))
	local dir = root.CFrame.LookVector
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local a = (os.clock() - t0) / 0.7
		if a >= 1 or not arrow.Parent then
			conn:Disconnect()
			arrow:Destroy()
			return
		end
		arrow.CFrame = CFrame.lookAt(origin + dir * (a * 55), origin + dir * (a * 55 + 1))
		arrow.Transparency = a * a
	end)
	emit(model, "BowGrip", 10)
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
	loose = loose,
	flare = flare,
	blade = function(m) emit(m, "Blade", 14) end,
	scim = function(m) emit(m, "Scimitar", 16) end,
	hammer = function(m) emit(m, "HammerHead", 26) end,
	pick = function(m) emit(m, "PickHead", 18) end,
	axe = function(m) emit(m, "AxeHead", 14) end,
	orb = function(m) emit(m, "Orb", 34) end,
	breath = function(m) emit(m, "BreathPoint", 8) end,
	shot = function(m) emit(m, "Muzzle", 14) end,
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
	QuestGiver_Wilds = {
		{ t = 0.4, pose = { ls = 1.55, rs = 0.9, ra = 1.1, hy = -0.4, ly = 0.05 } },
		{ t = 0.5, hold = 0.35, pose = { ls = 1.57, rs = 1.45, ra = 1.4, hy = -0.45, ly = 0.08 } },
		{ t = 0.06, hold = 0.2, fx = "loose", pose = { ls = 1.57, rs = 0.6, ra = 0.7, hy = -0.4 } },
		{ t = 0.5, pose = {} },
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
end

local function playMove(model, st)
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
				if flat.Magnitude < 60 and not st.playing and now > st.nextMove - 0.01 and MOVES[model.Name] and flat.Magnitude < 40 then
					playMove(model, st)
				end
			end
			if not MOVES[model.Name] and now > st.nextMove then st.nextMove = now + 20 end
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
