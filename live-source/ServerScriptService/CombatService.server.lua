local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local PDS = require(script.Parent:WaitForChild("PlayerDataService"))
local Security = require(script.Parent:WaitForChild("SecurityService"))
local CombatRulesV4 = require(script.Parent:WaitForChild("CombatRulesV4"))
local Remotes = PDS.Remotes
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")

local function ensureRemote(name)
	local r = remotesFolder:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
	end
	Remotes[name] = r
	return r
end
local CombatFeedback = ensureRemote("CombatFeedback")
local DashRequest = ensureRemote("DashRequest")
local ElementalElimination=ensureRemote("ElementalElimination")
local function reportElimination(player,model)
 local c=player.Character;local m=c and c:FindFirstChild("HeldWeapon");local family=m and m:GetAttribute("SwordMeshFamily")
 if family then ElementalElimination:FireAllClients(player.UserId,model:GetPivot().Position,family) end
end

local RANGE_TOLERANCE = 5
local POTION_COOLDOWN = 2

local enemiesFolder = Workspace:FindFirstChild("Enemies")
if not enemiesFolder then
	enemiesFolder = Instance.new("Folder")
	enemiesFolder.Name = "Enemies"
	enemiesFolder.Parent = Workspace
end

local lastAttack = {}
local lastPotion = {}
local combo = {}
local lastSkill = {}
local lastDash = {}
local buffEpoch = {}

local function isDummy(inst)
	return typeof(inst) == "Instance"
		and inst:IsA("BasePart")
		and string.match(inst.Name, "^TrainingDummy") ~= nil
		and inst:IsDescendantOf(Workspace)
end

local function enemyFromInstance(inst)
	if typeof(inst) ~= "Instance" or not inst:IsDescendantOf(enemiesFolder) then
		return nil
	end
	local model = inst
	while model and model.Parent ~= enemiesFolder do
		model = model.Parent
	end
	if model and model:IsA("Model") then
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			return model
		end
	end
	return nil
end

local function targetPosition(target)
	if target:IsA("Model") then
		local root = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
		return root and root.Position or target:GetPivot().Position
	end
	return target.Position
end

local function hasLineOfSight(hrp, target)
	local origin = hrp.Position + Vector3.new(0, 1.5, 0)
	local finish = targetPosition(target)
	local delta = finish - origin
	if delta.Magnitude < 2 then return true end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { hrp.Parent }
	params.IgnoreWater = true
	local hit = Workspace:Raycast(origin, delta, params)
	if not hit then return true end
	if target:IsA("Model") then return hit.Instance:IsDescendantOf(target) end
	return hit.Instance == target
end

local function findTarget(hrp, hint, range)
	local reach = range + RANGE_TOLERANCE

	local hinted = enemyFromInstance(hint) or (isDummy(hint) and hint or nil)
	if hinted and (targetPosition(hinted) - hrp.Position).Magnitude <= reach and hasLineOfSight(hrp, hinted) then
		return hinted
	end

	local best, bestDist
	local function consider(candidate)
		local offset = targetPosition(candidate) - hrp.Position
		local dist = offset.Magnitude
		if dist <= reach and (not bestDist or dist < bestDist) then
			if (dist < 4 or offset.Unit:Dot(hrp.CFrame.LookVector) > 0.2) and hasLineOfSight(hrp, candidate) then
				best, bestDist = candidate, dist
			end
		end
	end

	for _, model in ipairs(enemiesFolder:GetChildren()) do
		if enemyFromInstance(model) then
			consider(model)
		end
	end
	local training = Workspace:FindFirstChild("TrainingGrounds")
	if training then
		for _, part in ipairs(training:GetDescendants()) do
			if isDummy(part) then
				consider(part)
			end
		end
	end
	return best
end

local function applyStats(player, fullHeal)
	local data = PDS.Get(player)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not data or not humanoid then
		return
	end
	local role = Config.Roles[data.Role]
	local base = role and role.MaxHealth or Config.BaseHealth
	local gearHealth = PDS.GearBonus(data)
	local newMax = math.floor((base + Config.HealthPerLevel * (data.Level - 1) + gearHealth) * data.Mods.Health * (player:GetAttribute("GP_Health") or 1) * (player:GetAttribute("EV_Health") or 1))
	if not char:GetAttribute("Mounted") and not char:GetAttribute("AdminSpeed") then
		humanoid.WalkSpeed = 16 * data.Mods.MoveSpeed * (player:GetAttribute("GP_Speed") or 1) * (player:GetAttribute("EV_Speed") or 1)
	end

	local ratio = humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth or 1
	humanoid.MaxHealth = newMax
	humanoid.Health = fullHeal and newMax or math.max(1, newMax * ratio)
end

local function onCharacterAdded(player, char)
	combo[player] = nil
	buffEpoch[player] = nil
	player:SetAttribute("DamageBuff", nil)
	player:SetAttribute("AtkSpeed", nil)
	char:WaitForChild("Humanoid")
	local waited = 0
	while not PDS.Get(player) and waited < 15 and player.Parent do
		task.wait(0.25)
		waited += 0.25
	end
	if char.Parent then
		applyStats(player, true)
	end
end

PDS.Changed:Connect(function(player, reason)
	if reason == "Loaded" then
		applyStats(player, true)
	elseif reason == "Role" or reason == "LevelUp" or reason == "Gear" then
		applyStats(player, false)
	end
end)

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(char)
		onCharacterAdded(player, char)
	end)
end)
for _, player in ipairs(Players:GetPlayers()) do
	player.CharacterAdded:Connect(function(char)
		onCharacterAdded(player, char)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

Players.PlayerRemoving:Connect(function(player)
	lastAttack[player] = nil
	lastPotion[player] = nil
	combo[player] = nil
	lastSkill[player] = nil
	lastDash[player] = nil
	buffEpoch[player] = nil
end)

-- Unrounded damage for a given base value: role, level, gear and buffs.
local function calcDamage(player, data, base)
	local role = Config.Roles[data.Role]
	local _, gearDamage = PDS.GearBonus(data)
	local affinity=type(data.WeaponAffinities)=="table" and data.WeaponAffinities[data.Equipped] or nil
	local forge=type(affinity)=="table" and math.clamp(math.floor(tonumber(affinity.Reforge) or 0),0,3) or 0
	local hasSocket=type(affinity)=="table" and (affinity.Socket=="Fire" or affinity.Socket=="Ice" or affinity.Socket=="Lightning" or affinity.Socket=="Void")
	local bound=type(affinity)=="table" and affinity.Bound==true
	local enhancement=1+forge*.03+(hasSocket and .02 or 0)+(bound and .01 or 0)
	return base*enhancement
		* (role and role.DamageMult or 1)
		* (1 + Config.DamagePerLevel * (data.Level - 1))
		* (1 + gearDamage)
		* (player:GetAttribute("DamageBuff") or 1)
		* (player:GetAttribute("EV_Damage") or 1)
		* data.Mods.Damage
end

local function flashDummy(part)
	local original = part:GetAttribute("OriginalColor") or part.Color
	part:SetAttribute("OriginalColor", original)
	part.Color = Color3.fromRGB(255, 120, 120)
	task.delay(0.12, function()
		if part.Parent then
			part.Color = original
		end
	end)
end

Remotes.Attack.OnServerEvent:Connect(function(player, hint, aimPos)
	if not Security.Allow(player, "Attack", 30, 2) or player:GetAttribute("ShadowRiftActive") then return end
	local data = PDS.Get(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not data or not hrp or not humanoid or humanoid.Health <= 0 then
		return
	end

	local weapon = Config.Weapons[data.Equipped]
	if not weapon or not weapon.Roles[data.Role] then
		data.Equipped = Config.StartingWeapon
		weapon = Config.Weapons[data.Equipped]
	end

	local now = os.clock()
	if lastAttack[player] and now - lastAttack[player] < weapon.Cooldown * 0.9 / ((player:GetAttribute("AtkSpeed") or 1) * data.Mods.AttackSpeed) then
		return
	end
	lastAttack[player] = now
	player:SetAttribute("CombatUntil", Workspace:GetServerTimeNow() + 4)

	local airborne = humanoid.FloorMaterial == Enum.Material.Air
	local target = findTarget(hrp, hint, weapon.Range)
	if not target and airborne and weapon.Type == "Melee" then
		local best, bestDist
		for _, candidate in ipairs(enemiesFolder:GetChildren()) do
			if enemyFromInstance(candidate) then
				local pos = targetPosition(candidate)
				local off = pos - hrp.Position
				local dist = off.Magnitude
				if dist <= weapon.Range + 8 and math.abs(off.Y) <= 10 and (not bestDist or dist < bestDist) and hasLineOfSight(hrp, candidate) then
					best, bestDist = candidate, dist
				end
			end
		end
		target = best
	end
	player:SetAttribute("LastAttackHadTarget", target ~= nil)
	player:SetAttribute("LastAttackTargetName", target and target.Name or nil)

	local origin = hrp.Position + Vector3.new(0, 1, 0)
	local finish
	if target then
		finish = targetPosition(target)
	else
		local dir = hrp.CFrame.LookVector
		if CombatRulesV4.IsFiniteVector(aimPos) then
			local toAim = aimPos - origin
			if toAim.Magnitude > 0.5 then
				dir = toAim.Unit
			end
		end
		finish = origin + dir * math.min(weapon.Range, 25)
	end
	local fxType, comboMult = weapon.Type, 1
	-- Animate all five combo steps even while practicing in empty air.
	-- Consecutive *confirmed* target hits alone advance the damage multiplier.
	if weapon.Type == "Melee" then
		local c = combo[player]
		if CombatRulesV4.ContinueCombo(c, now, Config.ComboWindow, data.Equipped, char) then
			c.n += 1
		else
			c = { n = 1, hits = 0, weapon = data.Equipped, character = char }
			combo[player] = c
		end
		c.t = now
		if target then
			c.hits = ((c.hits or 0) % 5) + 1
		else
			c.hits = 0
		end
		local multipliers = { 1, 1.25, 1.5, 1.875, 2.75 }
		comboMult = target and (multipliers[c.hits] or 1) or 1
		if c.n >= 5 then
			c.n = 0
			fxType = "Finisher"
		end
	else
		combo[player] = nil
	end
	if fxType == "Melee" and combo[player] and combo[player].n == 2 then
		fxType = "Melee2"
	end
	local comboStep = fxType == "Finisher" and 5 or (combo[player] and combo[player].n or 0)
	player:SetAttribute("LastComboStep",comboStep)
	player:SetAttribute("LastComboHitStreak",weapon.Type=="Melee" and (combo[player] and combo[player].hits or 0) or 0)
	local effectiveFinisher = comboStep==5 and target~=nil and combo[player]~=nil and combo[player].hits>=5
	if airborne and weapon.Type == "Melee" and fxType ~= "Finisher" then
		fxType = "AirStrike"
		comboMult *= 1.12
	end
	player:SetAttribute("LastAttackFxType", fxType)
	Remotes.AttackFx:FireAllClients(player.UserId, fxType, origin, finish, data.Equipped)

	if not target then
		return
	end

	local damage = math.max(1, math.floor(calcDamage(player, data, weapon.Damage) * comboMult + 0.5))

	if target:IsA("Model") then
		local enemyHumanoid = target:FindFirstChildOfClass("Humanoid")
		if enemyHumanoid and enemyHumanoid.Health > 0 then
			target:SetAttribute("LastAttacker", player.UserId)
			enemyHumanoid:TakeDamage(damage)
            if enemyHumanoid.Health<=0 then reportElimination(player,target) end
			player:SetAttribute("LastAttackDamageApplied", damage)
			target:SetAttribute("LastDamageReceived", damage)
			if weapon.Type=="Melee" and enemyHumanoid.Health>0 then
				target:SetAttribute("StunUntil",math.max(target:GetAttribute("StunUntil") or 0,os.clock()+(effectiveFinisher and .65 or .12)))
				local er=target:FindFirstChild("HumanoidRootPart")
				if er and not er.Anchored and effectiveFinisher and not target:GetAttribute("Boss") and not target:GetAttribute("IsBoss") then
					local delta=er.Position-hrp.Position
					local flat=Vector3.new(delta.X,0,delta.Z)
					if flat.Magnitude>.1 then er.AssemblyLinearVelocity=flat.Unit*42+Vector3.new(0,8,0) end
				end
			end
			if fxType == "AirStrike" then
				target:SetAttribute("StunUntil", math.max(target:GetAttribute("StunUntil") or 0, os.clock() + 0.28))
				local er = target:FindFirstChild("HumanoidRootPart")
				if er then er.AssemblyLinearVelocity += hrp.CFrame.LookVector * 10 + Vector3.new(0, -5, 0) end
			end
			CombatFeedback:FireClient(player, "Hit", damage, comboStep, fxType, targetPosition(target))
		end
	else
		flashDummy(target)
		if data.Level < Config.Dummy.MaxLevel then
			PDS.AddXP(player, Config.Dummy.XP)
		end
		PDS.ReportEvent(player, "hit", "Dummy")
		CombatFeedback:FireClient(player, "Hit", damage, comboStep, fxType, targetPosition(target))
	end
end)

DashRequest.OnServerEvent:Connect(function(player, direction)
	if not Security.Allow(player, "DashRequest", 8, 2) or player:GetAttribute("ShadowRiftActive") then return end
	if not CombatRulesV4.IsFiniteVector(direction) or direction.Magnitude < 0.1 then return end
	local data = PDS.Get(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not data or not hrp or not hum or hum.Health <= 0 or char:GetAttribute("Mounted") then return end
	local now = os.clock()
	local cooldown = Config.DashCooldown * data.Mods.DashCooldown
	if lastDash[player] and now - lastDash[player] < cooldown * 0.9 then return end
	lastDash[player] = now
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude < 0.1 then flat = hrp.CFrame.LookVector end
	flat = Vector3.new(flat.X, 0, flat.Z).Unit
	local att = Instance.new("Attachment")
	att.Name = "ServerDashAttachment"
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Name = "ServerDashVelocity"
	lv.Attachment0 = att
	lv.MaxForce = 1e7
	lv.VectorVelocity = flat * 85
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = hrp
	game:GetService("Debris"):AddItem(lv, 0.18)
	game:GetService("Debris"):AddItem(att, 0.2)
	player:SetAttribute("LastDashAccepted", now)
	player:SetAttribute("DashInvulnerableUntil", Workspace:GetServerTimeNow() + 0.16)
end)

Remotes.UseItem.OnServerEvent:Connect(function(player, itemId)
	if not Security.Allow(player, "UseItem", 5, 2) then return end
	if itemId ~= "Potion" then
		return
	end
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	local now = os.clock()
	if lastPotion[player] and now - lastPotion[player] < POTION_COOLDOWN then
		return
	end
	if humanoid.Health >= humanoid.MaxHealth then
		PDS.Notify(player, "You're already at full health.")
		return
	end
	if not PDS.TakeItem(player, "Potion", 1) then
		PDS.Notify(player, "You have no potions. Buy some from the Shop Keeper.")
		return
	end
	lastPotion[player] = now
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + Config.Items.Potion.Heal)
end)

-- ===== SKILLS =====
local function skillHit(player, model, damage, skill)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	model:SetAttribute("LastAttacker", player.UserId)
	local t = os.clock()
	if skill.Stun then
		model:SetAttribute("StunUntil", math.max(model:GetAttribute("StunUntil") or 0, t + skill.Stun))
	end
	if skill.Slow then
		model:SetAttribute("SlowUntil", math.max(model:GetAttribute("SlowUntil") or 0, t + skill.Slow))
	end
	hum:TakeDamage(damage)
 if hum.Health<=0 then reportElimination(player,model) end
end


local shadowBusy={}
local shadowColor=Color3.fromRGB(146,35,255)
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local function shadowFX(pos,burst,dir)
 local p=Instance.new("Part");p.Name="ShadowRiftFX";p.Shape=Enum.PartType.Ball;p.Material=Enum.Material.Neon;p.Color=shadowColor;p.Size=Vector3.one*(burst and 3 or .7);p.Transparency=.18;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Position=pos;p.Parent=Workspace
 local e=Instance.new("ParticleEmitter");e.Texture="rbxasset://textures/particles/smoke_main.dds";e.Color=ColorSequence.new(Color3.fromRGB(15,0,25),shadowColor);e.Lifetime=NumberRange.new(.35,.8);e.Speed=NumberRange.new(4,burst and 18 or 9);e.SpreadAngle=Vector2.new(180,180);e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,4)});e.Rate=0;e.Parent=p;e:Emit(burst and 36 or 16)
 Tween:Create(p,TweenInfo.new(.4),{Size=Vector3.one*(burst and 22 or 5),Transparency=1}):Play();Debris:AddItem(p,1.2)
 for i=1,(burst and 6 or 3) do
  local q=Instance.new("Part");q.Name="ShadowArc";q.Material=Enum.Material.Neon;q.Color=i%2==0 and Color3.fromRGB(225,180,255) or shadowColor;q.Size=Vector3.new(.12,burst and 8 or 5,.22);q.Anchored=true;q.CanCollide=false;q.CanTouch=false;q.CanQuery=false;q.CFrame=CFrame.new(pos)*CFrame.Angles(i*.9,i*1.4,i*.65);q.Parent=Workspace
  Tween:Create(q,TweenInfo.new(.3),{Size=q.Size*1.8,Transparency=1,CFrame=q.CFrame*CFrame.new(0,0,-2)}):Play();Debris:AddItem(q,.4)
 end
end
local function shadowDestination(char,hrp,target)
 local er=target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
 if not er then return nil end
 local forward=Vector3.new(er.CFrame.LookVector.X,0,er.CFrame.LookVector.Z)
 if forward.Magnitude<.1 then return nil end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={char,target};params.IgnoreWater=false
 local candidate=er.Position-forward.Unit*4
 local ground=Workspace:Raycast(candidate+Vector3.new(0,5,0),Vector3.new(0,-12,0),params)
 if not ground or ground.Material==Enum.Material.Water or ground.Normal.Y<.65 then return nil end
 local hum=char:FindFirstChildOfClass("Humanoid");if not hum then return nil end
 local dest=ground.Position+Vector3.new(0,hum.HipHeight+hrp.Size.Y/2+.1,0)
 if math.abs(dest.Y-hrp.Position.Y)>8 or (dest-hrp.Position).Magnitude>45 then return nil end
 local delta=dest-hrp.Position
 if Workspace:Raycast(hrp.Position,delta,params) then return nil end
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={char,target};overlap.RespectCanCollide=true
 if #Workspace:GetPartBoundsInBox(CFrame.new(dest+Vector3.new(0,.5,0)),Vector3.new(2.6,3.6,2.6),overlap)>0 then return nil end
 local look=Vector3.new(er.Position.X,dest.Y,er.Position.Z)
 if (look-dest).Magnitude<.1 then return nil end
 return CFrame.lookAt(dest,look)
end
local function performShadow(player,data,char,hrp,hum,target)
 if shadowBusy[player] then return end
 shadowBusy[player]=true;player:SetAttribute("ShadowRiftActive",true);player:SetAttribute("CombatUntil",Workspace:GetServerTimeNow()+5)
 local hidden={}
 local function restore()
  for p,a in pairs(hidden)do if p.Parent then p.Transparency=a end end;table.clear(hidden)
 end
 local function vanish()
  for _,p in ipairs(char:GetDescendants())do if (p:IsA("BasePart") or p:IsA("Decal")) and p.Name~="HumanoidRootPart" then hidden[p]=p.Transparency;p.Transparency=1 end end
 end
 local ok,err=xpcall(function()
  for i=1,4 do
   if player.Character~=char or hum.Health<=0 or not enemyFromInstance(target) or char:GetAttribute("Mounted") then break end
   if (targetPosition(target)-hrp.Position).Magnitude>40 or not hasLineOfSight(hrp,target) then break end
   local dest=shadowDestination(char,hrp,target);if not dest then break end
   shadowFX(hrp.Position,false);vanish();task.wait(.16);restore()
   if player.Character~=char or hum.Health<=0 or not enemyFromInstance(target) then break end
   dest=shadowDestination(char,hrp,target);if not dest then break end
   hrp.CFrame=dest;hrp.AssemblyLinearVelocity=Vector3.zero
   local pos=targetPosition(target);shadowFX(pos,i==4)
   local damage=math.max(1,math.floor(calcDamage(player,data,i==4 and 45 or 25)+.5))
   skillHit(player,target,damage,{Stun=.35})
   Remotes.AttackFx:FireAllClients(player.UserId,i==4 and "Finisher" or "Melee2",hrp.Position,pos,data.Equipped)
   CombatFeedback:FireClient(player,"Hit",damage,i==4 and 3 or i,i==4 and "Finisher" or "Melee2",pos)
   task.wait(.24)
  end
 end,debug.traceback)
 restore();shadowBusy[player]=nil;if player.Parent then player:SetAttribute("ShadowRiftActive",nil) end
 if not ok then warn("[Ascension] Shadow Rift:",err) end
end


local elementalProfiles={
 Inferno={name="Hellfire Cataclysm",color=Color3.fromRGB(255,80,20),radius=18,stun=.5},
 Radiant={name="Divine Judgment",color=Color3.fromRGB(255,215,90),radius=15,stun=.8},
 Nature={name="Eternal Overgrowth",color=Color3.fromRGB(120,230,55),radius=16,slow=4},
 Frost={name="Absolute Zero",color=Color3.fromRGB(80,220,255),radius=17,stun=2},
}
local function elementalUltimate(player,data,char,hrp,hum,family)
 local profile=elementalProfiles[family]
 if not profile then return end
 shadowBusy[player]=true;player:SetAttribute("ShadowRiftActive",true)
 player:SetAttribute("CombatUntil",Workspace:GetServerTimeNow()+5)
 local center=hrp.Position
 local ok,err=xpcall(function()
  PDS.Notify(player,profile.name.."!")
  Remotes.SkillFx:FireAllClients(player.UserId,"Self",center,center,profile.radius,profile.color,profile.name)
  task.wait(.35)
  if player.Character~=char or hum.Health<=0 or char:GetAttribute("Mounted") then return end
  center=hrp.Position
  local candidates={}
  for _,m in ipairs(enemiesFolder:GetChildren())do
   if enemyFromInstance(m) and (targetPosition(m)-center).Magnitude<=profile.radius and hasLineOfSight(hrp,m) then table.insert(candidates,m) end
  end
  table.sort(candidates,function(a,b)return (targetPosition(a)-center).Magnitude<(targetPosition(b)-center).Magnitude end)
  for i=1,math.min(8,#candidates) do
   local m=candidates[i]
   if enemyFromInstance(m) then
    local pos=targetPosition(m)
    local damage=math.max(1,math.floor(calcDamage(player,data,120)+.5))
    skillHit(player,m,damage,profile)
    CombatFeedback:FireClient(player,"Hit",damage,3,"Finisher",pos)
   end
  end
  Remotes.AttackFx:FireAllClients(player.UserId,"Finisher",center,center,data.Equipped)
  Remotes.SkillFx:FireAllClients(player.UserId,"Self",center,center,profile.radius,profile.color,profile.name)
 end,debug.traceback)
 shadowBusy[player]=nil
 if player.Parent then player:SetAttribute("ShadowRiftActive",nil) end
 if not ok then warn("[Ascension] Elemental ultimate:",err) end
end

Remotes.UseSkill.OnServerEvent:Connect(function(player, key, aimPos)
	if not Security.Allow(player, "UseSkill", 20, 2) then return end
	if type(key) ~= "string" then
		return
	end
	local data = PDS.Get(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not data or not hrp or not humanoid or humanoid.Health <= 0 then
		return
	end

	local skill
	for _, s in ipairs(Config.Skills[data.Role] or {}) do
		if s.Key == key then
			skill = s
		end
	end
	if not skill or data.Level < skill.Level then
		return
	end

	local rank = data.SkillRanks[key] or 0
	if key == "V" and rank < 1 then
		return
	end
	if player:GetAttribute("ShadowRiftActive") then return end
 local shadowTarget
 local ultimateFamily
 if skill.Kind=="ShadowRift" then
  local w=Config.Weapons[data.Equipped]
  if not w or w.Type~="Melee" or not w.Roles[data.Role] or char:GetAttribute("Mounted") then return end
  local held=char:FindFirstChild("HeldWeapon")
  local family=held and (held:GetAttribute("SwordCombatFamily") or held:GetAttribute("SwordMeshFamily"))
  if family and elementalProfiles[family] then ultimateFamily=family
  else
   shadowTarget=findTarget(hrp,nil,35)
   if not shadowTarget or not enemyFromInstance(shadowTarget) or (targetPosition(shadowTarget)-hrp.Position).Magnitude>40 or not shadowDestination(char,hrp,shadowTarget) then return end
  end
 end
 local cdSeconds = skill.Kind=="ShadowRift" and 25 or skill.Cooldown * (1 - Config.SkillRankCooldown * rank) * data.Mods.SkillCooldown
	local cds = lastSkill[player]
	if not cds then
		cds = {}
		lastSkill[player] = cds
	end
	local now = os.clock()
	if cds[key] and now - cds[key] < cdSeconds * (skill.Kind=="ShadowRift" and 1 or .95) then
		return
	end
	cds[key] = now
	player:SetAttribute("LastAcceptedSkillV4", skill.Name)
	player:SetAttribute("AcceptedSkillCountV4", (player:GetAttribute("AcceptedSkillCountV4") or 0) + 1)
	player:SetAttribute("LastSkillHitCountV4", 0)
 if ultimateFamily then elementalUltimate(player,data,char,hrp,humanoid,ultimateFamily);return end
 if shadowTarget then performShadow(player,data,char,hrp,humanoid,shadowTarget);return end

	local weapon = Config.Weapons[data.Equipped] or Config.Weapons[Config.StartingWeapon]
	local damage = math.max(1, math.floor(calcDamage(player, data, weapon.Damage * (skill.Mult or 1) * (1 + Config.SkillRankDamage * rank)) + 0.5))
	local feet = hrp.Position - Vector3.new(0, 2.5, 0)

	local aim = hrp.Position + hrp.CFrame.LookVector * 20
	if CombatRulesV4.IsFiniteVector(aimPos) and aimPos.Magnitude < 100000 then
		aim = aimPos
	end

	if skill.Kind == "Buff" then
		local token = {}
		buffEpoch[player] = token
		player:SetAttribute("DamageBuff", nil)
		player:SetAttribute("AtkSpeed", nil)
		if skill.DamageBuff then
			player:SetAttribute("DamageBuff", skill.DamageBuff)
		end
		if skill.SpeedBuff then
			player:SetAttribute("AtkSpeed", skill.SpeedBuff)
		end
		task.delay(skill.Duration * (1 + 0.1 * rank), function()
			if player.Parent and player.Character == char and buffEpoch[player] == token then
				buffEpoch[player] = nil
				player:SetAttribute("DamageBuff", nil)
				player:SetAttribute("AtkSpeed", nil)
			end
		end)
		PDS.Notify(player, skill.Name .. "!")
		Remotes.SkillFx:FireAllClients(player.UserId, "Buff", feet, feet, 6, skill.Color, skill.Name)
		return
	end

	local radius = skill.Radius or 4
	local center = hrp.Position
	local dir

	if skill.Kind == "Aim" then
		local offset = aim - hrp.Position
		if offset.Magnitude > skill.AimRange then
			aim = hrp.Position + offset.Unit * skill.AimRange
		end
		center = aim
	elseif skill.Kind == "Line" then
		local flat = Vector3.new(aim.X - hrp.Position.X, 0, aim.Z - hrp.Position.Z)
		if flat.Magnitude < 0.5 then
			flat = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
		end
		dir = flat.Unit
	end

	local hitCount = 0
	local lineParams = RaycastParams.new()
	lineParams.FilterType = Enum.RaycastFilterType.Exclude
	lineParams.FilterDescendantsInstances = {char, enemiesFolder}
	lineParams.RespectCanCollide = true
	lineParams.IgnoreWater = true
	for _, model in ipairs(enemiesFolder:GetChildren()) do
		local hum = model:IsA("Model") and model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local p = model:GetPivot().Position
			local hit = false
			if skill.Kind == "Line" then
				local rel = p - hrp.Position
				hit = CombatRulesV4.LineHit(rel, dir, skill.Range)
				if hit then
					local origin = hrp.Position + Vector3.new(0, 1.5, 0)
					hit = Workspace:Raycast(origin, p - origin, lineParams) == nil
				end
			else
				hit = (p - center).Magnitude <= radius + 2
			end
			if hit then
				skillHit(player, model, damage, skill)
				hitCount += 1
			end
		end
	end

	player:SetAttribute("LastSkillHitCountV4", hitCount)
	if skill.Kind == "Line" then
		local startPos = hrp.Position
		Remotes.SkillFx:FireAllClients(player.UserId, "Line", startPos, startPos + dir * skill.Range, 4, skill.Color, skill.Name)
	elseif skill.Kind == "Aim" then
		Remotes.SkillFx:FireAllClients(player.UserId, "Aim", feet, center, radius, skill.Color, skill.Name)
	else
		Remotes.SkillFx:FireAllClients(player.UserId, "Self", feet, feet, radius, skill.Color, skill.Name)
	end
end)

-- ===== SKILL POINTS: spend / reset =====
Remotes.SpendSkill.OnServerEvent:Connect(function(player, action, key)
	if not Security.Allow(player, "SpendSkill", 8, 2) then return end
	local data = PDS.Get(player)
	if not data then
		return
	end
	if action == "Reset" then
		data.SkillRanks = { Q = 0, F = 0, R = 0, V = 0 }
		PDS.Push(player)
		PDS.Notify(player, "Skill points refunded.")
		return
	end
	if action ~= "Rank" or type(key) ~= "string" then
		return
	end
	local skill
	for _, s in ipairs(Config.Skills[data.Role] or {}) do
		if s.Key == key then
			skill = s
		end
	end
	if not skill or data.Level < skill.Level then
		return
	end
	local rank = data.SkillRanks[key]
	if rank == nil or rank >= Config.MaxSkillRank then
		return
	end
	local cost = (key == "V" and rank == 0) and Config.UnlockSkillCost or 1
	if PDS.SkillPoints(data) < cost then
		PDS.Notify(player, "Not enough skill points.")
		return
	end
	data.SkillRanks[key] = rank + 1
	PDS.Push(player)
	if key == "V" and rank == 0 then
		PDS.Notify(player, "Learned " .. skill.Name .. "!")
	else
		PDS.Notify(player, skill.Name .. " rank " .. (rank + 1))
	end
end)
