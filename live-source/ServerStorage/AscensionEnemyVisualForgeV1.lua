-- Additive enemy silhouettes, welded to original moving anatomy; no gameplay changes.
local Forge={}
local RGB=Color3.fromRGB
local profiles={
 Goblin={RGB(48,63,38),RGB(198,164,85),RGB(239,179,72),"raider"},
 GoblinArcher={RGB(40,61,42),RGB(128,98,63),RGB(151,226,108),"archer"},
 GoblinBrute={RGB(46,52,44),RGB(118,132,104),RGB(245,119,51),"brute"},
 Troll={RGB(62,75,55),RGB(122,133,107),RGB(184,241,83),"brute"},
 ForestWolf={RGB(39,59,53),RGB(108,141,103),RGB(123,240,156),"beast"},
 Wolf={RGB(69,91,119),RGB(190,223,245),RGB(96,199,255),"beast"},
 Boar={RGB(77,44,30),RGB(210,186,136),RGB(255,183,98),"boar"},
 Skeleton={RGB(67,60,59),RGB(206,211,184),RGB(107,239,204),"bone"},
 Bat={RGB(38,26,63),RGB(103,63,132),RGB(203,111,255),"wing"},
 IceGolem={RGB(50,108,151),RGB(177,224,255),RGB(97,219,255),"crystal"},
 LavaGolem={RGB(43,32,39),RGB(122,55,39),RGB(255,91,24),"crystal"},
 Mummy={RGB(109,95,65),RGB(225,207,159),RGB(67,215,208),"wrap"},
 Scorpion={RGB(87,44,31),RGB(184,119,48),RGB(255,177,55),"carapace"},
 Bandit={RGB(72,33,45),RGB(129,98,82),RGB(235,174,100),"raider"},
 FireImp={RGB(76,28,32),RGB(160,65,42),RGB(255,113,36),"wing"},
 Slime={RGB(43,113,76),RGB(117,204,129),RGB(163,255,179),"gel"},
}
local function part(folder,host,name,size,offset,color,material,shape,angles)
 local p=Instance.new("Part")
 p.Name=name;p.Size=Vector3.new(math.max(.05,size.X),math.max(.05,size.Y),math.max(.05,size.Z))
 p.Color=color;p.Material=material or Enum.Material.SmoothPlastic
 if shape then p.Shape=shape end
 p.CFrame=host.CFrame*CFrame.new(offset)*(angles or CFrame.new())
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true;p.CastShadow=false;p.Anchored=false
 p.Parent=folder
 local w=Instance.new("WeldConstraint");w.Part0=host;w.Part1=p;w.Parent=p
 return p
end
function Forge.Upgrade(m)
 if not m:IsA("Model") or m:GetAttribute("Boss") or m:FindFirstChild("AscensionEnemyVisualsV1") then return false end
 local t=profiles[m.Name];if not t then return false end
 local head=m:FindFirstChild("Head")
 local body=m:FindFirstChild("Body") or m:FindFirstChild("Torso") or m:FindFirstChild("HumanoidRootPart")
 if not head or not head:IsA("BasePart") or not body or not body:IsA("BasePart") then return false end
 local f=Instance.new("Folder");f.Name="AscensionEnemyVisualsV1";f.Parent=m
 local dark,metal,light,style=table.unpack(t)
 local hs,bs=head.Size,body.Size
 local function h(name,s,o,c,mat,shape,ang)
  return part(f,head,name,Vector3.new(s.X*hs.X,s.Y*hs.Y,s.Z*hs.Z),Vector3.new(o.X*hs.X,o.Y*hs.Y,o.Z*hs.Z),c,mat,shape,ang)
 end
 local function b(name,s,o,c,mat,shape,ang)
  return part(f,body,name,Vector3.new(s.X*bs.X,s.Y*bs.Y,s.Z*bs.Z),Vector3.new(o.X*bs.X,o.Y*bs.Y,o.Z*bs.Z),c,mat,shape,ang)
 end
 local V=Vector3.new
 for _,side in ipairs({-1,1}) do
  h("EyeSocket",V(.24,.19,.13),V(side*.23,.09,-.47),dark)
  h("EyeGlow",V(.14,.10,.10),V(side*.23,.09,-.55),light,Enum.Material.Neon,Enum.PartType.Ball)
 end
 if style=="beast" or style=="boar" then
  for _,side in ipairs({-1,1})do
   h("Ear",V(.23,.45,.28),V(side*.37,.46,.08),dark,nil,nil,CFrame.Angles(0,0,side*-.35))
   h("Fang",V(.11,.24,.13),V(side*.26,-.27,-.53),metal,nil,nil,CFrame.Angles(0,0,side*.3))
   b("PeltRidge",V(.13,.25,.65),V(side*.43,.28,0),metal)
  end
  b("SpineCrest",V(.30,.20,.65),V(0,.53,0),dark)
 elseif style=="carapace" then
  for i=-1,1 do b("SegmentPlate",V(.85,.13,.25),V(0,.54,i*.28),metal,Enum.Material.Metal) end
  for _,side in ipairs({-1,1})do b("CarapaceSpur",V(.24,.35,.26),V(side*.45,.39,.14),dark,nil,nil,CFrame.Angles(0,0,side*.5)) end
 elseif style=="gel" then
  local gel=b("GelHeart",V(.36,.34,.30),V(0,0,-.55),light,Enum.Material.Neon,Enum.PartType.Ball);gel.Transparency=.16
  for i=-1,1 do b("GelNodule",V(.15,.15,.15),V(i*.24,.25,-.52),metal,nil,Enum.PartType.Ball) end
 else
  b("ChestLayer",V(.82,.57,.14),V(0,.10,-.53),dark)
  b("Belt",V(.91,.13,.15),V(0,-.35,-.54),metal)
  b("CoreBadge",V(.20,.20,.10),V(0,.14,-.64),light,Enum.Material.Neon,nil,CFrame.Angles(0,0,math.pi/4))
  for _,side in ipairs({-1,1}) do
   b("Trim",V(.09,.47,.10),V(side*.32,.10,-.62),metal,Enum.Material.Metal)
  end
  if style=="crystal" or style=="brute" or style=="wing" then
   for _,side in ipairs({-1,1})do
    h("CrestSpike",V(.23,.55,.25),V(side*.34,.58,0),metal,style=="crystal" and Enum.Material.Ice or Enum.Material.Metal,nil,CFrame.Angles(0,0,side*-.42))
    local arm=m:FindFirstChild(side==1 and "RightArm" or "LeftArm")
    if arm and arm:IsA("BasePart") then
     part(f,arm,"ShoulderPlate",arm.Size*Vector3.new(1.17,.27,1.18),V(0,arm.Size.Y*.34,0),metal,Enum.Material.Metal)
     part(f,arm,"Gauntlet",arm.Size*Vector3.new(1.13,.29,1.14),V(0,-arm.Size.Y*.32,0),dark)
    end
   end
   if style=="wing" then
    for _,side in ipairs({-1,1})do b("WingFin",V(.38,.65,.13),V(side*.66,.15,.43),dark,nil,nil,CFrame.Angles(0,0,side*-.52))end
   end
  elseif style=="bone" or style=="wrap" then
   for i=1,3 do b("RibBand",V(.73,.09,.13),V(0,.36-i*.19,-.64),metal)end
   h("BrowBand",V(.87,.13,.16),V(0,.31,-.46),metal)
  elseif style=="archer" then
   b("Quiver",V(.23,.83,.30),V(.33,.15,.63),metal,nil,nil,CFrame.Angles(0,0,.25))
   for i=1,3 do b("ArrowFletching",V(.07,.28,.10),V(.25+i*.06,.68,.63),light)end
   h("HoodRim",V(.96,.19,.92),V(0,.42,0),dark)
  else
   h("BrowGuard",V(.90,.16,.20),V(0,.30,-.45),metal,Enum.Material.Metal)
   b("Sash",V(.13,.65,.12),V(0,.08,-.64),metal,nil,nil,CFrame.Angles(0,0,.68))
  end
 end
 m:SetAttribute("EnemyVisualStyle","AscensionV1_"..style)
 m:SetAttribute("EnemyVisualParts",#f:GetChildren())
 return true
end
return Forge