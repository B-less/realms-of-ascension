local Players=game:GetService("Players")
local ServerStorage=game:GetService("ServerStorage")
local Workspace=game:GetService("Workspace")
local TweenService=game:GetService("TweenService")

local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local spawnService=script.Parent:WaitForChild("RealmSpawnService")
local control=spawnService:WaitForChild("RealmSpawnControl",10)

local old=Workspace:FindFirstChild("RealmShrines")
if old then old:Destroy() end
local folder=Instance.new("Folder");folder.Name="RealmShrines";folder.Parent=Workspace

local COOLDOWN=35
local PROTECTION=3
local lastUse=setmetatable({}, {__mode="k"})
local shrines={}

local colors={
 Village=Color3.fromRGB(105,160,255),
 Wilds=Color3.fromRGB(85,230,120),
 Cave=Color3.fromRGB(180,90,255),
 Snow=Color3.fromRGB(120,220,255),
 Desert=Color3.fromRGB(255,190,70),
 Volcano=Color3.fromRGB(255,85,45),
}

local function part(parent,name,size,cf,color,mat)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=mat or Enum.Material.Slate
 p.Anchored=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent
 return p
end

local function build(realm,spawn)
 local pos=spawn.Position+spawn.CFrame.RightVector*9
 local m=Instance.new("Model");m.Name="Shrine_"..realm;m:SetAttribute("Realm",realm)
 local color=colors[realm] or Color3.fromRGB(130,170,255)
 local base=part(m,"Base",Vector3.new(7,.8,7),CFrame.new(pos+Vector3.new(0,.4,0)),Color3.fromRGB(65,70,82),Enum.Material.Slate)
 local step=part(m,"Step",Vector3.new(5.5,.5,5.5),CFrame.new(pos+Vector3.new(0,1.05,0)),Color3.fromRGB(90,95,110),Enum.Material.Marble)
 local pillar=part(m,"Pillar",Vector3.new(1.4,5,1.4),CFrame.new(pos+Vector3.new(0,3.8,0)),Color3.fromRGB(75,80,100),Enum.Material.Marble)
 local orb=part(m,"Orb",Vector3.new(2.2,2.2,2.2),CFrame.new(pos+Vector3.new(0,7.2,0)),color,Enum.Material.Neon)
 orb.Shape=Enum.PartType.Ball;orb.CanCollide=false
 local ring=part(m,"Ring",Vector3.new(.35,4.3,4.3),CFrame.new(pos+Vector3.new(0,7.2,0))*CFrame.Angles(0,0,math.pi/2),color,Enum.Material.Neon)
 ring.Shape=Enum.PartType.Cylinder;ring.CanCollide=false;ring.Transparency=.25
 local light=Instance.new("PointLight");light.Color=color;light.Range=18;light.Brightness=1.8;light.Parent=orb
 local prompt=Instance.new("ProximityPrompt")
 prompt.ActionText="Rest & Bind";prompt.ObjectText=realm.." Shrine";prompt.HoldDuration=.65;prompt.MaxActivationDistance=12;prompt.RequiresLineOfSight=false;prompt.Parent=base
 local bb=Instance.new("BillboardGui");bb.Size=UDim2.fromOffset(180,34);bb.StudsOffset=Vector3.new(0,9,0);bb.MaxDistance=65;bb.AlwaysOnTop=true;bb.Parent=orb
 local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1;label.Text=realm:upper().." SHRINE";label.Font=Enum.Font.GothamBlack;label.TextSize=15;label.TextColor3=color;label.TextStrokeTransparency=.35;label.Parent=bb
 m.PrimaryPart=base;m.Parent=folder
 local s={model=m,realm=realm,spawn=spawn,orb=orb,ring=ring,light=light,prompt=prompt}
 table.insert(shrines,s)
 return s
end

local function pulse(s)
 local osz=s.orb.Size;local rsz=s.ring.Size
 TweenService:Create(s.orb,TweenInfo.new(.22,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Size=osz*1.45}):Play()
 TweenService:Create(s.ring,TweenInfo.new(.3),{Size=Vector3.new(rsz.X,rsz.Y*1.35,rsz.Z*1.35),Transparency=.05}):Play()
 s.light.Brightness=4
 task.delay(.45,function()
  if not s.model.Parent then return end
  TweenService:Create(s.orb,TweenInfo.new(.35),{Size=osz}):Play()
  TweenService:Create(s.ring,TweenInfo.new(.35),{Size=rsz,Transparency=.25}):Play()
  s.light.Brightness=1.8
 end)
end

local function activate(player,s,ignoreCooldown)
 local now=os.clock()
 local prev=lastUse[player] or -math.huge
 if not ignoreCooldown and now-prev<COOLDOWN then
  PDS.Notify(player,("Shrine recharging: %ds"):format(math.ceil(COOLDOWN-(now-prev))))
  return false,"cooldown"
 end
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not hum or not root or hum.Health<=0 then return false,"not-ready" end
 if (root.Position-s.model.PrimaryPart.Position).Magnitude>16 and not ignoreCooldown then return false,"too-far" end
 lastUse[player]=now
 hum.Health=hum.MaxHealth
 if control then control:Invoke("SetRealm",player,s.realm) else player:SetAttribute("RespawnRealm",s.realm) end
 player:SetAttribute("LastShrine",s.realm)
 player:SetAttribute("ShrineProtectionUntil",Workspace:GetServerTimeNow()+PROTECTION)
 local ff=char:FindFirstChild("ShrineProtection")
 if ff then ff:Destroy() end
 ff=Instance.new("ForceField");ff.Name="ShrineProtection";ff.Visible=true;ff.Parent=char
 task.delay(PROTECTION,function()if ff and ff.Parent then ff:Destroy() end end)
 pulse(s)
 PDS.Notify(player,("%s Shrine bound. Health restored; respawn checkpoint updated."):format(s.realm))
 return true,s.realm
end

local spawns=Workspace:WaitForChild("RealmSpawns")
for _,realm in ipairs({"Village","Wilds","Cave","Snow","Desert","Volcano"}) do
 local candidates={}
 for _,x in ipairs(spawns:GetChildren()) do if x:IsA("SpawnLocation") and x:GetAttribute("Realm")==realm then table.insert(candidates,x) end end
 table.sort(candidates,function(a,b)return (a:GetAttribute("SpawnIndex") or 0)<(b:GetAttribute("SpawnIndex") or 0)end)
 if candidates[1] then
  local s=build(realm,candidates[1])
  s.prompt.Triggered:Connect(function(player)activate(player,s,false)end)
 end
end

local test=ServerStorage:FindFirstChild("ShrineTestActivate")
if test then test:Destroy() end
test=Instance.new("BindableFunction");test.Name="ShrineTestActivate";test.Parent=ServerStorage
test.OnInvoke=function(player,index)
 local s=shrines[index or 1];if not s then return false,"missing" end
 if player.Character then player.Character:PivotTo(s.model.PrimaryPart.CFrame+Vector3.new(0,4,6)) end
 task.wait(.1)
 return activate(player,s,true)
end

Players.PlayerRemoving:Connect(function(p)lastUse[p]=nil end)
Workspace:SetAttribute("ShrineSystemReady",true)
Workspace:SetAttribute("ShrineCount",#shrines)
print("[Ascension] Realm shrine checkpoints ready:",#shrines)
