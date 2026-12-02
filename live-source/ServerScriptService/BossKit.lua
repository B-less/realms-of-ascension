-- BossKit: character looks + special moves for the zone bosses. Used by EnemyService.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local Defense = require(script.Parent:WaitForChild("DefenseService"))

local Kit = {}
local ctx = {}
function Kit.init(c) ctx = c end

local fxFolder = Workspace:FindFirstChild("BossFx") or Instance.new("Folder")
fxFolder.Name = "BossFx"
fxFolder.Parent = Workspace

local C = Color3.fromRGB
local MAT = Enum.Material

-- ===== LOOK BUILDERS =====
-- Offsets are in units of the boss scale, measured from the torso centre in the rest pose (front is -Z).
local function deco(m, anchor, name, size, off, rot, color, mat, shape, extra)
	local s = m.s
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size * s
	p.Color = color
	p.Material = mat or MAT.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = m.root.CFrame * CFrame.new(off * s) * CFrame.Angles(math.rad(rot and rot.X or 0), math.rad(rot and rot.Y or 0), math.rad(rot and rot.Z or 0))
	if extra and extra.transparency then p.Transparency = extra.transparency end
	p.Parent = m.model
	local w = Instance.new("WeldConstraint")
	w.Part0 = anchor
	w.Part1 = p
	w.Parent = p
	return p
end

-- A part hinged to the torso that the client waves back and forth (wings, tails)
local function hinged(m, parentPart, jointName, hingeOff, size, color, mat, amp, freq, phase, axis, rest)
	local s = m.s
	local p = Instance.new("Part")
	p.Name = jointName
	p.Size = size * s
	p.Color = color
	p.Material = mat or MAT.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local c0 = CFrame.new(hingeOff * s) * (rest or CFrame.new())
	p.CFrame = parentPart.CFrame * c0
	p.Parent = m.model
	local j = Instance.new("Motor6D")
	j.Name = jointName .. "Joint"
	j.Part0 = parentPart
	j.Part1 = p
	j.C0 = c0
	j.C1 = CFrame.new()
	j:SetAttribute("SwayF", freq)
	j:SetAttribute("SwayPhase", phase or 0)
	j:SetAttribute("Sway" .. (axis or "Z"), amp)
	j.Parent = parentPart
	return p
end

local function eyes(m, color, y, spread, z)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.head, "Eye", Vector3.new(0.26, 0.14, 0.1), Vector3.new(sx * (spread or 0.28), y or 1.8, z or -0.66), nil, color, MAT.Neon)
	end
end

local LOOKS = {}

LOOKS.ForestWarden = function(m)
	local bark, moss, leaf = C(84, 58, 34), C(70, 120, 52), C(46, 110, 50)
	deco(m, m.root, "Bark", Vector3.new(2.5, 2.1, 1.4), Vector3.new(0, 0.1, 0), nil, bark, MAT.Wood)
	deco(m, m.root, "Belt", Vector3.new(2.6, 0.35, 1.5), Vector3.new(0, -0.85, 0), nil, C(60, 90, 40), MAT.Grass)
	deco(m, m.root, "Cape", Vector3.new(2.1, 2.9, 0.18), Vector3.new(0, -0.3, 0.64), Vector3.new(8, 0, 0), leaf, MAT.Grass)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.root, "Moss", Vector3.new(1.5, 1.5, 1.5), Vector3.new(sx * 1.35, 0.95, 0), nil, moss, MAT.Grass, Enum.PartType.Ball)
		deco(m, m.head, "Antler", Vector3.new(0.22, 2.0, 0.22), Vector3.new(sx * 0.5, 2.65, 0), Vector3.new(0, 0, -sx * 22), C(190, 170, 130), MAT.Wood)
		deco(m, m.head, "Tine", Vector3.new(0.17, 1.0, 0.17), Vector3.new(sx * 0.95, 2.95, 0), Vector3.new(0, 0, -sx * 60), C(190, 170, 130), MAT.Wood)
		deco(m, m.head, "Tine", Vector3.new(0.17, 0.8, 0.17), Vector3.new(sx * 0.7, 3.3, -0.2), Vector3.new(30, 0, -sx * 20), C(190, 170, 130), MAT.Wood)
		deco(m, m.root, "Vine", Vector3.new(0.3, 2.2, 0.3), Vector3.new(sx * 0.4, 0.1, -0.78), Vector3.new(0, 0, sx * 18), moss, MAT.Grass)
	end
	eyes(m, C(120, 255, 120))
	deco(m, m.ra, "ClubShaft", Vector3.new(0.4, 3.0, 0.4), Vector3.new(1.3, -1.6, -1.45), Vector3.new(75, 0, 0), C(100, 70, 40), MAT.Wood)
	deco(m, m.ra, "ClubHead", Vector3.new(1.2, 1.4, 1.2), Vector3.new(1.3, -1.98, -2.9), Vector3.new(75, 0, 0), C(70, 50, 30), MAT.Wood)
	for i = 0, 3 do
		local a = math.rad(i * 90)
		deco(m, m.ra, "Spike", Vector3.new(0.18, 0.55, 0.18), Vector3.new(1.3 + math.cos(a) * 0.7, -1.98 + math.sin(a) * 0.5, -2.9), Vector3.new(75, 0, 0), C(210, 200, 160), MAT.Slate)
	end
end

LOOKS.SkeletonKing = function(m)
	local bone, steel, cloth = C(225, 215, 185), C(150, 155, 175), C(72, 40, 110)
	for i = 0, 3 do
		deco(m, m.root, "Rib", Vector3.new(2.3, 0.2, 1.2), Vector3.new(0, 0.7 - i * 0.45, -0.1), nil, bone, MAT.Marble)
	end
	deco(m, m.root, "Spine", Vector3.new(0.3, 2.1, 0.3), Vector3.new(0, 0, 0.45), nil, bone, MAT.Marble)
	deco(m, m.root, "Cape", Vector3.new(2.3, 3.0, 0.15), Vector3.new(0, -0.4, 0.7), Vector3.new(6, 0, 0), cloth, MAT.Fabric)
	deco(m, m.root, "CapeTrim", Vector3.new(2.4, 0.2, 0.2), Vector3.new(0, 1.1, 0.62), nil, C(210, 170, 70), MAT.Metal)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.root, "ShoulderSkull", Vector3.new(1.0, 1.0, 1.0), Vector3.new(sx * 1.4, 1.0, 0), nil, bone, MAT.Marble, Enum.PartType.Ball)
		deco(m, m.root, "ShoulderSpike", Vector3.new(0.3, 1.0, 0.3), Vector3.new(sx * 1.55, 1.7, 0), Vector3.new(0, 0, -sx * 25), steel, MAT.Metal)
	end
	deco(m, m.head, "CrownBand", Vector3.new(1.55, 0.3, 1.55), Vector3.new(0, 2.25, 0), nil, C(230, 190, 60), MAT.Metal)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		deco(m, m.head, "CrownSpike", Vector3.new(0.22, 0.75, 0.22), Vector3.new(math.cos(a) * 0.62, 2.7, math.sin(a) * 0.62), nil, C(230, 190, 60), MAT.Metal)
	end
	deco(m, m.head, "CrownGem", Vector3.new(0.3, 0.3, 0.3), Vector3.new(0, 2.5, -0.78), nil, C(170, 90, 255), MAT.Neon, Enum.PartType.Ball)
	eyes(m, C(180, 110, 255), 1.75)
	deco(m, m.ra, "Blade", Vector3.new(0.4, 4.2, 0.12), Vector3.new(1.3, -1.9, -1.4), Vector3.new(70, 0, 0), steel, MAT.Metal)
	deco(m, m.ra, "BladeGlow", Vector3.new(0.12, 4.0, 0.16), Vector3.new(1.3, -1.9, -1.4), Vector3.new(70, 0, 0), C(180, 110, 255), MAT.Neon)
	deco(m, m.ra, "Guard", Vector3.new(1.3, 0.2, 0.25), Vector3.new(1.3, -1.25, -0.3), Vector3.new(70, 0, 0), C(230, 190, 60), MAT.Metal)
	deco(m, m.la, "Shield", Vector3.new(0.25, 2.0, 1.7), Vector3.new(-1.75, -0.7, -0.4), nil, C(60, 55, 80), MAT.Metal)
	deco(m, m.la, "ShieldBoss", Vector3.new(0.3, 0.7, 0.7), Vector3.new(-1.9, -0.7, -0.4), nil, C(180, 110, 255), MAT.Neon, Enum.PartType.Ball)
end

LOOKS.FrostGiant = function(m)
	local ice, fur, hide = C(170, 225, 255), C(240, 245, 250), C(60, 80, 130)
	deco(m, m.root, "Plate", Vector3.new(2.4, 2.0, 1.3), Vector3.new(0, 0.15, 0), nil, hide, MAT.Metal)
	deco(m, m.root, "FurBelt", Vector3.new(2.5, 0.5, 1.4), Vector3.new(0, -0.85, 0), nil, fur, MAT.Fabric)
	deco(m, m.root, "Cloak", Vector3.new(2.7, 2.4, 0.4), Vector3.new(0, 0.3, 0.7), Vector3.new(6, 0, 0), fur, MAT.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.root, "FurShoulder", Vector3.new(1.7, 1.2, 1.7), Vector3.new(sx * 1.4, 1.0, 0), nil, fur, MAT.Fabric, Enum.PartType.Ball)
		for i = 0, 2 do
			deco(m, m.root, "IceSpike", Vector3.new(0.4, 1.5 - i * 0.3, 0.4), Vector3.new(sx * (1.3 + i * 0.35), 1.7 + i * 0.1, 0.1 - i * 0.35), Vector3.new(0, 0, -sx * (15 + i * 20)), ice, MAT.Ice)
		end
		deco(m, m.head, "Horn", Vector3.new(0.3, 1.3, 0.3), Vector3.new(sx * 0.75, 2.2, 0), Vector3.new(0, 0, -sx * 40), C(230, 235, 240), MAT.Marble)
	end
	deco(m, m.head, "Helm", Vector3.new(1.55, 0.7, 1.55), Vector3.new(0, 2.05, 0), nil, hide, MAT.Metal)
	deco(m, m.head, "Beard", Vector3.new(1.1, 1.3, 0.5), Vector3.new(0, 0.95, -0.55), Vector3.new(-12, 0, 0), C(235, 245, 255), MAT.Ice)
	eyes(m, C(120, 220, 255), 1.8)
	deco(m, m.ra, "HammerShaft", Vector3.new(0.4, 3.0, 0.4), Vector3.new(1.3, -1.6, -1.4), Vector3.new(75, 0, 0), C(110, 85, 60), MAT.Wood)
	deco(m, m.ra, "HammerHead", Vector3.new(1.7, 1.5, 2.2), Vector3.new(1.3, -2.0, -2.9), Vector3.new(75, 0, 0), ice, MAT.Ice)
	deco(m, m.ra, "HammerGlow", Vector3.new(1.75, 0.25, 2.25), Vector3.new(1.3, -2.0, -2.9), Vector3.new(75, 0, 0), C(150, 235, 255), MAT.Neon, nil, { transparency = 0.5 })
	-- deep blue frozen body, glowing snowflake and a crown of ice
	m.root.Color = C(30, 55, 130)
	m.head.Color = C(25, 40, 95)
	for _, n in ipairs({ "RightArm", "LeftArm" }) do m.model[n].Color = C(35, 70, 150) end
	for _, n in ipairs({ "RightLeg", "LeftLeg" }) do m.model[n].Color = C(25, 45, 110) end
	deco(m, m.root, "Snowflake", Vector3.new(1.0, 1.0, 0.12), Vector3.new(0, 0.4, -0.72), Vector3.new(0, 0, 45), C(150, 235, 255), MAT.Neon)
	deco(m, m.root, "BeltGem", Vector3.new(0.6, 0.6, 0.2), Vector3.new(0, -0.85, -0.78), Vector3.new(0, 0, 45), C(150, 235, 255), MAT.Neon)
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		deco(m, m.head, "CrownIce", Vector3.new(0.25, 0.9 + (i % 2) * 0.5, 0.25), Vector3.new(math.cos(a) * 0.55, 2.45, math.sin(a) * 0.55), nil, C(170, 230, 255), MAT.Ice)
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _, arm in ipairs({ sx > 0 and m.ra or m.la }) do
			deco(m, arm, "FurCuff", Vector3.new(0.85, 0.7, 0.85), Vector3.new(sx * 1.3, -0.9, 0), nil, fur, MAT.Fabric)
		end
	end
end

LOOKS.Pharaoh = function(m)
	local gold, blue, linen = C(235, 190, 60), C(40, 90, 200), C(235, 225, 195)
	deco(m, m.root, "Collar", Vector3.new(2.7, 0.55, 1.5), Vector3.new(0, 0.9, -0.05), nil, gold, MAT.Metal)
	deco(m, m.root, "CollarGem", Vector3.new(0.5, 0.5, 0.2), Vector3.new(0, 0.7, -0.8), nil, blue, MAT.Neon)
	deco(m, m.root, "Kilt", Vector3.new(2.2, 1.0, 1.2), Vector3.new(0, -1.0, 0), nil, linen, MAT.Fabric)
	for i = 0, 2 do
		deco(m, m.root, "Wrap", Vector3.new(2.05, 0.1, 1.1), Vector3.new(0, 0.2 - i * 0.4, 0), nil, linen, MAT.Fabric)
	end
	deco(m, m.root, "Cape", Vector3.new(2.2, 3.0, 0.15), Vector3.new(0, -0.3, 0.66), Vector3.new(7, 0, 0), blue, MAT.Fabric)
	deco(m, m.head, "NemesTop", Vector3.new(1.55, 0.5, 1.55), Vector3.new(0, 1.95, 0.05), nil, gold, MAT.Metal)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.head, "NemesFlap", Vector3.new(0.55, 2.0, 1.2), Vector3.new(sx * 0.92, 1.1, -0.05), Vector3.new(0, 0, sx * 4), gold, MAT.Metal)
		deco(m, m.head, "NemesStripe", Vector3.new(0.58, 0.2, 1.22), Vector3.new(sx * 0.92, 1.5, -0.05), Vector3.new(0, 0, sx * 4), blue, MAT.Neon)
		deco(m, m.head, "NemesStripe", Vector3.new(0.58, 0.2, 1.22), Vector3.new(sx * 0.92, 0.9, -0.05), Vector3.new(0, 0, sx * 4), blue, MAT.Neon)
	end
	deco(m, m.head, "Cobra", Vector3.new(0.3, 0.7, 0.3), Vector3.new(0, 2.5, -0.65), Vector3.new(-15, 0, 0), C(80, 200, 90), MAT.Neon)
	deco(m, m.head, "FalseBeard", Vector3.new(0.3, 1.0, 0.3), Vector3.new(0, 0.65, -0.7), Vector3.new(-8, 0, 0), blue, MAT.Metal)
	eyes(m, C(255, 230, 90), 1.8)
	deco(m, m.ra, "StaffShaft", Vector3.new(0.3, 5.2, 0.3), Vector3.new(1.3, -0.9, -0.9), Vector3.new(20, 0, 0), gold, MAT.Metal)
	deco(m, m.ra, "AnkhBar", Vector3.new(1.4, 0.3, 0.3), Vector3.new(1.3, 1.8, -1.55), Vector3.new(20, 0, 0), gold, MAT.Metal)
	deco(m, m.ra, "AnkhLoop", Vector3.new(0.8, 0.9, 0.25), Vector3.new(1.3, 2.5, -1.8), Vector3.new(20, 0, 0), C(255, 230, 90), MAT.Neon)
	-- black royal body under the gold and blue regalia
	m.root.Color = C(30, 30, 38)
	m.head.Color = C(20, 20, 26)
	for _, n in ipairs({ "RightArm", "LeftArm" }) do m.model[n].Color = C(30, 30, 38) end
	for _, n in ipairs({ "RightLeg", "LeftLeg" }) do m.model[n].Color = gold end
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, sx > 0 and m.ra or m.la, "Bracer", Vector3.new(0.8, 0.9, 0.8), Vector3.new(sx * 1.3, -0.7, 0), nil, gold, MAT.Metal)
		deco(m, sx > 0 and m.ra or m.la, "ArmBand", Vector3.new(0.75, 0.3, 0.75), Vector3.new(sx * 1.3, 0.5, 0), nil, blue, MAT.Neon)
	end
end

LOOKS.Dragon = function(m)
	local scale, dark, horn, ember = C(150, 25, 25), C(90, 14, 14), C(230, 215, 190), C(255, 140, 30)
	deco(m, m.root, "BellyPlate", Vector3.new(1.7, 2.0, 0.3), Vector3.new(0, 0, -0.62), nil, C(230, 170, 90), MAT.Slate)
	deco(m, m.root, "Core", Vector3.new(0.7, 0.7, 0.3), Vector3.new(0, 0.3, -0.78), nil, ember, MAT.Neon, Enum.PartType.Ball)
	deco(m, m.root, "Armor", Vector3.new(2.4, 2.0, 1.3), Vector3.new(0, 0.1, 0.08), nil, dark, MAT.Metal)
	for i = 0, 4 do
		deco(m, m.root, "BackSpike", Vector3.new(0.3, 0.9 - i * 0.1, 0.3), Vector3.new(0, 0.9 - i * 0.42, 0.85), Vector3.new(25, 0, 0), horn, MAT.Marble)
	end
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.head, "Horn", Vector3.new(0.3, 1.8, 0.3), Vector3.new(sx * 0.5, 2.45, 0.2), Vector3.new(-35, 0, -sx * 20), horn, MAT.Marble)
		deco(m, m.head, "HornTip", Vector3.new(0.2, 0.8, 0.2), Vector3.new(sx * 0.85, 3.15, 0.75), Vector3.new(-65, 0, -sx * 20), horn, MAT.Marble)
		deco(m, m.root, "Pauldron", Vector3.new(1.3, 0.9, 1.5), Vector3.new(sx * 1.4, 1.05, 0), nil, dark, MAT.Metal)
		deco(m, m.root, "PauldronSpike", Vector3.new(0.3, 0.9, 0.3), Vector3.new(sx * 1.6, 1.7, 0), Vector3.new(0, 0, -sx * 25), horn, MAT.Marble)
		deco(m, m.head, "Cheek", Vector3.new(0.25, 0.7, 0.9), Vector3.new(sx * 0.78, 1.6, -0.1), Vector3.new(0, 0, sx * 12), scale, MAT.Slate)
		local arm = sx > 0 and m.ra or m.la
		for c = -1, 1 do
			deco(m, arm, "Claw", Vector3.new(0.15, 0.7, 0.15), Vector3.new(sx * 1.3 + c * 0.2, -1.5, -0.35), Vector3.new(-20, 0, 0), horn, MAT.Marble)
		end
	end
	deco(m, m.head, "Snout", Vector3.new(0.8, 0.5, 0.8), Vector3.new(0, 1.55, -1.0), nil, scale, MAT.Slate)
	deco(m, m.head, "Jaw", Vector3.new(0.7, 0.2, 0.7), Vector3.new(0, 1.3, -0.95), nil, dark, MAT.Slate)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.head, "Fang", Vector3.new(0.1, 0.3, 0.1), Vector3.new(sx * 0.25, 1.15, -1.25), nil, horn, MAT.Marble)
	end
	eyes(m, ember, 1.85, 0.32, -0.64)
	for _, sx in ipairs({ -1, 1 }) do
		local wing = hinged(m, m.root, sx > 0 and "WingR" or "WingL", Vector3.new(sx * 0.6, 0.9, 0.7), Vector3.new(0.4, 0.4, 0.4), dark, MAT.Metal, 0.35 * sx, 2.4, 0, "Z", CFrame.Angles(0, -sx * 0.55, sx * 0.85))
		local function wpart(name, size, off, rot, color, mat, tr)
			local p = Instance.new("Part")
			p.Name = name
			p.Size = size * m.s
			p.Color = color
			p.Material = mat
			p.Transparency = tr or 0
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			p.CFrame = wing.CFrame * CFrame.new(off * m.s) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
			p.Parent = m.model
			local w = Instance.new("WeldConstraint")
			w.Part0 = wing
			w.Part1 = p
			w.Parent = p
		end
		wpart("WingBone", Vector3.new(4.2, 0.25, 0.25), Vector3.new(sx * 2.1, 0.6, 0), Vector3.new(0, 0, sx * 18), dark, MAT.Metal)
		wpart("WingBone", Vector3.new(3.2, 0.2, 0.2), Vector3.new(sx * 1.7, -0.2, 0.9), Vector3.new(0, 25 * sx, sx * -5), dark, MAT.Metal)
		wpart("WingMembrane", Vector3.new(4.2, 0.08, 3.4), Vector3.new(sx * 2.0, 0.1, 1.5), Vector3.new(0, 0, sx * 6), scale, MAT.Neon, 0.3)
	end
	local t1 = hinged(m, m.root, "Tail1", Vector3.new(0, -0.9, 0.6), Vector3.new(0.9, 0.8, 1.8), scale, MAT.Slate, 0.28, 1.6, 0, "Y")
	local t2 = Instance.new("Part")
	t2.Name = "Tail2"
	t2.Size = Vector3.new(0.6, 0.55, 1.8) * m.s
	t2.Color = scale
	t2.Material = MAT.Slate
	t2.CanCollide = false
	t2.CanQuery = false
	t2.CanTouch = false
	t2.Massless = true
	t2.CFrame = t1.CFrame * CFrame.new(0, 0, 1.7 * m.s)
	t2.Parent = m.model
	local j2 = Instance.new("Motor6D")
	j2.Name = "Tail2Joint"
	j2.Part0, j2.Part1 = t1, t2
	j2.C0 = CFrame.new(0, 0, 1.7 * m.s)
	j2.C1 = CFrame.new()
	j2:SetAttribute("SwayF", 1.6)
	j2:SetAttribute("SwayPhase", 0.9)
	j2:SetAttribute("SwayY", 0.4)
	j2.Parent = t1
	local tip = Instance.new("Part")
	tip.Name = "TailTip"
	tip.Shape = Enum.PartType.Ball
	tip.Size = Vector3.new(0.7, 0.7, 0.7) * m.s
	tip.Color = ember
	tip.Material = MAT.Neon
	tip.CanCollide = false
	tip.CanQuery = false
	tip.CanTouch = false
	tip.Massless = true
	tip.CFrame = t2.CFrame * CFrame.new(0, 0, 1.0 * m.s)
	tip.Parent = m.model
	local wt = Instance.new("WeldConstraint")
	wt.Part0, wt.Part1 = t2, tip
	wt.Parent = tip
end

local function tint(m, body, head, limbs)
	m.root.Color = body
	if m.head then m.head.Color = head end
	for _, n in ipairs({ "RightArm", "LeftArm" }) do
		local p = m.model:FindFirstChild(n)
		if p then p.Color = limbs end
	end
	for _, n in ipairs({ "RightLeg", "LeftLeg" }) do
		local p = m.model:FindFirstChild(n)
		if p then p.Color = limbs:Lerp(Color3.new(0, 0, 0), 0.3) end
	end
end

-- Everyday monsters get recognisable faces and gear too
LOOKS.Goblin = function(m)
	local skin, leather = C(110, 170, 70), C(110, 75, 45)
	tint(m, C(100, 70, 45), skin, skin)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.head, "Ear", Vector3.new(0.9, 0.2, 0.5), Vector3.new(sx * 1.0, 1.75, 0), Vector3.new(0, 0, sx * 25), skin, MAT.SmoothPlastic)
		deco(m, m.head, "Eye", Vector3.new(0.25, 0.15, 0.1), Vector3.new(sx * 0.28, 1.8, -0.66), Vector3.new(0, 0, sx * 20), C(255, 50, 40), MAT.Neon)
	end
	deco(m, m.head, "Hood", Vector3.new(1.55, 0.9, 1.5), Vector3.new(0, 2.05, 0.1), nil, leather, MAT.Fabric)
	deco(m, m.head, "Fangs", Vector3.new(0.6, 0.2, 0.1), Vector3.new(0, 1.35, -0.68), nil, C(240, 235, 210), MAT.Marble)
	deco(m, m.root, "Belt", Vector3.new(2.1, 0.3, 1.1), Vector3.new(0, -0.8, 0), nil, C(60, 45, 35), MAT.Leather)
	deco(m, m.root, "Buckle", Vector3.new(0.4, 0.3, 0.1), Vector3.new(0, -0.8, -0.55), nil, C(220, 190, 80), MAT.Metal)
	deco(m, m.ra, "ClubShaft", Vector3.new(0.3, 1.8, 0.3), Vector3.new(1.3, -1.4, -0.7), Vector3.new(60, 0, 0), C(105, 70, 40), MAT.Wood)
	deco(m, m.ra, "ClubHead", Vector3.new(0.7, 0.8, 0.7), Vector3.new(1.3, -1.8, -1.55), Vector3.new(60, 0, 0), C(90, 60, 35), MAT.Wood)
	for i = 0, 3 do
		local a = math.rad(i * 90)
		deco(m, m.ra, "Spike", Vector3.new(0.12, 0.3, 0.12), Vector3.new(1.3 + math.cos(a) * 0.4, -1.8 + math.sin(a) * 0.4, -1.55), Vector3.new(60, 0, 0), C(210, 210, 200), MAT.Metal)
	end
end

LOOKS.GoblinBrute = function(m)
	LOOKS.Goblin(m)
	deco(m, m.root, "Armor", Vector3.new(2.3, 1.4, 1.3), Vector3.new(0, 0.3, 0), nil, C(90, 90, 100), MAT.Metal)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.root, "Pauldron", Vector3.new(1.2, 0.7, 1.3), Vector3.new(sx * 1.35, 0.95, 0), nil, C(80, 80, 90), MAT.Metal)
		deco(m, m.head, "Tusk", Vector3.new(0.18, 0.5, 0.18), Vector3.new(sx * 0.35, 1.25, -0.65), Vector3.new(-20, 0, 0), C(240, 235, 210), MAT.Marble)
	end
end

LOOKS.Boar = function(m)
	local fur, dark = C(120, 70, 40), C(60, 35, 22)
	tint(m, fur, fur, fur)
	deco(m, m.head, "Snout", Vector3.new(0.8, 0.6, 0.7), Vector3.new(0, 1.55, -0.95), nil, C(150, 95, 70), MAT.Fabric)
	for _, sx in ipairs({ -1, 1 }) do
		deco(m, m.head, "Nostril", Vector3.new(0.14, 0.14, 0.06), Vector3.new(sx * 0.2, 1.55, -1.32), nil, C(20, 10, 8), MAT.SmoothPlastic)
		deco(m, m.head, "Tusk", Vector3.new(0.16, 0.7, 0.16), Vector3.new(sx * 0.45, 1.3, -0.95), Vector3.new(-30, 0, sx * 20), C(245, 240, 215), MAT.Marble)
		deco(m, m.head, "Ear", Vector3.new(0.5, 0.6, 0.15), Vector3.new(sx * 0.55, 2.3, 0.0), Vector3.new(0, 0, sx * 25), dark, MAT.Fabric)
		deco(m, m.head, "Eye", Vector3.new(0.2, 0.12, 0.08), Vector3.new(sx * 0.3, 1.85, -0.66), Vector3.new(0, 0, -sx * 20), C(255, 40, 30), MAT.Neon)
	end
	for i = 0, 5 do
		deco(m, m.root, "Mane", Vector3.new(0.3, 0.9 - math.abs(i - 2.5) * 0.1, 0.9), Vector3.new(0, 1.0 + (i < 3 and i * 0.05 or 0.1), 0.5 - i * 0.28), Vector3.new(-20 + i * 8, 0, 0), dark, MAT.Fabric)
	end
	deco(m, m.root, "Back", Vector3.new(2.3, 1.2, 1.6), Vector3.new(0, 0.5, 0.2), nil, fur:Lerp(dark, 0.3), MAT.Fabric)
	deco(m, m.root, "Tail", Vector3.new(0.2, 0.7, 0.2), Vector3.new(0, -0.2, 0.8), Vector3.new(30, 0, 0), dark, MAT.Fabric)
end

LOOKS.Bandit = function(m)
	local cloth, dark = C(150, 55, 55), C(45, 35, 40)
	tint(m, dark, C(215, 170, 130), cloth)
	deco(m, m.head, "Bandana", Vector3.new(1.5, 0.7, 1.5), Vector3.new(0, 1.45, 0), nil, cloth, MAT.Fabric)
	deco(m, m.head, "Mask", Vector3.new(1.3, 0.5, 0.2), Vector3.new(0, 1.4, -0.66), nil, cloth, MAT.Fabric)
	deco(m, m.head, "HatBrim", Vector3.new(2.2, 0.15, 2.2), Vector3.new(0, 2.05, 0), nil, dark, MAT.Fabric)
	deco(m, m.head, "HatTop", Vector3.new(1.3, 0.7, 1.3), Vector3.new(0, 2.4, 0), nil, dark, MAT.Fabric)
	deco(m, m.root, "Bandolier", Vector3.new(0.3, 2.3, 1.1), Vector3.new(0, 0, 0), Vector3.new(0, 0, 30), C(110, 75, 45), MAT.Leather)
	deco(m, m.root, "Cape", Vector3.new(2.0, 2.4, 0.15), Vector3.new(0, -0.1, 0.6), Vector3.new(6, 0, 0), dark, MAT.Fabric)
	deco(m, m.ra, "Blade", Vector3.new(0.18, 2.4, 0.5), Vector3.new(1.3, -1.7, -0.9), Vector3.new(70, 0, 0), C(200, 205, 215), MAT.Metal)
	deco(m, m.ra, "Guard", Vector3.new(0.8, 0.15, 0.2), Vector3.new(1.3, -1.2, -0.55), Vector3.new(70, 0, 0), C(220, 190, 80), MAT.Metal)
end

function Kit.hasLook(enemyType) return LOOKS[enemyType] ~= nil end

function Kit.decorate(enemyType, model, root, head, def)
	local build = LOOKS[enemyType]
	if not build then return end
	local m = { model = model, root = root, head = head, s = def.Scale, ra = model:FindFirstChild("RightArm"), la = model:FindFirstChild("LeftArm") }
	if not m.ra or not m.la then return end
	local ok, err = pcall(build, m)
	if not ok then warn("BossKit look failed for " .. enemyType .. ": " .. tostring(err)) end
end

-- ===== ABILITY TOOLKIT =====
local function targets()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if h and r and h.Health > 0 then list[#list + 1] = { plr = p, hum = h, hrp = r } end
	end
	return list
end

local function alive(m)
	return m.model.Parent and m.st.humanoid.Health > 0
end

local function disc(pos, radius, color, transp)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.3, radius * 2, radius * 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	p.Material = MAT.Neon
	p.Color = color
	p.Transparency = transp
	p.Parent = fxFolder
	return p
end

local function burst(pos, radius, color)
	local b = Instance.new("Part")
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.Shape = Enum.PartType.Ball
	b.Material = MAT.Neon
	b.Color = color
	b.Transparency = 0.35
	b.Size = Vector3.new(2, 2, 2)
	b.CFrame = CFrame.new(pos + Vector3.new(0, 1, 0))
	b.Parent = fxFolder
	TweenService:Create(b, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(radius * 1.8, radius * 1.2, radius * 1.8), Transparency = 1 }):Play()
	Debris:AddItem(b, 0.5)
end

local function hurt(m, pos, radius, minRadius, dmg, kb)
	for _, t in ipairs(targets()) do
		local d = t.hrp.Position - pos
		local flat = Vector3.new(d.X, 0, d.Z)
		if flat.Magnitude <= radius + 1.2 and flat.Magnitude >= (minRadius or 0) and math.abs(d.Y) < 14 then
			Defense.ApplyDamage(t.plr, dmg, m.model, dmg >= m.st.def.Damage * 1.5)
			if kb and kb > 0 then
				local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
				t.hrp.AssemblyLinearVelocity = dir * kb + Vector3.new(0, kb * 0.55, 0)
			end
		end
	end
end

local function telegraph(m, pos, radius, dur, color, dmgMult, kb, minRadius)
	-- Replicate the exact server-side hazard geometry for a detailed client 3D warning.
	m.model:SetAttribute("BossHazardPoint", pos)
	m.model:SetAttribute("BossHazardRadius", radius)
	m.model:SetAttribute("BossHazardDuration", dur)
	m.model:SetAttribute("BossHazardColor", color)
	m.model:SetAttribute("BossHazardInnerRadius", minRadius or 0)
	m.model:SetAttribute("BossHazardSequence", (m.model:GetAttribute("BossHazardSequence") or 0) + 1)
	local base = disc(pos, radius, color, 0.78)
	local inner = disc(pos + Vector3.new(0, 0.05, 0), 0.5, color, 0.45)
	TweenService:Create(inner, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = Vector3.new(0.3, radius * 2, radius * 2) }):Play()
	task.delay(dur, function()
		base:Destroy()
		inner:Destroy()
		burst(pos, radius, color)
		if alive(m) then
			m.model:SetAttribute("AtkT", os.clock())
			hurt(m, pos, radius, minRadius, m.st.def.Damage * dmgMult, kb)
		end
	end)
end

local function shoot(m, origin, dir, speed, range, dmgMult, color, size, pierce)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = MAT.Neon
	p.Color = color
	p.Size = Vector3.new(size, size, size)
	p.Position = origin
	-- Clients animate the flight themselves from these numbers (smooth at any frame rate); the server only
	-- keeps moving the part for hit detection.
	p:SetAttribute("PJ_Origin", origin)
	p:SetAttribute("PJ_Dir", dir)
	p:SetAttribute("PJ_Speed", speed)
	p:SetAttribute("PJ_Range", range)
	p:SetAttribute("PJ_T0", Workspace:GetServerTimeNow())
	CollectionService:AddTag(p, "BossProjectile")
	p.Parent = fxFolder
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 10
	light.Parent = p
	task.spawn(function()
		local traveled, hit = 0, {}
		while traveled < range and p.Parent and alive(m) do
			local dt = task.wait()
			local step = speed * dt
			p.Position += dir * step
			traveled += step
			for _, t in ipairs(targets()) do
				if not hit[t.plr] and (t.hrp.Position - p.Position).Magnitude < size * 0.5 + 2.4 then
					hit[t.plr] = true
					Defense.ApplyDamage(t.plr, m.st.def.Damage * dmgMult, m.model, dmgMult >= 1.5)
					if not pierce then traveled = range end
				end
			end
		end
		burst(p.Position - Vector3.new(0, 1, 0), size * 2, color)
		p:Destroy()
	end)
end

local function say(m, text, color)
	local head = m.model:FindFirstChild("Head")
	if not head then return end
	local old = head:FindFirstChild("CastLabel")
	if old then old:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "CastLabel"
	bb.Size = UDim2.fromOffset(300, 40)
	bb.StudsOffset = Vector3.new(0, 3.2 + m.st.def.Scale, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 160
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextSize = 24
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.2
	l.Text = text
	l.Parent = bb
	bb.Parent = head
	Debris:AddItem(bb, 1.8)
end

local function begin(m, name, dur, color, tgt)
	local root = m.st.root
	if tgt then
		local p = tgt.hrp.Position
		root.CFrame = CFrame.lookAt(root.Position, Vector3.new(p.X, root.Position.Y, p.Z))
	end
	m.model:SetAttribute("CastKind", name)
	m.model:SetAttribute("CastDur", dur)
	m.model:SetAttribute("BossCastColor", color)
	m.model:SetAttribute("BossCastStarted", os.clock())
	m.model:SetAttribute("Cast", (m.model:GetAttribute("Cast") or 0) + 1)
	say(m, name .. "!", color)
end

local function groundOf(m)
	return m.st.root.Position - Vector3.new(0, m.st.def.Scale * 2 + 0.2, 0)
end

local function summon(m, enemyType, count, radius)
	if not ctx.spawn or not ctx.hasEnemy(enemyType) then return end
	m.st.adds = m.st.adds or {}
	for i = #m.st.adds, 1, -1 do
		local a = m.st.adds[i]
		if not a.Parent then table.remove(m.st.adds, i) end
	end
	for _ = 1, count do
		if #m.st.adds >= 5 then break end
		local ang = math.random() * math.pi * 2
		local pos = groundOf(m) + Vector3.new(math.cos(ang) * radius, 0, math.sin(ang) * radius)
		local e = ctx.spawn(enemyType, pos)
		if e then
			table.insert(m.st.adds, e)
			burst(pos, 5, C(200, 200, 200))
		end
	end
end

local function fan(m, count, spread, speed, range, dmgMult, color, size, tgt)
	local root = m.st.root
	local origin = root.Position + root.CFrame.LookVector * 3 + Vector3.new(0, m.st.def.Scale * 0.8, 0)
	local aim = (tgt and tgt.hrp.Position or (origin + root.CFrame.LookVector * 20)) - origin
	local base = CFrame.lookAt(origin, origin + Vector3.new(aim.X, 0, aim.Z))
	for i = 1, count do
		local a = count == 1 and 0 or (-spread + (i - 1) * (2 * spread / (count - 1)))
		local dir = (base * CFrame.Angles(0, math.rad(a), 0)).LookVector
		shoot(m, origin, dir, speed, range, dmgMult, color, size)
	end
end

local function breath(m, range, halfAngle, pulses, gap, dmgMult, color)
	local head = m.model:FindFirstChild("Head")
	local emitter
	if head then
		local att = Instance.new("Attachment")
		att.Name = "BreathPoint"
		att.Position = Vector3.new(0, 0, -m.st.def.Scale * 0.5)
		att.Parent = head
		emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(color, color:Lerp(Color3.new(1, 1, 1), 0.4))
		emitter.Rate = 260
		emitter.Lifetime = NumberRange.new(0.5, 0.8)
		emitter.Speed = NumberRange.new(range * 0.9, range * 1.2)
		emitter.SpreadAngle = Vector2.new(halfAngle * 0.8, halfAngle * 0.8)
		emitter.EmissionDirection = Enum.NormalId.Front
		emitter.LightEmission = 1
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
		emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		emitter.Parent = att
		Debris:AddItem(att, pulses * gap + 0.6)
	end
	for _ = 1, pulses do
		if not alive(m) then break end
		local root = m.st.root
		local fwd = root.CFrame.LookVector
		for _, t in ipairs(targets()) do
			local d = t.hrp.Position - root.Position
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude <= range and flat.Magnitude > 0.1 and flat.Unit:Dot(fwd) > math.cos(math.rad(halfAngle)) then
				t.hum:TakeDamage(m.st.def.Damage * dmgMult)
			end
		end
		task.wait(gap)
	end
	if emitter then emitter.Enabled = false end
end

local LEAP_HEIGHT = 22
local function leap(m, dest, dur)
	local root = m.st.root
	local start = root.CFrame
	local h = dest + Vector3.new(0, m.st.def.Scale * 2 + 0.2, 0)
	local goal = CFrame.lookAt(h, h + start.LookVector)
	root.Anchored = true
	-- clients draw the arc themselves from these numbers (smooth); same formula as the server loop below
	root:SetAttribute("LeapFrom", start.Position)
	root:SetAttribute("LeapTo", goal.Position)
	root:SetAttribute("LeapLook", start.LookVector)
	root:SetAttribute("LeapDur", dur)
	root:SetAttribute("LeapHeight", LEAP_HEIGHT)
	root:SetAttribute("LeapT0", Workspace:GetServerTimeNow())
	CollectionService:AddTag(root, "BossLeaper")
	local t0 = os.clock()
	while os.clock() - t0 < dur and alive(m) do
		local a = (os.clock() - t0) / dur
		-- ballistic parabola: peak at the midpoint, constant horizontal speed
		local pos = start.Position:Lerp(goal.Position, a) + Vector3.new(0, 4 * a * (1 - a) * LEAP_HEIGHT, 0)
		root.CFrame = CFrame.lookAt(pos, pos + start.LookVector)
		task.wait()
	end
	CollectionService:RemoveTag(root, "BossLeaper")
	if root.Parent then
		root.CFrame = goal
		root.Anchored = false
	end
end

local function meteor(m, pos, delay, radius, color, dmgMult)
	local rock = Instance.new("Part")
	rock.Shape = Enum.PartType.Ball
	rock.Anchored = true
	rock.CanCollide = false
	rock.CanQuery = false
	rock.CanTouch = false
	rock.Material = MAT.Neon
	rock.Color = color
	rock.Size = Vector3.new(radius * 0.9, radius * 0.9, radius * 0.9)
	rock.Position = pos + Vector3.new(0, 70, 0)
	rock:SetAttribute("MT_From", pos + Vector3.new(0, 70, 0))
	rock:SetAttribute("MT_To", pos + Vector3.new(0, 1, 0))
	rock:SetAttribute("MT_Dur", delay)
	rock:SetAttribute("MT_T0", Workspace:GetServerTimeNow())
	CollectionService:AddTag(rock, "BossMeteor")
	rock.Parent = fxFolder
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 18
	light.Parent = rock
	TweenService:Create(rock, TweenInfo.new(delay, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = pos + Vector3.new(0, 1, 0) }):Play()
	Debris:AddItem(rock, delay + 0.05)
	telegraph(m, pos, radius, delay, color, dmgMult, 45)
end

local function rand(m, tgt, spread)
	local c = tgt and tgt.hrp.Position or m.st.root.Position
	local ang, r = math.random() * math.pi * 2, math.sqrt(math.random()) * spread
	return Vector3.new(c.X + math.cos(ang) * r, c.Y - 2.9, c.Z + math.sin(ang) * r)
end

-- ===== THE MOVES =====
-- total = seconds the boss stands still, cd = rest before the next move
local ABIL = {}

ABIL.ForestWarden = {
	{ name = "Root Slam", total = 1.9, cd = 4, run = function(m, tgt)
		begin(m, "Root Slam", 1.3, C(110, 230, 110), tgt)
		telegraph(m, groundOf(m), 17, 1.3, C(110, 230, 110), 1.1, 50)
		task.delay(1.5, function() if alive(m) then telegraph(m, groundOf(m), 30, 0.7, C(80, 190, 80), 0.6, 35, 17) end end)
	end },
	{ name = "Thorn Volley", total = 1.4, cd = 3.5, run = function(m, tgt)
		begin(m, "Thorn Volley", 0.9, C(150, 230, 90), tgt)
		task.wait(0.9)
		if alive(m) then fan(m, 5, 24, 75, 80, 0.7, C(150, 230, 90), 1.4, tgt) end
	end },
	{ name = "Call of the Wild", total = 1.6, cd = 12, run = function(m, tgt)
		begin(m, "Call of the Wild", 1.2, C(200, 255, 200), tgt)
		task.wait(1.2)
		if alive(m) then summon(m, "ForestWolf", 2, 10) end
	end },
}

ABIL.SkeletonKing = {
	{ name = "Bone Spears", total = 1.4, cd = 3.5, run = function(m, tgt)
		begin(m, "Bone Spears", 0.9, C(235, 230, 200), tgt)
		task.wait(0.9)
		if alive(m) then fan(m, 7, 30, 85, 85, 0.6, C(235, 230, 200), 1.3, tgt) end
	end },
	{ name = "Soul Nova", total = 2.2, cd = 4, run = function(m, tgt)
		begin(m, "Soul Nova", 1.6, C(180, 110, 255), tgt)
		telegraph(m, groundOf(m), 25, 1.6, C(180, 110, 255), 1.2, 55)
	end },
	{ name = "Raise Dead", total = 1.8, cd = 14, run = function(m, tgt)
		begin(m, "Raise Dead", 1.3, C(150, 255, 190), tgt)
		task.wait(1.3)
		if alive(m) then summon(m, "Skeleton", 3, 12) end
	end },
}

ABIL.FrostGiant = {
	{ name = "Ice Quake", total = 2.4, cd = 4, run = function(m, tgt)
		begin(m, "Ice Quake", 1.2, C(150, 225, 255), tgt)
		telegraph(m, groundOf(m), 16, 1.2, C(150, 225, 255), 1.1, 55)
		task.delay(1.3, function() if alive(m) then telegraph(m, groundOf(m), 32, 0.9, C(110, 190, 240), 0.9, 40, 16) end end)
	end },
	{ name = "Hammer Leap", total = 2.6, cd = 5, run = function(m, tgt)
		begin(m, "Hammer Leap", 1.0, C(255, 255, 255), tgt)
		local dest = Vector3.new(tgt.hrp.Position.X, tgt.hrp.Position.Y - 2.9, tgt.hrp.Position.Z)
		telegraph(m, dest, 15, 1.6, C(255, 120, 120), 1.5, 60)
		task.wait(0.7)
		if alive(m) then leap(m, dest, 0.9) end
	end },
	{ name = "Frost Breath", total = 2.4, cd = 4.5, run = function(m, tgt)
		begin(m, "Frost Breath", 0.7, C(170, 235, 255), tgt)
		task.wait(0.7)
		if alive(m) then breath(m, 40, 30, 8, 0.18, 0.45, C(170, 235, 255)) end
	end },
}

ABIL.Pharaoh = {
	{ name = "Sand Burst", total = 2.2, cd = 3.5, run = function(m, tgt)
		begin(m, "Sand Burst", 0.8, C(255, 220, 110), tgt)
		for i = 1, 4 do
			if not alive(m) then break end
			telegraph(m, rand(m, tgt, i == 1 and 0 or 18), 10, 1.0, C(255, 210, 90), 1.0, 40)
			task.wait(0.35)
		end
	end },
	{ name = "Scarab Swarm", total = 1.8, cd = 13, run = function(m, tgt)
		begin(m, "Scarab Swarm", 1.3, C(120, 255, 170), tgt)
		task.wait(1.3)
		if alive(m) then summon(m, "Scorpion", 3, 11) end
	end },
	{ name = "Curse Beam", total = 2.0, cd = 4, run = function(m, tgt)
		begin(m, "Curse Beam", 1.1, C(255, 230, 90), tgt)
		local root = m.st.root
		local aimCF = CFrame.lookAt(root.Position, Vector3.new(tgt.hrp.Position.X, root.Position.Y, tgt.hrp.Position.Z))
		local warn = Instance.new("Part")
		warn.Anchored = true
		warn.CanCollide = false
		warn.CanQuery = false
		warn.CanTouch = false
		warn.Material = MAT.Neon
		warn.Color = C(255, 230, 90)
		warn.Transparency = 0.7
		warn.Size = Vector3.new(4, 0.3, 95)
		warn.CFrame = aimCF * CFrame.new(0, -m.st.def.Scale * 2 + 0.4, -48)
		warn.Parent = fxFolder
		Debris:AddItem(warn, 1.1)
		task.wait(1.1)
		if alive(m) then
			local origin = root.Position + aimCF.LookVector * 4 + Vector3.new(0, m.st.def.Scale * 0.8, 0)
			shoot(m, origin, aimCF.LookVector, 170, 95, 1.3, C(255, 230, 90), 3, true)
		end
	end },
}

ABIL.Dragon = {
	{ name = "Fire Breath", total = 2.8, cd = 3.5, run = function(m, tgt)
		begin(m, "Fire Breath", 0.8, C(255, 150, 40), tgt)
		task.wait(0.8)
		if alive(m) then breath(m, 46, 32, 9, 0.18, 0.5, C(255, 140, 30)) end
	end },
	{ name = "Meteor Rain", total = 2.2, cd = 5, run = function(m, tgt)
		begin(m, "Meteor Rain", 1.0, C(255, 110, 40), tgt)
		task.wait(0.8)
		for i = 1, 8 do
			if not alive(m) then break end
			local live = targets()
			local pick = #live > 0 and live[math.random(1, #live)] or tgt
			meteor(m, rand(m, pick, i <= 2 and 2 or 24), 1.3, 9, C(255, 110, 40), 1.1)
			task.wait(0.18)
		end
	end },
	{ name = "Tail Sweep", total = 1.6, cd = 3, run = function(m, tgt)
		begin(m, "Tail Sweep", 0.9, C(255, 200, 120), tgt)
		telegraph(m, groundOf(m), 24, 0.9, C(255, 180, 90), 1.0, 75)
	end },
	{ name = "Ember Brood", total = 1.8, cd = 16, run = function(m, tgt)
		begin(m, "Ember Brood", 1.3, C(255, 200, 100), tgt)
		task.wait(1.3)
		if alive(m) then summon(m, "FireImp", 3, 12) end
	end },
}

function Kit.hasMoves(enemyType) return ABIL[enemyType] ~= nil end

-- Called from the AI loop. Returns true while the boss is busy casting (it should stand still).
function Kit.tick(model, st, target, dist, now)
	local list = ABIL[model.Name]
	if not list then return false end
	if st.castUntil and now < st.castUntil then return true end
	st.nextAbil = st.nextAbil or (now + 3)
	if not target or dist > 65 or now < st.nextAbil then return false end
	local hum = st.humanoid
	if not st.enraged and hum.Health < hum.MaxHealth * 0.35 then
		st.enraged = true
		model:SetAttribute("Enraged", true)
		say({ model = model, st = st }, "ENRAGED!", C(255, 70, 70))
		hum.WalkSpeed = st.def.Speed * 1.3
		st.def = setmetatable({ Speed = st.def.Speed * 1.3, Damage = st.def.Damage * 1.15 }, { __index = st.def })
	end
	local pick
	repeat
		pick = list[math.random(1, #list)]
	until #list == 1 or pick ~= st.lastAbil
	st.lastAbil = pick
	st.castUntil = now + pick.total
	st.nextAbil = now + pick.total + pick.cd * (st.enraged and 0.6 or 1)
	local m = { model = model, st = st }
	task.spawn(function()
		local ok, err = pcall(pick.run, m, target)
		if not ok then warn("BossKit " .. pick.name .. ": " .. tostring(err)) end
	end)
	return true
end

return Kit
