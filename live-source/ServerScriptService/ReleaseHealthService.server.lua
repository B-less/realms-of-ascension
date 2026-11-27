local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local Workspace=game:GetService("Workspace")

local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local GP=require(ReplicatedStorage:WaitForChild("GamepassConfig"))

local REQUIRED_REMOTES={
 "DataUpdate","Notify","OpenNPC","NPCAction","Attack","AttackFx","UseItem","UseSkill","SkillFx",
 "SpendSkill","PetAction","ShopAction","AdminAction","AdminData","DashRequest","CombatFeedback",
 "PartyAction","PartyData","GuildAction","GuildData","TradeAction","TradeData","WorldEventAction","WorldEventData",
 "StyleAction","StyleData","EvolutionAction","EvolutionData","GamepassAction","GamepassData","SprintAction","DefenseAction","DefenseFeedback"
}
local REQUIRED_SERVER={
 "PlayerData","PlayerDataService","CombatService","EnemyService","NPCService","PortalService","WeaponService",
 "PetService","ShopService","DungeonService","GamepassService","SecurityService","PartyService","GuildService",
 "TradeService","WorldEventService","StyleService","RealmSpawnService","MapCollisionService","AdvancedPhysicsService","SprintStaminaService","TreasureHuntService","RealmShrineService","DefenseService","DefenseController","CharacterRefinementService"
}

local lastReport=nil

local function countChildrenOfClass(parent,className)
 local n=0
 if parent then for _,x in ipairs(parent:GetChildren()) do if x:IsA(className) then n+=1 end end end
 return n
end

local function run()
 local errors,warnings,external={},{},{}
 local remotes=ReplicatedStorage:FindFirstChild("Remotes")
 if not remotes then
  table.insert(errors,"ReplicatedStorage.Remotes missing")
 else
  for _,name in ipairs(REQUIRED_REMOTES) do
   local r=remotes:FindFirstChild(name)
   if not r or not (r:IsA("RemoteEvent") or r:IsA("RemoteFunction")) then
    table.insert(errors,"Remote missing: "..name)
   end
  end
 end

 for _,name in ipairs(REQUIRED_SERVER) do
  if not script.Parent:FindFirstChild(name) then table.insert(errors,"Server service missing: "..name) end
 end

 local zones=Workspace:FindFirstChild("Zones")
 local portals=Workspace:FindFirstChild("Portals")
 local spawns=Workspace:FindFirstChild("RealmSpawns")
 local npcs=Workspace:FindFirstChild("NPCs")
 local dungeons=Workspace:FindFirstChild("Dungeons")
 local redesign=Workspace:FindFirstChild("AscensionRedesign")
 if not zones or #zones:GetChildren()<5 then table.insert(errors,"Five gameplay realms are not present") end
 if not portals or #portals:GetChildren()<10 then table.insert(errors,"Realm portal network incomplete") end
 if not spawns or countChildrenOfClass(spawns,"SpawnLocation")~=24 then table.insert(errors,"Expected 24 realm spawn points") end
 if not npcs or #npcs:GetChildren()<8 then table.insert(errors,"Core NPC roster incomplete") end
 if not dungeons or #dungeons:GetChildren()<5 then table.insert(errors,"Five dungeons are not built") end
 if not redesign then table.insert(errors,"AscensionRedesign map layer missing") end
 local treasure=Workspace:FindFirstChild("TreasureChests")
 if not treasure or #treasure:GetChildren()<12 then table.insert(errors,"Realm treasure network incomplete") end
 local shrines=Workspace:FindFirstChild("RealmShrines")
 if not shrines or #shrines:GetChildren()~=6 then table.insert(errors,"Six realm shrines are not active") end

 if #(Config.Zones or {})~=5 then table.insert(errors,"GameConfig must define five combat zones") end
 if not Config.Roles or not Config.Roles.Warrior or not Config.Roles.Archer or not Config.Roles.Mage then table.insert(errors,"Core roles incomplete") end
 if not Config.Quests or #Config.Quests<5 then table.insert(errors,"Quest progression incomplete") end
 if not Config.Weapons or not next(Config.Weapons) then table.insert(errors,"Weapon catalog empty") end
 if not Config.Pets or not next(Config.Pets) then table.insert(errors,"Pet catalog empty") end
 if not Config.Mounts or not next(Config.Mounts) then table.insert(errors,"Mount catalog empty") end

 local zeroPass=0
 for _,pass in ipairs(GP.Passes or {}) do
  if not pass.Id or pass.Id<=0 then
   zeroPass+=1
   table.insert(external,"Gamepass not created: "..tostring(pass.Name or pass.Key))
  end
 end
 local musicConfigured=0
 for _,id in pairs(Config.ZoneMusic or {}) do if type(id)=="string" and id~="" then musicConfigured+=1 end end
 if musicConfigured==0 then table.insert(external,"Zone music asset IDs not configured") end

 if Workspace:GetAttribute("CollisionWatchdogReady")~=true then table.insert(warnings,"Collision watchdog has not reported ready yet") end
 if Workspace:GetAttribute("AdvancedPhysicsReady")~=true then table.insert(warnings,"Advanced physics has not reported ready yet") end

 local coreReady=#errors==0
 local status=coreReady and (#warnings==0 and "READY" or "READY_WITH_WARNINGS") or "BLOCKED"
 lastReport={
  Status=status,CoreReady=coreReady,Errors=errors,Warnings=warnings,External=external,
  ExternalSetupCount=#external,ZeroGamepasses=zeroPass,MusicConfigured=musicConfigured,
  PlaceVersion=game.PlaceVersion,CheckedAt=os.time()
 }
 Workspace:SetAttribute("BuildHealth",status)
 Workspace:SetAttribute("BuildCoreReady",coreReady)
 Workspace:SetAttribute("BuildErrorCount",#errors)
 Workspace:SetAttribute("BuildWarningCount",#warnings)
 Workspace:SetAttribute("ExternalSetupCount",#external)
 Workspace:SetAttribute("HealthCheckedAt",lastReport.CheckedAt)
 if coreReady then
  print(("[Ascension] Release health: %s (%d external setup item%s)"):format(status,#external,#external==1 and "" or "s"))
 else
  warn("[Ascension] Release health BLOCKED: "..table.concat(errors," | "))
 end
 return lastReport
end

local bind=ServerStorage:FindFirstChild("GameHealthCheck")
if bind then bind:Destroy() end
bind=Instance.new("BindableFunction")
bind.Name="GameHealthCheck"
bind.OnInvoke=function() return run() end
bind.Parent=ServerStorage

task.delay(4,run)
task.spawn(function()
 while true do task.wait(60);run() end
end)

print("[Ascension] Release health monitor ready")
