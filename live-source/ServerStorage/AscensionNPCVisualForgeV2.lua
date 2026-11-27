-- ASCENSION NPC VISUAL FORGE V2
-- Additive 3D accessories welded to existing R6 rigs. Gameplay and NPCStyler untouched.
local Forge={}
local W=game:GetService("Workspace")
local profiles={
 Trainer={c=Color3.fromRGB(238,188,80),cloth=Color3.fromRGB(68,81,104),role="guardian"},
 Gunslinger={c=Color3.fromRGB(250,112,85),cloth=Color3.fromRGB(67,48,57),role="hunter"},
 QuestGiver={c=Color3.fromRGB(123,191,255),cloth=Color3.fromRGB(62,77,130),role="elder"},
 WeaponMerchant={c=Color3.fromRGB(248,159,66),cloth=Color3.fromRGB(105,71,52),role="smith"},
 ShopKeeper={c=Color3.fromRGB(110,233,161),cloth=Color3.fromRGB(76,114,91),role="trader"},
 QuestGiver_Wilds={c=Color3.fromRGB(132,224,113),cloth=Color3.fromRGB(52,92,56),role="ranger"},
 QuestGiver_Cave={c=Color3.fromRGB(255,199,102),cloth=Color3.fromRGB(104,84,54),role="miner"},
 QuestGiver_Snow={c=Color3.fromRGB(142,213,255),cloth=Color3.fromRGB(83,118,158),role="frost"},
 QuestGiver_Desert={c=Color3.fromRGB(255,214,127),cloth=Color3.fromRGB(168,129,89),role="desert"},
 QuestGiver_Volcano={c=Color3.fromRGB(255,119,70),cloth=Color3.fromRGB(119,57,47),role="ember"}
}
local accentGold=Color3.fromRGB(242,206,124)
local count=0
local function adorn(folder,anchor,name,size,offset,color,mat,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Color=color
 p.Material=mat or Enum.Material.Metal;p.Anchored=false;p.CanCollide=false
 p.CanTouch=false;p.CanQuery=false;p.Massless=true;p.CastShadow=false
 if shape then p.Shape=shape end
 p.CFrame=anchor.CFrame*offset;p.Parent=folder
 local weld=Instance.new("WeldConstraint");weld.Part0=anchor;weld.Part1=p;weld.Parent=p
 count+=1
 return p
end
local function cf(x,y,z,rx,ry,rz)
 return CFrame.new(x or 0,y or 0,z or 0)*CFrame.Angles(math.rad(rx or 0),math.rad(ry or 0),math.rad(rz or 0))
end
local function engrave(folder,anchor,accent)
 for _,side in ipairs({-1,1})do
  adorn(folder,anchor,"InlaidBreastplateFiligree",Vector3.new(.12,1.4,.12),
   cf(side*.64,.15,-.70,0,0,side*27),accentGold,Enum.Material.Metal)
  adorn(folder,anchor,"EtchedShoulderMedallion",Vector3.new(.56,.56,.2),
   cf(side*1.1,.88,-.5),accent,Enum.Material.Metal,Enum.PartType.Ball)
  adorn(folder,anchor,"ArmorStud",Vector3.new(.23,.23,.23),
   cf(side*.74,-.65,-.68),accent,Enum.Material.Metal,Enum.PartType.Ball)
 end
end
function Forge.Upgrade(model)
 if not model or not model:IsA("Model") then return false,"NotModel" end
 local profile=profiles[model.Name];if not profile then return false,"NotTarget" end
 local prior=model:FindFirstChild("AscensionNPCVisualsV2")
 if prior then return false,"EXISTS" end
 local head=model:FindFirstChild("Head");local torso=model:FindFirstChild("Torso")
 if not head or not torso or not head:IsA("BasePart") or not torso:IsA("BasePart") then return false,"Unrigged" end
 local folder=Instance.new("Model");folder.Name="AscensionNPCVisualsV2";folder.Parent=model
 folder:SetAttribute("RoleDesign",profile.role)
 folder:SetAttribute("Accent",profile.c)
 -- expressive 3D eyes placed in front of original face instead of hiding its decal
 for _,side in ipairs({-1,1})do
  adorn(folder,head,"ExpressiveEyeSocket",Vector3.new(.28,.30,.11),
    cf(side*.33,.12,-.74),Color3.fromRGB(62,54,58),Enum.Material.SmoothPlastic,Enum.PartType.Ball)
  adorn(folder,head,"ColoredEyeIris",Vector3.new(.13,.15,.07),
    cf(side*.33,.12,-.81),profile.c,Enum.Material.Glass,Enum.PartType.Ball)
  adorn(folder,head,"Eyebrow",Vector3.new(.40,.095,.13),
    cf(side*.32,.39,-.73,0,0,side*11),profile.cloth,Enum.Material.Fabric)
 end
 adorn(folder,head,"CarvedNose",Vector3.new(.20,.26,.28),
    cf(0,-.12,-.77),Color3.fromRGB(190,142,116),Enum.Material.SmoothPlastic)
 -- asymmetric premium costume layering; no new hitboxes or NPC logic
 adorn(folder,torso,"EmbroideredClothTabard",Vector3.new(1.75,1.50,.12),
   cf(0,-.2,-.66),profile.cloth,Enum.Material.Fabric)
 adorn(folder,torso,"InsetEmblem",Vector3.new(.57,.57,.15),
   cf(0,.2,-.75),profile.c,Enum.Material.Glass,Enum.PartType.Ball)
 adorn(folder,torso,"ForgedCollar",Vector3.new(2.24,.27,1.22),
   cf(0,1.03,0),accentGold,Enum.Material.Metal)
 engrave(folder,torso,profile.c)
 for _,side in ipairs({-1,1})do
  local limb=model:FindFirstChild(side<0 and "Left Leg" or "Right Leg")
  if limb then
   adorn(folder,limb,"GoldBootCuff",Vector3.new(1.12,.22,1.14),
    cf(0,-.40,0),profile.c,Enum.Material.Metal)
  end
 end
 local role=profile.role
 if role=="guardian" then
  adorn(folder,head,"WingedHelmetCrest",Vector3.new(.44,.85,1.18),
    cf(0,1.05,0,0,0,-14),profile.c,Enum.Material.Metal)
  adorn(folder,torso,"GuardSwordScabbard",Vector3.new(.38,2.7,.42),
    cf(1.22,-1.07,.63,0,0,35),Color3.fromRGB(54,58,73),Enum.Material.Leather)
 elseif role=="smith" then
  adorn(folder,torso,"ForgedAnvilCrest",Vector3.new(.85,.35,.24),
    cf(0,.19,-.85),Color3.fromRGB(252,192,105),Enum.Material.Metal)
  adorn(folder,head,"TemperedGoggleRim",Vector3.new(1.34,.17,.25),
    cf(0,.44,-.82),Color3.fromRGB(54,58,68),Enum.Material.Metal)
 elseif role=="ranger" then
  for _,side in ipairs({-1,1})do
   adorn(folder,head,"StagLeafHorn",Vector3.new(.18,1.08,.18),
    cf(side*.45,1.18,.15,0,0,side*27),profile.c,Enum.Material.Grass)
  end
 elseif role=="frost" then
  for _,side in ipairs({-1,1})do
   adorn(folder,torso,"FrostCrystalShoulder",Vector3.new(.40,.98,.40),
    cf(side*1.35,1.38,0,10,0,side*30),profile.c,Enum.Material.Ice)
  end
 elseif role=="ember" then
  for _,side in ipairs({-1,1})do
   adorn(folder,head,"ObsidianHorn",Vector3.new(.33,.9,.33),
    cf(side*.6,1.0,.08,0,0,side*23),Color3.fromRGB(71,56,64),Enum.Material.Basalt)
  end
 elseif role=="desert" then
  adorn(folder,torso,"SunDiscTalisman",Vector3.new(.64,.64,.22),
    cf(0,-.27,-.92),profile.c,Enum.Material.Neon,Enum.PartType.Ball)
 elseif role=="miner" then
  adorn(folder,head,"CaveLamp",Vector3.new(.50,.44,.36),
    cf(0,.71,-.67),profile.c,Enum.Material.Neon)
 elseif role=="hunter" then
  adorn(folder,torso,"CrossedAmmoHarness",Vector3.new(.27,2.4,.26),
    cf(0,.0,-.72,0,0,38),profile.c,Enum.Material.Leather)
 elseif role=="elder" then
  adorn(folder,head,"ElderCircletGem",Vector3.new(.56,.45,.19),
    cf(0,.68,-.67),profile.c,Enum.Material.Glass,Enum.PartType.Ball)
 elseif role=="trader" then
  for i=1,3 do
   adorn(folder,torso,"MerchantCoinStack",Vector3.new(.4,.14,.4),
    cf(.93,-1.1+i*.18,-.40),accentGold,Enum.Material.Metal,Enum.PartType.Cylinder)
  end
 end
 -- Low-cost, distance-cullable groundless rune is attached to the outfit itself.
 local aura=adorn(folder,torso,"CharacterCoreAura",Vector3.new(.26,.26,.26),
   cf(0,.08,-.99),profile.c,Enum.Material.Neon,Enum.PartType.Ball)
 aura.Transparency=.26
 local light=Instance.new("PointLight");light.Name="SoftOutfitGlow";light.Color=profile.c
 light.Brightness=.34;light.Range=7;light.Shadows=false;light.Parent=aura
 local bb=head:FindFirstChild("NamePlate")
 if bb and bb:IsA("BillboardGui") then
  bb.MaxDistance=52
  local texts={}
  for _,item in ipairs(bb:GetDescendants())do if item:IsA("TextLabel")then table.insert(texts,item)end end
  for _,item in ipairs(texts)do
   item.TextStrokeTransparency=.35
   item.TextScaled=false
  end
 end
 folder:SetAttribute("Finished",true)
 model:SetAttribute("NPCVisualStyle","AscensionV2")
 return true,#folder:GetChildren()
end
function Forge.All()
 local folder=W:FindFirstChild("NPCs")
 if not folder then return "NoNPCs" end
 local n=0;local details=0
 for _,model in ipairs(folder:GetChildren())do local ok,c=Forge.Upgrade(model);if ok then n+=1;details+=c end end
 return ("Enhanced %d original NPCs with %d welded 3D visual details"):format(n,details)
end
return Forge