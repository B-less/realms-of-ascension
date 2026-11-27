-- FULL 3D WORLD BUILDER / Realms of Ascension.
-- Build once in Roblox Studio EDIT. Creates real volumetric collision geometry,
-- never 2D scenery or billboard cutouts. No existing objects are destroyed.
local Builder={}
local WS=game:GetService("Workspace")
local RS=game:GetService("ReplicatedStorage")
local Config=require(RS:WaitForChild("GameConfig"))
local C={
 stone=Color3.fromRGB(43,54,70),basalt=Color3.fromRGB(31,32,45),
 edge=Color3.fromRGB(96,117,139),gold=Color3.fromRGB(220,170,89),
 cyan=Color3.fromRGB(63,226,243),blue=Color3.fromRGB(94,132,250),
 white=Color3.fromRGB(211,238,248),wood=Color3.fromRGB(66,43,34),
 green=Color3.fromRGB(80,157,103),leaf=Color3.fromRGB(45,105,83),
 orange=Color3.fromRGB(250,106,38),sand=Color3.fromRGB(204,168,111),
 purple=Color3.fromRGB(160,85,255),ice=Color3.fromRGB(129,213,244)}
local M=Enum.Material
local function buildPart(parent,name,size,cf,color,material,kind,collide)
 local p=Instance.new(kind or "Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or M.Slate;p.Anchored=true
 p.CanCollide=collide~=false;p.CanTouch=false
 p.CastShadow=(material~=M.Neon and material~=M.Glass)
 p.Parent=parent
 return p
end
local function block(parent,name,pos,size,color,material,collide)
 return buildPart(parent,name,size,CFrame.new(pos),color,material,"Part",collide)
end
local function cylinder(parent,name,pos,radius,height,color,material,collide)
 local p=buildPart(parent,name,Vector3.new(height,radius*2,radius*2),
 CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2),color,material,"Part",collide)
 p.Shape=Enum.PartType.Cylinder;return p
end
local function sphere(parent,name,pos,radius,color,material,collide)
 local p=block(parent,name,pos,Vector3.new(radius*2,radius*2,radius*2),color,material,collide)
 p.Shape=Enum.PartType.Ball;return p
end
local function arc(parent,name,center,radius,segments,color,thick,material)
 for i=1,segments do
  local a=(i-.5)*math.pi*2/segments
  local p=center+Vector3.new(math.cos(a)*radius,math.sin(a)*radius,0)
  buildPart(parent,name.."_"..i,
   Vector3.new(thick or .7,math.pi*2*radius/segments+.10,thick or .7),
   CFrame.new(p)*CFrame.Angles(0,0,a+math.pi/2),color,material or M.Metal,"Part",false)
 end
end
local function runes(parent,center,scale,color)
 -- Four raised 3D geometric runes surrounding a portal. No image decals.
 for n=0,3 do
  local a=n*math.pi/2
  local p=center+Vector3.new(math.cos(a)*scale,math.sin(a)*scale,0)
  local root=Instance.new("Model");root.Name="SolidRune_"..n;root.Parent=parent
  for i=-1,1,2 do
   buildPart(root,"AngledStroke",Vector3.new(.20,2.2,.33),
    CFrame.new(p+Vector3.new(i*.43,0,0))*CFrame.Angles(0,0,i*.38),
    color,M.Neon,"Part",false)
  end
  block(root,"RuneCore",p,Vector3.new(1.45,.22,.4),color,M.Neon,false)
 end
end
local function light(parent,pos,color,range,brightness)
 local anchor=sphere(parent,"LuminousOrb",pos,.65,color,M.Neon,false)
 local l=Instance.new("PointLight");l.Brightness=brightness or 1.0;l.Range=range or 16
 l.Color=color;l.Shadows=false;l.Parent=anchor
 return anchor
end
local function torch(parent,pos,color)
 cylinder(parent,"IronBraziershaft",pos+Vector3.new(0,2,0),.32,4,C.edge,M.Metal)
 sphere(parent,"CoalBowl",pos+Vector3.new(0,4.35,0),.80,C.basalt,M.Slate)
 light(parent,pos+Vector3.new(0,4.9,0),color,13,.7)
end
local function steps(parent,start,zcount,width,stone)
 for i=1,zcount do
  block(parent,"RisingStep_"..i,start+Vector3.new(0,i*.2, i*4),
    Vector3.new(width,1+i*.22,4.6),stone,M.Slate)
 end
end
local function tower(parent,pos,height,theme)
 local t=Instance.new("Model");t.Name="SculptedTower";t.Parent=parent
 cylinder(t,"TowerFoundation",pos+Vector3.new(0,.6,0),5,1.2,C.basalt,M.Slate)
 cylinder(t,"TowerBody",pos+Vector3.new(0,height*.5,0),3.3,height,theme,M.Slate)
 for i=0,4 do
  local a=i*math.pi*2/5
  local p=pos+Vector3.new(math.sin(a)*2.9,height*.6,math.cos(a)*2.9)
  cylinder(t,"FlutedColumn",p,.37,height*.8,C.edge,M.Marble)
 end
 cylinder(t,"UpperCrown",pos+Vector3.new(0,height+.8,0),4.2,1.4,C.gold,M.Metal)
 for j=1,6 do
  local a=j*math.pi/3
  local p=pos+Vector3.new(math.cos(a)*3.3,height+2,math.sin(a)*3.3)
  buildPart(t,"ThreeDimensionalFinial",Vector3.new(1.4,3.0,1.4),
    CFrame.new(p)*CFrame.Angles(0,a,.2),C.edge,M.Metal,"WedgePart",false)
 end
 light(t,pos+Vector3.new(0,height+5,0),theme,20,1)
 return t
end
local function pillar(parent,pos,height,trim)
 cylinder(parent,"SculptedColumn",pos+Vector3.new(0,height*.5,0),1.55,height,C.stone,M.Marble)
 cylinder(parent,"CapitalTop",pos+Vector3.new(0,height+.35,0),2.3,.7,trim,M.Metal)
 cylinder(parent,"ColumnFoot",pos+Vector3.new(0,.55,0),2.3,1.1,C.edge,M.Slate)
end
local function ground(position,ignore,minimum,maximum)
 local ray=RaycastParams.new()
 ray.FilterType=Enum.RaycastFilterType.Exclude
 ray.FilterDescendantsInstances=ignore and {ignore} or {}
 local hit=WS:Raycast(Vector3.new(position.X,maximum or 350,position.Z),
                     Vector3.new(0,-(maximum or 350)*2-400,0),ray)
 if hit and (not minimum or hit.Position.Y>=minimum)then return hit.Position.Y end
 return position.Y
end
local function propSword(parent,pos,index,color)
 local s=Instance.new("Model");s.Name=("PhysicalSword_%02d"):format(index);s.Parent=parent
 local cf=CFrame.new(pos)*CFrame.Angles(0,math.rad(index*23),math.rad(index%2==0 and 14 or -14))
 local blade=5.3+(index%3)*.55
 local grip=buildPart(s,"VolumetricGrip",Vector3.new(.44,1.9,.52),
  cf*CFrame.new(0,1.35,0),C.wood,M.Wood,"Part",false)
 local pommel=sphere(s,"MetalPommel",pos+Vector3.new(0,.35,0),.6,C.gold,M.Metal,false)
 buildPart(s,"BronzeCrossguard",Vector3.new(2.9,.47,.78),cf*CFrame.new(0,2.3,0),
  C.gold,M.Metal,"Part",false)
 buildPart(s,"SolidSteelBlade",Vector3.new(.9,blade,.51),
  cf*CFrame.new(0,2.6+blade/2,0),C.white,M.Metal,"Part",false)
 -- Solid beveled prism edges and blade tip; no 2D sword sprites.
 for k=-1,1,2 do
  buildPart(s,"ThreeDimensionalEdge",Vector3.new(.37,blade*.93,.20),
   cf*CFrame.new(k*.51,2.65+blade/2,.02)*CFrame.Angles(0,0,k*.06),
   color,M.Metal,"Part",false)
 end
 buildPart(s,"SolidBladeTip",Vector3.new(.95,1.4,.54),
  cf*CFrame.new(0,3.1+blade,0),color,M.Metal,"WedgePart",false)
 buildPart(s,"EnergyRunicInlay",Vector3.new(.17,blade*.55,.55),
  cf*CFrame.new(0,3.0+blade*.5,.09),color,M.Neon,"Part",false)
 for ring=1,2 do
  cylinder(s,"GemSocket",pos+Vector3.new(0,2.3+(ring-1)*1.5,0),.20,.52,
    color,M.Glass,false)
 end
 s:SetAttribute("ExhibitionOnly",true)
 return s
end
local function solidArmory(parent,center)
 local armory=Instance.new("Model");armory.Name="NineSwordsPhysicalArmory";armory.Parent=parent
 block(armory,"ArmoryStairs",center+Vector3.new(0,.4,0),Vector3.new(72,1,29),C.basalt,M.Slate)
 for i=1,9 do
  local x=(i-5)*7.6
  local p=center+Vector3.new(x,1.3,0)
  cylinder(armory,"ArtifactPedestal",p,2.25,2.4,C.stone,M.Marble)
  cylinder(armory,"RunicLip",p+Vector3.new(0,1.4,0),2.55,.38,C.gold,M.Metal)
  propSword(armory,p+Vector3.new(0,1.6,0),i,
   Color3.fromHSV((i-1)/9,.60,.95))
  for n=1,3 do
   local a=n*math.pi*2/3
   sphere(armory,"FloatingHiltGem",p+Vector3.new(math.cos(a)*1.5,8.5,math.sin(a)*1.5),
    .24,Color3.fromHSV((i-1)/9,.8,1),M.Neon,false)
  end
 end
 return armory
end
local function central(parent)
 local model=Instance.new("Model");model.Name="AscensionCitadel";model.Parent=parent
 local center=Vector3.new(0,0,215)
 local y=ground(center,parent,-30,280);center=Vector3.new(center.X,y,center.Z)
 model:SetAttribute("GroundY",y)
 -- Real 3D stone approach from the existing training area.
 for i=1,17 do
  local z=104+i*5.7
  local gy=ground(Vector3.new(0,0,z),parent,-30,280)
  block(model,"CitadelApproachStone",Vector3.new(0,gy+.24,z),
   Vector3.new(20,.45,5.8),i%4==0 and C.edge or C.stone,M.Cobblestone)
  if i%3==0 then
   for _,side in ipairs({-1,1})do
    cylinder(model,"RoadRunestone",Vector3.new(side*11,gy+1.15,z),.50,2,C.gold,M.Metal)
    sphere(model,"RoadGem",Vector3.new(side*11,gy+2.6,z),.54,C.cyan,M.Neon,false)
   end
  end
 end
 -- Huge volumetric arch gateway.
 local gateBase=Vector3.new(0,ground(Vector3.new(0,0,118),parent,-30,280),118)
 for _,x in ipairs({-13,13})do
  pillar(model,gateBase+Vector3.new(x,0,0),17,C.gold)
 end
 block(model,"MassivePortalLintel",gateBase+Vector3.new(0,18,0),
  Vector3.new(31,3,5),C.stone,M.Marble)
 arc(model,"3DSolidPortalRing",gateBase+Vector3.new(0,10,0),7.3,20,C.cyan,.62,M.Neon)
 runes(model,gateBase+Vector3.new(0,10,0),10.5,C.gold)
 for _,x in ipairs({-17,17})do
  torch(model,gateBase+Vector3.new(x,0,7),C.orange)
 end
 -- Open-air citadel that is physically traversable (not a painted castle).
 block(model,"OctagonalHallFloor",center+Vector3.new(0,.4,0),
  Vector3.new(94,1.8,82),C.basalt,M.Cobblestone)
 for step=1,3 do
  block(model,"RaisedHexagonalDais_"..step,
   center+Vector3.new(0,.5+step*.48,21),
   Vector3.new(30-step*4,1,24-step*3),step%2==0 and C.stone or C.edge,M.Marble)
 end
 for x=-1,1,2 do
  for z=-1,1,2 do
   pillar(model,center+Vector3.new(x*42,1,z*35),20,C.gold)
  end
 end
 for i=0,7 do
  local a=i*math.pi/4
  local p=center+Vector3.new(math.cos(a)*37,0,math.sin(a)*34)
  cylinder(model,"OuterButtress",p+Vector3.new(0,7,0),2.25,14,C.stone,M.Slate)
  cylinder(model,"OuterCrown",p+Vector3.new(0,14.6,0),3.0,1.4,C.gold,M.Metal)
  sphere(model,"ArcaneFlame",p+Vector3.new(0,16.8,0),1.65,i%2==0 and C.cyan or C.purple,M.Neon,false)
 end
 -- Massive physical crossbeams above the open gallery, no texture roofs.
 for _,z in ipairs({-34,34})do
  block(model,"GiantStoneCrossbeam",center+Vector3.new(0,20.5,z),Vector3.new(88,2.4,5.2),C.edge,M.Marble)
 end
 for _,x in ipairs({-42,42})do
  block(model,"GiantStoneSideBeam",center+Vector3.new(x,20.5,0),Vector3.new(5.2,2.4,74),C.edge,M.Marble)
 end
 local altar=center+Vector3.new(0,4.4,22)
 cylinder(model,"RealmCorePillar",altar+Vector3.new(0,4.3,0),3.2,7.8,C.stone,M.Marble)
 sphere(model,"3DCelestialHeart",altar+Vector3.new(0,11.5,0),4.0,C.cyan,M.Glass,false)
 arc(model,"CelestialHeartEnergyRing",altar+Vector3.new(0,11.5,0),6.8,22,C.gold,.55,M.Neon)
 light(model,altar+Vector3.new(0,11.5,0),C.cyan,22,1.2)
 for i=0,11 do
  local a=i*math.pi/6
  local p=altar+Vector3.new(math.cos(a)*9,11+math.sin(a*3),math.sin(a)*9)
  buildPart(model,"OrbitingSolidShard",Vector3.new(1.4,4.2,.7),
  CFrame.new(p)*CFrame.Angles(.24,a,.32),C.purple,M.Glass,"WedgePart",false)
 end
 solidArmory(model,center+Vector3.new(0,1.6,-16))
 local stage=Instance.new("Model");stage.Name="AscensionAerialSpire";stage.Parent=model
 tower(stage,center+Vector3.new(-52,2,18),29,C.purple)
 tower(stage,center+Vector3.new(52,2,18),29,C.blue)
 return model
end
local function regionStone(parent,base,accent)
 block(parent,"SanctuaryFoundation",base+Vector3.new(0,.55,0),
  Vector3.new(50,1.2,50),C.basalt,M.Rock)
 for _,x in ipairs({-23,23})do
  for _,z in ipairs({-23,23})do
   pillar(parent,base+Vector3.new(x,1,z),12,accent)
  end
 end
 local obelisk=buildPart(parent,"RaisedMonolithCore",
  Vector3.new(5,13,5),CFrame.new(base+Vector3.new(0,7,0))*CFrame.Angles(0,.27,0),
  accent,M.Marble,"WedgePart",true)
 sphere(parent,"MonolithSphere",base+Vector3.new(0,17,0),3.3,accent,M.Glass,false)
 arc(parent,"Floating3DGlyphHalo",base+Vector3.new(0,17,0),5.1,18,C.gold,.5,M.Metal)
 for i=1,4 do
  local a=i*math.pi/2
  local p=base+Vector3.new(math.cos(a)*16,1,math.sin(a)*16)
  torch(parent,p,accent)
 end
end
local function wilds(parent,base)
 local b=base+Vector3.new(0,1.5,0)
 cylinder(parent,"ElderTreeSolidTrunk",b+Vector3.new(0,15,0),4.5,30,C.wood,M.Wood)
 for i=1,5 do
  local a=i*math.pi*2/5
  local endP=b+Vector3.new(math.cos(a)*12,26+math.sin(a)*4,math.sin(a)*11)
  buildPart(parent,"AncientBranch",Vector3.new(3.0,17,3.0),
   CFrame.lookAt((b+Vector3.new(0,21,0)+endP)*.5,endP)*CFrame.Angles(math.pi/2,0,0),
   C.wood,M.Wood,"Part")
  sphere(parent,"3DForestCanopy",endP+Vector3.new(0,5,0),8.2,i%2==0 and C.green or C.leaf,M.Grass)
  for v=1,2 do
   cylinder(parent,"HangingRoot",endP+Vector3.new(v*2-3,-5,v),.17,7,
    C.leaf,M.Grass,false)
  end
 end
 for i=1,14 do
  local a=i*2.399
  local r=12+i%4*2
  local pos=b+Vector3.new(math.cos(a)*r,0,math.sin(a)*r)
  cylinder(parent,"MushroomStem",pos+Vector3.new(0,1.3,0),.28,2.7,C.white,M.SmoothPlastic,false)
  sphere(parent,"VolumetricMushroomCap",pos+Vector3.new(0,2.9,0),1.15,
    i%2==0 and C.purple or C.orange,M.SmoothPlastic,false)
 end
end
local function cave(parent,base)
 for i=1,16 do
  local a=i*2.399
  local r=9+(i%5)*2.4
  local size=6+(i%4)*3
  local p=base+Vector3.new(math.cos(a)*r,size*.38,math.sin(a)*r)
  buildPart(parent,"FacetedCrystal3D",Vector3.new(2.6,size,3.0),
   CFrame.new(p)*CFrame.Angles(.09*i,.26*i,(i%2==0 and .2 or -.2)),
   i%2==0 and C.purple or C.cyan,M.Glass,"WedgePart",false)
  if i%3==0 then
   sphere(parent,"CrystalCores",p+Vector3.new(0,2,0),1.3,C.cyan,M.Neon,false)
  end
 end
 for i=1,7 do
  local a=i*math.pi*2/7
  block(parent,"CaveBasaltColumn",base+Vector3.new(math.cos(a)*18,8,math.sin(a)*18),
   Vector3.new(4.5,16,4.5),C.basalt,M.Basalt)
 end
end
local function snow(parent,base)
 for i=1,10 do
  local a=i*2.399
  local r=9+(i%4)*3
  local height=10+(i%5)*5
  local p=base+Vector3.new(math.cos(a)*r,2+height/2,math.sin(a)*r)
  buildPart(parent,"Giant3DIceShard",Vector3.new(4.3,height,4.5),
   CFrame.new(p)*CFrame.Angles(.02,.25*i,.12),C.ice,M.Ice,"WedgePart",true)
  sphere(parent,"FrozenStoneOrb",p+Vector3.new(0,height*.5,0),1.4,C.white,M.Glass,false)
 end
 for i=1,5 do
  block(parent,"FrozenBridgeSegment",base+Vector3.new(-25+i*5,.4,-28),
   Vector3.new(5,1.2,12),C.ice,M.Ice)
 end
end
local function desert(parent,base)
 for i=1,5 do
  local s=34-(i-1)*6
  block(parent,"PyramidReal3DLayer_"..i,
  base+Vector3.new(0,i*3.1,0),Vector3.new(s,3.1,s),C.sand,M.Sandstone)
 end
 buildPart(parent,"Pyramid3DTip",Vector3.new(7,6,7),
  CFrame.new(base+Vector3.new(0,20,0))*CFrame.Angles(0,.6,0),
  C.gold,M.Metal,"WedgePart")
 for i=1,8 do
  local a=i*math.pi/4
  local p=base+Vector3.new(math.cos(a)*20,3,math.sin(a)*20)
  cylinder(parent,"ObeliskSolidBase",p,1.9,5,C.sand,M.Sandstone)
  buildPart(parent,"DuneWedge",Vector3.new(4,6,5),
   CFrame.new(p+Vector3.new(0,4,0))*CFrame.Angles(0,a,0),
   C.gold,M.Sandstone,"WedgePart",true)
 end
end
local function volcano(parent,base)
 for i=1,12 do
  local a=i*2.399
  local r=8+(i%4)*4
  local height=8+(i%5)*3
  local p=base+Vector3.new(math.cos(a)*r,height*.5,math.sin(a)*r)
  buildPart(parent,"SolidBasaltFang",Vector3.new(4,height,5),
   CFrame.new(p)*CFrame.Angles(.10,.23*i,(i%3-1)*.17),
   C.basalt,M.Basalt,"WedgePart",true)
  if i%2==0 then
   block(parent,"VolumetricMagmaVein",p+Vector3.new(0,1,1),Vector3.new(.5,height*.7,.8),
     C.orange,M.Neon,false)
  end
 end
 cylinder(parent,"MagmaChamber",base+Vector3.new(0,3,0),9,5,C.basalt,M.Basalt)
 sphere(parent,"Real3DMagmaCore",base+Vector3.new(0,11.5,0),6,C.orange,M.Neon,false)
 for n=1,14 do
  local a=n*2.399
  local p=base+Vector3.new(math.cos(a)*10,10+(n%3)*3,math.sin(a)*10)
  sphere(parent,"FloatingEmberStone",p,.45+(n%3)*.25,C.orange,M.Neon,false)
 end
end
local themes={
 Wilds={color=C.green,fn=wilds},
 Cave={color=C.purple,fn=cave},
 Snow={color=C.ice,fn=snow},
 Desert={color=C.sand,fn=desert},
 Volcano={color=C.orange,fn=volcano}}
local function region(parent,zone)
 local info=themes[zone.Id]
 if not info then return end
 local regionModel=Instance.new("Model");regionModel.Name=zone.Id.."_VolumetricSanctuary";regionModel.Parent=parent
 local sample=zone.Hub+Vector3.new(155,0,130)
 local y=ground(sample,parent,-80,340)
 local base=Vector3.new(sample.X,y,sample.Z)
 regionModel:SetAttribute("RequiredLevel",zone.MinLevel or 1)
 regionModel:SetAttribute("Realm",zone.Id)
 regionModel:SetAttribute("WorldGroundY",y)
 regionStone(regionModel,base,info.color)
 info.fn(regionModel,base)
 for j=1,6 do
  local a=j*math.pi/3
  local pos=base+Vector3.new(math.cos(a)*30,0,math.sin(a)*30)
  cylinder(regionModel,"BoundaryMarker",pos+Vector3.new(0,1.2,0),.65,2.4,C.edge,M.Metal)
  sphere(regionModel,"RaisedRealWorldRune",pos+Vector3.new(0,3,0),.55,info.color,M.Neon,false)
 end
 return regionModel
end
function Builder.Build()
 local existing=WS:FindFirstChild("AscensionFull3DWorld")
 if existing then return "EXISTING "..existing:GetFullName().." parts="..tostring(existing:GetAttribute("SolidPartCount")) end
 local root=Instance.new("Folder");root.Name="AscensionFull3DWorld";root.Parent=WS
 root:SetAttribute("Builder","AscensionFull3DBuilder")
 root:SetAttribute("BuildTag","FULL_3D_ARCHITECTURE_V1")
 root:SetAttribute("AssetDesign","Volumetric geometry only - no 2D cutout scenery")
 central(root)
 local realmModels=Instance.new("Folder");realmModels.Name="FiveRealmSanctuaries";realmModels.Parent=root
 for _,zone in ipairs(Config.Zones or {})do region(realmModels,zone)end
 local parts,meshes,wedge,lights=0,0,0,0
 for _,obj in ipairs(root:GetDescendants())do
  if obj:IsA("BasePart")then parts+=1 end
  if obj:IsA("MeshPart")then meshes+=1 end
  if obj:IsA("WedgePart")then wedge+=1 end
  if obj:IsA("PointLight")then lights+=1 end
 end
 root:SetAttribute("SolidPartCount",parts)
 root:SetAttribute("3DRealmCount",#Config.Zones)
 root:SetAttribute("WedgePartCount",wedge)
 return ("BUILT real 3D parts=%d wedges=%d lights=%d realms=%d"):format(parts,wedge,lights,#Config.Zones)
end
return Builder
