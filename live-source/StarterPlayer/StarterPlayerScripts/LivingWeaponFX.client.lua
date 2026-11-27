
-- Client-side living weapons and cinematic inspection. No combat authority.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local CAS=game:GetService("ContextActionService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local colors={Inferno=Color3.fromRGB(255,83,21),Radiant=Color3.fromRGB(255,200,65),Abyssal=Color3.fromRGB(146,42,255),Nature=Color3.fromRGB(132,230,42),Frost=Color3.fromRGB(74,213,255)}
local states={}
local inspect
local choreography={
 Inferno={speed=1.6,roll=.55,pitch=.40},Radiant={speed=.75,roll=.25,pitch=.22},
 Abyssal={speed=-1.3,roll=.75,pitch=.55},Nature={speed=.55,roll=.35,pitch=.18},
 Frost={speed=1.05,roll=.45,pitch=.30},
}
local inspectCount=0
local poseJoints={}
local close
local function ease(x)
 x=math.clamp(x,0,1);return x*x*(3-2*x)
end
local function resetPose()
 for _,item in pairs(poseJoints) do
  if item.joint and item.joint.Parent then item.joint.Transform=CFrame.identity end
 end
 table.clear(poseJoints)
end
local function findJoint(char,name)
 local obj=char:FindFirstChild(name,true)
 return obj and (obj:IsA("AnimationConstraint") or obj:IsA("Motor6D")) and obj or nil
end
local function poseInspect(dt)
 if not inspect then return end
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local held=char and char:FindFirstChild("HeldWeapon")
 if not hum or hum.Health<=0 or hum.MoveDirection.Magnitude>.15 or hum.Sit or player:GetAttribute("ShadowRiftActive") or held~=inspect.model then
  if close then close() end;return
 end
 if not next(poseJoints) then
  for _,name in ipairs({"RightShoulder","RightElbow","RightWrist","LeftShoulder","LeftElbow","Waist","Neck"}) do
   local j=findJoint(char,name)
   if j then poseJoints[name]={joint=j} end
  end
 end
 local t=os.clock()-inspect.start
 if t>=inspect.duration then if close then close() end;return end
 local profile=choreography[inspect.family] or choreography.Radiant
 local up=ease(t/.55)*(1-ease((t-(inspect.duration-.55))/.5))
 local examine=ease((t-.65)/.6)
 local flourish=ease((t-1.8)/.35)*(1-ease((t-3.15)/.45))
 local rare=inspect.rare and ease((t-3.35)/.65)*(1-ease((t-5.9)/.65)) or 0
 local pulse=math.sin(t*4*math.abs(profile.speed))
 local wristRoll=(math.pi*2*ease((t-2.05)/.95))*flourish
 local motions={
  RightShoulder=CFrame.Angles(1.08*up+.15*pulse*examine,.22*math.sin(t*1.4)*up,-.30*up-.18*flourish),
  RightElbow=CFrame.Angles(.74*up+.22*math.sin(t*1.35)*examine,.08*pulse,-.12*flourish),
  RightWrist=CFrame.Angles(.24*up+.26*math.sin(t*2.1)*examine,.18*math.sin(t*profile.speed),wristRoll+.28*rare*math.sin(t*8)),
  LeftShoulder=CFrame.Angles(.52*up+.3*rare,.2*up,.28*up),
  LeftElbow=CFrame.Angles(.42*up+.18*rare,0,.08*math.sin(t*1.2)),
  Waist=CFrame.Angles(-.11*up,.15*math.sin(t*.9)*up+.3*rare,-.09*up),
  Neck=CFrame.Angles(.08*up,-.10*math.sin(t*.95),.045*up),
 }
 local blend=ease(t/.28)*(1-ease((t-(inspect.duration-.65))/.55))
 for name,item in pairs(poseJoints)do
  if item.joint.Parent then
   -- Animator refreshes Transform before PreSimulation; layer inspection without modifying C0 or rig attachments.
   local offset=CFrame.identity:Lerp(motions[name] or CFrame.identity,blend)
   item.joint.Transform=item.joint.Transform*offset
  end
 end
 inspect.phase=(rare>.4 and "ASCENSION") or (flourish>.5 and "FLIP") or (t<.7 and "DRAW") or (t<1.9 and "EXAMINE") or "RETURN"
end

local gui=Instance.new("ScreenGui");gui.Name="WeaponInspection";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.Enabled=false;gui.Parent=player:WaitForChild("PlayerGui")
local title=Instance.new("TextLabel");title.Name="CinematicTitle";title.Size=UDim2.new(.64,0,0,32);title.Position=UDim2.new(.18,0,.07,0);title.BackgroundTransparency=1;title.Font=Enum.Font.GothamBold;title.TextColor3=Color3.new(1,1,1);title.TextScaled=false;title.TextSize=22;title.TextStrokeTransparency=.55;title.Parent=gui
local hint=Instance.new("TextButton");hint.Name="InspectionCancel";hint.Size=UDim2.new(.46,0,0,30);hint.Position=UDim2.new(.27,0,.88,0);hint.BackgroundTransparency=.35;hint.BackgroundColor3=Color3.fromRGB(17,19,32);hint.Text="T / TAP TO CLOSE  |  MOVE TO CANCEL";hint.Font=Enum.Font.GothamBold;hint.TextColor3=Color3.fromRGB(230,231,246);hint.TextScaled=false;hint.TextSize=14;hint.Parent=gui
local hintCorner=Instance.new("UICorner");hintCorner.CornerRadius=UDim.new(0,10);hintCorner.Parent=hint
local line=Instance.new("Frame");line.Name="InspectionProgress";line.Size=UDim2.fromScale(0,.003);line.Position=UDim2.fromScale(0,.97);line.BackgroundColor3=Color3.new(1,1,1);line.BorderSizePixel=0;line.Parent=gui
close=function()
 local state=inspect;inspect=nil
 resetPose()
 gui.Enabled=false
 if not state then return end
 if state.hiddenGuis then
  for other in pairs(state.hiddenGuis) do if other.Parent then other.Enabled=true end end
 end
 if state.folder then state.folder:Destroy() end
 if state.attachment then state.attachment:Destroy() end
 if state.light then state.light:Destroy() end
 if state.highlight then state.highlight:Destroy() end
 local camera=state.camera
 if camera and camera.Parent and camera.CameraType==Enum.CameraType.Scriptable then
  camera.CameraType=state.oldType or Enum.CameraType.Custom
  if state.oldSubject and state.oldSubject.Parent then camera.CameraSubject=state.oldSubject end
  camera.FieldOfView=state.oldFOV or 70
 end
end
hint.Activated:Connect(function()close()end)
local function makePart(parent,color,size,shape)
 local p=Instance.new("Part");p.Name="LivingEnergy";p.Material=Enum.Material.Neon;p.Color=color;p.Size=size;p.Shape=shape or Enum.PartType.Ball;p.Anchored=true;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=parent;return p
end
local function emitter(parent,color,family)
 local e=Instance.new("ParticleEmitter");e.Name="LivingParticles";e.Texture=family=="Inferno" and "rbxasset://textures/particles/fire_main.dds" or "rbxasset://textures/particles/sparkles_main.dds";e.Color=ColorSequence.new(color,Color3.new(1,1,1));e.LightEmission=.8;e.Lifetime=NumberRange.new(.35,.8);e.Speed=NumberRange.new(.5,2.6);e.Acceleration=Vector3.new(0,2,0);e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-150,150);e.SpreadAngle=Vector2.new(120,120);e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(.4,.28),NumberSequenceKeypoint.new(1,0)});e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.15),NumberSequenceKeypoint.new(1,1)});e.Rate=0;e.Parent=parent;return e
end
local function cleanup(p) local s=states[p];if s then s.folder:Destroy();states[p]=nil end end
local function setup(p,m,h,b,family)
 cleanup(p)
 local folder=Instance.new("Folder");folder.Name="LocalLivingWeapon_"..p.UserId;folder.Parent=workspace
 local col=m:GetAttribute("SwordEffectColor") or colors[family] or Color3.fromRGB(170,120,255)
 local s={model=m,handle=h,blade=b,family=family,folder=folder,color=col,orbits={},emitters={},born=os.clock()}
 for i=1,6 do local shape=(family=="Frost" or family=="Abyssal" or family=="Nature") and Enum.PartType.Block or Enum.PartType.Ball;local q=makePart(folder,col,Vector3.new(.11,.27,.11),shape);local e=emitter(q,col,family);table.insert(s.orbits,q);table.insert(s.emitters,e);e:Emit(5) end
 states[p]=s;return s
end
local function openInspect()
 if inspect then close();return end
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local m=char and char:FindFirstChild("HeldWeapon")
 local h=m and m:FindFirstChild("Handle");local b=m and m:FindFirstChild("Blade")
 local root=char and char:FindFirstChild("HumanoidRootPart")
 local family=m and m:GetAttribute("SwordMeshFamily")
 if not root or not hum or hum.Health<=0 or hum.MoveDirection.Magnitude>.15 or not h or not b or not family or player:GetAttribute("ShadowRiftActive") then return end
 if not findJoint(char,"RightShoulder") or not findJoint(char,"RightWrist") then return end
 local col=m:GetAttribute("SwordEffectColor") or colors[family] or Color3.new(1,1,1)
 inspectCount+=1
 local rare=inspectCount%5==0
 local folder=Instance.new("Folder");folder.Name="LocalInspectionFX_"..player.UserId;folder.Parent=workspace
 local low=player:GetAttribute("PerformanceTier")=="Low"
 local points={}
 for i=1,(low and 4 or rare and 12 or 8)do
  local kind=family=="Inferno" and Enum.PartType.Ball or Enum.PartType.Block
  local part=makePart(folder,col,Vector3.new(.09,.23,.09),kind);table.insert(points,part)
 end
 local attachment=Instance.new("Attachment");attachment.Name="InspectElementalAura";attachment.Parent=h
 local e=emitter(attachment,col,family);e.Rate=low and 12 or rare and 50 or 30;e.Lifetime=NumberRange.new(.25,.65);e.Speed=NumberRange.new(1,4);e:Emit(low and 7 or rare and 24 or 14)
 local light=Instance.new("PointLight");light.Name="InspectionGlow";light.Color=col;light.Brightness=low and .7 or 1.9;light.Range=low and 7 or 12;light.Parent=h
 local highlight=Instance.new("Highlight");highlight.Name="InspectSwordAura";highlight.Adornee=m;highlight.OutlineColor=col;highlight.FillColor=col;highlight.FillTransparency=.93;highlight.OutlineTransparency=.35;highlight.DepthMode=Enum.HighlightDepthMode.Occluded;highlight.Parent=m
 local camera=workspace.CurrentCamera
 inspect={
  model=m,handle=h,blade=b,root=root,humanoid=hum,folder=folder,orbs=points,
  attachment=attachment,light=light,highlight=highlight,color=col,family=family,rare=rare,
  start=os.clock(),duration=rare and 6.7 or 4.5,camera=camera,
  oldType=camera and camera.CameraType,oldSubject=camera and camera.CameraSubject,
  oldFOV=camera and camera.FieldOfView,
 }
 title.Text=string.upper(family)..(rare and "  /  ASCENDED WEAPON AWAKENING" or "  /  LIVE SWORD INSPECTION")
 title.TextColor3=col;line.BackgroundColor3=col;line.Size=UDim2.new(0,0,.003,0)
 gui.Enabled=true
 inspect.hiddenGuis={}
 for _,other in ipairs(gui.Parent:GetChildren())do
  if other:IsA("ScreenGui") and other~=gui and other.Enabled then
   inspect.hiddenGuis[other]=true;other.Enabled=false
  end
 end
 if camera then camera.CameraType=Enum.CameraType.Scriptable end
end
CAS:BindAction("InspectLivingWeapon",function(_,state) if state==Enum.UserInputState.Begin then openInspect() end return Enum.ContextActionResult.Sink end,true,Enum.KeyCode.T,Enum.KeyCode.ButtonR3)
CAS:SetTitle("InspectLivingWeapon","Inspect");CAS:SetPosition("InspectLivingWeapon",UDim2.new(1,-105,1,-245))
player.CharacterRemoving:Connect(close);Players.PlayerRemoving:Connect(cleanup)
Run.PreSimulation:Connect(poseInspect)
local UIS=game:GetService("UserInputService")
UIS.InputBegan:Connect(function(input,processed)
 if inspect and not processed and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.KeyCode==Enum.KeyCode.V or input.KeyCode==Enum.KeyCode.Q or input.KeyCode==Enum.KeyCode.F or input.KeyCode==Enum.KeyCode.R or input.KeyCode==Enum.KeyCode.E or input.KeyCode==Enum.KeyCode.Z) then close() end
end)
local scan=0;local elapsed=0
Run.Heartbeat:Connect(function(dt)
 elapsed+=dt;scan+=dt
 local low=player:GetAttribute("PerformanceTier")=="Low"
 if elapsed<(low and .065 or .025) then return end
 elapsed=0;local now=os.clock();local cam=workspace.CurrentCamera
 if scan>.25 then
  scan=0
  for _,p in ipairs(Players:GetPlayers()) do
   local c=p.Character;local m=c and c:FindFirstChild("HeldWeapon");local h=m and m:FindFirstChild("Handle");local b=m and m:FindFirstChild("Blade");local f=m and m:GetAttribute("SwordMeshFamily")
   local near=h and cam and (h.Position-cam.CFrame.Position).Magnitude<(low and 45 or 85)
   if f and h and b and near and (not low or p==player) then if not states[p] or states[p].model~=m then setup(p,m,h,b,f) end else cleanup(p) end
  end
 end
 for p,s in pairs(states) do
  if not s.model.Parent or not s.handle.Parent then cleanup(p);continue end
  local power=p:GetAttribute("ShadowRiftActive") and 1.8 or 1
  local length=s.blade.Size.Y;local base=s.handle.CFrame;local age=now-s.born
  for i,q in ipairs(s.orbits) do
   local visible=not low or i<=2;local a=now*(1.8+(i%2)*.6)*power+i*math.pi/3
   local z=-.8-length*(.12+.78*((now*.20+i/6)%1));local r=(.43+.20*math.sin(now*2+i))*power
   local cf=base*CFrame.new(math.cos(a)*r,math.sin(a)*r,z)*CFrame.Angles(a,a*.7,a*.4)
   q.CFrame=cf;q.Transparency=visible and (.08+.16*(.5+.5*math.sin(a))) or 1
   s.emitters[i].Rate=visible and (low and 2 or 7)*power or 0
   if age<.65 then q.Transparency=visible and math.clamp(1-age/.65,0,1) or 1 end
  end
 end
  if inspect then
   local state=inspect
   if not state.model.Parent or not player.Character or player.Character:FindFirstChild("HeldWeapon")~=state.model then close();return end
   local t=now-state.start
   if not state.lastHudScan or now-state.lastHudScan>.2 then
    state.lastHudScan=now
    for _,other in ipairs(gui.Parent:GetChildren())do
     if other:IsA("ScreenGui") and other~=gui and other.Enabled then
      state.hiddenGuis[other]=true;other.Enabled=false
     end
    end
   end
   local profile=choreography[state.family] or choreography.Radiant
   local rare=state.rare and ease((t-3.35)/.65)*(1-ease((t-5.9)/.65)) or 0
   local swing=ease((t-1.7)/.4)*(1-ease((t-3.35)/.35))
   local base=state.handle.CFrame
   local length=math.max(2,state.blade.Size.Y)
   for i,q in ipairs(state.orbs)do
    local a=t*(2.9+profile.speed)+i*math.pi*2/#state.orbs
    local dist=(.42+.2*math.sin(i+t*3))*(1+.9*rare)
    local along=-.75-length*(.2+.55*((t*.4+i/#state.orbs)%1))
    local cf=base*CFrame.new(math.cos(a)*dist,math.sin(a)*dist,along)
    if state.family=="Frost" then cf*=CFrame.Angles(t*1.3,a,a) elseif state.family=="Nature" then cf*=CFrame.Angles(0,a*2,0) else cf*=CFrame.Angles(a,a*.65,a*.3) end
    q.CFrame=cf
    q.Size=Vector3.new(.09,.23,.09)*(1+.5*swing+rare*1.3)
    q.Color=state.color:Lerp(Color3.new(1,1,1),rare*.65+.25*swing)
   end
   state.light.Brightness=(player:GetAttribute("PerformanceTier")=="Low" and .7 or 1.7)*(1+2.2*rare+.35*math.sin(t*9)^2)
   state.highlight.OutlineTransparency=math.clamp(.45-.25*rare-.16*swing,0,1)
   line.Size=UDim2.new(ease(t/state.duration),0,0,3)
   if state.camera and state.camera.Parent and state.root.Parent then
    local rootCF=state.root.CFrame
    local eye=rootCF:PointToWorldSpace(Vector3.new(2.25+.6*math.sin(t*.75)+rare*math.sin(t*1.3),2.2,-6.1+rare*1.1))
    local focal=state.root.Position+Vector3.new(0,1.4,0)
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character,state.folder}
    local hit=workspace:Raycast(focal,eye-focal,params)
    if hit then eye=hit.Position+(focal-hit.Position).Unit*.5 end
    local desired=CFrame.lookAt(eye,focal)
    state.camera.CFrame=state.camera.CFrame:Lerp(desired,math.clamp(dt*7,0,1))
    state.camera.FieldOfView=(state.oldFOV or 70)+(60-(state.oldFOV or 70))*ease(t/.5)+rare*4
   end
  end
end)
player:SetAttribute("LivingWeaponFXReady",true)

-- Local elemental awakening and confirmed enemy elimination presentation.
local R=game:GetService("ReplicatedStorage")
local remotes=R:WaitForChild("Remotes")
local attack=remotes:WaitForChild("AttackFx")
local finishColors={Inferno=Color3.fromRGB(255,85,20),Radiant=Color3.fromRGB(255,213,85),Abyssal=Color3.fromRGB(138,40,255),Nature=Color3.fromRGB(125,235,55),Frost=Color3.fromRGB(80,220,255)}
local awakened={}
local function burst(pos,col,family,large)
 local cam=workspace.CurrentCamera;if not cam or (cam.CFrame.Position-pos).Magnitude>95 then return end
 local low=player:GetAttribute("PerformanceTier")=="Low"
 local count=low and 3 or large and 12 or 6
 for i=1,count do
  local a=i*math.pi*2/count;local dir=Vector3.new(math.cos(a),.25+math.sin(i*1.7)*.18,math.sin(a))
  local q=makePart(workspace,col,Vector3.new(.16,large and 2 or .7,.16),Enum.PartType.Block)
  q.CFrame=CFrame.lookAt(pos+dir,pos+dir*2)*CFrame.Angles(math.pi/2,0,0)
  Tween:Create(q,TweenInfo.new(.45,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{CFrame=q.CFrame+dir*(large and 8 or 4),Transparency=1,Size=q.Size*1.8}):Play()
  Debris:AddItem(q,.55)
 end
 local ring=makePart(workspace,col,Vector3.new(.12,1,1),Enum.PartType.Cylinder);ring.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2);ring.Transparency=.35
 Tween:Create(ring,TweenInfo.new(.45),{Size=Vector3.new(.12,large and 18 or 9,large and 18 or 9),Transparency=1}):Play();Debris:AddItem(ring,.55)
end
attack.OnClientEvent:Connect(function(uid,kind,origin,finish,weapon)
 if kind~="Finisher" then return end
 if typeof(uid)~="number" or typeof(finish)~="Vector3" then return end
 local p=Players:GetPlayerByUserId(uid);local s=p and states[p]
 if not s then return end
 awakened[p]=os.clock()+2.4;burst(finish,s.color,s.family,false)
end)
local kill=remotes:WaitForChild("ElementalElimination",15)
if kill then kill.OnClientEvent:Connect(function(uid,pos,family)
 if typeof(pos)~="Vector3" or type(family)~="string" then return end
 local col=finishColors[family];if not col then return end
 local p=Players:GetPlayerByUserId(uid);if p then awakened[p]=os.clock()+3 end
 burst(pos,col,family,true)
end)end
Run.Heartbeat:Connect(function()
 local now=os.clock()
 for p,t in pairs(awakened) do
  local s=states[p]
  if not s or now>=t then
   if s then for _,q in ipairs(s.orbits)do q.Size=Vector3.new(.11,.27,.11) end end
   awakened[p]=nil
  else
   local k=.5+.5*math.sin(now*11)
   for i,q in ipairs(s.orbits)do q.Size=Vector3.new(.11,.27,.11)*(1.3+k*.8);q.Color=s.color:Lerp(Color3.new(1,1,1),k*.45) end
  end
 end
end)

print("[Ascension] Living weapons and cinematic inspection ready")
