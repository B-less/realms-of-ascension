local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Lighting=game:GetService("Lighting")

local player=Players.LocalPlayer
local originals=setmetatable({}, {__mode="k"})
local low=false
local lowWindows,highWindows=0,0

local function remember(obj)
 if originals[obj] then return end
 if obj:IsA("ParticleEmitter") then
  originals[obj]={kind="ParticleEmitter",rate=obj.Rate,enabled=obj.Enabled}
 elseif obj:IsA("Trail") or obj:IsA("Beam") then
  originals[obj]={kind="Toggle",enabled=obj.Enabled}
 elseif obj:IsA("BloomEffect") or obj:IsA("BlurEffect") or obj:IsA("DepthOfFieldEffect") or obj:IsA("SunRaysEffect") then
  originals[obj]={kind="Toggle",enabled=obj.Enabled}
 end
end

local function apply(obj)
 remember(obj)
 local o=originals[obj]
 if not o then return end
 if low then
  if o.kind=="ParticleEmitter" then
   obj.Rate=math.max(0,math.floor(o.rate*0.45))
  elseif o.kind=="Toggle" then
   obj.Enabled=false
  end
 else
  if o.kind=="ParticleEmitter" then
   obj.Rate=o.rate
   obj.Enabled=o.enabled
  elseif o.kind=="Toggle" then
   obj.Enabled=o.enabled
  end
 end
end

for _,obj in ipairs(game:GetDescendants()) do apply(obj) end
game.DescendantAdded:Connect(function(obj)
 if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("PostEffect") then
  task.defer(apply,obj)
 end
end)

local function setLow(value)
 if low==value then return end
 low=value
 for obj in pairs(originals) do
  if obj.Parent then apply(obj) else originals[obj]=nil end
 end
 player:SetAttribute("PerformanceTier",low and "Low" or "Full")
end

-- Auto is the default. Low and Full override the adaptive FPS controller.
-- F6 cycles modes on desktop; touchscreen users can set PerformanceMode from settings.
local modes = {"Auto", "Low", "Full"}
local UserInputService = game:GetService("UserInputService")
if not table.find(modes, player:GetAttribute("PerformanceMode")) then
 player:SetAttribute("PerformanceMode", "Auto")
end
local function applyMode()
 local mode = player:GetAttribute("PerformanceMode")
 if mode == "Low" then setLow(true)
 elseif mode == "Full" then setLow(false) end
end
player:GetAttributeChangedSignal("PerformanceMode"):Connect(applyMode)
UserInputService.InputBegan:Connect(function(input, processed)
 if processed or input.KeyCode ~= Enum.KeyCode.F6 then return end
 local current = table.find(modes,player:GetAttribute("PerformanceMode")) or 1
 local nextMode = modes[current % #modes + 1]
 player:SetAttribute("PerformanceMode",nextMode)
 pcall(function()
  game:GetService("StarterGui"):SetCore("SendNotification",{Title="Graphics quality",Text=nextMode,Duration=2})
 end)
end)
player:SetAttribute("PerformanceTier","Full")
applyMode()
local frames,elapsed=0,0
RunService.RenderStepped:Connect(function(dt)
 frames+=1
 elapsed+=dt
 if elapsed<4 then return end
 local fps=frames/elapsed
 player:SetAttribute("ClientFPS",math.floor(fps+0.5))
 frames,elapsed=0,0
 if player:GetAttribute("PerformanceMode") ~= "Auto" then
  lowWindows,highWindows=0,0
  return
 end
 if fps<30 then
  lowWindows+=1
  highWindows=0
  if lowWindows>=2 then setLow(true) end
 elseif fps>48 then
  highWindows+=1
  lowWindows=0
  if highWindows>=3 then setLow(false) end
 else
  lowWindows=0
  highWindows=0
 end
end)
print("[Ascension] Adaptive performance controller ready")
