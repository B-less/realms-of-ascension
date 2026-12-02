-- PlayerBowFX: a real bow shot for every player who fires a Ranged weapon (you and everyone you can see).
--
-- What was wrong: the bow was a rigid prop (static limbs, a straight string part) and the arrow was a neon
-- capsule that simply appeared. What this does, driven by the same server-confirmed AttackFx event:
--   * the held bow's limbs and string are swapped for a flexing copy while the shot plays
--       - limbs are curves that bend toward the archer as the string is drawn
--       - the string is two segments meeting at the nock, pulled by the draw hand
--   * a feathered arrow is nocked, drawn to anchor, and loosed
--   * on release the string and limbs spring back with a damped overshoot (the vibration you can see)
--   * the arrow flies on a ballistic arc (gravity), sticks into what it hits and quivers, then fades
-- The draw amount follows the right hand (so the string is always attached to the hand), with a timed floor so
-- the pull still reads if a pose is slightly off. R15 rigs only; anything else is left untouched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local attackFx = RS:WaitForChild("Remotes"):WaitForChild("AttackFx")

local T_NOCK, T_DRAW_END, T_RELEASE = 0.10, 0.26, 0.30 -- seconds after the shot is confirmed (matches ClientMain's Ranged pose)
local PULL_MAX = 1.5 -- studs the string can travel back
local PULL_CURVE = 1.1 -- the timed floor for the pull
local ARROW_LEN, ARROW_TIP = 2.0, 0.33
local FLIGHT_SPEED, GRAVITY = 130, 26
local LIMB_SEGS = 6
local STRING_COLOR = Color3.fromRGB(235, 232, 218)
local FEATHER = Color3.fromRGB(235, 235, 230)

local fxFolder = Instance.new("Folder")
fxFolder.Name = "PlayerBowFxLocal"
fxFolder.Parent = Workspace

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function smooth(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local function newPart(name, size, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = fxFolder
	return p
end

-- stretches a thin part between two world points
local function seg(part, a, b, thickness)
	local len = (b - a).Magnitude
	if len < 0.001 then return end
	part.Size = Vector3.new(thickness, thickness, len)
	part.CFrame = CFrame.lookAt((a + b) / 2, b)
end

-- ===== arrow =====
local function buildArrow()
	local arrow = {}
	arrow.shaft = newPart("Shaft", Vector3.new(0.07, 0.07, ARROW_LEN), Color3.fromRGB(225, 205, 150), Enum.Material.Wood)
	arrow.head = newPart("Head", Vector3.new(0.2, 0.2, 0.5), Color3.fromRGB(175, 180, 190), Enum.Material.Metal)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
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

local function arrowParts(arrow) return { arrow.shaft, arrow.head, arrow.fa, arrow.fb } end
local function destroyArrow(arrow)
	for _, p in ipairs(arrowParts(arrow)) do p:Destroy() end
end

-- nock = tail position, dir = unit vector the arrow points along
local function placeArrow(arrow, nock, dir)
	local cf = CFrame.lookAt(nock, nock + dir)
	arrow.shaft.CFrame = cf * CFrame.new(0, 0, -ARROW_LEN / 2)
	arrow.head.CFrame = cf * CFrame.new(0, 0, -ARROW_LEN - 0.08)
	arrow.fa.CFrame = cf * CFrame.new(0, 0, -0.35)
	arrow.fb.CFrame = cf * CFrame.new(0, 0, -0.35)
end

local function fadeOut(arrow, dur)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur do
			local a = (os.clock() - t0) / dur
			for _, p in ipairs(arrowParts(arrow)) do
				if p.Parent then p.Transparency = a end
			end
			RunService.PreRender:Wait()
		end
		destroyArrow(arrow)
	end)
end

local function flyArrow(arrow, nock, dir, ignore)
	rayParams.FilterDescendantsInstances = { fxFolder, ignore }
	arrow.trail.Enabled = true
	local tipOffset = ARROW_LEN + ARROW_TIP
	local tip = nock + dir * tipOffset
	local vel = (dir + Vector3.new(0, 0.03, 0)).Unit * FLIGHT_SPEED -- a touch of loft; gravity does the rest
	local born = os.clock()
	local conn
	conn = RunService.PreSimulation:Connect(function(dt)
		if not arrow.shaft.Parent then conn:Disconnect() return end
		vel += Vector3.new(0, -GRAVITY * dt, 0)
		local step = vel * dt
		local d = vel.Unit
		local hit = Workspace:Raycast(tip, step, rayParams)
		if hit then
			conn:Disconnect()
			tip = hit.Position + d * 0.35 -- sinks in
			arrow.trail.Enabled = false
			local axis = d:Cross(Vector3.yAxis)
			if axis.Magnitude < 0.01 then axis = Vector3.xAxis end
			axis = axis.Unit
			local mdl = hit.Instance:FindFirstAncestorOfClass("Model")
			local living = mdl and mdl:FindFirstChildOfClass("Humanoid") ~= nil
			local life = living and 0.7 or 3 -- arrows in creatures vanish quickly (the creature moves/falls)
			local t0 = os.clock()
			local c2
			c2 = RunService.PreSimulation:Connect(function()
				if not arrow.shaft.Parent then c2:Disconnect() return end
				local t = os.clock() - t0
				local wobble = 0.14 * math.exp(-6 * t) * math.sin(45 * t) -- quivers then settles
				local dw = CFrame.fromAxisAngle(axis, wobble):VectorToWorldSpace(d)
				placeArrow(arrow, tip - dw * tipOffset, dw)
				if t > life then
					c2:Disconnect()
					fadeOut(arrow, 0.4)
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

-- ===== the shot =====
local active = setmetatable({}, { __mode = "k" }) -- [character] = shot token
local origTransparency = setmetatable({}, { __mode = "k" })

local function quadPoint(a, c, b, t)
	local u = 1 - t
	return a * (u * u) + c * (2 * u * t) + b * (t * t)
end

local function shoot(char, finish)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 or hum.Health <= 0 then return end
	local held = char:FindFirstChild("HeldWeapon")
	local handle = held and held:FindFirstChild("Handle")
	local upper, lower = held and held:FindFirstChild("UpperLimb"), held and held:FindFirstChild("LowerLimb")
	local oldString = held and held:FindFirstChild("String")
	local rHand = char:FindFirstChild("RightHand")
	if not (handle and upper and lower and oldString and rHand) then return end

	local token = {}
	active[char] = token
	local L = upper.Size.Z

	-- bow geometry in handle space: inner (grip) and outer (tip) end of each limb
	local function ends(limb)
		local rel = handle.CFrame:ToObjectSpace(limb.CFrame)
		local e1 = (rel * CFrame.new(0, 0, -L / 2)).Position
		local e2 = (rel * CFrame.new(0, 0, L / 2)).Position
		if e1.Magnitude < e2.Magnitude then return e1, e2 end
		return e2, e1
	end
	local uIn, uTip = ends(upper)
	local lIn, lTip = ends(lower)
	local restNock = (uTip + lTip) / 2 + Vector3.new(0, 0.1, 0)
	local limbColor, limbMat = upper.Color, upper.Material

	-- hide the static limbs/string for the duration (local only; the server copy is untouched)
	local hiddenParts = { upper, lower, oldString }
	for _, p in ipairs(hiddenParts) do
		if origTransparency[p] == nil then origTransparency[p] = p.Transparency end -- remembered once, so overlapping shots can't lose it
		p.Transparency = 1
	end
	local function restore()
		for _, p in ipairs(hiddenParts) do
			if p.Parent then p.Transparency = origTransparency[p] or 0 end
		end
	end

	local limbU, limbL = {}, {}
	for i = 1, LIMB_SEGS do
		limbU[i] = newPart("LimbU", Vector3.one * 0.2, limbColor, limbMat)
		limbL[i] = newPart("LimbL", Vector3.one * 0.2, limbColor, limbMat)
	end
	local strA = newPart("StringA", Vector3.one * 0.04, STRING_COLOR)
	local strB = newPart("StringB", Vector3.one * 0.04, STRING_COLOR)
	local arrow = buildArrow()
	for _, p in ipairs(arrowParts(arrow)) do p.Transparency = 1 end

	local aimTarget = finish
	local t0 = os.clock()
	local released = false
	local releaseT = 0
	local pull0 = 0
	local conn
	local nockWorld, dirWorld = handle.Position, Vector3.new(0, 0, -1)

	local function cleanup()
		if conn then conn:Disconnect() end
		restore()
		for i = 1, LIMB_SEGS do limbU[i]:Destroy() limbL[i]:Destroy() end
		strA:Destroy()
		strB:Destroy()
		if not released then destroyArrow(arrow) end
		if active[char] == token then active[char] = nil end
	end

	conn = RunService.PreRender:Connect(function()
		if active[char] ~= token or not handle.Parent or not char.Parent then
			cleanup()
			return
		end
		local t = os.clock() - t0
		local H = handle.CFrame

		-- ----- how far the string is drawn -----
		local pull
		if not released then
			local hand = H:PointToObjectSpace(rHand.Position)
			local handPull = math.clamp(hand.Y - restNock.Y, 0, PULL_MAX)
			local gate = smooth((t - 0.05) / 0.08)
			local curve = smooth((t - T_NOCK) / (T_DRAW_END - T_NOCK)) * PULL_CURVE
			pull = math.max(handPull * gate, curve)
			if t >= T_RELEASE then
				released = true
				releaseT = os.clock()
				pull0 = pull
				-- loose: the arrow leaves along the aim line
				local nockW = H * (restNock + Vector3.new(0, pull, 0))
				local dir = aimTarget and (aimTarget - nockW) or Vector3.zero
				if dir.Magnitude < 3 then dir = -H.YVector end
				dir = dir.Unit
				flyArrow(arrow, nockW, dir, char)
				arrow = nil
			end
		end
		local f -- how much the limbs are flexed (can go slightly negative = overshoot past rest)
		if released then
			local s = os.clock() - releaseT
			local decay = math.exp(-9 * s)
			local osc = math.cos(46 * s)
			pull = pull0 * decay * osc -- string vibrates through rest and settles
			f = (pull0 / PULL_MAX) * decay * math.cos(38 * s)
			if s > 0.55 then
				cleanup()
				return
			end
		else
			f = pull / PULL_MAX
		end

		-- ----- limb curves (bend toward the archer, tips draw slightly inward) -----
		local bend = Vector3.new(0, 0.55 * f, 0)
		local function limb(inner, tip, parts, sign)
			local tipD = tip + bend + Vector3.new(0, 0, -sign * 0.12 * f * L)
			local mid = (inner + tipD) / 2 + Vector3.new(0, -(0.07 + 0.1 * f) * L, 0)
			local prev = inner
			for i = 1, LIMB_SEGS do
				local u = i / LIMB_SEGS
				local pt = quadPoint(inner, mid, tipD, u)
				local thick = 0.22 - 0.1 * u -- tapers toward the tip
				seg(parts[i], H * prev, H * pt, thick)
				prev = pt
			end
			return tipD
		end
		local tipU = limb(uIn, uTip, limbU, -1) -- upper limb runs toward -Z
		local tipL = limb(lIn, lTip, limbL, 1)

		-- ----- string: two segments meeting at the nock -----
		local nockLocal = restNock + Vector3.new(0, pull, 0)
		local a, n, b = H * (tipU + Vector3.new(0, 0.05, 0)), H * nockLocal, H * (tipL + Vector3.new(0, 0.05, 0))
		seg(strA, a, n, 0.045)
		seg(strB, n, b, 0.045)

		-- ----- nocked arrow follows the string until release -----
		if arrow then
			local frontPoint = H * (restNock + Vector3.new(0, -0.9, 0))
			local dir = (frontPoint - n)
			dir = dir.Magnitude > 0.05 and dir.Unit or -H.YVector
			nockWorld, dirWorld = n, dir
			placeArrow(arrow, n, dir)
			local alpha = 1 - smooth(t / 0.08)
			for _, p in ipairs(arrowParts(arrow)) do p.Transparency = alpha end
		end
	end)
end

attackFx.OnClientEvent:Connect(function(userId, weaponType, origin, finish)
	if weaponType ~= "Ranged" then return end
	local plr = Players:GetPlayerByUserId(userId)
	local char = plr and plr.Character
	if not char then return end
	if player.Character then
		local mine = player.Character:FindFirstChild("HumanoidRootPart")
		if mine and typeof(origin) == "Vector3" and (mine.Position - origin).Magnitude > 200 then return end
	end
	task.spawn(function()
		local ok, err = pcall(shoot, char, typeof(finish) == "Vector3" and finish or nil)
		if not ok then warn("[Ascension] bow FX error: " .. tostring(err)) end
	end)
end)
print("[Ascension] Player bow FX ready (flexing limbs, drawn string, nocked arrow, ballistic flight)")
