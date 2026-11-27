-- ASCENSION BOSS ATTACK PREVIEW V3
-- Reflects server-owned boss hazard position/radius/duration; no hit logic.
-- Fully world-space 3D, no 2D UI and no client-authoritative remotes.
local Players=game:GetService("Players")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Run=game:GetService("RunService")
local localPlayer=Players.LocalPlayer
local enemies=workspace:WaitForChild("Enemies")
local overlay=Instance.new("Folder")
overlay.Name="LocalBossHazardWarningsV3";overlay.Parent=workspace
local tracked=setmetatable({},{__mode="k"})
local observed=0
local frames=0
local parts=0
local created=0
local function visible(pos)
 local char=localPlayer.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 return root and (root.Position-pos).Magnitude<195
end
local function seg(parent,label,cf,sz,color)
 local p=Instance.new("Part")
 p.Name=label;p.Size=sz;p.CFrame=cf;p.Anchored=true
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.CastShadow=false;p.Material=Enum.Material.Neon
 p.Color=color;p.Transparency=.20;p.Parent=parent
 parts+=1
 return p
end
local function ring(parent,pos,r,color,duration,name,low)
 local count=low and 9 or 20
 for i=1,count do
  local angle=i*math.pi*2/count
  local vec=Vector3.new(math.cos(angle),0,math.sin(angle))
  local tangent=Vector3.new(-vec.Z,0,vec.X)
  local center=pos+vec*r
  local cf=CFrame.lookAt(center,center+tangent)
  local length=2*math.pi*r/count*.86
  local shape=seg(parent,name,cf,Vector3.new(.42,.17,length),color)
  Tween:Create(shape,TweenInfo.new(duration,Enum.EasingStyle.Linear),
   {Transparency=.88,CFrame=cf+Vector3.new(0,.35,0)}):Play()
 end
end
local function hazard(model)
 if not model.Parent then return end
 local point=model:GetAttribute("BossHazardPoint")
 local radius=tonumber(model:GetAttribute("BossHazardRadius"))
 local duration=tonumber(model:GetAttribute("BossHazardDuration"))
 local tint=model:GetAttribute("BossHazardColor")
 local inner=tonumber(model:GetAttribute("BossHazardInnerRadius")) or 0
 if typeof(point)~="Vector3" or typeof(tint)~="Color3"
   or not radius or radius<1 or radius>100
   or not duration or duration<.05 or duration>12 then return end
 if not visible(point) then return end
 local char=localPlayer.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 local low=localPlayer:GetAttribute("PerformanceMode")=="Low"
  or (root and (root.Position-point).Magnitude>110)
 local folder=Instance.new("Model")
 folder.Name="BossDanger_"..model.Name
 folder:SetAttribute("BossId",model.Name)
 folder:SetAttribute("Radius",radius)
 folder:SetAttribute("Duration",duration)
 folder.Parent=overlay
 local pos=point+Vector3.new(0,.54,0)
 ring(folder,pos,radius,tint,duration,"OuterDamageBoundary",low)
 if inner>1 then ring(folder,pos,inner,tint,duration,"InnerSafeBoundary",low)end
 local core=seg(folder,"Real3DWarningCenter",CFrame.new(pos),Vector3.new(1,.28,1),tint)
 core.Shape=Enum.PartType.Ball
 Tween:Create(core,TweenInfo.new(duration,Enum.EasingStyle.Quad),
  {Transparency=1,Size=Vector3.new(2,.18,2)}):Play()
 -- At final 0.15 sec the ring flashes to emphasize the actual hit moment.
 task.delay(math.max(.05,duration-.22),function()
  if folder.Parent then
   for _,p in ipairs(folder:GetChildren())do if p:IsA("BasePart")then p.Transparency=.07 end end
  end
 end)
 Debris:AddItem(folder,duration+.18)
 observed+=1;created+=1
 overlay:SetAttribute("HazardsObserved",observed)
 overlay:SetAttribute("VisualPartsCreated",parts)
 overlay:SetAttribute("LastBoss",model.Name)
end
local function cast(model)
 if not model.Parent then return end
 local root=model:FindFirstChild("HumanoidRootPart")
 if not root or not visible(root.Position)then return end
 local dur=math.clamp(tonumber(model:GetAttribute("CastDur")) or .6,.1,2.8)
 local col=model:GetAttribute("BossCastColor")
 if typeof(col)~="Color3" then col=Color3.fromRGB(247,169,95)end
 local f=Instance.new("Model");f.Name="BossChannel_"..model.Name;f.Parent=overlay
 local pos=root.Position+Vector3.new(0,root.Size.Y+3,0)
 ring(f,pos,math.clamp(root.Size.X*1.2,3,12),col,dur,"BossChannelRune",
  localPlayer:GetAttribute("PerformanceMode")=="Low")
 Debris:AddItem(f,dur+.1)
 overlay:SetAttribute("BossCastsObserved",(overlay:GetAttribute("BossCastsObserved")or 0)+1)
end
local function watch(model)
 if not model:IsA("Model") then return end
 if tracked[model]then return end
 tracked[model]=true
 local a=model:GetAttributeChangedSignal("BossHazardSequence"):Connect(function()
  task.defer(hazard,model)
 end)
 local b=model:GetAttributeChangedSignal("Cast"):Connect(function()
  task.defer(cast,model)
 end)
 model.Destroying:Connect(function()
  a:Disconnect();b:Disconnect();tracked[model]=nil
 end)
end
for _,m in ipairs(enemies:GetChildren())do watch(m)end
enemies.ChildAdded:Connect(watch)
print("[Ascension] Boss Danger V3 READY — accurate world-space area warnings and cast runes")