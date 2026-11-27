local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))

local spawnLocation = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
local function getSpawnControl()
	local svc = script.Parent:FindFirstChild("RealmSpawnService")
	return svc and svc:FindFirstChild("RealmSpawnControl")
end

local function setup(portal)
	local dest = portal:GetAttribute("Dest")
	if not dest or portal:FindFirstChild("PortalPrompt") then
		return
	end
	local zone = dest ~= "Village" and Config.GetZone(dest) or nil

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PortalPrompt"
	prompt.ActionText = zone and ("Enter (Lv %d+)"):format(zone.MinLevel) or "Return"
	prompt.ObjectText = zone and zone.Name or "Ascension Village"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = portal

	prompt.Triggered:Connect(function(player)
		local data = PDS.Get(player)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not data or not hrp then
			return
		end
		local pos
		local realm = zone and dest or "Village"
		if zone then
			if data.Level < zone.MinLevel then
				PDS.Notify(player, ("%s needs level %d."):format(zone.Name, zone.MinLevel))
				return
			end
		end
		local control = getSpawnControl()
		local spawnPoint = control and control:Invoke("SetRealm", player, realm)
		if spawnPoint then
			pos = spawnPoint.Position + Vector3.new(0, 4, 0)
		elseif zone then
			pos = zone.Hub + Vector3.new(0, 6, 8)
		else
			pos = (spawnLocation and spawnLocation.Position or Vector3.zero) + Vector3.new(0, 6, 0)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		char:PivotTo(CFrame.new(pos))
	end)
end

task.spawn(function()
	local folder = Workspace:WaitForChild("Portals", 15)
	if not folder then
		warn("PortalService: no Portals folder in Workspace.")
		return
	end
	for _, portal in ipairs(folder:GetChildren()) do
		setup(portal)
	end
	folder.ChildAdded:Connect(setup)
end)
