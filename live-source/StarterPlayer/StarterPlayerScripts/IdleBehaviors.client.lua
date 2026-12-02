-- Idle human behaviours. Stand still for a while and your character does what a person does: looks around,
-- stretches, rolls a shoulder, loosens the neck, scratches their head, glances at their hand, shifts weight.
-- Cosmetic layer on top of the locomotion pose; any movement, input, hit or inspection cancels it within a blink.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer

local FIELDS={"rs","re","rw","ls","le","lw","w","n"}
local SC={th=0,sh=0}
local NAMES={}
for _,f in ipairs(FIELDS) do for i=1,3 do NAMES[#NAMES+1]=f..i end end
for k in pairs(SC) do NAMES[#NAMES+1]=k end
local function mk(t,T)
 local k={t=t}
 for _,f in ipairs(FIELDS) do local a=T[f] or {};k[f.."1"]=a[1] or 0;k[f.."2"]=a[2] or 0;k[f.."3"]=a[3] or 0 end
 for name,d in pairs(SC) do k[name]=T[name] or d end
 return k
end
local function sample(keys,t)
 local n=#keys;local i=1
 while i<n-1 and t>=keys[i+1].t do i+=1 end
 local k0,k1,km,kp=keys[i],keys[i+1],keys[i-1],keys[i+2]
 local dt=k1.t-k0.t
 local s=math.clamp((t-k0.t)/dt,0,1);local s2=s*s;local s3=s2*s
 local h00,h10,h01,h11=2*s3-3*s2+1,s3-2*s2+s,-2*s3+3*s2,s3-s2
 local o={}
 for _,name in ipairs(NAMES) do
  local p0,p1=k0[name],k1[name]
  local m0=km and (p1-km[name])/(k1.t-km.t) or 0
  local m1=kp and (kp[name]-p0)/(kp.t-k0.t) or 0
  o[name]=h00*p0+h10*dt*m0+h01*p1+h11*dt*m1
 end
 return o
end

local B={ -- name -> keys (angles in radians, same joint axes as the rest of the project)
 lookAround={mk(0,{}),
  mk(.7,{n={0,.75,0},w={0,.18,0},sh=.1}),mk(1.5,{n={.04,.8,0},w={0,.2,0},sh=.1}),
  mk(2.5,{n={-.02,-.8,0},w={0,-.22,0},sh=-.1}),mk(3.2,{n={0,-.75,0},w={0,-.2,0},sh=-.1}),
  mk(4.0,{n={.05,0,0}}),mk(4.6,{})},
 stretch={mk(0,{}),
  mk(.6,{rs={1.8,0,-.4},ls={1.8,0,.4},re={.3},le={.3},w={.1,0,0},n={.1,0,0}}),
  mk(1.4,{rs={3.0,0,-.5},ls={3.0,0,.5},re={.1},le={.1},rw={.3},lw={.3},w={.3,.05,0},n={.35,0,0},th=-.03}),
  mk(2.3,{rs={3.05,0,-.55},ls={3.05,0,.55},re={.1},le={.1},w={.38,.05,0},n={.4,0,0},th=-.04}),
  mk(3.0,{rs={.5,0,-.2},ls={.5,0,.2},re={.5},le={.5},w={-.14,0,0},n={-.1,0,0},th=.09}),
  mk(3.8,{w={-.04,0,0},th=.03}),mk(4.4,{})},
 shoulderRoll={mk(0,{}),
  mk(.45,{rs={-.15,0,.22},ls={.1,0,.05},w={0,.05,0}}),mk(.9,{rs={-.3,0,.05},ls={.05,0,.1},w={0,.08,0}}),
  mk(1.35,{ls={-.15,0,-.22},rs={.1,0,-.05},w={0,-.05,0}}),mk(1.8,{ls={-.3,0,-.05},rs={.05,0,-.1},w={0,-.08,0}}),
  mk(2.4,{})},
 neckLoosen={mk(0,{}),
  mk(.7,{n={0,0,.4}}),mk(1.3,{n={.15,0,.35}}),mk(2.0,{n={0,0,-.4}}),mk(2.7,{n={.18,0,-.35}}),
  mk(3.3,{n={.1,0,0}}),mk(3.9,{})},
 scratchHead={mk(0,{}),
  mk(.7,{rs={2.5,.1,-.3},re={2.0},rw={.2},n={.08,0,.12}}),
  mk(1.0,{rs={2.7,.1,-.3},re={2.3},rw={.3},n={.1,0,.14},w={.03,0,0}}),
  mk(1.35,{rs={2.62,.1,-.3},re={2.35},rw={-.1},n={.1,0,.14}}),mk(1.7,{rs={2.7,.1,-.3},re={2.3},rw={.3},n={.1,0,.14}}),
  mk(2.05,{rs={2.62,.1,-.3},re={2.35},rw={-.1},n={.1,0,.14}}),mk(2.4,{rs={2.7,.1,-.3},re={2.3},rw={.3},n={.1,0,.14}}),
  mk(3.1,{rs={.4,0,-.15},re={.4}}),mk(3.7,{})},
 checkHand={mk(0,{}),
  mk(.7,{rs={.9,.2,-.2},re={1.55},rw={.35},n={.4,0,0},w={-.06,.05,0},th=.04}),
  mk(1.4,{rs={.95,.25,-.2},re={1.6},rw={.4,0,.35},n={.42,.05,0},w={-.07,.05,0},th=.04}),
  mk(2.1,{rs={.9,.2,-.2},re={1.55},rw={.3,0,-.35},n={.4,-.05,0},w={-.06,.05,0},th=.04}),
  mk(2.8,{rs={.4,.1,-.1},re={.8},n={.1,0,0}}),mk(3.4,{})},
 weightShift={mk(0,{}),
  mk(.8,{sh=1,th=.07,w={0,0,.05},n={0,0,-.05}}),mk(2.0,{sh=1,th=.07,w={0,0,.05},n={0,0,-.05}}),
  mk(3.0,{sh=-1,th=.06,w={0,0,-.05},n={0,0,.05}}),mk(3.8,{})},
}
local NAMES_B={}
for k in pairs(B) do NAMES_B[#NAMES_B+1]=k end
local DUR={}
for k,v in pairs(B) do DUR[k]=v[#v].t end

local JOINTS={"RightShoulder","RightElbow","RightWrist","LeftShoulder","LeftElbow","LeftWrist","Waist","Neck","RightHip","LeftHip","RightKnee","LeftKnee","Root"}
local items={}
local function apply(item,offset)
 local j=item.joint;local cur=j.Transform;local base=cur
 if item.last and cur==item.last then base=item.base end
 item.base=base;item.last=base*offset;j.Transform=item.last
end
local function release()
 for _,item in pairs(items) do
  if item.joint.Parent and item.last and item.joint.Transform==item.last then item.joint.Transform=item.base end
 end
 table.clear(items)
end

local rng=Random.new()
local idle=0
local nextAt=rng:NextNumber(7,12)
local cur -- {name,start}
local last
local env=0 -- smoothed 0..1 applicability
local lastHp
local interrupted=0

local function interrupt() interrupted=os.clock() end
UIS.InputBegan:Connect(function(i,p)
 if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.Keyboard or i.UserInputType==Enum.UserInputType.Gamepad1 then interrupt() end
end)

Run:BindToRenderStep("IdleBehaviors",Enum.RenderPriority.Character.Value+3,function(dt)
 dt=math.clamp(dt,0,.05)
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not hum or not root or hum.Health<=0 or hum.RigType~=Enum.HumanoidRigType.R15 then idle=0;cur=nil;if next(items) then release() end return end
 local gui=player:FindFirstChild("PlayerGui")
 local wi=gui and gui:FindFirstChild("WeaponInspection")
 local busy=hum.MoveDirection.Magnitude>.05 or root.AssemblyLinearVelocity.Magnitude>1.5 or hum.Sit or hum.FloorMaterial==Enum.Material.Air
  or (wi and wi.Enabled) or player:GetAttribute("ShadowRiftActive") or os.clock()-interrupted<.4
 if lastHp and hum.Health<lastHp-.5 then busy=true end
 lastHp=hum.Health
 if busy then idle=0;cur=nil;nextAt=rng:NextNumber(7,12) else idle+=dt end
 if not cur and idle>=nextAt then
  local pick
  repeat pick=NAMES_B[rng:NextInteger(1,#NAMES_B)] until pick~=last or #NAMES_B==1
  last=pick;cur={name=pick,start=os.clock()}
 end
 local targetEnv=(cur and not busy) and 1 or 0
 env+=(targetEnv-env)*math.clamp(dt*(targetEnv==1 and 7 or 14),0,1) -- leaves much faster than it arrives
 if cur then
  local t=os.clock()-cur.start
  if t>=DUR[cur.name] then cur=nil;idle=0;nextAt=rng:NextNumber(8,15) end
 end
 if not cur and env<.004 then if next(items) then release() end return end
 if not cur then return end
 if not next(items) then
  for _,name in ipairs(JOINTS) do
   local j=char:FindFirstChild(name,true)
   if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then items[name]={joint=j} end
  end
 end
 local s=sample(B[cur.name],math.min(os.clock()-cur.start,DUR[cur.name]))
 local thR,thL=s.th*(1-.45*s.sh),s.th*(1+.45*s.sh)
 local drop=2.2*(1-math.cos((thR+thL)*.5))
 local M={
  RightShoulder=CFrame.Angles(s.rs1,s.rs2,s.rs3),RightElbow=CFrame.Angles(s.re1,s.re2,s.re3),RightWrist=CFrame.Angles(s.rw1,s.rw2,s.rw3),
  LeftShoulder=CFrame.Angles(s.ls1,s.ls2,s.ls3),LeftElbow=CFrame.Angles(s.le1,s.le2,s.le3),LeftWrist=CFrame.Angles(s.lw1,s.lw2,s.lw3),
  Waist=CFrame.Angles(s.w1,s.w2,s.w3+.025*s.sh),Neck=CFrame.Angles(s.n1,s.n2,s.n3),
  RightHip=CFrame.Angles(thR,0,0),LeftHip=CFrame.Angles(thL,0,0),RightKnee=CFrame.Angles(-2*thR,0,0),LeftKnee=CFrame.Angles(-2*thL,0,0),
  Root=CFrame.new(0,-drop,0),
 }
 for name,item in pairs(items) do
  if item.joint.Parent then apply(item,CFrame.identity:Lerp(M[name] or CFrame.identity,env)) end
 end
end)
print("[Ascension] Idle behaviours ready")
