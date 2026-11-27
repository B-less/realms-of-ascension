-- 3D-ONLY ARTIFACT MOTION. All animated objects are actual solid 3D geometry,
-- not sprites or image billboards. Adaptive updates reduce load on low-end devices.
local RunService=game:GetService("RunService")
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local world=workspace:WaitForChild("AscensionFull3DWorld",15)
if not world then return end
local cit=world:FindFirstChild("AscensionCitadel")
if not cit then return end
local heart=cit:FindFirstChild("3DCelestialHeart")
local ring={}
for _,obj in ipairs(cit:GetChildren())do
 if obj:IsA("BasePart") and obj.Name:find("CelestialHeartEnergyRing",1,true) then
  table.insert(ring,{part=obj,cf=obj.CFrame})
 end
end
local base=heart and heart.CFrame
local swords={}
local armory=cit:FindFirstChild("NineSwordsPhysicalArmory")
if armory then
 for _,m in ipairs(armory:GetChildren())do
  if m:IsA("Model") and m.Name:find("PhysicalSword_",1,true)then
   table.insert(swords,{model=m,pivot=m:GetPivot()})
  end
 end
end
local orbs={}
local trackedOrbs=setmetatable({},{__mode="k"})
local function trackOrb(part)
 if part:IsA("BasePart") and part.Name=="MonolithSphere" and not trackedOrbs[part]then
  trackedOrbs[part]=true
  table.insert(orbs,{part=part,cf=part.CFrame})
 end
end
local sanctuaries=world:FindFirstChild("FiveRealmSanctuaries")
if sanctuaries then
 for _,part in ipairs(sanctuaries:GetDescendants())do trackOrb(part)end
 sanctuaries.DescendantAdded:Connect(trackOrb)
end
local gems={}
local trackedGems=setmetatable({},{__mode="k"})
local function trackGem(part)
 if part:IsA("BasePart") and part.Name=="3DInteractionCrystal" and not trackedGems[part]then
  trackedGems[part]=true
  table.insert(gems,{part=part,cf=part.CFrame})
 end
end
local stations=world:FindFirstChild("WorldspaceInteractionStations")
if stations then
 for _,part in ipairs(stations:GetDescendants())do trackGem(part)end
 stations.DescendantAdded:Connect(trackGem)
end
local accum=0
local t=0
RunService.Heartbeat:Connect(function(dt)
 accum+=dt
 local mode=player:GetAttribute("PerformanceMode")
 local low=mode=="Low"
 local interval=low and .23 or .09
 if accum<interval then return end
 t+=accum
 accum=0
 local camera=workspace.CurrentCamera
 if not camera then return end
 local cam=camera.CFrame.Position
 if base and (cam-base.Position).Magnitude<(low and 145 or 220) then
  local up=math.sin(t*.85)*.58
  heart.CFrame=base*CFrame.new(0,up,0)
  for _,segment in ipairs(ring)do
   if segment.part.Parent then
    segment.part.CFrame=CFrame.new(base.Position+Vector3.new(0,up,0))
      *CFrame.Angles(0,0,t*.19)
      *CFrame.new(-base.Position)
      *segment.cf
   end
  end
  if not low then
   for i,item in ipairs(swords)do
    if item.model.Parent then
     item.model:PivotTo(item.pivot*CFrame.new(0,math.sin(t*.77+i*.48)*.23,0)
       *CFrame.Angles(0,math.sin(t*.40+i*.2)*.22,0))
    end
   end
  end
 end
 for i,item in ipairs(orbs)do
  if item.part.Parent and (cam-item.cf.Position).Magnitude<(low and 100 or 170)then
   item.part.CFrame=item.cf*CFrame.new(0,math.sin(t*.64+i)*.65,0)
  end
 end
 for i,item in ipairs(gems)do
  if item.part.Parent and (cam-item.cf.Position).Magnitude<(low and 75 or 120) then
   item.part.CFrame=item.cf*CFrame.new(0,math.sin(t*1.1+i)*.3,0)
  end
 end
end)
print("[Ascension] Real 3D artifact animator ready: "..#swords.." swords; realm and kiosk artifacts track streaming on demand")