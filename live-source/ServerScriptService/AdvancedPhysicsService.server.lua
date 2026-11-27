local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")

local FALL_START=72
local HARD_LAND=100
local MAX_DAMAGE_RATIO=.45
local MAX_HORIZONTAL=145
local MAX_VERTICAL=175

local state=setmetatable({}, {__mode="k"})

local function clampVelocity(root)
 local v=root.AssemblyLinearVelocity
 local horiz=Vector3.new(v.X,0,v.Z)
 local newH=horiz
 if horiz.Magnitude>MAX_HORIZONTAL then newH=horiz.Unit*MAX_HORIZONTAL end
 local y=math.clamp(v.Y,-MAX_VERTICAL,MAX_VERTICAL)
 if newH~=horiz or y~=v.Y then
  root.AssemblyLinearVelocity=Vector3.new(newH.X,y,newH.Z)
  return true
 end
 return false
end

local function setup(player,char)
 local hum=char:WaitForChild("Humanoid",10)
 local root=char:WaitForChild("HumanoidRootPart",10)
 if not hum or not root then return end
 state[player]={peakDown=0,freefall=false,lastPos=root.Position}
 
 hum.StateChanged:Connect(function(_,new)
  local s=state[player]
  if not s then return end
  if new==Enum.HumanoidStateType.Freefall then
   s.freefall=true;s.peakDown=0
  elseif s.freefall and (new==Enum.HumanoidStateType.Landed or new==Enum.HumanoidStateType.Running or new==Enum.HumanoidStateType.RunningNoPhysics) then
   s.freefall=false
   local impact=s.peakDown
   if impact>FALL_START and hum.Health>0 then
    local ratio=math.clamp((impact-FALL_START)/120,0,MAX_DAMAGE_RATIO)
    local dmg=hum.MaxHealth*ratio
    if dmg>0 then
     hum:TakeDamage(dmg)
     player:SetAttribute("LastFallImpact",math.floor(impact+.5))
     player:SetAttribute("LastFallDamage",math.floor(dmg+.5))
    end
    if impact>=HARD_LAND then
     player:SetAttribute("HeavyLandingUntil",Workspace:GetServerTimeNow()+.45)
     root.AssemblyLinearVelocity=Vector3.new(root.AssemblyLinearVelocity.X*.35,0,root.AssemblyLinearVelocity.Z*.35)
    end
   end
   s.peakDown=0
  end
 end)
end

local function onPlayer(p)
 p.CharacterAdded:Connect(function(c)task.spawn(setup,p,c)end)
 if p.Character then task.spawn(setup,p,p.Character) end
end
for _,p in ipairs(Players:GetPlayers()) do onPlayer(p) end
Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(function(p)state[p]=nil end)

RunService.Heartbeat:Connect(function()
 for p,s in pairs(state) do
  local c=p.Character
  local root=c and c:FindFirstChild("HumanoidRootPart")
  local hum=c and c:FindFirstChildOfClass("Humanoid")
  if root and hum and hum.Health>0 then
   local vy=root.AssemblyLinearVelocity.Y
   if s.freefall and vy<0 then s.peakDown=math.max(s.peakDown,-vy) end
   if clampVelocity(root) then
    p:SetAttribute("LastPhysicsClampAt",Workspace:GetServerTimeNow())
   end
   -- anti-tunneling displacement check; realm recovery service handles truly invalid positions
   local delta=(root.Position-s.lastPos).Magnitude
   if delta>115 and not c:GetAttribute("PortalTeleport") then
    root.AssemblyLinearVelocity=Vector3.zero
   end
   s.lastPos=root.Position
  end
 end
end)

Workspace:SetAttribute("AdvancedPhysicsReady",true)
print("[Ascension] Advanced player physics ready")
