-- ASCENSION SKILL CINEMATICS V2
-- 3D-only visual accompaniment to existing server-validated SkillFx events.
-- No damage, hitboxes, cooldowns, economy, camera shake or remote requests.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local localPlayer=Players.LocalPlayer
local signal=Rep:WaitForChild("Remotes"):WaitForChild("SkillFx")
local folder=Instance.new("Folder")
folder.Name="AscensionEnhancedSkillFXLocal"
folder.Parent=workspace
local count=0
local lastRender=0
local function lod(pos)
 local root=localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
 if not root then return nil end
 local distance=(root.Position-pos).Magnitude
 if distance>220 then return nil end
 if localPlayer:GetAttribute("PerformanceMode")=="Low" or distance>125 then return 0 end
 return 1
end
local function part(model,name,size,cf,color,trans,material)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or Enum.Material.Neon;p.Anchored=true
 p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 p.Transparency=trans or .2;p.Parent=model
 count+=1
 return p
end
local function fade(p,duration,goalSize,goalCf)
 local target={Transparency=1}
 if goalSize then target.Size=goalSize end
 if goalCf then target.CFrame=goalCf end
 Tween:Create(p,TweenInfo.new(duration,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),target):Play()
end
local function ring(model,pos,r,color,n,duration,rise)
 n=math.max(6,n)
 for i=1,n do
  local ang=(i-.5)*math.pi*2/n
  local direction=Vector3.new(math.cos(ang),0,math.sin(ang))
  local tangent=Vector3.new(-direction.Z,0,direction.X)
  local cf=CFrame.lookAt(pos+direction*r,pos+direction*r+tangent)
  local len=math.max(.9,2*math.pi*r/n*.83)
  local p=part(model,"RuneArc",Vector3.new(.30,.25,len),cf,color,.22)
  fade(p,duration,Vector3.new(.12,.15,len*1.65),
    CFrame.lookAt(pos+direction*(r*1.35)+Vector3.new(0,rise or .1,0),
      pos+direction*(r*1.35)+tangent))
 end
end
local function spark(model,pos,color,quality)
 local p=part(model,"ImpactEmberAnchor",Vector3.new(.25,.25,.25),
  CFrame.new(pos),color,1)
 local a=Instance.new("Attachment");a.Parent=p
 local emitter=Instance.new("ParticleEmitter")
 emitter.Name="SculptedImpactSparkles"
 emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
 emitter.Color=ColorSequence.new(color,Color3.fromRGB(251,248,232))
 emitter.LightEmission=.85
 emitter.Lifetime=NumberRange.new(.18,.53)
 emitter.Speed=NumberRange.new(7,17)
 emitter.SpreadAngle=Vector2.new(180,180)
 emitter.Size=NumberSequence.new({
  NumberSequenceKeypoint.new(0,.42),
  NumberSequenceKeypoint.new(.28,.18),
  NumberSequenceKeypoint.new(1,0)})
 emitter.Rate=0;emitter.Parent=a
 emitter:Emit(quality==0 and 8 or 20)
end
-- Falling energy: accelerates like a real falling object (ease-IN), then detonates on the ground
local function drop(model,top,ground,color,width,onLand)
 local dir=ground-top
 local p=part(model,"FallingEnergy",Vector3.new(width,width,math.max(dir.Magnitude*.35,2)),CFrame.lookAt(top,ground),color,.08)
 local mid=ground-dir.Unit*(p.Size.Z*.5)
 local t=Tween:Create(p,TweenInfo.new(.2,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{CFrame=CFrame.lookAt(mid,mid+dir)})
 t.Completed:Connect(function()
  fade(p,.2,Vector3.new(width*.3,width*.3,.5))
  if onLand then onLand() end
 end)
 t:Play()
end
-- Flat shockwave disc: leaves fast, slows, thins out
local function shock(model,pos,radius,color,duration)
 local p=part(model,"Shockwave",Vector3.new(.12,1,1),CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2),color,.2)
 p.Shape=Enum.PartType.Cylinder
 Tween:Create(p,TweenInfo.new(duration or .45,Enum.EasingStyle.Exponential,Enum.EasingDirection.Out),
  {Size=Vector3.new(.05,radius*2,radius*2),Transparency=1}):Play()
end
-- Chips thrown up from the ground that fall, bounce and settle (client physics)
local function debrisChips(model,pos,color,quality,n)
 if quality==0 then return end
 for i=1,n or 6 do
  local c=Instance.new("Part")
  c.Name="SkillChip";c.Size=Vector3.new(.3,.3,.3)*(.7+math.random()*.9)
  c.Material=Enum.Material.Slate;c.Color=color:Lerp(Color3.fromRGB(70,60,55),.5)
  c.CanQuery=false;c.CanTouch=false
  c.CustomPhysicalProperties=PhysicalProperties.new(.05,.4,.45,1,1) -- featherweight: never shoves a player
  c.CFrame=CFrame.new(pos+Vector3.new(0,.6,0))
  local a=i*2.399
  c.AssemblyLinearVelocity=Vector3.new(math.cos(a)*(5+math.random()*7),11+math.random()*9,math.sin(a)*(5+math.random()*7))
  c.AssemblyAngularVelocity=Vector3.new(math.random()*18,math.random()*18,math.random()*18)
  c.Parent=model
  count+=1
 end
end
local function shard(model,from,to,color,duration,width)
 local dir=to-from
 if dir.Magnitude<.1 then return end
 local center=(to+from)*.5
 local p=part(model,"3DEnergyShard",Vector3.new(width or .18,width or .18,dir.Magnitude),
  CFrame.lookAt(center,to),color,.1)
 fade(p,duration,Vector3.new(.07,.07,dir.Magnitude*.25))
end
local function crystalBurst(model,pos,color,quality)
 local n=quality==0 and 4 or 9
 for i=1,n do
  local angle=(i/n)*math.pi*2
  local dir=Vector3.new(math.cos(angle),0,math.sin(angle))
  local from=pos+dir*.65+Vector3.new(0,1.3,0)
  local to=pos+dir*(quality==0 and 4 or 7)+Vector3.new(0,2.2+(i%3)*1.1,0)
  shard(model,from,to,color,.55,.23)
 end
end
local function bladeArc(model,origin,forward,color,quality)
 local right=Vector3.new(-forward.Z,0,forward.X)
 local n=quality==0 and 6 or 12
 local rad=6.4
 for i=1,n do
  local t=(i-1)/(n-1)
  local a=-math.pi*.68 + t*math.pi*1.36
  local pos=origin+forward*(3+math.cos(a)*rad*.60)
   +right*math.sin(a)*rad+Vector3.new(0,1.5+t*1.4,0)
  local tangent=forward*(-math.sin(a))+right*math.cos(a)
  local p=part(model,"SwordCrescentLight",
   Vector3.new(.32,.37,quality==0 and 1.8 or 2.1),
   CFrame.lookAt(pos,pos+tangent),color,.12)
  fade(p,.47,Vector3.new(.05,.07,.9),p.CFrame+Vector3.new(0,.6,0))
 end
end
local function lightning(model,pos,color,quality)
 local strikes=quality==0 and 2 or 5
 for i=1,strikes do
  local ang=i*2.399
  local base=pos+Vector3.new(math.cos(ang)*((i%3)+3),0,math.sin(ang)*((i%3)+3))
  local last=base+Vector3.new(0,20,0)
  for j=1,(quality==0 and 3 or 5) do
   local nextPoint=base+Vector3.new(math.sin(i*j)*2,20-j*3.8,math.cos(i+j)*2)
   shard(model,last,nextPoint,color,.36,.24)
   last=nextPoint
  end
 end
end
signal.OnClientEvent:Connect(function(userId,kind,origin,finish,radius,color,skillName)
 if localPlayer:GetAttribute("SkillFX3D") then return end -- SkillFX3D draws the volumetric versions
 folder:SetAttribute("EventsReceived",(folder:GetAttribute("EventsReceived") or 0)+1)
 if typeof(origin)~="Vector3" or typeof(finish)~="Vector3" or
  typeof(color)~="Color3" or type(kind)~="string" or type(skillName)~="string" then return end
 local quality=lod(origin) or lod(finish)
 if quality==nil then return end
 local now=os.clock()
 if now-lastRender<.065 then return end
 lastRender=now
 local countSet=0
 for _,x in ipairs(folder:GetChildren())do if x:IsA("Model")then countSet+=1 end end
 if countSet>12 then return end
 local m=Instance.new("Model")
 m.Name="SkillV2_"..skillName:gsub("[^%w]","")
 m:SetAttribute("SkillName",skillName)
 m:SetAttribute("Kind",kind)
 m.Parent=folder
 Debris:AddItem(m,quality==0 and 1.0 or 1.8)
 local magnitude=math.clamp(tonumber(radius) or 8,4,25)
 local lower=skillName:lower()
 local main=kind=="Aim" and finish or origin
 local ground=main+Vector3.new(0,.32,0)
 if kind=="Self" then
  ring(m,ground,math.min(7,magnitude*.55),color,quality==0 and 7 or 12,.56,.2)
  local user=Players:GetPlayerByUserId(userId)
  local root=user and user.Character and user.Character:FindFirstChild("HumanoidRootPart")
  local forward=root and root.CFrame.LookVector or Vector3.new(0,0,-1)
  bladeArc(m,origin,forward,color,quality)
  if lower:find("slam") or lower:find("quake") then
   crystalBurst(m,ground,color,quality)
   shock(m,ground,math.min(magnitude,16),color,.55)
   debrisChips(m,ground,color,quality,7)
  end
 elseif kind=="Buff" then
  ring(m,origin+Vector3.new(0,1.1,0),2.8,color,quality==0 and 7 or 12,.7,1.8)
  ring(m,origin+Vector3.new(0,3.9,0),2.4,color,quality==0 and 7 or 12,.7,-.8)
  local user=Players:GetPlayerByUserId(userId)
  local char=user and user.Character
  if char then
   local hl=Instance.new("Highlight")
   hl.Name="TemporaryAscensionSkillOutline"
   hl.FillColor=color;hl.OutlineColor=color
   hl.FillTransparency=.85;hl.OutlineTransparency=.35
   hl.DepthMode=Enum.HighlightDepthMode.Occluded;hl.Parent=char
   Debris:AddItem(hl,.65)
  end
 elseif kind=="Aim" then
  ring(m,finish+Vector3.new(0,.4,0),math.min(magnitude*.62,13),color,
   quality==0 and 8 or 14,.66,.2)
  crystalBurst(m,finish,color,quality)
  if lower:find("lightning") or lower:find("storm") then
   lightning(m,finish,color,quality)
  else
   local land=finish+Vector3.new(0,.35,0)
   drop(m,finish+Vector3.new(0,26,0),land,color,.7,function()
    shock(m,land,math.min(magnitude*.7,15),color,.5)
    debrisChips(m,land,color,quality,8)
    spark(m,land+Vector3.new(0,1,0),color,quality)
   end)
  end
 elseif kind=="Line" then
  local vector=finish-origin
  if vector.Magnitude>.3 then
   local f=vector.Unit
   local right=Vector3.new(-f.Z,0,f.X)
   for _,offset in ipairs(quality==0 and {0} or {-1.2,0,1.2}) do
    local a=origin+right*offset+Vector3.new(0,2,0)
    local b=origin+f*math.min(vector.Magnitude,80)+right*offset+Vector3.new(0,2,0)
    local len=(b-a).Magnitude
    local beam=part(m,"3DEnergyShard",Vector3.new(offset==0 and .35 or .18,offset==0 and .35 or .18,1),CFrame.lookAt(a+f*.5,b),color,.1)
    local fired=Tween:Create(beam,TweenInfo.new(.14,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),
     {Size=Vector3.new(beam.Size.X,beam.Size.Y,len),CFrame=CFrame.lookAt((a+b)*.5,b)})
    fired.Completed:Connect(function() fade(beam,.4,Vector3.new(.06,.06,len*.6)) end)
    fired:Play()
   end
  end
  crystalBurst(m,finish,color,quality)
  ring(m,finish+Vector3.new(0,.45,0),3.4,color,quality==0 and 6 or 9,.4,.3)
 end
 spark(m,main+Vector3.new(0,2,0),color,quality)
 folder:SetAttribute("CastsRendered",(folder:GetAttribute("CastsRendered") or 0)+1)
 folder:SetAttribute("VisualPartsCreated",count)
 folder:SetAttribute("LastSkillName",skillName)
 folder:SetAttribute("LastFXQuality",quality)
end)
print("[Ascension] Skill V2 cinematic 3D FX ready: blades, rays, impact crystals, storms and auras; low-FX culling active")