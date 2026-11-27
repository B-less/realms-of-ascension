local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")

local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local Security=require(script.Parent:WaitForChild("SecurityService"))

local AUTO_FIRST_DELAY=120
local AUTO_INTERVAL=600
local EVENT_DURATION=300

local folder=ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
 local r=folder:FindFirstChild(name)
 if not r then r=Instance.new("RemoteEvent");r.Name=name;r.Parent=folder end
 return r
end
local DataRemote=remote("WorldEventData")
local ActionRemote=remote("WorldEventAction")

local active=nil
local nextAuto=os.clock()+AUTO_FIRST_DELAY

local function enemyPools()
 local normal,boss={},{}
 for id,def in pairs(Config.Enemies) do
  if def.Boss then table.insert(boss,id) else table.insert(normal,id) end
 end
 table.sort(normal);table.sort(boss)
 return normal,boss
end

local function groundNear(center,index,total)
 local angle=(index/math.max(total,1))*math.pi*2+math.random()*0.35
 local dist=18+math.random()*18
 local x=center.X+math.cos(angle)*dist
 local z=center.Z+math.sin(angle)*dist
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 local ignore={}
 if workspace:FindFirstChild("Enemies") then table.insert(ignore,workspace.Enemies) end
 for _,p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ignore,p.Character) end end
 params.FilterDescendantsInstances=ignore
 local hit=workspace:Raycast(Vector3.new(x,center.Y+150,z),Vector3.new(0,-300,0),params)
 return hit and hit.Position or Vector3.new(x,center.Y,z)
end

local function liveCenter()
 local positions={}
 for _,p in ipairs(Players:GetPlayers()) do
  local h=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
  if h then table.insert(positions,h.Position) end
 end
 if #positions==0 then
  local spawn=workspace:FindFirstChildWhichIsA("SpawnLocation",true)
  return spawn and spawn.Position or Vector3.zero
 end
 local sum=Vector3.zero for _,p in ipairs(positions) do sum+=p end
 return sum/#positions
end

local function payload()
 if not active then
  return {Active=false,NextIn=math.max(0,math.floor(nextAuto-os.clock())),Studio=RunService:IsStudio()}
 end
 local remaining=math.max(0,math.floor(active.endsAt-os.clock()))
 local top={}
 for uid,kills in pairs(active.participants) do
  local p=Players:GetPlayerByUserId(uid)
  table.insert(top,{UserId=uid,Name=p and p.DisplayName or tostring(uid),Kills=kills})
 end
 table.sort(top,function(a,b)return a.Kills>b.Kills end)
 return {Active=true,Id=active.id,Kind=active.kind,Title=active.title,Description=active.description,Kills=active.kills,Target=active.target,Remaining=remaining,Participants=top,EnemyType=active.enemyType}
end

local function broadcast()
 local p=payload()
 DataRemote:FireAllClients(p)
 for _,plr in ipairs(Players:GetPlayers()) do
  plr:SetAttribute("WorldEventActive",p.Active)
  plr:SetAttribute("WorldEventTitle",p.Active and p.Title or nil)
  plr:SetAttribute("WorldEventKills",p.Active and (active.participants[plr.UserId] or 0) or nil)
 end
end

local function cleanupModels(event)
 for model in pairs(event.models) do
  if model and model.Parent and model:GetAttribute("WorldEventId")==event.id then model:Destroy() end
 end
end

local function finish(success,reason)
 local event=active
 if not event then return end
 active=nil
 cleanupModels(event)
 if success then
  for uid,kills in pairs(event.participants) do
   local player=Players:GetPlayerByUserId(uid)
   if player and player.Parent and kills>0 and PDS.Get(player) then
    local xp=250+kills*50
    local gold=400+kills*75
    PDS.AddXP(player,xp)
    PDS.AddGold(player,gold)
    player:SetAttribute("WorldEventWins",(player:GetAttribute("WorldEventWins") or 0)+1)
    player:SetAttribute("WorldEventRewardGold",gold)
    local gx=ServerStorage:FindFirstChild("GuildAddXP")
    if gx and gx:IsA("BindableEvent") then gx:Fire(player,100+kills*25) end
    PDS.Notify(player,("World event complete! +%d XP, +%d gold"):format(xp,gold))
   end
  end
 end
 nextAuto=os.clock()+AUTO_INTERVAL
 DataRemote:FireAllClients({Active=false,Completed=success,Message=reason or (success and "World event complete!" or "World event ended."),NextIn=AUTO_INTERVAL,Studio=RunService:IsStudio()})
 for _,p in ipairs(Players:GetPlayers()) do
  p:SetAttribute("WorldEventActive",nil);p:SetAttribute("WorldEventTitle",nil);p:SetAttribute("WorldEventKills",nil)
 end
end

local function onEnemyDeath(event,model)
 if active~=event or event.finished[model] then return end
 event.finished[model]=true
 event.models[model]=nil
 event.kills+=1
 local uid=tonumber(model:GetAttribute("LastAttacker"))
 if uid then
  event.participants[uid]=(event.participants[uid] or 0)+1
  local p=Players:GetPlayerByUserId(uid)
  if p then p:SetAttribute("WorldEventKills",event.participants[uid]) end
 end
 broadcast()
 if event.kills>=event.target then finish(true,event.title.." defeated!") end
end

local function startEvent(kind,targetOverride)
 if active or #Players:GetPlayers()==0 then return false end
 local spawnFn=ServerStorage:FindFirstChild("SpawnEnemyFn") or ServerStorage:WaitForChild("SpawnEnemyFn",15)
 if not spawnFn then warn("World event could not start: SpawnEnemyFn missing");return false end
 local normal,boss=enemyPools()
 if #normal==0 then return false end
 local useBoss=kind=="Boss" and #boss>0
 local isCalamity=kind=="Calamity" and workspace:GetAttribute("RealmWeather")=="Ash"
 local enemyType=useBoss and boss[math.random(1,#boss)] or normal[math.random(1,#normal)]
 local target=targetOverride or (useBoss and 1 or 8)
 local id=HttpService:GenerateGUID(false)
 local event={id=id,kind=isCalamity and "Ashfall Calamity" or useBoss and "Boss Hunt" or "Invasion",title=isCalamity and ("ASHFALL INCURSION: "..(Config.EnemyDisplayNames[enemyType] or enemyType)) or useBoss and ("BOSS HUNT: "..(Config.EnemyDisplayNames[enemyType] or enemyType)) or ("INVASION: "..(Config.EnemyDisplayNames[enemyType] or enemyType)),description=isCalamity and "Ash-choked raiders have entered the realm! Shelter in the hub or repel the incursion." or useBoss and "A powerful boss has appeared. Defeat it before time runs out!" or "Hostile forces are attacking. Defeat the invasion wave!",enemyType=enemyType,target=target,kills=0,participants={},models={},finished={},endsAt=os.clock()+EVENT_DURATION}
 active=event
 local center=liveCenter()
 for i=1,target do
  local ground=groundNear(center,i,target)
  local model=spawnFn:Invoke(enemyType,ground)
  if model then
   model:SetAttribute("WorldEventId",id);model:SetAttribute("WorldEvent",true)
   event.models[model]=true
   local hum=model:FindFirstChildOfClass("Humanoid")
   if hum then hum.Died:Connect(function()onEnemyDeath(event,model)end) end
  end
 end
 local actual=0 for _ in pairs(event.models) do actual+=1 end
 if actual==0 then active=nil;return false end
 event.target=actual
 broadcast()
 return true
end

ActionRemote.OnServerEvent:Connect(function(player,action,a)
 if not Security.Allow(player,"WorldEventAction",6,4) then return end
 if action=="Refresh" then DataRemote:FireClient(player,payload())
 elseif action=="StudioStart" and RunService:IsStudio() then
  local target=math.clamp(math.floor(tonumber(a) or 3),1,10)
  startEvent("Invasion",target)
 elseif action=="StudioBoss" and RunService:IsStudio() then startEvent("Boss",1)
 elseif action=="StudioCalamity" and RunService:IsStudio() and workspace:GetAttribute("NoSave")==true and workspace:GetAttribute("RealmWeather")=="Ash" then startEvent("Calamity",3)
 elseif action=="StudioStop" and RunService:IsStudio() then finish(false,"Studio world event stopped.")
 end
end)

Players.PlayerAdded:Connect(function(p)task.delay(2,function()if p.Parent then DataRemote:FireClient(p,payload())end end)end)

task.spawn(function()
 while true do
  task.wait(1)
  if active then
   if os.clock()>=active.endsAt then
    finish(false,"The world event timed out.")
   else
    broadcast()
   end
  elseif os.clock()>=nextAuto and #Players:GetPlayers()>0 then
   if workspace:GetAttribute("RealmWeather")=="Ash" then
    startEvent("Calamity")
   else
    startEvent(math.random()<0.25 and "Boss" or "Invasion")
   end
   if not active then nextAuto=os.clock()+60 end
  end
 end
end)

print("[Ascension] World event service ready")
