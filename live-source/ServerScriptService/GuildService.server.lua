local Players=game:GetService("Players")
local DataStoreService=game:GetService("DataStoreService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local ServerStorage=game:GetService("ServerStorage")
local HttpService=game:GetService("HttpService")
local RunService=game:GetService("RunService")

local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local Security=require(script.Parent:WaitForChild("SecurityService"))

local CREATE_COST=2000
local MAX_MEMBERS=50
local INVITE_SECONDS=45
local studio=RunService:IsStudio()
local guildStore=DataStoreService:GetDataStore("Guilds_v1")
local nameStore=DataStoreService:GetDataStore("GuildNames_v1")
local studioGuilds,studioNames={},{}
local cache={}
local invites={}
local pendingXP={}

local folder=ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
 local r=folder:FindFirstChild(name)
 if not r then r=Instance.new("RemoteEvent"); r.Name=name; r.Parent=folder end
 return r
end
local DataRemote=remote("GuildData")
local ActionRemote=remote("GuildAction")
local InviteRemote=remote("GuildInvite")

local rankPower={Member=1,Officer=2,Owner=3}

local function copy(t)
 if type(t)~="table" then return t end
 local o={} for k,v in pairs(t) do o[k]=type(v)=="table" and copy(v) or v end
 return o
end

local function normalizeName(name)
 if type(name)~="string" then return nil end
 name=name:gsub("^%s+",""):gsub("%s+$",""):gsub("%s+"," ")
 if #name<3 or #name>20 or not name:match("^[%w _%-]+$") then return nil end
 return name,string.lower(name)
end

local function levelForXP(xp)
 local level=1
 while level<50 and xp>=math.floor(100*level^1.45) do
  xp-=math.floor(100*level^1.45)
  level+=1
 end
 return level,xp,math.floor(100*level^1.45)
end

local function getGuild(id)
 if not id or id=="" then return nil end
 if cache[id] then return cache[id] end
 if studio then cache[id]=studioGuilds[id]; return cache[id] end
 local ok,value=pcall(function() return guildStore:GetAsync("Guild_"..id) end)
 if ok and type(value)=="table" then cache[id]=value; return value end
 return nil
end

local function updateGuild(id,mutate)
 if studio then
  local nextValue=mutate(copy(studioGuilds[id]))
  if nextValue then studioGuilds[id]=nextValue; cache[id]=nextValue; return true,nextValue end
  return false,studioGuilds[id]
 end
 local last
 for attempt=1,3 do
  local ok,value=pcall(function()
   return guildStore:UpdateAsync("Guild_"..id,function(old)
    return mutate(type(old)=="table" and old or nil)
   end)
  end)
  if ok and type(value)=="table" then cache[id]=value; return true,value end
  last=value
  task.wait(attempt)
 end
 warn("Guild update failed "..id..": "..tostring(last))
 return false,nil
end

local function reserveName(key,id)
 if studio then if studioNames[key] then return false end; studioNames[key]=id; return true end
 local ok,value=pcall(function()
  return nameStore:UpdateAsync("Name_"..key,function(old) return old or id end)
 end)
 return ok and value==id
end

local function releaseName(key,id)
 if studio then if studioNames[key]==id then studioNames[key]=nil end; return end
 pcall(function()
  nameStore:UpdateAsync("Name_"..key,function(old) if old==id then return nil end return old end)
 end)
end

local function guildMemberCount(g)
 local n=0 for _ in pairs(g.Members or {}) do n+=1 end return n
end

local function dataGuild(player)
 local d=PDS.Get(player)
 if not d then return nil,nil end
 d.Guild=d.Guild or {Id="",Rank=""}
 return d,d.Guild
end

local function setMembership(player,id,rank)
 local data,g=dataGuild(player)
 if not data then return end
 g.Id=id or ""
 g.Rank=rank or ""
 if g.Id=="" then
  player:SetAttribute("GuildId",nil)
  player:SetAttribute("GuildName",nil)
  player:SetAttribute("GuildRank",nil)
  player:SetAttribute("GuildLevel",nil)
 end
 PDS.Push(player)
end

local function applyAttrs(player,guild,rank)
 if guild then
  player:SetAttribute("GuildId",guild.Id)
  player:SetAttribute("GuildName",guild.Name)
  player:SetAttribute("GuildRank",rank)
  player:SetAttribute("GuildLevel",guild.Level or 1)
 else
  player:SetAttribute("GuildId",nil); player:SetAttribute("GuildName",nil); player:SetAttribute("GuildRank",nil); player:SetAttribute("GuildLevel",nil)
 end
end

local function payload(player)
 local data,g=dataGuild(player)
 if not data or not g or g.Id=="" then return {Guild=nil,CreateCost=CREATE_COST,MaxMembers=MAX_MEMBERS,Studio=studio} end
 local guild=getGuild(g.Id)
 if not guild or not guild.Members or not guild.Members[tostring(player.UserId)] then
  g.Id=""; g.Rank=""; PDS.Push(player); applyAttrs(player,nil,nil)
  return {Guild=nil,CreateCost=CREATE_COST,MaxMembers=MAX_MEMBERS,Studio=studio}
 end
 local members={}
 for uid,m in pairs(guild.Members) do table.insert(members,{UserId=tonumber(uid),Name=m.Name or uid,Rank=m.Rank or "Member"}) end
 table.sort(members,function(a,b) local ap=rankPower[a.Rank] or 0; local bp=rankPower[b.Rank] or 0; if ap~=bp then return ap>bp end return a.Name<b.Name end)
 local level,progress,need=levelForXP(guild.XP or 0)
 guild.Level=level
 g.Rank=guild.Members[tostring(player.UserId)].Rank or g.Rank
 applyAttrs(player,guild,g.Rank)
 return {Guild={Id=guild.Id,Name=guild.Name,Level=level,XP=guild.XP or 0,Progress=progress,Need=need,Members=members,Rank=g.Rank,MaxMembers=MAX_MEMBERS},CreateCost=CREATE_COST,Studio=studio}
end

local function send(player)
 if player.Parent then DataRemote:FireClient(player,payload(player)) end
end
local function broadcast(id)
 for _,p in ipairs(Players:GetPlayers()) do local _,g=dataGuild(p); if g and g.Id==id then send(p) end end
end

local function createGuild(player,name,bypass)
 local data,g=dataGuild(player)
 if not data or g.Id~="" then return end
 local display,key=normalizeName(name)
 if not display then PDS.Notify(player,"Guild names must be 3-20 letters/numbers/spaces."); return end
 if not bypass and data.Gold<CREATE_COST then PDS.Notify(player,"You need "..CREATE_COST.." gold to create a guild."); return end
 local id=HttpService:GenerateGUID(false)
 if not reserveName(key,id) then PDS.Notify(player,"That guild name is already taken."); return end
 local record={Id=id,Name=display,NameKey=key,OwnerUserId=player.UserId,Level=1,XP=0,CreatedAt=os.time(),Members={[tostring(player.UserId)]={Name=player.Name,Rank="Owner",JoinedAt=os.time()}}}
 local ok
 if studio then studioGuilds[id]=record; cache[id]=record; ok=true else
  ok=pcall(function() guildStore:SetAsync("Guild_"..id,record) end)
 end
 if not ok then releaseName(key,id); PDS.Notify(player,"Guild creation failed. Try again."); return end
 if not bypass then data.Gold-=CREATE_COST end
 setMembership(player,id,"Owner")
 send(player)
 PDS.Notify(player,"Guild created: "..display)
end

local function leaveGuild(player)
 local data,g=dataGuild(player); if not data or g.Id=="" then return end
 local guild=getGuild(g.Id); if not guild then setMembership(player,"",""); send(player); return end
 local uid=tostring(player.UserId)
 local member=guild.Members and guild.Members[uid]
 if not member then setMembership(player,"",""); send(player); return end
 if member.Rank=="Owner" and guildMemberCount(guild)>1 then PDS.Notify(player,"Transfer ownership before leaving the guild."); return end
 if member.Rank=="Owner" then
  local id,key=guild.Id,guild.NameKey
  if studio then studioGuilds[id]=nil; cache[id]=nil else pcall(function() guildStore:RemoveAsync("Guild_"..id) end) end
  releaseName(key,id)
  setMembership(player,"",""); send(player)
  return
 end
 updateGuild(g.Id,function(old) if not old then return nil end; old.Members[uid]=nil; return old end)
 setMembership(player,"",""); send(player); broadcast(g.Id)
end

local function changeRank(actor,targetId,newRank)
 local _,ag=dataGuild(actor); if not ag or ag.Id=="" then return end
 local guild=getGuild(ag.Id); if not guild then return end
 local actorM=guild.Members[tostring(actor.UserId)]
 local targetM=guild.Members[tostring(targetId)]
 if not actorM or not targetM or actor.UserId==targetId then return end
 if actorM.Rank~="Owner" then return end
 if newRank=="Owner" then
  local target=Players:GetPlayerByUserId(targetId)
  updateGuild(guild.Id,function(old)
   if not old then return nil end
   old.Members[tostring(actor.UserId)].Rank="Officer"
   old.Members[tostring(targetId)].Rank="Owner"
   old.OwnerUserId=targetId
   return old
  end)
  local ad,agd=dataGuild(actor); if agd then agd.Rank="Officer"; PDS.Push(actor) end
  if target then local td,tg=dataGuild(target); if tg then tg.Rank="Owner"; PDS.Push(target) end end
  broadcast(guild.Id)
 elseif newRank=="Officer" or newRank=="Member" then
  updateGuild(guild.Id,function(old) if not old then return nil end; old.Members[tostring(targetId)].Rank=newRank; return old end)
  local target=Players:GetPlayerByUserId(targetId)
  if target then local td,tg=dataGuild(target); if tg then tg.Rank=newRank; PDS.Push(target) end end
  broadcast(guild.Id)
 end
end

ActionRemote.OnServerEvent:Connect(function(player,action,a,b)
 if not Security.Allow(player,"GuildAction",10,4) then return end
 if type(action)~="string" then return end
 if action=="Refresh" then send(player)
 elseif action=="Create" then createGuild(player,a,false)
 elseif action=="StudioCreate" and studio then createGuild(player,a,true)
 elseif action=="Leave" then leaveGuild(player)
 elseif action=="Invite" then
  local targetId=tonumber(a); local _,g=dataGuild(player); if not targetId or not g or g.Id=="" then return end
  local guild=getGuild(g.Id); local me=guild and guild.Members[tostring(player.UserId)]
  if not guild or not me or (rankPower[me.Rank] or 0)<2 or guildMemberCount(guild)>=MAX_MEMBERS then return end
  local target=Players:GetPlayerByUserId(targetId); local _,tg=target and dataGuild(target)
  if not target or (tg and tg.Id~="") then return end
  invites[target]=invites[target] or {}
  invites[target][player.UserId]={GuildId=g.Id,Expires=os.clock()+INVITE_SECONDS}
  InviteRemote:FireClient(target,{FromUserId=player.UserId,FromName=player.DisplayName,GuildName=guild.Name,Expires=INVITE_SECONDS})
 elseif action=="Accept" then
  local inviterId=tonumber(a); local data,g=dataGuild(player); if not inviterId or not data or g.Id~="" then return end
  local inv=invites[player] and invites[player][inviterId]; if not inv or inv.Expires<os.clock() then return end
  local guild=getGuild(inv.GuildId); if not guild or guildMemberCount(guild)>=MAX_MEMBERS then return end
  local ok,new=updateGuild(guild.Id,function(old) if not old or guildMemberCount(old)>=MAX_MEMBERS then return nil end; old.Members[tostring(player.UserId)]={Name=player.Name,Rank="Member",JoinedAt=os.time()}; return old end)
  if ok then setMembership(player,guild.Id,"Member"); invites[player]=nil; send(player); broadcast(guild.Id) end
 elseif action=="Decline" then local id=tonumber(a); if invites[player] and id then invites[player][id]=nil end
 elseif action=="Promote" then changeRank(player,tonumber(a),"Officer")
 elseif action=="Demote" then changeRank(player,tonumber(a),"Member")
 elseif action=="Transfer" then changeRank(player,tonumber(a),"Owner")
 elseif action=="Kick" then
  local targetId=tonumber(a); local _,g=dataGuild(player); if not targetId or not g or g.Id=="" then return end
  local guild=getGuild(g.Id); if not guild then return end
  local me=guild.Members[tostring(player.UserId)]; local tm=guild.Members[tostring(targetId)]
  if not me or not tm or targetId==player.UserId or (rankPower[me.Rank] or 0)<2 or (rankPower[me.Rank] or 0)<=(rankPower[tm.Rank] or 0) then return end
  updateGuild(guild.Id,function(old) if not old then return nil end; old.Members[tostring(targetId)]=nil; return old end)
  local target=Players:GetPlayerByUserId(targetId)
  if target then setMembership(target,"",""); send(target); InviteRemote:FireClient(target,{System=true,Message="You were removed from the guild."}) end
  broadcast(guild.Id)
 end
end)

local function addXP(player,amount)
 amount=math.max(0,math.floor(tonumber(amount) or 0)); if amount<=0 then return end
 local _,g=dataGuild(player); if not g or g.Id=="" then return end
 local guild=getGuild(g.Id); if not guild then return end
 if studio then
  guild.XP=(guild.XP or 0)+amount; guild.Level=levelForXP(guild.XP); studioGuilds[g.Id]=guild; cache[g.Id]=guild; broadcast(g.Id)
 else
  pendingXP[g.Id]=(pendingXP[g.Id] or 0)+amount
  guild.XP=(guild.XP or 0)+amount; guild.Level=levelForXP(guild.XP); broadcast(g.Id)
 end
end

local old=ServerStorage:FindFirstChild("GuildAddXP"); if old then old:Destroy() end
local xpEvent=Instance.new("BindableEvent"); xpEvent.Name="GuildAddXP"; xpEvent.Parent=ServerStorage; xpEvent.Event:Connect(addXP)

local function flush(id)
 local delta=pendingXP[id] or 0; if delta<=0 then return end
 pendingXP[id]=0
 local ok=updateGuild(id,function(old) if not old then return nil end; old.XP=(old.XP or 0)+delta; old.Level=levelForXP(old.XP); return old end)
 if not ok then pendingXP[id]=(pendingXP[id] or 0)+delta end
end

if not studio then
 task.spawn(function() while true do task.wait(30); for id in pairs(pendingXP) do flush(id) end end end)
 game:BindToClose(function() for id in pairs(pendingXP) do flush(id) end end)
end

PDS.Changed:Connect(function(player,reason)
 if reason=="Loaded" then
  local _,g=dataGuild(player)
  if g and g.Id~="" then
   local guild=getGuild(g.Id)
   local member=guild and guild.Members and guild.Members[tostring(player.UserId)]
   if member then g.Rank=member.Rank or g.Rank; applyAttrs(player,guild,g.Rank) else g.Id=""; g.Rank=""; PDS.Push(player) end
  end
  send(player)
 elseif reason=="Push" then send(player) end
end)

Players.PlayerAdded:Connect(function(p) task.delay(2,function() if p.Parent then send(p) end end) end)
Players.PlayerRemoving:Connect(function(p) invites[p]=nil end)
for _,p in ipairs(Players:GetPlayers()) do task.delay(2,function() if p.Parent then send(p) end end) end
print("[Ascension] Guild service ready")
