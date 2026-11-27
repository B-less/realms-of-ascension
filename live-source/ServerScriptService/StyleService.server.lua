local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")

local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local Security=require(script.Parent:WaitForChild("SecurityService"))

local folder=ReplicatedStorage:WaitForChild("Remotes")
local function remote(name)
 local r=folder:FindFirstChild(name)
 if not r then r=Instance.new("RemoteEvent");r.Name=name;r.Parent=folder end
 return r
end
local DataRemote=remote("StyleData")
local ActionRemote=remote("StyleAction")

local function copy(t)
 local o={} for k,v in pairs(t or {}) do o[k]=type(v)=="table" and copy(v) or v end return o
end

local function sanitizeAvatar(av,data)
 local out={
  Custom=av.Custom==true,
  SkinIdx=math.clamp(math.floor(tonumber(av.SkinIdx) or 1),1,#Config.SkinTones),
  ShirtIdx=math.clamp(math.floor(tonumber(av.ShirtIdx) or 0),0,#Config.OutfitColors),
  PantsIdx=math.clamp(math.floor(tonumber(av.PantsIdx) or 0),0,#Config.OutfitColors),
  Scale=math.clamp(tonumber(av.Scale) or 1,Config.AvatarScale.Min,Config.AvatarScale.Max),
  Hat="",Cape="",Aura="",
 }
 for _,slot in ipairs({"Hat","Cape","Aura"}) do
  local id=type(av[slot])=="string" and av[slot] or ""
  if id~="" and Config.CosmeticById[slot][id] and data.OwnedCosmetics[id] then out[slot]=id end
 end
 return out
end

local function summary(player)
 local data=PDS.Get(player)
 if not data then return nil end
 data.AvatarPresets=data.AvatarPresets or {}
 return {Avatar=copy(data.Avatar),Presets=copy(data.AvatarPresets),OwnedCosmetics=copy(data.OwnedCosmetics),SkinCount=#Config.SkinTones,ColorCount=#Config.OutfitColors,ScaleMin=Config.AvatarScale.Min,ScaleMax=Config.AvatarScale.Max}
end
local function send(player)local p=summary(player);if p then DataRemote:FireClient(player,p) end end
local function apply(player,data,av)
 data.Avatar=sanitizeAvatar(av,data)
 player:SetAttribute("StyleRevision",(player:GetAttribute("StyleRevision") or 0)+1)
 player:SetAttribute("CustomStyle",data.Avatar.Custom)
 PDS.Push(player);PDS.Fire(player,"Avatar");send(player)
end
local function cycleIndex(v,count,delta,allowZero)
 local min=allowZero and 0 or 1
 v=math.floor(tonumber(v) or min)+delta
 if v>count then v=min elseif v<min then v=count end
 return v
end
local function cycleCosmetic(data,slot,delta)
 local ids={""}
 for _,def in ipairs(Config.Cosmetics[slot] or {}) do if data.OwnedCosmetics[def.Id] then table.insert(ids,def.Id) end end
 local current=data.Avatar[slot] or "";local idx=1
 for i,id in ipairs(ids) do if id==current then idx=i break end end
 idx+=delta;if idx>#ids then idx=1 elseif idx<1 then idx=#ids end
 return ids[idx]
end

ActionRemote.OnServerEvent:Connect(function(player,action,a)
 if not Security.Allow(player,"StyleAction",15,3) then return end
 if type(action)~="string" then return end
 local data=PDS.Get(player);if not data then return end
 data.AvatarPresets=data.AvatarPresets or {}
 if action=="Refresh" then send(player)
 elseif action=="RobloxOutfit" then
  local av=copy(data.Avatar);av.Custom=false;av.Hat="";av.Cape="";av.Aura="";apply(player,data,av)
 elseif action=="Randomize" then
  local av=copy(data.Avatar);av.Custom=true;av.SkinIdx=math.random(1,#Config.SkinTones);av.ShirtIdx=math.random(1,#Config.OutfitColors);av.PantsIdx=math.random(1,#Config.OutfitColors);av.Scale=math.random(math.floor(Config.AvatarScale.Min*100),math.floor(Config.AvatarScale.Max*100))/100;apply(player,data,av)
 elseif action=="CycleSkin" then local av=copy(data.Avatar);av.Custom=true;av.SkinIdx=cycleIndex(av.SkinIdx,#Config.SkinTones,tonumber(a) or 1,false);apply(player,data,av)
 elseif action=="CycleShirt" then local av=copy(data.Avatar);av.Custom=true;av.ShirtIdx=cycleIndex(av.ShirtIdx,#Config.OutfitColors,tonumber(a) or 1,true);apply(player,data,av)
 elseif action=="CyclePants" then local av=copy(data.Avatar);av.Custom=true;av.PantsIdx=cycleIndex(av.PantsIdx,#Config.OutfitColors,tonumber(a) or 1,true);apply(player,data,av)
 elseif action=="Scale" then local av=copy(data.Avatar);av.Custom=true;av.Scale=math.clamp((tonumber(av.Scale) or 1)+(tonumber(a) or 0),Config.AvatarScale.Min,Config.AvatarScale.Max);apply(player,data,av)
 elseif action=="CycleHat" or action=="CycleCape" or action=="CycleAura" then local slot=action:sub(6);local av=copy(data.Avatar);av[slot]=cycleCosmetic(data,slot,tonumber(a) or 1);apply(player,data,av)
 elseif action=="SavePreset" then
  local slot=math.floor(tonumber(a) or 0);if slot<1 or slot>3 then return end
  data.AvatarPresets[tostring(slot)]=sanitizeAvatar(data.Avatar,data);PDS.Push(player);send(player);PDS.Notify(player,"Appearance preset "..slot.." saved.")
 elseif action=="LoadPreset" then
  local slot=math.floor(tonumber(a) or 0);local preset=data.AvatarPresets[tostring(slot)];if slot<1 or slot>3 or type(preset)~="table" then return end
  apply(player,data,preset);PDS.Notify(player,"Appearance preset "..slot.." loaded.")
 elseif action=="DeletePreset" then local slot=math.floor(tonumber(a) or 0);if slot>=1 and slot<=3 then data.AvatarPresets[tostring(slot)]=nil;PDS.Push(player);send(player) end
 end
end)

PDS.Changed:Connect(function(player,reason)if reason=="Loaded" then player:SetAttribute("CustomStyle",(PDS.Get(player).Avatar or {}).Custom==true);send(player)end end)
Players.PlayerAdded:Connect(function(p)task.delay(2,function()if p.Parent then send(p)end end)end)
print("[Ascension] Style service ready")
