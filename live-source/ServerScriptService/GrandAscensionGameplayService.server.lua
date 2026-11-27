-- Grand Ascension / secure physical fast travel and one-time exploration.
-- All interactions are server-triggered through real 3D ProximityPrompts.
local Players=game:GetService("Players")
local PromptService=game:GetService("ProximityPromptService")
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local root=workspace:WaitForChild("AscensionFull3DWorld"):WaitForChild("GrandAscensionV2")
local stops=root:WaitForChild("GrandTravelers")
local echoes=root:WaitForChild("GrandEchoes")
local destinations={
 CITY={pos=Vector3.new(0,8,502),name="Grand Nexus"},
 SKY={pos=Vector3.new(5,105,1060),name="Celestial Sky Kingdom"},
 FORGE={pos=Vector3.new(-194,8,487),name="Titan Forge"},
 ACADEMY={pos=Vector3.new(194,8,487),name="Astral Academy"}
}
local validEchoes={
 Forge=true,Academy=true,RoyalCourt=true,Nexus=true,
 SkyGarden=true,SkyArena=true,SkySanctum=true
}
local travelTime=setmetatable({},{__mode="k"})
local discoveryTime=setmetatable({},{__mode="k"})
local function valid(player,prompt,folder)
 if not player:IsA("Player") or not player.Parent then return nil end
 if not prompt or not prompt:IsA("ProximityPrompt") or not prompt:IsDescendantOf(folder) or not prompt.Enabled then return nil end
 local obj=prompt.Parent
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local hrp=char and char:FindFirstChild("HumanoidRootPart")
 if not hrp or not hum or hum.Health<=0 or not obj or not obj:IsA("BasePart") then return nil end
 if (hrp.Position-obj.Position).Magnitude>prompt.MaxActivationDistance+4 then return nil end
 return char,hrp
end
PromptService.PromptTriggered:Connect(function(prompt,player)
 if not prompt or not player then return end
 if prompt.Name=="GrandTravelPrompt" and prompt:IsDescendantOf(stops) then
  local char,hrp=valid(player,prompt,stops)
  if not char or char:GetAttribute("Mounted")==true then return end
  local target=destinations[prompt:GetAttribute("GrandDestination")]
  if not target then return end
  local now=os.clock()
  if now-(travelTime[player] or -100)<2 then return end
  travelTime[player]=now
  hrp.AssemblyLinearVelocity=Vector3.zero
  hrp.AssemblyAngularVelocity=Vector3.zero
  char:PivotTo(CFrame.new(target.pos))
  player:SetAttribute("GrandAscensionDestination",target.name)
 elseif prompt.Name=="GrandEchoPrompt" and prompt:IsDescendantOf(echoes) then
  local char=valid(player,prompt,echoes)
  if not char then return end
  local echoId=prompt:GetAttribute("GrandEchoKey")
  if type(echoId)~="string" or not validEchoes[echoId] then return end
  local now=os.clock()
  if now-(discoveryTime[player] or -100)<.4 then return end
  discoveryTime[player]=now
  local d=PDS.Get(player)
  if not d then return end
  d.Story=type(d.Story)=="table" and d.Story or {}
  d.Story.Discoveries=type(d.Story.Discoveries)=="table" and d.Story.Discoveries or {}
  local key="GrandV2_"..echoId
  if d.Story.Discoveries[key] then
   PDS.Notify(player,"This realm echo has already been discovered.")
   return
  end
  -- Set before awarding to prevent duplication across overlapping prompt events.
  d.Story.Discoveries[key]=true
  PDS.AddXP(player,echoId=="SkySanctum" and 160 or 85)
  PDS.AddGold(player,echoId=="SkySanctum" and 65 or 25)
  PDS.Push(player)
  PDS.Notify(player,"Grand Ascension discovered: "..echoId.."! Earned XP and gold.")
  player:SetAttribute("GrandAscensionLastDiscovery",key)
 end
end)
Players.PlayerRemoving:Connect(function(player)
 travelTime[player]=nil;discoveryTime[player]=nil
end)
print("[Ascension] Grand kingdom active: 8 verified 3D transit gates, 7 persistent discovery echoes")