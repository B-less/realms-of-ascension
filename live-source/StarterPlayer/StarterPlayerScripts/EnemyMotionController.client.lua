local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local Players=game:GetService("Players")

local enemies=Workspace:WaitForChild("Enemies")
local tracked=setmetatable({}, {__mode="k"})

local function classify(motor)
 local n=string.lower(motor.Name)
 if n:find("shoulder") then return n:find("left") or n:sub(1,1)=="l" and "LA" or "RA" end
 if n:find("hip") then return n:find("left") or n:sub(1,1)=="l" and "LL" or "RL" end
 if n:find("neck") then return "N" end
 if n:find("tail") then return "T" end
 return nil
end

local function add(model)
 if tracked[model] then return end
 local hum=model:FindFirstChildOfClass("Humanoid")
 local root=model:FindFirstChild("HumanoidRootPart")
 if not hum or not root then return end
 local motors={}
 for _,d in ipairs(model:GetDescendants()) do
  if d:IsA("Motor6D") then
   local k=classify(d)
   if k then table.insert(motors,{m=d,k=k}) end
  end
 end
 if #motors==0 then return end
 tracked[model]={hum=hum,root=root,motors=motors,deathT=nil,lastAtk=0}
end

for _,m in ipairs(enemies:GetChildren()) do if m:IsA("Model") then add(m) end end
enemies.ChildAdded:Connect(function(m)task.delay(.15,function()if m.Parent then add(m)end end)end)

local function pose(item,rx,ry,rz)
 if item.m.Parent then item.m.Transform=CFrame.Angles(rx or 0,ry or 0,rz or 0) end
end

RunService.PreSimulation:Connect(function(dt)
 local now=os.clock()
 local lp=Players.LocalPlayer
 local lroot=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
 for model,s in pairs(tracked) do
  if not model.Parent or not s.root.Parent then tracked[model]=nil;continue end
  if lroot and (lroot.Position-s.root.Position).Magnitude>260 then continue end
  local state=model:GetAttribute("AIState") or "Idle"
  local pattern=model:GetAttribute("AttackPattern") or "Quick"
  local atkT=model:GetAttribute("AtkT") or -99
  local parryT=model:GetAttribute("ParriedAt") or -99
  local v=s.root.AssemblyLinearVelocity
  local speed=Vector3.new(v.X,0,v.Z).Magnitude
  local phase=now*(5.2+math.min(speed,16)*.18)
  local dead=s.hum.Health<=0

  local armR,armL,legR,legL,neck,tail=0,0,0,0,0,0
  local lean=0
  if dead then
   s.deathT=s.deathT or now
   local a=math.clamp((now-s.deathT)/.35,0,1)
   armR,armL=1.4*a,-1.1*a;legR,legL=.45*a,-.35*a;neck=.8*a
  elseif now-parryT<.45 or state=="Stunned" then
   local a=math.sin(math.clamp((now-parryT)/.45,0,1)*math.pi)
   armR,armL=-1.2*a,1.0*a;neck=.45*a;lean=-.25*a
  elseif state=="Attack" or now-atkT<.65 then
   local t=math.max(0,now-atkT)
   if pattern=="Heavy" then
    if t<.28 then
     local a=t/.28;armR=-2.4*a;armL=-1.8*a;lean=-.35*a;neck=-.15*a
    else
     local a=math.clamp((t-.28)/.15,0,1);armR=-2.4+4.3*a;armL=-1.8+3.2*a;lean=-.35+.8*a;neck=.25*a
    end
   else
    if t<.16 then
     local a=t/.16;armR=-1.5*a;armL=.6*a;lean=-.18*a
    else
     local a=math.clamp((t-.16)/.12,0,1);armR=-1.5+3.0*a;armL=.6-1.1*a;lean=-.18+.4*a
    end
   end
  elseif state=="Evade" then
   local a=math.sin(now*12)*.18
   armR=.6+a;armL=-.6-a;legR=-.35;legL=.35;lean=.25
  elseif state=="BossAction" then
   armR=-2.1+math.sin(now*7)*.12;armL=-2.1-math.sin(now*7)*.12;neck=-.18;lean=-.12
  elseif state=="Chase" or state=="Pathfind" or speed>2.2 then
   local a=math.sin(phase)
   armR=a*.85;armL=-a*.85;legR=-a*.72;legL=a*.72;neck=math.sin(phase*.5)*.06;lean=-.08
  else
   armR=math.sin(now*1.8)*.06;armL=-armR;neck=math.sin(now*1.2)*.04
  end
  tail=math.sin(now*3.2)*.32+(speed>2 and math.sin(phase)*.16 or 0)

  for _,item in ipairs(s.motors) do
   if item.k=="RA" then pose(item,armR,0,lean)
   elseif item.k=="LA" then pose(item,armL,0,-lean)
   elseif item.k=="RL" then pose(item,legR,0,0)
   elseif item.k=="LL" then pose(item,legL,0,0)
   elseif item.k=="N" then pose(item,neck,lean*.4,0)
   elseif item.k=="T" then pose(item,0,tail,tail*.25) end
  end
 end
end)

Players.LocalPlayer:SetAttribute("EnemyMotionReady",true)
print("[Ascension] Enemy motion controller ready")