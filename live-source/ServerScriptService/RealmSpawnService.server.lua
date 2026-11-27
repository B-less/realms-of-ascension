local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")

local folder=Workspace:WaitForChild("RealmSpawns")
local centers={
 Village=Vector3.new(0,0,0),
 Wilds=Vector3.new(6000,0,6000),
 Cave=Vector3.new(6000,0,0),
 Snow=Vector3.new(-6000,0,0),
 Desert=Vector3.new(0,0,6000),
 Volcano=Vector3.new(0,0,-6000),
}
local valid={}
for realm in pairs(centers) do valid[realm]=true end

local function spawnsFor(realm)
 local list={}
 for _,s in ipairs(folder:GetChildren()) do
  if s:IsA("SpawnLocation") and s:GetAttribute("Realm")==realm then
   table.insert(list,s)
  end
 end
 table.sort(list,function(a,b)return (a:GetAttribute("SpawnIndex") or 0)<(b:GetAttribute("SpawnIndex") or 0) end)
 return list
end

local function choose(realm,player,advance)
 if not valid[realm] then realm="Village" end
 local list=spawnsFor(realm)
 if #list==0 then return nil end
 local seq=player:GetAttribute("RespawnSequence") or 0
 if advance then
  seq+=1
  player:SetAttribute("RespawnSequence",seq)
 end
 local index=((math.abs(player.UserId)+seq-1)%#list)+1
 return list[index]
end

local function nearestRealm(pos)
 local best,bestD="Village",math.huge
 for realm,c in pairs(centers) do
  local d=(Vector2.new(pos.X,pos.Z)-Vector2.new(c.X,c.Z)).Magnitude
  if d<bestD then best,bestD=realm,d end
 end
 return best
end

local function zeroVelocity(root)
 root.AssemblyLinearVelocity=Vector3.zero
 root.AssemblyAngularVelocity=Vector3.zero
end

local function recover(player,reason,realmOverride)
 local char=player.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Health<=0 then return false end
 local realm=realmOverride or player:GetAttribute("RespawnRealm") or nearestRealm(root.Position)
 if not valid[realm] then realm=nearestRealm(root.Position) end
 local s=choose(realm,player,true) or choose("Village",player,true)
 if not s then return false end
 zeroVelocity(root)
 hum.PlatformStand=false
 hum.Sit=false
 char:PivotTo(s.CFrame+Vector3.new(0,4,0))
 player:SetAttribute("RespawnRealm",s:GetAttribute("Realm") or realm)
 player:SetAttribute("LastPhysicsRecovery",reason)
 player:SetAttribute("LastPhysicsRecoveryAt",Workspace:GetServerTimeNow())
 return true
end

local function onCharacter(player,char)
 local root=char:WaitForChild("HumanoidRootPart",10)
 local hum=char:WaitForChild("Humanoid",10)
 if not root or not hum then return end
 task.wait(.15)
 local realm=player:GetAttribute("RespawnRealm") or "Village"
 local s=choose(realm,player,true)
 if s and char.Parent and hum.Health>0 then
  zeroVelocity(root)
  char:PivotTo(s.CFrame+Vector3.new(0,4,0))
 end
end

local function onPlayer(player)
 if not valid[player:GetAttribute("RespawnRealm")] then
  player:SetAttribute("RespawnRealm","Village")
 end
 player.CharacterAdded:Connect(function(char)task.spawn(onCharacter,player,char)end)
 if player.Character then task.spawn(onCharacter,player,player.Character) end
end

for _,p in ipairs(Players:GetPlayers()) do onPlayer(p) end
Players.PlayerAdded:Connect(onPlayer)

task.spawn(function()
 while true do
  task.wait(.35)
  for _,player in ipairs(Players:GetPlayers()) do
   local char=player.Character
   local root=char and char:FindFirstChild("HumanoidRootPart")
   local hum=char and char:FindFirstChildOfClass("Humanoid")
   if root and hum and hum.Health>0 then
    local pos=root.Position
    local realm=nearestRealm(pos)
    if pos.Y < -140 or math.abs(pos.X)>7600 or math.abs(pos.Z)>7600 then
     recover(player,"OutOfBounds",realm)
    else
     local speed=root.AssemblyLinearVelocity.Magnitude
     if speed>320 and hum:GetState()~=Enum.HumanoidStateType.Dead then
      local v=root.AssemblyLinearVelocity
      root.AssemblyLinearVelocity=v.Unit*math.min(160,speed)
      player:SetAttribute("LastPhysicsRecovery","VelocityClamp")
      player:SetAttribute("LastPhysicsRecoveryAt",Workspace:GetServerTimeNow())
     end
     if root.AssemblyAngularVelocity.Magnitude>80 then
      root.AssemblyAngularVelocity=Vector3.zero
     end
    end
   end
  end
 end
end)

local bind=Instance.new("BindableFunction")
bind.Name="RealmSpawnControl"
bind.OnInvoke=function(action,player,realm)
 if action=="SetRealm" and player and valid[realm] then
  player:SetAttribute("RespawnRealm",realm)
  local s=choose(realm,player,true)
  return s
 elseif action=="Recover" and player then
  return recover(player,"Manual",realm)
 elseif action=="GetSpawn" and player then
  return choose(realm or player:GetAttribute("RespawnRealm") or "Village",player,false)
 end
 return nil
end
bind.Parent=script

print("[Ascension] Realm spawn + physics safety service ready")