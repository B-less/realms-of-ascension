local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Evo = require(ReplicatedStorage:WaitForChild("EvolutionConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local Security = require(script.Parent:WaitForChild("SecurityService"))

local folder = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
 local r = folder:FindFirstChild(name)
 if not r then
  r = Instance.new("RemoteEvent")
  r.Name = name
  r.Parent = folder
 end
 return r
end

local DataRemote = remote("EvolutionData")
local ActionRemote = remote("EvolutionAction")

local function stageFor(data, role)
 data.RoleEvolution = data.RoleEvolution or { Warrior = 0, Archer = 0, Mage = 0 }
 return math.clamp(math.floor(tonumber(data.RoleEvolution[role]) or 0), 0, Evo.MaxStage(role))
end

local function apply(player)
 local data = PDS.Get(player)
 if not data then return end
 local role = data.Role
 local stage = stageFor(data, role)
 local def = Evo.Get(role, stage)
 player:SetAttribute("EV_Damage", def and def.Damage or 1)
 player:SetAttribute("EV_Health", def and def.Health or 1)
 player:SetAttribute("EV_Speed", def and def.Speed or 1)
 player:SetAttribute("EV_Stage", stage)
 player:SetAttribute("EV_Title", def and def.Name or nil)
 PDS.Fire(player, "Gear")
end

local function payload(player)
 local data = PDS.Get(player)
 if not data then return nil end
 local role = data.Role
 local stage = stageFor(data, role)
 local current = Evo.Get(role, stage)
 local nextStage = Evo.Get(role, stage + 1)
 return {
  Role = role,
  Stage = stage,
  Current = current,
  Next = nextStage,
  MaxStage = Evo.MaxStage(role),
  Level = data.Level,
  Gold = data.Gold,
  CanAdvance = nextStage ~= nil and data.Level >= nextStage.Level and data.Gold >= nextStage.Gold,
  Studio = RunService:IsStudio(),
 }
end

local function send(player)
 local p = payload(player)
 if p then DataRemote:FireClient(player, p) end
end

local function advance(player)
 local data = PDS.Get(player)
 if not data then return end
 local role = data.Role
 if not Evo.Paths[role] then
  PDS.Notify(player, "Choose a role at the Trainer before evolving.")
  send(player)
  return
 end
 local stage = stageFor(data, role)
 local nextStage = Evo.Get(role, stage + 1)
 if not nextStage then
  PDS.Notify(player, "Your " .. role .. " evolution is already complete.")
  send(player)
  return
 end
 if data.Level < nextStage.Level then
  PDS.Notify(player, ("Reach level %d to evolve into %s."):format(nextStage.Level, nextStage.Name))
  send(player)
  return
 end
 if data.Gold < nextStage.Gold then
  PDS.Notify(player, ("You need %d gold to evolve into %s."):format(nextStage.Gold, nextStage.Name))
  send(player)
  return
 end
 data.Gold -= nextStage.Gold
 data.RoleEvolution[role] = stage + 1
 PDS.Push(player)
 apply(player)
 send(player)
 PDS.Notify(player, ("Evolution complete: %s!"):format(nextStage.Name))
end

ActionRemote.OnServerEvent:Connect(function(player, action, a, b)
 if not Security.Allow(player, "EvolutionAction", 8, 3) then return end
 if type(action) ~= "string" then return end
 if action == "Refresh" then
  send(player)
 elseif action == "Advance" then
  advance(player)
 elseif action == "StudioSet" and RunService:IsStudio() then
  local data = PDS.Get(player)
  local role = type(a) == "string" and a or nil
  local stage = tonumber(b)
  if not data or not Evo.Paths[role] or not stage then return end
  stage = math.clamp(math.floor(stage), 0, Evo.MaxStage(role))
  data.Role = role
  data.RoleEvolution = data.RoleEvolution or { Warrior = 0, Archer = 0, Mage = 0 }
  data.RoleEvolution[role] = stage
  PDS.Push(player)
  apply(player)
  send(player)
 end
end)

PDS.Changed:Connect(function(player, reason)
 if reason == "Loaded" or reason == "Role" then
  apply(player)
  send(player)
 elseif reason == "Push" then
  send(player)
 end
end)

Players.PlayerAdded:Connect(function(player)
 task.spawn(function()
  local t0 = os.clock()
  while player.Parent and not PDS.Get(player) and os.clock() - t0 < 20 do task.wait(.2) end
  if player.Parent and PDS.Get(player) then
   apply(player)
   send(player)
  end
 end)
end)

for _, player in ipairs(Players:GetPlayers()) do
 task.spawn(function()
  local t0 = os.clock()
  while player.Parent and not PDS.Get(player) and os.clock() - t0 < 20 do task.wait(.2) end
  if player.Parent and PDS.Get(player) then apply(player); send(player) end
 end)
end
