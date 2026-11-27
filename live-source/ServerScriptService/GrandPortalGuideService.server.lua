-- GRAND ASCENSION PORTAL WAYFINDERS: server-controlled, read-only guidance.
local Players=game:GetService("Players")
local PPS=game:GetService("ProximityPromptService")
local RS=game:GetService("ReplicatedStorage")
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))
local grand=workspace:WaitForChild("AscensionFull3DWorld"):WaitForChild("GrandAscensionV2")
local gates=grand:WaitForChild("GrandTravelers")
local guides=grand:WaitForChild("PortalGuideNPCs")
local remotes=RS:WaitForChild("Remotes")
local signal=remotes:FindFirstChild("PortalGuideSignal")
if not signal then
 signal=Instance.new("RemoteEvent")
 signal.Name="PortalGuideSignal";signal.Parent=remotes
end
assert(signal:IsA("RemoteEvent"),"PortalGuideSignal must be a RemoteEvent")
local last=setmetatable({},{__mode="k"})
local rolePortal={Warrior="ForgeGateFromCity",Mage="AcademyGateFromCity",Archer="SkygateFromCity"}
PPS.PromptTriggered:Connect(function(prompt,player)
 if prompt.Name~="PortalGuidePrompt" or not prompt:IsDescendantOf(guides) then return end
 local npc=prompt:FindFirstAncestorOfClass("Model")
 if not npc or npc.Parent~=guides or not prompt.Enabled then return end
 if not player:IsA("Player") or not player.Parent then return end
 local char=player.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local head=prompt.Parent
 if not root or not hum or hum.Health<=0 or not head or not head:IsA("BasePart") then return end
 if (root.Position-head.Position).Magnitude>prompt.MaxActivationDistance+4 then return end
 local now=os.clock()
 if now-(last[player] or -100)<.7 then return end
 last[player]=now
 local id=npc:GetAttribute("GuidePortalId")
 local class=nil
 if npc:GetAttribute("IsCentralWayfinder")==true then
  local d=PDS.Get(player)
  class=d and d.Role or player:GetAttribute("Role")
  id=rolePortal[class] or "SkygateFromCity"
 end
 if type(id)~="string" then return end
 local portal=gates:FindFirstChild(id)
 local gem=portal and portal:FindFirstChild("PhysicalArcaneCore")
 local portalPrompt=gem and gem:FindFirstChild("GrandTravelPrompt")
 if not portalPrompt or not portalPrompt.Enabled then return end
 local label=portalPrompt.ObjectText
 player:SetAttribute("PortalGuideLastSource",npc.Name)
 player:SetAttribute("PortalGuideLastTarget",id)
 signal:FireClient(player,id,label,gem.Position,npc.Name,class)
end)
Players.PlayerRemoving:Connect(function(player)
 last[player]=nil
end)
print("[Ascension] Portal Guide Service READY: nine 3D guides, class-specific Wayfinder, server-approved directions")