local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")

local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local Security=require(script.Parent:WaitForChild("SecurityService"))
local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))

local MAX_DISTANCE=40
local INVITE_SECONDS=30
local folder=ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
 local r=folder:FindFirstChild(name)
 if not r then r=Instance.new("RemoteEvent");r.Name=name;r.Parent=folder end
 return r
end
local DataRemote=remote("TradeData")
local ActionRemote=remote("TradeAction")
local InviteRemote=remote("TradeInvite")

local sessions={}
local invites={}
local nextId=0

local function blankOffer()
 return {Gold=0,Potion=0,Weapons={},Gear={},Pets={},Mounts={}}
end
local function copySet(t) local o={} for k,v in pairs(t or {}) do if v then o[k]=true end end return o end
local function copyOffer(o)
 return {Gold=o.Gold or 0,Potion=o.Potion or 0,Weapons=copySet(o.Weapons),Gear=copySet(o.Gear),Pets=copySet(o.Pets),Mounts=copySet(o.Mounts)}
end
local function countSet(t) local n=0 for _ in pairs(t or {}) do n+=1 end return n end
local function isFinite(n) return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge end

local function weaponModified(data,id)
 local a=data.WeaponAffinities and data.WeaponAffinities[id]
 return type(a)=="table" and (a.Bound==true or (tonumber(a.Reforge) or 0)>0 or (type(a.Socket)=="string" and a.Socket~=""))
end
local function sanitizedInventory(player)
 local d=PDS.Get(player)
 if not d then return {Gold=0,Potion=0,Weapons={},Gear={},Pets={},Mounts={}} end
 local out={Gold=d.Gold or 0,Potion=(d.Inventory and d.Inventory.Potion) or 0,Weapons={},Gear={},Pets={},Mounts={}}
 for id,v in pairs(d.Weapons or {}) do
  if v and id~=Config.StartingWeapon and id~=d.Equipped and not weaponModified(d,id) then table.insert(out.Weapons,id) end
 end
 for id,v in pairs(d.OwnedGear or {}) do
  local equipped=false for _,g in pairs(d.Gear or {}) do if g==id then equipped=true break end end
  if v and not equipped then table.insert(out.Gear,id) end
 end
 for id,v in pairs(d.OwnedPets or {}) do if v and id~=d.Pet then table.insert(out.Pets,id) end end
 for id,v in pairs(d.OwnedMounts or {}) do if v and id~=d.Mount then table.insert(out.Mounts,id) end end
 for _,list in pairs({out.Weapons,out.Gear,out.Pets,out.Mounts}) do table.sort(list) end
 return out
end

local function validateOffer(data,o)
 if not data or type(o)~="table" then return false,"Data unavailable" end
 local gold=math.floor(tonumber(o.Gold) or -1)
 local potion=math.floor(tonumber(o.Potion) or -1)
 if gold<0 or gold>(data.Gold or 0) then return false,"Gold offer is no longer available" end
 local havePotion=(data.Inventory and data.Inventory.Potion) or 0
 if potion<0 or potion>havePotion then return false,"Potion offer is no longer available" end
 if countSet(o.Weapons)+countSet(o.Gear)+countSet(o.Pets)+countSet(o.Mounts)>30 then return false,"Too many unique items" end
 for id in pairs(o.Weapons or {}) do
  if id==Config.StartingWeapon or not (data.Weapons and data.Weapons[id]) or data.Equipped==id or not Config.Weapons[id] or weaponModified(data,id) then return false,"Bound or modified weapons cannot be traded" end
 end
 for id in pairs(o.Gear or {}) do
  if not (data.OwnedGear and data.OwnedGear[id]) or not Config.FindGear(id) then return false,"A gear item cannot be traded" end
  for _,g in pairs(data.Gear or {}) do if g==id then return false,"Unequip gear before trading it" end end
 end
 for id in pairs(o.Pets or {}) do
  if not (data.OwnedPets and data.OwnedPets[id]) or not Config.Pets[id] or data.Pet==id then return false,"Unequip that pet before trading it" end
 end
 for id in pairs(o.Mounts or {}) do
  if not (data.OwnedMounts and data.OwnedMounts[id]) or not Config.Mounts[id] or data.Mount==id then return false,"Unequip that mount before trading it" end
 end
 return true
end

local function canReceive(data,o)
 for id in pairs(o.Weapons or {}) do if data.Weapons and data.Weapons[id] then return false,"Recipient already owns "..id end end
 for id in pairs(o.Gear or {}) do if data.OwnedGear and data.OwnedGear[id] then return false,"Recipient already owns "..id end end
 for id in pairs(o.Pets or {}) do if data.OwnedPets and data.OwnedPets[id] then return false,"Recipient already owns "..id end end
 for id in pairs(o.Mounts or {}) do if data.OwnedMounts and data.OwnedMounts[id] then return false,"Recipient already owns "..id end end
 return true
end

local function removeOffer(data,o)
 data.Gold-=o.Gold
 data.Inventory.Potion=(data.Inventory.Potion or 0)-o.Potion
 if data.Inventory.Potion<=0 then data.Inventory.Potion=nil end
 for id in pairs(o.Weapons) do data.Weapons[id]=nil;if data.WeaponAffinities then data.WeaponAffinities[id]=nil end end
 for id in pairs(o.Gear) do data.OwnedGear[id]=nil end
 for id in pairs(o.Pets) do data.OwnedPets[id]=nil end
 for id in pairs(o.Mounts) do data.OwnedMounts[id]=nil end
end
local function addOffer(data,o)
 data.Gold+=o.Gold
 data.Inventory.Potion=(data.Inventory.Potion or 0)+o.Potion
 for id in pairs(o.Weapons) do data.Weapons[id]=true end
 for id in pairs(o.Gear) do data.OwnedGear[id]=true end
 for id in pairs(o.Pets) do data.OwnedPets[id]=true end
 for id in pairs(o.Mounts) do data.OwnedMounts[id]=true end
end

local function other(session,p) return session.a==p and session.b or session.a end
local function offerFor(session,p) return session.offers[p] end
local function resetAgreement(session)
 session.locked[session.a]=false;session.locked[session.b]=false
 session.confirmed[session.a]=false;session.confirmed[session.b]=false
 session.revision+=1
end
local function playerSummary(p)
 return {UserId=p.UserId,Name=p.Name,DisplayName=p.DisplayName}
end
local function send(session)
 for _,p in ipairs({session.a,session.b}) do
  if p.Parent then
   local o=other(session,p)
   DataRemote:FireClient(p,{Active=true,Id=session.id,Revision=session.revision,Partner=playerSummary(o),YourOffer=copyOffer(session.offers[p]),TheirOffer=copyOffer(session.offers[o]),YourLocked=session.locked[p],TheirLocked=session.locked[o],YourConfirmed=session.confirmed[p],TheirConfirmed=session.confirmed[o],Inventory=sanitizedInventory(p)})
  end
 end
end
local function sendIdle(p) if p.Parent then DataRemote:FireClient(p,{Active=false,Inventory=sanitizedInventory(p)}) end end

local function endSession(session,message)
 if not session or session.ended then return end
 session.ended=true
 for _,p in ipairs({session.a,session.b}) do
  if sessions[p]==session then sessions[p]=nil end
  if p.Parent then
   p:SetAttribute("TradeActive",nil)
   DataRemote:FireClient(p,{Active=false,Message=message,Inventory=sanitizedInventory(p)})
  end
 end
end

local function distanceOkay(a,b)
 local ar=a.Character and a.Character:FindFirstChild("HumanoidRootPart")
 local br=b.Character and b.Character:FindFirstChild("HumanoidRootPart")
 return ar and br and (ar.Position-br.Position).Magnitude<=MAX_DISTANCE
end

local function execute(session)
 if session.ended then return end
 local a,b=session.a,session.b
 if not a.Parent or not b.Parent or not distanceOkay(a,b) then endSession(session,"Trade cancelled: players moved too far apart.");return end
 local ad,bd=PDS.Get(a),PDS.Get(b)
 local ao,bo=session.offers[a],session.offers[b]
 local ok,why=validateOffer(ad,ao);if not ok then endSession(session,"Trade cancelled: "..why);return end
 ok,why=validateOffer(bd,bo);if not ok then endSession(session,"Trade cancelled: "..why);return end
 ok,why=canReceive(bd,ao);if not ok then endSession(session,"Trade cancelled: "..why);return end
 ok,why=canReceive(ad,bo);if not ok then endSession(session,"Trade cancelled: "..why);return end
 -- No yields from this point until both inventories are mutated.
 removeOffer(ad,ao);removeOffer(bd,bo);addOffer(ad,bo);addOffer(bd,ao)
 PDS.Push(a);PDS.Push(b)
 task.spawn(PDS.Save,a);task.spawn(PDS.Save,b)
 endSession(session,"Trade completed.")
end

local function startSession(a,b)
 if sessions[a] or sessions[b] then return end
 nextId+=1
 local s={id=("%d:%d"):format(os.time(),nextId),a=a,b=b,offers={},locked={},confirmed={},revision=1}
 s.offers[a]=blankOffer();s.offers[b]=blankOffer();s.locked[a]=false;s.locked[b]=false;s.confirmed[a]=false;s.confirmed[b]=false
 sessions[a]=s;sessions[b]=s;a:SetAttribute("TradeActive",true);b:SetAttribute("TradeActive",true);send(s)
end

ActionRemote.OnServerEvent:Connect(function(player,action,a,b)
 if not Security.Allow(player,"TradeAction",15,3) then return end
 if type(action)~="string" then return end
 local s=sessions[player]
 if action=="Refresh" then if s then send(s) else sendIdle(player) end;return end
 if action=="Invite" then
  if s then return end
  local target=Players:GetPlayerByUserId(tonumber(a) or -1)
  if not target or target==player or sessions[target] or not distanceOkay(player,target) then return end
  invites[target]=invites[target] or {};invites[target][player.UserId]=os.clock()+INVITE_SECONDS
  InviteRemote:FireClient(target,{FromUserId=player.UserId,FromName=player.DisplayName,Expires=INVITE_SECONDS})
  return
 elseif action=="Accept" then
  if s then return end
  local inviterId=tonumber(a);local exp=inviterId and invites[player] and invites[player][inviterId]
  local inviter=inviterId and Players:GetPlayerByUserId(inviterId)
  if not exp or exp<os.clock() or not inviter or sessions[inviter] or not distanceOkay(player,inviter) then return end
  invites[player]=nil;startSession(inviter,player);return
 elseif action=="Decline" then local id=tonumber(a);if id and invites[player] then invites[player][id]=nil end;return
 elseif action=="Cancel" then if s then endSession(s,"Trade cancelled.") end;return end
 if not s or s.ended then return end
 if action=="SetGold" then
  local n=math.floor(tonumber(a) or -1);local d=PDS.Get(player);if n<0 or not d or n>d.Gold then return end
  s.offers[player].Gold=n;resetAgreement(s);send(s)
 elseif action=="SetPotion" then
  local n=math.floor(tonumber(a) or -1);local d=PDS.Get(player);local have=d and d.Inventory and (d.Inventory.Potion or 0) or 0;if n<0 or n>have then return end
  s.offers[player].Potion=n;resetAgreement(s);send(s)
 elseif action=="Toggle" then
  local kind,id=a,b;if type(kind)~="string" or type(id)~="string" or #id>80 then return end
  local mapName=({Weapon="Weapons",Gear="Gear",Pet="Pets",Mount="Mounts"})[kind];if not mapName then return end
  local offer=s.offers[player];offer[mapName][id]=offer[mapName][id] and nil or true
  local ok=validateOffer(PDS.Get(player),offer);if not ok then offer[mapName][id]=nil;return end
  resetAgreement(s);send(s)
 elseif action=="Lock" then
  local ok=validateOffer(PDS.Get(player),s.offers[player]);if not ok then return end
  s.locked[player]=not s.locked[player];s.confirmed[player]=false;s.confirmed[other(s,player)]=false;send(s)
 elseif action=="Confirm" then
  local o=other(s,player);if not s.locked[player] or not s.locked[o] then return end
  s.confirmed[player]=true;send(s)
  if s.confirmed[o] then execute(s) end
 end
end)

Players.PlayerRemoving:Connect(function(p)
 invites[p]=nil
 local s=sessions[p];if s then endSession(s,"Trade cancelled: a player left.") end
 for _,m in pairs(invites) do m[p.UserId]=nil end
end)

task.spawn(function()
 while true do
  task.wait(1)
  local seen={}
  for p,s in pairs(sessions) do
   if not seen[s] then seen[s]=true;if not s.ended and (not s.a.Parent or not s.b.Parent or not distanceOkay(s.a,s.b)) then endSession(s,"Trade cancelled: players moved too far apart.") end end
  end
 end
end)

local old=ServerStorage:FindFirstChild("TradeSelfTest");if old then old:Destroy() end
local selfTest=Instance.new("BindableFunction");selfTest.Name="TradeSelfTest";selfTest.Parent=ServerStorage
selfTest.OnInvoke=function()
 local weaponId
 for id in pairs(Config.Weapons or {}) do if id~=Config.StartingWeapon then weaponId=id break end end
 local gearId
 for _,items in pairs(Config.Gear or {}) do for id in pairs(items) do gearId=id break end if gearId then break end end
 local petId=next(Config.Pets or {})
 local mountId=next(Config.Mounts or {})
 assert(weaponId,"No trade-test weapon configured")
 local a={Gold=100,Inventory={Potion=5},Weapons={[weaponId]=true,[Config.StartingWeapon]=true},Equipped=Config.StartingWeapon,OwnedGear={},Gear={Armor="",Accessory=""},OwnedPets={},Pet="",OwnedMounts={},Mount=""}
 local b={Gold=50,Inventory={Potion=1},Weapons={[Config.StartingWeapon]=true},Equipped=Config.StartingWeapon,OwnedGear={},Gear={Armor="",Accessory=""},OwnedPets={},Pet="",OwnedMounts={},Mount=""}
 local ao={Gold=20,Potion=2,Weapons={[weaponId]=true},Gear={},Pets={},Mounts={}}
 if gearId then a.OwnedGear[gearId]=true;ao.Gear[gearId]=true end
 if petId then a.OwnedPets[petId]=true;ao.Pets[petId]=true end
 if mountId then a.OwnedMounts[mountId]=true;ao.Mounts[mountId]=true end
 local bo={Gold=10,Potion=1,Weapons={},Gear={},Pets={},Mounts={}}
 local ok1,why1=validateOffer(a,ao);local ok2,why2=validateOffer(b,bo);local ok3,why3=canReceive(b,ao);local ok4,why4=canReceive(a,bo)
 if not(ok1 and ok2 and ok3 and ok4) then return false,table.concat({tostring(why1),tostring(why2),tostring(why3),tostring(why4)}," | ") end
 removeOffer(a,ao);removeOffer(b,bo);addOffer(a,bo);addOffer(b,ao)
 local good=a.Gold==90 and b.Gold==60 and a.Inventory.Potion==4 and b.Inventory.Potion==2 and not a.Weapons[weaponId] and b.Weapons[weaponId]
 if gearId then good=good and not a.OwnedGear[gearId] and b.OwnedGear[gearId] end
 if petId then good=good and not a.OwnedPets[petId] and b.OwnedPets[petId] end
 if mountId then good=good and not a.OwnedMounts[mountId] and b.OwnedMounts[mountId] end
 return good,good and "all configured trade categories transferred" or "post-transfer assertion failed"
end
print("[Ascension] Trade service ready")
