-- REALMS OF ASCENSION: local weather presentation
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local player=Players.LocalPlayer
local gui=Instance.new("ScreenGui")
gui.Name="RealmWeatherHUD"
gui.ResetOnSpawn=false
gui.DisplayOrder=2
gui.Parent=player:WaitForChild("PlayerGui")
local text=Instance.new("TextLabel")
text.Name="RealmSkyStatus"
text.Position=UDim2.fromOffset(13,166) -- fallback; placed between quest HUD and daily reward
text.Size=UDim2.fromOffset(168,29)
text.BackgroundColor3=Color3.fromRGB(14,27,45)
text.BackgroundTransparency=.24
text.TextColor3=Color3.fromRGB(219,232,250)
text.TextSize=12
text.Font=Enum.Font.GothamBold
text.Text="REALM SKY"
text.Parent=gui
local corner=Instance.new("UICorner")
corner.CornerRadius=UDim.new(0,8)
corner.Parent=text
local holder=Instance.new("Part")
holder.Name="LocalWeatherEmitter"
holder.Anchored=true
holder.CanCollide=false
holder.CanTouch=false
holder.CanQuery=false
holder.CastShadow=false
holder.Transparency=1
holder.Size=Vector3.new(55,1,55)
holder.Parent=Workspace
local emitter=Instance.new("ParticleEmitter")
emitter.Name="LocalRealmWeather"
emitter.Enabled=false
emitter.Rate=0
emitter.Shape=Enum.ParticleEmitterShape.Box
emitter.EmissionDirection=Enum.NormalId.Bottom
emitter.Lifetime=NumberRange.new(1.0,1.45)
emitter.Speed=NumberRange.new(18,25)
emitter.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(.9,.45),NumberSequenceKeypoint.new(1,1)})
emitter.Parent=holder
local lastWeather=nil
local function update()
 local weather=Workspace:GetAttribute("RealmWeather") or "Clear"
 local clock=tonumber(Workspace:GetAttribute("RealmTimeOfDay")) or 13
 local isLow=player:GetAttribute("PerformanceTier")=="Low"
 local exposed=player:GetAttribute("RealmHazardExposure")==true
 local danger=player:GetAttribute("RealmHazardType") or ""
 if exposed then
  text.Text=("ASHFALL EXPOSURE  %02d:%02d"):format(math.floor(clock)%24,math.floor(clock%1*60))
  text.TextColor3=Color3.fromRGB(255,206,128)
  text.BackgroundColor3=Color3.fromRGB(86,48,37)
  text.Size=UDim2.fromOffset(205,29)
 elseif danger=="LowVisibility" then
  text.Text=("LOW VISIBILITY  %02d:%02d"):format(math.floor(clock)%24,math.floor(clock%1*60))
  text.TextColor3=Color3.fromRGB(223,231,248)
  text.BackgroundColor3=Color3.fromRGB(46,61,77)
  text.Size=UDim2.fromOffset(205,29)
 else
  text.Text=("SKY  %s  %02d:%02d"):format(string.upper(weather),math.floor(clock)%24,math.floor(clock%1*60))
  text.TextColor3=Color3.fromRGB(219,232,250)
  text.BackgroundColor3=Color3.fromRGB(14,27,45)
  text.Size=UDim2.fromOffset(168,29)
 end
 if weather~=lastWeather then
  lastWeather=weather
  emitter.Enabled=false
  if weather=="Rain" then
   emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
   emitter.Orientation=Enum.ParticleOrientation.VelocityParallel -- drops align with their fall direction
   emitter.Drag=0.05
   emitter.Color=ColorSequence.new(Color3.fromRGB(147,192,255))
   emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(.6,.11),NumberSequenceKeypoint.new(1,.02)})
   emitter.Acceleration=Vector3.new(0,-16,0)
   emitter.Speed=NumberRange.new(24,34)
   emitter.Lifetime=NumberRange.new(.75,1.2)
  elseif weather=="Ash" then
   emitter.Orientation=Enum.ParticleOrientation.FacingCamera
   emitter.Texture="rbxasset://textures/particles/smoke_main.dds"
   emitter.Color=ColorSequence.new(Color3.fromRGB(130,104,95))
   emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.3),NumberSequenceKeypoint.new(.6,.47),NumberSequenceKeypoint.new(1,0)})
   emitter.Acceleration=Vector3.new(-3,-1,0)
   emitter.Speed=NumberRange.new(2,6)
   emitter.Lifetime=NumberRange.new(2,3)
  elseif weather=="Breeze" then
   emitter.Orientation=Enum.ParticleOrientation.FacingCamera
   emitter.Texture="rbxasset://textures/particles/sparkles_main.dds"
   emitter.Color=ColorSequence.new(Color3.fromRGB(156,225,141))
   emitter.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.6,.16),NumberSequenceKeypoint.new(1,0)})
   emitter.Acceleration=Vector3.new(4,1,2)
   emitter.Speed=NumberRange.new(1,3)
   emitter.Lifetime=NumberRange.new(2,3)
  end
 end
 if weather=="Rain" then emitter.Rate=isLow and 20 or 85;emitter.Enabled=true
 elseif weather=="Ash" then emitter.Rate=isLow and 4 or 18;emitter.Enabled=true
 elseif weather=="Breeze" then emitter.Rate=isLow and 3 or 9;emitter.Enabled=true
 else emitter.Rate=0;emitter.Enabled=false end
end
Workspace:GetAttributeChangedSignal("RealmWeather"):Connect(update)
Workspace:GetAttributeChangedSignal("RealmTimeOfDay"):Connect(update)
player:GetAttributeChangedSignal("PerformanceTier"):Connect(update)
player:GetAttributeChangedSignal("RealmHazardExposure"):Connect(update)
player:GetAttributeChangedSignal("RealmHazardType"):Connect(update)
-- The emitter follows the camera EVERY frame (it used to jump 5x/second, which made the rain visibly hitch),
-- and the wind gusts: rain slants and ash drifts with a slow, irregular gust instead of a constant lean.
RunService.PreRender:Connect(function()
 local camera=Workspace.CurrentCamera
 if camera then holder.CFrame=CFrame.new(camera.CFrame.Position+Vector3.new(0,22,0)) end
 if emitter.Enabled then
  local t=Workspace:GetServerTimeNow()
  local gust=math.sin(t*.35)*.6+math.sin(t*.91+1.3)*.4+math.sin(t*2.3)*.12
  if lastWeather=="Rain" then
   emitter.Acceleration=Vector3.new(gust*7,-16,gust*3)
  elseif lastWeather=="Ash" then
   emitter.Acceleration=Vector3.new(-3+gust*2.5,-1,gust)
  elseif lastWeather=="Breeze" then
   emitter.Acceleration=Vector3.new(4+gust*3,1,2+gust)
  end
 end
end)
local accum=0
RunService.Heartbeat:Connect(function(dt)
 accum+=dt
 if accum<.2 then return end
 accum=0
 local camera=Workspace.CurrentCamera
 -- Prevent the sky status from covering the health/XP HUD on compact viewports.
 local ascensionUI=player.PlayerGui:FindFirstChild("AscensionUI")
 local hud=ascensionUI and ascensionUI:FindFirstChild("PlayerHUD")
 local quests=ascensionUI and ascensionUI:FindFirstChild("QuestTracker")
 local bottom=hud and hud.AbsoluteSize.Y>0 and hud.AbsolutePosition.Y+hud.AbsoluteSize.Y+8 or 160
 if quests and quests.Visible and quests.AbsoluteSize.Y>0 then
  bottom=math.max(bottom,quests.AbsolutePosition.Y+quests.AbsoluteSize.Y+8)
 end
 bottom=math.max(160,bottom)
 local maxY=camera and math.max(75,camera.ViewportSize.Y-50) or 650
 local top=math.clamp(bottom,75,maxY)
 text.Position=UDim2.fromOffset(13,math.floor(top))
end)
update()
player:SetAttribute("RealmWeatherUIReady",true)
print("[Ascension] Dynamic realm weather UI ready")
