-- Weapon mastery is earned only through verified EnemyService kill events.
-- Never accepts client-supplied points; no damage or entitlement modifiers.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local Rules=require(ReplicatedStorage:WaitForChild("WeaponMasteryRules"))
local function refresh(player)
 local data=PDS.Get(player)
 if not data or not player.Parent then return end
 local weapon=data.Equipped
 local amount=0
 if type(data.WeaponMastery)=="table" then
  amount=math.clamp(math.floor(tonumber(data.WeaponMastery[weapon]) or 0),0,Rules.MaxPoints)
 end
 player:SetAttribute("WeaponMasteryWeapon",weapon)
 player:SetAttribute("WeaponMasteryPoints",amount)
 player:SetAttribute("WeaponMasteryRank",Rules.Rank(amount))
 local affin=type(data.WeaponAffinities)=="table" and data.WeaponAffinities[weapon] or nil
 player:SetAttribute("WeaponForgeRank",type(affin)=="table" and math.clamp(math.floor(tonumber(affin.Reforge) or 0),0,3) or 0)
 local socket=type(affin)=="table" and affin.Socket or ""
 player:SetAttribute("WeaponSocket",(socket=="Fire" or socket=="Ice" or socket=="Lightning" or socket=="Void") and socket or "")
 player:SetAttribute("WeaponSoulbound",type(affin)=="table" and affin.Bound==true or false)
end
PDS.Changed:Connect(function(player,reason,kind,target)
 if reason=="Activity" and kind=="kill" then
  local data=PDS.Get(player)
  if not data or not player.Parent then return end
  local points=Rules.PointsForEnemy(Config,target)
  if points==0 then return end
  local weapon=data.Equipped
  if not Config.Weapons[weapon] or not data.Weapons[weapon] then return end
  if type(data.WeaponMastery)~="table" then data.WeaponMastery={} end
  local old=math.clamp(math.floor(tonumber(data.WeaponMastery[weapon]) or 0),0,Rules.MaxPoints)
  local nextValue=Rules.Earn(old,points)
  if nextValue==old then return end
  data.WeaponMastery[weapon]=nextValue
  refresh(player)
  local oldRank,newRank=Rules.Rank(old),Rules.Rank(nextValue)
  if newRank>oldRank then
   PDS.Notify(player,("Weapon mastery Rank %d: %s"):format(newRank,Config.Weapons[weapon].Name or weapon))
  end
  PDS.Push(player)
 elseif reason=="Loaded" or reason=="Gear" or reason=="Push" then
  refresh(player)
 end
end)
local function bind(player)
 player.CharacterAdded:Connect(function()
  task.delay(.35,function() if player.Parent then refresh(player) end end)
 end)
 task.defer(refresh,player)
end
Players.PlayerAdded:Connect(bind)
for _,player in ipairs(Players:GetPlayers())do bind(player)end
print("[Ascension] Weapon mastery service ready: verified NPC kills only")
