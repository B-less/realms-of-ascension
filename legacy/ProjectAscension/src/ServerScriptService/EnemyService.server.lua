--[[
	EnemyService (Script) -> ServerScriptService
	Spawns goblins in the forest (Workspace.Forest), runs their AI, and pays out XP / gold / quest progress.
	Enemy types and numbers are in GameConfig.Enemies.

	Enemies are built from simple parts, so there is nothing to import. If you want nicer models later,
	replace buildEnemy() and keep the Humanoid + HumanoidRootPart.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))

local enemiesFolder = Workspace:FindFirstChild("Enemies")
if not enemiesFolder then
	enemiesFolder = Instance.new("Folder")
	enemiesFolder.Name = "Enemies"
	enemiesFolder.Parent = Workspace
end

local active = {} -- active[model] = state table

-- ===== WHERE TO SPAWN =====
local spawnLocation = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
local safeCenter = spawnLocation and spawnLocation.Position or Vector3.zero

local forest = Workspace:WaitForChild("Forest", 10)
local areaCenter, areaRadius = safeCenter + Vector3.new(80, 0, 0), 60
if forest then
	local sum, count = Vector3.zero, 0
	for _, child in ipairs(forest:GetChildren()) do
		if child:IsA("Model") then
			sum += child:GetPivot().Position
			count += 1
		end
	end
	if count > 0 then
		areaCenter = sum / count
		areaRadius = 20
		for _, child in ipairs(forest:GetChildren()) do
			if child:IsA("Model") then
				local flat = child:GetPivot().Position - areaCenter
				areaRadius = math.max(areaRadius, Vector3.new(flat.X, 0, flat.Z).Magnitude)
			end
		end
		areaRadius = math.min(areaRadius, 120)
	end
end

local function groundAt(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { enemiesFolder }
	if forest then
		table.insert(ignore, forest)
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(Vector3.new(x, areaCenter.Y + 300, z), Vector3.new(0, -600, 0), params)
	return hit and hit.Position or nil
end

local function pickSpawnPoint()
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { enemiesFolder }

	for _ = 1, 25 do
		local angle = math.random() * math.pi * 2
		local dist = math.sqrt(math.random()) * areaRadius
		local x = areaCenter.X + math.cos(angle) * dist
		local z = areaCenter.Z + math.sin(angle) * dist
		local ground = groundAt(x, z)
		if ground then
			local flat = Vector3.new(ground.X - safeCenter.X, 0, ground.Z - safeCenter.Z)
			local blocked = #Workspace:GetPartBoundsInRadius(ground + Vector3.new(0, 3, 0), 2.5, overlap) > 0
			if flat.Magnitude > Config.SafeRadius and not blocked then
				return ground
			end
		end
	end
	return nil
end

-- ===== BUILDING AN ENEMY =====
local function makePart(name, size, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function addHealthBar(model, head, displayName, humanoid)
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Adornee = head
	gui.Size = UDim2.fromOffset(110, 30)
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 80

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 16)
	label.BackgroundTransparency = 1
	label.Text = displayName
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.Parent = gui

	local back = Instance.new("Frame")
	back.Position = UDim2.new(0, 5, 0, 18)
	back.Size = UDim2.new(1, -10, 0, 6)
	back.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	back.BorderSizePixel = 0
	back.Parent = gui

	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromScale(1, 1)
	bar.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
	bar.BorderSizePixel = 0
	bar.Parent = back

	humanoid.HealthChanged:Connect(function(health)
		bar.Size = UDim2.fromScale(math.clamp(health / humanoid.MaxHealth, 0, 1), 1)
	end)

	gui.Parent = head
end

local spawnEnemy -- forward declaration

local function reward(model, enemyType, def)
	local userId = model:GetAttribute("LastAttacker")
	local player = userId and Players:GetPlayerByUserId(userId)
	if not player or not PDS.Get(player) then
		return
	end
	PDS.AddXP(player, def.XP)
	PDS.AddGold(player, def.Gold)
	PDS.ReportEvent(player, "kill", enemyType)
	PDS.Notify(player, ("%s defeated: +%d XP, +%d gold"):format(Config.EnemyDisplayNames[enemyType] or enemyType, def.XP, def.Gold))
end

local function buildEnemy(enemyType, def, groundPos)
	local s = def.Scale
	local model = Instance.new("Model")
	model.Name = enemyType

	local root = makePart("HumanoidRootPart", Vector3.new(2, 2, 1) * s, def.Color)
	root.CFrame = CFrame.new(groundPos + Vector3.new(0, 2 * s + 0.2, 0))
	root.Parent = model

	local head = makePart("Head", Vector3.new(1.4, 1.4, 1.4) * s, def.Color:Lerp(Color3.new(1, 1, 0.6), 0.2), Enum.PartType.Ball)
	head.CFrame = root.CFrame * CFrame.new(0, 1.7 * s, 0)
	head.Parent = model

	local legs = makePart("Legs", Vector3.new(1.8, 1, 0.9) * s, def.Color:Lerp(Color3.new(0, 0, 0), 0.4))
	legs.CFrame = root.CFrame * CFrame.new(0, -1.5 * s, 0)
	legs.Parent = model

	for _, p in ipairs({ head, legs }) do
		p.CanCollide = false
		p.Massless = true
		weld(root, p)
	end

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = def.Health
	humanoid.Health = def.Health
	humanoid.WalkSpeed = def.Speed
	humanoid.HipHeight = 1 * s
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	model.PrimaryPart = root
	addHealthBar(model, head, Config.EnemyDisplayNames[enemyType] or enemyType, humanoid)
	return model, root, humanoid
end

function spawnEnemy(enemyType, groundPos)
	local def = Config.Enemies[enemyType]
	groundPos = groundPos or pickSpawnPoint()
	if not groundPos then
		task.delay(5, function()
			spawnEnemy(enemyType)
		end)
		return
	end

	local model, root, humanoid = buildEnemy(enemyType, def, groundPos)
	model.Parent = enemiesFolder
	root:SetNetworkOwner(nil) -- the server drives the AI

	active[model] = {
		def = def,
		humanoid = humanoid,
		root = root,
		home = groundPos,
		lastAttack = 0,
		nextWander = 0,
	}

	humanoid.Died:Connect(function()
		active[model] = nil
		reward(model, enemyType, def)
		root.Anchored = true
		Debris:AddItem(model, 2)
		task.delay(def.Respawn, function()
			spawnEnemy(enemyType, groundPos)
		end)
	end)
end

-- ===== AI LOOP =====
local function nearestTarget(state)
	local best, bestDist = nil, state.def.AggroRange
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			local safeDist = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(safeCenter.X, 0, safeCenter.Z)).Magnitude
			if safeDist > Config.SafeRadius then
				local dist = (hrp.Position - state.root.Position).Magnitude
				if dist < bestDist then
					best, bestDist = { hrp = hrp, humanoid = hum }, dist
				end
			end
		end
	end
	return best, bestDist
end

task.spawn(function()
	while true do
		task.wait(0.25)
		local now = os.clock()
		for model, state in pairs(active) do
			if not model.Parent or state.humanoid.Health <= 0 then
				active[model] = nil
			else
				local root, humanoid, def = state.root, state.humanoid, state.def
				local fromHome = (root.Position - state.home).Magnitude
				local target, dist = nearestTarget(state)

				if target and fromHome <= Config.LeashRadius then
					if dist <= def.AttackRange then
						humanoid:MoveTo(root.Position)
						if now - state.lastAttack >= def.AttackCooldown then
							state.lastAttack = now
							target.humanoid:TakeDamage(def.Damage)
						end
					else
						humanoid:MoveTo(target.hrp.Position)
					end
				elseif fromHome > 6 then
					humanoid:MoveTo(state.home) -- walk home, regain health
					if not target then
						humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.05)
					end
				elseif now >= state.nextWander then
					state.nextWander = now + math.random(4, 8)
					local offset = Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
					humanoid:MoveTo(state.home + offset)
				end
			end
		end
	end
end)

-- ===== START =====
for enemyType, def in pairs(Config.Enemies) do
	for _ = 1, def.Count do
		task.spawn(spawnEnemy, enemyType)
		task.wait(0.1)
	end
end
