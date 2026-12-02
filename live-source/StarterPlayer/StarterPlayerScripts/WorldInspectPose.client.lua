-- Human reaction while you study something in the world (kiosks, monuments, chests, notice boards...).
-- Hold a ProximityPrompt and your character turns toward it, the head locks on first and the shoulders follow,
-- you lean in a little, the right hand reaches out in proportion to how far the hold has progressed, and when it
-- triggers there is a short nod and the hand pulls back. Cosmetic only; it never touches gameplay.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local PPS=game:GetService("ProximityPromptService")
local player=Players.LocalPlayer

local active -- {prompt=, part=, start=, holdLen=, nod=0}
local fade=0 -- 0..1 how much of the pose is applied (spring-smoothed)
local fadeV=0
local st={} -- head/waist springs
local items={}
local JN={"RightShoulder","RightElbow","RightWrist","Waist","Neck"}

local function partOf(prompt)
 local p=prompt.Parent
 if p and p:IsA("Attachment") then p=p.Parent end
 if p and p:IsA("BasePart") then return p end
 return p and p:FindFirstChildWhichIsA("BasePart",true)
end
local function spring(tbl,key,target,dt,w)
 local x,v=tbl[key] or 0,tbl[key.."v"] or 0
 v+=(w*w*(target-x)-2*w*v)*dt
 tbl[key]=x+v*dt;tbl[key.."v"]=v
end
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

PPS.PromptButtonHoldBegan:Connect(function(prompt)
 local part=partOf(prompt)
 if not part then return end
 active={prompt=prompt,part=part,start=os.clock(),holdLen=math.max(prompt.HoldDuration,.2),nod=0}
end)
PPS.PromptButtonHoldEnded:Connect(function(prompt)
 if active and active.prompt==prompt and not active.done then active=nil end
end)
PPS.PromptTriggered:Connect(function(prompt)
 if active and active.prompt==prompt then active.done=os.clock();active.nod=1 end
end)
PPS.PromptHidden:Connect(function(prompt)
 if active and active.prompt==prompt and not active.done then active=nil end
end)

Run:BindToRenderStep("WorldInspectPose",Enum.RenderPriority.Character.Value+4,function(dt)
 dt=math.clamp(dt,0,.05)
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local gui=player:FindFirstChild("PlayerGui")
 local weaponInspect=gui and gui:FindFirstChild("WeaponInspection")
 if not hum or hum.Health<=0 or hum.Sit or (weaponInspect and weaponInspect.Enabled) or hum.MoveDirection.Magnitude>.2 then
  active=nil
 end
 if active and (not active.part.Parent or not active.prompt.Parent) then active=nil end
 -- the pose takes ~0.25 s to arrive and ~0.35 s to leave
 local target=active and 1 or 0
 if active and active.done and os.clock()-active.done>.5 then active=nil;target=0 end
 local fs={x=fade,xv=fadeV}
 spring(fs,"x",target,dt,target==1 and 16 or 11)
 fade,fadeV=fs.x,fs.xv
 if fade<.003 and not active then
  if next(items) then release() end
  return
 end
 local head=char:FindFirstChild("Head");local torso=char:FindFirstChild("UpperTorso")
 if not head or not torso then return end
 if not next(items) then
  for _,name in ipairs(JN) do
   local j=char:FindFirstChild(name,true)
   if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then items[name]={joint=j} end
  end
 end
 local pos=active and active.part.Position or st.lastPos or head.Position+head.CFrame.LookVector*4
 if active then st.lastPos=pos end
 local d=torso.CFrame:VectorToObjectSpace(pos-head.Position)
 local horiz=math.sqrt(d.X*d.X+d.Z*d.Z)
 local yaw=math.clamp(math.atan2(-d.X,-d.Z),-1.1,1.1)
 local pit=math.clamp(math.atan2(d.Y,horiz),-.7,.7)
 -- head leads, torso follows a beat later
 spring(st,"head",yaw,dt,12);spring(st,"waist",yaw*.35,dt,6);spring(st,"hp",pit,dt,9)
 local progress=0
 if active then
  progress=active.done and 1 or math.clamp((os.clock()-active.start)/active.holdLen,0,1)
  if active.nod>0 then active.nod=math.max(0,active.nod-dt*3.2) end
 end
 spring(st,"reach",progress,dt,9)
 local reach=st.reach or 0
 local nod=active and active.nod or 0
 local nodAng=math.sin((1-nod)*math.pi)*.22*(nod>0 and 1 or 0)
 local t=os.clock()
 local rightSide=d.X>-1 -- reach with the right hand unless the object is well to the left
 local lift=1.15+pit*.9 -- hand rises with the object's height
 local M={
  RightShoulder=CFrame.Angles((lift*reach)*fade,-.15*reach*fade,-.2*reach*fade),
  RightElbow=CFrame.Angles((.35+.5*(1-reach))*reach*fade+.02*math.sin(t*2.2)*fade,0,0),
  RightWrist=CFrame.Angles(.18*reach*fade,0,.12*math.sin(t*1.7)*reach*fade),
  Waist=CFrame.Angles((-.1*reach-.05*math.min(1,horiz/6))*fade,(st.waist or 0)*fade,0),
  Neck=CFrame.Angles(((st.hp or 0)*.7+nodAng-.04*reach)*fade,((st.head or 0)-(st.waist or 0))*.9*fade,0),
 }
 if not rightSide then M.RightShoulder=CFrame.identity;M.RightElbow=CFrame.identity;M.RightWrist=CFrame.identity end
 for name,item in pairs(items) do
  if item.joint.Parent then apply(item,M[name] or CFrame.identity) end
 end
end)
print("[Ascension] World inspect pose ready")
