-- Pets follow you and add stats; mounts carry you faster. Both are dropped by zone bosses.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local Security = require(script.Parent:WaitForChild("SecurityService"))
local Remotes = PDS.Remotes

local folder = Workspace:FindFirstChild("Pets")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Pets"
	folder.Parent = Workspace
end

local pets = {} -- [player] = pet model
local mountState = {} -- [player] = { model, hip }

local function makePart(name, size, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	if shape then
		p.Shape = shape
	end
	return p
end

-- A limb hangs from a Motor6D on `root`; clients animate the joint (walk cycle etc).
local function limb(model, root, name, joint, size, jointOffset, color)
	local part = makePart(name, size, color)
	local c0 = CFrame.new(jointOffset)
	local c1 = CFrame.new(0, size.Y / 2, 0)
	part.CFrame = root.CFrame * c0 * c1:Inverse()
	part.Parent = model
	local m = Instance.new("Motor6D")
	m.Name = joint
	m.Part0 = root
	m.Part1 = part
	m.C0 = c0
	m.C1 = c1
	m.Parent = root
	return part
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function glowLight(part, color, range)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = 1.2
	l.Parent = part
end

-- ===== PETS =====
local function buildPet(id, def, cf)
	local s = def.Scale
	local model = Instance.new("Model")
	model.Name = "Pet_" .. id
	model:SetAttribute("PetId", id)

	local root = makePart("HumanoidRootPart", Vector3.new(2, 2, 1) * s, def.Color)
	root.CFrame = cf
	root.Parent = model
	local head = makePart("Head", Vector3.new(1.5, 1.5, 1.5) * s, def.Color:Lerp(Color3.new(1, 1, 1), 0.15), nil, Enum.PartType.Ball)
	head.CFrame = root.CFrame * CFrame.new(0, 1.6 * s, 0)
	head.Parent = model
	weld(root, head)
	for _, ex in ipairs({ -0.45, 0.45 }) do -- little ears
		local ear = makePart("Ear", Vector3.new(0.4, 0.7, 0.3) * s, def.Color)
		ear.CFrame = head.CFrame * CFrame.new(ex * s, 0.85 * s, 0)
		ear.Parent = model
		weld(head, ear)
	end
	for _, ex in ipairs({ -0.3, 0.3 }) do -- glowing eyes
		local eye = makePart("Eye", Vector3.new(0.25, 0.25, 0.2) * s, def.Glow, Enum.Material.Neon)
		eye.CFrame = head.CFrame * CFrame.new(ex * s, 0.1 * s, -0.7 * s)
		eye.Parent = model
		weld(head, eye)
	end
	local gem = makePart("Gem", Vector3.new(0.55, 0.55, 0.55) * s, def.Glow, Enum.Material.Neon, Enum.PartType.Ball)
	gem.CFrame = root.CFrame * CFrame.new(0, 0.2 * s, -0.6 * s)
	gem.Parent = model
	weld(root, gem)
	glowLight(gem, def.Glow, 10)

	local legColor = def.Color:Lerp(Color3.new(0, 0, 0), 0.35)
	limb(model, root, "RightArm", "RShoulder", Vector3.new(0.5, 1.6, 0.5) * s, Vector3.new(1.2 * s, 0.7 * s, 0), def.Color)
	limb(model, root, "LeftArm", "LShoulder", Vector3.new(0.5, 1.6, 0.5) * s, Vector3.new(-1.2 * s, 0.7 * s, 0), def.Color)
	limb(model, root, "RightLeg", "RHip", Vector3.new(0.7, 1, 0.7) * s, Vector3.new(0.45 * s, -1 * s, 0), legColor)
	limb(model, root, "LeftLeg", "LHip", Vector3.new(0.7, 1, 0.7) * s, Vector3.new(-0.45 * s, -1 * s, 0), legColor)

	local hum = Instance.new("Humanoid")
	hum.MaxHealth = 100
	hum.Health = 100
	hum.WalkSpeed = 20
	hum.HipHeight = 1 * s
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = model
	model.PrimaryPart = root

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 18)
	gui.StudsOffset = Vector3.new(0, 2.6 * s + 0.5, 0)
	gui.MaxDistance = 40
	gui.Adornee = head
	gui.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = def.Name
	label.TextColor3 = def.Glow
	label.TextStrokeTransparency = 0.4
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.Parent = gui
	return model
end

local function groundBelow(pos)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder, Workspace:FindFirstChild("Enemies") }
	local hit = Workspace:Raycast(pos + Vector3.new(0, 20, 0), Vector3.new(0, -80, 0), params)
	return hit and hit.Position or pos
end

local function removePet(player)
	local m = pets[player]
	if m then
		m:Destroy()
	end
	pets[player] = nil
end

local function refreshPet(player)
	local data = PDS.Get(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not data or not hrp or data.Pet == "" or not Config.Pets[data.Pet] then
		removePet(player)
		return
	end
	local existing = pets[player]
	if existing and existing.Parent and existing:GetAttribute("PetId") == data.Pet then
		return
	end
	removePet(player)
	local def = Config.Pets[data.Pet]
	local spot = groundBelow(hrp.Position + hrp.CFrame:VectorToWorldSpace(Vector3.new(-4, 0, 4)))
	local model = buildPet(data.Pet, def, CFrame.new(spot + Vector3.new(0, 2 * def.Scale + 0.2, 0)))
	model:SetAttribute("Owner", player.UserId)
	model.Parent = folder
	model.PrimaryPart:SetNetworkOwner(nil)
	pets[player] = model
end

task.spawn(function()
	while true do
		task.wait(0.25)
		for player, model in pairs(pets) do
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local root = model.Parent and model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hrp and root and hum then
				local target = hrp.Position + hrp.CFrame:VectorToWorldSpace(Vector3.new(-4, 0, 4))
				local off = Vector3.new(root.Position.X - hrp.Position.X, 0, root.Position.Z - hrp.Position.Z)
				local dist = off.Magnitude
				if dist > 70 then
					local spot = groundBelow(target)
					model:PivotTo(CFrame.new(spot + Vector3.new(0, 2 * (Config.Pets[model:GetAttribute("PetId")].Scale) + 0.2, 0)))
				elseif dist > 7 then
					local v = hrp.AssemblyLinearVelocity
					hum.WalkSpeed = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude * 1.15 + dist, 16, 70)
					hum:MoveTo(target)
				else
					hum:MoveTo(root.Position)
				end
			elseif not root then
				pets[player] = nil
			end
		end
	end
end)

-- ===== MOUNTS =====
local C3 = Color3.fromRGB
local function dm(model, body, name, size, offset, color, mat, shape, transp)
	local p = makePart(name, size, color, mat, shape)
	if transp then p.Transparency = transp end
	p.CanCollide = false
	p.Massless = true
	p.Parent = model
	p.CFrame = body.CFrame * offset
	weld(body, p)
	return p
end
local function ang(x, y, z) return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end

-- Frost Elk and Lava Drake get full character designs; the other mounts keep the simple build
local function dressMount(id, model, body, def)
	local function recolor(color, legColor)
		for _, n in ipairs({ "Body", "Neck", "Head", "Tail" }) do
			local p = model:FindFirstChild(n)
			if p then p.Color = color end
		end
		for _, n in ipairs({ "FL", "FR", "BL", "BR" }) do
			local p = model:FindFirstChild(n)
			if p then p.Color = legColor end
		end
	end
	local legs = {}
	for _, n in ipairs({ "FL", "FR", "BL", "BR" }) do legs[n] = model:FindFirstChild(n) end
	if id == "FrostElk" then
		local navy, ice, fur = C3(35, 55, 125), C3(150, 225, 255), C3(240, 246, 252)
		recolor(navy, C3(28, 42, 100))
		model.Mane.Color = ice
		for _, sx in ipairs({ -1, 1 }) do
			dm(model, body, "Antler", Vector3.new(0.28, 2.6, 0.28), CFrame.new(sx * 0.55, 3.5, -2.9) * ang(-10, 0, -sx * 24), ice, Enum.Material.Ice, nil, 0.15)
			for k = 1, 3 do
				dm(model, body, "Tine", Vector3.new(0.2, 1.2 - k * 0.15, 0.2), CFrame.new(sx * (0.8 + k * 0.28), 3.5 + k * 0.5, -2.9 - k * 0.1) * ang(-10, 0, -sx * (55 - k * 8)), ice, Enum.Material.Ice, nil, 0.15)
			end
			dm(model, body, "Ear", Vector3.new(0.25, 0.7, 0.45), CFrame.new(sx * 0.7, 2.55, -2.6) * ang(0, 0, sx * 40), C3(70, 60, 140), Enum.Material.SmoothPlastic)
			for k = -1, 1 do
				dm(model, body, "Plate", Vector3.new(0.25, 1.3, 1.1), CFrame.new(sx * 1.15, 0.2, k * 1.3), C3(30, 38, 70), Enum.Material.Metal)
				dm(model, body, "Snowflake", Vector3.new(0.12, 0.7, 0.7), CFrame.new(sx * 1.3, 0.2, k * 1.3), ice, Enum.Material.Neon)
			end
		end
		dm(model, body, "Ruff", Vector3.new(2.3, 2.0, 2.0), CFrame.new(0, 0.9, -1.9), fur, Enum.Material.Fabric, Enum.PartType.Ball)
		for k = 0, 3 do
			dm(model, body, "ManeTuft", Vector3.new(0.9, 0.9, 1.2), CFrame.new(0, 1.8 - k * 0.1, -1.0 + k * 0.6) * ang(15, 0, 0), fur, Enum.Material.Fabric, Enum.PartType.Ball)
		end
		dm(model, body, "TailFluff", Vector3.new(1.4, 1.4, 2.2), CFrame.new(0, 0.9, 3.0) * ang(25, 0, 0), fur, Enum.Material.Fabric, Enum.PartType.Ball)
		dm(model, body, "Muzzle", Vector3.new(0.7, 0.6, 0.8), CFrame.new(0, 1.65, -3.7), C3(20, 28, 60), Enum.Material.SmoothPlastic)
		for _, leg in pairs(legs) do
			for k = 1, 3 do
				local sh = makePart("Shard", Vector3.new(0.35, 0.9, 0.35), ice, Enum.Material.Ice)
				sh.Transparency = 0.15
				sh.CanCollide = false
				sh.Massless = true
				sh.Parent = model
				sh.CFrame = leg.CFrame * CFrame.new((k - 2) * 0.45, -0.5 + k * 0.3, 0.1) * ang(0, k * 40, (k - 2) * 25)
				weld(leg, sh)
			end
		end
		local e = Instance.new("ParticleEmitter")
		e.Name = "FrostAura"
		e.Color = ColorSequence.new(ice)
		e.Rate = 25
		e.Lifetime = NumberRange.new(1, 1.8)
		e.Speed = NumberRange.new(1, 3)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission = 0.8
		e.Size = NumberSequence.new(0.5, 0)
		e.Parent = body
	elseif id == "LavaDrake" then
		local rock, horn, ember = C3(38, 30, 32), C3(235, 215, 190), C3(255, 130, 30)
		recolor(rock, C3(30, 24, 26))
		model.Mane.Color = ember
		dm(model, body, "Belly", Vector3.new(1.7, 0.3, 3.4), CFrame.new(0, -0.8, -0.1), C3(235, 190, 120), Enum.Material.Slate)
		for k = -1, 1 do
			dm(model, body, "MagmaCrack", Vector3.new(0.12, 0.12, 1.6), CFrame.new(k * 0.6, 0.92, k * 0.4) * ang(0, k * 25, 0), ember, Enum.Material.Neon)
			dm(model, body, "MagmaCrack", Vector3.new(0.12, 1.2, 0.12), CFrame.new(1.12, 0.1, k * 1.0) * ang(0, 0, 20), ember, Enum.Material.Neon)
			dm(model, body, "MagmaCrack", Vector3.new(0.12, 1.2, 0.12), CFrame.new(-1.12, 0.1, k * 1.0) * ang(0, 0, -20), ember, Enum.Material.Neon)
		end
		for _, sx in ipairs({ -1, 1 }) do
			dm(model, body, "Horn", Vector3.new(0.28, 1.9, 0.28), CFrame.new(sx * 0.45, 3.0, -2.4) * ang(-50, 0, -sx * 14), horn, Enum.Material.Marble)
			dm(model, body, "HornTip", Vector3.new(0.2, 0.8, 0.2), CFrame.new(sx * 0.6, 3.65, -1.7) * ang(-75, 0, -sx * 14), ember, Enum.Material.Neon)
			dm(model, body, "Ear", Vector3.new(0.2, 0.5, 0.5), CFrame.new(sx * 0.65, 2.5, -2.5) * ang(0, 0, sx * 50), C3(120, 40, 30), Enum.Material.Slate)
			local wbase = CFrame.new(sx * 1.0, 1.4, 0.2) * ang(0, -sx * 35, sx * 55)
			dm(model, body, "WingBone", Vector3.new(3.8, 0.22, 0.22), wbase * CFrame.new(sx * 1.9, 0, 0), rock, Enum.Material.Metal)
			dm(model, body, "WingBone", Vector3.new(3.0, 0.18, 0.18), wbase * CFrame.new(sx * 1.5, 0, 1.0) * ang(0, sx * 18, 0), rock, Enum.Material.Metal)
			dm(model, body, "WingMembrane", Vector3.new(3.6, 0.06, 2.2), wbase * CFrame.new(sx * 1.9, 0, 0.9), C3(190, 60, 30), Enum.Material.Neon, nil, 0.3)
		end
		for k = 0, 4 do
			dm(model, body, "Spine", Vector3.new(0.3, 0.9 - k * 0.1, 0.3), CFrame.new(0, 1.2, -1.4 + k * 0.8) * ang(-20, 0, 0), ember, Enum.Material.Neon)
		end
		dm(model, body, "Snout", Vector3.new(0.8, 0.6, 1.0), CFrame.new(0, 1.7, -3.7), C3(60, 35, 30), Enum.Material.Slate)
		for k = 1, 3 do
			dm(model, body, "TailSeg", Vector3.new(0.9 - k * 0.2, 0.9 - k * 0.2, 1.6), CFrame.new(0, 0.3 - k * 0.1, 2.5 + k * 1.4), rock, Enum.Material.Slate)
			dm(model, body, "TailSpike", Vector3.new(0.22, 0.7, 0.22), CFrame.new(0, 0.9 - k * 0.1, 2.5 + k * 1.4), ember, Enum.Material.Neon)
		end
		local tip = dm(model, body, "TailFlame", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 0.1, 7.2), ember, Enum.Material.Neon, Enum.PartType.Ball)
		local fire = Instance.new("Fire")
		fire.Size = 4
		fire.Heat = 6
		fire.Parent = tip
		for _, leg in pairs(legs) do
			for k = -1, 1 do
				local cl = makePart("Claw", Vector3.new(0.2, 0.2, 0.55), horn, Enum.Material.Marble)
				cl.CanCollide = false
				cl.Massless = true
				cl.Parent = model
				cl.CFrame = leg.CFrame * CFrame.new(k * 0.25, -1.1, -0.45)
				weld(leg, cl)
			end
		end
		local e = Instance.new("ParticleEmitter")
		e.Name = "MagmaAura"
		e.Color = ColorSequence.new(ember)
		e.Rate = 30
		e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission = 1
		e.Size = NumberSequence.new(0.5, 0)
		e.Parent = body
	end
end

local function buildMount(def, id)
	local model = Instance.new("Model")
	model.Name = "MountModel"
	local body = makePart("Body", Vector3.new(2.2, 1.8, 4.2), def.Color)
	body.Parent = model
	model.PrimaryPart = body
	local saddle = makePart("Saddle", Vector3.new(2.3, 0.35, 1.6), Color3.fromRGB(110, 70, 45), Enum.Material.Leather)
	saddle.Parent = model
	local neck = makePart("Neck", Vector3.new(0.9, 1.6, 0.9), def.Color)
	neck.Parent = model
	local head = makePart("Head", Vector3.new(1.2, 1.1, 1.9), def.Color:Lerp(Color3.new(1, 1, 1), 0.1))
	head.Parent = model
	local tail = makePart("Tail", Vector3.new(0.5, 0.5, 1.6), def.Color:Lerp(Color3.new(0, 0, 0), 0.3))
	tail.Parent = model
	local mane = makePart("Mane", Vector3.new(0.35, 1.4, 1.6), def.Glow, Enum.Material.Neon)
	mane.Parent = model
	-- layout relative to the body
	local function attach(part, offset)
		part.CFrame = body.CFrame * offset
		weld(body, part)
	end
	attach(saddle, CFrame.new(0, 1.0, 0.2))
	attach(neck, CFrame.new(0, 1.0, -2.0) * CFrame.Angles(math.rad(-30), 0, 0))
	attach(head, CFrame.new(0, 1.9, -2.9))
	attach(tail, CFrame.new(0, 0.5, 2.6) * CFrame.Angles(math.rad(25), 0, 0))
	attach(mane, CFrame.new(0, 1.15, -1.6))
	glowLight(mane, def.Glow, 14)
	for _, ex in ipairs({ -0.35, 0.35 }) do
		local eye = makePart("Eye", Vector3.new(0.22, 0.22, 0.2), def.Glow, Enum.Material.Neon)
		eye.Parent = model
		attach(eye, CFrame.new(ex, 2.05, -3.75))
	end
	local legColor = def.Color:Lerp(Color3.new(0, 0, 0), 0.3)
	limb(model, body, "FL", "FL", Vector3.new(0.7, 2.2, 0.7), Vector3.new(-0.8, -0.9, -1.5), legColor)
	limb(model, body, "FR", "FR", Vector3.new(0.7, 2.2, 0.7), Vector3.new(0.8, -0.9, -1.5), legColor)
	limb(model, body, "BL", "BL", Vector3.new(0.7, 2.2, 0.7), Vector3.new(-0.8, -0.9, 1.5), legColor)
	limb(model, body, "BR", "BR", Vector3.new(0.7, 2.2, 0.7), Vector3.new(0.8, -0.9, 1.5), legColor)
	dressMount(id, model, body, def)
	return model, body
end

local function dismount(player)
	local st = mountState[player]
	mountState[player] = nil
	local data = PDS.Get(player)
	if data then
		data.Mounted = false
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if st then
		if st.model then
			st.model:Destroy()
		end
		if hum then
			hum.HipHeight = st.hip
			hum.JumpPower = 50
			hum.WalkSpeed = 16 * ((PDS.Get(player) and PDS.Get(player).Mods.MoveSpeed) or 1) * (player:GetAttribute("GP_Speed") or 1)
		end
	end
	if char then
		char:SetAttribute("Mounted", nil)
	end
end

local function mount(player)
	local data = PDS.Get(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local def = data and Config.Mounts[data.Mount]
	if not def or not hum or not hrp or hum.Health <= 0 then
		return
	end
	if mountState[player] then
		return
	end
	local hip = hum.HipHeight
	local model, body = buildMount(def, data.Mount)
	local rise = 3.4
	local bodyCenterAboveGround = 3.1
	local hrpAboveGround = hip + hrp.Size.Y / 2 + rise
	local c0 = CFrame.new(0, bodyCenterAboveGround - hrpAboveGround, 0)
	hum.HipHeight = hip + rise
	-- move the whole model together so every welded part keeps its place relative to the body
	model:PivotTo(hrp.CFrame * c0)
	model.Parent = char
	local w = Instance.new("Weld")
	w.Name = "MountSeat"
	w.Part0 = hrp
	w.Part1 = body
	w.C0 = c0
	w.Parent = body
	hum.WalkSpeed = 16 * def.Speed * data.Mods.MoveSpeed * (player:GetAttribute("GP_Speed") or 1)
	if data.Mount == "LavaDrake" then
		hum.UseJumpPower = true
		hum.JumpPower = 80 -- Lava Flight: huge leaps
	end
	mountState[player] = { model = model, hip = hip }
	data.Mounted = true
	char:SetAttribute("Mounted", true)
	char:SetAttribute("MountId", data.Mount)
end

-- Mount auras: Frost Aura chills nearby enemies, Magma Aura burns them
task.spawn(function()
	local enemiesFolder = Workspace:WaitForChild("Enemies")
	while true do
		task.wait(1)
		for player in pairs(mountState) do
			local char = player.Character
			local id = char and char:GetAttribute("MountId")
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local data = PDS.Get(player)
			if hrp and data and (id == "FrostElk" or id == "LavaDrake") then
				for _, m in ipairs(enemiesFolder:GetChildren()) do
					local eh = m:FindFirstChildOfClass("Humanoid")
					local er = m:FindFirstChild("HumanoidRootPart")
					if eh and er and eh.Health > 0 and (er.Position - hrp.Position).Magnitude < (id == "FrostElk" and 18 or 16) then
						if id == "FrostElk" then
							m:SetAttribute("SlowUntil", os.clock() + 1.6)
						else
							m:SetAttribute("LastAttacker", player.UserId)
							eh:TakeDamage(6 + data.Level * 1.2)
						end
					end
				end
			end
		end
	end
end)

Remotes.PetAction.OnServerEvent:Connect(function(player, action, arg)
	if not Security.Allow(player, "PetAction", 12, 3) then return end
	local data = PDS.Get(player)
	if not data or type(action) ~= "string" then
		return
	end
	if action == "EquipPet" and type(arg) == "string" then
		PDS.SetCompanion(player, "Pet", arg)
	elseif action == "UnequipPet" then
		PDS.SetCompanion(player, "Pet", "")
	elseif action == "EquipMount" and type(arg) == "string" then
		local wasMounted = mountState[player] ~= nil
		if wasMounted then
			dismount(player)
		end
		PDS.SetCompanion(player, "Mount", arg)
		if wasMounted then
			mount(player)
			PDS.Push(player)
		end
	elseif action == "UnequipMount" then
		dismount(player)
		PDS.SetCompanion(player, "Mount", "")
	elseif action == "ToggleMount" then
		if mountState[player] then
			dismount(player)
		elseif data.Mount ~= "" then
			mount(player)
		else
			PDS.Notify(player, "You don't have a mount yet. Bosses drop them!")
		end
		PDS.Push(player)
	end
end)

PDS.Changed:Connect(function(player, reason)
	if reason == "Companion" or reason == "Loaded" then
		refreshPet(player)
	end
end)

local function onCharacter(player, char)
	dismount(player)
	removePet(player)
	local hum = char:WaitForChild("Humanoid", 10)
	task.wait(1)
	if hum then
		hum.Died:Connect(function()
			dismount(player)
		end)
	end
	refreshPet(player)
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayer(p)
end
Players.PlayerRemoving:Connect(function(player)
	removePet(player)
	mountState[player] = nil
end)
