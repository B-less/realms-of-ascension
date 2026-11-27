-- Realms of Ascension: IMAGE-REFERENCED FIVE-ISLAND VILLAGE V1.
-- Stylized 3D floating fantasy castle, cyber city, ruins, forest, and volcano.
-- Decorative world geometry only; existing NPCs/spawns/portals repositioned by
-- a separate reversible migration after scene inspection.
local Builder={}
local WS=game:GetService("Workspace")
local Scene=WS:WaitForChild("AscensionRedesign"):WaitForChild("AscensionVillage")
local M=Enum.Material
local y=120
local C={
 grass=Color3.fromRGB(105,203,76), grass2=Color3.fromRGB(64,170,88),
 stone=Color3.fromRGB(103,121,139), rock=Color3.fromRGB(61,68,78),
 dark=Color3.fromRGB(35,42,51), road=Color3.fromRGB(202,205,190),
 ivory=Color3.fromRGB(223,224,213), gold=Color3.fromRGB(241,184,74),
 red=Color3.fromRGB(210,68,63), crimson=Color3.fromRGB(178,57,55),
 wood=Color3.fromRGB(120,77,45), timber=Color3.fromRGB(85,51,34),
 water=Color3.fromRGB(70,213,252), neon=Color3.fromRGB(36,216,255),
 blue=Color3.fromRGB(82,141,237), leaf=Color3.fromRGB(49,154,81),
 palm=Color3.fromRGB(39,174,96), lava=Color3.fromRGB(255,101,31),
 ember=Color3.fromRGB(253,179,61), ash=Color3.fromRGB(83,55,48)}
local count=0
local function part(parent,name,pos,size,color,material,collide,shape,cf)
 local p=Instance.new("Part");p.Name=name
 p.Size=size;p.CFrame=cf or CFrame.new(pos)
 p.Color=color or C.stone;p.Material=material or M.Slate
 p.Anchored=true;p.CanCollide=collide~=false
 p.CanTouch=false;p.CastShadow=(material~=M.Neon and material~=M.Glass)
 if shape then p.Shape=shape end
 p.Parent=parent;count+=1;return p
end
local function block(parent,name,pos,size,color,material,collide)
 return part(parent,name,pos,size,color,material,collide)
end
local function ball(parent,name,pos,r,color,material,collide)
 return part(parent,name,pos,Vector3.new(r*2,r*2,r*2),color,material,collide,Enum.PartType.Ball)
end
local function cyl(parent,name,pos,r,height,color,material,collide)
 return part(parent,name,pos,Vector3.new(height,2*r,2*r),color,material,collide,
 Enum.PartType.Cylinder,CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2))
end
local function wedge(parent,name,pos,size,color,material,angle)
 local p=Instance.new("WedgePart");p.Name=name;p.Size=size
 p.CFrame=CFrame.new(pos)*CFrame.Angles(0,angle or 0,0);p.Color=color
 p.Material=material or M.Slate;p.Anchored=true;p.CanCollide=false
 p.CanTouch=false;p.Parent=parent;count+=1;return p
end
local function light(parent,pos,color,radius,brightness)
 local a=ball(parent,"LanternCore",pos,.5,color,M.Neon,false)
 local l=Instance.new("PointLight");l.Color=color;l.Range=radius or 18
 l.Brightness=brightness or .6;l.Shadows=false;l.Parent=a
 return a
end
local function model(parent,name)
 local m=Instance.new("Model");m.Name=name;m.Parent=parent;return m
end
local function island(parent,name,x,z,rad,top,theme)
 local m=model(parent,name)
 m:SetAttribute("FloatingIsland",true)
 m:SetAttribute("Biome",theme)
 m:SetAttribute("SurfaceY",top)
 -- Real walkable top, multiple rounded sculpted rock tiers below.
 cyl(m,"MassiveSolidUnderside",Vector3.new(x,top-11,z),rad*.94,18,C.rock,M.Rock)
 for i=1,4 do
  cyl(m,"FacetedFloatingStratum",Vector3.new(x,top-12-i*5.4,z),
   rad*(.86-i*.15),5.6,i%2==0 and C.stone or C.dark,M.Slate)
 end
 cyl(m,"Lush3DIslandCap",Vector3.new(x,top-1.25,z),rad,2.5,
  theme=="Volcanic" and C.ash or C.grass,M.Grass)
 for i=1,12 do
  local a=i*math.pi/6
  local r=rad*.90
  local p=Vector3.new(x+math.cos(a)*r,top-14-(i%3)*3,z+math.sin(a)*r)
  wedge(m,"JaggedUndersideStalactite",p,
   Vector3.new(7+(i%3)*2,13+(i%4)*4,8),
   i%2==0 and C.rock or C.dark,M.Rock,a)
  if theme~="Volcanic" and i%3==0 then
   ball(m,"LivingFloatingLichen",Vector3.new(p.X,top-.6,p.Z),2.2,C.grass2,M.Grass,false)
  end
 end
 return m
end
local function cobbles(parent,a,b,width,seed)
 local diff=b-a
 local horizontal=Vector3.new(diff.X,0,diff.Z)
 local len=horizontal.Magnitude
 local f=horizontal.Unit
 local across=Vector3.new(-f.Z,0,f.X)
 local steps=math.max(2,math.floor(len/4))
 local rng=Random.new(seed or 1208)
 for i=0,steps do
  local at=a+(b-a)*(i/steps)
  for k=-1,1 do
   local offset=across*(k*width*.29+rng:NextNumber(-.6,.6))
   local size=Vector3.new(width*.29+rng:NextNumber(-.2,.4),.26,
      len/steps-rng:NextNumber(.15,.9))
   local cf=CFrame.lookAt(at+offset+Vector3.new(0,.05,0),
      at+offset+f)
   part(parent,"IndividualCobble",nil,size,i%4==0 and C.ivory or C.road,M.Cobblestone,
    false,nil,cf)
  end
 end
end
local function bridge(parent,name,a,b,width)
 local m=model(parent,name)
 local delta=Vector3.new(b.X-a.X,0,b.Z-a.Z)
 local f=delta.Unit
 local across=Vector3.new(-f.Z,0,f.X)
 local n=math.ceil(delta.Magnitude/4)
 local full=delta.Magnitude
 for i=0,n do
  local t=i/n
  local pos=a+(b-a)*t+Vector3.new(0,math.sin(t*math.pi)*1.5,0)
  part(m,"PhysicalWoodBridgePlank",nil,Vector3.new(width,1.25,full/n+.16),
   C.wood,M.WoodPlanks,true,nil,
   CFrame.lookAt(pos,pos+f))
  if i%3==0 then
   for _,s in ipairs({-1,1})do
    local post=pos+across*s*(width*.5)+Vector3.new(0,2.4,0)
    block(m,"BridgeRopePost",post,Vector3.new(.52,5,.52),C.timber,M.Wood)
    ball(m,"RopeKnot",post+Vector3.new(0,1.2,0),.30,C.gold,M.Wood,false)
   end
  end
 end
 for _,s in ipairs({-1,1})do
  local midpoint=(a+b)*.5+across*s*(width*.5)+Vector3.new(0,3.8,0)
  part(m,"Continuous3DRopeHandrail",nil,Vector3.new(.3,.34,full),
   C.timber,M.Wood,false,nil,CFrame.lookAt(midpoint,midpoint+f))
 end
 return m
end
local function palm(parent,pos,h)
 local trunk=cyl(parent,"PalmTreeTrunk",pos+Vector3.new(0,h*.52,0),.85,h,C.wood,M.Wood)
 for i=1,7 do
  local a=i*math.pi*2/7
  local tip=pos+Vector3.new(math.cos(a)*5,h+math.sin(a*2),math.sin(a)*5)
  local start=pos+Vector3.new(0,h,0)
  local mid=(start+tip)*.5
  part(parent,"CurvedPalmLeaf",nil,Vector3.new(1.5,.25,(tip-start).Magnitude),
   C.palm,M.Grass,false,nil,CFrame.lookAt(mid,tip)*CFrame.Angles(0,a*.08,0))
  ball(parent,"PalmLeafTuft",tip,1.15,C.leaf,M.Grass,false)
 end
 for j=1,3 do
  ball(parent,"Coconut",pos+Vector3.new(math.cos(j*2.1)*.9,h-.25,math.sin(j*2.1)*.9),
    .5,C.wood,M.Wood,false)
 end
end
local function tree(parent,pos,h)
 cyl(parent,"ChunkyTreeTrunk",pos+Vector3.new(0,h*.48,0),1.2,h,C.timber,M.Wood)
 for _,offset in ipairs({Vector3.new(0,1.5,0),Vector3.new(3,-1,0),Vector3.new(-2,-.6,2)})do
  ball(parent,"RoundedCanopy",pos+Vector3.new(0,h,0)+offset,4.4,C.grass2,M.Grass,false)
 end
end
local function flower(parent,pos,shade)
 local stem=cyl(parent,"TinyStem",pos+Vector3.new(0,.50,0),.12,1,C.leaf,M.Grass,false)
 for i=1,5 do
  local a=i*math.pi*2/5
  ball(parent,"Petal",pos+Vector3.new(math.cos(a)*.55,1.15,math.sin(a)*.55),.35,shade,M.SmoothPlastic,false)
 end
 ball(parent,"FlowerMiddle",pos+Vector3.new(0,1.2,0),.34,C.gold,M.SmoothPlastic,false)
end
local function lantern(parent,pos,shade)
 cyl(parent,"LanternIronPost",pos+Vector3.new(0,3,0),.25,6,C.timber,M.Metal)
 block(parent,"LanternHousing",pos+Vector3.new(0,6.2,0),Vector3.new(1.6,1.8,1.5),shade,M.Glass,false)
 light(parent,pos+Vector3.new(0,6.2,0),shade,12,.4)
end
local function waterfall(parent,name,start,w,length,color)
 local m=model(parent,name)
 local front=block(m,"VolumetricFallingWater",start+Vector3.new(0,-length*.48,0),
  Vector3.new(w,length,2.8),color,M.Glass,false)
 front.Transparency=.34;front.Reflectance=.04
 for i=1,10 do
  local t=i/10
  local p=start+Vector3.new(math.sin(i*1.43)*w*.34,-t*length,math.sin(i*2.2)*1.3)
  local froth=ball(m,"SuspendedWaterDroplet",p,.35+(i%3)*.22,C.ivory,M.Glass,false)
  froth.Transparency=.24
 end
 local pool=ball(m,"AirborneWaterSpray",start+Vector3.new(0,-length,0),w*.34,C.water,M.Glass,false)
 pool.Transparency=.45
 return m
end
local function battlement(parent,pos)
 block(parent,"StoneCrenellation",pos,Vector3.new(4,5,4.5),C.ivory,M.Marble)
end
local function tower(parent,pos,h,roofColor)
 cyl(parent,"CastleRoundTower",pos+Vector3.new(0,h*.5,0),6.1,h,C.stone,M.Cobblestone)
 for i=1,5 do
  local a=i*math.pi*2/5
  local p=pos+Vector3.new(math.cos(a)*5.9,h*.52,math.sin(a)*5.9)
  cyl(parent,"Tower3DStoneButtress",p,.8,h*.7,C.ivory,M.Marble)
 end
 cyl(parent,"TowerCrown",pos+Vector3.new(0,h+.6,0),7,1.4,C.ivory,M.Marble)
 for j=0,7 do
  local a=j*math.pi/4
  battlement(parent,pos+Vector3.new(math.cos(a)*6.5,h+3,math.sin(a)*6.5))
 end
 -- Conical red roof sculpted from successively tapered solid tiers.
 for j=1,6 do
  local rad=7.1-j*.97
  cyl(parent,"RedConicalRoofLayer",pos+Vector3.new(0,h+2.3+j*1.65,0),
    rad,1.8,roofColor,M.Brick,false)
 end
 ball(parent,"GoldenRoofFinial",pos+Vector3.new(0,h+13,0),.8,C.gold,M.Metal,false)
end
local function castle(parent)
 local m=model(parent,"RegalStoneCastle")
 local x,z=0,-190
 local g=y+4
 -- Enlarged royal island becomes a castle courtyard naturally linked to central village.
 block(m,"HighCastleCourtyard",Vector3.new(x,g-.4,z),
    Vector3.new(111,1.2,88),C.road,M.Cobblestone)
 local backZ=z-39
 for _,xx in ipairs({-52,52})do
  block(m,"FortressOuterWall",Vector3.new(xx,g+10,z),
   Vector3.new(6,19,77),C.stone,M.Cobblestone)
 end
 block(m,"RearFortressWall",Vector3.new(0,g+10,backZ),
   Vector3.new(108,19,5),C.stone,M.Cobblestone)
 -- front open gate flanked by guards
 for _,xx in ipairs({-43,43})do
  block(m,"FrontFortressWall",Vector3.new(xx,g+9,z+40),
    Vector3.new(25,17,5),C.stone,M.Cobblestone)
 end
 block(m,"CastleGothicGateLintel",Vector3.new(0,g+18,z+40),
  Vector3.new(48,6,6),C.ivory,M.Marble)
 for _,xx in ipairs({-50,50})do
  for _,zz in ipairs({z-38,z+40})do tower(m,Vector3.new(xx,g,zz),29,C.red) end
 end
 -- central keep, raised from courtyard, with a tall and distinctive royal roof
 block(m,"GrandKeepBase",Vector3.new(0,g+14,z-13),
   Vector3.new(48,27,32),C.stone,M.Cobblestone)
 for _,xx in ipairs({-22,22})do
  for _,zz in ipairs({z-29,z+3})do tower(m,Vector3.new(xx,g+25,zz),19,C.crimson)end
 end
 for j=1,7 do
  local rad=28-j*3.2
  cyl(m,"RedRoyalRoof",Vector3.new(0,g+28+j*2.5,z-13),
    rad,2.9,C.red,M.Brick,false)
 end
 ball(m,"CrownSpires",Vector3.new(0,g+49,z-13),2,C.gold,M.Metal,false)
 for _,xx in ipairs({-36,-12,12,36})do
  -- glowing arched castle windows
  block(m,"HighWindowFrame",Vector3.new(xx,g+19,z+1),
    Vector3.new(4,6,.9),C.gold,M.Metal,false)
  block(m,"AzureStainedGlass",Vector3.new(xx,g+19,z+.44),
    Vector3.new(2.8,4.7,.2),C.blue,M.Glass,false)
 end
 -- three-dimensional royal banners, one per tower approach
 for _,xx in ipairs({-35,35})do
  block(m,"CastleBannerPole",Vector3.new(xx,g+13,z+42),Vector3.new(.28,12,.28),C.timber,M.Wood)
  block(m,"RoyalRedBanner",Vector3.new(xx+2,g+11,z+42),Vector3.new(3.7,7,.4),C.red,M.Fabric,false)
  block(m,"RoyalCrest",Vector3.new(xx+2,g+12,z+42.25),Vector3.new(1,2,.25),C.gold,M.Metal,false)
 end
 cobbles(m,Vector3.new(0,g+.35,z+38),Vector3.new(0,g+.35,z+6),12,211)
 for _,xx in ipairs({-24,24})do lantern(m,Vector3.new(xx,g,z+18),C.gold) end
 return m
end
local function stall(parent,pos,shade,accent)
 local m=model(parent,"MarketVendorStall")
 block(m,"TimberMerchantCounter",pos+Vector3.new(0,1.9,0),Vector3.new(12,3.3,5),C.wood,M.Wood)
 block(m,"ShopShelf",pos+Vector3.new(0,3.5,0),Vector3.new(12.6,.55,6),C.timber,M.Wood)
 for _,x in ipairs({-5.4,5.4})do
  for _,z in ipairs({-3.7,3.7})do
   block(m,"WoodCanopyFrame",pos+Vector3.new(x,5.3,z),Vector3.new(.45,9,.45),C.timber,M.Wood)
  end
 end
 for j=-5,5 do
  block(m,"StripedCanvasCanopy",pos+Vector3.new(j*1.15,9.7,0),
    Vector3.new(1.16,.55,9),j%2==0 and shade or accent,M.Fabric,false)
 end
 for j=-2,2 do
  ball(m,"MerchantsGoods",pos+Vector3.new(j*2.05,3.92,-.8),.48,
    j%2==0 and C.gold or C.grass2,M.SmoothPlastic,false)
 end
 return m
end
local function market(parent)
 local m=model(parent,"BrightOpenAirMarket")
 for i=1,6 do
  local x=-72+(i-1)*28.8
  local z=70+(i%2)*21
  stall(m,Vector3.new(x,y+2.2,z),
    i%3==0 and C.red or (i%2==0 and C.gold or C.blue),C.ivory)
 end
 for _,x in ipairs({-78,-45,0,45,78})do
  lantern(m,Vector3.new(x,y+1.5,109),C.gold)
 end
 cobbles(m,Vector3.new(0,y+2.2,36),Vector3.new(0,y+2.2,110),23,434)
 for _,x in ipairs({-78,78})do
  cobbles(m,Vector3.new(x,y+2.2,0),Vector3.new(x,y+2.2,96),7,234)
 end
 return m
end
local function skyscraper(parent,pos,height,width)
 local m=model(parent,"GlassSkyscraper")
 block(m,"StructuralCore",pos+Vector3.new(0,height/2,0),
  Vector3.new(width,height,width),C.stone,M.Metal)
 for _,sgn in ipairs({-1,1})do
  for _,axis in ipairs({"X","Z"})do
   local side=axis=="X" and Vector3.new(sgn*(width/2+.12),height*.5,0)
    or Vector3.new(0,height*.5,sgn*(width/2+.12))
   local size=axis=="X" and Vector3.new(.65,height*.94,width-.9)
    or Vector3.new(width-.9,height*.94,.65)
   block(m,"CyanReflectiveFacade",pos+side,size,C.blue,M.Glass,false)
  end
 end
 for j=1,math.floor(height/8)do
  local h=j*8
  for _,xx in ipairs({-1,1})do
   block(m,"CyanBuildingLightStrip",pos+Vector3.new(xx*(width/2+.5),h,0),
    Vector3.new(.4,.45,width+1),C.neon,M.Neon,false)
  end
 end
 block(m,"RoofTrim",pos+Vector3.new(0,height+.7,0),
  Vector3.new(width+3,1.5,width+3),C.ivory,M.Metal)
 light(m,pos+Vector3.new(0,height+3,0),C.neon,18,.6)
 return m
end
local function futuristic(parent)
 local m=model(parent,"NeonCyberCityIsland")
 local x,z=-190,0
 local base=y+4
 block(m,"NeonTechPlaza",Vector3.new(x,base-.32,z),Vector3.new(84,.8,80),
  C.stone,M.Concrete)
 local towers={
  {-23,-18,39,10},{-8,22,65,13},{17,-25,53,11},{27,11,32,12},{-29,21,26,10}}
 for _,t in ipairs(towers)do skyscraper(m,Vector3.new(x+t[1],base,z+t[2]),t[3],t[4])end
 for i=1,10 do
  local xx=x-32+i*6.1
  block(m,"CyberBlueSidewalk",Vector3.new(xx,base+.2,0),
    Vector3.new(5.5,.35,18),i%2==0 and C.ivory or C.stone,M.Concrete)
 end
 for _,zz in ipairs({-32,32})do
  block(m,"FloatingDigitalGuardrail",Vector3.new(x,base+2.3,zz),
    Vector3.new(75,4,.45),C.neon,M.Glass,false)
 end
 light(m,Vector3.new(x,base+11,z),C.neon,27,.8)
 return m
end
local function ruins(parent)
 local m=model(parent,"TropicalRuinIsland")
 local x,z=190,0
 local base=y+4
 cobbles(m,Vector3.new(x,base+.18,z-37),Vector3.new(x,base+.18,z+37),10,843)
 for i=1,5 do
  local a=i*math.pi*2/5
  local xx=x+math.cos(a)*24
  local zz=z+math.sin(a)*24
  cyl(m,"AncientRuinColumn",Vector3.new(xx,base+8,zz),2.4,16,C.ivory,M.Cobblestone)
  cyl(m,"BrokenColumnCap",Vector3.new(xx,base+16,zz),3.4,1.8,C.stone,M.Marble)
  wedge(m,"CollapsedRuinFragment",Vector3.new(xx+4,base+.8,zz+3),
    Vector3.new(5,4,4),C.ivory,M.Slate,a)
 end
 block(m,"AncientStoneArchLeft",Vector3.new(x-9,base+11,z-19),
    Vector3.new(5,22,5),C.ivory,M.Marble)
 block(m,"AncientStoneArchRight",Vector3.new(x+9,base+11,z-19),
    Vector3.new(5,22,5),C.ivory,M.Marble)
 block(m,"AncientStoneLintel",Vector3.new(x,base+24,z-19),
    Vector3.new(26,4,5),C.ivory,M.Marble)
 for _,pos in ipairs({Vector3.new(x-25,base,z+8),Vector3.new(x+30,base,z+10),
  Vector3.new(x-22,base,z-28),Vector3.new(x+21,base,z+29)})do
  palm(m,pos,14+(math.floor(pos.X)%4))
 end
 for i=1,9 do
  local a=i*2.399
  flower(m,Vector3.new(x+math.cos(a)*29,base,z+math.sin(a)*28),i%2==0 and C.red or C.blue)
 end
 waterfall(m,"TropicalFalls",Vector3.new(x+7,base-1,z+42),8,75,C.water)
 return m
end
local function forest(parent)
 local m=model(parent,"LushJungleExplorerIsland")
 local x,z=-220,-215
 local top=y+3.5
 local positions={
  {-38,-22},{-17,-37},{16,-39},{39,-18},{-40,14},{-20,37},{13,39},{34,18}}
 for i,p in ipairs(positions)do
  local spot=Vector3.new(x+p[1],top,z+p[2])
  if i%2==0 then palm(m,spot,13+(i%3)*3)
  else tree(m,spot,10+(i%4)*2) end
 end
 cobbles(m,Vector3.new(x+44,top,z+33),Vector3.new(x-30,top,z-20),9,920)
 for i=1,12 do
  local a=i*2.399
  local pos=Vector3.new(x+math.cos(a)*28,top,z+math.sin(a)*26)
  flower(m,pos,i%2==0 and C.gold or C.purple)
 end
 for i=1,7 do
  local a=i*math.pi*2/7
  ball(m,"Boulder",Vector3.new(x+math.cos(a)*42,top-1,z+math.sin(a)*38),
    2.5+(i%3),C.stone,M.Rock)
 end
 waterfall(m,"JungleSkyfall",Vector3.new(x-20,top-1,z-58),12,96,C.water)
 return m
end
local function volcano(parent)
 local m=model(parent,"BurningVolcanoIsland")
 local x,z=220,-215
 local top=y+3.5
 local base=Vector3.new(x,top,z)
 for i=1,7 do
  local r=45-i*5.2
  cyl(m,"3DObsidianConeLayer",base+Vector3.new(0,2+(i-1)*5,0),
    r,5.3,i%2==0 and C.ash or C.dark,M.Basalt)
 end
 cyl(m,"MoltenLavaCrater",base+Vector3.new(0,39,0),10,2,C.lava,M.Neon,false)
 for i=1,16 do
  local a=i*2.399
  local rad=22+(i%4)*9
  local pos=base+Vector3.new(math.cos(a)*rad,.6,math.sin(a)*rad)
  wedge(m,"SolidCharredObsidianSpire",pos,
   Vector3.new(3+(i%4),8+(i%5)*3,4),C.ash,M.Basalt,a)
  if i%3==0 then
   ball(m,"GlowingEmber",pos+Vector3.new(0,5,0),.7,C.lava,M.Neon,false)
  end
 end
 for i=1,5 do
  local a=i*1.26
  local xx=x+math.cos(a)*35
  local zz=z+math.sin(a)*35
  block(m,"MoltenLavaCracks",Vector3.new(xx,top+.21,zz),
   Vector3.new(4,.36,26),C.lava,M.Neon,false)
 end
 waterfall(m,"ThickFallingLava",Vector3.new(x+28,top+2,z-44),13,100,C.lava)
 local walkStart=Vector3.new(x-44,top,z+36)
 local walkEnd=Vector3.new(x+18,top,z+39)
 cobbles(m,walkStart,walkEnd,11,337)
 for _,p in ipairs({Vector3.new(x-37,top,z+28),Vector3.new(x-15,top,z+36)})do
  stall(m,p,C.red,C.ivory)
 end
 return m
end
local function detail(parent)
 local m=model(parent,"FloatingIslandLife")
 for i=1,14 do
  local a=i*2.399
  local rad=75+(i%3)*10
  local pos=Vector3.new(math.cos(a)*rad,y+1.2,math.sin(a)*rad)
  if i%3==0 then
   tree(m,pos,11+(i%4)*2)
  elseif i%3==1 then
   ball(m,"RoundedLandscapeRock",pos,2.4+(i%3),C.stone,M.Rock,false)
  else
   flower(m,pos,i%2==0 and C.red or C.gold)
  end
 end
 waterfall(m,"CentralGrandWaterfall",Vector3.new(0,y+1,112),18,103,C.water)
 for i=0,6 do
  local zz=-113-i*9
  cobbles(m,Vector3.new(0,y+3,zz),Vector3.new(0,y+3,zz-8),10,770+i)
 end
 return m
end
function Builder.Build()
 local old=Scene:FindFirstChild("ReferenceArchipelagoV1")
 if old then return "EXISTS "..tostring(old:GetAttribute("BuiltPartCount")).." 3D Parts"end
 local root=Instance.new("Folder");root.Name="ReferenceArchipelagoV1";root.Parent=Scene
 root:SetAttribute("ImageBasedDesign","five floating themed biomes, castle and market")
 root:SetAttribute("MigrationRequired",true)
 -- Existing original central and left/right foundations will be lifted separately.
 island(root,"CastleRoyalTerrace",0,-185,80,y+3.5,"Castle")
 island(root,"JungleForestIsland",-220,-215,67,y+3.5,"Jungle")
 island(root,"VolcanicIsland",220,-215,67,y+3.5,"Volcanic")
 local central=model(root,"CentralVillageVisualBase")
 -- sculptural cliffside on existing central island
 for i=1,16 do
  local a=i*math.pi/8
  local r=117
  local p=Vector3.new(math.cos(a)*r,y-15,math.sin(a)*106)
  wedge(central,"CentralFloatingStoneFang",p,
   Vector3.new(10,19+(i%3)*5,12),i%2==0 and C.dark or C.stone,M.Rock,a)
 end
 castle(root)
 market(root)
 futuristic(root)
 ruins(root)
 forest(root)
 volcano(root)
 detail(root)
 bridge(root,"CentralToRoyalCastle",
  Vector3.new(0,y+2.6,-105),Vector3.new(0,y+3.0,-133),15)
 bridge(root,"CentralToJungleExplorer",
  Vector3.new(-88,y+1.8,-78),Vector3.new(-179,y+3.0,-172),13)
 bridge(root,"CentralToVolcanicMount",
  Vector3.new(88,y+1.8,-78),Vector3.new(179,y+3.0,-172),13)
 -- Decorative planked footways over original connected side bridges
 bridge(root,"CentralToCyberCity",
  Vector3.new(-118,y+2.7,0),Vector3.new(-155,y+3.6,0),11)
 bridge(root,"CentralToJungleRuins",
  Vector3.new(118,y+2.7,0),Vector3.new(155,y+3.6,0),11)
 -- Long stair connecting floating village and original ground-based Grand Ascension.
 -- A drop of ~119 studs; risers ~1.48 studs and 2.7 studs treads.
 for i=1,80 do
  local at=Vector3.new(0,y+3-i*1.47,96+i*2.6)
  block(root,"DescentWalkableStair",at,Vector3.new(24,1.50,2.85),
   i%4==0 and C.ivory or C.stone,M.Marble)
  if i%4==0 then
   for _,xx in ipairs({-14,14})do
    block(root,"DescentParapet",at+Vector3.new(xx,2.8,0),
     Vector3.new(2,5.4,9.9),C.ivory,M.Marble)
   end
  end
 end
 local countModels=0
 for _,a in ipairs(root:GetChildren()) do if a:IsA("Model") then countModels += 1 end end
 root:SetAttribute("BuiltPartCount",count)
 root:SetAttribute("ModelGroups",countModels)
 root:SetAttribute("IslandCount",5)
 root:SetAttribute("MigrationOffset",Vector3.new(0,y,0))
 return ("BUILT archipelago %d real3D Parts, %d grouped structures, 5 biomes, royal castle, stalls, 5 bridges, 80 walkable exit steps"):format(count,countModels)
end
return Builder