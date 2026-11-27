-- Builds the big zone maps (1140 x 1140 studs). Run from the command bar: require(game.ServerStorage.MapBuilder).build("Cave")
-- load a fresh copy of the config (the command bar caches modules)
local cfgCopy = game.ReplicatedStorage.GameConfig:Clone()
cfgCopy.Parent = game.ServerStorage
local Config = require(cfgCopy)
cfgCopy:Destroy()
local Builder = {}

local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UP = CFrame.Angles(0, 0, math.pi / 2)
local rgb = Color3.fromRGB
local M = Enum.Material

local function folderIn(parent, name)
	local f = parent:FindFirstChild(name) or Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function Builder.build(zoneId)
	local zone = Config.GetZone(zoneId)
	assert(zone, "unknown zone " .. tostring(zoneId))
	local root = folderIn(workspace, "Zones")
	local portals = folderIn(workspace, "Portals")
	local decor = folderIn(workspace, "PortalDecor")
	local npcs = workspace.NPCs
	local old = root:FindFirstChild(zoneId)
	if old then old:Destroy() end
	for _, p in ipairs(portals:GetChildren()) do if p:GetAttribute("Home") == zoneId then p:Destroy() end end
	for _, p in ipairs(decor:GetChildren()) do if p:GetAttribute("Home") == zoneId then p:Destroy() end end
	if npcs:FindFirstChild("QuestGiver_" .. zoneId) then npcs["QuestGiver_" .. zoneId]:Destroy() end

	local folder = folderIn(root, zoneId)
	local rng = Random.new(zone.Center.X * 7 + zone.Center.Z * 13 + 5)
	local C, H, S = zone.Center, zone.Hub, zone.Size
	local HALF = S / 2

	-- parts go into chunk folders that are attached in batches, so Studio never freezes
	local chunk, count = Instance.new("Folder"), 0
	chunk.Name = "Props"
	local function flush()
		if #chunk:GetChildren() > 0 then
			chunk.Parent = folder
		end
		chunk, count = Instance.new("Folder"), 0
		chunk.Name = "Props"
		task.wait()
	end
	local function P(name, size, cf, color, mat, shape, parent)
		local p = Instance.new("Part")
		p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
		p.Material = mat or M.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then p.Shape = shape end
		if parent then
			p.Parent = parent
		else
			p.Parent = chunk
			count += 1
			if count >= 300 then flush() end
		end
		return p
	end
	local function cyl(pos, h, d, color, mat)
		return P("Cyl", Vector3.new(h, d, d), CFrame.new(pos + Vector3.new(0, h / 2, 0)) * UP, color, mat, CYL)
	end
	local function randPos(minHub, margin)
		local m = margin or 40
		while true do
			local x, z = C.X + rng:NextNumber(-HALF + m, HALF - m), C.Z + rng:NextNumber(-HALF + m, HALF - m)
			if (Vector3.new(x, 0, z) - Vector3.new(H.X, 0, H.Z)).Magnitude > (minHub or 60) then
				return Vector3.new(x, 0, z)
			end
		end
	end
	local function glow(part, color, range)
		local l = Instance.new("PointLight"); l.Color = color; l.Range = range or 20; l.Brightness = 1.5; l.Parent = part
	end
	local function sign(pos, text, color)
		cyl(pos, 7, 0.8, rgb(90, 65, 40), M.Wood)
		local board = P("Sign", Vector3.new(11, 3.4, 0.5), CFrame.new(pos + Vector3.new(0, 8, 0)), rgb(70, 50, 32), M.Wood)
		local g = Instance.new("SurfaceGui"); g.Face = Enum.NormalId.Front; g.Parent = board
		local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.Text = text; l.TextScaled = true
		l.TextColor3 = rgb(255, 235, 190); l.Font = Enum.Font.GothamBold; l.Parent = g
		local g2 = g:Clone(); g2.Face = Enum.NormalId.Back; g2.Parent = board
		glow(board, color, 18)
	end

	local theme = Builder.themes[zoneId]
	P("Floor", Vector3.new(S, 4, S), CFrame.new(C + Vector3.new(0, -2, 0)), theme.floor, theme.floorMat, nil, folder)
	for _, w in ipairs({ { 0, HALF + 3, S + 12, 6 }, { 0, -HALF - 3, S + 12, 6 }, { HALF + 3, 0, 6, S + 12 }, { -HALF - 3, 0, 6, S + 12 } }) do
		P("Wall", Vector3.new(w[3], 90, w[4]), CFrame.new(C + Vector3.new(w[1], 43, w[2])), theme.wall, theme.wallMat, nil, folder)
	end
	-- hub: platform, lamps, return portal, quest giver
	P("Hub", Vector3.new(0.4, 70, 70), CFrame.new(H + Vector3.new(0, 0.2, 0)) * UP, theme.hub, theme.hubMat, CYL, folder)
	for _, o in ipairs({ { 28, 28 }, { -28, 28 }, { 28, -28 }, { -28, -28 } }) do
		local base = H + Vector3.new(o[1], 0.4, o[2])
		cyl(base, 11, 1, rgb(60, 55, 55), M.Slate)
		local orb = P("Orb", Vector3.new(3, 3, 3), CFrame.new(base + Vector3.new(0, 12.5, 0)), zone.Color, M.Neon, BALL)
		glow(orb, zone.Color, 30)
	end
	do
		local pos, look = H + Vector3.new(0, 0.4, -14), H + Vector3.new(0, 0.4, 20)
		local up = Vector3.new(0, 7.5, 0)
		local cf = CFrame.lookAt(pos + up, look + up)
		local plane = P("Portal_Village_" .. zoneId, Vector3.new(10, 13, 0.6), cf, rgb(120, 200, 255), M.Neon, nil, portals)
		plane.Transparency = 0.3; plane.CanCollide = false
		plane:SetAttribute("Dest", "Village"); plane:SetAttribute("Home", zoneId)
		glow(plane, rgb(120, 200, 255), 24)
		local gui = Instance.new("BillboardGui"); gui.Size = UDim2.fromOffset(180, 30); gui.StudsOffset = Vector3.new(0, 9, 0); gui.MaxDistance = 120; gui.Adornee = plane; gui.Parent = plane
		local l = Instance.new("TextLabel"); l.Size = UDim2.fromScale(1, 1); l.BackgroundTransparency = 1; l.Text = "Back to Village"; l.TextColor3 = Color3.new(1, 1, 1); l.TextStrokeTransparency = 0.3; l.Font = Enum.Font.GothamBold; l.TextSize = 16; l.Parent = gui
		for _, s in ipairs({ -6.2, 6.2 }) do
			P("PortalPillar", Vector3.new(2, 15, 2), cf * CFrame.new(s, 0, 0), rgb(50, 50, 60), M.Slate, nil, decor):SetAttribute("Home", zoneId)
		end
		P("PortalTop", Vector3.new(14.4, 2, 2), cf * CFrame.new(0, 7.5, 0), rgb(50, 50, 60), M.Slate, nil, decor):SetAttribute("Home", zoneId)
	end

	theme.decorate({ P = P, cyl = cyl, randPos = randPos, glow = glow, sign = sign, rng = rng, C = C, H = H, S = S, zone = zone, rgb = rgb, M = M, CYL = CYL, BALL = BALL, UP = UP, flush = flush, boss = zone.BossSpot })
	flush()

	local qg = npcs.QuestGiver:Clone()
	qg.Name = "QuestGiver_" .. zoneId
	qg:PivotTo(CFrame.lookAt(H + Vector3.new(14, 3.4, 8), H + Vector3.new(0, 3.4, 0)))
	qg.Parent = npcs
	return #folder:GetDescendants()
end

local function boundedSteps(t, n, fn)
	for i = 1, n do
		fn(i)
		if i % 40 == 0 then task.wait() end
	end
end

Builder.themes = {}

-- ============ VERDANT WILDS (levels 1-20) ============
Builder.themes.Wilds = {
	floor = rgb(98, 150, 82), floorMat = M.Grass, wall = rgb(55, 80, 50), wallMat = M.Slate, hub = rgb(150, 125, 95), hubMat = M.Cobblestone,
	decorate = function(t)
		local P, cyl, rgb, M = t.P, t.cyl, t.rgb, t.M
		-- a dirt road from the hub north to the Warden's grove
		P("Road", Vector3.new(16, 0.3, 1020), CFrame.new(t.C.X, 0.15, t.H.Z + 520), rgb(140, 110, 75), M.Ground)
		boundedSteps(t, 600, function() -- oak trees
			local p = t.randPos(50); local s = t.rng:NextNumber(0.8, 1.6)
			if math.abs(p.X - t.C.X) < 14 then return end
			cyl(p, 9 * s, 2 * s, rgb(100, 70, 45), M.Wood)
			P("Leaves", Vector3.new(11, 8, 11) * s, CFrame.new(p + Vector3.new(0, 11 * s, 0)), rgb(60, 125, 55), M.Grass, t.BALL)
			P("Leaves", Vector3.new(7, 6, 7) * s, CFrame.new(p + Vector3.new(2 * s, 14 * s, 1)), rgb(75, 145, 65), M.Grass, t.BALL)
		end)
		boundedSteps(t, 400, function() -- bushes
			local p = t.randPos(40); local d = t.rng:NextNumber(3, 6)
			P("Bush", Vector3.new(d, d * 0.7, d), CFrame.new(p + Vector3.new(0, d * 0.2, 0)), rgb(70, 140, 60), M.Grass, t.BALL)
		end)
		boundedSteps(t, 250, function() -- rocks
			local p = t.randPos(40); local d = t.rng:NextNumber(3, 9)
			P("Rock", Vector3.new(d, d * 0.7, d * 1.1), CFrame.new(p + Vector3.new(0, d * 0.2, 0)) * CFrame.Angles(t.rng:NextNumber(0, 3), t.rng:NextNumber(0, 3), 0), rgb(115, 115, 110), M.Slate, t.BALL)
		end)
		boundedSteps(t, 300, function() -- flowers
			local p = t.randPos(40)
			local col = ({ rgb(255, 120, 150), rgb(255, 230, 110), rgb(150, 160, 255), rgb(255, 255, 255) })[t.rng:NextInteger(1, 4)]
			P("Flower", Vector3.new(0.9, 0.9, 0.9), CFrame.new(p + Vector3.new(0, 0.7, 0)), col, M.SmoothPlastic, t.BALL)
		end)
		-- camps with a fire, one per difficulty band
		for i, band in ipairs({ { 200, "Boar Fields  Lv 1-5" }, { 480, "Bandit Lands  Lv 6-10" }, { 770, "Wolf Woods  Lv 11-15" }, { 1020, "Troll Deep  Lv 16-20" } }) do
			local z = t.H.Z + band[1]
			t.sign(Vector3.new(t.C.X + 14, 0, z), band[2], rgb(255, 200, 120))
			for c = 1, 3 do
				local cp = Vector3.new(t.C.X + t.rng:NextNumber(-250, 250), 0, z + t.rng:NextNumber(-60, 60))
				local fire = P("Campfire", Vector3.new(2, 2, 2), CFrame.new(cp + Vector3.new(0, 1, 0)), rgb(255, 140, 40), M.Neon, t.BALL)
				t.glow(fire, rgb(255, 150, 60), 28)
				for k = 0, 2 do
					P("Tent", Vector3.new(7, 5, 7), CFrame.new(cp + Vector3.new(math.cos(k * 2.1) * 9, 2.5, math.sin(k * 2.1) * 9)) * CFrame.Angles(0, k, 0), rgb(150, 125, 90), M.Fabric)
				end
			end
		end
		-- the Warden's grove
		local b = t.boss
		cyl(b, 1, 46, rgb(110, 105, 95), M.Cobblestone)
		for k = 1, 12 do
			local a = k / 12 * math.pi * 2
			local sp = b + Vector3.new(math.cos(a) * 38, 0, math.sin(a) * 38)
			cyl(sp, 20, 3, rgb(120, 115, 105), M.Slate)
			local gem = P("RuneGem", Vector3.new(2.4, 2.4, 2.4), CFrame.new(sp + Vector3.new(0, 21, 0)), rgb(110, 230, 120), M.Neon, t.BALL)
			t.glow(gem, rgb(110, 230, 120), 24)
		end
	end,
}

-- ============ DARK CAVE ============
Builder.themes.Cave = {
	floor = rgb(48, 42, 58), floorMat = M.Slate, wall = rgb(30, 26, 38), wallMat = M.Basalt, hub = rgb(90, 70, 120), hubMat = M.Slate,
	decorate = function(t)
		local P, cyl, rgb, M = t.P, t.cyl, t.rgb, t.M
		boundedSteps(t, 450, function()
			local p = t.randPos(); local c = rgb(70, 62, 85); local s = t.rng:NextNumber(0.8, 1.7)
			cyl(p, 4 * s, 4.4 * s, c, M.Slate)
			cyl(p + Vector3.new(0, 4 * s, 0), 4 * s, 2.8 * s, c, M.Slate)
			cyl(p + Vector3.new(0, 8 * s, 0), 4 * s, 1.2 * s, c, M.Slate)
		end)
		boundedSteps(t, 350, function()
			local p = t.randPos(); local d = t.rng:NextNumber(4, 12)
			P("Boulder", Vector3.new(d, d * 0.8, d * 1.1), CFrame.new(p + Vector3.new(0, d * 0.25, 0)) * CFrame.Angles(t.rng:NextNumber(0, 3), t.rng:NextNumber(0, 3), 0), rgb(60, 55, 70), M.Slate, t.BALL)
		end)
		boundedSteps(t, 280, function(i)
			local p = t.randPos(40)
			local col = ({ rgb(150, 90, 255), rgb(90, 160, 255), rgb(200, 100, 255) })[t.rng:NextInteger(1, 3)]
			local h = t.rng:NextNumber(4, 10)
			local c = P("Crystal", Vector3.new(1.8, h, 1.8), CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(t.rng:NextNumber(-0.3, 0.3), t.rng:NextNumber(0, 3), t.rng:NextNumber(-0.3, 0.3)), col, M.Neon)
			if i % 4 == 0 then t.glow(c, col, 18) end
		end)
		local tp = t.boss
		P("ThroneBase", Vector3.new(34, 3, 28), CFrame.new(tp + Vector3.new(0, 1.5, 0)), rgb(80, 72, 60), M.Slate)
		P("ThroneBack", Vector3.new(18, 20, 3), CFrame.new(tp + Vector3.new(0, 13, 10)), rgb(100, 90, 70), M.Slate)
	end,
}

-- ============ SNOW PEAK ============
Builder.themes.Snow = {
	floor = rgb(235, 242, 250), floorMat = M.Snow, wall = rgb(170, 190, 215), wallMat = M.Ice, hub = rgb(200, 225, 245), hubMat = M.Ice,
	decorate = function(t)
		local P, cyl, rgb, M = t.P, t.cyl, t.rgb, t.M
		boundedSteps(t, 550, function()
			local p = t.randPos(); local s = t.rng:NextNumber(0.8, 1.6)
			cyl(p, 6 * s, 1.4 * s, rgb(90, 60, 40), M.Wood)
			cyl(p + Vector3.new(0, 5 * s, 0), 3.5 * s, 9 * s, rgb(40, 85, 60), M.Grass)
			cyl(p + Vector3.new(0, 8 * s, 0), 3.5 * s, 6.5 * s, rgb(55, 105, 75), M.Grass)
			cyl(p + Vector3.new(0, 11 * s, 0), 3.5 * s, 3.5 * s, rgb(240, 245, 250), M.Snow)
		end)
		boundedSteps(t, 300, function()
			local p = t.randPos(); local d = t.rng:NextNumber(8, 20)
			P("Drift", Vector3.new(d, d * 0.5, d * 1.2), CFrame.new(p + Vector3.new(0, d * 0.05, 0)), rgb(250, 252, 255), M.Snow, t.BALL)
		end)
		boundedSteps(t, 220, function()
			local p = t.randPos(); local s = t.rng:NextNumber(0.8, 1.7)
			cyl(p, 4 * s, 3.4 * s, rgb(150, 215, 255), M.Ice)
			cyl(p + Vector3.new(0, 4 * s, 0), 4 * s, 1.8 * s, rgb(170, 225, 255), M.Ice)
			cyl(p + Vector3.new(0, 8 * s, 0), 3 * s, 0.7 * s, rgb(200, 240, 255), M.Ice)
		end)
		boundedSteps(t, 40, function()
			local p = t.randPos(80)
			P("Pond", Vector3.new(0.3, 40, 40), CFrame.new(p + Vector3.new(0, 0.15, 0)) * t.UP, rgb(160, 210, 245), M.Ice, t.CYL)
		end)
		local tp = t.boss
		P("IceThrone", Vector3.new(30, 4, 24), CFrame.new(tp + Vector3.new(0, 2, 0)), rgb(160, 210, 250), M.Ice)
		P("IceThroneBack", Vector3.new(18, 24, 4), CFrame.new(tp + Vector3.new(0, 16, 10)), rgb(180, 225, 255), M.Ice)
	end,
}

-- ============ DESERT RUINS ============
Builder.themes.Desert = {
	floor = rgb(232, 196, 125), floorMat = M.Sand, wall = rgb(190, 150, 90), wallMat = M.Sandstone, hub = rgb(210, 175, 110), hubMat = M.Sandstone,
	decorate = function(t)
		local P, cyl, rgb, M = t.P, t.cyl, t.rgb, t.M
		boundedSteps(t, 400, function()
			local p = t.randPos(); local s = t.rng:NextNumber(0.8, 1.5); local g = rgb(70, 130, 70)
			cyl(p, 8 * s, 1.6 * s, g, M.Grass)
			cyl(p + Vector3.new(2 * s, 3 * s, 0), 3 * s, 1.1 * s, g, M.Grass)
			cyl(p + Vector3.new(-2 * s, 4 * s, 0), 3 * s, 1.1 * s, g, M.Grass)
			P("ArmL", Vector3.new(2 * s, 1.1 * s, 1.1 * s), CFrame.new(p + Vector3.new(1 * s, 3 * s, 0)), g, M.Grass)
		end)
		boundedSteps(t, 360, function()
			local p = t.randPos(); local h = t.rng:NextNumber(5, 18)
			P("Pillar", Vector3.new(3.4, h, 3.4), CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, t.rng:NextNumber(0, 3), 0), rgb(205, 175, 125), M.Sandstone)
		end)
		boundedSteps(t, 200, function()
			local p = t.randPos(); local w = t.rng:NextNumber(10, 20)
			P("RuinWall", Vector3.new(w, t.rng:NextNumber(3, 8), 2), CFrame.new(p + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, t.rng:NextNumber(0, 3), 0), rgb(195, 165, 115), M.Sandstone)
		end)
		boundedSteps(t, 240, function()
			local p = t.randPos(); local d = t.rng:NextNumber(24, 50)
			P("Dune", Vector3.new(d, d * 0.3, d * 0.7), CFrame.new(p + Vector3.new(0, d * 0.02, 0)) * CFrame.Angles(0, t.rng:NextNumber(0, 3), 0), rgb(240, 205, 135), M.Sand, t.BALL)
		end)
		local py = t.C + Vector3.new(330, 0, 330)
		for layer = 1, 7 do
			local w = 160 - (layer - 1) * 22
			P("Pyramid", Vector3.new(w, 14, w), CFrame.new(py + Vector3.new(0, 7 + (layer - 1) * 14, 0)), rgb(215, 180, 110), M.Sandstone)
		end
		P("PyramidTip", Vector3.new(10, 10, 10), CFrame.new(py + Vector3.new(0, 104, 0)), rgb(255, 215, 80), M.Neon)
		local tp = t.boss
		P("TombBase", Vector3.new(34, 3, 28), CFrame.new(tp + Vector3.new(0, 1.5, 0)), rgb(220, 190, 110), M.Sandstone)
		P("TombBack", Vector3.new(20, 22, 3), CFrame.new(tp + Vector3.new(0, 14, 10)), rgb(235, 200, 90), M.Sandstone)
	end,
}

-- ============ VOLCANO ============
Builder.themes.Volcano = {
	floor = rgb(38, 32, 32), floorMat = M.Basalt, wall = rgb(25, 18, 18), wallMat = M.Basalt, hub = rgb(70, 50, 45), hubMat = M.Slate,
	decorate = function(t)
		local P, cyl, rgb, M = t.P, t.cyl, t.rgb, t.M
		boundedSteps(t, 400, function()
			local p = t.randPos(); local s = t.rng:NextNumber(0.8, 1.8); local c = rgb(25, 20, 32)
			cyl(p, 5 * s, 4 * s, c, M.Glass)
			cyl(p + Vector3.new(0, 5 * s, 0), 5 * s, 2.4 * s, c, M.Glass)
			cyl(p + Vector3.new(0, 10 * s, 0), 4 * s, 0.9 * s, c, M.Glass)
		end)
		boundedSteps(t, 120, function(i)
			local p = t.randPos(60); local d = t.rng:NextNumber(20, 40)
			local pool = P("Lava", Vector3.new(0.3, d, d), CFrame.new(p + Vector3.new(0, 0.15, 0)) * t.UP, rgb(255, 110, 20), M.Neon, t.CYL)
			if i % 2 == 0 then t.glow(pool, rgb(255, 120, 30), 28) end
		end)
		boundedSteps(t, 300, function()
			local p = t.randPos(); local d = t.rng:NextNumber(4, 11)
			P("Rock", Vector3.new(d, d * 0.8, d * 1.1), CFrame.new(p + Vector3.new(0, d * 0.25, 0)) * CFrame.Angles(t.rng:NextNumber(0, 3), t.rng:NextNumber(0, 3), 0), rgb(55, 40, 38), M.Slate, t.BALL)
		end)
		boundedSteps(t, 140, function(i)
			local p = t.randPos(40)
			local e = P("Ember", Vector3.new(1.2, 1.2, 1.2), CFrame.new(p + Vector3.new(0, 1, 0)), rgb(255, 150, 40), M.Neon, t.BALL)
			if i % 3 == 0 then t.glow(e, rgb(255, 130, 30), 14) end
		end)
		local vp = t.C + Vector3.new(-330, 0, 330)
		for layer = 1, 6 do
			t.cyl(vp + Vector3.new(0, (layer - 1) * 22, 0), 22, 260 - (layer - 1) * 40, rgb(48, 34, 32), M.Basalt)
		end
		local crater = P("Crater", Vector3.new(0.5, 50, 50), CFrame.new(vp + Vector3.new(0, 132.2, 0)) * t.UP, rgb(255, 100, 20), M.Neon, t.CYL)
		t.glow(crater, rgb(255, 110, 30), 80)
		local tp = t.boss
		P("RoostBase", Vector3.new(38, 3, 32), CFrame.new(tp + Vector3.new(0, 1.5, 0)), rgb(70, 40, 35), M.Slate)
		P("RoostSpire", Vector3.new(7, 28, 7), CFrame.new(tp + Vector3.new(-14, 16, 10)), rgb(25, 20, 32), M.Glass)
		P("RoostSpire", Vector3.new(7, 28, 7), CFrame.new(tp + Vector3.new(14, 16, 10)), rgb(25, 20, 32), M.Glass)
	end,
}

return Builder
