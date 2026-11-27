-- REALMS OF ASCENSION ? WEATHER HAZARDS
-- Server-owned, non-lethal ashfall outside safe hubs and under open sky.
-- No new datastore fields, rewards or client-authoritative damage.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local INTERVAL=2
local DAMAGE_INTERVAL=7
local DAMAGE_CAP=2
local lastDamage=setmetatable({},{__mode="k"})
local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Exclude
params.IgnoreWater=true
-- Cache village spawn pads instead of scanning every terrain/prop descendant per player.
local spawnLocations={}
for _,v in ipairs(Workspace:GetDescendants())do
 if v:IsA("SpawnLocation") then spawnLocations[v]=true end
end
Workspace.DescendantAdded:Connect(function(v)if v:IsA("SpawnLocation")then spawnLocations[v]=true end end)
Workspace.DescendantRemoving:Connect(function(v)if v:IsA("SpawnLocation")then spawnLocations[v]=nil end end)
local function distance2D(a,b)
 return Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude
end
local function safeFromWeather(root)
 local pos=root.Position
 for _,zone in pairs(Config.Zones or {})do
  if typeof(zone.Hub)=="Vector3" and distance2D(pos,zone.Hub)<math.max(65,(Config.ZoneSafeRadius or 40)+25) then
   return true
  end
 end
 for spawn in pairs(spawnLocations)do
  if spawn:IsDescendantOf(Workspace) and distance2D(pos,spawn.Position)<65 then return true end
 end
 -- The village training grounds serve as a weather-safe community area.
 local grounds=Workspace:FindFirstChild("TrainingGrounds")
 local dummy=grounds and grounds:FindFirstChild("TrainingDummy2")
 if dummy and dummy:IsA("BasePart") and distance2D(pos,dummy.Position)<24 then return true end
 return false
end
local function underRoof(char,root)
 local ignore={char}
 local enemies=Workspace:FindFirstChild("Enemies")
 if enemies then table.insert(ignore,enemies)end
 params.FilterDescendantsInstances=ignore
 local hit=Workspace:Raycast(root.Position+Vector3.new(0,2,0),Vector3.new(0,75,0),params)
 return hit~=nil and hit.Instance:IsA("BasePart") and hit.Instance.CanCollide and hit.Instance.Transparency<.7
end
local function applyAttribute(player,key,value)
 if player:GetAttribute(key)~=value then player:SetAttribute(key,value)end
end
Players.PlayerRemoving:Connect(function(player)lastDamage[player]=nil end)
while true do
 task.wait(INTERVAL)
 local weather=Workspace:GetAttribute("RealmWeather")
 Workspace:SetAttribute("RealmHazardMode",weather=="Ash" and "Ashfall" or nil)
 for _,player in ipairs(Players:GetPlayers())do
  local char=player.Character
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local alive=hum and hum.Health>0 and root and root:IsDescendantOf(Workspace)
  local exposed=alive and weather=="Ash" and not safeFromWeather(root) and not underRoof(char,root) or false
  applyAttribute(player,"RealmHazardExposure",exposed)
  applyAttribute(player,"RealmHazardType",exposed and "Ashfall" or weather=="Fog" and "LowVisibility" or "")
  if exposed and hum.Health>1 and not char:FindFirstChildOfClass("ForceField")
   and not player:GetAttribute("GodMode") and not player:GetAttribute("Invulnerable") then
   local now=os.clock()
   if now-(lastDamage[player] or -100)>=DAMAGE_INTERVAL then
    local amount=math.min(DAMAGE_CAP,hum.Health-1)
    if amount>0 then
     hum:TakeDamage(amount)
     player:SetAttribute("RealmHazardDamageTicks",math.min(1000000,(player:GetAttribute("RealmHazardDamageTicks") or 0)+1))
    end
    lastDamage[player]=now
   end
  end
 end
end