local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")

local Defense={}
local MAX_GUARD=100
local PARRY_WINDOW=.22
local BLOCK_REDUCTION=.65
local GUARD_REGEN=22
local REGEN_DELAY=1.4
local BREAK_STUN=.85

local state=setmetatable({}, {__mode="k"})
local feedback

local function st(player)
 local s=state[player]
 if not s then
  s={guard=MAX_GUARD,blocking=false,parryUntil=0,lastSpend=0,brokenUntil=0}
  state[player]=s
 end
 return s
end

local function push(player,s)
 player:SetAttribute("Guard",math.floor(s.guard+.5))
 player:SetAttribute("MaxGuard",MAX_GUARD)
 player:SetAttribute("Blocking",s.blocking)
 player:SetAttribute("GuardBrokenUntil",s.brokenUntil>os.clock() and s.brokenUntil or nil)
end

function Defense.Begin(player)
 local s=st(player)
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if not hum or hum.Health<=0 or char:GetAttribute("Mounted") then return false end
 if os.clock()<s.brokenUntil or s.guard<10 then return false end
 s.blocking=true
 s.parryUntil=os.clock()+PARRY_WINDOW
 push(player,s)
 return true
end

function Defense.End(player)
 local s=st(player)
 s.blocking=false
 s.parryUntil=0
 push(player,s)
end

function Defense.ApplyDamage(player,amount,source,heavy)
 if typeof(player)~="Instance" or not player:IsA("Player") then return false,0,"invalid" end
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if not hum or hum.Health<=0 then return false,0,"dead" end
 amount=math.max(0,tonumber(amount) or 0)
 local serverNow=workspace:GetServerTimeNow()
 if (player:GetAttribute("DashInvulnerableUntil") or 0)>=serverNow then
  local s=st(player)
  if feedback then feedback:FireClient(player,"Dodge",0,s.guard,source and source:GetPivot().Position or nil) end
  player:SetAttribute("LastPerfectDodgeAt",serverNow)
  return true,0,"dodge"
 end
 player:SetAttribute("CombatUntil", serverNow + 5)
 local s=st(player)
 local now=os.clock()
 if s.blocking and now<=s.parryUntil and now>=s.brokenUntil then
  s.lastSpend=now
  s.parryUntil=0
  s.guard=math.min(MAX_GUARD,s.guard+10)
  if source and source:IsA("Model") and not source:GetAttribute("Boss") then
   source:SetAttribute("StunUntil",math.max(source:GetAttribute("StunUntil") or 0,now+.9))
   source:SetAttribute("ParriedAt",now)
  end
  push(player,s)
  if feedback then feedback:FireClient(player,"Parry",0,s.guard,source and source:GetPivot().Position or nil) end
  return true,0,"parry"
 end
 if s.blocking and now>=s.brokenUntil then
  local guardCost=amount*(heavy and 1.75 or 1.05)
  s.guard=math.max(0,s.guard-guardCost)
  s.lastSpend=now
  if s.guard<=0 then
   s.blocking=false
   s.brokenUntil=now+BREAK_STUN
   push(player,s)
   hum:TakeDamage(amount)
   if feedback then feedback:FireClient(player,"GuardBreak",amount,0,source and source:GetPivot().Position or nil) end
   return true,amount,"break"
  end
  local dealt=math.max(1,amount*(1-BLOCK_REDUCTION))
  push(player,s)
  hum:TakeDamage(dealt)
  if feedback then feedback:FireClient(player,"Block",dealt,s.guard,source and source:GetPivot().Position or nil) end
  return true,dealt,"block"
 end
 hum:TakeDamage(amount)
 if feedback then feedback:FireClient(player,"HitTaken",amount,s.guard,source and source:GetPivot().Position or nil) end
 return true,amount,"hit"
end

function Defense.Init()
 if feedback then return end
 local remotes=ReplicatedStorage:WaitForChild("Remotes")
 local action=remotes:FindFirstChild("DefenseAction") or Instance.new("RemoteEvent")
 action.Name="DefenseAction";action.Parent=remotes
 feedback=remotes:FindFirstChild("DefenseFeedback") or Instance.new("RemoteEvent")
 feedback.Name="DefenseFeedback";feedback.Parent=remotes

 action.OnServerEvent:Connect(function(player,on)
  if type(on)~="boolean" then return end
  if on then Defense.Begin(player) else Defense.End(player) end
 end)

 local function setup(p)
  local s=st(p);push(p,s)
  p.CharacterAdded:Connect(function()
   task.wait(.25)
   s.guard=MAX_GUARD;s.blocking=false;s.parryUntil=0;s.brokenUntil=0;push(p,s)
  end)
 end
 for _,p in ipairs(Players:GetPlayers()) do setup(p) end
 Players.PlayerAdded:Connect(setup)
 Players.PlayerRemoving:Connect(function(p)state[p]=nil end)

 RunService.Heartbeat:Connect(function(dt)
  local now=os.clock()
  for p,s in pairs(state) do
   if s.blocking then
    local char=p.Character
    if not char or char:GetAttribute("Mounted") then s.blocking=false;push(p,s) end
   elseif now-s.lastSpend>=REGEN_DELAY and s.guard<MAX_GUARD then
    s.guard=math.min(MAX_GUARD,s.guard+GUARD_REGEN*dt)
    local shown=math.floor(s.guard+.5)
    if p:GetAttribute("Guard")~=shown then push(p,s) end
   end
  end
 end)
 workspace:SetAttribute("DefenseSystemReady",true)
 print("[Ascension] Guard + parry defense ready")
end

return Defense