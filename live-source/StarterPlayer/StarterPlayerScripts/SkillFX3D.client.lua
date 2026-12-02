-- SKILL FX 3D
-- Volumetric replacement for the flat skill visuals (discs, ribbons, single prisms). Every effect is built from
-- real 3D solids: ellipsoid shells and cores, tori made of linked capsules, erupting crystal shards, helices,
-- layered beams, comet-trailed orbs and jagged multi-layer lightning. Cosmetic only: no damage, hitboxes,
-- cooldowns or remotes. When this script is present it sets the SkillFX3D attribute so the old flat effects
-- in ClientMain and AscensionSkillCinematicsV2 stand down.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Debris=game:GetService("Debris")
local lp=Players.LocalPlayer
local signal=Rep:WaitForChild("Remotes"):WaitForChild("SkillFx")
local rootFolder=Instance.new("Folder");rootFolder.Name="SkillFX3D_Local";rootFolder.Parent=workspace
local WHITE=Color3.new(1,1,1)
local UP=Vector3.yAxis
local TAU=math.pi*2
local live=0
local MAXLIVE=380
local active={}

local function eo(a) return 1-(1-a)^4 end
local function ei(a) return a*a*a end
local function lerp(a,b,t) return a+(b-a)*t end
local function hot(c,k) return c:Lerp(WHITE,k) end
local function clamp01(x) return math.clamp(x,0,1) end

local function ell(m,size,cf,color,trans,mat)
 local p=Instance.new("Part")
 p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false;p.Massless=true
 p.Material=mat or Enum.Material.Neon;p.Color=color;p.Transparency=trans or 1
 p.Size=size;p.CFrame=cf
 local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
 p.Parent=m;live+=1
 return p
end
local function sz(p,x,y,z) p.Size=Vector3.new(math.max(x,.05),math.max(y or x,.05),math.max(z or x,.05)) end

local function quality(pos)
 local ch=lp.Character;local r=ch and ch:FindFirstChild("HumanoidRootPart")
 if not r then return nil end
 local d=(r.Position-pos).Magnitude
 if d>240 then return nil end
 if lp:GetAttribute("PerformanceTier")=="Low" or lp:GetAttribute("PerformanceMode")=="Low" or d>120 then return 0 end
 return 1
end

-- ===== primitives: each pushes an updater fn(t) (seconds since the effect began) =====
local function dome(ups,m,pos,R,color,t0,d)
 local shell=ell(m,Vector3.one*.3,CFrame.new(pos),color,1,Enum.Material.ForceField)
 local core=ell(m,Vector3.one*.3,CFrame.new(pos),hot(color,.5),1)
 ups[#ups+1]=function(t)
  local a=(t-t0)/d
  if a<0 or a>1 then shell.Transparency=1;core.Transparency=1;return end
  local dia=R*2*(.12+.88*eo(a))
  sz(shell,dia);sz(core,dia*.78)
  shell.Transparency=.2+.8*a^1.4;core.Transparency=.45+.55*a
 end
end

local function torus(ups,m,anchor,R0,R1,tube,color,t0,d,n,spin)
 local segs={}
 for i=1,n do segs[i]=ell(m,Vector3.one*.3,CFrame.new(),color,1) end
 ups[#ups+1]=function(t)
  local a=(t-t0)/d
  if a<0 or a>1 then for _,s in ipairs(segs) do s.Transparency=1 end return end
  local base=typeof(anchor)=="function" and anchor() or CFrame.new(anchor)
  local R=lerp(R0,R1,eo(a))
  local tb=tube*(1-a*.75)
  local len=TAU*R/n*1.3+tb
  for i,s in ipairs(segs) do
   local ang=(i/n)*TAU+(spin or 0)*a
   s.CFrame=base*CFrame.Angles(0,-ang,0)*CFrame.new(R,0,0)
   sz(s,tb,tb,len)
   s.Transparency=.08+.92*a^1.5
  end
 end
end

local function spikes(ups,m,pos,r0,r1,n,color,hgt,t0,d,seed)
 local rng=Random.new(seed or 7)
 local list={}
 for i=1,n do
  local ang=i*2.399+rng:NextNumber(0,1)
  local o={ang=ang,rad=lerp(r0,r1,rng:NextNumber()),lean=.12+.38*rng:NextNumber(),L=hgt*(.55+.9*rng:NextNumber()),w=.5+.5*rng:NextNumber()}
  o.part=ell(m,Vector3.one*.3,CFrame.new(pos),color,1)
  list[i]=o
 end
 ups[#ups+1]=function(t)
  local a=(t-t0)/d
  for _,o in ipairs(list) do
   if a<0 or a>1 then o.part.Transparency=1 else
    local grow=eo(math.min(a*4,1))
    local sink=a>.6 and (a-.6)/.4 or 0
    local len=o.L*grow*(1-sink*.92)
    local out=Vector3.new(math.cos(o.ang),0,math.sin(o.ang))
    local dir=(out*math.sin(o.lean)+UP*math.cos(o.lean)).Unit
    local c=pos+out*o.rad+dir*(len*.5)
    o.part.CFrame=CFrame.lookAt(c,c+dir)
    sz(o.part,o.w*(1-sink*.5),o.w*(1-sink*.5),len)
    o.part.Transparency=.08+.8*sink
   end
  end
 end
end

local function column(ups,m,pos,r,h,color,t0,d)
 local shell=ell(m,Vector3.one,CFrame.new(pos),color,1)
 local core=ell(m,Vector3.one,CFrame.new(pos),hot(color,.75),1)
 shell.Shape=Enum.PartType.Cylinder;core.Shape=Enum.PartType.Cylinder
 shell.SpecialMesh:Destroy();core.SpecialMesh:Destroy()
 ups[#ups+1]=function(t)
  local a=(t-t0)/d
  if a<0 or a>1 then shell.Transparency=1;core.Transparency=1;return end
  local grow=eo(math.min(a*5,1));local thin=1-a^2
  local hh=h*grow
  local cf=CFrame.new(pos+UP*hh*.5)*CFrame.Angles(0,0,math.pi/2)
  shell.CFrame=cf;core.CFrame=cf
  sz(shell,hh,r*2*thin,r*2*thin);sz(core,hh,r*.9*thin,r*.9*thin)
  shell.Transparency=.35+.65*a;core.Transparency=.15+.85*a
 end
end

local function slash(ups,m,origin,fwd,R,sweep,tilt,color,t0,d,n)
 local right=fwd:Cross(UP).Unit
 local outer,inner={},{}
 for i=1,n do
  outer[i]=ell(m,Vector3.one*.3,CFrame.new(origin),color,1)
  inner[i]=ell(m,Vector3.one*.3,CFrame.new(origin),WHITE,1)
 end
 local function at(ang,rr) return origin+(right*math.sin(ang)+fwd*math.cos(ang))*rr+UP*(1.5+tilt*math.sin(ang)) end
 ups[#ups+1]=function(t)
  local a=(t-t0)/d
  if a<0 or a>1 then for i=1,n do outer[i].Transparency=1;inner[i].Transparency=1 end return end
  local p=math.min(a/.35,1);local fade=clamp01((a-.35)/.65)
  local rr=R*(1+.15*a)
  for i=1,n do
   local u=(i-.5)/n
   if u>p then outer[i].Transparency=1;inner[i].Transparency=1 else
    local ang=lerp(-sweep,sweep,u);local ang2=lerp(-sweep,sweep,math.min(u+.04,1))
    local c=at(ang,rr);local c2=at(ang2,rr)
    local th=(.25+1.5*math.sin(math.pi*u)^.8)
    local len=rr*2*sweep/n*1.5
    local cf=CFrame.lookAt(c,c2)
    local tr=clamp01(.12+(p-u)*.45+fade)
    outer[i].CFrame=cf;sz(outer[i],th,th*.8,len);outer[i].Transparency=tr
    inner[i].CFrame=cf;sz(inner[i],th*.4,th*.32,len*1.05);inner[i].Transparency=clamp01(tr+.1)
   end
  end
 end
end

local function beam(ups,m,from,to,color,w,t0,d,q)
 local len=(to-from).Magnitude
 local dir=(to-from).Unit
 local right=(math.abs(dir:Dot(UP))>.95 and Vector3.xAxis or dir:Cross(UP)).Unit
 local upv=right:Cross(dir)
 local core=ell(m,Vector3.one*.3,CFrame.new(from),WHITE,1)
 local mid=ell(m,Vector3.one*.3,CFrame.new(from),color,1)
 local halo=ell(m,Vector3.one*.3,CFrame.new(from),color,1,Enum.Material.ForceField)
 local nodes={}
 for i=1,(q==0 and 6 or 14) do nodes[i]=ell(m,Vector3.one*.2,CFrame.new(from),hot(color,.4),1) end
 ups[#ups+1]=function(t)
  local a=(t-t0)/d
  if a<0 or a>1 then
   core.Transparency=1;mid.Transparency=1;halo.Transparency=1
   for _,n in ipairs(nodes) do n.Transparency=1 end
   return
  end
  local ext=eo(math.min(a/.2,1));local L=math.max(len*ext,.5)
  local fade=a>.2 and (a-.2)/.8 or 0
  local ws=(1-fade*.9)*(1+.2*math.sin(t*70)*(1-fade))
  local cf=CFrame.lookAt(from+dir*L*.5,from+dir*L)
  core.CFrame=cf;sz(core,w*.35*ws,w*.35*ws,L);core.Transparency=.05+.9*fade
  mid.CFrame=cf;sz(mid,w*ws,w*ws,L);mid.Transparency=.2+.8*fade
  halo.CFrame=cf;sz(halo,w*2*ws,w*2*ws,L);halo.Transparency=.45+.55*fade
  for i,n in ipairs(nodes) do
   local s=((i/#nodes)+a*3)%1
   local ang=s*14+t*18+i
   local r=w*1.2*(1-fade)
   local p=from+dir*(s*L)+(right*math.cos(ang)+upv*math.sin(ang))*r
   n.CFrame=CFrame.lookAt(p,p+dir+right*math.cos(ang+1.2)*.6)
   sz(n,.22*(1-fade),.22*(1-fade),.7)
   n.Transparency=.1+.9*fade
  end
 end
end

local function embers(m,pos,color,n)
 local a=Instance.new("Part");a.Anchored=true;a.CanCollide=false;a.CanQuery=false;a.CanTouch=false;a.Transparency=1;a.Size=Vector3.one*.2;a.CFrame=CFrame.new(pos);a.Parent=m;live+=1
 local att=Instance.new("Attachment");att.Parent=a
 local e=Instance.new("ParticleEmitter");e.Texture="rbxasset://textures/particles/sparkles_main.dds"
 e.Color=ColorSequence.new(color,hot(color,.8));e.LightEmission=.9;e.Lifetime=NumberRange.new(.3,.8);e.Speed=NumberRange.new(6,18)
 e.SpreadAngle=Vector2.new(180,180);e.Acceleration=Vector3.new(0,-14,0);e.Rate=0
 e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.4),NumberSequenceKeypoint.new(1,0)});e.Parent=att
 e:Emit(n)
end

local function chips(m,pos,color,n)
 for i=1,n do
  local c=Instance.new("Part");c.Name="SkillChip";c.Size=Vector3.new(.3,.3,.3)*(.7+math.random()*.9)
  c.Material=Enum.Material.Slate;c.Color=color:Lerp(Color3.fromRGB(70,60,55),.5);c.CanQuery=false;c.CanTouch=false
  c.CustomPhysicalProperties=PhysicalProperties.new(.05,.4,.45,1,1) -- featherweight, never shoves a player
  c.CFrame=CFrame.new(pos+UP*.6)
  local a=i*2.399
  c.AssemblyLinearVelocity=Vector3.new(math.cos(a)*(5+math.random()*7),11+math.random()*9,math.sin(a)*(5+math.random()*7))
  c.AssemblyAngularVelocity=Vector3.new(math.random()*18,math.random()*18,math.random()*18)
  c.Parent=m;live+=1
 end
end

-- orb with core, shell, halo, satellites and a comet trail; calls onArrive() once on landing
local function orb(ups,m,from,to,color,S,t0,travel,accel,onArrive,q)
 local core=ell(m,Vector3.one*.3,CFrame.new(from),WHITE,1)
 local shell=ell(m,Vector3.one*.3,CFrame.new(from),color,1)
 local halo=ell(m,Vector3.one*.3,CFrame.new(from),color,1,Enum.Material.ForceField)
 local sats={};for i=1,(q==0 and 2 or 5) do sats[i]=ell(m,Vector3.one*.2,CFrame.new(from),hot(color,.5),1) end
 local trail={};for i=1,(q==0 and 4 or 9) do trail[i]=ell(m,Vector3.one*.2,CFrame.new(from),color,1) end
 local hist={};local done=false
 ups[#ups+1]=function(t)
  local a=(t-t0)/travel
  if a<0 then return end
  local function hide() core.Transparency=1;shell.Transparency=1;halo.Transparency=1;for _,s in ipairs(sats) do s.Transparency=1 end end
  if a>=1 then
   if not done then done=true;if onArrive then onArrive() end end
   hide()
   for i,tr in ipairs(trail) do tr.Transparency=math.min(1,tr.Transparency+.12) end
   return
  end
  local p=from:Lerp(to,accel and ei(a)*.7+a*.3 or eo(a)*.4+a*.6)
  hist[#hist+1]=p
  core.CFrame=CFrame.new(p);sz(core,S*.55);core.Transparency=.02
  shell.CFrame=CFrame.new(p);sz(shell,S*(1+.06*math.sin(t*40)));shell.Transparency=.12
  halo.CFrame=CFrame.new(p);sz(halo,S*1.7);halo.Transparency=.4
  for i,s in ipairs(sats) do
   local ang=t*9+i*TAU/#sats
   s.CFrame=CFrame.new(p+Vector3.new(math.cos(ang),math.sin(ang*1.3),math.sin(ang))*S*.95);sz(s,S*.2);s.Transparency=.1
  end
  for i,tr in ipairs(trail) do
   local h=hist[#hist-i*2]
   if h then tr.CFrame=CFrame.new(h);local k=1-i/(#trail+1);sz(tr,S*k*.9);tr.Transparency=.2+.7*(i/#trail) end
  end
 end
end

local function impact(ups,m,pos,R,color,t0,q)
 dome(ups,m,pos,R*.85,color,t0,.55)
 torus(ups,m,pos+UP*.3,.5,R*.9,.8,color,t0,.5,q==0 and 14 or 22,0)
 torus(ups,m,pos+UP*.6,.3,R*.6,.55,hot(color,.4),t0+.06,.45,q==0 and 12 or 18,0)
 spikes(ups,m,pos,R*.2,R*.8,q==0 and 6 or 12,color,math.clamp(R*.5,3,8),t0,.7,math.floor(R*10))
 column(ups,m,pos,R*.18,R*1.3,color,t0,.5)
 ups[#ups+1]=(function() local fired=false return function(t) if not fired and t>=t0 then fired=true;embers(m,pos+UP,color,q==0 and 10 or 26);if q~=0 then chips(m,pos,color,8) end end end end)()
end

local function userRoot(userId)
 local p=Players:GetPlayerByUserId(userId);local c=p and p.Character
 return c and c:FindFirstChild("HumanoidRootPart")
end

local function start(m,ups,dur)
 Debris:AddItem(m,dur+.6)
 active[#active+1]={m=m,ups=ups,t0=os.clock(),dur=dur}
end

Run.RenderStepped:Connect(function()
 local now=os.clock()
 for i=#active,1,-1 do
  local e=active[i];local t=now-e.t0
  if t>=e.dur or not e.m.Parent then
   live=math.max(0,live-#e.m:GetChildren());e.m:Destroy();table.remove(active,i)
  else
   for _,u in ipairs(e.ups) do
    local ok=pcall(u,t)
    if not ok then e.t0=-1e9;break end
   end
  end
 end
end)

signal.OnClientEvent:Connect(function(userId,kind,origin,finish,radius,color,skillName)
 if typeof(origin)~="Vector3" or typeof(finish)~="Vector3" or typeof(color)~="Color3" or type(kind)~="string" or type(skillName)~="string" then return end
 local q=quality(origin) or quality(finish)
 if q==nil or live>MAXLIVE then return end
 local R=math.clamp(tonumber(radius) or 8,4,25)
 local lower=skillName:lower()
 local m=Instance.new("Model");m.Name="SkillFX3D_"..skillName:gsub("[^%w]","");m.Parent=rootFolder
 local ups={}
 local dur=1.4
 local nTorus=q==0 and 14 or 24
 if kind=="Self" then
  local ground=origin+UP*.3
  local r0=userRoot(userId)
  local fwd=r0 and r0.CFrame.LookVector or Vector3.new(0,0,-1)
  fwd=Vector3.new(fwd.X,0,fwd.Z);fwd=fwd.Magnitude>.01 and fwd.Unit or Vector3.new(0,0,-1)
  if lower:find("slam") or lower:find("quake") then
   dome(ups,m,ground,math.min(R,16),color,.1,.6)
   for i=0,2 do torus(ups,m,ground+UP*(.3+i*.35),.6,R*(.9-i*.15),.9-i*.15,hot(color,i*.2),.08+i*.07,.55,nTorus,0) end
   spikes(ups,m,ground,R*.25,R*.85,q==0 and 8 or 16,color,6,.1,.8,3)
   column(ups,m,ground,R*.12,R*.9,color,.1,.5)
   ups[#ups+1]=(function() local f=false return function(t) if not f and t>=.12 then f=true;embers(m,ground+UP,color,q==0 and 10 or 28);if q~=0 then chips(m,ground,color,9) end end end end)()
  elseif lower:find("frost") or lower:find("nova") or lower:find("ice") then
   local ice=hot(color,.25)
   dome(ups,m,ground,math.min(R,18),ice,.05,.75)
   torus(ups,m,ground+UP*.4,.6,R*.95,.9,color,.05,.6,nTorus,0)
   torus(ups,m,ground+UP*1.1,.4,R*.7,.6,hot(color,.5),.12,.55,nTorus,0)
   spikes(ups,m,ground,R*.2,R*.9,q==0 and 10 or 22,ice,7,.05,1.0,5)
   ups[#ups+1]=(function() local f=false return function(t) if not f and t>=.06 then f=true;embers(m,ground+UP*2,hot(color,.7),q==0 and 12 or 30) end end end)()
   dur=1.7
  elseif lower:find("whirl") or lower:find("spin") or lower:find("tornado") then
   for i=0,(q==0 and 3 or 6) do
    local y=.6+i*1.1
    torus(ups,m,function() local p=r0 and r0.Position or origin;return CFrame.new(p-UP*2.5+UP*y) end,1.2+i*.35,3.2+i*.9,.5,hot(color,i*.08),i*.04,.9,nTorus,(i%2==0 and 1 or -1)*TAU*1.3)
   end
   slash(ups,m,origin,fwd,R*.45,math.pi,0,color,0,.6,q==0 and 10 or 18)
   dur=1.4
  else
   slash(ups,m,origin,fwd,math.min(R*.55,7),math.pi*.62,1.2,color,0,.55,q==0 and 10 or 18)
   torus(ups,m,ground,.5,R*.7,.6,color,.1,.5,nTorus,0)
   dome(ups,m,ground,R*.45,color,.1,.4)
   ups[#ups+1]=(function() local f=false return function(t) if not f and t>=.12 then f=true;embers(m,origin+UP*2,color,q==0 and 8 or 18) end end end)()
  end
 elseif kind=="Buff" then
  dur=1.5
  local function pos() local r=userRoot(userId);return r and r.Position or origin end
  local shell=ell(m,Vector3.one*.3,CFrame.new(origin),color,1,Enum.Material.ForceField)
  local nodes={};for i=1,(q==0 and 10 or 24) do nodes[i]=ell(m,Vector3.one*.2,CFrame.new(origin),hot(color,.4),1) end
  ups[#ups+1]=function(t)
   local a=t/1.5;local p=pos()
   shell.CFrame=CFrame.new(p);sz(shell,(4+.5*math.sin(t*14))*(.6+.4*eo(math.min(a*3,1))));shell.Transparency=.35+.65*a
   for i,n in ipairs(nodes) do
    local s=((i/#nodes)+t*.9)%1
    local ang=s*TAU*2.5+i*TAU/3
    local c=p+Vector3.new(math.cos(ang)*(2.6-s*.8),-3+s*7,math.sin(ang)*(2.6-s*.8))
    local nx=p+Vector3.new(math.cos(ang+.3)*(2.6-s*.8),-3+s*7+.3,math.sin(ang+.3)*(2.6-s*.8))
    n.CFrame=CFrame.lookAt(c,nx);sz(n,.28*(1-s*.6),.28*(1-s*.6),1.0);n.Transparency=.1+.9*math.max(a^2,s^3)
   end
  end
  for i=1,2 do
   torus(ups,m,function() local p=pos();local c=os.clock()*(1.6+i*.5);return CFrame.new(p)*CFrame.Angles(math.sin(c)*.6+(i-1)*1.1,c,math.cos(c)*.6) end,3.2,3.6+i*.4,.22,hot(color,.3),.05*i,1.1,nTorus,0)
  end
  column(ups,m,origin,1.1,12,color,.05,.6)
  embers(m,origin+UP*2,color,q==0 and 8 or 22)
 elseif kind=="Aim" then
  local target=finish+UP*.3
  if lower:find("lightning") or lower:find("storm") then
   dur=1.5
   dome(ups,m,target,R*.5,color,.2,.5)
   torus(ups,m,target+UP*.3,.5,R*.7,.5,color,.2,.5,nTorus,0)
   for i=1,(q==0 and 3 or 6) do
    local rng=Random.new(i*31+math.floor(target.X))
    local ang=rng:NextNumber(0,TAU);local rr=rng:NextNumber(0,R*.55)
    local base=target+Vector3.new(math.cos(ang)*rr,0,math.sin(ang)*rr)
    local pts={base+UP*38}
    for j=1,6 do pts[#pts+1]=base+UP*(38-j*6)+Vector3.new(rng:NextNumber(-2.5,2.5),0,rng:NextNumber(-2.5,2.5)) end
    pts[#pts]=base
    local segs={}
    for j=1,#pts-1 do
     local c=(pts[j]+pts[j+1])*.5;local cf=CFrame.lookAt(c,pts[j+1]);local len=(pts[j+1]-pts[j]).Magnitude+.3
     segs[j]={glow=ell(m,Vector3.new(.9,.9,len),cf,color,1),core=ell(m,Vector3.new(.3,.3,len),cf,WHITE,1)}
    end
    local t0=.1+i*.12
    ups[#ups+1]=function(t)
     local a=(t-t0)/.35
     local on=a>=0 and a<=1 and (math.sin(t*90+i)>-.4)
     for _,s in ipairs(segs) do
      s.glow.Transparency=on and .3+.6*a or 1;s.core.Transparency=on and .05+.8*a or 1
     end
    end
    impact(ups,m,base,R*.4,color,t0,q)
   end
  elseif lower:find("arrow") or lower:find("volley") then
   dur=1.5
   local n=q==0 and 7 or 15
   local rng=Random.new(11)
   for i=1,n do
    local ang=rng:NextNumber(0,TAU);local rr=math.sqrt(rng:NextNumber())*R*.8
    local land=target+Vector3.new(math.cos(ang)*rr,0,math.sin(ang)*rr)
    local from=land+Vector3.new(rng:NextNumber(-6,6),48,rng:NextNumber(-6,6))
    local shaft=ell(m,Vector3.one*.2,CFrame.new(from),WHITE,1)
    local glow=ell(m,Vector3.one*.2,CFrame.new(from),color,1)
    local t0=rng:NextNumber(.05,.6);local fall=.2
    ups[#ups+1]=function(t)
     local a=(t-t0)/fall
     if a<0 or a>1.3 then shaft.Transparency=1;glow.Transparency=1;return end
     local p=from:Lerp(land,math.min(a,1)^1.6)
     local dir=(land-from).Unit
     local cf=CFrame.lookAt(p-dir*1.2,p+dir)
     shaft.CFrame=cf;sz(shaft,.13,.13,2.6);shaft.Transparency=a>1 and .6 or .05
     glow.CFrame=cf;sz(glow,.4,.4,3.1);glow.Transparency=a>1 and .8 or .35
    end
    dome(ups,m,land,1.6,color,t0+fall,.3)
    torus(ups,m,land+UP*.2,.2,1.8,.22,color,t0+fall,.3,10,0)
   end
   dome(ups,m,target,R*.6,color,.3,.8)
  else
   local meteor=R>=18 or lower:find("meteor")
   local from=meteor and target+Vector3.new(26,62,16) or (origin+UP*2.4)
   local travel=meteor and .55 or .32
   local S=meteor and math.clamp(R*.3,4,7) or math.clamp(R*.28,2,3.6)
   dur=meteor and 2.0 or 1.5
   orb(ups,m,from,target+UP*.5,color,S,0,travel,meteor,nil,q)
   impact(ups,m,target,R,color,travel,q)
  end
 elseif kind=="Line" then
  dur=1.2
  local from=origin+UP*1.6
  local to=finish+UP*1.6
  if (to-from).Magnitude>.5 then
   local w=math.clamp(R*.18,.6,1.3)
   beam(ups,m,from,to,color,w,.08,.7,q)
   dome(ups,m,from,1.8,color,.05,.25)
   dome(ups,m,to,3,color,.2,.45)
   embers(m,to,color,q==0 and 8 or 20)
  end
 end
 start(m,ups,dur)
end)

lp:SetAttribute("SkillFX3D",true)
print("[Ascension] 3D skill effects ready")
