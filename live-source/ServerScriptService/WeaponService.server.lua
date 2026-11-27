-- Builds the weapon you have equipped and welds it into your hand (everyone sees it).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))

-- Colours / materials by weapon name
local function palette(name)
	local n = name:lower()
	if n:find("bone") then
		return { main = Color3.fromRGB(228, 222, 200), mat = Enum.Material.SmoothPlastic, trim = Color3.fromRGB(70, 60, 80), glow = Color3.fromRGB(160, 100, 230) }
	elseif n:find("frost") or n:find("glacier") then
		return { main = Color3.fromRGB(170, 225, 255), mat = Enum.Material.Ice, trim = Color3.fromRGB(70, 100, 140), glow = Color3.fromRGB(150, 220, 255) }
	elseif n:find("sun") or n:find("sandstorm") or n:find("scarab") then
		return { main = Color3.fromRGB(240, 200, 80), mat = Enum.Material.Metal, trim = Color3.fromRGB(120, 80, 30), glow = Color3.fromRGB(255, 225, 100) }
	elseif n:find("magma") or n:find("inferno") or n:find("dragon") then
		return { main = Color3.fromRGB(60, 30, 30), mat = Enum.Material.Slate, trim = Color3.fromRGB(30, 20, 20), glow = Color3.fromRGB(255, 120, 30) }
	elseif n:find("iron") or n:find("knight") then
		return { main = Color3.fromRGB(205, 210, 222), mat = Enum.Material.Metal, trim = Color3.fromRGB(120, 85, 50), glow = nil }
	end
	return { main = Color3.fromRGB(150, 105, 60), mat = Enum.Material.Wood, trim = Color3.fromRGB(90, 60, 35), glow = nil }
end

local function skinPalette(skinId)
	local skin = Config.SkinById[skinId]
	if not skin then
		return nil
	end
	return {
		main = skin.Main,
		mat = Enum.Material[skin.Mat] or Enum.Material.SmoothPlastic,
		trim = skin.Main:Lerp(Color3.new(0, 0, 0), 0.55),
		glow = skin.Glow,
	}
end

local function newPart(model, name, size, offset, color, mat, shape)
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
	p:SetAttribute("Offset", offset)
	p.Parent = model
	return p
end

-- Every builder lays parts out around the grip point (origin), blade/staff along -Z, bow along Z.
local function addTrail(part, p0, p1, color)
	local a0 = Instance.new("Attachment")
	a0.Name = "TrailA"
	a0.Position = p0
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Name = "TrailB"
	a1.Position = p1
	a1.Parent = part
	local t = Instance.new("Trail")
	t.Name = "SwingTrail"
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Lifetime = 0.28
	t.MinLength = 0.05
	t.Color = ColorSequence.new(color)
	t.Transparency = NumberSequence.new(0.15, 1)
	t.LightEmission = 0.7
	t.FaceCamera = true
	t.Enabled = false
	t.Parent = part
end

local function addParticles(part, color)
	local e = Instance.new("ParticleEmitter")
	e.Name = "WeaponSparks"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.22, 0)
	e.Lifetime = NumberRange.new(0.6, 1.1)
	e.Rate = 7
	e.Speed = NumberRange.new(0.3, 1.2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, 1.5, 0)
	e.Transparency = NumberSequence.new(0.1, 1)
	e.Parent = part
end

local function buildSword(model, w, pal)
	local sc = math.clamp(0.8 + w.Damage / 120, 0.8, 1.6)
	local len = 3.2 * sc
	local handle = newPart(model, "Handle", Vector3.new(0.34, 0.34, 1.2), CFrame.new(), pal.trim, Enum.Material.Wood)
	newPart(model, "Pommel", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0, 0.75), pal.main, pal.mat, Enum.PartType.Ball)
	newPart(model, "Guard", Vector3.new(1.5 * sc, 0.28, 0.34), CFrame.new(0, 0, -0.7), pal.main, pal.mat)
	local blade = newPart(model, "Blade", Vector3.new(0.5 * sc, 0.14, len), CFrame.new(0, 0, -0.85 - len / 2), pal.main, pal.mat)
	newPart(model, "Tip", Vector3.new(0.5 * sc, 0.14, 0.5 * sc), CFrame.new(0, 0, -0.85 - len - 0.12) * CFrame.Angles(0, 0, math.rad(45)), pal.main, pal.mat)
	if pal.glow then
		local edge = newPart(model, "Edge", Vector3.new(0.12, 0.18, len * 0.92), CFrame.new(0, 0.02, -0.85 - len / 2), pal.glow, Enum.Material.Neon)
		local l = Instance.new("PointLight")
		l.Color = pal.glow
		l.Range = 8
		l.Brightness = 1.2
		l.Parent = edge
		addParticles(edge, pal.glow)
	end
	addTrail(blade, Vector3.new(0, 0, len / 2), Vector3.new(0, 0, -len / 2), pal.glow or pal.main)
	return handle, CFrame.Angles(0.45, 0, 0), "RightHand", "RightGripAttachment"
end

local function buildBow(model, w, pal)
	local sc = math.clamp(0.8 + w.Damage / 130, 0.8, 1.5)
	local handle = newPart(model, "Handle", Vector3.new(0.34, 0.45, 1.1), CFrame.new(), pal.trim, Enum.Material.Wood)
	local limb = 1.8 * sc
	newPart(model, "UpperLimb", Vector3.new(0.2, 0.2, limb), CFrame.new(0, 0.3, -0.5 - limb / 2 + 0.1) * CFrame.Angles(0.35, 0, 0), pal.main, pal.mat)
	newPart(model, "LowerLimb", Vector3.new(0.2, 0.2, limb), CFrame.new(0, 0.3, 0.5 + limb / 2 - 0.1) * CFrame.Angles(-0.35, 0, 0), pal.main, pal.mat)
	local tipY = 0.3 + (limb / 2) * math.sin(0.35) + 0.1
	local span = (0.5 + limb) * 2 * 0.97
	newPart(model, "String", Vector3.new(0.04, 0.04, span), CFrame.new(0, tipY + 0.1, 0), Color3.fromRGB(235, 235, 225), Enum.Material.SmoothPlastic)
	if pal.glow then
		local gem = newPart(model, "Gem", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.2, 0), pal.glow, Enum.Material.Neon, Enum.PartType.Ball)
		local l = Instance.new("PointLight")
		l.Color = pal.glow
		l.Range = 8
		l.Parent = gem
		addParticles(gem, pal.glow)
	end
	return handle, CFrame.Angles(0.2, 0, 0), "LeftHand", "LeftGripAttachment"
end

local function buildStaff(model, w, pal)
	local sc = math.clamp(0.8 + w.Damage / 130, 0.8, 1.5)
	local shaftLen = 4.6 * sc
	local handle = newPart(model, "Handle", Vector3.new(0.3, 0.3, shaftLen), CFrame.new(0, 0, -shaftLen / 2 + 1.1), pal.trim, Enum.Material.Wood)
	local topZ = -shaftLen + 1.1
	newPart(model, "Cap", Vector3.new(0.55, 0.55, 0.5), CFrame.new(0, 0, topZ - 0.1), pal.main, pal.mat)
	local orb = newPart(model, "Orb", Vector3.new(1.05 * sc, 1.05 * sc, 1.05 * sc), CFrame.new(0, 0, topZ - 0.75 * sc), pal.glow or Color3.fromRGB(110, 170, 255), Enum.Material.Neon, Enum.PartType.Ball)
	orb.Transparency = 0.1
	local l = Instance.new("PointLight")
	l.Color = pal.glow or Color3.fromRGB(110, 170, 255)
	l.Range = 12
	l.Brightness = 1.5
	l.Parent = orb
	addParticles(orb, pal.glow or Color3.fromRGB(110, 170, 255))
	addTrail(orb, Vector3.new(0.55, 0, 0), Vector3.new(-0.55, 0, 0), pal.glow or Color3.fromRGB(110, 170, 255))
	for _, sx in ipairs({ -1, 1 }) do
		newPart(model, "Prong", Vector3.new(0.14, 0.14, 0.9), CFrame.new(sx * 0.48 * sc, 0, topZ - 0.55 * sc) * CFrame.Angles(0, sx * 0.3, 0), pal.main, pal.mat)
	end
	return handle, CFrame.Angles(0.5, 0, 0), "RightHand", "RightGripAttachment"
end

local BUILDERS = { Melee = buildSword, Ranged = buildBow, Magic = buildStaff }
local SwordVisuals = require(ReplicatedStorage:WaitForChild("SwordVisuals"))

local function clearWeapon(char)
	local old = char:FindFirstChild("HeldWeapon")
	if old then
		old:Destroy()
	end
	char:SetAttribute("WeaponId", nil)
end

local function equipVisual(player)
	local char = player.Character
	local data = PDS.Get(player)
	if not char or not data then
		return
	end
	local id = data.Equipped
	local skinId = (data.Skin ~= "" and Config.SkinById[data.Skin]) and data.Skin or ""
	if char:GetAttribute("WeaponId") == id and char:GetAttribute("WeaponSkin") == skinId and char:FindFirstChild("HeldWeapon") then
		return
	end
	local w = Config.Weapons[id]
	local build = w and (SwordVisuals[id] or BUILDERS[w.Type])
	if not build then
		return
	end
	clearWeapon(char)

	local model = Instance.new("Model")
	model.Name = "HeldWeapon"
	local handle, tilt, handName, attName = build(model, w, skinPalette(skinId) or palette(id), skinId ~= "", skinId)
	local hand = char:FindFirstChild(handName)
	local att = hand and hand:FindFirstChild(attName)
	if not hand or not att then
		model:Destroy()
		return
	end

	local grip = CFrame.new(att.Position) * tilt
	local base = hand.CFrame * grip
	for _, p in ipairs(model:GetChildren()) do
		p.CFrame = base * p:GetAttribute("Offset")
		p:SetAttribute("Offset", nil)
	end
	model.PrimaryPart = handle
	for _, p in ipairs(model:GetChildren()) do
		if p ~= handle then
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = handle
			wc.Part1 = p
			wc.Parent = handle
		end
	end
	model.Parent = char
	local weld = Instance.new("Weld")
	weld.Name = "WeaponGrip"
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = grip
	weld.Parent = handle
	char:SetAttribute("WeaponId", id)
	char:SetAttribute("WeaponSkin", skinId)
end

PDS.Changed:Connect(function(player)
	equipVisual(player)
end)

local function onCharacter(player, char)
	char:WaitForChild("LeftHand", 10)
	char:WaitForChild("RightHand", 10)
	task.wait(0.3)
	equipVisual(player)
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

-- ===== Shop previews: every skin built as a weapon of each type, for the spinning 3D tiles =====
local previews = ReplicatedStorage:FindFirstChild("SkinPreviews") or Instance.new("Folder")
previews.Name = "SkinPreviews"
local reps = { Melee = "Iron Sword", Ranged = "Hunting Bow", Magic = "Apprentice Staff" }
for _, skin in ipairs(Config.Skins) do
	local holder = previews:FindFirstChild(skin.Id) or Instance.new("Folder")
	holder.Name = skin.Id
	holder:ClearAllChildren()
	for typeName, weaponId in pairs(reps) do
		local w = Config.Weapons[weaponId]
		local model = Instance.new("Model")
		model.Name = typeName
		local builder = SwordVisuals[weaponId] or BUILDERS[w.Type]
		builder(model, w, skinPalette(skin.Id), true, skin.Id)
		for _, p in ipairs(model:GetChildren()) do
			if p:IsA("BasePart") then
				p.CFrame = p:GetAttribute("Offset") or CFrame.new()
				p:SetAttribute("Offset", nil)
				p.Anchored = true
			end
		end
		model.Parent = holder
	end
	holder.Parent = previews
end
previews.Parent = ReplicatedStorage
