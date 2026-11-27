-- Admin tools. Every action is checked on the server: the panel is only a remote control.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local Security = require(script.Parent:WaitForChild("SecurityService"))
local Remotes = PDS.Remotes

local banStore = DataStoreService:GetDataStore("AdminBans_v1")
local startTime = os.time()
local actionLog = {}
local bans = {} -- userId -> { Name, Reason, By } for bans seen on this server
local god, frozen = {}, {}

local function isAdmin(player, strict)
	if RunService:IsStudio() and not strict then
		return true -- everyone testing in Studio can use the panel
	end
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
		return true
	end
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(function()
			return player:GetRankInGroup(game.CreatorId)
		end)
		if ok and rank >= 250 then
			return true
		end
	end
	for _, id in ipairs(Config.AdminIds) do
		if id == player.UserId then
			return true
		end
	end
	return false
end

local function addLog(admin, text)
	table.insert(actionLog, 1, ("%s  %s: %s"):format(os.date("!%H:%M:%S"), admin.Name, text))
	while #actionLog > 40 do
		table.remove(actionLog)
	end
	print("[Admin] " .. admin.Name .. ": " .. text)
end

local function zoneNameAt(pos)
	for _, z in ipairs(Config.Zones) do
		if math.abs(pos.X - z.Center.X) < z.Size / 2 + 20 and math.abs(pos.Z - z.Center.Z) < z.Size / 2 + 20 then
			return z.Name
		end
	end
	return "Village"
end

local function buildInfo()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local d = PDS.Get(p)
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		table.insert(list, {
			UserId = p.UserId, Name = p.Name,
			Level = d and d.Level or 0, Role = d and d.Role or "-", Gold = d and d.Gold or 0,
			Zone = hrp and zoneNameAt(hrp.Position) or "-", God = god[p] == true, Frozen = frozen[p] == true,
		})
	end
	local enemies, total = {}, 0
	local folder = Workspace:FindFirstChild("Enemies")
	if folder then
		for _, m in ipairs(folder:GetChildren()) do
			enemies[m.Name] = (enemies[m.Name] or 0) + 1
			total += 1
		end
	end
	local banList = {}
	for id, b in pairs(bans) do
		table.insert(banList, { UserId = id, Name = b.Name, Reason = b.Reason })
	end
	local until_ = Workspace:GetAttribute("XPUntil") or 0
	return {
		Players = list, EnemyTotal = total, Enemies = enemies, Uptime = os.time() - startTime,
		Memory = math.floor(collectgarbage("count") / 1024), PlaceVersion = game.PlaceVersion,
		XPMult = until_ > os.time() and (Workspace:GetAttribute("XPMult") or 1) or 1, XPLeft = math.max(0, until_ - os.time()),
		NoSave = Workspace:GetAttribute("NoSave") == true, Bans = banList, Log = actionLog,
	}
end

local function groundNear(pos)
	local hit = Workspace:Raycast(pos + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0))
	return hit and hit.Position or pos
end

-- bans: checked when someone joins
Players.PlayerAdded:Connect(function(player)
	local ok, entry = pcall(function()
		return banStore:GetAsync("Ban_" .. player.UserId)
	end)
	if ok and entry then
		player:Kick("You are banned from this game. Reason: " .. tostring(entry.Reason))
	end
end)

Players.PlayerRemoving:Connect(function(player)
	god[player] = nil
	frozen[player] = nil
end)

local function clampInt(v, lo, hi)
	if type(v) ~= "number" or v ~= v then
		return nil
	end
	return math.clamp(math.floor(v), lo, hi)
end

-- ===== account editor: every edit is validated against the real game data =====
local NUMERIC = {
	Level = { 1, Config.MaxLevel }, XP = { 0, 1000000000 }, Gold = { 0, 1000000000 },
	Kills = { 0, 1000000000 }, FreeRolls = { 0, 1000 },
}
local SET_LISTS = { Skins = Config.SkinById, OwnedPets = Config.Pets, OwnedMounts = Config.Mounts, Weapons = Config.Weapons }

local function validSetId(setName, id)
	if type(id) ~= "string" then
		return false
	end
	if setName == "OwnedCosmetics" then
		for slot in pairs(Config.CosmeticById) do
			if Config.CosmeticById[slot][id] then
				return true
			end
		end
		return false
	elseif setName == "OwnedGear" then
		return Config.FindGear(id) ~= nil
	end
	return SET_LISTS[setName] ~= nil and SET_LISTS[setName][id] ~= nil
end

local function sendAccount(admin, target)
	local snap = PDS.Snapshot(target)
	if snap then
		snap.Name, snap.UserId = target.Name, target.UserId
		Remotes.AdminData:FireClient(admin, "Account", snap)
	end
end

-- returns a short description of what changed, or nil if the edit was rejected
local function applyEdit(target, data, kind, key, value, extra)
	if kind == "num" and NUMERIC[key] then
		local v = clampInt(value, NUMERIC[key][1], NUMERIC[key][2])
		if not v then return nil end
		data[key] = v
		if key == "Level" then
			data.XP = 0
			PDS.Push(target)
			PDS.Fire(target, "LevelUp")
		else
			PDS.Push(target)
		end
		return ("%s = %d"):format(key, v)

	elseif kind == "pity" and (key == "Epic" or key == "Legend") then
		local v = clampInt(value, 0, 100)
		if not v then return nil end
		data.Pity[key] = v
		PDS.Push(target)
		return ("pity %s = %d"):format(key, v)

	elseif kind == "role" then
		if value == "None" then
			data.Role = "None"
			PDS.Push(target)
			PDS.Fire(target, "Role")
		elseif type(value) == "string" and Config.Roles[value] then
			PDS.SetRole(target, value)
		else
			return nil
		end
		return "role = " .. tostring(value)

	elseif kind == "toggle" and type(value) == "boolean" and validSetId(key, extra) then
		data[key][extra] = value or nil
		if not value then
			-- taking something away also unequips it
			if key == "Skins" and data.Skin == extra then data.Skin = "" end
			if key == "OwnedPets" and data.Pet == extra then data.Pet = "" end
			if key == "OwnedMounts" and data.Mount == extra then
				data.Mount = ""
				data.Mounted = false
			end
			if key == "Weapons" then
				if extra == Config.StartingWeapon then
					data.Weapons[extra] = true
					return nil
				end
				if data.Equipped == extra then data.Equipped = Config.StartingWeapon end
			end
			if key == "OwnedCosmetics" then
				for _, slot in ipairs({ "Hat", "Cape", "Aura" }) do
					if data.Avatar[slot] == extra then data.Avatar[slot] = "" end
				end
			end
			if key == "OwnedGear" then
				for _, slot in ipairs({ "Armor", "Accessory" }) do
					if data.Gear[slot] == extra then data.Gear[slot] = "" end
				end
			end
		end
		PDS.Push(target)
		PDS.Fire(target, "Gear")
		PDS.Fire(target, "Avatar")
		PDS.Fire(target, "Companion")
		return ("%s %s %s"):format(value and "gave" or "removed", key, extra)

	elseif kind == "equip" and type(value) == "string" then
		if key == "Skin" then
			if value ~= "" and not data.Skins[value] then return nil end
			data.Skin = value
		elseif key == "Pet" then
			if value ~= "" and not Config.Pets[value] then return nil end
			if value ~= "" then data.OwnedPets[value] = true end
			PDS.SetCompanion(target, "Pet", value)
		elseif key == "Mount" then
			if value ~= "" and not Config.Mounts[value] then return nil end
			if value ~= "" then data.OwnedMounts[value] = true end
			PDS.SetCompanion(target, "Mount", value)
		elseif key == "Weapon" then
			if not Config.Weapons[value] then return nil end
			data.Weapons[value] = true
			data.Equipped = value
		elseif key == "Armor" or key == "Accessory" then
			if value ~= "" and not (Config.Gear[key] and Config.Gear[key][value]) then return nil end
			if value ~= "" then data.OwnedGear[value] = true end
			data.Gear[key] = value
		elseif key == "Hat" or key == "Cape" or key == "Aura" then
			if value ~= "" and not Config.CosmeticById[key][value] then return nil end
			if value ~= "" then data.OwnedCosmetics[value] = true end
			data.Avatar[key] = value
		else
			return nil
		end
		PDS.Push(target)
		PDS.Fire(target, "Gear")
		PDS.Fire(target, "Avatar")
		return ("equipped %s = %s"):format(key, value == "" and "none" or value)

	elseif kind == "rank" and data.SkillRanks[key] ~= nil then
		local v = clampInt(value, 0, Config.MaxSkillRank)
		if not v then return nil end
		data.SkillRanks[key] = v
		PDS.Push(target)
		return ("skill %s rank %d"):format(key, v)

	elseif kind == "mod" and Config.ModByKey[key] and type(value) == "number" and value == value then
		local def = Config.ModByKey[key]
		local v = math.floor(math.clamp(value, def.Min, def.Max) * 100 + 0.5) / 100
		data.Mods[key] = v
		PDS.Push(target)
		PDS.Fire(target, "Gear") -- re-applies health and speed
		return ("%s modifier x%.2f"):format(key, v)

	elseif kind == "quest" and type(key) == "string" and Config.GetQuest(key) then
		local quest = Config.GetQuest(key)
		if value == "none" then
			data.Quests[key] = nil
		elseif value == "active" then
			data.Quests[key] = { state = "active", progress = clampInt(extra, 0, quest.Count) or 0 }
		elseif value == "done" then
			data.Quests[key] = { state = "done", progress = quest.Count }
		else
			return nil
		end
		PDS.Push(target)
		return ("quest %s = %s"):format(key, value)

	elseif kind == "bulk" then
		if key == "UnlockAll" then
			for _, sk in ipairs(Config.Skins) do data.Skins[sk.Id] = true end
			for id in pairs(Config.Pets) do data.OwnedPets[id] = true end
			for id in pairs(Config.Mounts) do data.OwnedMounts[id] = true end
			for id in pairs(Config.Weapons) do data.Weapons[id] = true end
			for slot, list in pairs(Config.Gear) do
				for id in pairs(list) do data.OwnedGear[id] = true end
			end
			for _, list in pairs(Config.Cosmetics) do
				for _, it in ipairs(list) do data.OwnedCosmetics[it.Id] = true end
			end
		elseif key == "CompleteQuests" then
			for _, q in ipairs(Config.Quests) do
				data.Quests[q.Id] = { state = "done", progress = q.Count }
			end
		elseif key == "ResetMods" then
			for k in pairs(data.Mods) do data.Mods[k] = 1 end
		elseif key == "MaxSkills" then
			for k in pairs(data.SkillRanks) do data.SkillRanks[k] = Config.MaxSkillRank end
		else
			return nil
		end
		PDS.Push(target)
		PDS.Fire(target, "Gear")
		PDS.Fire(target, "Avatar")
		PDS.Fire(target, "Companion")
		return "bulk: " .. key
	end
	return nil
end


local PowerCooldowns={blackhole=25,timestop=45,dragonwrath=20,worldbreaker=30,shadowemperor=10,divine=10,phantomrush=15,demonlord=10,realitybreak=35,thundergod=25,apocalypse=60,rift=20}
local PowerColors={blackhole=Color3.fromRGB(125,0,255),timestop=Color3.fromRGB(80,150,255),dragonwrath=Color3.fromRGB(255,80,0),worldbreaker=Color3.fromRGB(255,160,0),shadowemperor=Color3.fromRGB(100,0,180),divine=Color3.fromRGB(255,220,70),phantomrush=Color3.fromRGB(0,255,200),demonlord=Color3.fromRGB(220,20,20),realitybreak=Color3.fromRGB(0,220,255),thundergod=Color3.fromRGB(0,140,255),apocalypse=Color3.fromRGB(255,60,0),rift=Color3.fromRGB(160,0,255)}
local powerTimes,powerBusy={},{}
local powerRemote=ReplicatedStorage:WaitForChild("Remotes"):FindFirstChild("AdminPowerFX")
if not powerRemote then powerRemote=Instance.new("RemoteEvent");powerRemote.Name="AdminPowerFX";powerRemote.Parent=ReplicatedStorage.Remotes end
local function powerFX(name,pos,radius)
 powerRemote:FireAllClients(name,pos,radius,PowerColors[name])
end
local function powerTargets(pos,radius)
 local result={};local folder=Workspace:FindFirstChild("Enemies")
 if folder then for _,m in ipairs(folder:GetChildren()) do
  local h=m:IsA("Model") and m:FindFirstChildOfClass("Humanoid");local r=h and (m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart)
  if r and h.Health>0 and not m:GetAttribute("AdminProtected") and not Players:GetPlayerFromCharacter(m) and (r.Position-pos).Magnitude<=radius then table.insert(result,{m=m,h=h,r=r}) end
 end end
 table.sort(result,function(a,b)return (a.r.Position-pos).Magnitude<(b.r.Position-pos).Magnitude end)
 while #result>24 do table.remove(result) end
 return result
end
local function powerDamage(pos,radius,damage,force,pull)
 for _,t in ipairs(powerTargets(pos,radius))do
  t.h:TakeDamage(damage)
  local delta=t.r.Position-pos
  if not t.r.Anchored and not t.m:GetAttribute("Boss") and not t.m:GetAttribute("IsBoss") and delta.Magnitude>.1 then
   t.r.AssemblyLinearVelocity=delta.Unit*force*(pull and -1 or 1)+Vector3.new(0,pull and 0 or 8,0)
  end
 end
end
local function powerDestination(char,root,other)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={char,other}
 local p=root.Position+root.CFrame.LookVector*10
 local hit=Workspace:Raycast(p+Vector3.new(0,5,0),Vector3.new(0,-15,0),params)
 if not hit or hit.Normal.Y<.65 or hit.Material==Enum.Material.Water then return nil end
 local h=other:FindFirstChildOfClass("Humanoid");local r=other:FindFirstChild("HumanoidRootPart");if not h or not r then return nil end
 local dest=hit.Position+Vector3.new(0,h.HipHeight+r.Size.Y/2+.1,0)
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={char,other};overlap.RespectCanCollide=true
 if #Workspace:GetPartBoundsInBox(CFrame.new(dest+Vector3.new(0,.5,0)),Vector3.new(2.6,3.6,2.6),overlap)>0 then return nil end
 return CFrame.new(dest)
end
local function executePower(player,name,targetName)
 if not isAdmin(player) or type(name)~="string" or not PowerCooldowns[name] or not Security.Allow(player,"AdminPower",8,3) then return end
 local char=player.Character;local root=char and char:FindFirstChild("HumanoidRootPart");local hum=char and char:FindFirstChildOfClass("Humanoid")
 if not root or not hum or hum.Health<=0 or powerBusy[player] then return end
 local target, dest
 if name=="rift" then
  if type(targetName)~="string" then return end
  for _,p in ipairs(Players:GetPlayers())do if p.Name:lower()==targetName:lower() then target=p;break end end
  if not target or target==player or not target.Character or target.Character:GetAttribute("AdminProtected") then return end
  dest=powerDestination(char,root,target.Character);if not dest then return end
 end
 local now=os.clock();local cds=powerTimes[player] or {};powerTimes[player]=cds
 if now<(cds[name] or 0) then PDS.Notify(player,"Power cooling down.");return end
 cds[name]=now+PowerCooldowns[name];powerBusy[player]=true
 Remotes.AdminData:FireClient(player,"PowerCooldown", {Name=name,Seconds=PowerCooldowns[name]})
 addLog(player,"activated "..name)
 local function alive()return player.Parent and player.Character==char and root.Parent and hum.Health>0 end
 local ok,err=xpcall(function()
  local pos=root.Position;local dir=root.CFrame.LookVector
  if name=="blackhole" then
   local center=pos+dir*18
   for i=1,10 do if not alive() then break end;powerFX(name,center,18);powerDamage(center,48,12,32,true);task.wait(.5)end
  elseif name=="timestop" then
   powerFX(name,pos,48)
   for _,t in ipairs(powerTargets(pos,48))do t.m:SetAttribute("StunUntil",math.max(t.m:GetAttribute("StunUntil") or 0,os.clock()+5)) end
  elseif name=="dragonwrath" then
   local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={char}
   local previous=pos+dir*4
   for i=1,18 do if not alive() then return end;local nextPos=previous+dir*5;local hit=Workspace:Raycast(previous,nextPos-previous,params);powerFX(name,hit and hit.Position or nextPos,5);previous=hit and hit.Position or nextPos;if hit then break end;task.wait(.06)end
   powerFX(name,previous,16);powerDamage(previous,16,45,60,false)
  elseif name=="worldbreaker" or name=="realitybreak" then
   local radius=name=="worldbreaker" and 24 or 35;powerFX(name,pos,radius);powerDamage(pos,radius,name=="worldbreaker" and 65 or 55,65,false)
  elseif name=="shadowemperor" or name=="divine" or name=="demonlord" then
   local old=char:FindFirstChild("GodPowerAura");if old then old:Destroy()end
   local h=Instance.new("Highlight");h.Name="GodPowerAura";h.FillColor=PowerColors[name];h.OutlineColor=Color3.new(1,1,1);h.FillTransparency=.65;h.DepthMode=Enum.HighlightDepthMode.Occluded;h.Parent=char
   local a=Instance.new("Attachment");a.Name="GodPowerParticles";a.Parent=root;local oldA=root:FindFirstChild("GodPowerParticles");if oldA and oldA~=a then oldA:Destroy()end
   local e=Instance.new("ParticleEmitter");e.Color=ColorSequence.new(PowerColors[name]);e.Texture="rbxasset://textures/particles/sparkles_main.dds";e.Rate=25;e.Lifetime=NumberRange.new(.5,1.2);e.Speed=NumberRange.new(2,6);e.SpreadAngle=Vector2.new(180,180);e.LightEmission=.8;e.Parent=a
   game:GetService("Debris"):AddItem(h,30);game:GetService("Debris"):AddItem(a,30);powerFX(name,pos,15)
  elseif name=="phantomrush" then
   for i=1,5 do if not alive() then break end;local p=root.Position+dir*5;powerFX(name,p,8);powerDamage(p,8,15,25,false);root.AssemblyLinearVelocity=Vector3.new(dir.X*40,root.AssemblyLinearVelocity.Y,dir.Z*40);task.wait(.18)end
  elseif name=="thundergod" then
   for i=1,5 do if not alive() then break end;for _,t in ipairs(powerTargets(root.Position,50))do powerFX(name,t.r.Position,4);t.h:TakeDamage(40)end;task.wait(.3)end
  elseif name=="apocalypse" then
   for i=1,12 do if not alive() then break end;local p=groundNear(pos+Vector3.new(math.random(-45,45),0,math.random(-45,45)));powerFX(name,p,14);powerDamage(p,14,60,45,false);task.wait(.22)end
  elseif name=="rift" then
   if target.Parent and target.Character then local r=target.Character:FindFirstChild("HumanoidRootPart");if r and not r.Anchored then powerFX(name,r.Position,12);target.Character:PivotTo(dest);r.AssemblyLinearVelocity=Vector3.zero;powerFX(name,dest.Position,12)end end
  end
 end,debug.traceback)
 powerBusy[player]=nil;if not ok then warn("[Admin Power]",err)end
end
local function bindPowerChat(p)
 p.Chatted:Connect(function(msg)
  if #msg>100 or msg:sub(1,1)~=";" then return end
  local cmd,arg=msg:match("^;(%w+)%s*(%S*)")
  if cmd and PowerCooldowns[cmd:lower()] then executePower(p,cmd:lower(),arg)end
 end)
end
Players.PlayerAdded:Connect(bindPowerChat)
for _,p in ipairs(Players:GetPlayers())do bindPowerChat(p)end
Players.PlayerRemoving:Connect(function(p)powerTimes[p]=nil;powerBusy[p]=nil end)

require(script.Parent:WaitForChild("AdminFlightService")).Start(function(p) return isAdmin(p,true) end,function(p)return frozen[p]==true end,addLog)

Remotes.AdminAction.OnServerEvent:Connect(function(player, action, a, b, c, d, e)
	if not Security.Allow(player, "AdminAction", 30, 3) then return end
	if type(action) ~= "string" then
		return
	end
	if action == "Hello" then
		if isAdmin(player) then
			Remotes.AdminData:FireClient(player, "Role", true)
		end
		return
	end
	if not isAdmin(player) then
		warn("[Admin] blocked '" .. action .. "' from " .. player.Name .. " (not an admin)")
		return
	end

	local target = type(a) == "number" and Players:GetPlayerByUserId(a) or nil
	local tData = target and PDS.Get(target)
	local tChar = target and target.Character
	local tHrp = tChar and tChar:FindFirstChild("HumanoidRootPart")
	local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if action == "GodPower" then
        executePower(player,a,b)
    elseif action == "Info" then
		Remotes.AdminData:FireClient(player, "Info", buildInfo())

	elseif action == "Goto" and tHrp and hrp then
		char:PivotTo(tHrp.CFrame * CFrame.new(0, 0, 5))
		addLog(player, "teleported to " .. target.Name)

	elseif action == "Bring" and tHrp and hrp then
		tChar:PivotTo(hrp.CFrame * CFrame.new(0, 0, -5))
		addLog(player, "brought " .. target.Name)

	elseif action == "Heal" and tHum then
		tHum.Health = tHum.MaxHealth
		addLog(player, "healed " .. target.Name)

	elseif action == "Freeze" and tHrp then
		frozen[target] = not frozen[target]
		tHrp.Anchored = frozen[target]
		addLog(player, (frozen[target] and "froze " or "unfroze ") .. target.Name)

	elseif action == "Kick" and target then
		local reason = type(b) == "string" and b:sub(1, 100) or ""
		addLog(player, "kicked " .. target.Name .. " (" .. reason .. ")")
		target:Kick("Kicked by an admin. " .. reason)

	elseif action == "Ban" and type(a) == "number" and a ~= player.UserId then
		local reason = type(b) == "string" and b:sub(1, 100) or "No reason given"
		local name = target and target.Name or tostring(a)
		pcall(function()
			banStore:SetAsync("Ban_" .. a, { Reason = reason, By = player.UserId, Time = os.time() })
		end)
		bans[a] = { Name = name, Reason = reason }
		addLog(player, "BANNED " .. name .. " (" .. reason .. ")")
		if target then
			target:Kick("You were banned. Reason: " .. reason)
		end

	elseif action == "Unban" and type(a) == "number" then
		pcall(function()
			banStore:RemoveAsync("Ban_" .. a)
		end)
		bans[a] = nil
		addLog(player, "unbanned " .. a)

	elseif action == "SetLevel" and tData then
		local lv = clampInt(b, 1, Config.MaxLevel)
		if lv then
			tData.Level, tData.XP = lv, 0
			PDS.Push(target)
			PDS.Fire(target, "LevelUp")
			addLog(player, ("set %s to level %d"):format(target.Name, lv))
		end

	elseif action == "GiveGold" and tData then
		local n = clampInt(b, 1, 1000000000)
		if n then
			PDS.AddGold(target, n)
			addLog(player, ("gave %s %d gold"):format(target.Name, n))
		end

	elseif action == "GiveAllSkins" and tData then
		for _, sk in ipairs(Config.Skins) do
			tData.Skins[sk.Id] = true
		end
		PDS.Push(target)
		addLog(player, "gave " .. target.Name .. " every weapon skin")

	elseif action == "GiveAllCosmetics" and tData then
		for slot, list in pairs(Config.Cosmetics) do
			for _, it in ipairs(list) do
				tData.OwnedCosmetics[it.Id] = true
			end
		end
		PDS.Push(target)
		addLog(player, "gave " .. target.Name .. " every cosmetic")

	elseif action == "GivePet" and tData and type(b) == "string" and Config.Pets[b] then
		tData.OwnedPets[b] = true
		PDS.Push(target)
		addLog(player, "gave " .. target.Name .. " pet " .. b)

	elseif action == "GiveMount" and tData and type(b) == "string" and Config.Mounts[b] then
		tData.OwnedMounts[b] = true
		PDS.Push(target)
		addLog(player, "gave " .. target.Name .. " mount " .. b)

	elseif action == "ResetData" and tData then
		PDS.ResetData(target)
		addLog(player, "RESET all progress of " .. target.Name)

	elseif action == "God" and hum then
		god[player] = a == true
		addLog(player, "god mode " .. (god[player] and "on" or "off"))
		if god[player] then
			hum.Health = hum.MaxHealth
		end

	elseif action == "Speed" and hum then
		local sp = clampInt(a, 16, 120)
		if sp then
			hum.WalkSpeed = sp
			char:SetAttribute("AdminSpeed", sp ~= 16 or nil)
		end

	elseif action == "Teleport" and hrp and type(a) == "string" then
		local zone = Config.GetZone(a)
		if zone then
			char:PivotTo(CFrame.new(zone.Hub + Vector3.new(0, 6, 8)))
			addLog(player, "teleported to " .. zone.Name)
		elseif a == "Village" then
			local sp = Workspace:FindFirstChildWhichIsA("SpawnLocation", true)
			char:PivotTo(CFrame.new((sp and sp.Position or Vector3.zero) + Vector3.new(0, 6, 0)))
		end

	elseif action == "Spawn" and hrp and type(a) == "string" and Config.Enemies[a] then
		local spot = groundNear(hrp.Position + hrp.CFrame.LookVector * 18)
		ServerStorage.AdminSpawn:Fire(a, spot)
		addLog(player, "spawned " .. a)

	elseif action == "KillEnemies" then
		local folder = Workspace:FindFirstChild("Enemies")
		local n = 0
		if folder then
			for _, m in ipairs(folder:GetChildren()) do
				local h = m:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then
					h.Health = 0
					n += 1
				end
			end
		end
		addLog(player, "defeated " .. n .. " enemies")

	elseif action == "Announce" and type(a) == "string" then
		local text = a:sub(1, 120)
		if #text > 0 then
			Remotes.Notify:FireAllClients("[Announcement] " .. text)
			addLog(player, "announced: " .. text)
		end

	elseif action == "XPEvent" then
		local mult = clampInt(a, 1, 10)
		local minutes = clampInt(b, 0, 120)
		if mult and minutes then
			if minutes == 0 or mult == 1 then
				Workspace:SetAttribute("XPUntil", 0)
				Workspace:SetAttribute("XPMult", 1)
				Remotes.Notify:FireAllClients("[Event] The bonus XP event has ended.")
				addLog(player, "ended the XP event")
			else
				Workspace:SetAttribute("XPMult", mult)
				Workspace:SetAttribute("XPUntil", os.time() + minutes * 60)
				Remotes.Notify:FireAllClients(("[Event] %dx XP for %d minutes!"):format(mult, minutes))
				addLog(player, ("started %dx XP for %d min"):format(mult, minutes))
			end
		end

	elseif action == "GetAccount" and target then
		sendAccount(player, target)

	elseif action == "Edit" and tData and type(b) == "string" then
		local what = applyEdit(target, tData, b, c, d, e)
		if what then
			addLog(player, ("edited %s: %s"):format(target.Name, what))
		else
			PDS.Notify(player, "That edit was rejected.")
		end
		sendAccount(player, target)

	elseif action == "TestMode" then
		Workspace:SetAttribute("NoSave", a == true or nil)
		addLog(player, "saving is now " .. (a == true and "OFF (test mode)" or "ON"))
	end
end)

-- god mode: health is restored whenever it drops
local function watchGod(player, char)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.HealthChanged:Connect(function()
			if god[player] and hum.Health < hum.MaxHealth then
				hum.Health = hum.MaxHealth
			end
		end)
	end
end
local function onPlayer(player)
	player.CharacterAdded:Connect(function(char)
		frozen[player] = nil
		watchGod(player, char)
	end)
	if player.Character then
		task.spawn(watchGod, player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayer(p)
end
