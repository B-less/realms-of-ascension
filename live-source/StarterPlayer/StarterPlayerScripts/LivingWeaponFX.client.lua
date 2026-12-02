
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
local resetPose
local function findJoint(char,name)
 local obj=char:FindFirstChild(name,true)
 return obj and (obj:IsA("AnimationConstraint") or obj:IsA("Motor6D")) and obj or nil
end
-- ===== Human inspection pose: keyframes -> Hermite spline (continuous velocity, so no robotic stops) =====
-- Sequence: glance down at the hand, lift, present, sight down the blade, check the edge with the off-hand,
-- wrist flip and catch, settle. Rare weapons add a crouch, a rise with the blade overhead and an exhale.
-- Layered on top: breathing, hand tremor, weight shift, and the head tracking the blade with a spring.
local FIELDS={"rs","re","rw","ls","le","lw","w","n"}
local SCAL={th=0,sh=0,ex=2.3,ey=2.0,ez=-6,fw=.1,fov=62,ga=.5,gw=.4}
local NAMES={}
for _,f in ipairs(FIELDS) do for i=1,3 do NAMES[#NAMES+1]=f..i end end
for name in pairs(SCAL) do NAMES[#NAMES+1]=name end
local function mk(t,T)
 local k={t=t}
 for _,f in ipairs(FIELDS) do local a=T[f] or {};k[f.."1"]=a[1] or 0;k[f.."2"]=a[2] or 0;k[f.."3"]=a[3] or 0 end
 for name,d in pairs(SCAL) do k[name]=T[name] or d end
 if T.cam then k.ex,k.ey,k.ez,k.fw,k.fov=T.cam[1],T.cam[2],T.cam[3],T.cam[4],T.cam[5] end
 return k
end
local BASE_KEYS={
 mk(0,{cam={2.3,2.1,-6.3,.05,64}}),
 mk(.5,{rs={.45,.1,-.15},re={.5},rw={.1},w={-.03,.06,0},n={.12,-.12,0},th=.05,sh=.4,ga=.1,gw=.7,cam={2.2,2.0,-5.6,.2,60}}),
 mk(1.3,{rs={1.2,.2,-.3},re={1.0},rw={.3,0,.25},ls={.5,-.1,.2},le={.4},w={-.08,.14,0},n={.2,-.1,0},th=.1,sh=.2,ga=.5,gw=.8,cam={1.9,1.8,-4.6,.5,56}}),
 mk(2.1,{rs={1.62,.12,-.18},re={.25},rw={.08,0,.1},ls={.7,-.2,.3},le={.9},w={.04,-.1,0},th=.14,sh=-.2,ga=1,gw=.9,cam={1.1,1.7,-3.6,.8,50}}),
 mk(3.0,{rs={1.1,.35,-.45},re={1.35},rw={.45,0,-.55},ls={1.0,-.5,.65},le={1.6},lw={.25},w={-.14,-.28,0},th=.12,sh=0,ga=.35,gw=.9,cam={.8,1.9,-2.7,.9,46}}),
 mk(3.8,{rs={1.35,.1,-.3},re={.95},rw={.2},ls={.35,0,.15},le={.3},w={-.06,.04,0},th=.08,sh=.2,ga=.2,gw=.7,cam={2.1,1.8,-4.4,.35,56}}),
 mk(4.5,{rs={1.0,.15,-.2},re={.9},rw={.15},ls={.2},w={-.05,.05,0},th=.05,sh=.3,ga=.2,gw=.4,cam={2.3,2.0,-5.6,.1,60}}),
 mk(5.4,{cam={2.3,2.1,-6.2,.05,64},gw=.2}),
}
local RARE_KEYS={
 BASE_KEYS[1],BASE_KEYS[2],BASE_KEYS[3],BASE_KEYS[4],BASE_KEYS[5],
 mk(4.0,{rs={.9,.2,-.4},re={1.6},ls={.9,0,.4},le={1.5},w={-.2,0,0},th=.5,sh=0,ga=.6,gw=.8,cam={1.6,.5,-4.2,.6,52}}),
 mk(4.9,{rs={2.75,.1,-.15},re={.2},rw={.2},ls={.5,0,1.0},le={.3},w={.38,0,0},th=-.02,sh=0,ga=1,gw=1,cam={1.2,.35,-5.2,.7,50}}),
 mk(5.7,{rs={2.85,.1,-.15},re={.15},rw={.2},ls={.55,0,1.1},le={.25},w={.46,0,0},th=-.03,sh=0,ga=1,gw=1,cam={1.0,.2,-5.6,.8,48}}),
 mk(6.3,{rs={1.3,.1,-.3},re={.9},ls={.3},w={-.12,0,0},th=.14,sh=.2,ga=.4,gw=.5,cam={2.0,1.9,-5.2,.3,58}}),
 mk(7.4,{cam={2.3,2.1,-6.2,.05,64},gw=.2}),
}
local function sample(keys,t)
 local n=#keys;local i=1
 while i<n-1 and t>=keys[i+1].t do i+=1 end
 local k0,k1,km,kp=keys[i],keys[i+1],keys[i-1],keys[i+2]
 local dt=k1.t-k0.t
 local s=math.clamp((t-k0.t)/dt,0,1);local s2=s*s;local s3=s2*s
 local h00,h10,h01,h11=2*s3-3*s2+1,s3-2*s2+s,-2*s3+3*s2,s3-s2
 local out={}
 for _,name in ipairs(NAMES) do
  local p0,p1=k0[name],k1[name]
  local m0=km and (p1-km[name])/(k1.t-km.t) or 0
  local m1=kp and (kp[name]-p0)/(kp.t-k0.t) or 0
  out[name]=h00*p0+h10*dt*m0+h01*p1+h11*dt*m1
 end
 return out
end
local function springStep(st,key,target,dt,w)
 local x,v=st[key] or 0,st[key.."v"] or 0
 v+=(w*w*(target-x)-2*w*v)*dt
 st[key]=x+v*dt;st[key.."v"]=v
end
local JOINTS={"RightShoulder","RightElbow","RightWrist","LeftShoulder","LeftElbow","LeftWrist","Waist","Neck","RightHip","LeftHip","RightKnee","LeftKnee","Root"}
local function applyOffset(item,offset)
 local j=item.joint
 local cur=j.Transform
 local base=cur
 if item.last and cur==item.last then base=item.base end -- we wrote it and nobody refreshed it: do not compound
 item.base=base
 local out=base*offset
 item.last=out
 j.Transform=out
end
resetPose=function()
 for _,item in pairs(poseJoints) do
  if item.joint and item.joint.Parent and item.last and item.joint.Transform==item.last then item.joint.Transform=item.base end
 end
 table.clear(poseJoints)
end
local function poseInspect(dt)
 if not inspect then return end
 dt=math.clamp(dt,0,.05)
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local held=char and char:FindFirstChild("HeldWeapon")
 if not hum or hum.Health<=0 or hum.MoveDirection.Magnitude>.15 or hum.Sit or player:GetAttribute("ShadowRiftActive") or held~=inspect.model then
  if close then close() end;return
 end
 local st=hum:GetState()
 if hum.Health<(inspect.hp or hum.Health)-.5 or st==Enum.HumanoidStateType.Freefall or st==Enum.HumanoidStateType.Jumping or st==Enum.HumanoidStateType.Flying then
  if close then close() end;return -- a person stops admiring a sword when they get hit or leave the ground
 end
 inspect.hp=math.max(inspect.hp or 0,hum.Health)
 if not next(poseJoints) then
  for _,name in ipairs(JOINTS) do
   local j=findJoint(char,name)
   if j then poseJoints[name]={joint=j} end
  end
 end
 local t=os.clock()-inspect.start
 if t>=inspect.duration then if close then close() end;return end
 local s=sample(inspect.rare and RARE_KEYS or BASE_KEYS,t)
 inspect.cam={ex=s.ex,ey=s.ey,ez=s.ez,fw=s.fw,fov=s.fov}
 local blend=ease(t/.3)*(1-ease((t-(inspect.duration-.6))/.55))
 local breath=math.sin(t*1.8)
 local function nz(f,seed) return math.noise(t*f,seed,0) end
 -- stance: knees and hips share the load, weight rolls toward one foot
 local thR,thL=s.th*(1-.45*s.sh),s.th*(1+.45*s.sh)
 local drop=2.2*(1-math.cos((thR+thL)*.5))
 -- head tracks the blade (spring), the way eyes lead and the neck follows
 local head=char:FindFirstChild("Head");local torso=char:FindFirstChild("UpperTorso")
 local hs=inspect.head or {};inspect.head=hs
 local yawT,pitT=0,0
 if head and torso and inspect.handle.Parent then
  local length=inspect.blade.Size.Y
  local pos=inspect.handle.CFrame*CFrame.new(0,0,-.8-length*math.clamp(s.ga,0,1))
  local d=torso.CFrame:VectorToObjectSpace(pos.Position-head.Position)
  yawT=math.clamp(math.atan2(-d.X,-d.Z),-.9,.9)*.8*s.gw+.04*nz(1.7,11)
  pitT=math.clamp(math.atan2(d.Y,math.sqrt(d.X*d.X+d.Z*d.Z)),-.6,.6)*.8*s.gw+.03*nz(1.3,12)
 end
 springStep(hs,"yaw",yawT,dt,10);springStep(hs,"pit",pitT,dt,8)
 local roll=inspect.rare and 0 or math.pi*2*ease((t-3.65)/.55)
 local M={
  RightShoulder=CFrame.Angles(s.rs1+.02*nz(1.1,1),s.rs2+.015*nz(.9,2),s.rs3),
  RightElbow=CFrame.Angles(s.re1+.02*nz(1.3,3),s.re2,s.re3),
  RightWrist=CFrame.Angles(s.rw1+.025*nz(1.9,4),s.rw2,s.rw3+roll),
  LeftShoulder=CFrame.Angles(s.ls1,s.ls2,s.ls3+.01*breath),
  LeftElbow=CFrame.Angles(s.le1,s.le2,s.le3),
  LeftWrist=CFrame.Angles(s.lw1,s.lw2,s.lw3),
  Waist=CFrame.Angles(s.w1+.014*breath,s.w2,s.w3+.03*s.sh),
  Neck=CFrame.Angles(s.n1+hs.pit,s.n2+hs.yaw,s.n3),
  RightHip=CFrame.Angles(thR,0,0),LeftHip=CFrame.Angles(thL,0,0),
  RightKnee=CFrame.Angles(-2*thR,0,0),LeftKnee=CFrame.Angles(-2*thL,0,0),
  Root=CFrame.new(0,-drop+.012*breath,0),
 }
 for name,item in pairs(poseJoints)do
  if item.joint.Parent then
   applyOffset(item,CFrame.identity:Lerp(M[name] or CFrame.identity,blend))
  end
 end
 -- a glint runs along the edge when the blade is checked (and at the tip on the awakening)
 local g=inspect.glint
 if g and inspect.handle.Parent then
  local u,u2=(t-2.55)/.9,inspect.rare and (t-5.4)/.5 or -1
  local vis,along=0,0
  if u>0 and u<1 then along=u;vis=math.sin(u*math.pi) end
  if u2>0 and u2<1 then along=1;vis=math.max(vis,math.sin(u2*math.pi)) end
  g.CFrame=inspect.handle.CFrame*CFrame.new(0,.12,-.8-inspect.blade.Size.Y*along)
  g.Transparency=1-vis*.9;g.Size=Vector3.one*(.12+.3*vis)
 end
 inspect.phase=(t<.5 and "GLANCE") or (t<1.6 and "PRESENT") or (t<2.6 and "SIGHT") or (t<3.6 and "EDGE") or (inspect.rare and t>=4 and t<6.3 and "ASCENSION") or (t<4.5 and "FLIP") or "RETURN"
end

local gui=Instance.new("ScreenGui");gui.Name="WeaponInspection";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.Enabled=false;gui.Parent=player:WaitForChild("PlayerGui")
local title=Instance.new("TextLabel");title.Name="CinematicTitle";title.Size=UDim2.new(.64,0,0,32);title.Position=UDim2.new(.18,0,.07,0);title.BackgroundTransparency=1;title.Font=Enum.Font.GothamBold;title.TextColor3=Color3.new(1,1,1);title.TextScaled=false;title.TextSize=22;title.TextStrokeTransparency=.55;title.Parent=gui
local hint=Instance.new("TextButton");hint.Name="InspectionCancel";hint.Size=UDim2.new(.46,0,0,30);hint.Position=UDim2.new(.27,0,.88,0);hint.BackgroundTransparency=.35;hint.BackgroundColor3=Color3.fromRGB(17,19,32);hint.Text="T / TAP TO PUT AWAY  |  MOVE TO CANCEL";hint.Font=Enum.Font.GothamBold;hint.TextColor3=Color3.fromRGB(230,231,246);hint.TextScaled=false;hint.TextSize=14;hint.Parent=gui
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
  start=os.clock(),duration=rare and 7.4 or 5.4,hp=hum.Health,glint=makePart(folder,Color3.new(1,1,1),Vector3.one*.12),camera=camera,
  oldType=camera and camera.CameraType,oldSubject=camera and camera.CameraSubject,
  oldFOV=camera and camera.FieldOfView,
 }
 title.Text=string.upper(family)..(rare and "  /  ASCENDED WEAPON AWAKENING" or "  /  EXAMINING THE BLADE")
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
Run:BindToRenderStep("LivingWeaponInspectPose",Enum.RenderPriority.Character.Value+5,poseInspect)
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
    local c=state.cam or {ex=2.25,ey=2.2,ez=-6.1,fw=.1,fov=62}
    local cdt=math.clamp(now-(state.lastCam or now-.03),.001,.1);state.lastCam=now
    local sway=Vector3.new(math.noise(t*.5,3,0),math.noise(t*.45,5,0)*.6,math.noise(t*.4,7,0))*(.12+.2*rare)
    local eye=rootCF:PointToWorldSpace(Vector3.new(c.ex,c.ey,c.ez))+sway
    local chest=state.root.Position+Vector3.new(0,1.4,0)
    local wmid=(base*CFrame.new(0,0,-.8-length*.55)).Position
    local aim=chest:Lerp(wmid,math.clamp(c.fw,0,1))
    state.focus=(state.focus or aim):Lerp(aim,math.clamp(cdt*6,0,1))
    local focal=state.focus
    local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={player.Character,state.folder}
    local hit=workspace:Raycast(chest,eye-chest,params)
    if hit then eye=hit.Position+(chest-hit.Position).Unit*.5 end
    local desired=CFrame.lookAt(eye,focal)
    state.camera.CFrame=state.camera.CFrame:Lerp(desired,math.clamp(cdt*7,0,1))
    state.camera.FieldOfView+=(c.fov-state.camera.FieldOfView)*math.clamp(cdt*5,0,1)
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
