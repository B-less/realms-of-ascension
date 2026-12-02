local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local Workspace=game:GetService("Workspace")
local TweenService=game:GetService("TweenService")

local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))

local old=Workspace:FindFirstChild("TreasureChests")
if old then old:Destroy() end
local folder=Instance.new("Folder")
folder.Name="TreasureChests"
folder.Parent=Workspace

local rng=Random.new()
local claims=0
local slots={}

local RARITIES={
 {Name="Common",Weight=70,Color=Color3.fromRGB(255,205,105),Gold=1,Roll=0},
 {Name="Rare",Weight=24,Color=Color3.fromRGB(100,170,255),Gold=1.8,Roll=.05},
 {Name="Epic",Weight=6,Color=Color3.fromRGB(190,105,255),Gold=3.2,Roll=.18},
}

local function rarity()
 local r=rng:NextNumber(0,100)
 local acc=0
 for _,v in ipairs(RARITIES) do acc+=v.Weight;if r<=acc then return v end end
 return RARITIES[1]
end

local function part(parent,name,size,cf,color,mat)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=mat or Enum.Material.Wood
 p.Anchored=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Parent=parent
 return p
end

local function safeGround(origin)
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances={folder,Workspace:FindFirstChild("Enemies"),Workspace:FindFirstChild("NPCs")}
 local hit=Workspace:Raycast(origin+Vector3.new(0,220,0),Vector3.new(0,-500,0),params)
 return hit and hit.Position or origin
end

local function realmDefs()
 local defs={}
 local spawns=Workspace:FindFirstChild("RealmSpawns")
 local village=spawns and spawns:FindFirstChild("Spawn_Village_01")
 table.insert(defs,{Id="Village",Name="Ascension Village",Hub=village and village.Position or Vector3.new(0,10,0),Tier=1})
 for i,z in ipairs(Config.Zones or {}) do
  table.insert(defs,{Id=z.Id,Name=z.Name or z.Id,Hub=z.Hub or z.Center,Tier=i+1})
 end
 return defs
end

local OFFSETS={
 Vector3.new(52,0,48),
 Vector3.new(-66,0,-42),
}

local function setVisual(slot,active)
 local m=slot.model
 local prompt=m and m:FindFirstChild("PromptPart") and m.PromptPart:FindFirstChildOfClass("ProximityPrompt")
 if prompt then prompt.Enabled=active end
 for _,x in ipairs(m and m:GetDescendants() or {}) do
  if x:IsA("BasePart") then
   if x.Name~="PromptPart" then x.Transparency=active and (x:GetAttribute("BaseTransparency") or 0) or 1 end
   x.CanCollide=active and x.Name=="Base"
  elseif x:IsA("PointLight") or x:IsA("ParticleEmitter") then
   x.Enabled=active
  end
 end
end

local function buildSlot(def,index,pos)
 local m=Instance.new("Model")
 m.Name=("Treasure_%s_%02d"):format(def.Id,index)
 m:SetAttribute("Realm",def.Id)
 m:SetAttribute("Tier",def.Tier)
 m:SetAttribute("Active",true)
 local base=part(m,"Base",Vector3.new(4.8,2.5,3.4),CFrame.new(pos+Vector3.new(0,1.25,0)),Color3.fromRGB(105,67,35),Enum.Material.WoodPlanks)
 local lid=part(m,"Lid",Vector3.new(5,1.1,3.6),CFrame.new(pos+Vector3.new(0,3.05,0)),Color3.fromRGB(130,82,40),Enum.Material.WoodPlanks)
 local band1=part(m,"Band",Vector3.new(.45,3.7,3.7),CFrame.new(pos+Vector3.new(-1.5,1.85,0)),Color3.fromRGB(65,70,82),Enum.Material.Metal)
 local band2=part(m,"Band",Vector3.new(.45,3.7,3.7),CFrame.new(pos+Vector3.new(1.5,1.85,0)),Color3.fromRGB(65,70,82),Enum.Material.Metal)
 local lock=part(m,"Lock",Vector3.new(.9,.9,.25),CFrame.new(pos+Vector3.new(0,2.5,-1.82)),Color3.fromRGB(255,205,80),Enum.Material.Neon)
 for _,x in ipairs({base,lid,band1,band2,lock}) do x:SetAttribute("BaseTransparency",x.Transparency) end
 local ppPart=part(m,"PromptPart",Vector3.new(1,1,1),CFrame.new(pos+Vector3.new(0,2.2,-2.3)),Color3.new(1,1,1),Enum.Material.SmoothPlastic)
 ppPart.Transparency=1;ppPart.CanCollide=false;ppPart.CanQuery=false
 local prompt=Instance.new("ProximityPrompt")
 prompt.ActionText="Open Treasure";prompt.ObjectText=def.Name
 prompt.HoldDuration=.45;prompt.MaxActivationDistance=12;prompt.RequiresLineOfSight=false
 prompt.Parent=ppPart
 local light=Instance.new("PointLight");light.Color=lock.Color;light.Range=12;light.Brightness=1.1;light.Parent=lock
 local att=Instance.new("Attachment");att.Parent=lock
 local emitter=Instance.new("ParticleEmitter")
 emitter.Rate=4;emitter.Lifetime=NumberRange.new(.8,1.3);emitter.Speed=NumberRange.new(.5,1.4)
 emitter.SpreadAngle=Vector2.new(180,180);emitter.LightEmission=1;emitter.Size=NumberSequence.new(.18,0)
 emitter.Color=ColorSequence.new(lock.Color);emitter.Parent=att
 m.PrimaryPart=base;m.Parent=folder
 local slot={model=m,def=def,pos=pos,lid=lid,lock=lock,prompt=prompt,active=true,rarity=rarity()}
 table.insert(slots,slot)
 return slot
end

local function applyRarity(slot)
 local rr=slot.rarity
 slot.lock.Color=rr.Color
 local l=slot.lock:FindFirstChildOfClass("PointLight");if l then l.Color=rr.Color end
 local att=slot.lock:FindFirstChildOfClass("Attachment");local e=att and att:FindFirstChildOfClass("ParticleEmitter");if e then e.Color=ColorSequence.new(rr.Color) end
 slot.prompt.ObjectText=slot.def.Name.." • "..rr.Name
 slot.model:SetAttribute("Rarity",rr.Name)
end

local function claim(player,slot)
 if not slot or not slot.active or not slot.model.Parent then return false,"inactive" end
 local data=PDS.Get(player)
 local char=player.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not data or not root then return false,"not-ready" end
 if (root.Position-slot.pos).Magnitude>18 then return false,"too-far" end
 slot.active=false;slot.model:SetAttribute("Active",false);slot.prompt.Enabled=false
 claims+=1;Workspace:SetAttribute("TreasureClaims",claims)
 local rr=slot.rarity
 local baseGold=70+slot.def.Tier*55
 local gold=math.floor(baseGold*rr.Gold*(player:GetAttribute("GP_Gold") or 1))
 PDS.AddGold(player,gold)
 local extras={}
 if rng:NextNumber()<.42 then
  local qty=rng:NextInteger(1,math.min(3,1+math.floor(slot.def.Tier/2)))
  PDS.GiveItem(player,"Potion",qty);table.insert(extras,qty.." potion"..(qty>1 and "s" or ""))
 end
 if rng:NextNumber()<rr.Roll then
  data.FreeRolls=(data.FreeRolls or 0)+1;PDS.Push(player);table.insert(extras,"1 free skin roll")
 end
 local text=("%s treasure: +%d gold"):format(rr.Name,gold)
 if #extras>0 then text..=" + "..table.concat(extras,", ") end
 PDS.Notify(player,text)
 -- the lid swings open on its back hinge (not a slide-and-tilt), overshoots, and settles with a bounce
 local hinge=Vector3.new(0,-slot.lid.Size.Y/2,slot.lid.Size.Z/2)
 local closedCF=slot.lid.CFrame
 local function hingeCF(deg) return closedCF*CFrame.new(hinge)*CFrame.Angles(math.rad(-deg),0,0)*CFrame.new(-hinge) end
 local swing=TweenService:Create(slot.lid,TweenInfo.new(.28,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{CFrame=hingeCF(122)})
 swing.Completed:Connect(function()
  if slot.lid.Parent then TweenService:Create(slot.lid,TweenInfo.new(.38,Enum.EasingStyle.Bounce,Enum.EasingDirection.Out),{CFrame=hingeCF(104)}):Play() end
 end)
 swing:Play()
 -- reward burst: coins and glints thrown up out of the chest, falling under gravity
 do
  local emitHost=Instance.new("Part")
  emitHost.Anchored=true;emitHost.CanCollide=false;emitHost.CanQuery=false;emitHost.CanTouch=false;emitHost.Transparency=1
  emitHost.Size=Vector3.new(3,.2,2);emitHost.CFrame=closedCF*CFrame.new(0,-.2,0);emitHost.Parent=slot.model
  local em=Instance.new("ParticleEmitter")
  em.Texture="rbxasset://textures/particles/sparkles_main.dds"
  em.Color=ColorSequence.new(Color3.fromRGB(255,224,110),Color3.fromRGB(255,170,40))
  em.LightEmission=.9;em.Lifetime=NumberRange.new(.7,1.2);em.Speed=NumberRange.new(14,26)
  em.SpreadAngle=Vector2.new(32,32);em.EmissionDirection=Enum.NormalId.Top
  em.Acceleration=Vector3.new(0,-48,0);em.Rate=0;em.RotSpeed=NumberRange.new(-260,260)
  em.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.6),NumberSequenceKeypoint.new(1,0)})
  em.Parent=emitHost
  task.delay(.18,function() em:Emit(28) end)
  game:GetService("Debris"):AddItem(emitHost,2)
 end
 task.delay(1.1,function() if slot.model.Parent then setVisual(slot,false) end end)
 local respawn=rng:NextInteger(75,135)
 slot.model:SetAttribute("RespawnSeconds",respawn)
 task.delay(respawn,function()
  if not slot.model.Parent then return end
  slot.lid.CFrame=CFrame.new(slot.pos+Vector3.new(0,3.05,0))
  slot.rarity=rarity();applyRarity(slot)
  slot.active=true;slot.model:SetAttribute("Active",true);setVisual(slot,true)
 end)
 return true,rr.Name,gold
end

for _,def in ipairs(realmDefs()) do
 for i,off in ipairs(OFFSETS) do
  local scale=def.Id=="Village" and 1 or 1.7
  local raw=def.Hub+off*scale
  local ground=safeGround(raw)
  local slot=buildSlot(def,i,ground)
  applyRarity(slot)
  slot.prompt.Triggered:Connect(function(player)claim(player,slot)end)
 end
end

local test=ServerStorage:FindFirstChild("TreasureTestClaim")
if test then test:Destroy() end
test=Instance.new("BindableFunction");test.Name="TreasureTestClaim";test.Parent=ServerStorage
test.OnInvoke=function(player,index)
 local slot=slots[index or 1]
 if not slot then return false,"missing" end
 if player.Character then player.Character:PivotTo(CFrame.new(slot.pos+Vector3.new(0,4,7))) end
 task.wait(.15)
 return claim(player,slot)
end

Workspace:SetAttribute("TreasureSystemReady",true)
Workspace:SetAttribute("TreasureChestCount",#slots)
Workspace:SetAttribute("TreasureClaims",0)
print("[Ascension] Treasure exploration ready:",#slots,"chests")
