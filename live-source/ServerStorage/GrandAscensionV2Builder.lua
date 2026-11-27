-- GRAND ASCENSION V2: a large fully navigable 3D city and sky kingdom.
-- Edit-mode one-time builder; non-destructive, no 2D scenery and no remotes.
local B={}
local W=game:GetService("Workspace")
local M=Enum.Material
local C={
 dark=Color3.fromRGB(25,32,49),stone=Color3.fromRGB(51,69,91),
 light=Color3.fromRGB(114,143,164),gold=Color3.fromRGB(233,180,93),
 cyan=Color3.fromRGB(75,219,253),purple=Color3.fromRGB(170,95,255),
 ivory=Color3.fromRGB(200,217,224),wood=Color3.fromRGB(80,51,35),
 red=Color3.fromRGB(235,86,96),green=Color3.fromRGB(55,164,116),
 blue=Color3.fromRGB(95,142,245),lava=Color3.fromRGB(243,113,42)}
local Count=0
local function P(parent,name,position,size,color,material,collide,shape,cf)
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true;p.Size=size;p.CFrame=cf or CFrame.new(position)
 p.Color=color or C.stone;p.Material=material or M.Slate
 p.CanCollide=collide~=false;p.CanTouch=false
 p.CanQuery=true;p.CastShadow=(material~=M.Neon and material~=M.Glass)
 if shape then p.Shape=shape end
 p.Parent=parent;Count+=1
 return p
end
local function floor(parent,name,pos,size,color,material)
 return P(parent,name,pos,size,color,material,true)
end
local function cyl(parent,name,pos,r,height,color,mat,collide)
 return P(parent,name,pos,Vector3.new(height,2*r,2*r),color,mat,collide,
 Enum.PartType.Cylinder,CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2))
end
local function ball(parent,name,pos,r,color,mat,collide)
 return P(parent,name,pos,Vector3.new(2*r,2*r,2*r),color,mat,collide,Enum.PartType.Ball)
end
local function wedge(parent,name,pos,size,color,mat,angle)
 local p=Instance.new("WedgePart");p.Name=name;p.Anchored=true
 p.Size=size;p.CFrame=CFrame.new(pos)*CFrame.Angles(0,angle or 0,0)
 p.Color=color;p.Material=mat or M.Metal
 p.CanCollide=false;p.CanTouch=false;p.CastShadow=true;p.Parent=parent;Count+=1;return p
end
local function glow(parent,pos,color,range,brightness)
 local orb=ball(parent,"SolidLuminousCrystal",pos,.72,color,M.Neon,false)
 local l=Instance.new("PointLight");l.Color=color;l.Range=range or 19
 l.Brightness=brightness or .7;l.Shadows=false;l.Parent=orb
 return orb
end
local function post(parent,center,height,color,trim)
 cyl(parent,"FlutedStonePillar",center+Vector3.new(0,height/2,0),1.5,height,color,M.Marble)
 cyl(parent,"PillarFoot",center+Vector3.new(0,.45,0),2.2,.9,C.dark,M.Slate)
 cyl(parent,"PillarCapital",center+Vector3.new(0,height+.4,0),2.4,.8,trim,M.Metal)
end
local function ring(parent,center,r,segments,color,thick,plane)
 for i=1,segments do
  local a=(i-.5)*2*math.pi/segments
  local len=2*math.pi*r/segments+.12
  local x,y,z=math.cos(a)*r,math.sin(a)*r,0
  local cf=CFrame.new(center+Vector3.new(x,y,z))*CFrame.Angles(0,0,a+math.pi/2)
  if plane=="XZ" then
   cf=CFrame.new(center+Vector3.new(x,0,y))*CFrame.Angles(0,a+math.pi/2,0)
  end
  P(parent,"SolidRunicArchSegment",nil,Vector3.new(thick or .8,len,thick or .8),
   color,M.Metal,false,nil,cf)
 end
end
local function pennant(parent,pos,color)
 local shaft=P(parent,"BannerPole",pos+Vector3.new(0,6,0),Vector3.new(.35,12,.35),C.gold,M.Metal)
 local flag=P(parent,"HeavyClothStandard",pos+Vector3.new(2.2,9,0),Vector3.new(4,6,.45),color,M.Fabric,false)
 wedge(parent,"BannerFlourish",pos+Vector3.new(3.3,5.3,0),Vector3.new(2,2,.5),C.gold,M.Fabric,.4)
 ball(parent,"BannerFinial",pos+Vector3.new(0,12.4,0),.6,C.gold,M.Metal,false)
end
local function tower(parent,pos,height,theme)
 local m=Instance.new("Model");m.Name="ImperialGrandTower";m.Parent=parent
 cyl(m,"ButtressFooting",pos+Vector3.new(0,1,0),6.4,2,C.dark,M.Basalt)
 cyl(m,"StoneTowerBody",pos+Vector3.new(0,height/2+1.7,0),4.6,height,C.stone,M.Marble)
 for i=0,7 do
  local a=i*math.pi/4
  local off=Vector3.new(math.cos(a)*4.6,0,math.sin(a)*4.6)
  cyl(m,"VerticalGothicRib",pos+off+Vector3.new(0,height/2+2,0),.38,height,C.light,M.Metal)
  local crest=pos+off+Vector3.new(0,height+4,0)
  wedge(m,"RealStoneBattlement",crest,Vector3.new(2.8,5,2.8),C.gold,M.Metal,a)
 end
 cyl(m,"CrownBand",pos+Vector3.new(0,height+2,0),5.8,1.8,C.gold,M.Metal)
 local cap=pos+Vector3.new(0,height+8,0)
 for i=1,5 do
  cyl(m,"UpperSpireStage",pos+Vector3.new(0,height+4+i*2,0),
   math.max(.8,4-i*.64),2.2,i%2==0 and theme or C.ivory,M.Metal,false)
 end
 glow(m,cap+Vector3.new(0,10,0),theme,30,1)
 return m
end
local function shrub(parent,pos,season)
 cyl(parent,"LivingTreeTrunk",pos+Vector3.new(0,4,0),.75,8,C.wood,M.Wood)
 ball(parent,"VolumetricFoliage",pos+Vector3.new(0,10,0),4.5,season,M.Grass,false)
 for i=1,3 do
  local a=i*2.094
  ball(parent,"UpperCrown",pos+Vector3.new(math.cos(a)*2,11,math.sin(a)*2),2.6,season,M.Grass,false)
 end
end
local function prompt(parent,part,tab,act,display)
 local pp=Instance.new("ProximityPrompt")
 pp.Name="GrandAscensionInteract";pp.ActionText=act or "Inspect";pp.ObjectText=display or "Ascension"
 pp.RequiresLineOfSight=false;pp.MaxActivationDistance=12;pp.HoldDuration=.45
 if tab then pp:SetAttribute("CodexTab",tab) end
 pp.Parent=part
 return pp
end
local function gemPedestal(parent,pos,color,tab,text)
 cyl(parent,"MonolithicKioskBase",pos+Vector3.new(0,1.1,0),2.2,2.2,C.dark,M.Marble)
 cyl(parent,"BronzeHaloPedestal",pos+Vector3.new(0,2.45,0),2.55,.5,C.gold,M.Metal)
 local core=ball(parent,"ThreeDimensionalKioskHeart",pos+Vector3.new(0,5.8,0),2.45,color,M.Glass,false)
 ring(parent,core.Position,3.5,12,C.gold,.45)
 prompt(parent,core,tab,"Study",text)
 glow(parent,core.Position+Vector3.new(0,3.4,0),color,15,.45)
 return core
end
local function monument(parent,pos,accent)
 cyl(parent,"OctagonalBase",pos+Vector3.new(0,.8,0),7,1.6,C.dark,M.Marble)
 cyl(parent,"StoneColumnCore",pos+Vector3.new(0,11.2,0),2.9,21,C.ivory,M.Marble)
 for i=0,7 do
  local a=i*math.pi/4
  local off=Vector3.new(math.cos(a)*3.0,11.5,math.sin(a)*3.0)
  cyl(parent,"CarvedArcaneRib",pos+off,.48,19,C.gold,M.Metal,false)
 end
 cyl(parent,"MonumentCrest",pos+Vector3.new(0,23,0),4,2,C.gold,M.Metal)
 ball(parent,"True3DCelestialOrb",pos+Vector3.new(0,29,0),4,accent,M.Glass,false)
 ring(parent,pos+Vector3.new(0,29,0),6,18,C.gold,.65)
 glow(parent,pos+Vector3.new(0,36,0),accent,28,.85)
end
local function buildRoad(parent)
 local m=Instance.new("Model");m.Name="KingdomGrandAvenue";m.Parent=parent
 -- 650-stud continuous collision-backed road beyond the existing citadel.
 for i=1,13 do
  local z=238+(i-.5)*48
  floor(m,"WideHewnStoneAvenue",Vector3.new(0,1.6,z),
   Vector3.new(135,3.2,48.4),i%3==0 and C.stone or C.dark,M.Cobblestone)
  floor(m,"GrandCarpetOfLight",Vector3.new(0,3.25,z),Vector3.new(19,.18,46),C.gold,M.Metal)
  for _,s in ipairs({-1,1})do
   floor(m,"EmbossedOuterCurb",Vector3.new(s*69,4,z),
    Vector3.new(5,1.5,48),C.ivory,M.Marble)
   for k=1,2 do
    local zz=z-13+(k-1)*26
    local base=Vector3.new(s*60,3.2,zz)
    cyl(m,"RoyalLanternPost",base+Vector3.new(0,3.2,0),.42,6.4,C.gold,M.Metal)
    glow(m,base+Vector3.new(0,7.3,0),k%2==0 and C.cyan or C.purple,16,.5)
   end
  end
 end
 -- Carved wide in-world gateway arches.
 for _,z in ipairs({320,530,680})do
  for _,x in ipairs({-49,49})do
   post(m,Vector3.new(x,3.2,z),21,C.stone,C.gold)
   ball(m,"TorchAtGate",Vector3.new(x,29,z),2.4,C.cyan,M.Neon,false)
  end
  floor(m,"GrandStoneSkyLintel",Vector3.new(0,26,z),
   Vector3.new(108,5,8),C.stone,M.Marble)
  for j=1,7 do
   local x=(j-4)*14.5
   wedge(m,"RoyalCrownBattlement",Vector3.new(x,30.6,z),
     Vector3.new(8,8,8),j%2==0 and C.gold or C.ivory,M.Metal,j*.17)
  end
 end
 -- Walkable branching bridges across the void; both districts have safe approaches.
 for _,s in ipairs({-1,1})do
  for i=1,6 do
   local x=s*(65+(i-.5)*25)
   floor(m,"GuildApproachBridge",Vector3.new(x,1.6,487),
    Vector3.new(25.5,3.2,26),C.stone,M.Cobblestone)
   for _,zz in ipairs({-18,18})do
    floor(m,"BridgeParapet",Vector3.new(x,5,487+zz),
     Vector3.new(26,3.6,2),C.ivory,M.Marble)
   end
  end
 end
 return m
end
local function roundPlaza(parent,center,radius,accent)
 for x=-3,3 do
  for z=-3,3 do
   local pos=center+Vector3.new(x*27,0,z*27)
   floor(parent,"GrandPlazaStone",pos+Vector3.new(0,1.6,0),
    Vector3.new(27.2,3.2,27.2),(x+z)%3==0 and C.stone or C.dark,M.Cobblestone)
  end
 end
 for i=1,16 do
  local a=i*math.pi/8
  local p=center+Vector3.new(math.cos(a)*radius,3.2,math.sin(a)*radius)
  cyl(parent,"OuterCircularRunestone",p+Vector3.new(0,.9,0),1,1.8,C.gold,M.Metal)
  ball(parent,"PlazaGlowGem",p+Vector3.new(0,2.6,0),.6,accent,M.Neon,false)
 end
end
local function guild(parent,x,kind)
 local m=Instance.new("Model");m.Name=kind; m.Parent=parent
 local center=Vector3.new(x,0,487)
 local col=kind=="TitanForgeDistrict" and C.lava or C.cyan
 roundPlaza(m,center,89,col)
 for _,sx in ipairs({-77,77})do
  for _,sz in ipairs({-77,77})do
   tower(m,center+Vector3.new(sx,3.2,sz),39,col)
  end
 end
 for i=1,10 do
  local a=i*math.pi/5
  local pos=center+Vector3.new(math.cos(a)*61,3.2,math.sin(a)*61)
  post(m,pos,14,C.stone,col)
 end
 monument(m,center+Vector3.new(0,3.2,0),col)
 if kind=="TitanForgeDistrict" then
  -- A walkable 3D forge with anvils, physical molten metal, smithing tools.
  for i=1,6 do
   local a=i*math.pi/3
   local pos=center+Vector3.new(math.cos(a)*42,3.2,math.sin(a)*42)
   floor(m,"ForgedAnvilBlock",pos+Vector3.new(0,2,0),Vector3.new(7,4,5),C.dark,M.Metal)
   floor(m,"RaisedAnvilFace",pos+Vector3.new(0,4.2,0),Vector3.new(10,1,7),C.ivory,M.Metal)
   for j=1,3 do
    local angle=j*2.09
    local p=pos+Vector3.new(math.cos(angle)*7,0,math.sin(angle)*7)
    cyl(m,"MoltenFurnaceShell",p+Vector3.new(0,3,0),2.4,6,C.stone,M.Basalt)
    ball(m,"EmbodiedMoltenCore",p+Vector3.new(0,7,0),1.5,C.lava,M.Neon,false)
   end
  end
  gemPedestal(m,center+Vector3.new(0,3.2,32),col,"BAG","Titan Forge - Materials")
  gemPedestal(m,center+Vector3.new(0,3.2,-32),C.gold,"WEAPONS","Titans' Arsenal")
 else
  -- Observatory spires + celestial rings: an actual volumetric academy.
  for i=1,5 do
   local a=i*2*math.pi/5
   local pos=center+Vector3.new(math.cos(a)*42,3.2,math.sin(a)*42)
   cyl(m,"ScholarsStonePodium",pos+Vector3.new(0,1.5,0),5,3,C.stone,M.Marble)
   ball(m,"GlowingKnowledgeSphere",pos+Vector3.new(0,11,0),4,
     i%2==0 and C.purple or C.cyan,M.Glass,false)
   ring(m,pos+Vector3.new(0,11,0),6,16,C.gold,.50)
   tower(m,pos+Vector3.new(0,0,-9),23,C.purple)
  end
  gemPedestal(m,center+Vector3.new(0,3.2,32),col,"FACTION","Astral Academies")
  gemPedestal(m,center+Vector3.new(0,3.2,-32),C.purple,"QUESTS","Chronicles of Ascension")
 end
 return m
end
local function palace(parent)
 local m=Instance.new("Model");m.Name="EternalCrownPalace";m.Parent=parent
 local c=Vector3.new(0,0,758)
 -- Unified footprint, open front and north passage to the sky bridge.
 floor(m,"PalaceLivingFloor",Vector3.new(0,2,758),Vector3.new(175,4,139),C.ivory,M.Marble)
 floor(m,"RoyalCarpet",Vector3.new(0,4.1,758),Vector3.new(26,.25,136),C.gold,M.Metal)
 for _,x in ipairs({-82,82})do
  for _,z in ipairs({-61,61})do tower(m,Vector3.new(x,4,z+758),87,C.purple) end
  for j=1,7 do
   local z=694+j*17
   post(m,Vector3.new(x,4,z),24,C.stone,C.gold)
  end
 end
 for _,z in ipairs({693,823})do
  for j=-5,5 do
   if j<-1 or j>1 then
    floor(m,"ImperialBattlementWall",Vector3.new(j*14,13.3,z),
      Vector3.new(14.3,19,6),C.stone,M.Marble)
    wedge(m,"3DBattlementCrest",Vector3.new(j*14,25.2,z),
      Vector3.new(11,8,8),C.gold,M.Metal,.19*j)
   end
  end
 end
 -- Vast open colonnade with high roof beams (no inaccessible enclosing dome).
 for _,z in ipairs({705,747,787,817})do
  floor(m,"PalaceHighTraverse",Vector3.new(0,33,z),Vector3.new(169,4,5),C.gold,M.Metal)
 end
 for _,x in ipairs({-83,83})do
  floor(m,"PalaceRoofBeam",Vector3.new(x,33,758),Vector3.new(5,4,134),C.ivory,M.Marble)
 end
 for i=1,11 do
  local z=692+i*10.5
  for _,s in ipairs({-1,1})do
   local p=Vector3.new(s*58,4,z)
   cyl(m,"AisleColumn",p+Vector3.new(0,11,0),1.5,22,C.ivory,M.Marble)
   ball(m,"AisleLight",p+Vector3.new(0,24,0),1.0,
    i%2==0 and C.purple or C.cyan,M.Neon,false)
  end
 end
 -- Three-level royal dais with navigable broad stairs.
 for i=1,5 do
  floor(m,"RoyalAscendingDais",Vector3.new(0,3+i*.6,787+i*3),
   Vector3.new(46-i*3,1.2,18),i%2==0 and C.dark or C.stone,M.Marble)
 end
 local throne=Vector3.new(0,7,808)
 floor(m,"VolumetricThroneSeat",throne,Vector3.new(12,6,8),C.gold,M.Metal)
 floor(m,"ImperialThroneBack",throne+Vector3.new(0,7,3),
  Vector3.new(13,14,3),C.ivory,M.Marble)
 for i=1,5 do
  wedge(m,"ThreeDimensionalCrownSpikes",
    throne+Vector3.new((i-3)*2.7,15,3),Vector3.new(2.2,5.2,2.8),
    i%2==0 and C.purple or C.gold,M.Metal,i*.11)
 end
 ball(m,"FloatingTrueRealmCrown",throne+Vector3.new(0,22,0),4.0,C.cyan,M.Glass,false)
 ring(m,throne+Vector3.new(0,22,0),6.2,22,C.gold,.6)
 glow(m,throne+Vector3.new(0,31,0),C.purple,29,.9)
 gemPedestal(m,Vector3.new(-24,4,755),C.purple,"SEASON","The Season Court")
 gemPedestal(m,Vector3.new(24,4,755),C.cyan,"STATUS","Hall of Heroes")
 return m
end
local function nexus(parent)
 local m=Instance.new("Model");m.Name="WorldGateNexus";m.Parent=parent
 local center=Vector3.new(0,3.2,555)
 cyl(m,"RingGateFoundation",center+Vector3.new(0,.6,0),34,1.2,C.stone,M.Marble)
 for i=1,5 do
  local angle=i*2*math.pi/5
  local pos=center+Vector3.new(math.cos(angle)*24,0,math.sin(angle)*24)
  post(m,pos,19,C.stone,i%2==0 and C.purple or C.cyan)
  glow(m,pos+Vector3.new(0,23,0),i%2==0 and C.purple or C.cyan,19,.6)
 end
 local heart=center+Vector3.new(0,23,0)
 ball(m,"GiantSolidPortalHeart",heart,5,C.cyan,M.Glass,false)
 ring(m,heart,14,36,C.gold,.9)
 ring(m,heart,11.5,32,C.purple,.6)
 for i=1,16 do
  local a=i*math.pi/8
  wedge(m,"HoveringGothicRunicShard",heart+Vector3.new(math.cos(a)*19,math.sin(a)*19,0),
   Vector3.new(2,7,3),i%2==0 and C.cyan or C.purple,M.Glass,a)
 end
 -- Access around the nexus avoids an impassable central column.
 gemPedestal(m,center+Vector3.new(-26,0,-25),C.cyan,"REALMS","Realm Travel")
 gemPedestal(m,center+Vector3.new(26,0,-25),C.purple,"QUESTS","World Expeditions")
 return m
end
local function sky(parent)
 local model=Instance.new("Model");model.Name="CelestialSkyKingdom";model.Parent=parent
 local stair=Instance.new("Model");stair.Name="GrandSkyStaircase";stair.Parent=model
 -- 65 steps, max 1.5 studs riser, connecting earth floor to sky island.
 local startZ=819
 local endY=3.3
 for i=1,66 do
  local y=endY+i*1.45
  local z=startZ+i*2.85
  floor(stair,"TraversableSkyStep",Vector3.new(0,y-.72,z),
   Vector3.new(27,1.45,3.25),i%4==0 and C.ivory or C.stone,M.Marble)
  if i%3==0 then
   for _,s in ipairs({-1,1})do
    floor(stair,"GuardedSkyParapet",Vector3.new(s*15.5,y+3.1,z),
      Vector3.new(3.2,6,9),C.dark,M.Slate)
    ball(stair,"CrystalSkyLamp",Vector3.new(s*15.5,y+6.4,z),
      .72,i%2==0 and C.purple or C.cyan,M.Neon,false)
   end
  end
 end
 -- The platform's top is 99.5; last step top=99.0, safe walkover.
 local island=Instance.new("Model");island.Name="CentralFloatingCitadel";island.Parent=model
 floor(island,"MassiveHoverstoneStratum",Vector3.new(0,89.5,1080),
   Vector3.new(215,20,170),C.dark,M.Basalt)
 floor(island,"MarbleTraversableSkyFloor",Vector3.new(0,99.45,1080),
   Vector3.new(215,1,170),C.ivory,M.Marble)
 for i=1,12 do
  local a=i*2*math.pi/12
  local p=Vector3.new(math.cos(a)*96,78,1080+math.sin(a)*73)
  wedge(island,"Dangling3DHoverstoneFang",p,
    Vector3.new(12,28,12),C.stone,M.Basalt,a)
 end
 for _,x in ipairs({-91,91})do
  for _,z in ipairs({1015,1145})do tower(island,Vector3.new(x,100,z),65,C.cyan)end
 end
 for i=0,9 do
  local a=i*math.pi/5
  local p=Vector3.new(math.cos(a)*61,100,1080+math.sin(a)*52)
  post(island,p,20,C.stone,C.gold)
 end
 local core=Vector3.new(0,100,1095)
 monument(island,core,C.purple)
 for i=1,7 do
  local a=i*2.399
  local pos=core+Vector3.new(math.cos(a)*44,0,math.sin(a)*44)
  ball(island,"HoveringThreeDimensionalRune",pos+Vector3.new(0,15+(i%3)*3,0),
    1.8,i%2==0 and C.cyan or C.purple,M.Glass,false)
 end
 gemPedestal(island,Vector3.new(0,100,1035),C.gold,"WEAPONS","Ascendant Armory")
 gemPedestal(island,Vector3.new(0,100,1140),C.purple,"FACTION","Celestial Conclave")
 -- Two extra large floating sky isles with real solid pedestrian skybridges.
 for _,sign in ipairs({-1,1})do
  local xi=sign*223
  local side=Instance.new("Model");side.Name=sign<0 and "SkyGarden" or "SkyArena";side.Parent=model
  floor(side,"PhysicalFloatingIsle",Vector3.new(xi,90,1108),
    Vector3.new(126,20,126),C.dark,M.Basalt)
  floor(side,"SkyIsleWalkingSurface",Vector3.new(xi,100.4,1108),
    Vector3.new(126,1,126),C.stone,M.Cobblestone)
  for k=1,7 do
   local a=k*2*math.pi/7
   wedge(side,"UndersideStoneStalactite",
    Vector3.new(xi+math.cos(a)*41,75,1108+math.sin(a)*41),
    Vector3.new(12,24,10),C.stone,M.Basalt,a)
  end
  floor(model,"SafeSkyIsleBridge",Vector3.new(sign*143,99.9,1108),
    Vector3.new(142,2.2,22),C.ivory,M.Marble)
  for _,zoff in ipairs({-14,14})do
   for i=1,8 do
    floor(model,"BridgeSkyBalustrade",
     Vector3.new(sign*(95+i*14),103.0,1108+zoff),
     Vector3.new(15,5,1.8),C.gold,M.Metal)
   end
  end
  if sign<0 then
   for j=1,12 do
    local a=j*2*math.pi/12
    local p=Vector3.new(xi+math.cos(a)*39,100.5,1108+math.sin(a)*39)
    shrub(side,p,j%2==0 and C.green or C.blue)
   end
   monument(side,Vector3.new(xi,100.5,1108),C.green)
   gemPedestal(side,Vector3.new(xi,100.5,1077),C.green,"REALMS","Sky Gardens")
  else
   for j=1,12 do
    local a=j*2*math.pi/12
    local p=Vector3.new(xi+math.cos(a)*48,100.5,1108+math.sin(a)*48)
    post(side,p,14,C.stone,C.red)
   end
   cyl(side,"SkyArenaRaisedDuelingGround",Vector3.new(xi,101.2,1108),32,1.6,C.dark,M.Slate)
   ring(side,Vector3.new(xi,102.5,1108),29,30,C.gold,.8,"XZ")
   monument(side,Vector3.new(xi,102.4,1108),C.red)
   gemPedestal(side,Vector3.new(xi+35,101,1077),C.red,"WEAPONS","Sky Trial Arena")
  end
 end
 return model
end
local function outerGardens(parent)
 local model=Instance.new("Model");model.Name="RoyalGardensAndCanals";model.Parent=parent
 for _,side in ipairs({-1,1})do
  -- Safe walkways from avenue into guilds, with trees and luminous stone.
  for i=1,12 do
   local x=side*(84+i*8.4)
   local z=345+(i%5)*28
   local p=Vector3.new(x,3.3,z)
   floor(model,"FloatingRockGardenBed",p,Vector3.new(6,2.1,6),
      i%2==0 and C.stone or C.dark,M.Cobblestone)
   if i%3==0 then
    shrub(model,p,side<0 and C.green or C.blue)
   else
    ball(model,"GemBloom",p+Vector3.new(0,3.1,0),1.4,
      side<0 and C.lava or C.purple,M.Glass,false)
   end
  end
 end
 -- A true 3D aqueduct along each flank of the city.
 for _,s in ipairs({-1,1})do
  for i=1,12 do
   local z=285+(i-.5)*42
   floor(model,"RaisedAqueductStone",
     Vector3.new(s*78,7,z),Vector3.new(13,2.0,42.5),C.stone,M.Marble)
   floor(model,"FlowingBlueAqueduct",
     Vector3.new(s*78,8.18,z),Vector3.new(9,.30,41.8),
      C.cyan,M.Glass)
   for _,xoff in ipairs({-7,7})do
    floor(model,"AqueductStoneWall",Vector3.new(s*78+xoff,10,z),
      Vector3.new(1.8,4,42.5),C.ivory,M.Marble)
   end
  end
 end
 return model
end
function B.Build()
 local root=W:FindFirstChild("AscensionFull3DWorld")
 assert(root,"Previous 3D world missing")
 local old=root:FindFirstChild("GrandAscensionV2")
 if old then return "EXISTS parts="..tostring(old:GetAttribute("PartsBuilt"))end
 local folder=Instance.new("Folder");folder.Name="GrandAscensionV2";folder.Parent=root
 folder:SetAttribute("Identity","Grand Ascension: Sovereign Skies")
 folder:SetAttribute("RedesignType","FULLY_VOLUMETRIC_PLAYABLE_WORLDS")
 local m=Instance.new("Model");m.Name="SovereignSkyKingdom";m.Parent=folder
 buildRoad(m)
 guild(m,-194,"TitanForgeDistrict")
 guild(m,194,"AstralAcademyDistrict")
 nexus(m)
 palace(m)
 sky(m)
 outerGardens(m)
 folder:SetAttribute("PartsBuilt",Count)
 local prompts=0
 for _,obj in ipairs(folder:GetDescendants()) do if obj:IsA("ProximityPrompt") then prompts += 1 end end
 folder:SetAttribute("PhysicalTerminals",prompts)
 folder:SetAttribute("ApproximateFootprint","830x1000 studs, 100+ studs vertical")
 folder:SetAttribute("OriginalMapPreserved",true)
 return ("GRAND ASCENSION V2 BUILT: real3DParts=%d worldPrompts=%d buildings=7 domains=3 skyIsles=3"):format(Count,prompts)
end
return B