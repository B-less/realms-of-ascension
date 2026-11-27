-- Colorful floating-island biome: local-only color grade and physical waterfall motion.
-- Never changes other realms' global lighting, no player data or physics writes.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local player=Players.LocalPlayer
local village=workspace:WaitForChild("AscensionRedesign",30):WaitForChild("AscensionVillage",30)
local scene=village:WaitForChild("ReferenceArchipelagoV1",30)
if not scene then return end
local grade=Instance.new("ColorCorrectionEffect")
grade.Name="VillageArchipelagoLocalColor"
grade.Saturation=.28;grade.Contrast=.06;grade.Brightness=.06
grade.TintColor=Color3.fromRGB(255,252,240)
grade.Enabled=false;grade.Parent=Lighting
local bloom=Instance.new("BloomEffect")
bloom.Name="VillageArchipelagoLocalBloom"
bloom.Intensity=.14;bloom.Threshold=1.65;bloom.Size=25
bloom.Enabled=false;bloom.Parent=Lighting
local droplets={}
local rivers={}
local tracked=setmetatable({},{__mode="k"})
local function track(item)
 if not item:IsA("BasePart") or tracked[item] then return end
 if item.Name=="SuspendedWaterDroplet" or item.Name=="FloatingEmberStone" then
  tracked[item]=true
  table.insert(droplets,{part=item,base=item.CFrame,phase=#droplets*.44})
 elseif item.Name=="VolumetricFallingWater" then
  tracked[item]=true
  table.insert(rivers,{part=item,base=item.Transparency,phase=#rivers*.72})
 end
end
for _,x in ipairs(scene:GetDescendants())do track(x)end
scene.DescendantAdded:Connect(track)
local elapsed=0
local current=0
RunService.Heartbeat:Connect(function(dt)
 elapsed+=dt
 local interval=player:GetAttribute("PerformanceMode")=="Low" and .32 or .13
 if elapsed<interval then return end
 current+=elapsed
 elapsed=0
 local character=player.Character
 local root=character and character:FindFirstChild("HumanoidRootPart")
 local pos=root and root.Position
 local inVillage=pos and pos.Y>65 and math.abs(pos.X)<420 and pos.Z>-440 and pos.Z<340 or false
 grade.Enabled=inVillage
 bloom.Enabled=inVillage
 if not inVillage then return end
 local camera=workspace.CurrentCamera
 local cameraPos=camera and camera.CFrame.Position or pos
 for _,item in ipairs(droplets)do
  local part=item.part
  if part.Parent and (part.Position-cameraPos).Magnitude<210 then
   local speed=7.5
   local falling=(current*speed+item.phase*3)%13
   part.CFrame=item.base*CFrame.new(0,-falling,0)
  end
 end
 for _,item in ipairs(rivers)do
  if item.part.Parent and (item.part.Position-cameraPos).Magnitude<225 then
   item.part.Transparency=math.clamp(item.base+math.sin(current*2+item.phase)*.055,.2,.72)
  end
 end
end)
print("[Ascension] Floating-island color grading and true 3D waterfall motion ready")