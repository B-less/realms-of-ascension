local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local PathfindingService = game:GetService("PathfindingService")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local BossKit = require(script.Parent:WaitForChild("BossKit"))
local EnemyVisualForge=require(game.ServerStorage:WaitForChild("AscensionEnemyVisualForgeV1"))
local Defense = require(script.Parent:WaitForChild("DefenseService"))

local enemiesFolder = Workspace:FindFirstChild("Enemies")
if not enemiesFolder then
	enemiesFolder = Instance.new("Folder")
	enemiesFolder.Name = "Enemies"
	enemiesFolder.Parent = Workspace
end

local active = {}
local AI_TICK = 0.25
local ATTACK_WINDUP = 0.22
local STUCK_CHECK = 1.25
local ELITE_CHANCE = 0.09
local ELITES = {
	Swift = { Health = 1.35, Speed = 1.35, Damage = 1.12, Reward = 1.7, Color = Color3.fromRGB(80, 210, 255) },
	Armored = { Health = 1.9, Speed = 0.9, Damage = 1.08, Reward = 2.0, Color = Color3.fromRGB(255, 205, 85) },
	Frenzied = { Health = 1.5, Speed = 1.18, Damage = 1.32, Reward = 2.25, Color = Color3.fromRGB(255, 75, 70) },
}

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

-- The original ground village has been fully replaced by a floating village.
-- Keep naturally earned first-realm combat on its own playable jungle island.
local newVillage = Workspace:FindFirstChild("AscensionRedesign")
newVillage = newVillage and newVillage:FindFirstChild("AscensionVillage")
if newVillage and newVillage:FindFirstChild("ReferenceArchipelagoV1") and
  newVillage:GetAttribute("OldVillageRemoved") == true then
	areaCenter = Vector3.new(-220, 123.5, -215)
	areaRadius = 43
end

local areas = {
	Default = { center = areaCenter, radius = areaRadius, safeCenter = safeCenter, safeRadius = Config.SafeRadius, y = areaCenter.Y },
}
for _, z in ipairs(Config.Zones) do
	areas[z.Id] = { center = z.SpawnCenter, radius = z.SpawnRadius, safeCenter = z.Hub, safeRadius = Config.ZoneSafeRadius, y = z.Center.Y, bossPos = z.BossSpot, zone = z }
end
local zoneActive = {} -- zones only hold enemies while someone is nearby

local function groundAt(x, z, area)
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
	params.RespectCanCollide = true -- never spawn on decorative foliage or floating waterfall VFX
	local hit = Workspace:Raycast(Vector3.new(x, area.y + 300, z), Vector3.new(0, -600, 0), params)
	return hit and hit.Position or nil
end

local function pickSpawnPoint(area, band)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { enemiesFolder }

	for _ = 1, 30 do
		local x, z
		if band and area.zone then
			-- a ring around the hub, so tougher enemies live further from the safe zone
			local angle = math.random() * math.pi
			local dist = band[1] + math.random() * (band[2] - band[1])
			x = area.safeCenter.X + math.cos(angle) * dist
			z = area.safeCenter.Z + math.sin(angle) * dist
			local half = area.zone.Size / 2 - 30
			if math.abs(x - area.zone.Center.X) > half or math.abs(z - area.zone.Center.Z) > half then
				continue
			end
		else
			local angle = math.random() * math.pi * 2
			local dist = math.sqrt(math.random()) * area.radius
			x = area.center.X + math.cos(angle) * dist
			z = area.center.Z + math.sin(angle) * dist
		end
		local ground = groundAt(x, z, area)
		if ground then
			local flat = Vector3.new(ground.X - area.safeCenter.X, 0, ground.Z - area.safeCenter.Z)
			local blocked = #Workspace:GetPartBoundsInRadius(ground + Vector3.new(0, 3, 0), 2.5, overlap) > 0
			if flat.Magnitude > area.safeRadius and not blocked then
				return ground
			end
		end
	end
	return nil
end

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

-- Rigid joint: holds `b` exactly where it is relative to `a` (same result as a weld), but as a Motor6D so
-- clients can lean, stagger and collapse the whole body visually. Name "Neck" lets the head track targets.
local function weld(a, b, jointName)
	local j = Instance.new("Motor6D")
	j.Name = jointName or "Rigid"
	j.Part0 = a
	j.Part1 = b
	j.C0 = a.CFrame:Inverse() * b.CFrame
	j.C1 = CFrame.new()
	j.Parent = a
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

-- Name plate in the game's style: crown for bosses, level, red bar with the HP numbers
local function levelFor(def)
	return def.Level or math.max(1, math.floor(def.Health ^ 0.62 / 3 + (def.Boss and 8 or 0)))
end

local function addHealthBar(model, head, displayName, humanoid)
	local boss = model:GetAttribute("Boss")
	local lvl = model:GetAttribute("Level") or 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthBar"
	gui.Adornee = head
	gui.Size = UDim2.fromOffset(boss and 190 or 150, boss and 52 or 44)
	gui.StudsOffset = Vector3.new(0, boss and 3.4 or 2.6, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = boss and 140 or 90

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, boss and 24 or 20)
	title.BackgroundTransparency = 1
	title.Text = (boss and "\u{2605} " or "") .. displayName .. "  Lv. " .. lvl
	title.TextColor3 = boss and Color3.fromRGB(255, 120, 110) or Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.2
	title.Font = Enum.Font.GothamBlack
	title.TextSize = boss and 19 or 15
	title.Parent = gui

	local back = Instance.new("Frame")
	back.Position = UDim2.new(0, 4, 0, boss and 27 or 22)
	back.Size = UDim2.new(1, -8, 0, boss and 20 or 17)
	back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	back.BorderSizePixel = 0
	back.Parent = gui
	local bc = Instance.new("UICorner") bc.CornerRadius = UDim.new(0, 6) bc.Parent = back
	local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(255, 255, 255) st.Transparency = 0.6 st.Thickness = 1.5 st.Parent = back

	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(2, 2)
	bar.Size = UDim2.new(1, -4, 1, -4)
	bar.BackgroundColor3 = Color3.fromRGB(225, 40, 40)
	bar.BorderSizePixel = 0
	bar.Parent = back
	local fc = Instance.new("UICorner") fc.CornerRadius = UDim.new(0, 5) fc.Parent = bar
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromRGB(255, 120, 110), Color3.fromRGB(190, 20, 20))
	gradient.Rotation = 90
	gradient.Parent = bar

	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextSize = boss and 14 or 12
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.3
	text.ZIndex = 3
	text.Parent = back

	local function refresh(health)
		bar.Size = UDim2.new(math.clamp(health / humanoid.MaxHealth, 0, 1), -4, 1, -4)
		text.Text = ("HP: %d / %d"):format(math.ceil(math.max(health, 0)), math.ceil(humanoid.MaxHealth))
	end
	refresh(humanoid.Health)
	humanoid.HealthChanged:Connect(refresh)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function() refresh(humanoid.Health) end)
	gui.Parent = head
end

local spawnEnemy

local function reward(model, enemyType, def)
	local userId = model:GetAttribute("LastAttacker")
	local player = userId and Players:GetPlayerByUserId(userId)
	if not player or not PDS.Get(player) then
		return
	end
	local pd = PDS.Get(player)
	pd.Kills = (pd.Kills or 0) + 1
	local rewardMult = model:GetAttribute("EliteRewardMult") or 1
	local xpReward = math.max(1, math.floor(def.XP * rewardMult))
	local goldReward = math.max(1, math.floor(def.Gold * rewardMult * pd.Mods.Gold * (player:GetAttribute("GP_Gold") or 1)))
	PDS.AddXP(player, xpReward)
	PDS.AddGold(player, goldReward)
	PDS.ReportEvent(player, "kill", enemyType)
	for _, drop in ipairs(def.Drops or {}) do
		if math.random() < drop.Chance then
			PDS.GrantDrop(player, drop.Kind, drop.Id)
		end
	end
	local eliteName = model:GetAttribute("EliteType")
	local display = Config.EnemyDisplayNames[enemyType] or enemyType
	if eliteName then display = eliteName .. " " .. display end
	PDS.Notify(player, ("%s defeated: +%d XP, +%d gold"):format(display, xpReward, goldReward))
	local guildXP = game:GetService("ServerStorage"):FindFirstChild("GuildAddXP")
	if guildXP and guildXP:IsA("BindableEvent") then
		guildXP:Fire(player, math.max(1, math.floor(def.XP * 0.1)))
	end
end

-- Custom textured enemy models (e.g. the Frost Wolf mesh) are stored in ReplicatedStorage.EnemyModels
local function buildCustomEnemy(enemyType, def, groundPos, template)
	local s = def.Scale or 1
	local model = template:Clone()
	model.Name = enemyType

	-- Place the mesh so it sits on the ground centered on the spawn point
	local _, meshSize = model:GetBoundingBox()
	model:PivotTo(CFrame.new(groundPos + Vector3.new(0, meshSize.Y / 2, 0)))

	local root = makePart("HumanoidRootPart", Vector3.new(2, 2, 1) * s, def.Color)
	root.Transparency = 1
	root.CFrame = CFrame.new(groundPos + Vector3.new(0, 2 * s + 0.2, 0))
	root.Parent = model

	-- Map every mesh segment onto the rig. The body welds to the root, legs get the
	-- Motor6D joint names the client walk cycle drives (RShoulder/LShoulder/RHip/LHip),
	-- and remaining parts like the head and tail get sway joints so they bob and wag.
	local wrappers, meshes = {}, {}
	for _, seg in ipairs(model:GetChildren()) do
		if seg:IsA("Model") then
			for _, d in ipairs(seg:GetDescendants()) do
				if d:IsA("BasePart") then
					table.insert(meshes, { name = string.lower(seg.Name), part = d })
					table.insert(wrappers, seg)
					break
				end
			end
		elseif seg:IsA("BasePart") and seg ~= root then
			table.insert(meshes, { name = string.lower(seg.Name), part = seg })
		end
	end
	for _, m in ipairs(meshes) do
		m.part.Parent = model
		m.part.Anchored = false
		m.part.CanCollide = false
		m.part.Massless = true
	end
	for _, w in ipairs(wrappers) do
		w.Parent = nil
	end

	-- The body is the biggest mesh (preferring one named "body"); it rides rigidly on the root
	local bodyMesh, best = nil, -1
	for _, m in ipairs(meshes) do
		local score = m.part.Size.Magnitude + (m.name:find("body") and 100 or 0)
		if score > best then
			bodyMesh, best = m.part, score
		end
	end
	if bodyMesh then
		weld(root, bodyMesh)
	end

	local function sideOf(mesh)
		if bodyMesh then
			return bodyMesh.CFrame:PointToObjectSpace(mesh.Position).X >= 0 and "R" or "L"
		end
		return "R"
	end

	-- Joint a segment at the point where it meets the body: hip for legs, neck for the head, base for the tail
	local function jointSegment(mesh, jointName, sway)
		local pivot = mesh.Position
		if bodyMesh then
			local o = mesh.CFrame:Inverse() * bodyMesh.Position
			local half = mesh.Size / 2
			pivot = mesh.CFrame * Vector3.new(
				math.clamp(o.X, -half.X, half.X),
				math.clamp(o.Y, -half.Y, half.Y),
				math.clamp(o.Z, -half.Z, half.Z)
			)
		end
		local j = Instance.new("Motor6D")
		j.Name = jointName
		j.Part0 = root
		j.Part1 = mesh
		j.C0 = root.CFrame:Inverse() * CFrame.new(pivot)
		j.C1 = mesh.CFrame:Inverse() * CFrame.new(pivot)
		j.Parent = root
		if sway then
			for k, v in pairs(sway) do
				j:SetAttribute(k, v)
			end
		end
		return j
	end

	local hasArms = false
	for _, m in ipairs(meshes) do
		if m.name:find("arm") then
			hasArms = true
			break
		end
	end

	local head
	for _, m in ipairs(meshes) do
		if m.part == bodyMesh then
			continue
		end
		local n = m.name
		if n:find("head") then
			head = m.part
			jointSegment(m.part, "Neck", { SwayF = 1.6, SwayX = 0.12 })
		elseif n:find("tail") then
			jointSegment(m.part, "Tail", { SwayF = 3.2, SwayY = 0.55, SwayZ = 0.12 })
		elseif n:find("arm") or n:find("shoulder") then
			jointSegment(m.part, sideOf(m.part) .. "Shoulder")
		elseif n:find("leg") or n:find("paw") or n:find("foot") then
			if n:find("front") or n:find("fore") then
				jointSegment(m.part, sideOf(m.part) .. "Shoulder")
			elseif n:find("rear") or n:find("back") or n:find("hind") or hasArms then
				jointSegment(m.part, sideOf(m.part) .. "Hip")
			else
				weld(root, m.part)
			end
		else
			weld(root, m.part)
		end
	end
	head = head or bodyMesh or root

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = def.Health
	humanoid.Health = def.Health
	humanoid.WalkSpeed = def.Speed
	humanoid.HipHeight = 1 * s
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	model.PrimaryPart = root
	if def.Glow then
		local light = Instance.new("PointLight")
		light.Color = def.Glow
		light.Range = 12 + 4 * s
		light.Brightness = 2
		light.Parent = root
	end
	if def.Boss then
		model:SetAttribute("Boss", true)
	end
	model:SetAttribute("Level", levelFor(def))
	BossKit.decorate(enemyType, model, root, head, def)
	addHealthBar(model, head, Config.EnemyDisplayNames[enemyType] or enemyType, humanoid)
	return model, root, humanoid
end

local function buildEnemy(enemyType, def, groundPos)
	local customFolder = game:GetService("ReplicatedStorage"):FindFirstChild("EnemyModels")
	local template = customFolder and customFolder:FindFirstChild(enemyType)
	if template then
		return buildCustomEnemy(enemyType, def, groundPos, template)
	end
	local s = def.Scale
	local model = Instance.new("Model")
	model.Name = enemyType

	local root = makePart("HumanoidRootPart", Vector3.new(2, 2, 1) * s, def.Color)
	root.CFrame = CFrame.new(groundPos + Vector3.new(0, 2 * s + 0.2, 0))
	root.Parent = model

	local head = makePart("Head", Vector3.new(1.4, 1.4, 1.4) * s, def.Color:Lerp(Color3.new(1, 1, 0.6), 0.2), Enum.PartType.Ball)
	head.CFrame = root.CFrame * CFrame.new(0, 1.7 * s, 0)
	head.Parent = model

	head.CanCollide = false
	head.Massless = true
	weld(root, head, "Neck")

	-- Limbs are joined with Motor6Ds so clients can animate them (walk, attack, flinch)
	local function limb(name, jointName, size, jointOffset, color)
		local part = makePart(name, size, color)
		part.CanCollide = false
		part.Massless = true
		local c0 = CFrame.new(jointOffset)
		local c1 = CFrame.new(0, size.Y / 2, 0)
		part.CFrame = root.CFrame * c0 * c1:Inverse()
		part.Parent = model
		local m = Instance.new("Motor6D")
		m.Name = jointName
		m.Part0 = root
		m.Part1 = part
		m.C0 = c0
		m.C1 = c1
		m.Parent = root
		return part
	end
	local legColor = def.Color:Lerp(Color3.new(0, 0, 0), 0.4)
	limb("RightArm", "RShoulder", Vector3.new(0.6, 2, 0.6) * s, Vector3.new(1.3 * s, 0.8 * s, 0), def.Color)
	limb("LeftArm", "LShoulder", Vector3.new(0.6, 2, 0.6) * s, Vector3.new(-1.3 * s, 0.8 * s, 0), def.Color)
	limb("RightLeg", "RHip", Vector3.new(0.8, 1, 0.8) * s, Vector3.new(0.5 * s, -1 * s, 0), legColor)
	limb("LeftLeg", "LHip", Vector3.new(0.8, 1, 0.8) * s, Vector3.new(-0.5 * s, -1 * s, 0), legColor)

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = def.Health
	humanoid.Health = def.Health
	humanoid.WalkSpeed = def.Speed
	humanoid.HipHeight = 1 * s
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	model.PrimaryPart = root
	if def.Glow then
		local light = Instance.new("PointLight")
		light.Color = def.Glow
		light.Range = 12 + 4 * s
		light.Brightness = 2
		light.Parent = root
		if not (def.Boss and BossKit.hasLook(enemyType)) then
			head.Material = Enum.Material.Neon
			head.Color = def.Glow
		end
	end
	if def.Boss then
		model:SetAttribute("Boss", true)
	end
	model:SetAttribute("Level", levelFor(def))
	BossKit.decorate(enemyType, model, root, head, def)
	addHealthBar(model, head, Config.EnemyDisplayNames[enemyType] or enemyType, humanoid)
	return model, root, humanoid
end

local function applyElite(model, humanoid, def, forcedType)
	if def.Boss then return nil end
	local eliteType = forcedType
	local eliteChance = Workspace:GetAttribute("EliteChanceOverride") or ELITE_CHANCE
	if not eliteType and math.random() >= eliteChance then return nil end
	if not eliteType then
		local keys = { "Swift", "Armored", "Frenzied" }
		eliteType = keys[math.random(1, #keys)]
	end
	local elite = ELITES[eliteType]
	if not elite then return nil end
	model:SetAttribute("EliteType", eliteType)
	model:SetAttribute("EliteRewardMult", elite.Reward)
	model:SetAttribute("EliteSpeedMult", elite.Speed)
	model:SetAttribute("EliteDamageMult", elite.Damage)
	humanoid.MaxHealth = math.floor(humanoid.MaxHealth * elite.Health)
	humanoid.Health = humanoid.MaxHealth
	humanoid.WalkSpeed *= elite.Speed
	local hi = Instance.new("Highlight")
	hi.Name = "EliteHighlight"; hi.FillTransparency = 1; hi.OutlineTransparency = 0.15; hi.OutlineColor = elite.Color; hi.DepthMode = Enum.HighlightDepthMode.Occluded; hi.Parent = model
	local bar = model:FindFirstChild("HealthBar", true)
	if bar and bar:IsA("BillboardGui") then
		local title = bar:FindFirstChildOfClass("TextLabel")
		if title then title.Text = "✦ " .. eliteType:upper() .. " " .. title.Text; title.TextColor3 = elite.Color end
	end
	return eliteType
end

function spawnEnemy(enemyType, groundPos, force)
	local def = Config.Enemies[enemyType]
	local area = areas[def.Zone or "Default"]
	if def.Zone and not zoneActive[def.Zone] and not force then
		return
	end
	groundPos = groundPos or (def.Boss and area.bossPos and groundAt(area.bossPos.X, area.bossPos.Z, area)) or pickSpawnPoint(area, def.Band)
	if not groundPos then
		task.delay(5, function()
			spawnEnemy(enemyType)
		end)
		return
	end

	local model, root, humanoid = buildEnemy(enemyType, def, groundPos)
	local visualOK,visualErr=pcall(EnemyVisualForge.Upgrade,model)
	if not visualOK then warn("[EnemyVisualForge]",visualErr) end
	model.Parent = enemiesFolder
	applyElite(model, humanoid, def)
	root:SetNetworkOwner(nil)

	active[model] = {
		def = def,
		humanoid = humanoid,
		root = root,
		home = groundPos,
		area = area,
		lastAttack = 0,
		nextWander = 0,
		nextStrafe = 0,
		strafeSign = math.random() < 0.5 and -1 or 1,
		lastPos = root.Position,
		lastMoveCheck = os.clock(),
		stuckSince = nil,
		attackToken = 0,
		attackCount = 0,
		lastHurt = 0,
		nextEvade = 0,
		nextPath = 0,
		pathWaypoints = nil,
		pathIndex = 1,
	}

	local previousHealth = humanoid.Health
	humanoid.HealthChanged:Connect(function(newHealth)
		local state = active[model]
		if state and newHealth < previousHealth and newHealth > 0 then
			state.lastHurt = os.clock()
		end
		previousHealth = newHealth
	end)

	humanoid.Died:Connect(function()
		active[model] = nil
		reward(model, enemyType, def)
		root.Anchored = true
		Debris:AddItem(model, 2)
		if force then
			return
		end
		task.delay(def.Respawn, function()
			spawnEnemy(enemyType, groundPos)
		end)
	end)
	return model
end

local function hasSight(state, target)
	if not target or not target.hrp or not target.hrp.Parent then return false end
	local delta = target.hrp.Position - state.root.Position
	if delta.Magnitude < 3 then return true end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { state.root.Parent }
	params.IgnoreWater = true
	local hit = Workspace:Raycast(state.root.Position + Vector3.new(0, 1.5, 0), delta, params)
	return not hit or hit.Instance:IsDescendantOf(target.hrp.Parent)
end

local function nextPathPoint(state, targetPos, now)
	if now < (state.nextPath or 0) and state.pathWaypoints and state.pathWaypoints[state.pathIndex] then
		return state.pathWaypoints[state.pathIndex].Position
	end
	state.nextPath = now + 1.25
	local path = PathfindingService:CreatePath({
		AgentRadius = 2.2,
		AgentHeight = 5,
		AgentCanJump = true,
		WaypointSpacing = 5,
	})
	local ok = pcall(function()
		path:ComputeAsync(state.root.Position, targetPos)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		state.pathWaypoints = nil
		state.pathIndex = 1
		return targetPos
	end
	local points = path:GetWaypoints()
	state.pathWaypoints = points
	state.pathIndex = math.min(2, #points)
	local wp = points[state.pathIndex]
	return wp and wp.Position or targetPos
end

local function advancePath(state)
	local points = state.pathWaypoints
	if not points then return end
	local wp = points[state.pathIndex]
	if wp and (state.root.Position - wp.Position).Magnitude < 4 then
		state.pathIndex = math.min(state.pathIndex + 1, #points)
		wp = points[state.pathIndex]
	end
	if wp and wp.Action == Enum.PathWaypointAction.Jump then
		state.humanoid.Jump = true
	end
end

local function nearestTarget(state)
	local best, bestDist = nil, state.def.AggroRange
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			local sc = state.area.safeCenter
			local safeDist = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(sc.X, 0, sc.Z)).Magnitude
			if safeDist > state.area.safeRadius then
				local dist = (hrp.Position - state.root.Position).Magnitude
				if dist < bestDist then
					local candidate = { hrp = hrp, humanoid = hum, player = player }
					best, bestDist = candidate, dist
				end
			end
		end
	end
	return best, bestDist
end

task.spawn(function()
	while true do
		task.wait(AI_TICK)
		local now = os.clock()
		local playerPositions = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			local ph = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if ph then
				table.insert(playerPositions, ph.Position)
			end
		end
		for model, state in pairs(active) do
			if not model.Parent or state.humanoid.Health <= 0 then
				active[model] = nil
			else
				local root, humanoid, def = state.root, state.humanoid, state.def
				local near = false
				for _, pp in ipairs(playerPositions) do
					local d = pp - root.Position
					if d.X * d.X + d.Z * d.Z < 240 * 240 then
						near = true
						break
					end
				end
				if not near then
					continue -- nobody close: this enemy idles (keeps big maps cheap)
				end
				local fromHome = (root.Position - state.home).Magnitude
				local target, dist = nearestTarget(state)
				local stunUntil = model:GetAttribute("StunUntil")
				local slowUntil = model:GetAttribute("SlowUntil")
				local eliteSpeed = model:GetAttribute("EliteSpeedMult") or 1
				local moveSpeed = def.Speed * eliteSpeed
				humanoid.WalkSpeed = (slowUntil and now < slowUntil) and moveSpeed * 0.4 or moveSpeed

				local busy = def.Boss and BossKit.tick(model, state, target, dist, now)
				if target and target.player then
					model:SetAttribute("TargetUserId", target.player.UserId)
				else
					model:SetAttribute("TargetUserId", nil)
				end
				if busy then
					model:SetAttribute("AIState", "BossAction")
					humanoid:MoveTo(root.Position)
				elseif stunUntil and now < stunUntil then
					model:SetAttribute("AIState", "Stunned")
					humanoid.WalkSpeed = 0
					humanoid:MoveTo(root.Position)
				elseif target and fromHome <= Config.LeashRadius then
					local recentlyHurt = now - (state.lastHurt or 0) < 0.7
					if recentlyHurt and now >= (state.nextEvade or 0) and dist < 16 then
						state.nextEvade = now + 2.5 + math.random()
						local away = root.Position - target.hrp.Position
						local flat = Vector3.new(away.X, 0, away.Z)
						if flat.Magnitude < 0.1 then flat = -root.CFrame.LookVector end
						flat = flat.Unit
						local side = Vector3.new(-flat.Z, 0, flat.X) * (math.random() < 0.5 and -1 or 1)
						local evadeGoal = root.Position + flat * 5 + side * 5
						model:SetAttribute("AIState", "Evade")
						model:SetAttribute("EvadeT", now)
						humanoid:MoveTo(evadeGoal)
					elseif dist <= def.AttackRange and hasSight(state, target) then
						model:SetAttribute("AIState", "Attack")
						humanoid:MoveTo(root.Position)
						if now - state.lastAttack >= def.AttackCooldown then
							state.lastAttack = now
							state.attackToken += 1
							state.attackCount += 1
							local token = state.attackToken
							local heavy = (def.Scale or 1) >= 1.4 and state.attackCount % 3 == 0
							local windup = heavy and ATTACK_WINDUP * 1.8 or ATTACK_WINDUP
							model:SetAttribute("AtkT", now)
							model:SetAttribute("AttackPattern", heavy and "Heavy" or "Quick")
							model:SetAttribute("AttackWindup", now + windup)
							task.delay(windup, function()
								if not model.Parent or active[model] ~= state or token ~= state.attackToken then return end
								if state.humanoid.Health <= 0 or target.humanoid.Health <= 0 or not target.hrp.Parent then return end
								local d = (target.hrp.Position - state.root.Position).Magnitude
								if d <= def.AttackRange + 1.5 and hasSight(state, target) then
									Defense.ApplyDamage(target.player, def.Damage * (model:GetAttribute("EliteDamageMult") or 1), model, heavy)
									model:SetAttribute("LastAttackHit", os.clock())
								end
							end)
						end
					else
						model:SetAttribute("AIState", "Chase")
						local clearSight = hasSight(state, target)
						local goal = clearSight and target.hrp.Position or nextPathPoint(state, target.hrp.Position, now)
						if not clearSight then
							model:SetAttribute("AIState", "Pathfind")
							advancePath(state)
						end
						if clearSight and now >= state.nextStrafe and dist < math.min(def.AggroRange, 28) then
							state.nextStrafe = now + math.random(8, 16) / 10
							state.strafeSign *= -1
							local toTarget = target.hrp.Position - root.Position
							local flat = Vector3.new(toTarget.X, 0, toTarget.Z)
							if flat.Magnitude > 0.1 then
								local side = Vector3.new(-flat.Z, 0, flat.X).Unit * state.strafeSign * math.min(5, math.max(2, dist * 0.2))
								goal += side
							end
						end
						humanoid:MoveTo(goal)
					end
				elseif fromHome > 6 then
					model:SetAttribute("AIState", "Return")
					humanoid:MoveTo(state.home)
					if not target then
						humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + humanoid.MaxHealth * 0.05)
					end
				elseif now >= state.nextWander then
					model:SetAttribute("AIState", "Wander")
					state.nextWander = now + math.random(4, 8)
					local offset = Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
					humanoid:MoveTo(state.home + offset)
				else
					model:SetAttribute("AIState", "Idle")
				end

				if now - state.lastMoveCheck >= STUCK_CHECK then
					local moved = (root.Position - state.lastPos).Magnitude
					if target and dist > def.AttackRange + 2 and moved < 0.75 then
						state.stuckSince = state.stuckSince or now
						if now - state.stuckSince > 1.5 then
							humanoid.Jump = true
							state.nextPath = 0
							local recovery = nextPathPoint(state, target.hrp.Position, now)
							humanoid:MoveTo(recovery)
							state.stuckSince = now
						end
					else
						state.stuckSince = nil
					end
					state.lastPos = root.Position
					state.lastMoveCheck = now
				end
			end
		end
	end
end)

-- Enemies without a Zone live in the village forest and spawn right away.
for enemyType, def in pairs(Config.Enemies) do
	if not def.Zone then
		for _ = 1, def.Count do
			task.spawn(spawnEnemy, enemyType)
			task.wait(0.1)
		end
	end
end

-- Zone enemies spawn when a player gets near a zone, and are removed after it has been empty a while.
local function spawnZone(zone)
	for enemyType, def in pairs(Config.Enemies) do
		if def.Zone == zone.Id then
			local n = def.Boss and 1 or def.Count * Config.ZoneCountMult
			for _ = 1, n do
				if not zoneActive[zone.Id] then
					return
				end
				task.spawn(spawnEnemy, enemyType)
				task.wait(0.04)
			end
		end
	end
end

local function despawnZone(zoneId)
	for model, state in pairs(active) do
		if state.def.Zone == zoneId then
			active[model] = nil
			model:Destroy()
		end
	end
end

local function playerInZone(zone)
	local reach = zone.Size / 2 + 250
	for _, plr in ipairs(Players:GetPlayers()) do
		local h = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if h and math.abs(h.Position.X - zone.Center.X) < reach and math.abs(h.Position.Z - zone.Center.Z) < reach then
			return true
		end
	end
	return false
end

task.spawn(function()
	local emptySince = {}
	while true do
		task.wait(2)
		for _, zone in ipairs(Config.Zones) do
			if playerInZone(zone) then
				emptySince[zone.Id] = nil
				if not zoneActive[zone.Id] then
					zoneActive[zone.Id] = true
					task.spawn(spawnZone, zone)
				end
			elseif zoneActive[zone.Id] then
				emptySince[zone.Id] = emptySince[zone.Id] or os.clock()
				if os.clock() - emptySince[zone.Id] > 150 then
					zoneActive[zone.Id] = false
					despawnZone(zone.Id)
				end
			end
		end
	end
end)

BossKit.init({
	spawn = function(enemyType, pos) return spawnEnemy(enemyType, pos, true) end,
	hasEnemy = function(enemyType) return Config.Enemies[enemyType] ~= nil end,
})

-- Dungeons: spawn a non-respawning enemy and get its model back
local spawnFn = Instance.new("BindableFunction")
spawnFn.Name = "SpawnEnemyFn"
spawnFn.Parent = game:GetService("ServerStorage")
spawnFn.OnInvoke = function(enemyType, groundPos)
	if Config.Enemies[enemyType] and typeof(groundPos) == "Vector3" then
		return spawnEnemy(enemyType, groundPos, true)
	end
end

-- Admin panel: spawn an enemy at a ground position (it does not respawn)
local adminSpawn = Instance.new("BindableEvent")
adminSpawn.Name = "AdminSpawn"
adminSpawn.Parent = game:GetService("ServerStorage")
adminSpawn.Event:Connect(function(enemyType, groundPos)
	if Config.Enemies[enemyType] and typeof(groundPos) == "Vector3" then
		spawnEnemy(enemyType, groundPos, true)
	end
end)
