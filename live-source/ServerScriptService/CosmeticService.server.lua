-- Applies your saved avatar choices: custom colours, body size, hats, capes and auras.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))

local stash = setmetatable({}, { __mode = "k" }) -- the original outfit, so "use my outfit" can restore it

local function part(name, size, color, mat, shape)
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

local function addLight(p, color, range)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = 1
	l.Parent = p
end

local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- turns a cylinder upright

-- every hat is a list of { name, size, offset-from-head-centre, color, material, shape }
local function hatParts(id, c)
	local gold = Color3.fromRGB(255, 205, 70)
	if id == "TopHat" then
		return {
			{ "Brim", Vector3.new(0.2, 2.6, 2.6), CFrame.new(0, 0.7, 0) * FLAT, c, nil, CYL },
			{ "Crown", Vector3.new(1.7, 1.7, 1.7), CFrame.new(0, 1.55, 0) * FLAT, c, nil, CYL },
			{ "Band", Vector3.new(0.35, 1.75, 1.75), CFrame.new(0, 0.95, 0) * FLAT, Color3.fromRGB(190, 40, 50), nil, CYL },
		}
	elseif id == "WizardHat" then
		return {
			{ "Brim", Vector3.new(0.15, 3, 3), CFrame.new(0, 0.65, 0) * FLAT, c, nil, CYL },
			{ "Cone1", Vector3.new(0.9, 2.0, 2.0), CFrame.new(0, 1.15, 0) * FLAT, c, nil, CYL },
			{ "Cone2", Vector3.new(0.9, 1.4, 1.4), CFrame.new(0, 2.0, 0) * FLAT, c, nil, CYL },
			{ "Cone3", Vector3.new(0.9, 0.8, 0.8), CFrame.new(0, 2.85, 0) * FLAT, c, nil, CYL },
			{ "Star", Vector3.new(0.45, 0.45, 0.45), CFrame.new(0, 3.5, 0), gold, Enum.Material.Neon, BALL },
		}
	elseif id == "Horns" then
		local list = {}
		for _, s in ipairs({ -1, 1 }) do
			table.insert(list, { "HornBase" .. s, Vector3.new(0.9, 0.5, 0.5), CFrame.new(s * 0.5, 0.75, 0) * CFrame.Angles(0, 0, s * 0.45) * FLAT, c, nil, CYL })
			table.insert(list, { "HornTip" .. s, Vector3.new(0.8, 0.28, 0.28), CFrame.new(s * 0.78, 1.4, 0) * CFrame.Angles(0, 0, s * 0.8) * FLAT, c, nil, CYL })
		end
		return list
	elseif id == "Crown" then
		local list = { { "Ring", Vector3.new(0.5, 1.5, 1.5), CFrame.new(0, 0.8, 0) * FLAT, c, Enum.Material.Metal, CYL } }
		for k = 1, 5 do
			local a = k / 5 * math.pi * 2
			table.insert(list, { "Spike" .. k, Vector3.new(0.3, 0.7, 0.3), CFrame.new(math.cos(a) * 0.65, 1.3, math.sin(a) * 0.65), c, Enum.Material.Metal, nil })
		end
		table.insert(list, { "Jewel", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.8, -0.78), Color3.fromRGB(230, 60, 80), Enum.Material.Neon, BALL })
		return list
	elseif id == "Halo" then
		return { { "Ring", Vector3.new(0.12, 2.2, 2.2), CFrame.new(0, 1.5, 0) * FLAT, c, Enum.Material.Neon, CYL } }
	end
	return {}
end

local function buildHat(char, id)
	local def = Config.CosmeticById.Hat[id]
	local head = char:FindFirstChild("Head")
	if not def or not head then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Cosmetic_Hat"
	for _, d in ipairs(hatParts(id, def.Color)) do
		local p = part(d[1], d[2], d[4], d[5], d[6])
		p.CFrame = head.CFrame * d[3]
		p.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = p
		w.Parent = p
		if p.Material == Enum.Material.Neon then
			addLight(p, p.Color, 8)
		end
	end
	model.Parent = char
end

local function buildCape(char, id)
	local def = Config.CosmeticById.Cape[id]
	local torso = char:FindFirstChild("UpperTorso")
	if not def or not torso then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Cosmetic_Cape"
	local cape = part("Cape", Vector3.new(2.1, 3.8, 0.16), def.Color, Enum.Material.Fabric)
	local c0 = CFrame.new(0, -1.35, 0.7) * CFrame.Angles(math.rad(-7), 0, 0)
	cape.CFrame = torso.CFrame * c0
	cape.Parent = model
	local trim = part("Trim", Vector3.new(2.15, 0.2, 0.2), id == "GoldCape" and Color3.fromRGB(255, 240, 160) or def.Color:Lerp(Color3.new(1, 1, 1), 0.4), id == "GoldCape" and Enum.Material.Neon or Enum.Material.Fabric)
	trim.CFrame = cape.CFrame * CFrame.new(0, -1.85, 0)
	trim.Parent = model
	for _, p in ipairs({ cape, trim }) do
		local w = Instance.new("Weld")
		w.Part0 = torso
		w.Part1 = p
		w.C0 = torso.CFrame:ToObjectSpace(p.CFrame)
		w.Parent = p
	end
	model.Parent = char
end

local function buildAura(char, id)
	local def = Config.CosmeticById.Aura[id]
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not def or not hrp then
		return
	end
	local holder = Instance.new("Attachment")
	holder.Name = "Cosmetic_Aura"
	holder.Position = Vector3.new(0, -2.5, 0)
	holder.Parent = hrp
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(def.Color)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.5, 0)
	e.Lifetime = NumberRange.new(1, 1.7)
	e.Rate = 22
	e.Speed = NumberRange.new(0.5, 2)
	e.SpreadAngle = Vector2.new(35, 35)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, 1.5, 0)
	e.Transparency = NumberSequence.new(0.2, 1)
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = holder
	local l = Instance.new("PointLight")
	l.Color = def.Color
	l.Range = 10
	l.Brightness = 0.8
	l.Parent = hrp
	l.Name = "Cosmetic_AuraLight"
end

local function clearCosmetics(char)
	for _, name in ipairs({ "Cosmetic_Hat", "Cosmetic_Cape" }) do
		local o = char:FindFirstChild(name)
		if o then
			o:Destroy()
		end
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then
		local a = hrp:FindFirstChild("Cosmetic_Aura")
		if a then a:Destroy() end
		local l = hrp:FindFirstChild("Cosmetic_AuraLight")
		if l then l:Destroy() end
	end
end

local SCALE_VALUES = { "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" }

local function apply(player)
	local char = player.Character
	local data = PDS.Get(player)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not char or not data or not hum then
		return
	end
	local av = data.Avatar
	clearCosmetics(char)

	local bc = char:FindFirstChildOfClass("BodyColors")
	local saved = stash[char]
	if av.Custom and bc then
		if not saved then
			saved = { items = {}, body = bc:Clone() }
			stash[char] = saved
			for _, class in ipairs({ "Shirt", "Pants", "ShirtGraphic" }) do
				local inst = char:FindFirstChildOfClass(class)
				if inst then
					saved.items[class] = inst:Clone()
					inst:Destroy()
				end
			end
		end
		local skin = Config.SkinTones[av.SkinIdx] or Config.SkinTones[1]
		local shirt = av.ShirtIdx > 0 and Config.OutfitColors[av.ShirtIdx] and Config.OutfitColors[av.ShirtIdx].Color or skin
		local pants = av.PantsIdx > 0 and Config.OutfitColors[av.PantsIdx] and Config.OutfitColors[av.PantsIdx].Color or skin
		bc.HeadColor3 = skin
		bc.LeftArmColor3 = skin
		bc.RightArmColor3 = skin
		bc.TorsoColor3 = shirt
		bc.LeftLegColor3 = pants
		bc.RightLegColor3 = pants
		local sc = math.clamp(av.Scale, Config.AvatarScale.Min, Config.AvatarScale.Max)
		for _, name in ipairs(SCALE_VALUES) do
			local v = hum:FindFirstChild(name)
			if v then
				v.Value = name == "HeadScale" and 1 or sc
			end
		end
	elseif saved then
		-- back to the player's own Roblox outfit
		for _, inst in pairs(saved.items) do
			inst.Parent = char
		end
		if bc then
			for _, prop in ipairs({ "HeadColor3", "LeftArmColor3", "RightArmColor3", "TorsoColor3", "LeftLegColor3", "RightLegColor3" }) do
				bc[prop] = saved.body[prop]
			end
		end
		for _, name in ipairs(SCALE_VALUES) do
			local v = hum:FindFirstChild(name)
			if v then
				v.Value = 1
			end
		end
		stash[char] = nil
	end

	local owned = data.OwnedCosmetics
	if av.Hat ~= "" and owned[av.Hat] then buildHat(char, av.Hat) end
	if av.Cape ~= "" and owned[av.Cape] then buildCape(char, av.Cape) end
	if av.Aura ~= "" and owned[av.Aura] then buildAura(char, av.Aura) end

	-- the held weapon was welded for the old body size, so rebuild it
	char:SetAttribute("WeaponId", nil)
	PDS.Push(player)
end

PDS.Changed:Connect(function(player, reason)
	if reason == "Avatar" or reason == "Loaded" then
		task.defer(apply, player)
	end
end)

local function onCharacter(player, char)
	char:WaitForChild("HumanoidRootPart", 10)
	char:WaitForChild("UpperTorso", 10)
	task.wait(1.5)
	apply(player)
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
