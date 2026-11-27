-- SwordVisuals: geometry only. Original combat stats and equipment rules stay in GameConfig.
-- All offsets are relative to the existing Handle. Blade extends along -Z.
local C=Color3.fromRGB
local M=Enum.Material
local Styles={
 ["Wooden Sword"]={main=C(161,110,65),trim=C(75,49,35),accent=C(221,171,100),mat=M.Wood,guard="leaf",profile={{0,.60,0},{.16,.72,0},{.83,.49,0},{1,0,0}}},
 ["Iron Sword"]={main=C(178,193,207),trim=C(54,64,83),accent=C(224,231,237),mat=M.Metal,guard="royal",profile={{0,.62,0},{.18,.76,0},{.83,.51,0},{1,0,0}}},
 ["Knight's Blade"]={main=C(238,230,193),trim=C(68,48,32),accent=C(223,180,74),mat=M.Metal,guard="royal",profile={{0,.61,0},{.18,.70,0},{.83,.50,0},{1,0,0}}},
 ["Bone Blade"]={main=C(19,55,113),trim=C(22,32,57),accent=C(83,157,233),glow=C(40,163,255),mat=M.Metal,guard="fang",profile={{0,.62,0},{.18,.75,0},{.80,.55,0},{1,0,0}}},
 ["Frostbrand"]={main=C(47,155,219),trim=C(21,46,85),accent=C(188,244,255),glow=C(56,209,255),mat=M.Glass,guard="crystal",profile={{0,.61,0},{.18,.70,0},{.83,.53,0},{1,0,0}}},
 ["Sun Scimitar"]={main=C(255,224,147),trim=C(73,42,27),accent=C(255,246,199),glow=C(255,192,47),mat=M.Metal,guard="sun",profile={{0,.58,0},{.20,.68,.03},{.81,.53,.15},{1,0,.25}}},
 ["Magma Edge"]={main=C(190,40,22),trim=C(47,22,32),accent=C(255,148,40),glow=C(255,94,16),mat=M.Metal,guard="fang",profile={{0,.58,0},{.15,.72,0},{.82,.55,0},{1,0,0}}},
 ["Warden Blade"]={main=C(131,162,161),trim=C(65,47,34),accent=C(173,215,69),glow=C(123,228,65),mat=M.Metal,guard="leaf",profile={{0,.58,0},{.19,.67,0},{.86,.47,0},{1,0,0}}},
 ["Founder's Blade"]={main=C(218,229,255),trim=C(34,39,69),accent=C(245,208,105),glow=C(112,199,255),mat=M.Metal,guard="royal",profile={{0,.64,0},{.17,.77,0},{.84,.52,0},{1,0,0}}},
}
local function part(model,name,size,offset,color,material,class,shape)
 local p=Instance.new(class or "Part")
 p.Name=name;p.Size=size;p.CFrame=offset;p.Color=color;p.Material=material
 p.Massless=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.CastShadow=false
 if shape and p:IsA("Part") then p.Shape=shape end
 p:SetAttribute("Offset",offset);p.Parent=model
 return p
end
-- Convert a planar triangle to at most two solid wedges. The wedge prism is thin along the face normal.
local function triangle(model,name,a,b,c,depth,color,mat)
 local ab,ac,bc=b-a,c-a,c-b
 local ab2,ac2,bc2=ab:Dot(ab),ac:Dot(ac),bc:Dot(bc)
 if ab2>ac2 and ab2>bc2 then c,a=a,c elseif ac2>bc2 then a,b=b,a end
 ab,ac,bc=b-a,c-a,c-b
 local normal=ac:Cross(ab)
 if normal.Magnitude<.00001 or bc.Magnitude<.00001 then return nil end
 local right=normal.Unit
 local back=bc.Unit
 local up=bc:Cross(right).Unit
 local height=math.abs(ab:Dot(up))
 local z1,z2=math.abs(ab:Dot(back)),math.abs(ac:Dot(back))
 local first
 if height>.005 and z1>.005 then
  first=part(model,name,Vector3.new(depth,height,z1),CFrame.fromMatrix((a+b)/2,right,up,back),color,mat,"WedgePart")
 end
 if height>.005 and z2>.005 then
  local p=part(model,first and name.."Facet" or name,Vector3.new(depth,height,z2),CFrame.fromMatrix((a+c)/2,-right,up,-back),color,mat,"WedgePart")
  first=first or p
 end
 return first
end
local function strip(model,name,a,b,width,depth,color,mat)
 local length=(b-a).Magnitude
 if length<.015 then return nil end
 return part(model,name,Vector3.new(width,depth,length),CFrame.lookAt((a+b)/2,b),color,mat)
end
local function addTrail(handle,start,finish,color)
 local a=Instance.new("Attachment");a.Name="TrailA";a.Position=start;a.Parent=handle
 local b=Instance.new("Attachment");b.Name="TrailB";b.Position=finish;b.Parent=handle
 local t=Instance.new("Trail");t.Name="SwingTrail";t.Attachment0=a;t.Attachment1=b;t.Lifetime=.28;t.MinLength=.05
 t.Color=ColorSequence.new(color);t.Transparency=NumberSequence.new(.15,1);t.LightEmission=.7;t.FaceCamera=true;t.Enabled=false;t.Parent=handle
end
local function effects(p,glow,damage)
 local l=Instance.new("PointLight");l.Color=glow;l.Range=math.clamp(4+damage/35,4,8);l.Brightness=.65;l.Parent=p
 local e=Instance.new("ParticleEmitter");e.Name="WeaponSparks";e.Color=ColorSequence.new(glow);e.LightEmission=1;e.Size=NumberSequence.new(.13,0)
 e.Lifetime=NumberRange.new(.35,.65);e.Rate=math.clamp(2+damage/70,2,5);e.Speed=NumberRange.new(.2,.7);e.SpreadAngle=Vector2.new(180,180);e.Acceleration=Vector3.new(0,1,0);e.Transparency=NumberSequence.new(.2,1);e.Parent=p
end
-- Elemental reference ornaments: no uploaded assets required.
local families={
 fang={horn=1.06,sweep=.65,tail=.55,twists=2.2},
 royal={horn=.85,sweep=.50,tail=.35,twists=1.7},
 crystal={horn=1.0,sweep=.45,tail=.60,twists=2.4},
 sun={horn=.90,sweep=.65,tail=.40,twists=2.0},
 leaf={horn=.93,sweep=.60,tail=.48,twists=1.5},
}
local function ornament(model,spec,sc,span,main,trim,accent,glow,skinned)
 local f=families[spec.guard]
 if not f then return end
 local armor=(skinned and trim or C(29,35,48)):Lerp(C(19,23,32),.35)
 local bevel=skinned and main or armor:Lerp(accent,.34)
 local jewel=glow or accent
 local jewelMat=glow and M.Neon or M.Glass
 local function v(x,z,y) return Vector3.new(x*sc,y or 0,z*sc-.70) end
 for _,side in ipairs({-1,1}) do
  local a,b,tip,heel=v(side*.23,-.10),v(side*.73,.12),v(side*f.horn,-f.sweep),v(side*.40,-.40)
  triangle(model,"CrownWing",a,b,tip,.22,armor,M.Metal)
  triangle(model,"CrownWing",a,tip,heel,.22,armor,M.Metal)
  triangle(model,"CrownBevel",v(side*.30,-.14,.12),v(side*.65,.04,.12),v(side*f.horn*.92,-f.sweep*.88,.12),.035,bevel,M.Metal)
  local lower,hook=v(side*1.06,.30),v(side*.77,f.tail+.12)
  triangle(model,"GuardHook",v(side*.20,.14),lower,hook,.18,armor,M.Metal)
  triangle(model,"GuardHook",v(side*.20,.14),hook,v(side*.34,.36),.18,armor,M.Metal)
  -- Swept horn silhouette, layered metal and bright bevel along both faces.
  local points={{.32,-.06},{.65,-.19},{.98,-.38},{1.18,-.68},{1.12,-.93}}
  for i=1,#points-1 do
   local a0,b0=points[i],points[i+1]
   local t=(i-1)/(#points-1)
   local a1,b1=v(side*a0[1],a0[2]),v(side*b0[1],b0[2])
   strip(model,"SweptHorn",a1,b1,(.25-.18*t)*sc,.20,armor,M.Metal)
   for _,face in ipairs({-1,1}) do
    strip(model,"HornEngraving",v(side*a0[1],a0[2],face*.112),v(side*b0[1],b0[2],face*.112),.045*sc,.025,bevel,M.Metal)
   end
  end
 end
 part(model,"CoreHousing",Vector3.new(.68*sc,.34,.68*sc),CFrame.new(0,0,-.70)*CFrame.Angles(0,math.pi/4,0),armor,M.Metal)
 for _,face in ipairs({-1,1}) do
  part(model,"CoreBezel",Vector3.new(.56*sc,.12,.56*sc),CFrame.new(0,face*.19,-.70),bevel,M.Metal,nil,Enum.PartType.Ball)
  part(model,"CoreGem",Vector3.new(.43*sc,.16,.43*sc),CFrame.new(0,face*.27,-.70),jewel,jewelMat,nil,Enum.PartType.Ball)
 end
 part(model,"PommelCrown",Vector3.new(.39,.30,.39),CFrame.new(0,0,.82)*CFrame.Angles(0,math.pi/4,0),armor,M.Metal)
 part(model,"PommelGem",Vector3.new(.23,.33,.23),CFrame.new(0,0,.82),jewel,jewelMat,nil,Enum.PartType.Ball)
 if not glow then return end
 local steps=32
 local function ribbon(t)
  local angle=t*math.pi*2*f.twists
  local r=.69*sc*(.56+.44*math.sin(t*math.pi))
  return Vector3.new(math.cos(angle)*r,math.sin(angle)*r,-.96-t*span*.78)
 end
 for i=0,steps-1 do
  local t=i/steps
  strip(model,"ElementRibbon",ribbon(t),ribbon((i+1)/steps),(.12+.15*math.sin(math.pi*t))*sc,.10,glow,M.Neon)
 end
 if spec.guard=="leaf" then
  for i=1,4 do
   local t=i/5
   local side=i%2==0 and 1 or -1
   local z=-.95-t*span*.73
   triangle(model,"VineLeaf",Vector3.new(side*.10*sc,.09,z),Vector3.new(side*.55*sc,.09,z-.24*sc),Vector3.new(side*.32*sc,.09,z+.28*sc),.07,main:Lerp(glow,.25),M.Metal)
  end
 end
end

local function build(model,w,spec,pal,skinned)
 local sc=math.clamp(.8+w.Damage/120,.8,1.6)
 local len=3.2*sc
 -- Preserve the original blade body and tip's furthest axial extent.
 local span=len+.12+.25*sc
 local main=skinned and pal.main or spec.main
 local mat=skinned and pal.mat or spec.mat
 local trim=skinned and pal.trim or spec.trim
 local accent=skinned and (pal.glow or pal.main:Lerp(Color3.new(1,1,1),.35)) or spec.accent
 local glow
 if skinned then glow=pal.glow or spec.glow else glow=spec.glow end
 local guardColor=skinned and main or (spec.guard=="plain" and accent or spec.accent)
 local guardMat=skinned and mat or (spec.mat==M.Wood and M.Wood or M.Metal)
 local handle=part(model,"Handle",Vector3.new(.34,.34,1.2),CFrame.new(),trim,M.Wood)
 -- Grip wrap bands stay outside the unchanged collisionless handle.
 for i=-2,2 do
  part(model,"GripWrap",Vector3.new(.365,.365,.075),CFrame.new(0,0,i*.19),trim:Lerp(accent,.22),M.SmoothPlastic)
 end
 part(model,"Pommel",Vector3.new(.46,.40,.36),CFrame.new(0,0,.76),guardColor,guardMat,nil,spec.guard=="plain" and Enum.PartType.Ball or nil)
 part(model,"PommelCap",Vector3.new(.28,.32,.12),CFrame.new(0,0,.94),accent,guardMat)
 part(model,"Guard",Vector3.new(.86*sc,.25,.34),CFrame.new(0,0,-.7),guardColor,guardMat)
 local angle=spec.guard=="plain" and 0 or spec.guard=="royal" and -.43 or spec.guard=="sun" and .55 or spec.guard=="leaf" and -.60 or .48
 for _,side in ipairs({-1,1}) do
  local width=(spec.guard=="plain" and .39 or .54)*sc
  part(model,"GuardWing",Vector3.new(width,.22,.27),CFrame.new(side*.54*sc,0,-.70)*CFrame.Angles(0,side*angle,0),guardColor,guardMat)
  if spec.guard~="plain" then
   part(model,"GuardFinial",Vector3.new(.17*sc,.28,.26),CFrame.new(side*.77*sc,0,-.70-side*side*math.sin(angle)*.18*sc),accent,guardMat)
  end
 end
 if spec.guard~="plain" then
  part(model,"GuardGem",Vector3.new(.30*sc,.33,.29),CFrame.new(0,0,-.76)*CFrame.Angles(0,math.pi/4,0),glow or accent,glow and M.Neon or guardMat)
 end
 local profile=spec.profile
 local bladeDepth=.19
 local firstBlade
 for i=1,#profile-1 do
  local x,y=profile[i],profile[i+1]
  local z0,z1=-.85-x[1]*span,-.85-y[1]*span
  local a=Vector3.new((x[3]-x[2]/2)*sc,0,z0)
  local b=Vector3.new((x[3]+x[2]/2)*sc,0,z0)
  local c=Vector3.new((y[3]+y[2]/2)*sc,0,z1)
  local d=Vector3.new((y[3]-y[2]/2)*sc,0,z1)
  local name=firstBlade and "BladeFacet" or "Blade"
  local p=triangle(model,name,a,b,c,bladeDepth,main,mat)
  firstBlade=firstBlade or p
  local q=triangle(model,"BladeFacet",a,c,d,bladeDepth,main,mat)
  firstBlade=firstBlade or q
  -- Narrow fuller along the midline on both faces.
  if i<#profile-1 then
   local zA=z0+(z1-z0)*.045;local zB=z1-(z1-z0)*.045
   local col=glow or main:Lerp(trim,.35)
   for _,face in ipairs({-1,1}) do
    strip(model,"Fuller",Vector3.new(x[3]*sc,face*.103,zA),Vector3.new(y[3]*sc,face*.103,zB),.083*sc,.025,col,glow and M.Neon or mat)
   end
  end
 end
 assert(firstBlade,"sword blade missing")
 -- Accents follow the blade outline, not the collision geometry.
 if glow then
  local edge
  for i=1,#profile-1 do
   local x,y=profile[i],profile[i+1]
   local z0,z1=-.85-x[1]*span,-.85-y[1]*span
   for _,side in ipairs({-1,1}) do
    local a=Vector3.new((x[3]+side*x[2]*.43)*sc,.083,z0)
    local b=Vector3.new((y[3]+side*y[2]*.43)*sc,.083,z1)
    local p=strip(model,edge and "EdgeFacet" or "Edge",a,b,.045*sc,.022,glow,M.Neon)
    edge=edge or p
   end
  end
  if edge then effects(edge,glow,w.Damage) end
 end
 ornament(model,spec,sc,span,main,trim,accent,glow,skinned)
 addTrail(handle,Vector3.new(0,0,-.85),Vector3.new(profile[#profile][3]*sc,0,-.85-len),glow or main)
 return handle,CFrame.Angles(.45,0,0),"RightHand","RightGripAttachment"
end
local meshFamilies={
 ["Wooden Sword"]="Nature",["Iron Sword"]="Radiant",["Knight's Blade"]="Radiant",
 ["Bone Blade"]="Abyssal",["Frostbrand"]="Frost",["Sun Scimitar"]="Radiant",
 ["Magma Edge"]="Inferno",["Warden Blade"]="Nature",["Founder's Blade"]="Radiant",
}
local ReferenceSkins={
 -- Uploaded artwork interpreted as seven cosmetic mesh/material variants. Existing skin IDs, rarity and progression are unchanged.
 Ash={family="Radiant",blade=C(68,71,80),edge=C(183,187,198),dark=C(24,27,35),trim=C(108,114,128),gem=C(235,239,250),wrap=C(35,35,43),detail=C(143,148,161),mat=M.Metal},
 Rust={family="Radiant",blade=C(86,78,75),edge=C(157,89,59),dark=C(50,44,43),trim=C(122,70,48),gem=C(159,155,152),wrap=C(55,42,35),detail=C(182,100,59),mat=M.Metal},
 Moss={family="Nature",blade=C(126,100,63),edge=C(173,134,83),dark=C(49,59,32),trim=C(83,71,45),gem=C(97,250,38),wrap=C(57,74,39),detail=C(101,167,45),glow=C(104,232,51),mat=M.Wood},
 Azure={family="Frost",blade=C(22,48,116),edge=C(35,206,255),dark=C(12,21,53),trim=C(118,153,216),gem=C(15,227,255),wrap=C(21,29,55),detail=C(62,196,255),glow=C(36,207,255),mat=M.Glass},
 Crimson={family="Inferno",blade=C(44,15,34),edge=C(248,32,70),dark=C(21,11,20),trim=C(107,52,65),gem=C(255,30,62),wrap=C(32,16,28),detail=C(231,30,54),glow=C(255,40,70),mat=M.Metal},
 Emerald={family="Frost",blade=C(10,82,44),edge=C(34,246,117),dark=C(9,35,24),trim=C(41,102,69),gem=C(44,255,120),wrap=C(17,33,26),detail=C(26,220,110),glow=C(32,240,113),mat=M.Glass},
 Void={family="Abyssal",blade=C(23,7,52),edge=C(140,28,249),dark=C(10,6,25),trim=C(73,30,125),gem=C(189,30,255),wrap=C(24,12,40),detail=C(133,30,235),glow=C(159,38,255),mat=M.Glass},
}
local function buildMesh(model,w,spec,pal,skinned,id,skinId)
 local reference=skinned and ReferenceSkins[skinId] or nil
 local visualFamily=reference and reference.family or meshFamilies[id]
 local library=game:GetService("ReplicatedStorage"):FindFirstChild("SwordAssets")
 local asset=library and library:FindFirstChild(visualFamily)
 if not asset then return build(model,w,spec,pal,skinned) end
 local zones={}
 for _,p in ipairs(asset:GetDescendants()) do
  if p:IsA("MeshPart") then zones[p:GetAttribute("SwordMaterialZone") or p.Name]=p end
 end
 for _,z in ipairs({"blade","edge","dark","trim","gem","aura","wrap"}) do
  if not zones[z] then return build(model,w,spec,pal,skinned) end
 end
 local sc=math.clamp(.8+w.Damage/120,.8,1.6)
 local reach=.85+3.2*sc+.12+.25*sc
 local origin=zones.wrap.CFrame
 local tip=origin:PointToObjectSpace(zones.blade.Position).Y+zones.blade.Size.Y/2
 if tip<=0 then return build(model,w,spec,pal,skinned) end
 local factor=reach/tip
 local rotate=CFrame.Angles(-math.pi/2,0,0)
 local handle=part(model,"Handle",Vector3.new(.34,.34,1.2),CFrame.new(),spec.trim,M.Wood)
 handle.Transparency=1
 local glow
 if reference then glow=reference.glow elseif skinned then glow=pal.glow or spec.glow else glow=spec.glow end
 for _,z in ipairs({"blade","edge","dark","trim","gem","aura","wrap"}) do
  local source=zones[z]
  local p=source:Clone()
  for _,child in ipairs(p:GetChildren()) do child:Destroy() end
  local relative=origin:ToObjectSpace(source.CFrame)
  local offset=rotate*(CFrame.new(relative.Position*factor)*relative.Rotation)
  p.Size=source.Size*factor;p.CFrame=offset;p:SetAttribute("Offset",offset)
  p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
  p.Name=z=="aura" and "ElementRibbon" or z=="gem" and "CoreGem" or z=="blade" and "Blade" or "Mesh_"..z
  if reference then
   p.Color=reference[z] or p.Color
   if z=="blade" then p.Material=reference.mat end
   if z=="gem" or z=="aura" then p.Material=glow and M.Neon or M.Metal end
  elseif skinned then
   if z=="blade" then p.Color=pal.main;p.Material=pal.mat
   elseif z=="dark" or z=="wrap" then p.Color=pal.trim
   elseif z=="edge" or z=="trim" then p.Color=pal.main:Lerp(pal.trim,.35)
   elseif glow then p.Color=glow end
  elseif id=="Wooden Sword" then
   if z=="blade" then p.Color=spec.main;p.Material=M.Wood elseif z=="dark" or z=="wrap" then p.Color=spec.trim end
  elseif id=="Iron Sword" then
   if z=="blade" or z=="edge" then p.Color=spec.main elseif z=="dark" then p.Color=spec.trim end
  elseif id=="Founder's Blade" and (z=="aura" or z=="gem") then p.Color=spec.glow end
  if (z=="gem" or z=="aura") and not glow then p.Material=M.Metal;p.Color=(reference and reference.gem) or spec.accent;if z=="aura" then p.Transparency=1 end end
  p.Parent=model
 end
 if reference then
  -- Distinct in-hand silhouette accents for the seven supplied sword references.
  -- All pieces are visual-only, welded to the same handle by WeaponService.
  for i=1,6 do
   local t=(i-.5)/6
   local z=-1.18-math.max(1.6,reach-1.6)*t
   local side=i%2==0 and 1 or -1
   local pos=Vector3.new(side*(.11+.13*math.sin(t*math.pi)),.20,z)
   if skinId=="Rust" then
    part(model,"RustOxideFacet",Vector3.new(.20,.035,.39),CFrame.new(pos)*CFrame.Angles(0,side*.24,side*.35),reference.detail,M.Metal,"WedgePart")
   elseif skinId=="Ash" then
    part(model,"DarksteelEngraving",Vector3.new(.095,.05,.44),CFrame.new(pos)*CFrame.Angles(0,side*.18,side*.18),reference.detail,M.Metal,"WedgePart")
   elseif skinId=="Moss" then
    part(model,"MossboundVine",Vector3.new(.13,.12,.48),CFrame.new(pos)*CFrame.Angles(0,side*.26,side*.2),reference.detail,M.Grass)
    if i%2==0 then
     part(model,"MossLeaf",Vector3.new(.28,.06,.26),CFrame.new(pos+Vector3.new(side*.17,.05,-.08))*CFrame.Angles(0,side*.65,side*.25),reference.glow,M.Grass,"WedgePart")
    end
   elseif skinId=="Azure" or skinId=="Emerald" then
    part(model,"CrystalSpur",Vector3.new(.23,.12,.47),CFrame.new(pos+Vector3.new(side*.13,0,0))*CFrame.Angles(0,side*.28,side*.20),reference.detail,M.Glass,"WedgePart")
    if i==2 or i==5 then
     part(model,"CrystalPrism",Vector3.new(.10,.22,.28),CFrame.new(pos+Vector3.new(side*.3,.04,0)),reference.gem,M.Neon)
    end
   elseif skinId=="Crimson" then
    part(model,"CrimsonVein",Vector3.new(.075,.045,.50),CFrame.new(pos)*CFrame.Angles(0,side*.34,side*.24),reference.glow,M.Neon)
   elseif skinId=="Void" then
    local p=part(model,"VoidFacet",Vector3.new(.19,.12,.24),CFrame.new(pos+Vector3.new(side*.12,.13,0))*CFrame.Angles(t*2.2,side*.35,t*3.0),reference.detail,M.Neon)
    p.Transparency=.12
   end
  end
 end
 if glow then effects(model.CoreGem,glow,w.Damage) end
 addTrail(handle,Vector3.new(0,0,-.85),Vector3.new(0,0,-reach),(reference and reference.edge) or glow or spec.main)
 model:SetAttribute("SwordMeshFamily",visualFamily)
 model:SetAttribute("SwordCombatFamily",meshFamilies[id])
 model:SetAttribute("SwordReferenceSkin",reference and skinId or "")
 model:SetAttribute("SwordEffectColor",reference and (reference.glow or reference.gem) or glow or spec.accent)
 return handle,CFrame.Angles(.45,0,0),"RightHand","RightGripAttachment"
end

local builders={}
for id,s in pairs(Styles) do
 local spec=s
 builders[id]=function(model,w,palette,skinned,skinId)
  return buildMesh(model,w,spec,palette,skinned==true,id,skinId)
 end
end
return builders
