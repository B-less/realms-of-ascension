-- REALMS OF ASCENSION: interconnected progression expansion (server authoritative).
-- Original systems remain in charge of ordinary combat, quests, mounts and data saving.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local Debris=game:GetService("Debris")
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local Config=require(RS:WaitForChild("GameConfig"))
local Mastery=require(RS:WaitForChild("WeaponMasteryRules"))
local Security=require(script.Parent:WaitForChild("SecurityService"))
local remotes=RS:WaitForChild("Remotes")
local function remote(name)
 local existing=remotes:FindFirstChild(name)
 if existing then assert(existing:IsA("RemoteEvent"),"Remote type mismatch: "..name);return existing end
 local obj=Instance.new("RemoteEvent");obj.Name=name;obj.Parent=remotes
 return obj
end
local Action=remote("ExpeditionAction")
local State=remote("ExpeditionState")
local Fx=remote("ExpeditionFx")
local lastRequest=setmetatable({},{__mode="k"})
local lastSpecial=setmetatable({},{__mode="k"})
local lastAirstep=setmetatable({},{__mode="k"})
local scheduled=setmetatable({},{__mode="k"})
local tracked=setmetatable({},{__mode="k"})
local FREE_TIERS={{Score=15,Gold=60,Name="Scout Tribute"},{Score=45,Gold=140,Name="Realm Vanguard"}}
local function whole(value,limit)
 local n=tonumber(value)
 if not n or n~=n or n==math.huge or n==-math.huge then return 0 end
 return math.clamp(math.floor(n),0,limit or 100000)
end
local function ensure(d)
 d.Resources=type(d.Resources)=="table" and d.Resources or {}
 d.Achievements=type(d.Achievements)=="table" and d.Achievements or {}
 d.Reputation=type(d.Reputation)=="table" and d.Reputation or {}
 d.Story=type(d.Story)=="table" and d.Story or {}
 d.Story.Completed=type(d.Story.Completed)=="table" and d.Story.Completed or {}
 d.Story.Discoveries=type(d.Story.Discoveries)=="table" and d.Story.Discoveries or {}
 d.Story.BossFlags=type(d.Story.BossFlags)=="table" and d.Story.BossFlags or {}
 d.Season=type(d.Season)=="table" and d.Season or {}
 d.Season.Expedition=type(d.Season.Expedition)=="table" and d.Season.Expedition or {}
 local week=math.floor(os.time()/604800)
 if d.Season.Expedition.Week~=week then
  d.Season.Expedition={Week=week,Score=0,Claims={}}
 end
 d.Season.Expedition.Score=whole(d.Season.Expedition.Score,100)
 d.Season.Expedition.Claims=type(d.Season.Expedition.Claims)=="table" and d.Season.Expedition.Claims or {}
 return d
end
local function addResource(d,id,amount)
 d.Resources[id]=math.clamp(whole(d.Resources[id],9999)+amount,0,9999)
end
local function send(player)
 local d=PDS.Get(player)
 if not d or not player.Parent then return end
 ensure(d)
 local weapons={}
 for id,owned in pairs(d.Weapons or {})do
  if owned and Config.Weapons[id] then
   table.insert(weapons,{Id=id,Name=Config.Weapons[id].Name or id,
    Damage=Config.Weapons[id].Damage or 0,
    Type=Config.Weapons[id].Type or "",
    Points=whole(type(d.WeaponMastery)=="table" and d.WeaponMastery[id],Mastery.MaxPoints),
    Rank=Mastery.Rank(type(d.WeaponMastery)=="table" and d.WeaponMastery[id] or 0),
    Equipped=id==d.Equipped})
  end
 end
 table.sort(weapons,function(a,b)return a.Name<b.Name end)
 State:FireClient(player,{
  Level=d.Level,Role=d.Role,Gold=d.Gold,
  Weapons=weapons,Equipped=d.Equipped,
  Inventory=d.Inventory,Resources=d.Resources,Quests=d.Quests,
  Reputation=d.Reputation,Achievements=d.Achievements,
  Story={Path=d.Story.Path,Completed=d.Story.Completed,Discoveries=d.Story.Discoveries,
   BossFlags=d.Story.BossFlags,ExpansionBossKills=whole(d.Story.ExpansionBossKills),
   ExpansionEventWins=whole(d.Story.ExpansionEventWins)},
  Season={Week=d.Season.Expedition.Week,Score=d.Season.Expedition.Score,
    Claims=d.Season.Expedition.Claims,Tiers=FREE_TIERS},
  Features={MasterySlash=Mastery.Rank(type(d.WeaponMastery)=="table" and d.WeaponMastery[d.Equipped] or 0)>=1,
   AirStep=true,NextMasteryThreshold=Mastery.NextThreshold(type(d.WeaponMastery)=="table" and d.WeaponMastery[d.Equipped] or 0)},
 })
end
local function sendLater(player)
 if scheduled[player] then return end
 scheduled[player]=true
 task.delay(.3,function()
  scheduled[player]=nil
  if player.Parent then send(player) end
 end)
end
local function grantAchievement(player,d,id,label)
 if d.Achievements[id] then return false end
 d.Achievements[id]=true
 PDS.Notify(player,"Achievement: "..label)
 return true
end
local function applyUnlocks(player,d)
 local updated=false
 if whole(d.Reputation.Wardens)>=75 then
  if grantAchievement(player,d,"ExpansionWardenHonor","Defender of the Gate") then
   addResource(d,"BossSigil",1);updated=true
  end
 end
 if whole(d.Reputation.Foragers)>=75 then
  if grantAchievement(player,d,"ExpansionForagerHonor","Wildwood Artisan") then
   addResource(d,"Crystal",1);updated=true
  end
 end
 if whole(d.Reputation.Archivists)>=75 then
  if grantAchievement(player,d,"ExpansionArchivistHonor","Rift Researcher") then
   addResource(d,"Crystal",2);updated=true
  end
 end
 -- Only server-certified kills and permanent story allegiance count.
 if d.Story.Path=="Wardens" and d.Story.Completed.DefenderFinale
  and d.Story.BossFlags.ForestWarden and not d.Story.Completed.ExpansionWardenOath then
  d.Story.Completed.ExpansionWardenOath=true
  grantAchievement(player,d,"ExpansionWardenChampion","Heart of the Wilds")
  PDS.AddGold(player,180)
  PDS.Notify(player,"Oath chapter complete: The Verdant Guardian.")
  updated=true
 end
 if d.Story.Path=="Archivists" and d.Story.Completed.ScholarFinale
  and d.Story.BossFlags.SkeletonKing and d.Story.Discoveries.Cave
  and not d.Story.Completed.ExpansionScholarOath then
  d.Story.Completed.ExpansionScholarOath=true
  grantAchievement(player,d,"ExpansionScholarChampion","Keeper of the Ancient Archive")
  PDS.AddGold(player,180)
  PDS.Notify(player,"Oath chapter complete: The Rift Archive.")
  updated=true
 end
 return updated
end
local function updateWeek(player,d,points)
 local week=d.Season.Expedition
 week.Score=math.clamp(week.Score+points,0,100)
 local changed=points>0
 for _,tier in ipairs(FREE_TIERS)do
  local key=tostring(tier.Score)
  if week.Score>=tier.Score and not week.Claims[key] then
   week.Claims[key]=true -- set flag before any yielding or notification
   addResource(d,"BossSigil",1)
   PDS.AddGold(player,tier.Gold)
   PDS.Notify(player,"Free weekly reward: "..tier.Name)
   changed=true
  end
 end
 return changed
end
local function recordActivity(player,kind,target)
 local d=PDS.Get(player)
 if not d then return end
 ensure(d)
 local updated=false
 if kind=="kill" and type(target)=="string" and Config.Enemies[target] then
  if Config.Enemies[target].Boss then
   d.Story.ExpansionBossKills=math.min(99999,whole(d.Story.ExpansionBossKills)+1)
   d.Story.BossFlags[target]=true
   -- Rare materials with a deterministic two-boss pity floor.
   if d.Story.ExpansionBossKills%2==0 or math.random()<.25 then
    addResource(d,"BossSigil",1)
    PDS.Notify(player,"Rare boss material: Boss Sigil")
   end
   updated=updateWeek(player,d,8) or true
  else
   updated=updateWeek(player,d,2)
  end
 elseif kind=="gather" then
  updated=updateWeek(player,d,1)
 elseif kind=="craft" then
  updated=updateWeek(player,d,3)
 end
 if applyUnlocks(player,d) then updated=true end
 if updated then PDS.Push(player);sendLater(player) end
end
local function canAct(player,action)
 if not Security.Allow(player,"ExpeditionAction",12,3) then return false end
 if type(action)~="string" or #action>28 then return false end
 local now=os.clock()
 local cooldown=action=="Sync" and .6 or action=="CraftRune" and 1 or .15
 local bucket=lastRequest[player] or {}
 if now-(bucket[action] or -100)<cooldown then return false end
 bucket[action]=now;lastRequest[player]=bucket
 return true
end
local function craftRune(player)
 local d=PDS.Get(player)
 if not d then return end
 ensure(d)
 local w=d.Equipped
 local rank=Mastery.Rank(type(d.WeaponMastery)=="table" and d.WeaponMastery[w] or 0)
 if rank<1 or whole(d.Level)<5 then PDS.Notify(player,"Level 5 and weapon mastery 1 required.");return end
 local cost=120
 if whole(d.Reputation.Wardens)>=75 then cost=100 end
 local ore=whole(d.Resources.Ore)
 local crystal=whole(d.Resources.Crystal)
 local sigil=whole(d.Resources.BossSigil)
 local needOre=whole(d.Reputation.Foragers)>=75 and 3 or 4
 local needCrystal=whole(d.Reputation.Archivists)>=75 and 1 or 2
 if (d.Gold or 0)<cost or ore<needOre or crystal<needCrystal or sigil<1 then
  PDS.Notify(player,("Rune Polish needs %d gold, %d ore, %d crystal, 1 boss sigil."):format(cost,needOre,needCrystal))
  return
 end
 if whole(d.Resources.RunePolish,99)>=99 then PDS.Notify(player,"Rune Polish bag full.");return end
 -- Single, no-yield, server-authoritative transaction.
 d.Gold-=cost
 d.Resources.Ore=ore-needOre
 d.Resources.Crystal=crystal-needCrystal
 d.Resources.BossSigil=sigil-1
 addResource(d,"RunePolish",1)
 d.Crafting=type(d.Crafting)=="table" and d.Crafting or {}
 d.Crafting.Made=math.min(1000000,whole(d.Crafting.Made)+1)
 grantAchievement(player,d,"ExpansionRuneSmith","Runic Smith")
 PDS.ReportEvent(player,"craft","RunePolish")
 PDS.Notify(player,"Crafted Rune Polish: empowers the next mastery slash.")
 PDS.Push(player);sendLater(player)
end
local function slash(player)
 local d=PDS.Get(player)
 local char=player.Character
 local hrp=char and char:FindFirstChild("HumanoidRootPart")
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 if not d or not hrp or not hum or hum.Health<=0 or char:GetAttribute("Mounted") or player:GetAttribute("ShadowRiftActive") then return end
 local weapon=Config.Weapons[d.Equipped]
 if not weapon or not d.Weapons or not d.Weapons[d.Equipped] or weapon.Type~="Melee" then return end
 local rank=Mastery.Rank(type(d.WeaponMastery)=="table" and d.WeaponMastery[d.Equipped] or 0)
 if rank<1 then PDS.Notify(player,"Mastery 1 unlocks your special sword strike.");return end
 local now=os.clock()
 local cool=math.max(7,14-rank)
 if now-(lastSpecial[player] or -100)<cool then return end
 local enemies=Workspace:FindFirstChild("Enemies")
 local best,bestDist
 if not enemies then return end
 for _,model in ipairs(enemies:GetChildren())do
  if model:IsA("Model") then
   local eh=model:FindFirstChildOfClass("Humanoid")
   local root=model:FindFirstChild("HumanoidRootPart")
   if eh and eh.Health>0 and root then
    local vector=root.Position-hrp.Position
    local dist=vector.Magnitude
    if dist>0 and dist<=math.min(20,(weapon.Range or 8)+12)
      and math.abs(vector.Y)<10 and hrp.CFrame.LookVector:Dot(vector.Unit)>.1
      and (not bestDist or dist<bestDist) then
      local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude
      ray.FilterDescendantsInstances={char}
      local hit=Workspace:Raycast(hrp.Position+Vector3.new(0,2,0),root.Position-hrp.Position,ray)
      if not hit or hit.Instance:IsDescendantOf(model) then best,bestDist=model,dist end
    end
   end
  end
 end
 if not best then return end
 lastSpecial[player]=now
 local enemyHum=best:FindFirstChildOfClass("Humanoid")
 local polished=whole(d.Resources and d.Resources.RunePolish)>0
 local damage=math.floor(math.min(230,((weapon.Damage or 10)*1.5+rank*12)*(polished and 1.5 or 1)))
 if polished then d.Resources.RunePolish-=1 end
 best:SetAttribute("LastAttacker",player.UserId)
 enemyHum:TakeDamage(math.max(1,damage))
 local element=player:GetAttribute("WeaponSocket")
 player:SetAttribute("MasterySlashCooldownEnd",Workspace:GetServerTimeNow()+cool)
 player:SetAttribute("MasterySlashLastDamage",damage)
 Fx:FireAllClients(hrp.Position,best:GetPivot().Position,rank,element)
 if polished then PDS.Push(player) end
 sendLater(player)
end
local function airStep(player)
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local root=char and char:FindFirstChild("HumanoidRootPart")
 if not hum or not root or hum.Health<=0 or hum.FloorMaterial~=Enum.Material.Air or char:GetAttribute("Mounted") then return end
 local now=os.clock()
 if now-(lastAirstep[player] or -100)<9 then return end
 lastAirstep[player]=now
 local forward=root.CFrame.LookVector
 root.AssemblyLinearVelocity=Vector3.new(forward.X*42,math.max(14,root.AssemblyLinearVelocity.Y),forward.Z*42)
 player:SetAttribute("AirStepCooldownEnd",Workspace:GetServerTimeNow()+9)
 Fx:FireAllClients(root.Position,root.Position+forward*8,0,"Air")
end
Action.OnServerEvent:Connect(function(player,action)
 if not canAct(player,action) then return end
 if action=="Sync" then send(player)
 elseif action=="CraftRune" then craftRune(player)
 elseif action=="MasterySlash" then slash(player)
 elseif action=="AirStep" then airStep(player)
 end
end)
-- Each realm has a discoverable, bounded server-side waypoint and reward.
local relics=Workspace:FindFirstChild("AscensionSecrets")
if not relics then relics=Instance.new("Folder");relics.Name="AscensionSecrets";relics.Parent=Workspace end
for i,zone in ipairs(Config.Zones or {})do
 local name="ForgottenWaystone_"..zone.Id
 if not relics:FindFirstChild(name) then
  local pos=zone.Hub+Vector3.new(150+i*9,0,175+i*11)
  local cast=RaycastParams.new();cast.FilterType=Enum.RaycastFilterType.Exclude
  cast.FilterDescendantsInstances={Workspace:FindFirstChild("Enemies"),relics}
  local hit=Workspace:Raycast(pos+Vector3.new(0,300,0),Vector3.new(0,-700,0),cast)
  local point=hit and hit.Position or pos
  local stone=Instance.new("Part")
  stone.Name=name;stone.Shape=Enum.PartType.Cylinder
  stone.Size=Vector3.new(6,8,6);stone.Anchored=true;stone.CanCollide=true
  stone.Material=Enum.Material.Neon;stone.Color=zone.Color or Color3.fromRGB(120,170,255)
  stone.Position=point+Vector3.new(0,4,0);stone.Parent=relics
  stone:SetAttribute("RealmId",zone.Id)
  local prompt=Instance.new("ProximityPrompt")
  prompt.ActionText="Discover";prompt.ObjectText="Forgotten "..zone.Name
  prompt.MaxActivationDistance=12;prompt.HoldDuration=.7;prompt.RequiresLineOfSight=false
  prompt.Parent=stone
  prompt.Triggered:Connect(function(player)
   local d=PDS.Get(player)
   local char=player.Character
   local hrp=char and char:FindFirstChild("HumanoidRootPart")
   local hum=char and char:FindFirstChildOfClass("Humanoid")
   if not d or not hrp or not hum or hum.Health<=0 or (hrp.Position-stone.Position).Magnitude>15 then return end
   ensure(d)
   if d.Story.Discoveries[zone.Id] or whole(d.Level)<(zone.MinLevel or 1) then return end
   d.Story.Discoveries[zone.Id]=true
   addResource(d,"RiftDust",1)
   PDS.AddXP(player,math.max(30,(zone.MinLevel or 1)*5))
   grantAchievement(player,d,"ExpansionExplorer","Seeker of Forgotten Paths")
   PDS.Notify(player,"Discovered the Forgotten "..zone.Name.." waystone! +1 Rift Dust")
   applyUnlocks(player,d);PDS.Push(player);sendLater(player)
  end)
 end
end
PDS.Changed:Connect(function(player,reason,kind,target)
 if reason=="Activity" then recordActivity(player,kind,target)
 elseif reason=="Loaded" then
  local d=PDS.Get(player)
  if d then
   ensure(d)
   if applyUnlocks(player,d) then PDS.Push(player) end
   sendLater(player)
  end
 elseif reason=="Push" or reason=="LevelUp" or reason=="Gear" or reason=="Role" then
  local d=PDS.Get(player)
  if d then ensure(d); if applyUnlocks(player,d) then PDS.Push(player) end end
  sendLater(player)
 end
end)
local function bind(player)
 local previous=whole(player:GetAttribute("WorldEventWins"))
 local conn=player:GetAttributeChangedSignal("WorldEventWins"):Connect(function()
  local now=whole(player:GetAttribute("WorldEventWins"))
  if now<=previous then return end
  local gain=math.min(5,now-previous);previous=now
  local d=PDS.Get(player);if not d then return end
  ensure(d)
  d.Story.ExpansionEventWins=math.min(10000,whole(d.Story.ExpansionEventWins)+gain)
  updateWeek(player,d,6*gain)
  if d.Story.ExpansionEventWins>=3 then
   grantAchievement(player,d,"ExpansionCooperator","Guardian of the Realm")
  end
  PDS.Push(player);sendLater(player)
 end)
 tracked[player]=conn
 task.delay(2,function()if player.Parent then send(player)end end)
end
Players.PlayerAdded:Connect(bind)
Players.PlayerRemoving:Connect(function(player)
 if tracked[player] then tracked[player]:Disconnect() end
 tracked[player]=nil;lastRequest[player]=nil;lastSpecial[player]=nil;lastAirstep[player]=nil;scheduled[player]=nil
end)
for _,player in ipairs(Players:GetPlayers())do bind(player)end
print("[Ascension] Expansion service ready: discoveries, mastery strikes, runes, faction perks, story and free weekly rewards")
