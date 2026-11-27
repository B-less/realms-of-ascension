-- REALMS OF ASCENSION dynamic weather + day/night (stage 15 foundation)
-- No combat damage, loot, hazards, datastore edits or client-supplied weather.
local Lighting=game:GetService("Lighting")
local Workspace=game:GetService("Workspace")
local Terrain=Workspace:FindFirstChildOfClass("Terrain")
local RunService=game:GetService("RunService")
local weatherTypes={"Clear","Breeze","Rain","Fog","Clear","Breeze","Rain","Ash"}
local secondsPerDay=20*60
local secondsPerWeather=180
local start=os.clock()
local baseTime=13.5
local atmosphere=Lighting:FindFirstChildOfClass("Atmosphere")
if not atmosphere then
 atmosphere=Instance.new("Atmosphere")
 atmosphere.Name="AscensionWeatherAtmosphere"
 atmosphere.Density=.24
 atmosphere.Offset=.1
 atmosphere.Haze=1.2
 atmosphere.Color=Color3.fromRGB(199,218,255)
 atmosphere.Parent=Lighting
end
local defaultDensity=atmosphere.Density
local defaultHaze=atmosphere.Haze
local defaultColor=atmosphere.Color
local clouds=Terrain and Terrain:FindFirstChildOfClass("Clouds")
if not clouds and Terrain then
 clouds=Instance.new("Clouds")
 clouds.Name="AscensionDynamicClouds"
 clouds.Cover=.4
 clouds.Density=.35
 clouds.Parent=Terrain
end
local phase=-1
local current="Clear"
local function targets(weather)
 if weather=="Rain" then return math.max(defaultDensity,.32),math.max(defaultHaze,1.8),Color3.fromRGB(177,197,230),.78
 elseif weather=="Fog" then return math.max(defaultDensity,.48),math.max(defaultHaze,3.6),Color3.fromRGB(185,201,216),.7
 elseif weather=="Ash" then return math.max(defaultDensity,.35),math.max(defaultHaze,2.4),Color3.fromRGB(206,181,169),.64
 elseif weather=="Breeze" then return math.max(defaultDensity,.25),defaultHaze,defaultColor,.40
 else return defaultDensity,defaultHaze,defaultColor,.25 end
end
local function tick()
 local age=os.clock()-start
 local worldTime=(baseTime+24*(age/secondsPerDay))%24
 Lighting.ClockTime=worldTime
 local day=worldTime>=6 and worldTime<18
 Workspace:SetAttribute("RealmTimeOfDay",worldTime)
 Workspace:SetAttribute("RealmDayPhase",day and "Day" or "Night")
 local period=math.floor(os.time()/secondsPerWeather)
 if period~=phase then
  phase=period
  current=weatherTypes[(period%#weatherTypes)+1]
  Workspace:SetAttribute("RealmWeather",current)
  Workspace:SetAttribute("RealmWeatherEnds",math.ceil((period+1)*secondsPerWeather))
 end
 local density,haze,color,cover=targets(current)
 local alpha=.09
 atmosphere.Density+=(density-atmosphere.Density)*alpha
 atmosphere.Haze+=(haze-atmosphere.Haze)*alpha
 atmosphere.Color=atmosphere.Color:Lerp(color,alpha)
 if clouds then clouds.Cover+=(cover-clouds.Cover)*alpha end
end
tick()
while true do
 task.wait(1)
 tick()
end
