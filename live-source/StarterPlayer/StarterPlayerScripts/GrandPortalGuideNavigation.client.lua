-- GRAND ASCENSION PORTAL GUIDANCE: fully 3D, individual to each player.
-- Guidance is purely cosmetic/local; only the server chooses a valid portal.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local remote=RS:WaitForChild("Remotes"):WaitForChild("PortalGuideSignal")
local grand=workspace:WaitForChild("AscensionFull3DWorld",20)
local active,conn
local token=0
local colors={
 SkygateFromCity=Color3.fromRGB(84,224,255),
 ForgeGateFromCity=Color3.fromRGB(255,142,66),
 AcademyGateFromCity=Color3.fromRGB(182,116,255),
 TitanForgeGate=Color3.fromRGB(255,148,73),
 AcademyGate=Color3.fromRGB(139,176,255),
 SkyPalaceGate=Color3.fromRGB(255,218,121),
 SkyGardenGate=Color3.fromRGB(104,229,159),
 SkyArenaGate=Color3.fromRGB(255,101,115)}
local function part(parent,name,size,cf,color,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.Material=Enum.Material.Neon;p.Color=color;p.CastShadow=false
 if shape then p.Shape=shape end
 p.Parent=parent;return p
end
local function clear()
 if conn then conn:Disconnect();conn=nil end
 if active then active:Destroy();active=nil end
 player:SetAttribute("PortalGuideNavigationActive",nil)
end
remote.OnClientEvent:Connect(function(id,label,target,guideName,role)
 if type(id)~="string" or not colors[id] or typeof(target)~="Vector3" then return end
 clear()
 token+=1
 local current=token
 local color=colors[id]
 local folder=Instance.new("Folder");folder.Name="Personal3DPortalDirections";folder.Parent=workspace
 folder:SetAttribute("AssignedPortal",id)
 folder:SetAttribute("PortalGuideLabel",label or id)
 active=folder
 -- Physical, locally rendered beacon suspended above the correct real portal.
 local center=target+Vector3.new(0,10,0)
 local beacon=part(folder,"3DGoalCrystal",Vector3.new(3.2,3.2,3.2),
  CFrame.new(center),color,Enum.PartType.Ball)
 beacon.Transparency=.15
 local light=Instance.new("PointLight")
 light.Color=color;light.Range=20;light.Brightness=1;light.Shadows=false;light.Parent=beacon
 for i=1,16 do
  local angle=i*math.pi/8
  local location=center+Vector3.new(math.cos(angle)*5.2,math.sin(angle)*5.2,0)
  part(folder,"PortalRingSegment",Vector3.new(.35,2.1,.35),
   CFrame.new(location)*CFrame.Angles(0,0,angle+math.pi/2),
   color)
 end
 local shaft=part(folder,"Floating3DArrowShaft",Vector3.new(.55,.55,3.2),CFrame.new(),color)
 local left=part(folder,"ArrowHeadLeft",Vector3.new(.55,.55,1.95),CFrame.new(),color)
 local right=part(folder,"ArrowHeadRight",Vector3.new(.55,.55,1.95),CFrame.new(),color)
 local base=part(folder,"GuidanceCompassOrb",Vector3.new(.8,.8,.8),CFrame.new(),
  Color3.fromRGB(252,241,181),Enum.PartType.Ball)
 local t=0
 local began=os.clock()
 local lifetime=80
 player:SetAttribute("PortalGuideNavigationActive",id)
 local n=0
 conn=RunService.Heartbeat:Connect(function(dt)
  if current~=token or not folder.Parent then clear();return end
  t+=dt
  local interval=player:GetAttribute("PerformanceMode")=="Low" and .22 or .09
  if t<interval then return end
  t=0
  local char=player.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  if not root then
   if os.clock()-began>lifetime then clear() end
   return
  end
  local horizontal=Vector3.new(target.X-root.Position.X,0,target.Z-root.Position.Z)
  local distance=(target-root.Position).Magnitude
  if distance<8 or os.clock()-began>lifetime then
   clear();return
  end
  local forward=horizontal.Magnitude>.2 and horizontal.Unit or root.CFrame.LookVector
  local pivot=root.Position+Vector3.new(0,6.2,0)+forward*4.2
  local frame=CFrame.lookAt(pivot,pivot+forward)
  local hover=math.sin(os.clock()*2.1)*.26
  shaft.CFrame=frame*CFrame.new(0,hover,-.15)
  left.CFrame=frame*CFrame.new(-.5,hover,-1.45)*CFrame.Angles(0,math.rad(36),0)
  right.CFrame=frame*CFrame.new(.5,hover,-1.45)*CFrame.Angles(0,math.rad(-36),0)
  base.CFrame=frame*CFrame.new(0,hover,1.85)
  -- The goal ring animates around the assigned portal in real 3D space.
  local time=os.clock()
  local wave=math.sin(time*1.7)*.45
  beacon.CFrame=CFrame.new(center+Vector3.new(0,wave,0))
 end)
 print("[Ascension] 3D waypoint active: "..id.." via "..tostring(guideName)..
  " player role="..tostring(role or "unassigned"))
end)
print("[Ascension] 3D portal route visualizer ready: private waypoint, world-space arrows")