local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Security = require(script.Parent:WaitForChild("SecurityService"))

local MAX_PARTY = 4
local INVITE_SECONDS = 30

local folder = ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
 local r=folder:FindFirstChild(name)
 if not r then r=Instance.new("RemoteEvent"); r.Name=name; r.Parent=folder end
 return r
end
local DataRemote=remote("PartyData")
local ActionRemote=remote("PartyAction")
local InviteRemote=remote("PartyInvite")

local parties={}
local membership={}
local invites={}
local counter=0

local function membersArray(party)
 local out={}
 for player in pairs(party.members) do
  if player.Parent then
   table.insert(out,{UserId=player.UserId,Name=player.Name,DisplayName=player.DisplayName,Leader=player==party.leader})
  end
 end
 table.sort(out,function(a,b) if a.Leader~=b.Leader then return a.Leader end return a.Name<b.Name end)
 return out
end

local function applyAttrs(player,party)
 if party then
  player:SetAttribute("PartyId",party.id)
  player:SetAttribute("PartyLeaderUserId",party.leader and party.leader.UserId or nil)
  local n=0 for p in pairs(party.members) do if p.Parent then n+=1 end end
  player:SetAttribute("PartySize",n)
 else
  player:SetAttribute("PartyId",nil)
  player:SetAttribute("PartyLeaderUserId",nil)
  player:SetAttribute("PartySize",nil)
 end
end

local function broadcast(party)
 if not party then return end
 local members=membersArray(party)
 local payload={PartyId=party.id,LeaderUserId=party.leader and party.leader.UserId or 0,Members=members,MaxSize=MAX_PARTY}
 for player in pairs(party.members) do
  if player.Parent then
   applyAttrs(player,party)
   DataRemote:FireClient(player,payload)
  end
 end
end

local function sendSolo(player)
 applyAttrs(player,nil)
 DataRemote:FireClient(player,{PartyId=nil,LeaderUserId=0,Members={},MaxSize=MAX_PARTY})
end

local function createParty(player)
 if membership[player] then return membership[player] end
 counter+=1
 local party={id=("%d:%d"):format(os.time(),counter),leader=player,members={[player]=true}}
 parties[party.id]=party
 membership[player]=party
 broadcast(party)
 return party
end

local function disband(party)
 for p in pairs(party.members) do
  membership[p]=nil
  if p.Parent then sendSolo(p) end
 end
 parties[party.id]=nil
end

local function removeMember(player,reason)
 local party=membership[player]
 if not party then sendSolo(player); return end
 party.members[player]=nil
 membership[player]=nil
 if player.Parent then sendSolo(player) end
 local remaining={}
 for p in pairs(party.members) do if p.Parent then table.insert(remaining,p) end end
 if #remaining==0 then
  parties[party.id]=nil
  return
 end
 if party.leader==player or not party.leader or not party.leader.Parent then
  table.sort(remaining,function(a,b) return a.UserId<b.UserId end)
  party.leader=remaining[1]
  if party.leader.Parent then
   InviteRemote:FireClient(party.leader,{System=true,Message="You are now the party leader."})
  end
 end
 broadcast(party)
end

local function partyCount(party)
 local n=0 for p in pairs(party.members) do if p.Parent then n+=1 end end
 return n
end

ActionRemote.OnServerEvent:Connect(function(player,action,a)
 if not Security.Allow(player,"PartyAction",12,3) then return end
 if type(action)~="string" then return end
 if action=="Refresh" then
  local party=membership[player]
  if party then broadcast(party) else sendSolo(player) end
 elseif action=="Create" then
  createParty(player)
 elseif action=="Invite" then
  local targetId=tonumber(a)
  local party=membership[player] or createParty(player)
  if party.leader~=player or not targetId then return end
  local target=Players:GetPlayerByUserId(targetId)
  if not target or target==player or membership[target] or partyCount(party)>=MAX_PARTY then return end
  invites[target]=invites[target] or {}
  invites[target][player.UserId]=os.clock()+INVITE_SECONDS
  InviteRemote:FireClient(target,{FromUserId=player.UserId,FromName=player.DisplayName,Expires=INVITE_SECONDS})
 elseif action=="Accept" then
  local leaderId=tonumber(a)
  if not leaderId or membership[player] then return end
  local exp=invites[player] and invites[player][leaderId]
  if not exp or exp<os.clock() then return end
  local leader=Players:GetPlayerByUserId(leaderId)
  local party=leader and membership[leader]
  if not party or party.leader~=leader or partyCount(party)>=MAX_PARTY then return end
  party.members[player]=true
  membership[player]=party
  invites[player]=nil
  broadcast(party)
 elseif action=="Decline" then
  local leaderId=tonumber(a)
  if leaderId and invites[player] then invites[player][leaderId]=nil end
 elseif action=="Leave" then
  removeMember(player,"Leave")
 elseif action=="Kick" then
  local targetId=tonumber(a)
  local party=membership[player]
  if not party or party.leader~=player or not targetId then return end
  local target=Players:GetPlayerByUserId(targetId)
  if target and target~=player and membership[target]==party then
   InviteRemote:FireClient(target,{System=true,Message="You were removed from the party."})
   removeMember(target,"Kick")
  end
 elseif action=="Promote" then
  local targetId=tonumber(a)
  local party=membership[player]
  if not party or party.leader~=player or not targetId then return end
  local target=Players:GetPlayerByUserId(targetId)
  if target and target~=player and membership[target]==party then
   party.leader=target
   broadcast(party)
  end
 end
end)

Players.PlayerRemoving:Connect(function(player)
 invites[player]=nil
 removeMember(player,"Disconnect")
 for target,map in pairs(invites) do map[player.UserId]=nil end
end)

Players.PlayerAdded:Connect(function(player) task.defer(sendSolo,player) end)
for _,p in ipairs(Players:GetPlayers()) do task.defer(sendSolo,p) end

local old=ServerStorage:FindFirstChild("GetPartyMembers")
if old then old:Destroy() end
local getParty=Instance.new("BindableFunction")
getParty.Name="GetPartyMembers"
getParty.Parent=ServerStorage
getParty.OnInvoke=function(player)
 local party=membership[player]
 if not party then return {player} end
 local out={}
 for p in pairs(party.members) do if p.Parent then table.insert(out,p) end end
 return out
end

print("[Ascension] Party service ready")
