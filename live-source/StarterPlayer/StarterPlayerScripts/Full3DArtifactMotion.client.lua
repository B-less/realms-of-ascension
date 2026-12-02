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
-- Smooth, frame-rate independent motion. Every object is driven by one shared server-synced clock
-- (so all players see the same bob), updated EVERY render frame when near the camera and at
-- a distance-scaled stride when far. Writes are batched with BulkMoveTo.
local TAU=math.pi*2
local frame=0
local parts,cfs={}, {}
local function put(part,cf)
 local n=#parts+1
 parts[n]=part
 cfs[n]=cf
end
local function stride(dist,near,mid)
 if dist<near then return 1 end
 if dist<mid then return 2 end
 return 4
end
RunService.PreRender:Connect(function()
 frame+=1
 local camera=workspace.CurrentCamera
 if not camera then return end
 local low=player:GetAttribute("PerformanceMode")=="Low"
 local cam=camera.CFrame.Position
 local t=workspace:GetServerTimeNow()
 table.clear(parts);table.clear(cfs)
 if base and (cam-base.Position).Magnitude<(low and 145 or 220) then
  -- the heart breathes: slow lift with a gentle second harmonic and a tiny precession
  local up=math.sin(t*.85)*.5+math.sin(t*1.7+.6)*.08
  local tilt=CFrame.Angles(math.sin(t*.31)*.012,0,math.sin(t*.23+1.1)*.012)
  local c=base*CFrame.new(0,up,0)*tilt
  put(heart,c)
  local pivot=base.Position+Vector3.new(0,up,0)
  -- ring spins with a slow speed drift so it never looks like a constant-rate loop
  local spin=t*.19+math.sin(t*.13)*.35
  local rot=CFrame.new(pivot)*CFrame.Angles(0,0,spin)*CFrame.new(-base.Position)
  for _,segment in ipairs(ring)do
   if segment.part.Parent then put(segment.part,rot*segment.cf) end
  end
  if not low then
   for i,item in ipairs(swords)do
    if item.model.Parent then
     -- hanging blades sway like weights on a thread: bob + damped-looking roll and yaw
     local ph=i*.48
     item.model:PivotTo(item.pivot*CFrame.new(0,math.sin(t*.77+ph)*.23+math.sin(t*1.9+ph)*.03,0)
       *CFrame.Angles(math.sin(t*.52+ph)*.025,math.sin(t*.40+i*.2)*.22,math.sin(t*.61+ph*1.3)*.03))
    end
   end
  end
 end
 for i,item in ipairs(orbs)do
  local part=item.part
  if part.Parent then
   local d=(cam-item.cf.Position).Magnitude
   if d<(low and 100 or 170) and (frame+i)%stride(d,60,110)==0 then
    put(part,item.cf*CFrame.new(0,math.sin(t*.64+i)*.65,0)*CFrame.Angles(0,t*.12+i,0))
   end
  end
 end
 for i,item in ipairs(gems)do
  local part=item.part
  if part.Parent then
   local d=(cam-item.cf.Position).Magnitude
   if d<(low and 75 or 120) and (frame+i)%stride(d,45,80)==0 then
    put(part,item.cf*CFrame.new(0,math.sin(t*1.1+i)*.3,0)*CFrame.Angles(0,t*.5+i,0))
   end
  end
 end
 if #parts>0 then workspace:BulkMoveTo(parts,cfs,Enum.BulkMoveMode.FireCFrameChanged) end
end)
print("[Ascension] Real 3D artifact animator ready: "..#swords.." swords (smooth per-frame, server-synced)")
