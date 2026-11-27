-- Visual-only NPC forge runtime. Idempotent with Edit-built accessories.
-- NPCStyler keeps original animations and interactable NPC logic.
local folder=workspace:WaitForChild("NPCs",20)
if not folder then return end
local forge=require(game:GetService("ServerStorage"):WaitForChild("AscensionNPCVisualForgeV2"))
local function upgrade(model)
 if not model:IsA("Model") then return end
 task.wait(.7) -- allow NPCStyler to dress moving R6 limbs first
 local ok,upgraded=pcall(forge.Upgrade,model)
 if not ok then warn("[Ascension] NPC V2 visual-only upgrade failed: "..tostring(upgraded))end
end
for _,model in ipairs(folder:GetChildren())do task.spawn(upgrade,model)end
folder.ChildAdded:Connect(function(model)task.spawn(upgrade,model)end)
local guideWorld=workspace:FindFirstChild("AscensionFull3DWorld")
local grand=guideWorld and guideWorld:FindFirstChild("GrandAscensionV2")
local guideFolder=grand and grand:FindFirstChild("PortalGuideNPCs")
if guideFolder then
 local guideForge=require(game.ServerStorage:WaitForChild("AscensionGuideVisualForgeV2"))
 guideForge.All() -- additive/idempotent for the 9 existing 3D portal guides
 guideFolder.ChildAdded:Connect(function(model)
  task.wait(.3)
  local ok,err=pcall(guideForge.Upgrade,model)
  if not ok then warn("[Ascension] Guide V2 failed: "..tostring(err))end
 end)
end
print("[Ascension] NPC visual forge V2 ready: 10 original characters plus 9 portal guides")