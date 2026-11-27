-- MapDetail: gives every zone real terrain variety on top of the flat floor from MapBuilder:
-- hills, mesas with ramps, canyon walls, a winding river (lava in the Volcano) with bridges, ruins, camps,
-- a worn path from the hub to the boss, landmarks and a boss arena. Built once at server start.
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))

local C = Color3.fromRGB
local MAT = Enum.Material
local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder

local THEMES = {
	Wilds = {
		hill = C(78, 128, 62), hillMat = MAT.Grass, rock = C(120, 118, 110), rockMat = MAT.Slate, accent = C(120, 230, 120),
		liquid = C(70, 150, 200), liquidMat = MAT.Glass, path = C(170, 150, 110), ruin = C(150, 150, 135),
	},
	Cave = {
		hill = C(70, 66, 80), hillMat = MAT.Slate, rock = C(60, 58, 70), rockMat = MAT.Basalt, accent = C(170, 120, 255),
		liquid = C(40, 70, 150), liquidMat = MAT.Glass, path = C(95, 90, 105), ruin = C(110, 105, 120),
	},
	Snow = {
		hill = C(235, 242, 250), hillMat = MAT.Snow, rock = C(150, 175, 200), rockMat = MAT.Ice, accent = C(130, 220, 255),
		liquid = C(130, 200, 235), liquidMat = MAT.Ice, path = C(205, 215, 230), ruin = C(170, 195, 220),
	},
	Desert = {
		hill = C(225, 195, 130), hillMat = MAT.Sand, rock = C(190, 150, 100), rockMat = MAT.Sandstone, accent = C(255, 215, 90),
		liquid = C(60, 150, 170), liquidMat = MAT.Glass, path = C(235, 215, 165), ruin = C(215, 185, 125),
	},
	Volcano = {
		hill = C(55, 40, 38), hillMat = MAT.Basalt, rock = C(40, 32, 32), rockMat = MAT.Basalt, accent = C(255, 120, 40),
		liquid = C(255, 110, 30), liquidMat = MAT.Neon, path = C(90, 65, 55), ruin = C(80, 60, 55), lava = true,
	},
}

local lavaFolder = Instance.new("Folder")
lavaFolder.Name = "LavaHazards"
lavaFolder.Parent = Workspace

local count = 0
local function P(parent, name, size, cf, color, mat, shape, collide)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or MAT.SmoothPlastic
	if shape then p.Shape = shape end
	p.CanCollide = collide ~= false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	count += 1
	if count % 120 == 0 then task.wait() end
	return p
end

local function lightAt(part, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1.5
	l.Parent = part
end

local function buildZone(zone, index)
	local th = THEMES[zone.Id]
	if not th then return end
	local rng = Random.new(index * 7919 + 13)
	local parent = Workspace.Zones:FindFirstChild(zone.Id)
	if not parent then return end
	local old = parent:FindFirstChild("Detail")
	if old then old:Destroy() end
	local root = Instance.new("Folder")
	root.Name = "Detail"
	root.Parent = parent

	local cx, cz, half = zone.Center.X, zone.Center.Z, 520
	local hub, boss = zone.Hub, zone.BossSpot
	local dir = (boss - hub) * Vector3.new(1, 0, 1)
	local len = dir.Magnitude
	dir = dir.Unit
	local perp = Vector3.new(-dir.Z, 0, dir.X)
	local phase = rng:NextNumber(0, 6)

	local function pathAt(t)
		local p = hub + dir * (len * t)
		return p + perp * (math.sin(t * math.pi * 3.4 + phase) * 80 * math.sin(t * math.pi))
	end
	local samples = {}
	for i = 0, 60 do samples[#samples + 1] = pathAt(i / 60) end

	local function distPath(x, z)
		local best = 1e9
		for _, s in ipairs(samples) do
			local d = math.sqrt((s.X - x) ^ 2 + (s.Z - z) ^ 2)
			if d < best then best = d end
		end
		return best
	end
	local function clearOf(x, z, r, pathGap)
		if math.abs(x - cx) > half - r or math.abs(z - cz) > half - r then return false end
		if math.sqrt((x - hub.X) ^ 2 + (z - hub.Z) ^ 2) < 80 + r then return false end
		if math.sqrt((x - boss.X) ^ 2 + (z - boss.Z) ^ 2) < 70 + r then return false end
		return distPath(x, z) > (pathGap or 20) + r
	end
	local function randomSpot(r, pathGap)
		for _ = 1, 40 do
			local x, z = cx + rng:NextNumber(-half, half), cz + rng:NextNumber(-half, half)
			if clearOf(x, z, r, pathGap) then return Vector3.new(x, 0, z) end
		end
	end

	-- worn path from the hub to the boss
	local pathF = Instance.new("Folder")
	pathF.Name = "Path"
	pathF.Parent = root
	for i = 0, 59 do
		local a, b = samples[i + 1], samples[i + 2]
		local mid = (a + b) / 2
		local l = (b - a).Magnitude
		P(pathF, "Tile", Vector3.new(13 + rng:NextNumber(-2, 2), 0.3, l + 1), CFrame.lookAt(mid + Vector3.new(0, 0.12, 0), b + Vector3.new(0, 0.12, 0)), th.path:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.12)), MAT.Pebble, BLOCK, false)
	end

	-- hills
	local hills = Instance.new("Folder") hills.Name = "Hills" hills.Parent = root
	for _ = 1, 18 do
		local w = rng:NextNumber(50, 120)
		local spot = randomSpot(w * 0.5, 15)
		if spot then
			local rise = w * rng:NextNumber(0.16, 0.3)
			P(hills, "Hill", Vector3.new(w, w, w), CFrame.new(spot.X, rise - w / 2, spot.Z), th.hill:Lerp(th.rock, rng:NextNumber(0, 0.25)), th.hillMat, BALL)
		end
	end

	-- mesas with a ramp, a pair of ruin pillars on top
	local mesas = Instance.new("Folder") mesas.Name = "Mesas" mesas.Parent = root
	for _ = 1, 8 do
		local w, d, h = rng:NextNumber(40, 80), rng:NextNumber(40, 80), rng:NextNumber(14, 26)
		local spot = randomSpot(math.max(w, d) * 0.5 + 30, 25)
		if spot then
			local base = CFrame.new(spot) * CFrame.Angles(0, math.rad(rng:NextInteger(0, 3) * 90 + rng:NextNumber(-12, 12)), 0)
			P(mesas, "Mesa", Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), th.rock, th.rockMat)
			P(mesas, "MesaTop", Vector3.new(w + 1, 1, d + 1), base * CFrame.new(0, h + 0.2, 0), th.hill, th.hillMat)
			local ang = math.rad(24)
			local horiz = h / math.tan(ang)
			local rampLen = math.sqrt(h * h + horiz * horiz)
			P(mesas, "Ramp", Vector3.new(16, 1.4, rampLen), base * CFrame.new(0, h / 2, d / 2 + horiz / 2) * CFrame.Angles(ang, 0, 0), th.path, MAT.Pebble)
			for _, sx in ipairs({ -1, 1 }) do
				local ph = rng:NextNumber(8, 14)
				P(mesas, "Pillar", Vector3.new(3, ph, 3), base * CFrame.new(sx * w * 0.3, h + ph / 2 + 0.5, -d * 0.25), th.ruin, MAT.Concrete)
			end
			local gem = P(mesas, "Beacon", Vector3.new(2, 2, 2), base * CFrame.new(0, h + 2.5, 0), th.accent, MAT.Neon, BALL, false)
			lightAt(gem, th.accent, 24, 1.8)
		end
	end

	-- canyon walls make corridors and chokepoints
	local walls = Instance.new("Folder") walls.Name = "Canyon" walls.Parent = root
	for _ = 1, 10 do
		local l, h = rng:NextNumber(90, 200), rng:NextNumber(18, 34)
		local spot = randomSpot(l * 0.5, 30)
		if spot then
			local yaw = rng:NextInteger(0, 1) * 90 + rng:NextNumber(-18, 18)
			local base = CFrame.new(spot) * CFrame.Angles(0, math.rad(yaw), 0)
			P(walls, "CliffWall", Vector3.new(l, h, 14), base * CFrame.new(0, h / 2, 0), th.rock, th.rockMat)
			for k = 1, 4 do
				local bh = rng:NextNumber(h * 0.6, h * 1.15)
				P(walls, "CliffBlock", Vector3.new(rng:NextNumber(16, 30), bh, rng:NextNumber(12, 20)), base * CFrame.new(rng:NextNumber(-l / 2, l / 2), bh / 2, rng:NextNumber(-4, 4)) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), th.rock:Lerp(th.hill, 0.15), th.rockMat)
			end
		end
	end

	-- river (lava in the volcano) wandering across the zone, with bridges
	local riverF = Instance.new("Folder") riverF.Name = "River" riverF.Parent = root
	for r = 1, 2 do
		local alongX = r == 1
		local pos = Vector3.new(alongX and cx - half or cx + rng:NextNumber(-250, 250), 0, alongX and cz + rng:NextNumber(-150, 150) or cz - half)
		local heading = alongX and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
		local segs = {}
		for i = 1, 30 do
			local turn = math.rad(rng:NextNumber(-28, 28))
			heading = (CFrame.Angles(0, turn, 0) * heading)
			local want = alongX and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
			heading = (heading + want * 0.35).Unit
			local nxt = pos + heading * 38
			if math.abs(nxt.X - cx) > half or math.abs(nxt.Z - cz) > half then break end
			local mid = (pos + nxt) / 2
			local safe = math.sqrt((mid.X - hub.X) ^ 2 + (mid.Z - hub.Z) ^ 2) > 95 and math.sqrt((mid.X - boss.X) ^ 2 + (mid.Z - boss.Z) ^ 2) > 85
			if safe then
				local seg = P(riverF, th.lava and "Lava" or "Water", Vector3.new(20, 0.5, 39.5), CFrame.lookAt(mid + Vector3.new(0, 0.2, 0), nxt + Vector3.new(0, 0.2, 0)), th.liquid, th.liquidMat, BLOCK, false)
				seg.Transparency = th.lava and 0 or 0.25
				if th.lava then
					seg.Parent = lavaFolder
					if i % 3 == 0 then lightAt(seg, th.liquid, 22, 2) end
				end
				segs[#segs + 1] = { mid = mid, dir = (nxt - pos).Unit }
			end
			pos = nxt
		end
		-- bridge where the river crosses the path, plus two more
		local picks, bestI, bestD = {}, nil, 1e9
		for i, s in ipairs(segs) do
			local d = distPath(s.mid.X, s.mid.Z)
			if d < bestD then bestD, bestI = d, i end
		end
		if bestI then picks[#picks + 1] = bestI end
		for _ = 1, 2 do if #segs > 0 then picks[#picks + 1] = rng:NextInteger(1, #segs) end end
		for _, i in ipairs(picks) do
			local s = segs[i]
			local bp = CFrame.lookAt(s.mid + Vector3.new(0, 0.7, 0), s.mid + Vector3.new(0, 0.7, 0) + Vector3.new(-s.dir.Z, 0, s.dir.X))
			P(riverF, "Bridge", Vector3.new(15, 1, 38), bp, C(130, 95, 60), MAT.WoodPlanks)
			for _, sx in ipairs({ -1, 1 }) do
				P(riverF, "BridgeRail", Vector3.new(0.8, 2.4, 38), bp * CFrame.new(sx * 7, 1.5, 0), C(100, 70, 45), MAT.Wood)
				P(riverF, "BridgePost", Vector3.new(1.4, 4, 1.4), bp * CFrame.new(sx * 7, 2, -18), C(90, 62, 40), MAT.Wood)
				P(riverF, "BridgePost", Vector3.new(1.4, 4, 1.4), bp * CFrame.new(sx * 7, 2, 18), C(90, 62, 40), MAT.Wood)
			end
		end
	end

	-- ruins
	local ruins = Instance.new("Folder") ruins.Name = "Ruins" ruins.Parent = root
	for _ = 1, 9 do
		local spot = randomSpot(30, 18)
		if spot then
			local base = CFrame.new(spot) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			for k = 1, rng:NextInteger(5, 8) do
				local off = Vector3.new(rng:NextNumber(-22, 22), 0, rng:NextNumber(-22, 22))
				local ph = rng:NextNumber(6, 18)
				local pc = P(ruins, "RuinPillar", Vector3.new(ph, 3.4, 3.4), base * CFrame.new(off + Vector3.new(0, ph / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), th.ruin, MAT.Concrete, CYL)
				if rng:NextNumber() < 0.4 then
					pc.CFrame = base * CFrame.new(off + Vector3.new(0, 1.7, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0) * CFrame.Angles(0, 0, math.pi / 2)
				end
			end
			for k = 1, 3 do
				P(ruins, "RuinWall", Vector3.new(rng:NextNumber(8, 16), rng:NextNumber(4, 9), 2), base * CFrame.new(rng:NextNumber(-20, 20), 3, rng:NextNumber(-20, 20)) * CFrame.Angles(0, rng:NextNumber(0, 3), rng:NextNumber(-0.08, 0.08)), th.ruin, MAT.Brick)
			end
			P(ruins, "ArchL", Vector3.new(2.6, 14, 2.6), base * CFrame.new(-6, 7, 0), th.ruin, MAT.Concrete)
			P(ruins, "ArchR", Vector3.new(2.6, 14, 2.6), base * CFrame.new(6, 7, 0), th.ruin, MAT.Concrete)
			P(ruins, "ArchTop", Vector3.new(15, 2.4, 3), base * CFrame.new(0, 14.5, 0), th.ruin, MAT.Concrete)
			local rune = P(ruins, "Rune", Vector3.new(2, 2, 0.4), base * CFrame.new(0, 11, 0), th.accent, MAT.Neon, BLOCK, false)
			lightAt(rune, th.accent, 16, 1.4)
		end
	end

	-- camps with tents and a fire
	local camps = Instance.new("Folder") camps.Name = "Camps" camps.Parent = root
	for _ = 1, 5 do
		local spot = randomSpot(22, 10)
		if spot then
			local base = CFrame.new(spot) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
			local cloth = ({ C(170, 60, 50), C(60, 100, 160), C(190, 160, 70), C(90, 130, 80) })[rng:NextInteger(1, 4)]
			for _, tx in ipairs({ -9, 9 }) do
				for _, s in ipairs({ -1, 1 }) do
					P(camps, "Tent", Vector3.new(0.5, 8, 9), base * CFrame.new(tx + s * 2.2, 3.4, 0) * CFrame.Angles(0, 0, s * math.rad(32)), cloth, MAT.Fabric)
				end
			end
			local fire = P(camps, "Campfire", Vector3.new(2.5, 0.8, 2.5), base * CFrame.new(0, 0.4, 7), C(60, 45, 40), MAT.Slate, BLOCK, false)
			local f = Instance.new("Fire") f.Size = 6 f.Heat = 8 f.Parent = fire
			lightAt(fire, C(255, 170, 90), 28, 2)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				P(camps, "FireStone", Vector3.new(1, 0.9, 1), base * CFrame.new(math.cos(a) * 2.4, 0.4, 7 + math.sin(a) * 2.4), th.rock, MAT.Slate, BALL)
			end
			for k = 1, 3 do
				P(camps, "Crate", Vector3.new(2.6, 2.6, 2.6), base * CFrame.new(-6 + k * 2.8, 1.3, 13) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0), C(150, 110, 65), MAT.Wood)
			end
			P(camps, "BannerPole", Vector3.new(0.5, 13, 0.5), base * CFrame.new(14, 6.5, 5), C(90, 62, 40), MAT.Wood)
			P(camps, "Banner", Vector3.new(0.2, 5, 3.2), base * CFrame.new(14, 10, 6.8), cloth, MAT.Fabric)
		end
	end

	-- themed props
	local props = Instance.new("Folder") props.Name = "Props" props.Parent = root
	local function prop(kind, pos)
		local base = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		if kind == "tree" then
			local h = rng:NextNumber(14, 26)
			P(props, "Trunk", Vector3.new(2.6, h, 2.6), base * CFrame.new(0, h / 2, 0), C(95, 68, 42), MAT.Wood)
			for k = 1, 3 do
				local r = rng:NextNumber(9, 15) - k * 1.5
				P(props, "Leaves", Vector3.new(r, r, r), base * CFrame.new(rng:NextNumber(-2, 2), h + k * 2.2 - 1, rng:NextNumber(-2, 2)), th.hill:Lerp(C(40, 120, 50), 0.5), MAT.Grass, BALL, false)
			end
		elseif kind == "pine" then
			local h = rng:NextNumber(14, 24)
			P(props, "Trunk", Vector3.new(2, h * 0.4, 2), base * CFrame.new(0, h * 0.2, 0), C(90, 65, 45), MAT.Wood)
			for k = 0, 3 do
				local w = 12 - k * 2.8
				P(props, "Boughs", Vector3.new(w, 4, w), base * CFrame.new(0, h * 0.35 + k * 3.6, 0), k % 2 == 0 and C(40, 90, 60) or C(235, 245, 250), MAT.Grass)
			end
		elseif kind == "cactus" then
			local h = rng:NextNumber(8, 16)
			P(props, "Cactus", Vector3.new(h, 2.6, 2.6), base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), C(80, 140, 70), MAT.Grass, CYL)
			for _, s in ipairs({ -1, 1 }) do
				local ah = rng:NextNumber(3, 6)
				P(props, "CactusArm", Vector3.new(ah, 1.8, 1.8), base * CFrame.new(s * 2.6, h * 0.55 + ah / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), C(80, 140, 70), MAT.Grass, CYL)
				P(props, "CactusElbow", Vector3.new(1.8, 1.8, 1.8), base * CFrame.new(s * 2.6, h * 0.55, 0), C(80, 140, 70), MAT.Grass, BALL)
			end
		elseif kind == "deadtree" then
			local h = rng:NextNumber(10, 18)
			P(props, "Trunk", Vector3.new(2, h, 2), base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.12, 0.12)), th.rock:Lerp(C(80, 60, 40), 0.5), MAT.Wood)
			for _, s in ipairs({ -1, 1 }) do
				P(props, "Branch", Vector3.new(0.9, 7, 0.9), base * CFrame.new(s * 2.4, h * 0.7, 0) * CFrame.Angles(0, 0, -s * 0.9), th.rock:Lerp(C(80, 60, 40), 0.5), MAT.Wood)
			end
		elseif kind == "rock" then
			local s = rng:NextNumber(4, 12)
			P(props, "Boulder", Vector3.new(s, s * 0.8, s * 1.1), base * CFrame.new(0, s * 0.25, 0) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.4, 0.4)), th.rock:Lerp(C(100, 100, 100), 0.15), th.rockMat, BALL)
		elseif kind == "crystal" then
			local h = rng:NextNumber(8, 20)
			for k = 1, 3 do
				local ch = h * rng:NextNumber(0.5, 1)
				local c = P(props, "Crystal", Vector3.new(2.4, ch, 2.4), base * CFrame.new(rng:NextNumber(-3, 3), ch / 2, rng:NextNumber(-3, 3)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)), th.accent, zone.Id == "Snow" and MAT.Ice or MAT.Neon)
				c.Transparency = 0.15
				if k == 1 then lightAt(c, th.accent, 20, 1.4) end
			end
		elseif kind == "dune" then
			local w = rng:NextNumber(40, 90)
			P(props, "Dune", Vector3.new(w, w, w), base * CFrame.new(0, w * 0.12 - w / 2 + 2, 0), th.hill, th.hillMat, BALL)
		elseif kind == "spire" then
			local h = rng:NextNumber(14, 34)
			P(props, "Spire", Vector3.new(5, h, 5), base * CFrame.new(0, h / 2, 0), th.rock, MAT.Basalt)
			P(props, "SpireMid", Vector3.new(3.2, h * 0.7, 3.2), base * CFrame.new(0, h * 0.85, 0), th.rock:Lerp(th.hill, 0.3), MAT.Basalt)
			local vein = P(props, "Vein", Vector3.new(0.4, h * 0.8, 0.5), base * CFrame.new(2.6, h * 0.45, 0), th.accent, MAT.Neon, BLOCK, false)
			if rng:NextNumber() < 0.4 then lightAt(vein, th.accent, 18, 1.6) end
		elseif kind == "mushroom" then
			local h = rng:NextNumber(4, 9)
			P(props, "Stem", Vector3.new(1.4, h, 1.4), base * CFrame.new(0, h / 2, 0), C(220, 210, 230), MAT.SmoothPlastic)
			local cap = P(props, "Cap", Vector3.new(h * 1.2, h * 0.7, h * 1.2), base * CFrame.new(0, h, 0), th.accent, MAT.Neon, BALL, false)
			cap.Transparency = 0.1
			lightAt(cap, th.accent, 16, 1.2)
		elseif kind == "drift" then
			local w = rng:NextNumber(14, 34)
			P(props, "Snowdrift", Vector3.new(w, w, w), base * CFrame.new(0, w * 0.1 - w / 2 + 1, 0), C(240, 246, 252), MAT.Snow, BALL)
		end
	end

	local mixes = {
		Wilds = { tree = 70, rock = 25, deadtree = 5 },
		Cave = { crystal = 35, mushroom = 25, rock = 30, spire = 10 },
		Snow = { pine = 55, crystal = 15, rock = 15, drift = 15 },
		Desert = { cactus = 45, rock = 20, dune = 12, deadtree = 18 },
		Volcano = { spire = 45, rock = 30, deadtree = 15, crystal = 10 },
	}
	local mix = mixes[zone.Id]
	local total = 0
	for _, w in pairs(mix) do total += w end
	for _ = 1, 150 do
		local pick, acc = rng:NextNumber(0, total), 0
		for kind, w in pairs(mix) do
			acc += w
			if pick <= acc then
				local spot = randomSpot(kind == "dune" and 40 or 6, 10)
				if spot then prop(kind, spot) end
				break
			end
		end
	end

	-- landmarks: two giant obelisks visible from far away
	local marks = Instance.new("Folder") marks.Name = "Landmarks" marks.Parent = root
	for _ = 1, 2 do
		local spot = randomSpot(14, 25)
		if spot then
			P(marks, "ObeliskBase", Vector3.new(16, 4, 16), CFrame.new(spot + Vector3.new(0, 2, 0)), th.ruin, MAT.Concrete)
			P(marks, "Obelisk", Vector3.new(8, 54, 8), CFrame.new(spot + Vector3.new(0, 31, 0)), th.rock, th.rockMat)
			local tip = P(marks, "ObeliskTip", Vector3.new(6, 6, 6), CFrame.new(spot + Vector3.new(0, 61, 0)), th.accent, MAT.Neon, BALL, false)
			lightAt(tip, th.accent, 60, 2.2)
			for k = 1, 4 do
				local rn = P(marks, "ObeliskRune", Vector3.new(4.5, 1.2, 0.3), CFrame.new(spot + Vector3.new(0, 14 + k * 8, 0)) * CFrame.Angles(0, math.rad(90 * (k % 2)), 0) * CFrame.new(0, 0, -4.2), th.accent, MAT.Neon, BLOCK, false)
			end
		end
	end

	-- boss arena: raised dais, ring of pillars and braziers
	local arena = Instance.new("Folder") arena.Name = "BossArena" arena.Parent = root
	local bp = Vector3.new(boss.X, 0, boss.Z)
	P(arena, "Dais", Vector3.new(2, 70, 70), CFrame.new(bp + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2), th.ruin, MAT.Concrete, CYL)
	P(arena, "DaisRing", Vector3.new(2.2, 56, 56), CFrame.new(bp + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, 0, math.pi / 2), th.rock, th.rockMat, CYL)
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		local pp = bp + Vector3.new(math.cos(a) * 48, 0, math.sin(a) * 48)
		local h = 20 + (k % 2) * 8
		P(arena, "ArenaPillar", Vector3.new(5, h, 5), CFrame.new(pp + Vector3.new(0, h / 2, 0)), th.ruin, MAT.Concrete)
		local orb = P(arena, "ArenaOrb", Vector3.new(3, 3, 3), CFrame.new(pp + Vector3.new(0, h + 2, 0)), th.accent, MAT.Neon, BALL, false)
		if k % 3 == 0 then lightAt(orb, th.accent, 40, 2) end
	end
	for _, s in ipairs({ { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
		local bpos = bp + Vector3.new(s[1] * 28, 0, s[2] * 28)
		P(arena, "BrazierBase", Vector3.new(3, 5, 3), CFrame.new(bpos + Vector3.new(0, 2.5, 0)), th.rock, th.rockMat)
		local bowl = P(arena, "BrazierBowl", Vector3.new(5, 1.5, 5), CFrame.new(bpos + Vector3.new(0, 5.4, 0)), C(40, 40, 45), MAT.Metal, BLOCK, false)
		local f = Instance.new("Fire") f.Size = 9 f.Heat = 10 f.Color = th.accent f.SecondaryColor = th.accent:Lerp(C(255, 255, 255), 0.3) f.Parent = bowl
		lightAt(bowl, th.accent, 36, 2)
	end
end

for i, zone in ipairs(Config.Zones) do
	task.spawn(buildZone, zone, i)
end

-- Lava burns anyone who wades into it
task.spawn(function()
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	while true do
		task.wait(0.5)
		params.FilterDescendantsInstances = { lavaFolder }
		for _, plr in ipairs(Players:GetPlayers()) do
			local c = plr.Character
			local hrp = c and c:FindFirstChild("HumanoidRootPart")
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 and hrp.Position.Y < 3.6 and hrp.Position.Y > -2 then
				if #Workspace:GetPartBoundsInRadius(hrp.Position - Vector3.new(0, 2.6, 0), 2, params) > 0 then
					hum:TakeDamage(math.max(12, hum.MaxHealth * 0.1))
				end
			end
		end
	end
end)
