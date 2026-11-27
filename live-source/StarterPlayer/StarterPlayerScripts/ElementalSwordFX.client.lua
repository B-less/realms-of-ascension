-- Client-only elemental sword shimmer. Never changes hitboxes or server state.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local localPlayer=Players.LocalPlayer
local active={}
local watches={}
local function remove(p)
 local w=watches[p]
 if w then for _,c in ipairs(w) do c:Disconnect() end end
 watches[p]=nil
 active[p]=nil
end
local function scan(p)
 local c=p.Character
 local m=c and c:FindFirstChild("HeldWeapon")
 if not m then active[p]=nil return end
 local old=active[p]
 if old and old.model==m then return end
 local ribbons,gems,lights={},{},{}
 for _,x in ipairs(m:GetDescendants()) do
  if x:IsA("BasePart") and x.Material==Enum.Material.Neon then
   if x.Name=="ElementRibbon" then table.insert(ribbons,{part=x,color=x.Color,alpha=x.Transparency})
   elseif x.Name=="CoreGem" or x.Name=="PommelGem" then table.insert(gems,{part=x,color=x.Color,alpha=x.Transparency}) end
  elseif x:IsA("PointLight") then table.insert(lights,{light=x,brightness=x.Brightness}) end
 end
 active[p]={model=m,ribbons=ribbons,gems=gems,lights=lights,phase=0}
end
local function watch(p)
 remove(p)
 local w={}
 watches[p]=w
 local function bind(c)
  for i=#w,3,-1 do w[i]:Disconnect();table.remove(w,i) end
  table.insert(w,c.ChildAdded:Connect(function(x) if x.Name=="HeldWeapon" then task.defer(scan,p) end end))
  table.insert(w,c.ChildRemoved:Connect(function(x) if x.Name=="HeldWeapon" then active[p]=nil end end))
  task.defer(scan,p)
 end
 w[1]=p.CharacterAdded:Connect(bind)
 w[2]=p.CharacterRemoving:Connect(function() active[p]=nil end)
 if p.Character then bind(p.Character) end
end
Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(remove)
for _,p in ipairs(Players:GetPlayers()) do watch(p) end
local elapsed=0
local function restore(s)
 for _,v in ipairs(s.ribbons) do if v.part.Parent then v.part.Color=v.color;v.part.Transparency=v.alpha end end
 for _,v in ipairs(s.gems) do if v.part.Parent then v.part.Color=v.color end end
 for _,v in ipairs(s.lights) do if v.light.Parent then v.light.Brightness=v.brightness end end
end
RunService.Heartbeat:Connect(function(dt)
 elapsed+=dt
 local low=localPlayer:GetAttribute("PerformanceTier")=="Low"
 if elapsed<(low and .20 or .05) then return end
 local step=elapsed;elapsed=0
 local cam=workspace.CurrentCamera
 for p,s in pairs(active) do
  if not s.model.Parent then active[p]=nil continue end
  local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
  local near=cam and root and (cam.CFrame.Position-root.Position).Magnitude<=(low and 45 or 100)
  if not near or (low and p~=localPlayer) then
   if not s.restored then restore(s);s.restored=true end
   continue
  end
  s.restored=false
  s.phase=(s.phase+step*5)%(math.pi*2)
  for i,v in ipairs(s.ribbons) do
   if v.part.Parent then
    local k=.5+.5*math.sin(s.phase-i*.62)
    v.part.Color=v.color:Lerp(Color3.new(1,1,1),k*.30)
    v.part.Transparency=math.clamp(v.alpha+(1-k)*.24,0,1)
   end
  end
  local pulse=.5+.5*math.sin(s.phase*.8)
  for _,v in ipairs(s.gems) do if v.part.Parent then v.part.Color=v.color:Lerp(Color3.new(1,1,1),pulse*.35) end end
  for _,v in ipairs(s.lights) do if v.light.Parent then v.light.Brightness=v.brightness*(.65+pulse*.55)*(low and .5 or 1) end end
 end
end)
localPlayer:SetAttribute("ElementalSwordFXReady",true)
print("[Ascension] Elemental sword animation ready")

-- Sword equip choreography and attack-confirmed weapon trails.
-- The server remains authoritative for attacks, hitboxes and damage. This is entirely visual.
task.spawn(function()
 local TweenService=game:GetService("TweenService")
 local Debris=game:GetService("Debris")
 local remoteFolder=game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
 local AttackFx=remoteFolder:WaitForChild("AttackFx",15)
 if not AttackFx then warn("[Ascension] Sword trails unavailable: AttackFx remote missing");return end
 local trailSeq={}
 local equipPose=nil
 local swingPose=nil
 local comboCount=0
 local lastCombo=0
 local function inspectionActive()
  local gui=localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild("WeaponInspection")
  return gui and gui.Enabled
 end
 local function burstEquip(model)
  if not model or not model.Parent or localPlayer.Character~=model.Parent then return end
  local handle=model:FindFirstChild("Handle")
  if not handle then return end
  local col=model:GetAttribute("SwordEffectColor") or Color3.fromRGB(150,170,255)
  local low=localPlayer:GetAttribute("PerformanceTier")=="Low"
  for i=1,(low and 3 or 7) do
   local phi=i*math.pi*2/(low and 3 or 7)
   local dir=Vector3.new(math.cos(phi),.25,math.sin(phi))
   local start=handle.Position+dir*.35
   local q=Instance.new("Part")
   q.Name="LocalSwordEquipSpark"
   q.Anchored=true;q.CanCollide=false;q.CanTouch=false;q.CanQuery=false;q.CastShadow=false
   q.Material=Enum.Material.Neon;q.Color=col;q.Size=Vector3.new(.13,.25,.13)
   q.CFrame=CFrame.new(start)*CFrame.Angles(phi,0,phi*.5)
   q.Parent=workspace
   local tween=TweenService:Create(q,TweenInfo.new(.42,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{CFrame=q.CFrame+dir*1.35,Size=Vector3.new(.035,.035,.035),Transparency=1})
   tween:Play();Debris:AddItem(q,.55)
  end
  equipPose={char=model.Parent,start=os.clock(),duration=.62}
  localPlayer:SetAttribute("SwordEquipVisualCount",(localPlayer:GetAttribute("SwordEquipVisualCount") or 0)+1)
 end
 local lastModel=nil
 local function attachCharacter(char)
  lastModel=nil
  char.ChildAdded:Connect(function(child)
   if child.Name~="HeldWeapon" then return end
   if lastModel==child then return end
   lastModel=child
   task.defer(burstEquip,child)
  end)
  local existing=char:FindFirstChild("HeldWeapon")
  if existing then lastModel=existing;task.defer(burstEquip,existing) end
 end
 localPlayer.CharacterAdded:Connect(attachCharacter)
 if localPlayer.Character then attachCharacter(localPlayer.Character) end
 local function joint(char,name)
  local x=char:FindFirstChild(name,true)
  if x and (x:IsA("AnimationConstraint") or x:IsA("Motor6D")) then return x end
 end
 RunService.PreSimulation:Connect(function(dt)
  local char=localPlayer.Character
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  if not char or not hum or hum.Health<=0 or inspectionActive() then equipPose=nil;swingPose=nil;return end
  local now=os.clock()
  local shoulder=joint(char,"RightShoulder")
  local elbow=joint(char,"RightElbow")
  local wrist=joint(char,"RightWrist")
  local waist=joint(char,"Waist")
  if equipPose then
   if equipPose.char~=char or now-equipPose.start>=equipPose.duration then equipPose=nil
   elseif shoulder then
    local t=(now-equipPose.start)/equipPose.duration
    local env=math.sin(t*math.pi)
    shoulder.Transform*=CFrame.Angles(.80*env,.12*env,-.25*env)
    if elbow then elbow.Transform*=CFrame.Angles(.48*env,0,0) end
    if wrist then wrist.Transform*=CFrame.Angles(0,0,.35*env) end
   end
  end
  if swingPose then
   if swingPose.char~=char or now-swingPose.start>=swingPose.duration then swingPose=nil
   else
    local t=(now-swingPose.start)/swingPose.duration
    local env=math.sin(math.pi*t)
    local side=swingPose.step%2==0 and -1 or 1
    local thrust=swingPose.step==5 and 1.45 or (1+.11*swingPose.step)
    if shoulder then shoulder.Transform*=CFrame.Angles(.56*env*thrust,side*.18*env,-side*.32*env) end
    if elbow then elbow.Transform*=CFrame.Angles(.46*env,0,side*.10*env) end
    if wrist then wrist.Transform*=CFrame.Angles(0,side*.24*env,side*.65*env) end
    if waist then waist.Transform*=CFrame.Angles(0,-side*.19*env,0) end
   end
  end
 end)
 AttackFx.OnClientEvent:Connect(function(userId,kind)
  if typeof(userId)~="number" or type(kind)~="string" then return end
  if kind~="Melee" and kind~="Melee2" and kind~="Finisher" and kind~="AirStrike" then return end
  local player=Players:GetPlayerByUserId(userId)
  local char=player and player.Character
  local model=char and char:FindFirstChild("HeldWeapon")
  local handle=model and model:FindFirstChild("Handle")
  local trail=handle and handle:FindFirstChild("SwingTrail")
  if not trail or not trail:IsA("Trail") then return end
  local cam=workspace.CurrentCamera
  if cam and (cam.CFrame.Position-handle.Position).Magnitude>(localPlayer:GetAttribute("PerformanceTier")=="Low" and 48 or 110) then return end
  local socketColors={Fire=Color3.fromRGB(255,92,47),Ice=Color3.fromRGB(95,218,255),Lightning=Color3.fromRGB(255,226,98),Void=Color3.fromRGB(173,62,252)}
  local socketColor=socketColors[player:GetAttribute("WeaponSocket")]
  trail.Color=ColorSequence.new(socketColor or model:GetAttribute("SwordEffectColor") or Color3.fromRGB(210,230,255))
  trail.Lifetime=kind=="Finisher" and .28 or .16
  local seq=(trailSeq[trail] or 0)+1;trailSeq[trail]=seq
  trail.Enabled=true
  task.delay(kind=="Finisher" and .38 or .24,function()
   if trailSeq[trail]==seq then if trail.Parent then trail.Enabled=false end;trailSeq[trail]=nil end
  end)
  if player~=localPlayer then return end
  localPlayer:SetAttribute("SwordSwingVisualCount",(localPlayer:GetAttribute("SwordSwingVisualCount") or 0)+1)
  localPlayer:SetAttribute("SwordLastSwingKind",kind)
  if os.clock()-lastCombo>1.35 then comboCount=0 end
  lastCombo=os.clock()
  comboCount=kind=="Finisher" and 5 or (comboCount%4)+1
  swingPose={char=char,start=os.clock(),duration=kind=="Finisher" and .38 or .29,step=comboCount}
  if kind=="Finisher" then comboCount=0 end
 end)
 localPlayer:SetAttribute("SwordCombatCinematicsReady",true)
end)

-- VOIDBORN BLADE / WOODEN KATANA REFERENCE FX
-- Local-only. Never creates server hitboxes, changes sword ownership or changes damage.
task.spawn(function()
 local Rep=game:GetService("ReplicatedStorage")
 local Debris=game:GetService("Debris")
 local Tween=game:GetService("TweenService")
 local remotes=Rep:WaitForChild("Remotes")
 local attack=remotes:WaitForChild("AttackFx",15)
 if not attack then return end
 local tracked={}
 local rand=Random.new()
 local function isVoid(model)
  return model and (model:GetAttribute("SwordReferenceSkin")=="Void" or (model:GetAttribute("SwordCombatFamily")=="Abyssal" and model:GetAttribute("SwordReferenceSkin")==""))
 end
 local function isWood(model)
  local char=model and model.Parent
  return char and char:GetAttribute("WeaponId")=="Wooden Sword" and not isVoid(model)
 end
 local function cleanup(p)
  local old=tracked[p]
  if not old then return end
  tracked[p]=nil
  if old.items then
   for _,v in ipairs(old.items) do if v and v.Parent then v:Destroy()end end
  end
 end
 local function emitter(parent,name,texture,colA,colB,low)
  local a=Instance.new("Attachment")
  a.Name=name.."Anchor";a.Parent=parent
  local e=Instance.new("ParticleEmitter")
  e.Name=name
  e.Texture=texture
  e.Color=ColorSequence.new(colA,colB)
  e.LightEmission=.75
  e.LightInfluence=0
  e.Lifetime=NumberRange.new(.18,.45)
  e.Speed=NumberRange.new(.4,2.0)
  e.Rate=0
  e.Drag=2
  e.SpreadAngle=Vector2.new(90,90)
  e.Rotation=NumberRange.new(-180,180)
  e.RotSpeed=NumberRange.new(-110,110)
  e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.18),NumberSequenceKeypoint.new(.45,.36),NumberSequenceKeypoint.new(1,0)})
  e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.28),NumberSequenceKeypoint.new(.6,.38),NumberSequenceKeypoint.new(1,1)})
  e.Acceleration=Vector3.new(0,low and .8 or 1.7,0)
  e.Parent=a
  return a,e
 end
 local function track(p,model)
  cleanup(p)
  if not model or not isVoid(model) then return end
  local blade=model:FindFirstChild("Blade")
  local handle=model:FindFirstChild("Handle")
  if not blade or not handle then return end
  local low=localPlayer:GetAttribute("PerformanceTier")=="Low"
  local a,smoke=emitter(blade,"VoidBlackSmoke","rbxasset://textures/particles/smoke_main.dds",Color3.fromRGB(15,6,35),Color3.fromRGB(84,21,153),low)
  local b,fire=emitter(blade,"VoidVioletFlame","rbxasset://textures/particles/fire_main.dds",Color3.fromRGB(190,40,255),Color3.fromRGB(72,13,164),low)
  local c,edge=emitter(handle,"VoidSparks","rbxasset://textures/particles/sparkles_main.dds",Color3.fromRGB(255,70,255),Color3.fromRGB(105,24,241),low)
  local light=Instance.new("PointLight")
  light.Name="LocalVoidEdgeLight"
  light.Color=Color3.fromRGB(152,25,254)
  light.Brightness=low and .45 or 1
  light.Range=low and 5 or 8
  light.Parent=blade
  tracked[p]={model=model,blade=blade,handle=handle,smoke=smoke,fire=fire,edge=edge,items={a,b,c,light},lastGhost=0}
 end
 local function shard(position,color,dir,duration,kind)
  local q=Instance.new(kind=="Wood" and "WedgePart" or "Part")
  q.Name=kind=="Wood" and "WoodenKatanaChip" or "LocalVoidShatter"
  q.Material=kind=="Wood" and Enum.Material.Wood or Enum.Material.Neon
  q.Color=color
  q.Anchored=true;q.CanCollide=false;q.CanTouch=false;q.CanQuery=false;q.CastShadow=false
  q.Size=kind=="Wood" and Vector3.new(.07,.13,.20) or Vector3.new(.06,.23,.13)
  q.CFrame=CFrame.new(position)*CFrame.Angles(rand:NextNumber(-3,3),rand:NextNumber(-3,3),rand:NextNumber(-3,3))
  q.Parent=workspace
  Tween:Create(q,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
   CFrame=q.CFrame+dir*rand:NextNumber(.6,2.4),
   Size=Vector3.new(.025,.025,.025),Transparency=1,
  }):Play()
  Debris:AddItem(q,duration+.06)
 end
 local function effectBurst(model,kind)
  local blade=model and model:FindFirstChild("Blade")
  if not blade then return end
  local low=localPlayer:GetAttribute("PerformanceTier")=="Low"
  local void=isVoid(model)
  local wood=isWood(model)
  if not void and not wood then return end
  local count=low and (kind=="Finisher" and 5 or 2) or (kind=="Finisher" and 13 or 6)
  local cf=blade.CFrame
  local col=void and Color3.fromRGB(175,32,255) or Color3.fromRGB(164,110,62)
  for i=1,count do
   local theta=i*2*math.pi/count
   local dir=cf:VectorToWorldSpace(Vector3.new(math.cos(theta),math.sin(theta),rand:NextNumber(-.5,.5))).Unit
   shard(cf.Position+dir*.15,col:Lerp(Color3.new(1,1,1),i%3==0 and .3 or 0),dir,kind=="Finisher" and .48 or .32,wood and "Wood" or "Void")
  end
  if void then
   local user=Players:GetPlayerFromCharacter(model.Parent)
   local state=user and tracked[user]
   if state and state.model==model then state.smoke:Emit(low and 4 or 13);state.fire:Emit(low and 6 or 17);state.edge:Emit(low and 4 or 9) end
  end
 end
 attack.OnClientEvent:Connect(function(userId,kind)
  if kind~="Melee" and kind~="Melee2" and kind~="Finisher" and kind~="AirStrike" then return end
  local p=Players:GetPlayerByUserId(userId)
  local model=p and p.Character and p.Character:FindFirstChild("HeldWeapon")
  local blade=model and model:FindFirstChild("Blade")
  if not blade then return end
  local cam=workspace.CurrentCamera
  if not cam or (cam.CFrame.Position-blade.Position).Magnitude>85 then return end
  if localPlayer:GetAttribute("PerformanceTier")=="Low" and p~=localPlayer then return end
  effectBurst(model,kind)
  if p==localPlayer and (isVoid(model) or isWood(model)) then
   localPlayer:SetAttribute("ReferenceBladeImpactCount",(localPlayer:GetAttribute("ReferenceBladeImpactCount") or 0)+1)
  end
 end)
 Players.PlayerRemoving:Connect(cleanup)
 local lastScan=0
 RunService.Heartbeat:Connect(function(dt)
  lastScan+=dt
  if lastScan<.15 then return end
  local elapsed=lastScan;lastScan=0
  local cam=workspace.CurrentCamera
  if not cam then return end
  local low=localPlayer:GetAttribute("PerformanceTier")=="Low"
  local seen=0
  for _,p in ipairs(Players:GetPlayers())do
   local char=p.Character
   local model=char and char:FindFirstChild("HeldWeapon")
   local blade=model and model:FindFirstChild("Blade")
   local near=blade and (cam.CFrame.Position-blade.Position).Magnitude<(low and 40 or 78)
   if not near or not isVoid(model) or (low and p~=localPlayer) or seen>=6 then
    cleanup(p)
   else
    seen+=1
    if not tracked[p] or tracked[p].model~=model then track(p,model)end
    local s=tracked[p]
    if s then
     local root=char:FindFirstChild("HumanoidRootPart")
     local vel=root and root.AssemblyLinearVelocity or Vector3.zero
     local speed=Vector3.new(vel.X,0,vel.Z).Magnitude
     local power=math.clamp(speed/20,.35,1.7)
     local inspection=p==localPlayer and localPlayer.PlayerGui:FindFirstChild("WeaponInspection")
     local isInspecting=inspection and inspection.Enabled
     s.smoke.Rate=low and 2 or (isInspecting and 14 or 4+speed*.4)
     s.fire.Rate=low and 3 or (isInspecting and 18 or 6+speed*.5)
     s.edge.Rate=low and 1 or (isInspecting and 12 or 3+speed*.3)
     local glow=s.items[4]
     if glow.Parent then glow.Brightness=(low and .45 or 1)*power end
     if p==localPlayer and not low and speed>9 and not isInspecting and os.clock()-s.lastGhost>.19 then
      s.lastGhost=os.clock()
      local ghost=blade:Clone()
      for _,ch in ipairs(ghost:GetChildren())do ch:Destroy()end
      ghost.Name="LocalVoidBladeAfterimage"
      ghost.Anchored=true;ghost.CanCollide=false;ghost.CanTouch=false;ghost.CanQuery=false;ghost.CastShadow=false
      ghost.Material=Enum.Material.Neon;ghost.Color=Color3.fromRGB(122,24,212);ghost.Transparency=.75
      ghost.CFrame=blade.CFrame;ghost.Parent=workspace
      Tween:Create(ghost,TweenInfo.new(.26,Enum.EasingStyle.Quad),{Transparency=1}):Play()
      Debris:AddItem(ghost,.3)
     end
    end
   end
  end
 end)
 localPlayer:SetAttribute("ReferenceBladeFXReady",true)
end)


