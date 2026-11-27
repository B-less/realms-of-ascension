-- DungeonService: one dungeon per zone. Four rooms of enemies (doors lock until cleared), a boss, then a reward chest.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WS = game:GetService("Workspace")
local SS = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Config = require(RS:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))

local function getSpawnFn()
	local fn = SS:FindFirstChild("SpawnEnemyFn")
	if fn and fn:IsA("BindableFunction") then return fn end
	fn = SS:WaitForChild("SpawnEnemyFn", 30)
	return fn and fn:IsA("BindableFunction") and fn or nil
end

local function getPartyMembers(player)
	local fn = SS:FindFirstChild("GetPartyMembers")
	if fn and fn:IsA("BindableFunction") then
		local ok, members = pcall(function() return fn:Invoke(player) end)
		if ok and type(members) == "table" and #members > 0 then return members end
	end
	return { player }
end

local folder = WS:FindFirstChild("Dungeons")
if folder then folder:Destroy() end
folder = Instance.new("Folder")
folder.Name = "Dungeons"
folder.Parent = WS

local H = 22 -- wall height
local DOORW = 14
local CORR = 20
local ROOMS = { { 60, 60 }, { 60, 60 }, { 70, 70 }, { 90, 90 } } -- length, width
local ENTRY = { 40, 40 }
local REWARD = { 40, 40 }

local THEMES = {
	Wilds = { Name = "Overgrown Crypt", Level = 5, Floor = Color3.fromRGB(58, 70, 50), Wall = Color3.fromRGB(78, 92, 66), Accent = Color3.fromRGB(120, 255, 120), Mat = Enum.Material.Slate },
	Cave = { Name = "Bone Catacombs", Level = 22, Floor = Color3.fromRGB(70, 66, 74), Wall = Color3.fromRGB(96, 90, 104), Accent = Color3.fromRGB(190, 150, 255), Mat = Enum.Material.Cobblestone },
	Snow = { Name = "Frozen Citadel", Level = 32, Floor = Color3.fromRGB(150, 190, 215), Wall = Color3.fromRGB(190, 225, 245), Accent = Color3.fromRGB(120, 220, 255), Mat = Enum.Material.Ice },
	Desert = { Name = "Sunken Tomb", Level = 42, Floor = Color3.fromRGB(190, 160, 100), Wall = Color3.fromRGB(215, 185, 125), Accent = Color3.fromRGB(255, 210, 90), Mat = Enum.Material.Sandstone },
	Volcano = { Name = "Magma Sanctum", Level = 52, Floor = Color3.fromRGB(60, 38, 34), Wall = Color3.fromRGB(88, 52, 44), Accent = Color3.fromRGB(255, 120, 40), Mat = Enum.Material.Basalt },
}

local function box(parent, name, size, pos, color, mat, neon)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Position = pos
	p.Anchored = true
	p.Color = color
	p.Material = neon and Enum.Material.Neon or mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function notifyInside(d, text)
	for _, plr in ipairs(Players:GetPlayers()) do
		local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if hrp and d.inside(hrp.Position) then
			PDS.Notify(plr, text)
		end
	end
end

-- Builds a hollow room whose west edge is at x0. doorW/doorE = has an opening on that end.
local function buildRoom(d, x0, len, wid, doorW, doorE, name)
	local O, th, model = d.origin, d.theme, d.model
	local cx, cz = x0 + len / 2, O.Z
	box(model, name .. "Floor", Vector3.new(len, 2, wid), Vector3.new(cx, O.Y - 1, cz), th.Floor, th.Mat)
	box(model, name .. "Ceil", Vector3.new(len, 2, wid), Vector3.new(cx, O.Y + H + 1, cz), th.Wall, th.Mat)
	for _, s in ipairs({ -1, 1 }) do
		box(model, name .. "SideWall", Vector3.new(len, H, 2), Vector3.new(cx, O.Y + H / 2, cz + s * (wid / 2 + 1)), th.Wall, th.Mat)
	end
	local function endWall(x, open)
		if not open then
			box(model, name .. "EndWall", Vector3.new(2, H, wid + 4), Vector3.new(x, O.Y + H / 2, cz), th.Wall, th.Mat)
		else
			local seg = (wid - DOORW) / 2
			for _, s in ipairs({ -1, 1 }) do
				box(model, name .. "EndWall", Vector3.new(2, H, seg), Vector3.new(x, O.Y + H / 2, cz + s * (DOORW / 2 + seg / 2)), th.Wall, th.Mat)
			end
		end
	end
	endWall(x0 - 1, doorW)
	endWall(x0 + len + 1, doorE)
	-- glowing floor stripe and corner pillars
	box(model, name .. "Stripe", Vector3.new(len - 6, 0.2, 1), Vector3.new(cx, O.Y + 0.1, cz), th.Accent, nil, true).CanCollide = false
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			box(model, name .. "Pillar", Vector3.new(3, H, 3), Vector3.new(cx + sx * (len / 2 - 4), O.Y + H / 2, cz + sz * (wid / 2 - 4)), th.Wall:Lerp(Color3.new(0, 0, 0), 0.25), th.Mat)
			box(model, name .. "PillarGlow", Vector3.new(3.2, 1, 3.2), Vector3.new(cx + sx * (len / 2 - 4), O.Y + 6, cz + sz * (wid / 2 - 4)), th.Accent, nil, true)
		end
	end
	local lamp = box(model, name .. "Lamp", Vector3.new(4, 1, 4), Vector3.new(cx, O.Y + H - 0.5, cz), th.Accent, nil, true)
	lamp.CanCollide = false
	local l = Instance.new("PointLight")
	l.Color = th.Accent
	l.Range = math.max(len, wid) * 0.9
	l.Brightness = 1.6
	l.Parent = lamp
end

local function buildCorridor(d, x0, name)
	local O, th, model = d.origin, d.theme, d.model
	local cx = x0 + CORR / 2
	box(model, name .. "Floor", Vector3.new(CORR, 2, DOORW + 4), Vector3.new(cx, O.Y - 1, O.Z), th.Floor, th.Mat)
	box(model, name .. "Ceil", Vector3.new(CORR, 2, DOORW + 4), Vector3.new(cx, O.Y + H + 1, O.Z), th.Wall, th.Mat)
	for _, s in ipairs({ -1, 1 }) do
		box(model, name .. "Wall", Vector3.new(CORR, H, 2), Vector3.new(cx, O.Y + H / 2, O.Z + s * (DOORW / 2 + 1)), th.Wall, th.Mat)
	end
	local lamp = box(model, name .. "Lamp", Vector3.new(2, 1, 2), Vector3.new(cx, O.Y + H - 0.5, O.Z), th.Accent, nil, true)
	lamp.CanCollide = false
	local l = Instance.new("PointLight")
	l.Color = th.Accent
	l.Range = 22
	l.Brightness = 1.2
	l.Parent = lamp
	-- the door sits at the start of the corridor
	local door = box(model, name .. "Door", Vector3.new(2, H, DOORW), Vector3.new(x0 + 1, O.Y + H / 2, O.Z), Color3.fromRGB(40, 40, 50), Enum.Material.Metal)
	door.Transparency = 0.15
	local glow = box(door, "Glow", Vector3.new(0.4, H - 4, DOORW - 4), door.Position, th.Accent, nil, true)
	glow.CanCollide = false
	glow.Transparency = 0.3
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = door, glow
	w.Parent = door
	return door
end

local function setDoor(door, open)
	for _, p in ipairs({ door, door:FindFirstChild("Glow") }) do
		p.CanCollide = not open
		TweenService:Create(p, TweenInfo.new(0.6), { Transparency = open and 1 or (p.Name == "Glow" and 0.3 or 0.15) }):Play()
	end
end

local function leaveTo(player, zone)
	player:SetAttribute("DungeonZone", nil)
	player:SetAttribute("DungeonRunKey", nil)
	player:SetAttribute("DungeonTeamSize", nil)
	local char = player.Character
	if char then
		pcall(function() player:RequestStreamAroundAsync(zone.Hub) end)
		char:PivotTo(CFrame.new(zone.Hub + Vector3.new(0, 6, 8)))
	end
end

local function exitPad(d, x, label)
	local pad = box(d.model, "ExitPad", Vector3.new(6, 0.6, 6), Vector3.new(x, d.origin.Y + 0.3, d.origin.Z - d.theme.padZ), Color3.fromRGB(230, 230, 255), nil, true)
	pad.CanCollide = false
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Leave dungeon"
	pp.ObjectText = label
	pp.HoldDuration = 0.5
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = pad
	pp.Triggered:Connect(function(player)
		leaveTo(player, d.zone)
	end)
end

-- ===== RUN LOGIC =====
local dungeons = {}

local function clearEnemies(d)
	for _, m in ipairs(d.enemies) do
		if m.Parent then m:Destroy() end
	end
	d.enemies = {}
end

local function resetDungeon(d)
	clearEnemies(d)
	for _, door in ipairs(d.doors) do setDoor(door, false) end
	if d.chest then d.chest:Destroy() d.chest = nil end
	d.run = nil
end

local function randomSpot(d, x0, len, wid)
	local O = d.origin
	return Vector3.new(x0 + 10 + math.random() * (len - 20), O.Y, O.Z + (math.random() - 0.5) * (wid - 20))
end

local function spawnRoomEnemies(d, idx)
	local run = d.run
	local spec = d.specs[idx]
	local x0, len, wid = d.rx[idx], ROOMS[idx][1], ROOMS[idx][2]
	run.alive = 0
	for _, entry in ipairs(spec) do
		for _ = 1, entry[2] do
			local fn = getSpawnFn()
			if not fn then
				warn("Dungeon spawn skipped: SpawnEnemyFn unavailable")
				return
			end
			local model = fn:Invoke(entry[1], randomSpot(d, x0, len, wid))
			if model then
				local hum = model:FindFirstChildOfClass("Humanoid")
				if entry[3] and hum then
					hum.MaxHealth = hum.MaxHealth * entry[3]
					hum.Health = hum.MaxHealth
				end
				table.insert(d.enemies, model)
				run.alive += 1
				local token = run
				local done = false
				local function dead()
					if done or d.run ~= token then return end
					done = true
					token.alive -= 1
					if token.alive <= 0 then
						d.onCleared(idx)
					end
				end
				if hum then hum.Died:Connect(dead) end
			end
		end
	end
end

local function giveRewards(d, player)
	local data = PDS.Get(player)
	if not data then return end
	local tier = d.tier
	local gold, xp = math.floor(400 * tier * (player:GetAttribute("GP_Gold") or 1)), 600 * tier
	PDS.AddGold(player, gold)
	PDS.AddXP(player, xp)
	data.Dungeons = data.Dungeons or {}
	data.Dungeons[d.zone.Id] = (data.Dungeons[d.zone.Id] or 0) + 1
	local text = ("%s cleared! +%d gold, +%d XP"):format(d.theme.Name, gold, xp)
	if math.random() < 0.4 then
		data.FreeRolls += 1
		text ..= " and a free skin roll!"
	end
	PDS.Notify(player, text)
	PDS.Push(player)
	local guildXP = SS:FindFirstChild("GuildAddXP")
	if guildXP and guildXP:IsA("BindableEvent") then
		guildXP:Fire(player, 120 * tier)
	end
end

local function spawnChest(d)
	local O, th = d.origin, d.theme
	local cx = d.rewardX + REWARD[1] / 2
	local chest = Instance.new("Model")
	chest.Name = "Chest"
	local base = box(chest, "Base", Vector3.new(5, 3, 3), Vector3.new(cx, O.Y + 1.5, O.Z), Color3.fromRGB(120, 78, 40), Enum.Material.Wood)
	box(chest, "Lid", Vector3.new(5.2, 1.2, 3.2), Vector3.new(cx, O.Y + 3.6, O.Z), Color3.fromRGB(150, 100, 50), Enum.Material.Wood)
	box(chest, "Lock", Vector3.new(1, 1, 0.4), Vector3.new(cx, O.Y + 3, O.Z - 1.6), th.Accent, nil, true)
	local beam = box(chest, "Beam", Vector3.new(1, 30, 1), Vector3.new(cx, O.Y + 18, O.Z), th.Accent, nil, true)
	beam.CanCollide = false
	beam.Transparency = 0.6
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Open reward chest"
	pp.ObjectText = th.Name
	pp.HoldDuration = 0.7
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = base
	chest.Parent = d.model
	d.chest = chest
	local run = d.run
	pp.Triggered:Connect(function(player)
		if d.run ~= run or not run.members[player.UserId] or run.claimed[player.UserId] then
			return
		end
		run.claimed[player.UserId] = true
		giveRewards(d, player)
	end)
end

local function startRun(d, members, partyKey)
	local run = { alive = 0, claimed = {}, started = os.clock(), room = 0, members = {}, partyKey = partyKey }
	for _, member in ipairs(members or {}) do
		if member and member.Parent then run.members[member.UserId] = true end
	end
	d.run = run
	notifyInside(d, d.theme.Name .. ": the first door opens in 6 seconds. Get ready!")
	local function openRoom(idx)
		if d.run ~= run then return end
		run.room = idx
		setDoor(d.doors[idx], true)
		spawnRoomEnemies(d, idx)
		notifyInside(d, (idx == 4) and "Boss room! Defeat the guardian." or ("Room %d of 4"):format(idx))
	end
	d.onCleared = function(idx)
		if d.run ~= run then return end
		if idx < 4 then
			notifyInside(d, ("Room %d cleared! The next door opens."):format(idx))
			setDoor(d.doors[idx + 1] and d.doors[idx + 1] or d.doors[idx], true)
			run.room = idx + 1
			spawnRoomEnemies(d, idx + 1)
		else
			run.done = true
			run.doneAt = os.clock()
			setDoor(d.doors[5], true)
			spawnChest(d)
			notifyInside(d, "Dungeon cleared! Open the reward chest.")
		end
	end
	task.delay(6, function()
		if d.run == run then
			setDoor(d.doors[1], true)
			run.room = 1
			spawnRoomEnemies(d, 1)
			notifyInside(d, "Room 1 of 4")
		end
	end)
end

-- ===== ROOM FURNISHING: cover, pillars, hazard pools, a boss dais and a hidden gold cache =====
local function furnishRoom(d, idx, x0, len, wid)
	local O, th, model = d.origin, d.theme, d.model
	local rng = Random.new(idx * 31 + d.tier * 997)
	d.hazards = d.hazards or Instance.new("Folder")
	d.hazards.Name = "Hazards"
	d.hazards.Parent = model
	local cx = x0 + len / 2
	local function spot(margin)
		return Vector3.new(x0 + 16 + rng:NextNumber() * (len - 32), O.Y, O.Z + rng:NextNumber(-1, 1) * (wid / 2 - margin))
	end
	-- cover: low walls, crate stacks, broken pillars
	for _ = 1, 4 + idx do
		local p = spot(10)
		local kind = rng:NextInteger(1, 3)
		if kind == 1 then
			box(model, "CoverWall", Vector3.new(rng:NextNumber(8, 14), 5, 2), p + Vector3.new(0, 2.5, 0), th.Wall, th.Mat).Orientation = Vector3.new(0, rng:NextInteger(0, 1) * 90, 0)
		elseif kind == 2 then
			for k = 0, 2 do
				box(model, "Crate", Vector3.new(3, 3, 3), p + Vector3.new(k * 3 - 3, 1.5 + (k == 1 and 3 or 0), 0), Color3.fromRGB(130, 95, 60), Enum.Material.Wood)
			end
		else
			local h = rng:NextNumber(6, 12)
			box(model, "BrokenPillar", Vector3.new(3.4, h, 3.4), p + Vector3.new(0, h / 2, 0), th.Wall:Lerp(Color3.new(0, 0, 0), 0.2), th.Mat)
			local g = box(model, "PillarRune", Vector3.new(3.6, 0.6, 3.6), p + Vector3.new(0, h - 1, 0), th.Accent, nil, true)
			g.CanCollide = false
		end
	end
	-- hazard pools (the first room stays safe)
	if idx >= 2 then
		for _ = 1, idx do
			local p = spot(14)
			local pool = box(d.hazards, "Hazard", Vector3.new(rng:NextNumber(8, 12), 0.3, rng:NextNumber(8, 12)), p + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 80, 60):Lerp(th.Accent, 0.3), nil, true)
			pool.CanCollide = false
			pool.Transparency = 0.2
			local l = Instance.new("PointLight")
			l.Color = pool.Color
			l.Range = 14
			l.Parent = pool
		end
	end
	-- boss room: raised dais in the middle
	if idx == 4 then
		box(model, "Dais", Vector3.new(36, 1.6, 36), Vector3.new(cx, O.Y + 0.8, O.Z), th.Floor:Lerp(th.Accent, 0.15), th.Mat)
		box(model, "DaisGlow", Vector3.new(28, 0.2, 28), Vector3.new(cx, O.Y + 1.7, O.Z), th.Accent, nil, true).CanCollide = false
	end
	-- hidden gold cache in a far corner of the third room
	if idx == 3 then
		local cp = Vector3.new(x0 + len - 8, O.Y, O.Z + wid / 2 - 6)
		local c = box(model, "Cache", Vector3.new(3.4, 2.4, 2.4), cp + Vector3.new(0, 1.2, 0), Color3.fromRGB(170, 120, 40), Enum.Material.Metal)
		local g = box(model, "CacheGlow", Vector3.new(3.6, 0.3, 2.6), cp + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 215, 80), nil, true)
		g.CanCollide = false
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Open gold cache"
		pp.ObjectText = "Hidden cache"
		pp.HoldDuration = 0.6
		pp.MaxActivationDistance = 10
		pp.RequiresLineOfSight = false
		pp.Parent = c
		pp.Triggered:Connect(function(player)
			local run = d.run
			if not run or not run.members[player.UserId] or run.cache and run.cache[player.UserId] then return end
			run.cache = run.cache or {}
			run.cache[player.UserId] = true
			local gold = math.floor(200 * d.tier * (player:GetAttribute("GP_Gold") or 1))
			PDS.AddGold(player, gold)
			PDS.Notify(player, ("Hidden cache: +%d gold"):format(gold))
		end)
	end
end

-- ===== BUILD =====
local hazardTick = {}
local function enemiesFor(zoneId)
	local normal, boss = {}, nil
	for name, def in pairs(Config.Enemies) do
		if def.Zone == zoneId then
			if def.Boss then boss = name else table.insert(normal, { name, def.Health }) end
		end
	end
	table.sort(normal, function(a, b) return a[2] < b[2] end)
	return normal, boss
end

local function buildDungeon(zone, index)
	local th = THEMES[zone.Id]
	if not th then return end
	th.padZ = -ENTRY[2] / 2 + 6
	local d = {
		zone = zone, theme = th, tier = index, enemies = {}, doors = {}, rx = {},
		origin = Vector3.new(20000, 800, (index - 1) * 400),
	}
	d.model = Instance.new("Model")
	d.model.Name = "Dungeon_" .. zone.Id
	local O = d.origin
	local x = O.X

	buildRoom(d, x, ENTRY[1], ENTRY[2], false, true, "Entry")
	d.entryX = x
	x += ENTRY[1]
	d.doors[1] = buildCorridor(d, x, "Corr1")
	x += CORR
	for i = 1, 4 do
		d.rx[i] = x
		local last = i == 4
		buildRoom(d, x, ROOMS[i][1], ROOMS[i][2], true, true, "Room" .. i)
		furnishRoom(d, i, x, ROOMS[i][1], ROOMS[i][2])
		x += ROOMS[i][1]
		d.doors[i + 1] = buildCorridor(d, x, "Corr" .. (i + 1))
		x += CORR
	end
	d.rewardX = x
	buildRoom(d, x, REWARD[1], REWARD[2], true, false, "Reward")
	d.endX = x + REWARD[1]

	-- spawn point + exit pads
	local spawn = box(d.model, "Arrival", Vector3.new(8, 0.4, 8), Vector3.new(O.X + 10, O.Y + 0.2, O.Z), th.Accent, nil, true)
	spawn.CanCollide = false
	d.arrival = Vector3.new(O.X + 10, O.Y + 4, O.Z)
	exitPad(d, O.X + 10, th.Name)
	exitPad(d, d.rewardX + 10, th.Name)

	local title = box(d.model, "Title", Vector3.new(1, 1, 1), Vector3.new(O.X + 20, O.Y + 14, O.Z), th.Accent, nil, true)
	title.Transparency = 1
	title.CanCollide = false
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(300, 60)
	bb.AlwaysOnTop = true
	bb.Parent = title
	local lb = Instance.new("TextLabel")
	lb.Size = UDim2.fromScale(1, 1)
	lb.BackgroundTransparency = 1
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 28
	lb.TextColor3 = th.Accent
	lb.TextStrokeTransparency = 0.3
	lb.Text = th.Name
	lb.Parent = bb

	d.model.Parent = folder

	-- enemy groups
	local normal, boss = enemiesFor(zone.Id)
	local weak = normal[1] and normal[1][1]
	local strong = normal[#normal] and normal[#normal][1] or weak
	local mid = normal[math.ceil(#normal / 2)] and normal[math.ceil(#normal / 2)][1] or weak
	d.specs = {
		{ { weak, 4 } },
		{ { weak, 3 }, { mid, 3 } },
		{ { mid, 3 }, { strong, 3 } },
		{ { boss or strong, 1, 2.5 }, { strong, 2 } },
	}

	function d.inside(pos)
		return pos.X > O.X - 6 and pos.X < d.endX + 6 and math.abs(pos.Z - O.Z) < 60 and math.abs(pos.Y - O.Y) < 30
	end

	-- gate in the zone
	local ray = WS:Raycast(zone.Hub + Vector3.new(22, 80, 0), Vector3.new(0, -200, 0))
	local gp = ray and ray.Position or (zone.Hub + Vector3.new(22, 0, 0))
	local gate = Instance.new("Model")
	gate.Name = "DungeonGate_" .. zone.Id
	local portal = box(gate, "Portal", Vector3.new(10, 14, 1), gp + Vector3.new(0, 7, 0), th.Accent, nil, true)
	portal.Transparency = 0.45
	portal.CanCollide = false
	for _, s in ipairs({ -1, 1 }) do
		box(gate, "Pillar", Vector3.new(2.5, 17, 2.5), gp + Vector3.new(s * 6.5, 8.5, 0), th.Wall, th.Mat)
	end
	box(gate, "Lintel", Vector3.new(16, 2.5, 2.5), gp + Vector3.new(0, 16, 0), th.Wall, th.Mat)
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(th.Accent)
	pe.Rate = 25
	pe.Lifetime = NumberRange.new(1.5, 2.5)
	pe.Speed = NumberRange.new(2, 5)
	pe.SpreadAngle = Vector2.new(60, 60)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new(0.6, 0)
	pe.Parent = portal
	local lbb = Instance.new("BillboardGui")
	lbb.Size = UDim2.fromOffset(240, 46)
	lbb.StudsOffset = Vector3.new(0, 11, 0)
	lbb.MaxDistance = 140
	lbb.Parent = portal
	local ll = Instance.new("TextLabel")
	ll.Size = UDim2.fromScale(1, 1)
	ll.BackgroundTransparency = 1
	ll.Font = Enum.Font.GothamBold
	ll.TextSize = 20
	ll.TextColor3 = th.Accent
	ll.TextStrokeTransparency = 0.3
	ll.Text = ("%s\nDungeon  Lv %d+"):format(th.Name, th.Level)
	ll.Parent = lbb
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = ("Enter dungeon (Lv %d+)"):format(th.Level)
	pp.ObjectText = th.Name
	pp.HoldDuration = 0.5
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = portal
	gate.Parent = WS:FindFirstChild("DungeonGates") or (function() local f = Instance.new("Folder") f.Name = "DungeonGates" f.Parent = WS return f end)()

	function d.enter(player)
		local data = PDS.Get(player)
		local char = player.Character
		if not data or not char then return end
		local partyId = player:GetAttribute("PartyId")
		if partyId and player:GetAttribute("PartyLeaderUserId") ~= player.UserId then
			PDS.Notify(player, "Your party leader must start the dungeon.")
			return
		end
		local members = getPartyMembers(player)
		local leaderRoot = char:FindFirstChild("HumanoidRootPart")
		for _, member in ipairs(members) do
			local md = PDS.Get(member)
			local mc = member.Character
			local mr = mc and mc:FindFirstChild("HumanoidRootPart")
			local mh = mc and mc:FindFirstChildOfClass("Humanoid")
			if not md or not mc or not mr or not mh or mh.Health <= 0 then
				PDS.Notify(player, member.DisplayName .. " is not ready to enter.")
				return
			end
			if md.Level < th.Level then
				PDS.Notify(player, ("%s needs level %d (%s is Lv %d)."):format(th.Name, th.Level, member.DisplayName, md.Level))
				return
			end
			if member ~= player and leaderRoot and (mr.Position - leaderRoot.Position).Magnitude > 70 then
				PDS.Notify(player, member.DisplayName .. " is too far from the dungeon gate.")
				return
			end
		end
		if d.run and d.run.done and os.clock() - d.run.doneAt > 60 then resetDungeon(d) end
		if d.run and d.run.done then
			PDS.Notify(player, "This dungeon was just cleared. Try again in a moment.")
			return
		end
		local partyKey = partyId or ("solo:" .. player.UserId)
		if d.run and d.run.partyKey ~= partyKey then
			PDS.Notify(player, "Another team is already running this dungeon.")
			return
		end
		if not d.run then
			for i, member in ipairs(members) do
				local mc = member.Character
				pcall(function() member:RequestStreamAroundAsync(d.arrival) end)
				if mc then mc:PivotTo(CFrame.new(d.arrival + Vector3.new(0, 0, (i - 1) * 4))) end
				member:SetAttribute("DungeonZone", d.zone.Id)
				member:SetAttribute("DungeonRunKey", partyKey)
				member:SetAttribute("DungeonTeamSize", #members)
				PDS.Notify(member, ("%s party run started."):format(th.Name))
			end
			startRun(d, members, partyKey)
		else
			pcall(function() player:RequestStreamAroundAsync(d.arrival) end)
			char:PivotTo(CFrame.new(d.arrival))
			player:SetAttribute("DungeonZone", d.zone.Id)
			player:SetAttribute("DungeonRunKey", partyKey)
			local teamSize = 0 for _ in pairs(d.run.members) do teamSize += 1 end
			player:SetAttribute("DungeonTeamSize", teamSize)
			PDS.Notify(player, ("Rejoined your team run (room %d of 4)."):format(math.max(d.run.room, 1)))
		end
	end
	pp.Triggered:Connect(d.enter)

	resetDungeon(d)
	table.insert(dungeons, d)
end

for i, zone in ipairs(Config.Zones) do
	buildDungeon(zone, i)
end

local enterEvent = Instance.new("BindableEvent")
enterEvent.Name = "DungeonEnter"
enterEvent.Parent = SS
enterEvent.Event:Connect(function(player, zoneId)
	for _, d in ipairs(dungeons) do
		if d.zone.Id == zoneId then d.enter(player) end
	end
end)

-- hazard pools burn anyone standing in them
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, d in ipairs(dungeons) do
			if d.run and d.hazards then
				local params = OverlapParams.new()
				params.FilterType = Enum.RaycastFilterType.Include
				params.FilterDescendantsInstances = { d.hazards }
				for _, plr in ipairs(Players:GetPlayers()) do
					local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
					local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
					if hrp and hum and hum.Health > 0 and d.inside(hrp.Position) and hrp.Position.Y < d.origin.Y + 4 then
						if #WS:GetPartBoundsInRadius(hrp.Position - Vector3.new(0, 2.6, 0), 2, params) > 0 then
							hum:TakeDamage(math.max(10, hum.MaxHealth * 0.08))
						end
					end
				end
			end
		end
	end
end)

-- reset runs nobody is in, and finished runs after a while
task.spawn(function()
	while true do
		task.wait(2)
		for _, d in ipairs(dungeons) do
			if d.run then
				local count = 0
				for _, plr in ipairs(Players:GetPlayers()) do
					local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
					local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
					if hrp and hum and hum.Health > 0 and d.inside(hrp.Position) then
						count += 1
					end
				end
				if count > 0 then
					d.run.emptySince = nil
				else
					d.run.emptySince = d.run.emptySince or os.clock()
					if os.clock() - d.run.emptySince > 8 and os.clock() - d.run.started > 8 then
						resetDungeon(d)
					end
				end
				if d.run and os.clock() - d.run.started > 1500 then
					resetDungeon(d)
				end
			end
		end
	end
end)
