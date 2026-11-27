-- REALMS OF ASCENSION: BOSS VISUAL FORGE V3
-- Visual-only upgrades for existing five boss models. Damage and AI remain in BossKit.
-- Server-side adornments are massless, welded, and nonblocking.
local Enemies=workspace:WaitForChild("Enemies")
local TweenService=game:GetService("TweenService")
local C=Color3.fromRGB
local palette={
 ForestWarden={C(80,244,125),C(38,76,48),C(181,247,137),"ANCIENT WARDEN"},
 SkeletonKing={C(198,121,255),C(42,29,59),C(235,221,255),"BONE SOVEREIGN"},
 FrostGiant={C(110,225,255),C(42,94,126),C(218,248,255),"GLACIAL TYRANT"},
 Pharaoh={C(255,210,88),C(101,75,46),C(255,242,177),"ETERNAL PHARAOH"},
 Dragon={C(255,118,65),C(86,29,35),C(255,199,96),"INFERNAL DRAGON"}
}
local initialized=setmetatable({},{__mode="k"})
local count=0
local function adorn(parent,anchor,name,size,offset,color,mat,shape)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.Color=color;p.Material=mat or Enum.Material.Metal
 p.Anchored=false;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.Massless=true;p.CastShadow=false
 if shape then p.Shape=shape end
 p.CFrame=anchor.CFrame*offset
 p.Parent=parent
 local weld=Instance.new("WeldConstraint")
 weld.Part0=anchor;weld.Part1=p;weld.Parent=p
 count+=1
 return p
end
local function emit(attachment,color)
 local e=Instance.new("ParticleEmitter")
 e.Name="BossPhasePulse"
 e.Texture="rbxasset://textures/particles/sparkles_main.dds"
 e.Color=ColorSequence.new(color)
 e.LightEmission=.8;e.Rate=0
 e.Speed=NumberRange.new(6,13)
 e.Lifetime=NumberRange.new(.4,.85)
 e.Size=NumberSequence.new(1,0)
 e.Parent=attachment
 return e
end
local function style(model)
 if initialized[model] or not model:IsA("Model") then return end
 if not model:GetAttribute("Boss") or not palette[model.Name] then return end
 local root=model:FindFirstChild("HumanoidRootPart")
 local head=model:FindFirstChild("Head")
 local hum=model:FindFirstChildOfClass("Humanoid")
 if not root or not head or not hum then return end
 if model:FindFirstChild("AscensionBossPresentationV3") then
  initialized[model]=true;return
 end
 initialized[model]=true
 local colors=palette[model.Name]
 local accent,dark,bright=colors[1],colors[2],colors[3]
 local scale=math.clamp(root.Size.Y/2,.8,3.5)
 local v=Instance.new("Model")
 v.Name="AscensionBossPresentationV3";v.Parent=model
 v:SetAttribute("Style","Distinct five-boss fantasy armor and phase feedback")
 local crown=adorn(v,head,"RunicCrownBase",Vector3.new(2.3,.28,2.3)*scale,
  CFrame.new(0,1.15*scale,0),dark,Enum.Material.Metal)
 for j=1,5 do
  local angle=j*math.pi*2/5
  local x=math.cos(angle)*.82*scale
  local z=math.sin(angle)*.82*scale
  adorn(v,head,"LivingCrownSpike",Vector3.new(.31,.92,.34)*scale,
   CFrame.new(x,1.74*scale,z)*CFrame.Angles(math.rad(8),angle,math.rad(j%2==0 and 19 or -19)),
   accent,Enum.Material.Neon)
 end
 for _,sgn in ipairs({-1,1})do
  adorn(v,root,"ForgedShoulderVane",Vector3.new(.6,1.6,2.0)*scale,
   CFrame.new(sgn*1.6*scale,.92*scale,.25*scale)*CFrame.Angles(0,0,math.rad(sgn*18)),
   dark,Enum.Material.Metal)
  adorn(v,root,"SovereignShoulderCrystal",Vector3.new(.48,1.24,.48)*scale,
   CFrame.new(sgn*1.72*scale,1.62*scale,.22*scale)*
    CFrame.Angles(math.rad(20),0,math.rad(sgn*24)),accent,Enum.Material.Glass)
 end
 adorn(v,root,"3DSovereignChestCore",Vector3.new(.72,.75,.44)*scale,
   CFrame.new(0,.52*scale,-1.07*scale),accent,Enum.Material.Neon,Enum.PartType.Ball)
 adorn(v,root,"BackPlate",Vector3.new(2.0,1.0,.28)*scale,
   CFrame.new(0,.45*scale,.99*scale),dark,Enum.Material.Metal)
 -- Body silhouettes are themed per boss without changing the actual hitboxes.
 if model.Name=="ForestWarden" then
  for _,s in ipairs({-1,1})do
   adorn(v,head,"AncientBranchAntler",Vector3.new(.38,2.6,.4)*scale,
    CFrame.new(s*1.12*scale,2.12*scale,0)*CFrame.Angles(0,0,math.rad(s*24)),
    dark,Enum.Material.Wood)
   adorn(v,root,"EmeraldRootFin",Vector3.new(.5,2.3,.65)*scale,
    CFrame.new(s*1.45*scale,-.9*scale,.73*scale)*CFrame.Angles(0,0,math.rad(-s*16)),
    accent,Enum.Material.Grass)
  end
 elseif model.Name=="SkeletonKing" then
  for i=1,4 do
   adorn(v,root,"DarkSoulRib",Vector3.new(2.15,.2,.3)*scale,
    CFrame.new(0,(.73-i*.33)*scale,-1.02*scale),
    bright,Enum.Material.Marble)
  end
  adorn(v,head,"SoulEyeGem",Vector3.new(.53,.53,.2)*scale,
   CFrame.new(0,.12*scale,-1.04*scale),accent,Enum.Material.Neon)
 elseif model.Name=="FrostGiant" then
  for i=1,6 do
   local a=i*math.pi/3
   adorn(v,root,"IceShardSpine",Vector3.new(.7,2.2,.75)*scale,
    CFrame.new(math.sin(a)*.85*scale,1.5*scale,math.cos(a)*.85*scale)*
     CFrame.Angles(math.rad(20),a,math.rad(23)),bright,Enum.Material.Ice)
  end
 elseif model.Name=="Pharaoh" then
  adorn(v,head,"SolarCrest",Vector3.new(1.0,2.6,.37)*scale,
   CFrame.new(0,2.38*scale,-.2*scale),accent,Enum.Material.Metal)
  for _,s in ipairs({-1,1})do
   adorn(v,root,"RoyalSunRibbon",Vector3.new(.32,2.1,.18)*scale,
    CFrame.new(s*.75*scale,-.42*scale,-1.1*scale),bright,Enum.Material.Glass)
  end
 elseif model.Name=="Dragon" then
  for _,s in ipairs({-1,1})do
   adorn(v,head,"ObsidianCrownHorn",Vector3.new(.65,2.6,.72)*scale,
    CFrame.new(s*1.0*scale,1.8*scale,.32*scale)*CFrame.Angles(math.rad(22),0,math.rad(s*25)),
    dark,Enum.Material.Basalt)
   adorn(v,root,"BurningFangShoulder",Vector3.new(.82,1.8,.9)*scale,
    CFrame.new(s*2.0*scale,.8*scale,-.58*scale)*CFrame.Angles(0,0,math.rad(-s*28)),
    accent,Enum.Material.Neon)
  end
 end
 local shine=Instance.new("Highlight")
 shine.Name="SovereignOutline"
 shine.FillTransparency=.92;shine.OutlineTransparency=.47
 shine.FillColor=accent;shine.OutlineColor=bright
 shine.DepthMode=Enum.HighlightDepthMode.Occluded
 shine.Adornee=model;shine.Parent=v
 local attachment=Instance.new("Attachment")
 attachment.Name="BossSoulPulse";attachment.Parent=root
 local pulse=emit(attachment,accent)
 local light=Instance.new("PointLight")
 light.Color=accent;light.Range=15;light.Brightness=.7;light.Shadows=false
 light.Parent=attachment
 local function phase()
  local hp=hum.MaxHealth>0 and hum.Health/hum.MaxHealth or 0
  local newPhase=hp<=.35 and 3 or hp<=.67 and 2 or 1
  local prev=model:GetAttribute("BossVisualPhase")
  if prev==newPhase then return end
  model:SetAttribute("BossVisualPhase",newPhase)
  if newPhase>1 then
   pulse:Emit(newPhase==3 and 28 or 12)
   light.Brightness=newPhase==3 and 1.9 or 1.2
   shine.OutlineTransparency=newPhase==3 and .12 or .29
  end
 end
 hum.HealthChanged:Connect(phase)
 model:GetAttributeChangedSignal("Enraged"):Connect(function()
  if model:GetAttribute("Enraged") then
   light.Brightness=2.1
   pulse:Emit(44)
  end
 end)
 phase()
 v:SetAttribute("3DDetails",count)
 model:SetAttribute("BossRedesignReady",true)
end
local function try(model)
 if not model:IsA("Model")then return end
 if not palette[model.Name] then return end
 task.defer(function()
  if model.Parent and model:GetAttribute("Boss") then
   local ok,err=pcall(style,model)
   if not ok then warn("[Boss V3] "..model.Name.." visual error: "..tostring(err)) end
  end
 end)
end
for _,m in ipairs(Enemies:GetChildren())do try(m)end
Enemies.ChildAdded:Connect(try)
print("[Ascension] Boss presentation V3 READY — five biome bosses, three visible phases, nonblocking armor")