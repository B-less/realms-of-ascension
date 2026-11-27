--[[
	CombatService (Script) -> ServerScriptService
	Server-side player combat. The client only says "I clicked", the server decides everything:
	  * Weapon, range, cooldown and damage come from GameConfig (clients can't cheat them)
	  * Hits enemies (Workspace.Enemies) and Training Dummies (parts named TrainingDummy* in TrainingGrounds)
	  * Applies role + level health bonuses to each character
	  * Potions (H key)
	This replaces the old "touch a dummy for XP" test.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local Remotes = PDS.Remotes

local RANGE_TOLERANCE = 5 -- lag allowance on top of weapon range
local POTION_COOLDOWN = 2

local enemiesFolder = Workspace:FindFirstChild("Enemies")
if not enemiesFolder then
	enemiesFolder = Instance.new("Folder")
	enemiesFolder.Name = "Enemies"
	enemiesFolder.Parent = Workspace
end

local lastAttack = {} -- [player] = os.clock()
local lastPotion = {}

-- ===== TARGET HELPERS =====
local function isDummy(inst)
	return typeof(inst) == "Instance"
		and inst:IsA("BasePart")
		and string.match(inst.Name, "^TrainingDummy") ~= nil
		and inst:IsDescendantOf(Workspace)
end

local function enemyFromInstance(inst)
	if typeof(inst) ~= "Instance" or not inst:IsDescendantOf(enemiesFolder) then
		return nil
	end
	local model = inst
	while model and model.Parent ~= enemiesFolder do
		model = model.Parent
	end
	if model and model:IsA("Model") then
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			return model
		end
	end
	return nil
end

local function targetPosition(target)
	if target:IsA("Model") then
		return target:GetPivot().Position
	end
	return target.Position
end

-- Returns a valid target in range: the clicked one if possible, otherwise the closest one in front of the player.
local function findTarget(hrp, hint, range)
	local reach = range + RANGE_TOLERANCE

	local hinted = enemyFromInstance(hint) or (isDummy(hint) and hint or nil)
	if hinted and (targetPosition(hinted) - hrp.Position).Magnitude <= reach then
		return hinted
	end

	local best, bestDist
	local function consider(candidate)
		local offset = targetPosition(candidate) - hrp.Position
		local dist = offset.Magnitude
		if dist <= reach and (not bestDist or dist < bestDist) then
			if dist < 4 or offset.Unit:Dot(hrp.CFrame.LookVector) > 0.2 then
				best, bestDist = candidate, dist
			end
		end
	end

	for _, model in ipairs(enemiesFolder:GetChildren()) do
		if enemyFromInstance(model) then
			consider(model)
		end
	end
	local training = Workspace:FindFirstChild("TrainingGrounds")
	if training then
		for _, part in ipairs(training:GetDescendants()) do
			if isDummy(part) then
				consider(part)
			end
		end
	end
	return best
end

-- ===== STATS =====
local function applyStats(player, fullHeal)
	local data = PDS.Get(player)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not data or not humanoid then
		return
	end
	local role = Config.Roles[data.Role]
	local base = role and role.MaxHealth or Config.BaseHealth
	local newMax = base + Config.HealthPerLevel * (data.Level - 1)

	local ratio = humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth or 1
	humanoid.MaxHealth = newMax
	humanoid.Health = fullHeal and newMax or math.max(1, newMax * ratio)
end

local function onCharacterAdded(player, char)
	char:WaitForChild("Humanoid")
	-- Wait for the saved data to finish loading (up to 15s).
	local waited = 0
	while not PDS.Get(player) and waited < 15 and player.Parent do
		task.wait(0.25)
		waited += 0.25
	end
	if char.Parent then
		applyStats(player, true)
	end
end

PDS.Changed:Connect(function(player, reason)
	if reason == "Loaded" then
		applyStats(player, true)
	elseif reason == "Role" or reason == "LevelUp" then
		applyStats(player, false)
	end
end)

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		onCharacterAdded(player, char)
	end)
end)
for _, player in ipairs(Players:GetPlayers()) do
	player.CharacterAdded:Connect(function(char)
		onCharacterAdded(player, char)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

Players.PlayerRemoving:Connect(function(player)
	lastAttack[player] = nil
	lastPotion[player] = nil
end)

-- ===== ATTACK =====
local function flashDummy(part)
	local original = part:GetAttribute("OriginalColor") or part.Color
	part:SetAttribute("OriginalColor", original)
	part.Color = Color3.fromRGB(255, 120, 120)
	task.delay(0.12, function()
		if part.Parent then
			part.Color = original
		end
	end)
end

Remotes.Attack.OnServerEvent:Connect(function(player, hint, aimPos)
	local data = PDS.Get(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not data or not hrp or not humanoid or humanoid.Health <= 0 then
		return
	end

	local weapon = Config.Weapons[data.Equipped]
	if not weapon or not weapon.Roles[data.Role] then
		data.Equipped = Config.StartingWeapon
		weapon = Config.Weapons[data.Equipped]
	end

	local now = os.clock()
	if lastAttack[player] and now - lastAttack[player] < weapon.Cooldown * 0.9 then
		return
	end
	lastAttack[player] = now

	local target = findTarget(hrp, hint, weapon.Range)

	-- Work out where the visual effect should end.
	local origin = hrp.Position + Vector3.new(0, 1, 0)
	local finish
	if target then
		finish = targetPosition(target)
	else
		local dir = hrp.CFrame.LookVector
		if typeof(aimPos) == "Vector3" and aimPos == aimPos then -- NaN check
			local toAim = aimPos - origin
			if toAim.Magnitude > 0.5 then
				dir = toAim.Unit
			end
		end
		finish = origin + dir * math.min(weapon.Range, 25)
	end
	Remotes.AttackFx:FireAllClients(player.UserId, weapon.Type, origin, finish)

	if not target then
		return
	end

	local role = Config.Roles[data.Role]
	local damage = weapon.Damage
		* (role and role.DamageMult or 1)
		* (1 + Config.DamagePerLevel * (data.Level - 1))
	damage = math.max(1, math.floor(damage + 0.5))

	if target:IsA("Model") then
		local enemyHumanoid = target:FindFirstChildOfClass("Humanoid")
		if enemyHumanoid and enemyHumanoid.Health > 0 then
			target:SetAttribute("LastAttacker", player.UserId) -- EnemyService pays out the kill reward
			enemyHumanoid:TakeDamage(damage)
		end
	else
		-- Training dummy
		flashDummy(target)
		if data.Level < Config.Dummy.MaxLevel then
			PDS.AddXP(player, Config.Dummy.XP)
		end
		PDS.ReportEvent(player, "hit", "Dummy")
	end
end)

-- ===== POTIONS =====
Remotes.UseItem.OnServerEvent:Connect(function(player, itemId)
	if itemId ~= "Potion" then
		return
	end
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local now = os.clock()
	if lastPotion[player] and now - lastPotion[player] < POTION_COOLDOWN then
		return
	end
	if humanoid.Health >= humanoid.MaxHealth then
		PDS.Notify(player, "You're already at full health.")
		return
	end
	if not PDS.TakeItem(player, "Potion", 1) then
		PDS.Notify(player, "You have no potions. Buy some from the Shop Keeper.")
		return
	end
	lastPotion[player] = now
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.Items.Potion.Heal)
end)
