-- REALMS OF ASCENSION: ADVENTURE JOURNAL
-- Stages 23/28/29/30/31: server-validated gathering, crafting, reputation, story,
-- achievements and renewable seasonal challenges. No client-authoritative rewards.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Workspace=game:GetService("Workspace")
local Debris=game:GetService("Debris")
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local MasteryRules=require(ReplicatedStorage:WaitForChild("WeaponMasteryRules"))
local remotes=ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
 local obj=remotes:FindFirstChild(name)
 if not obj then obj=Instance.new("RemoteEvent");obj.Name=name;obj.Parent=remotes end
 return obj
end
local JournalRequest=remote("JournalRequest")
local JournalState=remote("JournalState")
local RESOURCES={
 Herb={Name="Moonleaf Herb",Color=Color3.fromRGB(86,230,109),Yield=1},
 Ore={Name="Iron Ore",Color=Color3.fromRGB(170,183,200),Yield=1},
 Crystal={Name="Rift Crystal",Color=Color3.fromRGB(132,83,245),Yield=1},
}
local RECIPES={
 HerbalPotion={Name="Herbal Remedy",Output="Potion",Amount=1,Cost=8,Needs={Herb=3},MinLevel=1},
 AlchemistBundle={Name="Alchemist's Bundle",Output="Potion",Amount=3,Cost=15,Needs={Herb=5,Crystal=1},MinLevel=3},
 SmithsSupplies={Name="Smith's Field Supplies",Output="Potion",Amount=5,Cost=28,Needs={Herb=6,Ore=2,Crystal=1},MinLevel=5},
 RiftTonic={Name="Rift Alchemist Tonic",Output="Potion",Amount=2,Cost=18,Needs={Herb=2,Crystal=2},MinLevel=2},
 IronBarkBlend={Name="Ironbark Survival Mix",Output="Potion",Amount=4,Cost=24,Needs={Herb=4,Ore=3},MinLevel=4},
 IronSwordForge={Name="Forge Iron Sword",Output="Weapon",Item="Iron Sword",Amount=1,Cost=95,Needs={Ore=6,Crystal=1},MinLevel=3},
 KnightBladeForge={Name="Forge Knight's Blade",Output="Weapon",Item="Knight's Blade",Amount=1,Cost=425,Needs={Ore=12,Crystal=4},MinLevel=10},
}
local ACHIEVEMENTS={
 FirstLesson={Name="First Lesson",Description="Strike a training dummy.",Goal=1,Track="Dummy",Gold=20},
 Apprentice={Name="Apprentice Artisan",Description="Craft your first field supply.",Goal=1,Track="Craft",Gold=35},
 Gatherer={Name="Living Off the Land",Description="Collect 10 resources.",Goal=10,Track="Gather",Gold=50},
 GoblinHunter={Name="Goblin Hunter",Description="Defeat 10 goblins.",Goal=10,Track="Goblin",Gold=90},
 LevelTen={Name="Ascendant Initiate",Description="Reach level 10.",Goal=10,Track="Level",Gold=100},
 Pathfinder={Name="Oathkeeper",Description="Choose a story allegiance.",Goal=1,Track="Path",Gold=35},
 ForgeMaster={Name="First Forge",Description="Forge your first weapon.",Goal=1,Track="Forge",Gold=50},
 SeasonStarter={Name="Ascension Explorer",Description="Earn 30 monthly season points.",Goal=30,Track="MonthlyXP",Gold=40},
 DefenderLegend={Name="Shield of the Realm",Description="Complete the Wardens final trial.",Goal=1,Track="Story",StoryId="DefenderFinale",Gold=180},
 RiftScholar={Name="Keeper of the Rift",Description="Complete the Archivists final expedition.",Goal=1,Track="Story",StoryId="ScholarFinale",Gold=180},
}
local TITLE_NAMES={
 FirstLesson="Novice Blade",
 Apprentice="Realm Artisan",
 Gatherer="Wildwood Forager",
 GoblinHunter="Goblin Bane",
 LevelTen="Ascendant Initiate",
 Pathfinder="Oathkeeper",
 ForgeMaster="Ironbound",
 SeasonStarter="Season Scout",
 DefenderLegend="Realm Defender",
 RiftScholar="Rift Scholar",
}
local STORIES={
 {Id="Prologue",Name="The First Trial",Description="Strike a training dummy five times.",Track="Dummy",Goal=5,Gold=30,MinLevel=1},
 {Id="Forest",Name="Shadows at the Gate",Description="Choose your oath, then defeat five goblins at the gate.",Track="Goblin",Goal=5,Gold=80,MinLevel=1,Requires="Prologue",PathRequired=true},
 {Id="Brute",Name="The Goblin General",Description="Defeat two goblin brutes.",Track="GoblinBrute",Goal=2,Gold=140,MinLevel=5,Requires="Forest"},
 {Id="Supplies",Name="Supplies for the Outpost",Description="Collect eight materials to support the town.",Track="Gather",Goal=8,Gold=70,MinLevel=1,Requires="Prologue"},
 {Id="Siege",Name="Breaking the Siege",Description="Defeat twenty goblins after the general falls.",Track="Goblin",Goal=20,Gold=230,MinLevel=10,Requires="Brute"},
 {Id="DefenderFinale",Name="The Wardens Last Stand",Description="Wardens only: defend the realm against forty goblins.",Track="Goblin",Goal=40,Gold=280,MinLevel=15,Requires="Siege",Path="Wardens"},
 {Id="ScholarFinale",Name="The Rift Archive",Description="Archivists only: recover thirty materials for the ancient rift research.",Track="Gather",Goal=30,Gold=240,MinLevel=15,Requires="Supplies",Path="Archivists"},
}
local CHALLENGES={
 Scouting={Name="Scout the Wilds",Track="Gather",Goal=3,Gold=20},
 Practice={Name="Training Discipline",Track="Dummy",Goal=5,Gold=25},
 Defense={Name="Village Defense",Track="Goblin",Goal=5,Gold=60},
}
local REP_MILESTONES={
 Wardens={{Score=20,Gold=35,Crest="Bronze Shield"},{Score=75,Gold=90,Crest="Silver Shield"},{Score=200,Gold=170,Crest="Golden Shield"}},
 Foragers={{Score=20,Gold=35,Crest="Bronze Leaf"},{Score=75,Gold=90,Crest="Silver Leaf"},{Score=200,Gold=170,Crest="Golden Leaf"}},
 Archivists={{Score=20,Gold=35,Crest="Bronze Rune"},{Score=75,Gold=90,Crest="Silver Rune"},{Score=200,Gold=170,Crest="Golden Rune"}},
}
local STORY_PATHS={
 Wardens={Name="Defender's Oath",Description="Join the town wardens and protect the gates."},
 Archivists={Name="Scholar's Oath",Description="Join the archivists to investigate the rift."},
}
local MONTHLY_MILESTONES={
 {Points=30,Gold=25,Name="Copper Ascension"},
 {Points=75,Gold=45,Name="Iron Ascension"},
 {Points=150,Gold=75,Name="Silver Ascension"},
 {Points=275,Gold=105,Name="Golden Ascension"},
 {Points=450,Gold=160,Name="Realm Ascendant"},
}
local MONTHLY_XP={Dummy=2,Goblin=8,GoblinBrute=16,Gather=3,Craft=5}
local SOCKETS={Fire=true,Ice=true,Lightning=true,Void=true}
local activeProximity={}
local recentRequest={}
local recentGather={}
local nodeCooldown={}
local pendingPush={}
local nodes=Workspace:FindFirstChild("AdventureGathering")
if not nodes then nodes=Instance.new("Folder");nodes.Name="AdventureGathering";nodes.Parent=Workspace end
local function validData(player)
 if typeof(player)~="Instance" or not player:IsA("Player") or not player.Parent then return nil end
 local d=PDS.Get(player)
 if not d then return nil end
 if type(d.Resources)~="table" then d.Resources={} end
 if type(d.Achievements)~="table" then d.Achievements={} end
 if type(d.Reputation)~="table" then d.Reputation={} end
 if type(d.ReputationClaims)~="table" then d.ReputationClaims={} end
 if type(d.Story)~="table" then d.Story={} end
 if type(d.Story.Counters)~="table" then d.Story.Counters={} end
 if type(d.Story.Completed)~="table" then d.Story.Completed={} end
 if type(d.Story.Path)~="string" or not STORY_PATHS[d.Story.Path] then d.Story.Path="" end
 if type(d.Crafting)~="table" then d.Crafting={} end
 d.Crafting.Made=math.clamp(math.floor(tonumber(d.Crafting.Made) or 0),0,1000000)
 d.Crafting.Forged=math.clamp(math.floor(tonumber(d.Crafting.Forged) or 0),0,1000000)
 if type(d.Season)~="table" then d.Season={} end
 if type(d.Season.Counters)~="table" then d.Season.Counters={} end
 if type(d.Season.Claimed)~="table" then d.Season.Claimed={} end
 if type(d.Season.MonthClaims)~="table" then d.Season.MonthClaims={} end
 local utc=os.date("!*t")
 local month=utc.year*12+utc.month
 if d.Season.Month~=month then
  d.Season.Month=month
  d.Season.MonthXP=0
  d.Season.MonthClaims={}
 end
 d.Season.MonthXP=math.clamp(math.floor(tonumber(d.Season.MonthXP) or 0),0,1000000)
 local today=math.floor(os.time()/86400)
 if d.Season.Day~=today then
  d.Season.Day=today
  d.Season.Counters={}
  d.Season.Claimed={}
 end
 return d
end
local function applyTitle(player)
 local d=validData(player)
 if not d then return end
 local id=type(d.Title)=="string" and d.Title or ""
 if id~="" and (not TITLE_NAMES[id] or d.Achievements[id]~=true) then
  d.Title=""
  id=""
 end
 local display=TITLE_NAMES[id] or ""
 player:SetAttribute("AscensionTitle",display)
 local char=player.Character
 local head=char and char:FindFirstChild("Head")
 if not head then return end
 local old=head:FindFirstChild("AscensionAchievementTitle")
 if display=="" then if old then old:Destroy()end;return end
 local bill=old
 if not bill then
  bill=Instance.new("BillboardGui")
  bill.Name="AscensionAchievementTitle"
  bill.AlwaysOnTop=false
  bill.Size=UDim2.fromOffset(220,32)
  bill.StudsOffsetWorldSpace=Vector3.new(0,2.2,0)
  bill.MaxDistance=65
  bill.Parent=head
  local text=Instance.new("TextLabel")
  text.Name="Title"
  text.Size=UDim2.fromScale(1,1)
  text.BackgroundTransparency=1
  text.Font=Enum.Font.GothamBold
  text.TextSize=15
  text.TextStrokeTransparency=.45
  text.TextColor3=Color3.fromRGB(247,210,117)
  text.Parent=bill
 end
 local text=bill:FindFirstChild("Title")
 if text then text.Text="* "..display.." *" end
end
local function counterGet(map,key)
 return math.clamp(math.floor(tonumber(map[key]) or 0),0,1000000)
end
local function copyInts(input,allowed)
 local result={}
 for k in pairs(allowed) do result[k]=counterGet(input,k) end
 return result
end
local function send(player)
 local d=validData(player)
 if not d then return end
 local a={}
 for id in pairs(ACHIEVEMENTS) do a[id]=(d.Achievements[id]==true) end
 local story={}
 for _,s in ipairs(STORIES) do story[s.Id]=d.Story.Completed[s.Id]==true end
 local season={}
 for id in pairs(CHALLENGES) do season[id]=d.Season.Claimed[id]==true end
 local rep={}
 for _,name in ipairs({"Wardens","Foragers","Archivists"}) do rep[name]=counterGet(d.Reputation,name) end
 local masteries={}
 for weapon,owned in pairs(d.Weapons) do
  local def=owned and Config.Weapons[weapon]
  if def then
   local points=type(d.WeaponMastery)=="table" and counterGet(d.WeaponMastery,weapon) or 0
   points=math.min(points,MasteryRules.MaxPoints)
   local a=type(d.WeaponAffinities)=="table" and d.WeaponAffinities[weapon] or nil
   table.insert(masteries,{Id=weapon,Name=def.Name or weapon,Points=points,Rank=MasteryRules.Rank(points),
    Reforge=type(a)=="table" and math.clamp(math.floor(tonumber(a.Reforge) or 0),0,3) or 0,
    Socket=type(a)=="table" and SOCKETS[a.Socket] and a.Socket or "",
    Bound=type(a)=="table" and a.Bound==true or false})
  end
 end
 table.sort(masteries,function(a,b)return a.Name<b.Name end)
 JournalState:FireClient(player,{
  Resources=copyInts(d.Resources,RESOURCES),
  Crafted=counterGet(d.Crafting,"Made"),
  Forged=counterGet(d.Crafting,"Forged"),
  Gold=d.Gold,
  Level=d.Level,
  Potions=counterGet(d.Inventory,"Potion"),
  Reputation=rep,
  ReputationClaims=(function()local flags={} for faction,tiers in pairs(REP_MILESTONES)do for _,tier in ipairs(tiers)do local k=faction..":"..tier.Score;flags[k]=d.ReputationClaims[k]==true end end return flags end)(),
  ReputationMilestones=REP_MILESTONES,
  FactionCrest=player:GetAttribute("FactionCrest") or "",
  Mastery={Weapons=masteries,Equipped=d.Equipped,Thresholds=MasteryRules.Thresholds},
  Achievements=a,
  Title=d.Title or "",
  TitleNames=TITLE_NAMES,
  Story={Counters=copyInts(d.Story.Counters,{Dummy=true,Goblin=true,GoblinBrute=true,Gather=true,Craft=true}),Completed=story,Path=d.Story.Path,Branches=STORY_PATHS},
  Season={Day=d.Season.Day,Counters=copyInts(d.Season.Counters,{Gather=true,Dummy=true,Goblin=true}),Claimed=season,Month=d.Season.Month,MonthXP=d.Season.MonthXP,MonthClaims=d.Season.MonthClaims,MonthMilestones=MONTHLY_MILESTONES},
  Recipes=RECIPES,AchievementDefs=ACHIEVEMENTS,StoryDefs=STORIES,ChallengeDefs=CHALLENGES
 })
end
local function pushLater(player)
 if pendingPush[player] then return end
 pendingPush[player]=true
 task.delay(.2,function()
  pendingPush[player]=nil
  if player.Parent then send(player) end
 end)
end
local function reward(player,d,coins,label)
 -- Mark completed before granting anything, so nested Push events cannot duplicate awards.
 PDS.AddGold(player,coins)
 PDS.Notify(player,label.."  +"..coins.." gold")
end
local function updateReputation(player,d)
 local topName,topScore,topCrest="",0,""
 for faction,tiers in pairs(REP_MILESTONES) do
  local score=counterGet(d.Reputation,faction)
  if score>=20 and score>topScore then
   topName=faction;topScore=score
   for _,tier in ipairs(tiers)do if score>=tier.Score then topCrest=tier.Crest end end
  end
  for _,tier in ipairs(tiers)do
   local key=faction..":"..tier.Score
   if score>=tier.Score and not d.ReputationClaims[key] then
    d.ReputationClaims[key]=true
    reward(player,d,tier.Gold,faction.." crest: "..tier.Crest)
   end
  end
 end
 player:SetAttribute("FactionCrest",topCrest)
 player:SetAttribute("FactionAllegiance",topName)
end
local function achievement(player,d,id)
 local def=ACHIEVEMENTS[id]
 if not def or d.Achievements[id] then return false end
 local total
 if def.Track=="Craft" then total=d.Crafting.Made
 elseif def.Track=="Forge" then total=d.Crafting.Forged
 elseif def.Track=="Path" then total=d.Story.Path~="" and 1 or 0
 elseif def.Track=="Story" then total=d.Story.Completed[def.StoryId]==true and 1 or 0
  elseif def.Track=="MonthlyXP" then total=d.Season.MonthXP
 elseif def.Track=="Gather" then total=counterGet(d.Story.Counters,"Gather")
 elseif def.Track=="Level" then total=d.Level
 else total=counterGet(d.Story.Counters,def.Track) end
 if total < def.Goal then return false end
 d.Achievements[id]=true
 reward(player,d,def.Gold,"Achievement: "..def.Name)
 return true
end
local function updateAchievements(player,d)
 local changed=false
 for id in pairs(ACHIEVEMENTS) do if achievement(player,d,id) then changed=true end end
 return changed
end
local function updateStories(player,d)
 local changed=false
 for _,step in ipairs(STORIES) do
  if not d.Story.Completed[step.Id] and d.Level>=step.MinLevel
   and (not step.Requires or d.Story.Completed[step.Requires])
   and (not step.PathRequired or d.Story.Path~="")
   and (not step.Path or d.Story.Path==step.Path)
    and counterGet(d.Story.Counters,step.Track)>=step.Goal then
   d.Story.Completed[step.Id]=true
   reward(player,d,step.Gold,"Chapter complete: "..step.Name)
   d.Reputation.Archivists=math.min(1000,counterGet(d.Reputation,"Archivists")+5)
   if step.Path and d.Reputation[step.Path]~=nil then
     d.Reputation[step.Path]=math.min(1000,counterGet(d.Reputation,step.Path)+15)
    elseif step.Id=="Forest" and STORY_PATHS[d.Story.Path] then
    local faction=d.Story.Path
    d.Reputation[faction]=math.min(1000,counterGet(d.Reputation,faction)+8)
   elseif step.Id=="Supplies" then
    d.Reputation.Foragers=math.min(1000,counterGet(d.Reputation,"Foragers")+5)
   end
   changed=true
  end
 end
 return changed
end
local function updateSeason(player,d)
 for _,milestone in ipairs(MONTHLY_MILESTONES) do
  local key=tostring(milestone.Points)
  if d.Season.MonthXP>=milestone.Points and d.Season.MonthClaims[key]~=true then
   d.Season.MonthClaims[key]=true
   reward(player,d,milestone.Gold,"Season reward: "..milestone.Name)
  end
 end
 for id,challenge in pairs(CHALLENGES) do
  if not d.Season.Claimed[id] and counterGet(d.Season.Counters,challenge.Track)>=challenge.Goal then
   d.Season.Claimed[id]=true
   reward(player,d,challenge.Gold,"Daily challenge: "..challenge.Name)
  end
 end
end
local function progress(player,kind,target)
 local d=validData(player)
 if not d then return end
 local key
 if kind=="hit" and target=="Dummy" then key="Dummy"
 elseif kind=="kill" and target=="Goblin" then key="Goblin"
 elseif kind=="kill" and target=="GoblinBrute" then key="GoblinBrute"
 elseif kind=="gather" then key="Gather"
 elseif kind=="craft" then key="Craft"
 end
 if not key then return end
 d.Story.Counters[key]=math.min(1000000,counterGet(d.Story.Counters,key)+1)
 if key=="Goblin" or key=="GoblinBrute" then
  d.Reputation.Wardens=math.min(1000,counterGet(d.Reputation,"Wardens")+3)
 elseif key=="Gather" then
  d.Reputation.Foragers=math.min(1000,counterGet(d.Reputation,"Foragers")+1)
 end
 if key=="Gather" or key=="Dummy" or key=="Goblin" then
  d.Season.Counters[key]=math.min(1000000,counterGet(d.Season.Counters,key)+1)
 end
 d.Season.MonthXP=math.min(1000000,d.Season.MonthXP+(MONTHLY_XP[key] or 0))
 updateStories(player,d)
 updateReputation(player,d)
 updateSeason(player,d)
 updateAchievements(player,d)
 PDS.Push(player)
 pushLater(player)
end
local function canCraft(player,recipeId)
 local d=validData(player)
 local recipe=RECIPES[recipeId]
 if not d or not recipe or (tonumber(d.Level) or 0)<recipe.MinLevel then return false,"Recipe locked or unknown" end
 if recipe.Output=="Potion" then
  if (d.Inventory.Potion or 0)+recipe.Amount>99 then return false,"Potion bag capacity reached" end
 elseif recipe.Output=="Weapon" then
  if not recipe.Item or not Config.Weapons[recipe.Item] or type(d.Weapons)~="table" then return false,"Invalid forge recipe" end
  if d.Weapons[recipe.Item] then return false,"You already own this weapon" end
 else return false,"Unknown recipe output" end
 if (d.Gold or 0)<recipe.Cost then return false,"Not enough gold" end
 for id,count in pairs(recipe.Needs) do
  if counterGet(d.Resources,id)<count then return false,"Missing "..RESOURCES[id].Name end
 end
 return true,d,recipe
end
local function craft(player,id)
 local ok,d,recipe=canCraft(player,id)
 if not ok then PDS.Notify(player,d);return end
 -- No yields between checks and mutation: one bounded server transaction.
 d.Gold-=recipe.Cost
 for name,amount in pairs(recipe.Needs) do d.Resources[name]=counterGet(d.Resources,name)-amount end
 if recipe.Output=="Potion" then
  d.Inventory.Potion=(d.Inventory.Potion or 0)+recipe.Amount
 else
  d.Weapons[recipe.Item]=true
  d.Crafting.Forged=math.min(1000000,d.Crafting.Forged+1)
 end
 d.Crafting.Made=math.min(1000000,d.Crafting.Made+1)
 progress(player,"craft",id)
 PDS.Notify(player,"Crafted "..recipe.Name.."!")
 PDS.Push(player)
 pushLater(player)
end
local function forgeAction(player,requestText)
 if type(requestText)~="string" or #requestText>105 then return end
 local weaponId,operation,socket=requestText:match("^(.-)|([%a]+)|([%a]*)$")
 if not weaponId or not operation or #weaponId>65 then return end
 local d=validData(player)
 if not d or not (d.Weapons and d.Weapons[weaponId]) or not Config.Weapons[weaponId] then
  PDS.Notify(player,"Own that weapon before modifying it.")
  return
 end
 if type(d.WeaponAffinities)~="table" then d.WeaponAffinities={} end
 local existing=d.WeaponAffinities[weaponId]
 if type(existing)~="table" then existing={} end
 local mastery=type(d.WeaponMastery)=="table" and counterGet(d.WeaponMastery,weaponId) or 0
 local rank=MasteryRules.Rank(mastery)
 local old=math.clamp(math.floor(tonumber(existing.Reforge) or 0),0,3)
 local gold,ore,crystal
 if operation=="Reforge" and socket=="" then
  if old>=3 or rank<old+1 then PDS.Notify(player,"Reach the next mastery rank to reforge.");return end
  gold=65+(old*55);ore=3+old*2;crystal=1+old
 elseif operation=="Socket" and SOCKETS[socket] then
  if rank<2 or existing.Socket==socket then PDS.Notify(player,"Mastery 2 required or element already installed.");return end
  gold=90;ore=1;crystal=2
 elseif operation=="Bind" and socket=="" then
  if rank<3 or existing.Bound==true then PDS.Notify(player,"Mastery 3 required or already soulbound.");return end
  gold=150;ore=2;crystal=3
 else return end
 if (d.Gold or 0)<gold or counterGet(d.Resources,"Ore")<ore or counterGet(d.Resources,"Crystal")<crystal then
  PDS.Notify(player,("Need %d gold, %d ore, %d crystal."):format(gold,ore,crystal))
  return
 end
 -- No yields between validation and mutation. All prices, ranks and item ownership are server-derived.
 d.Gold-=gold
 d.Resources.Ore=counterGet(d.Resources,"Ore")-ore
 d.Resources.Crystal=counterGet(d.Resources,"Crystal")-crystal
 if operation=="Reforge" then existing.Reforge=old+1
 elseif operation=="Socket" then existing.Socket=socket
 elseif operation=="Bind" then existing.Bound=true end
 d.WeaponAffinities[weaponId]=existing
 PDS.Notify(player,("%s complete: %s"):format(operation,weaponId))
 PDS.Push(player)
 send(player)
end
local function spawnNode(kind,index,x,z)
 local key=kind..index
 local part=nodes:FindFirstChild(key)
 if part then part:Destroy() end
 part=Instance.new("Part")
 part.Name=key
 part.Shape=kind=="Crystal" and Enum.PartType.Block or Enum.PartType.Ball
 part.Material=kind=="Crystal" and Enum.Material.Neon or kind=="Ore" and Enum.Material.Slate or Enum.Material.Grass
 part.Color=RESOURCES[kind].Color
 part.Size=kind=="Crystal" and Vector3.new(1.2,2,1.2) or Vector3.new(2.2,1.4,2.2)
 part.Anchored=true
 part.CanCollide=false
 part.CanQuery=true
 part.CanTouch=false
 part.CastShadow=false
 local ignore=RaycastParams.new();ignore.FilterType=Enum.RaycastFilterType.Exclude;ignore.FilterDescendantsInstances={nodes}
 local hit=Workspace:Raycast(Vector3.new(x,120,z),Vector3.new(0,-250,0),ignore)
 local y=hit and hit.Position.Y or 3
 part.CFrame=CFrame.new(x,y+part.Size.Y*.55,z)*CFrame.Angles(0,index,kind=="Crystal" and .24 or 0)
 part.Parent=nodes
 local prompt=Instance.new("ProximityPrompt")
 prompt.Name="Gather"
 prompt.ActionText="Gather"
 prompt.ObjectText=RESOURCES[kind].Name
 prompt.HoldDuration=.5
 prompt.MaxActivationDistance=14
 prompt.RequiresLineOfSight=false
 prompt.Parent=part
 activeProximity[part]=function(player)
  local d=validData(player)
  local char=player.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  if not d or not root or not hum or hum.Health<=0 then return end
  if (root.Position-part.Position).Magnitude>16 then return end
  local now=os.clock()
  nodeCooldown[player]=nodeCooldown[player] or {}
  if now-(nodeCooldown[player][key] or -100)<18 then
   PDS.Notify(player,"This resource is regrowing.")
   return
  end
  if now-(recentGather[player] or -100)<.85 then return end
  if counterGet(d.Resources,kind)>=99 then PDS.Notify(player,"Resource pouch full (99).");return end
  nodeCooldown[player][key]=now
  recentGather[player]=now
  d.Resources[kind]=counterGet(d.Resources,kind)+1
  PDS.Notify(player,"Gathered +1 "..RESOURCES[kind].Name)
  progress(player,"gather",kind)
 end
 prompt.Triggered:Connect(activeProximity[part])
 return part
end
local locations={
 Herb={{-8,78},{8,83},{-15,91},{15,101},{-19,69},{-8,-67},{8,-81},{-65,54},{65,54}},
 Ore={{-25,96},{27,91},{-31,75},{-23,-78},{-72,64},{72,64}},
 Crystal={{18,112},{-22,108},{15,-95},{-82,69},{82,69}},
}
for kind,spots in pairs(locations) do
 for i,pos in ipairs(spots) do spawnNode(kind,i,pos[1],pos[2]) end
end
JournalRequest.OnServerEvent:Connect(function(player,action,arg)
 if type(action)~="string" or #action>20 then return end
 local now=os.clock()
 if now-(recentRequest[player] or -100)<.2 then return end
 recentRequest[player]=now
 if not validData(player) then return end
 if action=="Sync" then send(player)
 elseif action=="Title" and type(arg)=="string" and #arg<50 then
  local d=validData(player)
  if arg=="" or (TITLE_NAMES[arg] and d.Achievements[arg]==true) then
   d.Title=arg
   applyTitle(player)
   PDS.Push(player)
   send(player)
  else
   PDS.Notify(player,"That achievement title has not been earned.")
  end
 elseif action=="StoryPath" and type(arg)=="string" and #arg<30 then
  local d=validData(player)
  if d.Story.Completed.Prologue and d.Story.Path=="" and STORY_PATHS[arg] then
   d.Story.Path=arg
   PDS.Notify(player,"Oath chosen: "..STORY_PATHS[arg].Name)
   updateStories(player,d)
   updateReputation(player,d)
   updateAchievements(player,d)
   PDS.Push(player)
   send(player)
  else
   PDS.Notify(player,"Complete the first trial before choosing an oath. Choices are permanent.")
  end
 elseif action=="Craft" and type(arg)=="string" and #arg<50 then craft(player,arg)
 elseif action=="ForgeAction" and type(arg)=="string" then forgeAction(player,arg)
 elseif action=="Gather" then
  -- Mobile and desktop alternative to the built-in ProximityPrompt:
  -- derive the nearest actual resource node on the server, never trust a client-selected node.
  local char=player.Character
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local nearest,nearestDistance
  if root then
   for _,node in ipairs(nodes:GetChildren()) do
    if node:IsA("BasePart") then
     local d=(node.Position-root.Position).Magnitude
     local used=nodeCooldown[player] and nodeCooldown[player][node.Name] or -100
     if d<=14 and os.clock()-used>=18 and (not nearestDistance or d<nearestDistance) then
      nearest=node;nearestDistance=d
     end
    end
   end
  end
  if nearest and activeProximity[nearest] then
   activeProximity[nearest](player)
  else
   PDS.Notify(player,"Move closer to a resource node to gather.")
  end
 end
end)
PDS.Changed:Connect(function(player,reason,kind,target)
 if reason=="Activity" then progress(player,kind,target)
 elseif reason=="Loaded" then
  local d=validData(player)
  if d then updateStories(player,d);updateReputation(player,d);updateSeason(player,d);updateAchievements(player,d);applyTitle(player);pushLater(player) end
 elseif reason=="LevelUp" then
  local d=validData(player)
  if d then updateStories(player,d);updateReputation(player,d);updateSeason(player,d);updateAchievements(player,d);pushLater(player) end
 end
end)
local function bindCharacterTitles(player)
 player.CharacterAdded:Connect(function()
  task.delay(.55,function()
   if player.Parent then applyTitle(player)end
  end)
 end)
 if player.Character then task.defer(applyTitle,player)end
end
Players.PlayerAdded:Connect(bindCharacterTitles)
for _,p in ipairs(Players:GetPlayers())do bindCharacterTitles(p)end
Players.PlayerRemoving:Connect(function(player)
 recentRequest[player]=nil
 recentGather[player]=nil
 nodeCooldown[player]=nil
 pendingPush[player]=nil
end)
print("[Ascension] Adventure Journal ready: gathering/crafting/reputation/story/achievements/seasons")
