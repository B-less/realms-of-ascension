-- Grand Ascension V2: adaptive client-only volumetric energy and crystal motion.
-- Animates real 3D geometry. No screen effects, no network writes.
local RS=game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local world=workspace:WaitForChild("AscensionFull3DWorld",20)
if not world then return end
local grand=world:WaitForChild("GrandAscensionV2",20)
if not grand then return end
local objectTypes={
 True3DCelestialOrb=true,
 GiantSolidPortalHeart=true,
 FloatingTrueRealmCrown=true,
 GlowingKnowledgeSphere=true,
 ThreeDimensionalKioskHeart=true,
 PhysicalArcaneCore=true,
 SolidLuminousCrystal=true,
 GemBloom=true,
 HoveringThreeDimensionalRune=true
}
local captured=setmetatable({},{__mode="k"})
local entries={}
local portalRings={}
local nexus=grand:FindFirstChild("WorldGateNexus",true)
local portalCenter=Vector3.new(0,26.2,555)
local function track(obj)
 if not obj:IsA("BasePart") or captured[obj] then return end
 if objectTypes[obj.Name] and not obj.CanCollide then
  captured[obj]=true
  table.insert(entries,{obj=obj,base=obj.CFrame,phase=#entries*.31})
 elseif nexus and obj:IsDescendantOf(nexus) and obj.Name=="SolidRunicArchSegment" then
  captured[obj]=true
  table.insert(portalRings,{obj=obj,base=obj.CFrame})
 end
end
for _,obj in ipairs(grand:GetDescendants()) do track(obj) end
grand.DescendantAdded:Connect(track)
-- Smooth per-frame motion on a shared server-synced clock; distance-scaled stride, batched writes.
local frame=0
local parts,cfs={}, {}
RS.PreRender:Connect(function()
 frame+=1
 local camera=workspace.CurrentCamera
 if not camera then return end
 local low=player:GetAttribute("PerformanceMode")=="Low"
 local camPos=camera.CFrame.Position
 local t=workspace:GetServerTimeNow()
 table.clear(parts);table.clear(cfs)
 for i,entry in ipairs(entries) do
  local obj=entry.obj
  if obj.Parent then
   local distance=(camPos-entry.base.Position).Magnitude
   if distance<(low and 120 or 260) then
    local step=distance<70 and 1 or (distance<150 and 2 or 4)
    if (frame+i)%step==0 then
     local wave=math.sin(t*.74+entry.phase)*.6+math.sin(t*1.6+entry.phase*2)*.07
     parts[#parts+1]=obj
     cfs[#cfs+1]=entry.base*CFrame.new(0,wave,0)*CFrame.Angles(0,t*.18+entry.phase,0)
    end
   end
  end
 end
 if not low and (camPos-portalCenter).Magnitude<270 then
  local spin=t*.15+math.sin(t*.11)*.25
  local move=CFrame.new(portalCenter)*CFrame.Angles(0,0,spin)*CFrame.new(-portalCenter)
  for _,entry in ipairs(portalRings) do
   if entry.obj.Parent then
    parts[#parts+1]=entry.obj
    cfs[#cfs+1]=move*entry.base
   end
  end
 end
 if #parts>0 then workspace:BulkMoveTo(parts,cfs,Enum.BulkMoveMode.FireCFrameChanged) end
end)
print("[Ascension] Grand kingdom 3D animation ready: smooth per-frame crystals & gate")
