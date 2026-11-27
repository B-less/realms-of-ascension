-- ASCENSION GUIDE NPC DETAIL FORGE V2
-- Decorates existing anchored 3D guide models, never replaces their prompts or portals.
local Forge={}
local W=workspace
local colors={
 SkygateFromCity=Color3.fromRGB(85,218,251),
 ForgeGateFromCity=Color3.fromRGB(254,156,74),
 AcademyGateFromCity=Color3.fromRGB(183,128,254),
 TitanForgeGate=Color3.fromRGB(252,143,64),
 AcademyGate=Color3.fromRGB(129,169,249),
 SkyPalaceGate=Color3.fromRGB(250,206,103),
 SkyGardenGate=Color3.fromRGB(106,235,159),
 SkyArenaGate=Color3.fromRGB(246,111,125)}
local function part(folder,name,size,cf,color,mat)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf
 p.Material=mat or Enum.Material.Metal;p.Color=color
 p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Anchored=true;p.Parent=folder;return p
end
function Forge.Upgrade(m)
 if not m or not m:IsA("Model") then return false,"NotModel" end
 if m:FindFirstChild("AscensionGuideDetailsV2")then return false,"EXISTS" end
 local head=m:FindFirstChild("Head")
 local torso=m:FindFirstChild("Torso")
 local orb=m:FindFirstChild("3DGuideOrb")
 local hand=m:FindFirstChild("PointingHand")
 local disc=m:FindFirstChild("SolidGuideDisc")
 if not head or not torso or not orb or not hand or not disc then return false,"NotGuide" end
 local id=m:GetAttribute("GuidePortalId")
 local c=colors[id] or Color3.fromRGB(246,198,91)
 local metal=Color3.fromRGB(247,224,167)
 local dark=Color3.fromRGB(48,55,83)
 local collection=Instance.new("Model")
 collection.Name="AscensionGuideDetailsV2";collection.Parent=m
 collection:SetAttribute("Accent",c)
 for _,s in ipairs({-1,1})do
  part(collection,"GlowingFaceIris",Vector3.new(.19,.23,.13),
   head.CFrame*CFrame.new(s*.34,.11,-.76),c,Enum.Material.Glass)
  part(collection,"ArmoredBrow",Vector3.new(.44,.12,.14),
   head.CFrame*CFrame.new(s*.34,.36,-.73)*CFrame.Angles(0,0,s*.14),metal)
  part(collection,"FaceGuardGleam",Vector3.new(.22,.12,.13),
   head.CFrame*CFrame.new(s*.64,-.20,-.52),dark)
  part(collection,"CeremonialShoulderWing",Vector3.new(.72,.45,1.36),
   torso.CFrame*CFrame.new(s*1.35,.98,-.05)*CFrame.Angles(0,0,-s*.26),metal)
  part(collection,"EnamelChestRivet",Vector3.new(.30,.3,.20),
   torso.CFrame*CFrame.new(s*.68,.30,-.76),c,Enum.Material.Glass)
 end
 part(collection,"RoyalForeheadGem",Vector3.new(.45,.52,.30),
  head.CFrame*CFrame.new(0,.65,-.62),c,Enum.Material.Glass)
 part(collection,"GoldHelmFinial",Vector3.new(.3,.95,.35),
  head.CFrame*CFrame.new(0,1.08,-.08),metal)
 part(collection,"3DRunicBreastplate",Vector3.new(.73,.72,.20),
  torso.CFrame*CFrame.new(0,.24,-.84),c,Enum.Material.Glass)
 part(collection,"LeatherTabard",Vector3.new(1.68,1.25,.15),
  torso.CFrame*CFrame.new(0,-.65,-.72),dark,Enum.Material.Fabric)
 part(collection,"ArcaneGauntlet",Vector3.new(.70,.70,.70),
  hand.CFrame*CFrame.new(0,0,-.28),metal)
 for i=1,6 do
  local a=i*math.pi/3
  local center=orb.Position+Vector3.new(math.cos(a)*2.05,0,math.sin(a)*2.05)
  part(collection,"FloatingCompassRunestone",
   Vector3.new(.36,.67,.36),CFrame.new(center)*CFrame.Angles(.2,i*.7,.2),
   i%2==0 and metal or c,Enum.Material.Neon)
  local at=disc.Position+Vector3.new(math.cos(a)*2.45,.42,math.sin(a)*2.45)
  part(collection,"GuideFloorRunicGem",Vector3.new(.45,.17,.48),
   CFrame.new(at)*CFrame.Angles(0,a,0),c,Enum.Material.Glass)
 end
 collection:SetAttribute("AddedParts",#collection:GetChildren())
 m:SetAttribute("GuideVisualStyle","AscensionV2")
 return true,#collection:GetChildren()
end
function Forge.All()
 local grand=W:FindFirstChild("AscensionFull3DWorld")
 grand=grand and grand:FindFirstChild("GrandAscensionV2")
 local guides=grand and grand:FindFirstChild("PortalGuideNPCs")
 if not guides then return "NoPortalGuides"end
 local count,parts=0,0
 for _,m in ipairs(guides:GetChildren())do
  local ok,n=Forge.Upgrade(m)
  if ok then count+=1;parts+=n end
 end
 return ("Enhanced %d portal guides with %d 3D details"):format(count,parts)
end
return Forge