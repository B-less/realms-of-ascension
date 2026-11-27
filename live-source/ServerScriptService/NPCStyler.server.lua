-- NPCStyler: dresses the village and zone NPCs as proper characters (outfits, gear, name plates, effect emitters).
-- Their signature moves are played by the client (see NPC LIFE in ClientMain).
local Workspace = game:GetService("Workspace")
local C = Color3.fromRGB
local MAT = Enum.Material

local function cf(x, y, z, rx, ry, rz)
	return CFrame.new(x or 0, y or 0, z or 0) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
end

local function add(model, anchorName, name, size, offset, color, mat, shape, transp)
	local anchor = model:FindFirstChild(anchorName)
	if not anchor then return end
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or MAT.SmoothPlastic
	if shape then p.Shape = shape end
	if transp then p.Transparency = transp end
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = anchor.CFrame * offset
	p.Parent = model
	local w = Instance.new("WeldConstraint")
	w.Part0 = anchor
	w.Part1 = p
	w.Parent = p
	return p
end

local function emitter(part, name, color, speed, size, life)
	if not part then return end
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Enabled = false
	e.Rate = 0
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Lifetime = NumberRange.new(life or 0.4, (life or 0.4) * 1.6)
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(size, 0)
	e.Parent = part
	return e
end

local function glow(part, color, range)
	if not part then return end
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 10
	l.Brightness = 1.5
	l.Parent = part
end

-- Skin, shirt, trousers, gloves: the base look (arms use the sleeve colour)
local function body(model, skin, shirt, pants, sleeve)
	local bc = model:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors", model)
	bc.HeadColor3 = skin
	bc.TorsoColor3 = shirt
	bc.LeftArmColor3 = sleeve or skin
	bc.RightArmColor3 = sleeve or skin
	bc.LeftLegColor3 = pants
	bc.RightLegColor3 = pants
end

local function boots(model, color)
	for _, side in ipairs({ "Left Leg", "Right Leg" }) do
		add(model, side, "Boot", Vector3.new(1.12, 0.7, 1.2), cf(0, -0.65, -0.05), color, MAT.Leather)
	end
end

local function belt(model, color, buckle)
	add(model, "Torso", "Belt", Vector3.new(2.12, 0.3, 1.12), cf(0, -0.8, 0), color, MAT.Leather)
	add(model, "Torso", "Buckle", Vector3.new(0.4, 0.3, 0.1), cf(0, -0.8, -0.58), buckle or C(230, 190, 60), MAT.Metal)
end

local STYLES = {}

STYLES.Trainer = function(m)
	local steel, red, dark = C(165, 170, 185), C(170, 40, 40), C(70, 70, 85)
	body(m, C(214, 160, 120), C(120, 125, 140), C(80, 80, 95), C(165, 170, 185))
	add(m, "Torso", "Breastplate", Vector3.new(2.25, 1.7, 1.25), cf(0, 0.1, 0), steel, MAT.Metal)
	add(m, "Torso", "Emblem", Vector3.new(0.7, 0.7, 0.12), cf(0, 0.2, -0.66), red, MAT.Neon)
	belt(m, C(90, 60, 40))
	boots(m, dark)
	for _, side in ipairs({ "Left Arm", "Right Arm" }) do
		local sx = side == "Left Arm" and -1 or 1
		add(m, "Torso", "Pauldron", Vector3.new(1.4, 0.9, 1.5), cf(sx * 1.35, 0.9, 0), steel, MAT.Metal)
		add(m, "Torso", "PauldronSpike", Vector3.new(0.25, 0.7, 0.25), cf(sx * 1.55, 1.5, 0, 0, 0, -sx * 20), steel, MAT.Metal)
		add(m, side, "Gauntlet", Vector3.new(1.18, 0.8, 1.18), cf(0, -0.6, 0), dark, MAT.Metal)
	end
	add(m, "Head", "Helm", Vector3.new(1.3, 0.65, 1.3), cf(0, 0.55, 0), steel, MAT.Metal)
	add(m, "Head", "HelmBand", Vector3.new(1.34, 0.18, 1.34), cf(0, 0.28, 0), C(230, 190, 60), MAT.Metal)
	add(m, "Head", "Plume", Vector3.new(0.25, 0.9, 1.1), cf(0, 1.0, 0.1, 15, 0, 0), red, MAT.Fabric)
	add(m, "Torso", "Cape", Vector3.new(1.9, 2.8, 0.15), cf(0, -0.4, 0.7, 6, 0, 0), red, MAT.Fabric)
	-- longsword in the right hand with a glowing edge
	local grip = add(m, "Right Arm", "SwordGrip", Vector3.new(0.3, 0.9, 0.3), cf(0, -1.0, -0.3, 90, 0, 0), C(80, 55, 35), MAT.Leather)
	add(m, "Right Arm", "SwordGuard", Vector3.new(1.3, 0.2, 0.3), cf(0, -1.0, -0.8, 90, 0, 0), C(230, 190, 60), MAT.Metal)
	local blade = add(m, "Right Arm", "Blade", Vector3.new(0.35, 3.6, 0.1), cf(0, -1.0, -2.7, 90, 0, 0), C(215, 220, 235), MAT.Metal)
	add(m, "Right Arm", "BladeEdge", Vector3.new(0.1, 3.4, 0.14), cf(0, -1.0, -2.7, 90, 0, 0), C(255, 200, 120), MAT.Neon, nil, 0.45)
	emitter(blade, "FxBurst", C(255, 210, 130), 18, 0.35, 0.35)
	-- training dummy-style target shield on the back
	add(m, "Torso", "Shield", Vector3.new(1.5, 1.5, 0.2), cf(0, 0.2, 0.62), C(90, 60, 40), MAT.Wood)
end

STYLES.ShopKeeper = function(m)
	body(m, C(235, 185, 140), C(60, 130, 80), C(85, 65, 50), C(240, 225, 190))
	add(m, "Torso", "Apron", Vector3.new(1.9, 1.8, 0.12), cf(0, -0.1, -0.58), C(245, 235, 210), MAT.Fabric)
	belt(m, C(110, 75, 45))
	boots(m, C(90, 60, 40))
	add(m, "Head", "HatBrim", Vector3.new(0.18, 3.2, 3.2), cf(0, 0.62, 0, 0, 0, 90), C(120, 80, 45), MAT.Fabric, Enum.PartType.Cylinder)
	add(m, "Head", "HatCrown", Vector3.new(1.5, 1.0, 1.5), cf(0, 1.1, 0), C(120, 80, 45), MAT.Fabric)
	add(m, "Head", "HatBand", Vector3.new(1.55, 0.25, 1.55), cf(0, 0.8, 0), C(230, 190, 60), MAT.Metal)
	add(m, "Head", "Moustache", Vector3.new(0.9, 0.2, 0.2), cf(0, -0.2, -0.55), C(70, 45, 30), MAT.Fabric)
	-- huge trader's backpack with a rolled blanket and a hanging lantern
	add(m, "Torso", "Pack", Vector3.new(1.9, 2.2, 1.0), cf(0, 0.2, 0.95), C(130, 90, 55), MAT.Leather)
	add(m, "Torso", "PackFlap", Vector3.new(2.0, 0.4, 1.1), cf(0, 1.2, 0.95), C(105, 70, 40), MAT.Leather)
	add(m, "Torso", "Blanket", Vector3.new(2.2, 0.7, 0.7), cf(0, 1.75, 0.95), C(170, 60, 60), MAT.Fabric, Enum.PartType.Cylinder)
	local lantern = add(m, "Torso", "Lantern", Vector3.new(0.5, 0.7, 0.5), cf(1.1, -0.9, 1.0), C(255, 210, 120), MAT.Neon, nil, 0.2)
	glow(lantern, C(255, 200, 110), 12)
	local pouch = add(m, "Torso", "CoinPouch", Vector3.new(0.6, 0.7, 0.5), cf(-1.0, -1.0, -0.5), C(120, 90, 50), MAT.Leather)
	emitter(pouch, "FxBurst", C(255, 215, 90), 10, 0.3, 0.5)
end

STYLES.WeaponMerchant = function(m)
	body(m, C(205, 150, 110), C(150, 70, 50), C(70, 60, 55), C(205, 150, 110))
	add(m, "Torso", "Apron", Vector3.new(1.95, 2.4, 0.14), cf(0, -0.25, -0.58), C(95, 65, 40), MAT.Leather)
	add(m, "Torso", "ApronStrap", Vector3.new(0.25, 0.3, 1.1), cf(-0.7, 0.95, 0), C(95, 65, 40), MAT.Leather)
	add(m, "Torso", "ApronStrap", Vector3.new(0.25, 0.3, 1.1), cf(0.7, 0.95, 0), C(95, 65, 40), MAT.Leather)
	belt(m, C(60, 45, 35))
	boots(m, C(60, 45, 35))
	for _, side in ipairs({ "Left Arm", "Right Arm" }) do
		add(m, side, "Bracer", Vector3.new(1.15, 0.7, 1.15), cf(0, -0.65, 0), C(70, 50, 40), MAT.Leather)
	end
	add(m, "Head", "Beard", Vector3.new(1.2, 0.8, 0.45), cf(0, -0.3, -0.45), C(170, 85, 40), MAT.Fabric)
	add(m, "Head", "Goggles", Vector3.new(1.3, 0.3, 0.3), cf(0, 0.5, -0.5), C(60, 50, 45), MAT.Metal)
	add(m, "Head", "Lens", Vector3.new(0.4, 0.3, 0.1), cf(-0.3, 0.5, -0.68), C(255, 160, 60), MAT.Neon)
	add(m, "Head", "Lens", Vector3.new(0.4, 0.3, 0.1), cf(0.3, 0.5, -0.68), C(255, 160, 60), MAT.Neon)
	add(m, "Head", "Headband", Vector3.new(1.3, 0.25, 1.3), cf(0, 0.3, 0), C(120, 40, 30), MAT.Fabric)
	-- smithing hammer
	add(m, "Right Arm", "HammerHandle", Vector3.new(0.3, 2.4, 0.3), cf(0, -1.0, -0.2, 90, 0, 0), C(110, 75, 45), MAT.Wood)
	local head = add(m, "Right Arm", "HammerHead", Vector3.new(0.9, 0.8, 1.5), cf(0, -1.0, -1.5, 90, 0, 0), C(130, 130, 145), MAT.Metal)
	emitter(head, "FxBurst", C(255, 170, 60), 28, 0.3, 0.35)
	-- a small forge glow at the hip
	glow(add(m, "Torso", "Ember", Vector3.new(0.4, 0.4, 0.4), cf(-1.1, -1.0, -0.4), C(255, 120, 40), MAT.Neon, Enum.PartType.Ball), C(255, 140, 60), 8)
end

STYLES.QuestGiver = function(m)
	local robe, trim = C(70, 90, 170), C(230, 190, 60)
	body(m, C(235, 195, 160), robe, robe, robe)
	add(m, "Torso", "Skirt", Vector3.new(2.3, 2.0, 1.4), cf(0, -1.7, 0), robe, MAT.Fabric)
	add(m, "Torso", "SkirtTrim", Vector3.new(2.4, 0.25, 1.5), cf(0, -2.65, 0), trim, MAT.Metal)
	add(m, "Torso", "Sash", Vector3.new(2.15, 0.3, 1.15), cf(0, -0.7, 0), trim, MAT.Fabric)
	for _, side in ipairs({ "Left Arm", "Right Arm" }) do
		add(m, side, "Cuff", Vector3.new(1.2, 0.5, 1.2), cf(0, -0.8, 0), trim, MAT.Metal)
	end
	add(m, "Head", "HatBrim", Vector3.new(2.6, 0.15, 2.6), cf(0, 0.6, 0), robe:Lerp(Color3.new(0, 0, 0), 0.2), MAT.Fabric)
	add(m, "Head", "HatMid", Vector3.new(1.6, 0.9, 1.6), cf(0, 1.1, 0), robe:Lerp(Color3.new(0, 0, 0), 0.2), MAT.Fabric)
	add(m, "Head", "HatTop", Vector3.new(1.0, 0.9, 1.0), cf(0, 1.9, 0.1, -8, 0, 0), robe:Lerp(Color3.new(0, 0, 0), 0.2), MAT.Fabric)
	add(m, "Head", "HatTip", Vector3.new(0.5, 0.8, 0.5), cf(0, 2.6, 0.35, -25, 0, 0), robe:Lerp(Color3.new(0, 0, 0), 0.2), MAT.Fabric)
	add(m, "Head", "HatStar", Vector3.new(0.3, 0.3, 0.3), cf(0, 3.0, 0.6), C(255, 240, 150), MAT.Neon, Enum.PartType.Ball)
	add(m, "Head", "Beard", Vector3.new(1.2, 2.0, 0.4), cf(0, -1.2, -0.5, -4, 0, 0), C(240, 240, 245), MAT.Fabric)
	add(m, "Head", "Brows", Vector3.new(1.0, 0.2, 0.2), cf(0, 0.2, -0.55), C(240, 240, 245), MAT.Fabric)
	-- staff with a glowing orb
	add(m, "Right Arm", "StaffPole", Vector3.new(0.3, 6.4, 0.3), cf(0, -1.0, -0.2, 90, 0, 0), C(110, 80, 55), MAT.Wood)
	local pole = m["Right Arm"]:FindFirstChild("StaffPole")
	local orb = add(m, "Right Arm", "Orb", Vector3.new(1.0, 1.0, 1.0), cf(0, -1.0, -3.6), C(120, 200, 255), MAT.Neon, Enum.PartType.Ball, 0.15)
	glow(orb, C(120, 200, 255), 14)
	emitter(orb, "FxBurst", C(160, 220, 255), 16, 0.5, 0.8)
end

STYLES.QuestGiver_Wilds = function(m)
	local green, leather = C(60, 105, 60), C(110, 80, 50)
	body(m, C(225, 175, 130), green, C(90, 75, 55), leather)
	add(m, "Head", "Hood", Vector3.new(2.25, 1.3, 1.35), cf(0, 0.15, 0.12), green, MAT.Fabric)
	add(m, "Head", "HoodPeak", Vector3.new(1.5, 0.5, 0.6), cf(0, 0.75, -0.5, 25, 0, 0), green, MAT.Fabric)
	add(m, "Head", "Feather", Vector3.new(0.15, 1.2, 0.35), cf(0.9, 0.9, 0.2, 0, 0, -25), C(200, 60, 50), MAT.Fabric)
	add(m, "Torso", "Cloak", Vector3.new(2.15, 2.6, 0.2), cf(0, -0.3, 0.65, 7, 0, 0), green:Lerp(Color3.new(0, 0, 0), 0.15), MAT.Fabric)
	add(m, "Torso", "Strap", Vector3.new(0.25, 2.3, 1.12), cf(0.2, 0, 0, 0, 0, 32), leather, MAT.Leather)
	belt(m, C(80, 55, 35))
	boots(m, leather)
	add(m, "Torso", "Quiver", Vector3.new(0.7, 2.0, 0.7), cf(0.5, 0.6, 0.9, 0, 0, -12), C(120, 85, 55), MAT.Leather)
	for i = 0, 2 do
		add(m, "Torso", "ArrowEnd", Vector3.new(0.12, 0.7, 0.12), cf(0.35 + i * 0.18, 1.9 + i * 0.05, 0.9, 0, 0, -12), C(220, 220, 200), MAT.Fabric)
	end
	-- bow in the left hand
	add(m, "Left Arm", "BowTop", Vector3.new(0.2, 1.8, 0.2), cf(0, -1.0, -0.5, 25, 0, 0), C(120, 80, 45), MAT.Wood)
	add(m, "Left Arm", "BowBottom", Vector3.new(0.2, 1.8, 0.2), cf(0, -1.0, -0.5, -25, 0, 0), C(120, 80, 45), MAT.Wood)
	add(m, "Left Arm", "BowString", Vector3.new(0.05, 3.2, 0.05), cf(0, -1.0, 0.2), C(255, 245, 200), MAT.Neon)
	local grip = add(m, "Left Arm", "BowGrip", Vector3.new(0.3, 0.7, 0.3), cf(0, -1.0, -0.8), C(80, 55, 35), MAT.Leather)
	emitter(grip, "FxBurst", C(180, 255, 160), 14, 0.35, 0.5)
end

STYLES.QuestGiver_Cave = function(m)
	local orange, dark = C(220, 130, 40), C(70, 65, 70)
	body(m, C(215, 165, 125), orange, dark, C(215, 165, 125))
	add(m, "Torso", "Vest", Vector3.new(2.15, 1.8, 1.15), cf(0, 0.1, 0), C(235, 220, 90), MAT.Fabric)
	for i = 0, 1 do
		add(m, "Torso", "ReflectStripe", Vector3.new(2.18, 0.2, 1.18), cf(0, 0.5 - i * 0.7, 0), C(235, 235, 235), MAT.Neon, nil, 0.3)
	end
	belt(m, C(60, 45, 35))
	boots(m, C(60, 55, 55))
	add(m, "Head", "HardHat", Vector3.new(1.5, 0.9, 1.5), cf(0, 0.55, 0), C(240, 200, 40), MAT.Metal, Enum.PartType.Ball)
	add(m, "Head", "HatRim", Vector3.new(1.5, 0.15, 1.7), cf(0, 0.35, -0.1), C(240, 200, 40), MAT.Metal)
	local lamp = add(m, "Head", "HeadLamp", Vector3.new(0.5, 0.4, 0.35), cf(0, 0.55, -0.8), C(255, 245, 190), MAT.Neon)
	glow(lamp, C(255, 235, 170), 18)
	add(m, "Head", "DustBeard", Vector3.new(1.1, 0.5, 0.35), cf(0, -0.3, -0.5), C(95, 85, 80), MAT.Fabric)
	add(m, "Torso", "Pack", Vector3.new(1.7, 1.8, 0.9), cf(0, 0.2, 0.9), C(85, 70, 55), MAT.Leather)
	add(m, "Torso", "Coal", Vector3.new(0.9, 0.7, 0.8), cf(0.3, 1.4, 0.9), C(30, 30, 35), MAT.Slate, Enum.PartType.Ball)
	-- pickaxe
	add(m, "Right Arm", "PickHandle", Vector3.new(0.3, 3.2, 0.3), cf(0, -1.0, -0.4, 90, 0, 0), C(120, 85, 50), MAT.Wood)
	local pick = add(m, "Right Arm", "PickHead", Vector3.new(0.3, 0.35, 2.4), cf(0, -1.0, -1.9, 90, 0, 0), C(170, 175, 190), MAT.Metal)
	emitter(pick, "FxBurst", C(190, 180, 160), 14, 0.5, 0.7)
end

STYLES.QuestGiver_Snow = function(m)
	local parka, fur = C(80, 110, 160), C(245, 248, 252)
	body(m, C(235, 190, 160), parka, C(60, 70, 95), parka)
	add(m, "Torso", "ParkaFront", Vector3.new(2.15, 2.05, 1.15), cf(0, 0, 0), parka, MAT.Fabric)
	add(m, "Torso", "FurCollar", Vector3.new(2.5, 0.6, 1.5), cf(0, 1.05, 0), fur, MAT.Fabric)
	add(m, "Head", "FurHoodTop", Vector3.new(2.3, 0.6, 1.5), cf(0, 0.6, 0.05), fur, MAT.Fabric)
	add(m, "Head", "FurHoodL", Vector3.new(0.4, 1.3, 1.5), cf(-1.05, 0, 0.05), fur, MAT.Fabric)
	add(m, "Head", "FurHoodR", Vector3.new(0.4, 1.3, 1.5), cf(1.05, 0, 0.05), fur, MAT.Fabric)
	add(m, "Head", "FurHoodBack", Vector3.new(2.3, 1.3, 0.4), cf(0, 0, 0.65), fur, MAT.Fabric)
	add(m, "Head", "Goggles", Vector3.new(1.3, 0.3, 0.2), cf(0, 0.1, -0.55), C(40, 45, 60), MAT.Metal)
	add(m, "Head", "Lens", Vector3.new(0.4, 0.28, 0.1), cf(-0.3, 0.1, -0.68), C(130, 210, 255), MAT.Neon)
	add(m, "Head", "Lens", Vector3.new(0.4, 0.28, 0.1), cf(0.3, 0.1, -0.68), C(130, 210, 255), MAT.Neon)
	belt(m, C(70, 50, 40))
	for _, side in ipairs({ "Left Leg", "Right Leg" }) do
		add(m, side, "FurBoot", Vector3.new(1.25, 0.9, 1.3), cf(0, -0.55, -0.05), fur, MAT.Fabric)
	end
	for _, side in ipairs({ "Left Arm", "Right Arm" }) do
		add(m, side, "Mitten", Vector3.new(1.2, 0.6, 1.2), cf(0, -0.7, 0), fur, MAT.Fabric)
	end
	add(m, "Torso", "Pack", Vector3.new(1.6, 1.6, 0.9), cf(0, 0.3, 0.9), C(150, 70, 60), MAT.Fabric)
	add(m, "Torso", "BedRoll", Vector3.new(1.9, 0.7, 0.7), cf(0, 1.35, 0.9), C(80, 100, 120), MAT.Fabric, Enum.PartType.Cylinder)
	-- ice axe
	add(m, "Right Arm", "AxeHandle", Vector3.new(0.3, 3.0, 0.3), cf(0, -1.0, -0.4, 90, 0, 0), C(110, 85, 60), MAT.Wood)
	local pick = add(m, "Right Arm", "AxeHead", Vector3.new(0.3, 0.4, 1.4), cf(0, -1.0, -1.9, 90, 0, 0), C(170, 225, 255), MAT.Ice)
	emitter(add(m, "Head", "BreathPoint", Vector3.new(0.3, 0.3, 0.3), cf(0, -0.3, -0.7), C(255, 255, 255), MAT.SmoothPlastic, nil, 1), "FxBurst", C(240, 250, 255), 6, 0.9, 1.0)
	emitter(pick, "FxBurst", C(190, 235, 255), 12, 0.4, 0.5)
end

STYLES.QuestGiver_Desert = function(m)
	local robe, cloth, gold = C(215, 185, 130), C(240, 232, 210), C(230, 190, 60)
	body(m, C(190, 135, 95), robe, robe, robe)
	add(m, "Torso", "Skirt", Vector3.new(2.3, 1.6, 1.4), cf(0, -1.7, 0), robe, MAT.Fabric)
	add(m, "Torso", "Sash", Vector3.new(2.18, 0.4, 1.18), cf(0, -0.75, 0), C(170, 50, 50), MAT.Fabric)
	add(m, "Torso", "SashTail", Vector3.new(0.4, 1.2, 0.15), cf(0.7, -1.4, -0.65), C(170, 50, 50), MAT.Fabric)
	add(m, "Torso", "Trim", Vector3.new(2.15, 0.2, 1.15), cf(0, 0.95, 0), gold, MAT.Metal)
	for _, side in ipairs({ "Left Arm", "Right Arm" }) do
		add(m, side, "Bangle", Vector3.new(1.15, 0.25, 1.15), cf(0, -0.85, 0), gold, MAT.Metal)
	end
	boots(m, C(130, 95, 60))
	add(m, "Head", "Turban", Vector3.new(1.65, 1.05, 1.65), cf(0, 0.65, 0), cloth, MAT.Fabric, Enum.PartType.Ball)
	add(m, "Head", "TurbanBand", Vector3.new(1.45, 0.3, 1.45), cf(0, 0.4, 0), C(170, 50, 50), MAT.Fabric)
	add(m, "Head", "TurbanGem", Vector3.new(0.3, 0.3, 0.15), cf(0, 0.45, -0.75), C(80, 200, 255), MAT.Neon)
	add(m, "Head", "TurbanTail", Vector3.new(0.5, 1.5, 0.3), cf(0.7, 0.1, 0.8, 0, 0, -10), cloth, MAT.Fabric)
	add(m, "Head", "Scarf", Vector3.new(1.35, 0.55, 1.2), cf(0, -0.3, -0.05), cloth, MAT.Fabric)
	-- scimitar on the right hand
	add(m, "Right Arm", "SwordGrip", Vector3.new(0.3, 0.8, 0.3), cf(0, -1.0, -0.3, 90, 0, 0), C(90, 60, 40), MAT.Leather)
	local blade = add(m, "Right Arm", "Scimitar", Vector3.new(0.12, 0.55, 3.0), cf(0, -1.0, -2.2, 90, 0, 0), C(225, 230, 240), MAT.Metal)
	add(m, "Right Arm", "ScimitarTip", Vector3.new(0.12, 0.45, 0.9), cf(0, -0.7, -3.7, 70, 0, 0), C(225, 230, 240), MAT.Metal)
	emitter(blade, "FxBurst", C(255, 230, 140), 20, 0.4, 0.4)
end

STYLES.QuestGiver_Volcano = function(m)
	local robe, ember, black = C(110, 25, 25), C(255, 130, 40), C(35, 25, 28)
	body(m, C(150, 105, 85), robe, robe, black)
	add(m, "Torso", "Skirt", Vector3.new(2.3, 2.0, 1.4), cf(0, -1.7, 0), robe, MAT.Fabric)
	add(m, "Torso", "SkirtGlow", Vector3.new(2.35, 0.2, 1.45), cf(0, -2.65, 0), ember, MAT.Neon)
	add(m, "Torso", "Sash", Vector3.new(2.15, 0.35, 1.15), cf(0, -0.7, 0), black, MAT.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		add(m, "Torso", "Pauldron", Vector3.new(1.4, 0.8, 1.5), cf(sx * 1.35, 0.9, 0), black, MAT.Metal)
		for i = 0, 2 do
			add(m, "Torso", "EmberSpike", Vector3.new(0.22, 0.9 - i * 0.2, 0.22), cf(sx * (1.15 + i * 0.3), 1.5 + i * 0.05, 0, 0, 0, -sx * (10 + i * 25)), ember, MAT.Neon)
		end
	end
	add(m, "Head", "Mask", Vector3.new(1.35, 1.0, 0.2), cf(0, 0, -0.55), black, MAT.Metal)
	add(m, "Head", "MaskEye", Vector3.new(0.35, 0.18, 0.1), cf(-0.3, 0.12, -0.68), ember, MAT.Neon)
	add(m, "Head", "MaskEye", Vector3.new(0.35, 0.18, 0.1), cf(0.3, 0.12, -0.68), ember, MAT.Neon)
	add(m, "Head", "Cowl", Vector3.new(1.3, 0.6, 1.3), cf(0, 0.6, 0.05), robe, MAT.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		add(m, "Head", "Horn", Vector3.new(0.28, 1.5, 0.28), cf(sx * 0.6, 1.2, 0, 0, 0, -sx * 28), C(235, 215, 190), MAT.Marble)
	end
	add(m, "Torso", "Rune", Vector3.new(0.7, 0.7, 0.1), cf(0, 0.2, -0.58), ember, MAT.Neon)
	-- staff topped with a living flame
	add(m, "Right Arm", "StaffPole", Vector3.new(0.3, 6.2, 0.3), cf(0, -1.0, -0.2, 90, 0, 0), black, MAT.Metal)
	local orb = add(m, "Right Arm", "Orb", Vector3.new(1.0, 1.0, 1.0), cf(0, -1.0, -3.5), ember, MAT.Neon, Enum.PartType.Ball, 0.1)
	glow(orb, ember, 16)
	local fire = Instance.new("Fire")
	fire.Name = "Flame"
	fire.Heat = 6
	fire.Size = 4
	fire.Color = ember
	fire.SecondaryColor = C(255, 60, 20)
	fire.Parent = orb
	emitter(orb, "FxBurst", ember, 22, 0.6, 0.8)
end

STYLES.Gunslinger = function(m)
	local black, coat, tan, red = C(28, 28, 32), C(34, 34, 40), C(190, 170, 130), C(150, 35, 35)
	body(m, C(235, 205, 180), C(235, 232, 225), C(28, 32, 55), coat)
	-- long black duster with a tan waistcoat and a crossing ammo strap
	add(m, "Torso", "Waistcoat", Vector3.new(1.5, 1.9, 1.1), cf(0, 0, -0.04), tan, MAT.Fabric)
	add(m, "Torso", "CoatL", Vector3.new(0.55, 2.05, 1.15), cf(-0.78, 0, 0), coat, MAT.Fabric)
	add(m, "Torso", "CoatR", Vector3.new(0.55, 2.05, 1.15), cf(0.78, 0, 0), coat, MAT.Fabric)
	add(m, "Torso", "CoatTails", Vector3.new(2.1, 2.6, 0.15), cf(0, -1.55, 0.6, 12, 0, 0), coat, MAT.Fabric)
	add(m, "Torso", "Collar", Vector3.new(2.15, 0.35, 1.2), cf(0, 0.95, 0.05), coat, MAT.Fabric)
	add(m, "Torso", "Strap", Vector3.new(0.25, 2.3, 1.12), cf(0.1, 0, 0, 0, 0, -32), C(80, 55, 35), MAT.Leather)
	add(m, "Torso", "Sash", Vector3.new(2.15, 0.45, 1.15), cf(0, -0.85, 0), red, MAT.Fabric)
	add(m, "Torso", "HolsterBelt", Vector3.new(2.2, 0.25, 1.2), cf(0, -1.1, 0, 0, 0, 4), C(80, 55, 35), MAT.Leather)
	add(m, "Left Leg", "Holster", Vector3.new(0.4, 1.0, 0.8), cf(-0.6, 0.4, 0), C(90, 60, 40), MAT.Leather)
	for _, side in ipairs({ "Left Leg", "Right Leg" }) do
		add(m, side, "Boot", Vector3.new(1.12, 0.8, 1.25), cf(0, -0.6, -0.05), C(55, 40, 32), MAT.Leather)
	end
	for _, side in ipairs({ "Left Arm", "Right Arm" }) do
		add(m, side, "Glove", Vector3.new(1.1, 0.6, 1.1), cf(0, -0.7, 0), black, MAT.Leather)
	end
	-- black bandana over the face and a wide hat
	add(m, "Head", "Bandana", Vector3.new(1.3, 0.6, 1.2), cf(0, -0.2, -0.05), black, MAT.Fabric)
	add(m, "Head", "BandanaKnot", Vector3.new(0.4, 0.6, 0.3), cf(0, -0.2, 0.65), black, MAT.Fabric)
	add(m, "Head", "HatBrim", Vector3.new(0.15, 2.9, 2.9), cf(0, 0.62, 0, 0, 0, 90), black, MAT.Fabric, Enum.PartType.Cylinder)
	add(m, "Head", "HatCrown", Vector3.new(1.45, 0.95, 1.45), cf(0, 1.1, 0), black, MAT.Fabric)
	add(m, "Head", "HatBand", Vector3.new(1.5, 0.22, 1.5), cf(0, 0.8, 0), C(120, 90, 60), MAT.Leather)
	add(m, "Head", "Brow", Vector3.new(0.9, 0.12, 0.1), cf(0, 0.28, -0.52), C(40, 35, 30), MAT.Fabric)
	-- revolver in the raised right hand
	add(m, "Right Arm", "GunGrip", Vector3.new(0.3, 0.8, 0.35), cf(0, -1.0, -0.3, 90, 0, 0), C(80, 55, 35), MAT.Wood)
	add(m, "Right Arm", "Frame", Vector3.new(0.3, 0.35, 0.9), cf(0, -0.8, -0.75), C(150, 155, 165), MAT.Metal)
	add(m, "Right Arm", "Cylinder", Vector3.new(0.45, 0.45, 0.55), cf(0, -0.8, -0.5), C(130, 135, 145), MAT.Metal, Enum.PartType.Cylinder)
	add(m, "Right Arm", "Barrel", Vector3.new(0.2, 0.2, 1.9), cf(0, -0.8, -1.6), C(170, 175, 185), MAT.Metal)
	local muzzle = add(m, "Right Arm", "Muzzle", Vector3.new(0.3, 0.3, 0.3), cf(0, -0.8, -2.6), C(255, 220, 150), MAT.Neon, Enum.PartType.Ball, 1)
	emitter(muzzle, "FxBurst", C(255, 210, 120), 22, 0.6, 0.25)
	-- a prompt with a hint about the zone bosses
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Talk"
	pp.ObjectText = "Dead-Eye Dan"
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp.Parent = m:FindFirstChild("HumanoidRootPart")
	local tips = {
		"Five bosses roam the zones. Each drops a pet, and sometimes a mount.",
		"Watch the glowing circles on the ground. They mark where a boss strikes.",
		"Dungeons start at level 5. Bring friends for the big ones.",
		"The Frost Elk and Lava Drake are the fastest mounts out there.",
	}
	local n = 0
	pp.Triggered:Connect(function(player)
		n += 1
		local ok, PDS = pcall(function() return require(script.Parent:WaitForChild("PlayerDataService")) end)
		if ok then PDS.Notify(player, "Dead-Eye Dan: " .. tips[(n - 1) % #tips + 1]) end
	end)
end

-- Role/title lines shown above the head
local TITLES = {
	Trainer = { "Drill Master", C(255, 200, 120) },
	Gunslinger = { "Bounty Hunter", C(255, 120, 110) },
	ShopKeeper = { "Merchant", C(120, 230, 150) },
	WeaponMerchant = { "Blacksmith", C(255, 160, 90) },
	QuestGiver = { "Village Elder", C(150, 200, 255) },
	QuestGiver_Wilds = { "Ranger", C(150, 230, 120) },
	QuestGiver_Cave = { "Miner Foreman", C(255, 210, 90) },
	QuestGiver_Snow = { "Frost Trapper", C(170, 225, 255) },
	QuestGiver_Desert = { "Desert Nomad", C(255, 215, 120) },
	QuestGiver_Volcano = { "Ember Priest", C(255, 140, 70) },
}

local function plate(model, display, color)
	local head = model:FindFirstChild("Head")
	if not head or head:FindFirstChild("NamePlate") then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "NamePlate"
	bb.Size = UDim2.fromOffset(220, 44)
	bb.StudsOffset = Vector3.new(0, 3.4, 0)
	bb.MaxDistance = 70
	bb.AlwaysOnTop = false
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0.5, 0)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 17
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0.3
	title.Text = model:GetAttribute("DisplayName") or (display)
	title.Parent = bb
	local sub = Instance.new("TextLabel")
	sub.Position = UDim2.fromScale(0, 0.5)
	sub.Size = UDim2.new(1, 0, 0.5, 0)
	sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamMedium
	sub.TextSize = 14
	sub.TextColor3 = color
	sub.TextStrokeTransparency = 0.4
	sub.Text = display
	sub.Parent = bb
	bb.Parent = head
end

local function dress(model)
	if model:GetAttribute("Styled") then return end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.RigType ~= Enum.HumanoidRigType.R6 then return end
	model:SetAttribute("Styled", true)
	-- only the root stays anchored so the limbs can be animated through their joints
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.Anchored = false end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	local torso = model:FindFirstChild("Torso")
	if root and torso then
		-- keep the body exactly where it stood: place the root so the joint puts the torso back in its old spot
		local rj = root:FindFirstChild("RootJoint")
		if rj then root.CFrame = torso.CFrame * rj.C1 * rj.C0:Inverse() end
		-- the original NPCs stood sunk into the ground: lift them so the boots rest on the floor (root to feet = 3 studs)
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { model }
		local hit = Workspace:Raycast(root.Position + Vector3.new(0, 25, 0), Vector3.new(0, -60, 0), params)
		if hit then
			root.CFrame = root.CFrame + Vector3.new(0, (hit.Position.Y + 3.05) - root.Position.Y, 0)
		end
	end
	if root then root.Anchored = true end
	local build = STYLES[model.Name]
	if build then
		local ok, err = pcall(build, model)
		if not ok then warn("NPCStyler " .. model.Name .. ": " .. tostring(err)) end
	end
	local t = TITLES[model.Name]
	if t then
		local label = hum.DisplayName ~= "" and hum.DisplayName or model.Name
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		plate(model, t[1], t[2])
		local head = model:FindFirstChild("Head")
		local nameLabel = head and head:FindFirstChild("NamePlate") and head.NamePlate:FindFirstChildOfClass("TextLabel")
		if nameLabel then nameLabel.Text = label end
	end
end

local folder = Workspace:WaitForChild("NPCs", 15)
if folder then
	for _, m in ipairs(folder:GetChildren()) do task.spawn(dress, m) end
	folder.ChildAdded:Connect(function(m) task.wait(0.2) dress(m) end)
end
