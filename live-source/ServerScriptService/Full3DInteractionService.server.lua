-- Immersive 3D world terminals. Uses physical ProximityPrompt on actual 3D parts.
-- The event only opens read-only Codex pages; never grants inventory or access rights.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local PPS=game:GetService("ProximityPromptService")
local remotes=RS:WaitForChild("Remotes")
local remote=remotes:FindFirstChild("Full3DInteract")
if not remote then
 remote=Instance.new("RemoteEvent");remote.Name="Full3DInteract";remote.Parent=remotes
end
assert(remote:IsA("RemoteEvent"))
local world=workspace:WaitForChild("AscensionFull3DWorld",20)
local tabs={STATUS=true,QUESTS=true,WEAPONS=true,BAG=true,REALMS=true,FACTION=true,SEASON=true}
local last=setmetatable({},{__mode="k"})
if world then
 PPS.PromptTriggered:Connect(function(prompt,player)
  if not prompt or not prompt:IsDescendantOf(world) or not player or not player:IsA("Player") then return end
  local tab=prompt:GetAttribute("CodexTab")
  if not tabs[tab] or not prompt.Enabled then return end
  local char=player.Character;local humanoid=char and char:FindFirstChildOfClass("Humanoid")
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local part=prompt.Parent
  if not humanoid or humanoid.Health<=0 or not root or not part or not part:IsA("BasePart") then return end
  if (root.Position-part.Position).Magnitude>prompt.MaxActivationDistance+4 then return end
  local now=os.clock()
  if now-(last[player] or -100)<.35 then return end
  last[player]=now
  remote:FireClient(player,tab)
 end)
end
Players.PlayerRemoving:Connect(function(player)last[player]=nil end)
print("[Ascension] Full 3D world terminals ready: physical 3D interactions only")