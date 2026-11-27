local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local SoundService=game:GetService("SoundService")
local TweenService=game:GetService("TweenService")

local player=Players.LocalPlayer
local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local Remotes=ReplicatedStorage:WaitForChild("Remotes")

local function group(name)
 local g=SoundService:FindFirstChild(name)
 if not g then g=Instance.new("SoundGroup");g.Name=name;g.Parent=SoundService end
 return g
end
local ambienceGroup=group("AscensionAmbience")
local musicGroup=group("AscensionMusic")
local eventGroup=group("AscensionEvent")
local settings={Master=1,Effects=1,Ambience=0}

local function applyVolumes()
 ambienceGroup.Volume=math.clamp((settings.Master or 1)*(settings.Ambience or 0),0,1)
 musicGroup.Volume=math.clamp((settings.Master or 1)*(settings.Ambience or 0),0,1)
 eventGroup.Volume=math.clamp((settings.Master or 1)*(settings.Effects or 1),0,1)
end
applyVolumes()

local dataUpdate=Remotes:FindFirstChild("DataUpdate")
if dataUpdate then
 dataUpdate.OnClientEvent:Connect(function(payload)
  if type(payload)=="table" and type(payload.Settings)=="table" then
   local s=payload.Settings
   settings.Master=tonumber(s.Master) or settings.Master
   settings.Effects=tonumber(s.Effects) or settings.Effects
   settings.Ambience=tonumber(s.Ambience) or settings.Ambience
   applyVolumes()
  end
 end)
end

task.wait(1.5)
local ambience=SoundService:FindFirstChild("AmbienceLoop")
if not ambience then
 ambience=Instance.new("Sound")
 ambience.Name="AmbienceLoop"
 ambience.SoundId="rbxasset://sounds/bass.wav"
 ambience.Looped=true
 ambience.Parent=SoundService
end
ambience.SoundGroup=ambienceGroup
ambience.Volume=0.18
if not ambience.IsPlaying then ambience:Play() end

local eq=ambience:FindFirstChild("AscensionZoneEQ")
if not eq then eq=Instance.new("EqualizerSoundEffect");eq.Name="AscensionZoneEQ";eq.Parent=ambience end

local musicA=Instance.new("Sound");musicA.Name="ZoneMusicA";musicA.Looped=true;musicA.Volume=0;musicA.SoundGroup=musicGroup;musicA.Parent=SoundService
local musicB=Instance.new("Sound");musicB.Name="ZoneMusicB";musicB.Looped=true;musicB.Volume=0;musicB.SoundGroup=musicGroup;musicB.Parent=SoundService
local front=musicA

local profiles={
 Village={speed=.86,low=1,mid=-2,high=-4},
 Wilds={speed=.94,low=0,mid=1,high=-1},
 Cave={speed=.66,low=4,mid=-4,high=-10},
 Snow={speed=1.04,low=-4,mid=1,high=3},
 Desert={speed=.78,low=2,mid=-1,high=-5},
 Volcano={speed=.58,low=6,mid=-3,high=-8},
}

local currentZone="Village"
local eventActive=false
local function zoneOf(pos)
 for _,z in ipairs(Config.Zones or {}) do
  local half=(z.Size or 1140)/2+80
  if math.abs(pos.X-z.Center.X)<=half and math.abs(pos.Z-z.Center.Z)<=half then return z.Id end
 end
 return "Village"
end

local musicToken=0
local function crossfadeMusic(zone)
 musicToken+=1;local token=musicToken
 local id=Config.ZoneMusic and Config.ZoneMusic[zone] or ""
 local old=front
 local new=(front==musicA) and musicB or musicA
 if id=="" then
  TweenService:Create(old,TweenInfo.new(.8),{Volume=0}):Play()
  task.delay(.9,function()if token==musicToken then old:Stop();old.SoundId="" end end)
  player:SetAttribute("MusicConfigured",false)
  return
 end
 player:SetAttribute("MusicConfigured",true)
 if new.SoundId~=id then new:Stop();new.SoundId=id end
 new.Volume=0
 local ok=pcall(function()new:Play()end)
 if not ok then return end
 front=new
 TweenService:Create(old,TweenInfo.new(1.5),{Volume=0}):Play()
 TweenService:Create(new,TweenInfo.new(1.5),{Volume=eventActive and .18 or .34}):Play()
 task.delay(1.6,function()if token==musicToken and old~=front then old:Stop() end end)
end

local function applyZone(zone)
 currentZone=zone
 local p=profiles[zone] or profiles.Village
 TweenService:Create(ambience,TweenInfo.new(1.2),{PlaybackSpeed=p.speed,Volume=eventActive and .24 or .18}):Play()
 TweenService:Create(eq,TweenInfo.new(1.2),{LowGain=p.low,MidGain=p.mid,HighGain=p.high}):Play()
 player:SetAttribute("AudioZone",zone)
 crossfadeMusic(zone)
end

local stinger=Instance.new("Sound")
stinger.Name="WorldEventStinger"
stinger.SoundId="rbxasset://sounds/electronicpingshort.wav"
stinger.Volume=.65
stinger.SoundGroup=eventGroup
stinger.Parent=SoundService

local world=Remotes:FindFirstChild("WorldEventData")
if world then
 world.OnClientEvent:Connect(function(p)
  if type(p)~="table" then return end
  if p.Active and not eventActive then
   eventActive=true
   stinger.PlaybackSpeed=.72
   stinger:Play()
   player:SetAttribute("AudioEventStingers",(player:GetAttribute("AudioEventStingers") or 0)+1)
   TweenService:Create(ambience,TweenInfo.new(.5),{Volume=.24}):Play()
   if front.IsPlaying then TweenService:Create(front,TweenInfo.new(.5),{Volume=.18}):Play() end
  elseif not p.Active and eventActive then
   eventActive=false
   stinger.PlaybackSpeed=1.1
   stinger:Play()
   player:SetAttribute("AudioEventStingers",(player:GetAttribute("AudioEventStingers") or 0)+1)
   TweenService:Create(ambience,TweenInfo.new(1),{Volume=.18}):Play()
   if front.IsPlaying then TweenService:Create(front,TweenInfo.new(1),{Volume=.34}):Play() end
  end
 end)
end

applyZone("Village")
player:SetAttribute("AudioReady",true)
task.spawn(function()
 while true do
  task.wait(1)
  local hrp=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  if hrp then
   local z=zoneOf(hrp.Position)
   if z~=currentZone then applyZone(z) end
  end
 end
end)
print("[Ascension] Audio director ready")
