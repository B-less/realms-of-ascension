-- ASCENSION COMBAT MOTION DIRECTOR V3
-- Adds short, class-flavored procedural combat poses when the *server* broadcasts
-- an accepted AttackFx or SkillFx. R6 Motor6D.Transform is visual-only, local.
-- Never moves character root, changes damage, or triggers gameplay remotes.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local rem=RS:WaitForChild("Remotes")
local attacks=rem:WaitForChild("AttackFx")
local skills=rem:WaitForChild("SkillFx")
local rad=math.rad
local active=nil
local currentCharacter=nil
local shoulders,neck,waist
local casts=0
local activeTime=0
local function attach(character)
 currentCharacter=character
 local torso=character:FindFirstChild("Torso") or character:WaitForChild("UpperTorso",8)
 if not torso then shoulders=nil;neck=nil;waist=nil;return end
 local rightArm=character:FindFirstChild("RightUpperArm")
 local leftArm=character:FindFirstChild("LeftUpperArm")
 local head=character:FindFirstChild("Head")
 shoulders={
  right=torso:FindFirstChild("Right Shoulder") or torso:FindFirstChild("RightShoulder")
   or (rightArm and rightArm:FindFirstChild("RightShoulder")),
  left=torso:FindFirstChild("Left Shoulder") or torso:FindFirstChild("LeftShoulder")
   or (leftArm and leftArm:FindFirstChild("LeftShoulder"))}
 neck=torso:FindFirstChild("Neck") or (head and head:FindFirstChild("Neck"))
 waist=character:FindFirstChild("RootJoint",true)
 active=nil
end
if player.Character then task.spawn(attach,player.Character) end
player.CharacterAdded:Connect(attach)
local function start(kind,variant,origin)
 if type(variant)~="string" then variant=tostring(variant or "")end
 -- Bow shots are fully posed by ClientMain (draw/anchor/release) and drawn by PlayerBowFX; adding the melee
 -- flick on top of that made the draw arm jerk.
 if kind=="attack" and variant=="Ranged" then return end
 if origin and typeof(origin)=="Vector3" then
  local hrp=currentCharacter and currentCharacter:FindFirstChild("HumanoidRootPart")
  if hrp and (hrp.Position-origin).Magnitude>30 then return end
 end
 local low=player:GetAttribute("PerformanceMode")=="Low"
 local duration=(kind=="skill" and .64 or variant=="Finisher" and .62 or .35)
 active={at=os.clock(),kind=kind,variant=variant,duration=duration,
  low=low}
 casts+=1
 player:SetAttribute("CombatPoseV3Casts",casts)
 player:SetAttribute("CombatPoseV3Rig",currentCharacter and currentCharacter:FindFirstChild("UpperTorso") and "R15" or "R6")
 player:SetAttribute("CombatPoseV3Last",variant)
end
attacks.OnClientEvent:Connect(function(userId,fxType,origin,finish,equipped)
 if userId~=player.UserId then return end
 local name=type(fxType)=="string" and fxType or "Melee"
 start("attack",name,origin)
end)
skills.OnClientEvent:Connect(function(userId,kind,origin,finish,radius,color,skillName)
 if userId~=player.UserId then return end
 if type(kind)~="string" then return end
 local suffix=(type(skillName)=="string" and skillName or kind)
 start("skill",kind..":"..suffix,origin)
end)
local function ease(t)
 return math.sin(math.pi*math.clamp(t,0,1))
end
Run.PreSimulation:Connect(function()
 if not active or not currentCharacter or not currentCharacter.Parent or not shoulders then return end
 local right,left=shoulders.right,shoulders.left
 if not right or not left then
  -- When a ragdoll ends, Roblox may recreate Motor6Ds without a CharacterAdded.
  local torso=currentCharacter:FindFirstChild("Torso") or currentCharacter:FindFirstChild("UpperTorso")
  if torso then
   local rightUpperArm=currentCharacter:FindFirstChild("RightUpperArm")
   local leftUpperArm=currentCharacter:FindFirstChild("LeftUpperArm")
   right=torso:FindFirstChild("Right Shoulder") or torso:FindFirstChild("RightShoulder")
    or (rightUpperArm and rightUpperArm:FindFirstChild("RightShoulder"))
   left=torso:FindFirstChild("Left Shoulder") or torso:FindFirstChild("LeftShoulder")
    or (leftUpperArm and leftUpperArm:FindFirstChild("LeftShoulder"))
   shoulders.right,shoulders.left=right,left
  end
  if not right or not left then return end
 end
 local hum=currentCharacter:FindFirstChildOfClass("Humanoid")
 if not hum or hum.Health<=0 then active=nil;return end
 if not active.applied then
  active.applied=true
  player:SetAttribute("CombatPoseV3Applied",(player:GetAttribute("CombatPoseV3Applied") or 0)+1)
 end
 local t=(os.clock()-active.at)/active.duration
 if t>=1 then
  -- Animator continues to own the joints after the short combat gesture.
  active=nil
  return
 end
 local amount=ease(t)
 local variant=active.variant:lower()
 local twoHanded=active.kind=="skill" and
  (variant:find("aim",1,true) or variant:find("mage",1,true)
   or variant:find("storm",1,true) or variant:find("buff",1,true))
 local bow=variant:find("archer",1,true) or variant:find("shot",1,true)
 local finisher=variant:find("finisher",1,true)
 local rightR,leftR
 if twoHanded then
  rightR=CFrame.Angles(rad(-104)*amount,rad(-16)*amount,rad(14)*amount)
  leftR=CFrame.Angles(rad(-95)*amount,rad(15)*amount,rad(-18)*amount)
 elseif bow then
  rightR=CFrame.Angles(rad(-52)*amount,rad(15)*amount,rad(42)*amount)
  leftR=CFrame.Angles(rad(-86)*amount,rad(-15)*amount,rad(-32)*amount)
 else
  local flick=math.sin(math.clamp(t,0,1)*math.pi*1.4)
  rightR=CFrame.Angles(rad(-92)*amount,rad(24)*amount,
     rad((finisher and -82 or -56))*flick)
  leftR=CFrame.Angles(rad(-23)*amount,rad(-14)*amount,rad(-28)*amount)
 end
 -- Roblox Animator normally writes Transform before PreSimulation.
 -- Apply only while the server-validated attack is active.
 right.Transform=right.Transform*rightR
 left.Transform=left.Transform*leftR
 if neck then
  neck.Transform=neck.Transform*CFrame.Angles(rad(5)*amount,rad(-9)*amount,0)
 end
end)
print("[Ascension] Advanced Combat Motion V3 READY: server-confirmed melee, archer, mage and finisher poses")