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
  table.insert(droplets,{part=item,base=item.CFrame,phase=#droplets*.44,alpha=item.Transparency,ember=item.Name=="FloatingEmberStone"})
 elseif item.Name=="VolumetricFallingWater" then
  tracked[item]=true
  local tex={}
  for _,c in ipairs(item:GetChildren())do if c:IsA("Texture") then table.insert(tex,c) end end
  table.insert(rivers,{part=item,base=item.Transparency,phase=#rivers*.72,tex=tex})
 end
end
for _,x in ipairs(scene:GetDescendants())do track(x)end
scene.DescendantAdded:Connect(track)
local lastGate=0
local inVillage=false
local parts,cfs={}, {}
local FALL=13 -- studs a droplet drops before it re-spawns
RunService.PreRender:Connect(function(dt)
 local now=os.clock()
 if now-lastGate>.25 then -- cheap region gate, 4x/sec; the motion itself runs every frame
  lastGate=now
  local character=player.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local pos=root and root.Position
  inVillage=pos~=nil and pos.Y>65 and math.abs(pos.X)<420 and pos.Z>-440 and pos.Z<340
  grade.Enabled=inVillage
  bloom.Enabled=inVillage
 end
 if not inVillage then return end
 local t=workspace:GetServerTimeNow()
 local camera=workspace.CurrentCamera
 if not camera then return end
 local cameraPos=camera.CFrame.Position
 table.clear(parts);table.clear(cfs)
 for _,item in ipairs(droplets)do
  local part=item.part
  if part.Parent and (part.Position-cameraPos).Magnitude<210 then
   if item.ember then
    -- embers drift on a lazy lissajous, no fall
    local p=item.phase
    part.CFrame=item.base*CFrame.new(math.sin(t*.5+p)*.6,math.sin(t*.8+p*1.7)*.5,math.cos(t*.43+p)*.6)
      *CFrame.Angles(t*.2+p,t*.3,0)
   else
    -- real fall: starts slow, accelerates (g), sways sideways like a drop in light air
    local life=((t*.55+item.phase*.23)%1) -- 0..1 through its fall
    local drop=FALL*life*life*(0.35+0.65*life) -- ease-in, so it gathers speed
    local sway=math.sin(t*1.3+item.phase*5)*.25*life
    part.CFrame=item.base*CFrame.new(sway,-drop,math.cos(t*1.1+item.phase*3)*.18*life)
    -- fade in / out so the wrap is invisible instead of a pop
    local fade=math.min(life/.12,(1-life)/.18,1)
    part.Transparency=1-(1-item.alpha)*math.clamp(fade,0,1)
   end
  end
 end
 for _,item in ipairs(rivers)do
  if item.part.Parent and (item.part.Position-cameraPos).Magnitude<225 then
   item.part.Transparency=math.clamp(item.base+math.sin(t*2+item.phase)*.04+math.sin(t*5.3+item.phase*2)*.02,.2,.72)
   for _,x in ipairs(item.tex)do
    x.OffsetStudsV=-(t*9+item.phase*7)%x.StudsPerTileV -- water visibly runs downward
   end
  end
 end
end)
print("[Ascension] Floating-island color grading and smooth waterfall motion ready")
