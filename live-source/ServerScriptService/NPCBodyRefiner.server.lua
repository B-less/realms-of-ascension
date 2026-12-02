-- NPCBodyRefiner: replaces the boxy R6 look of every NPC with rounded, tapered anatomy.
--
-- The R6 limbs stay in place as an invisible skeleton, so every existing animation (NPCLife poses, signature
-- moves, idle sway) and every accessory welded by NPCStyler keeps working. Shaped parts are welded on top:
--   torso  : chest, waist and pelvis ellipsoids, shoulder caps, neck
--   arms   : upper arm, elbow, forearm taper, hand
--   legs   : thigh, knee, calf taper, shoe
--   head   : ears (face decal untouched)
-- Each NPC gets a small deterministic build variation (shoulder width, bulk, height of the chest) from its name
-- so a village does not look like one body copied ten times.
-- Idempotent (BodyRefined attribute). NPCs wearing a Shirt/Pants texture keep their limbs visible and only get
-- joint caps, so a textured outfit is never hidden.
local Workspace = game:GetService("Workspace")

local function hash01(str, salt)
	local h = salt or 7
	for i = 1, #str do
		h = (h * 31 + string.byte(str, i)) % 100003
	end
	return (h % 1000) / 1000
end

local function blob(anchor, name, size, offset, color, material)
	if size.X <= 0.02 or size.Y <= 0.02 or size.Z <= 0.02 then return end
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = anchor.CFrame * offset
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	p.Parent = anchor.Parent
	local w = Instance.new("WeldConstraint")
	w.Part0 = anchor
	w.Part1 = p
	w.Parent = p
	return p
end

local function refine(model)
	if not model:IsA("Model") or model:GetAttribute("BodyRefined") then return end
	local torso = model:FindFirstChild("Torso")
	local head = model:FindFirstChild("Head")
	local lArm, rArm = model:FindFirstChild("Left Arm"), model:FindFirstChild("Right Arm")
	local lLeg, rLeg = model:FindFirstChild("Left Leg"), model:FindFirstChild("Right Leg")
	if not (torso and head and lArm and rArm and lLeg and rLeg) then return end -- not an R6 body
	model:SetAttribute("BodyRefined", true)

	local clothed = model:FindFirstChildOfClass("Shirt") ~= nil or model:FindFirstChildOfClass("Pants") ~= nil
	local skin = head.Color
	local hasBoots = model:FindFirstChild("Boot", true) ~= nil

	-- individual build from the name: broad / slim, deep / shallow chest
	local broad = 0.94 + hash01(model.Name, 3) * 0.16
	local bulk = 0.92 + hash01(model.Name, 11) * 0.18
	local CF = CFrame.new

	-- ===== torso =====
	local tc, tm = torso.Color, torso.Material
	if not clothed then
		blob(torso, "ChestShape", Vector3.new(1.95 * broad, 1.3, 1.08 * bulk), CF(0, 0.46, 0), tc, tm)
		blob(torso, "WaistShape", Vector3.new(1.5 * broad, 1.15, 0.86 * bulk), CF(0, -0.42, 0), tc, tm)
		blob(torso, "PelvisShape", Vector3.new(1.72 * broad, 0.8, 0.96 * bulk), CF(0, -0.86, 0), tc, tm)
	end
	blob(torso, "NeckShape", Vector3.new(0.58, 0.6, 0.58), CF(0, 1.12, 0), skin, Enum.Material.SmoothPlastic)
	for _, sx in ipairs({ -1, 1 }) do
		local arm = (sx < 0) and lArm or rArm
		blob(torso, "ShoulderCap", Vector3.new(1.18, 1.1, 1.12), CF(sx * 1.32 * broad, 0.72, 0), arm.Color, arm.Material)
	end

	-- ===== arms =====
	for _, arm in ipairs({ lArm, rArm }) do
		local ac, am = arm.Color, arm.Material
		if not clothed then
			blob(arm, "UpperArmShape", Vector3.new(0.94, 1.3, 0.92), CF(0, 0.36, 0), ac, am)
			blob(arm, "ElbowShape", Vector3.new(0.8, 0.7, 0.8), CF(0, -0.1, 0), ac, am)
			blob(arm, "ForearmShape", Vector3.new(0.82, 1.15, 0.82), CF(0, -0.52, 0), ac, am)
		end
		blob(arm, "HandShape", Vector3.new(0.72, 0.62, 0.8), CF(0, -1.06, 0), skin, Enum.Material.SmoothPlastic)
	end

	-- ===== legs =====
	for _, leg in ipairs({ lLeg, rLeg }) do
		local lc, lm = leg.Color, leg.Material
		if not clothed then
			blob(leg, "ThighShape", Vector3.new(1.0, 1.35, 1.06), CF(0, 0.4, 0), lc, lm)
			blob(leg, "CalfShape", Vector3.new(0.84, 1.15, 0.9), CF(0, -0.43, 0.04), lc, lm)
		end
		blob(leg, "KneeShape", Vector3.new(0.84, 0.62, 0.86), CF(0, -0.02, -0.02), lc, lm)
		if not hasBoots then
			blob(leg, "ShoeShape", Vector3.new(0.92, 0.42, 1.34), CF(0, -0.79, -0.18), Color3.fromRGB(60, 45, 36), Enum.Material.Leather)
		end
	end

	-- ===== head =====
	for _, sx in ipairs({ -1, 1 }) do
		blob(head, "EarShape", Vector3.new(0.18, 0.4, 0.3), CF(sx * 0.66, -0.02, 0.04), skin, Enum.Material.SmoothPlastic)
	end

	-- hide the box skeleton last, so a failed build above never leaves an invisible NPC
	if not clothed then
		for _, p in ipairs({ torso, lArm, rArm, lLeg, rLeg }) do
			p.Transparency = 1
			for _, d in ipairs(p:GetChildren()) do
				if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1 end
			end
		end
	end
end

local function watch(folder)
	for _, m in ipairs(folder:GetChildren()) do
		task.delay(2.5, function() pcall(refine, m) end) -- after NPCStyler and the visual forge have dressed them
	end
	folder.ChildAdded:Connect(function(m)
		task.delay(2.5, function() pcall(refine, m) end)
	end)
end

task.spawn(function()
	local npcs = Workspace:WaitForChild("NPCs", 30)
	if npcs then watch(npcs) end
end)
task.spawn(function()
	local world = Workspace:WaitForChild("AscensionFull3DWorld", 30)
	local grand = world and world:WaitForChild("GrandAscensionV2", 30)
	local guides = grand and grand:WaitForChild("PortalGuideNPCs", 30)
	if guides then watch(guides) end
end)
print("[Ascension] NPC body refiner ready (rounded anatomy over the R6 skeleton)")
