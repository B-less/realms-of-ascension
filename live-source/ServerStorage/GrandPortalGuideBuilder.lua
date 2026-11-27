-- GRAND ASCENSION: 3D portal-guides, non-destructive one-time builder.
local Builder={}
local grand=workspace:WaitForChild("AscensionFull3DWorld"):WaitForChild("GrandAscensionV2")
local gates=grand:WaitForChild("GrandTravelers")
local entries={
 {"Wayfinder","The Grand Wayfinder","SkygateFromCity",18,455,Color3.fromRGB(234,191,88),true},
 {"SkySentinel","Celestial Sky Sentinel","SkygateFromCity",22,630,Color3.fromRGB(79,216,250)},
 {"ForgeMarshal","Titan Forge Marshal","ForgeGateFromCity",-118,477,Color3.fromRGB(243,129,51)},
 {"AstralSage","Astral Academy Sage","AcademyGateFromCity",118,477,Color3.fromRGB(179,108,250)},
 {"ForgeKeeper","Titan Quartermaster","TitanForgeGate",-280,486,Color3.fromRGB(248,151,82)},
 {"AcademyNavigator","Arcane Navigator","AcademyGate",245,540,Color3.fromRGB(115,172,253)},
 {"SkySteward","Sky Palace Steward","SkyPalaceGate",-36,1013,Color3.fromRGB(239,195,89)},
 {"GardenKeeper","Sky Garden Keeper","SkyGardenGate",-240,1057,Color3.fromRGB(91,220,146)},
 {"ArenaHerald","Celestial Arena Herald","SkyArenaGate",240,1127,Color3.fromRGB(241,91,107)}}
local function part(parent,name,size,cf,color,material,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or Enum.Material.SmoothPlastic;p.Anchored=true
 p.CanCollide=false;p.CanTouch=false;p.Parent=parent
 if shape then p.Shape=shape end
 return p
end
local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances={grand:WaitForChild("SovereignSkyKingdom")}
function Builder.Build()
 local old=grand:FindFirstChild("PortalGuideNPCs")
 if old then return "EXISTS "..#old:GetChildren().." guides" end
 local locations={}
 for _,e in ipairs(entries)do
  local model=gates:FindFirstChild(e[3]);local gem=model and model:FindFirstChild("PhysicalArcaneCore")
  assert(gem and gem:FindFirstChild("GrandTravelPrompt"),"Missing portal "..e[3])
  local h=workspace:Raycast(Vector3.new(e[4],210,e[5]),Vector3.new(0,-430,0),rp)
  assert(h and h.Instance.CanCollide,"Unsafe NPC location "..e[1])
  locations[e[1]]={y=h.Position.Y,gem=gem}
 end
 local root=Instance.new("Folder");root.Name="PortalGuideNPCs";root.Parent=grand
 for _,e in ipairs(entries)do
  local id,label,portal,x,z,color,central=e[1],e[2],e[3],e[4],e[5],e[6],e[7]
  local y=locations[id].y;local gem=locations[id].gem
  local pos=Vector3.new(x,y,z);local target=gem.Position
  local cf=CFrame.lookAt(pos+Vector3.new(0,3.2,0),Vector3.new(target.X,y+3.2,target.Z))
  local npc=Instance.new("Model");npc.Name=id;npc.Parent=root
  npc:SetAttribute("GuidePortalId",portal);npc:SetAttribute("GuideLabel",label)
  npc:SetAttribute("IsCentralWayfinder",central==true)
  npc:SetAttribute("GuideGroundY",y)
  local hrp=part(npc,"HumanoidRootPart",Vector3.new(2,2,1),cf,Color3.new(1,1,1))
  hrp.Transparency=1;hrp.CanQuery=false;npc.PrimaryPart=hrp
  part(npc,"Torso",Vector3.new(2.2,2.4,1.2),cf,Color3.fromRGB(35,47,68))
  part(npc,"ArmoredBreastplate",Vector3.new(2.35,1.45,1.25),cf*CFrame.new(0,.25,-.12),color,Enum.Material.Metal)
  part(npc,"3DCloak",Vector3.new(2.3,3.1,.24),cf*CFrame.new(0,-.8,.78),Color3.fromRGB(27,31,54),Enum.Material.Fabric)
  local head=part(npc,"Head",Vector3.new(1.6,1.6,1.6),cf*CFrame.new(0,1.93,0),Color3.fromRGB(225,187,151),nil,Enum.PartType.Ball)
  part(npc,"Helmet",Vector3.new(1.75,.50,1.75),cf*CFrame.new(0,2.54,0),color,Enum.Material.Metal)
  part(npc,"CompassGem",Vector3.new(.48,.48,.48),cf*CFrame.new(0,2.18,-.81),Color3.fromRGB(255,223,117),Enum.Material.Neon,Enum.PartType.Ball)
  for _,s in ipairs({-1,1})do
   part(npc,s<0 and "Left Leg" or "Right Leg",Vector3.new(.94,2.1,.95),cf*CFrame.new(s*.6,-2.15,0),Color3.fromRGB(42,48,65))
   part(npc,s<0 and "LeftBoot" or "RightBoot",Vector3.new(1.06,.5,1.18),cf*CFrame.new(s*.6,-3.11,-.08),Color3.fromRGB(26,30,42),Enum.Material.Metal)
  end
  part(npc,"Left Arm",Vector3.new(.9,2,.9),cf*CFrame.new(-1.52,-.15,0),Color3.fromRGB(48,65,85))
  local shoulder=(cf*CFrame.new(1.25,.7,0)).Position
  local delta=Vector3.new(target.X-shoulder.X,0,target.Z-shoulder.Z)
  local direction=delta.Magnitude>0 and delta.Unit or cf.LookVector
  local tip=shoulder+direction*3.1
  part(npc,"Right Arm",Vector3.new(.85,3.1,.85),
   CFrame.lookAt((shoulder+tip)*.5,tip)*CFrame.Angles(-math.pi/2,0,0),
   Color3.fromRGB(58,80,99))
  part(npc,"PointingHand",Vector3.new(.85,.85,.85),CFrame.new(tip),color,Enum.Material.Metal)
  part(npc,"PointingLight",Vector3.new(.65,.65,.65),CFrame.new(tip+direction*.55),color,Enum.Material.Neon,Enum.PartType.Ball)
  local disk=part(npc,"SolidGuideDisc",Vector3.new(.48,5,5),
   CFrame.new(pos+Vector3.new(0,.25,0))*CFrame.Angles(0,0,math.pi/2),
   Color3.fromRGB(49,61,77),Enum.Material.Slate,Enum.PartType.Cylinder)
  local orb=part(npc,"3DGuideOrb",Vector3.new(1.4,1.4,1.4),
   CFrame.new(pos+Vector3.new(0,7.1,0)),color,Enum.Material.Glass,Enum.PartType.Ball)
  local light=Instance.new("PointLight");light.Color=color;light.Brightness=.55;light.Range=13;light.Parent=orb
  local hum=Instance.new("Humanoid");hum.Name="Humanoid";hum.MaxHealth=150;hum.Health=150
  hum.BreakJointsOnDeath=false;hum.RequiresNeck=false;hum.AutoRotate=false;hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
  hum.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff;hum.Parent=npc
  local prompt=Instance.new("ProximityPrompt")
  prompt.Name="PortalGuidePrompt";prompt.ObjectText=label
  prompt.ActionText=central and "Find my portal" or "Show route"
  prompt.HoldDuration=.4;prompt.MaxActivationDistance=12
  prompt.RequiresLineOfSight=false;prompt.Parent=head
 end
 root:SetAttribute("GuideCount",#entries)
 root:SetAttribute("NPCDesign","Real 3D armored figures, physically pointing at real portals")
 return "BUILT "..#entries.." 3D NPC guides (8 gate sentinels + 1 class Wayfinder)"
end
return Builder