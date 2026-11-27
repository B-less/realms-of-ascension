local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")

local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local Security=require(script.Parent:WaitForChild("SecurityService"))

local remotes=ReplicatedStorage:WaitForChild("Remotes")
local SprintAction=remotes:FindFirstChild("SprintAction")
if not SprintAction then
 SprintAction=Instance.new("RemoteEvent")
 SprintAction.Name="SprintAction"
 SprintAction.Parent=remotes
end

local MAX_STAMINA=100
local DRAIN_PER_SEC=23
local REGEN_PER_SEC=18
local REGEN_DELAY=1.05
local SPRINT_MULT=1.45
local MIN_TO_START=12

local state=setmetatable({}, {__mode="k"})

local function baseSpeed(player)
 local data=PDS.Get(player)
 local move=(data and data.Mods and data.Mods.MoveSpeed) or 1
 return 16*move*(player:GetAttribute("GP_Speed") or 1)*(player:GetAttribute("EV_Speed") or 1)
end

local function setSprint(player,on)
 local st=state[player]
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if not st or not hum or hum.Health<=0 then return end
 if char:GetAttribute("Mounted") or char:GetAttribute("AdminSpeed") then on=false end
 if on and st.stamina<MIN_TO_START then on=false end
 st.sprinting=on==true
 player:SetAttribute("Sprinting",st.sprinting)
 if st.sprinting then
  hum.WalkSpeed=baseSpeed(player)*SPRINT_MULT
 else
  if not char:GetAttribute("Mounted") and not char:GetAttribute("AdminSpeed") then
   hum.WalkSpeed=baseSpeed(player)
  end
 end
end

local function onCharacter(player,char)
 local hum=char:WaitForChild("Humanoid",10)
 if not hum then return end
 local st=state[player] or {stamina=MAX_STAMINA,sprinting=false,lastDrain=0}
 state[player]=st
 st.stamina=math.clamp(st.stamina or MAX_STAMINA,0,MAX_STAMINA)
 st.sprinting=false
 player:SetAttribute("MaxStamina",MAX_STAMINA)
 player:SetAttribute("Stamina",math.floor(st.stamina+.5))
 player:SetAttribute("Sprinting",false)
 hum.Died:Connect(function() setSprint(player,false) end)
 char:GetAttributeChangedSignal("Mounted"):Connect(function()
  if char:GetAttribute("Mounted") then setSprint(player,false) end
 end)
 char:GetAttributeChangedSignal("AdminSpeed"):Connect(function()
  if char:GetAttribute("AdminSpeed") then setSprint(player,false) end
 end)
end

local function onPlayer(player)
 state[player]={stamina=MAX_STAMINA,sprinting=false,lastDrain=0}
 player:SetAttribute("MaxStamina",MAX_STAMINA)
 player:SetAttribute("Stamina",MAX_STAMINA)
 player:SetAttribute("Sprinting",false)
 player.CharacterAdded:Connect(function(c)task.spawn(onCharacter,player,c)end)
 if player.Character then task.spawn(onCharacter,player,player.Character) end
end

for _,p in ipairs(Players:GetPlayers()) do onPlayer(p) end
Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(function(p)state[p]=nil end)

SprintAction.OnServerEvent:Connect(function(player,on)
 if not Security.Allow(player,"SprintAction",18,2) then return end
 if type(on)~="boolean" then return end
 setSprint(player,on)
end)

RunService.Heartbeat:Connect(function(dt)
 for player,st in pairs(state) do
  local char=player.Character
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  if hum and hum.Health>0 then
   if st.sprinting and not char:GetAttribute("Mounted") and not char:GetAttribute("AdminSpeed") then
    local root=char:FindFirstChild("HumanoidRootPart")
    local hv=root and Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude or 0
    local moving=hum.MoveDirection.Magnitude>0.05 or hv>2
    hum.WalkSpeed=baseSpeed(player)*SPRINT_MULT
    if moving then
     st.stamina=math.max(0,st.stamina-DRAIN_PER_SEC*dt)
     st.lastDrain=os.clock()
     if st.stamina<=0 then setSprint(player,false) end
    end
   elseif os.clock()-(st.lastDrain or 0)>=REGEN_DELAY then
    st.stamina=math.min(MAX_STAMINA,st.stamina+REGEN_PER_SEC*dt)
   end
   local shown=math.floor(st.stamina+.5)
   if player:GetAttribute("Stamina")~=shown then player:SetAttribute("Stamina",shown) end
  end
 end
end)

workspace:SetAttribute("SprintSystemReady",true)
print("[Ascension] Sprint + stamina service ready")
