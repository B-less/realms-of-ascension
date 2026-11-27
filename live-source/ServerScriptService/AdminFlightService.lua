-- Admin-only server-authoritative flight. No client can enable this.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Chat=game:GetService("TextChatService")
local Flight={}
local SPEED=60
local active={}
function Flight.Start(isAuthorized, isFrozen, log)
 local remote=Instance.new("RemoteEvent")
 remote.Name="AdminFlightInput"
 remote.Parent=RS:WaitForChild("Remotes")
 local function stop(p,reason)
  local s=active[p]; if not s then return end
  active[p]=nil
  p:SetAttribute("AdminFlying",false)
  if s.char.Parent then s.char:SetAttribute("AdminFlying",nil) end
  if s.velocity.Parent then s.velocity:Destroy() end
  if s.orientation.Parent then s.orientation:Destroy() end
  if s.att.Parent then s.att:Destroy() end
  if s.root.Parent then
   s.root.AssemblyLinearVelocity=Vector3.zero
   s.root.AssemblyAngularVelocity=Vector3.zero
   pcall(function()s.root:SetNetworkOwnershipAuto()end)
  end
  if s.hum.Parent then
   s.hum.PlatformStand=s.platform
   s.hum.AutoRotate=s.rotate
   if s.hum.Health>0 and not s.platform then s.hum:ChangeState(Enum.HumanoidStateType.Freefall) end
  end
  if reason=="command" then log(p,"flight off") end
 end
 local function start(p)
  if active[p] then stop(p,"command");return end
  if not isAuthorized(p) or isFrozen(p) then return end
  local char=p.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  if not root or not hum or hum.Health<=0 or root.Anchored or hum.SeatPart or char:GetAttribute("Mounted") or hum.PlatformStand then return end
  local ok=pcall(function()root:SetNetworkOwner(nil)end)
  if not ok then return end
  local att=Instance.new("Attachment");att.Name="AdminFlightAttachment";att.Parent=root
  local v=Instance.new("LinearVelocity");v.Name="AdminFlightVelocity";v.Attachment0=att;v.RelativeTo=Enum.ActuatorRelativeTo.World;v.VelocityConstraintMode=Enum.VelocityConstraintMode.Vector;v.ForceLimitsEnabled=false;v.VectorVelocity=Vector3.zero;v.Parent=root
  local o=Instance.new("AlignOrientation");o.Name="AdminFlightOrientation";o.Attachment0=att;o.Mode=Enum.OrientationAlignmentMode.OneAttachment;o.MaxTorque=1000000;o.Responsiveness=18;o.CFrame=CFrame.lookAt(Vector3.zero,Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z).Unit);o.Parent=root
  active[p]={char=char,root=root,hum=hum,att=att,velocity=v,orientation=o,platform=hum.PlatformStand,rotate=hum.AutoRotate,last=os.clock(),lastPacket=0}
  root.AssemblyLinearVelocity=Vector3.zero
  hum.AutoRotate=false;hum.PlatformStand=true
  char:SetAttribute("AdminFlying",true);p:SetAttribute("AdminFlying",true)
  log(p,"flight on")
 end
 local function command(alias,fn)
  local c=Instance.new("TextChatCommand");c.Name="AscensionAdmin"..alias:sub(2);c.PrimaryAlias=alias;c.AutocompleteVisible=false;c.Parent=Chat
  c.Triggered:Connect(function(source,text)
   local p=source and Players:GetPlayerByUserId(source.UserId)
   if not p or not isAuthorized(p) then return end
   if type(text)~="string" or text:lower():match("^%s*(%S+)%s*$")~=alias then return end
   fn(p)
  end)
 end
 command("/fly",start);command("/unfly",function(p)stop(p,"command")end)
 remote.OnServerEvent:Connect(function(p,direction)
  local s=active[p];if not s then return end
  local now=os.clock();if now-s.lastPacket<.035 then return end;s.lastPacket=now
  if typeof(direction)~="Vector3" or not (math.abs(direction.X)<=1.01 and math.abs(direction.Y)<=1.01 and math.abs(direction.Z)<=1.01) then return end
  local m=direction.Magnitude;if m>1 then direction=direction/m end
  s.last=now;s.velocity.VectorVelocity=direction*SPEED
  local flat=Vector3.new(direction.X,0,direction.Z)
  if flat.Magnitude>.05 then s.orientation.CFrame=CFrame.lookAt(Vector3.zero,flat) end
 end)
 RunService.Heartbeat:Connect(function()
  for p,s in pairs(active)do
   if p.Character~=s.char or not s.root.Parent or s.hum.Health<=0 or s.root.Anchored or s.hum.SeatPart or s.char:GetAttribute("Mounted") or isFrozen(p) then stop(p,"state")
   elseif os.clock()-s.last>.45 then s.velocity.VectorVelocity=Vector3.zero end
  end
 end)
 local function bind(p)
  p:SetAttribute("AdminFlying",false)
  p.CharacterRemoving:Connect(function()stop(p,"respawn")end)
 end
 Players.PlayerAdded:Connect(bind);Players.PlayerRemoving:Connect(function(p)stop(p,"leave")end)
 for _,p in ipairs(Players:GetPlayers())do bind(p)end
 print("[Ascension] Admin flight ready: /fly and /unfly")
end
return Flight