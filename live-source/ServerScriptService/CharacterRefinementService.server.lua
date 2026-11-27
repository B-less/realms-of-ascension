local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local PDS=require(script.Parent:WaitForChild("PlayerDataService"))

local COLORS={
 Warrior=Color3.fromRGB(255,118,65),
 Archer=Color3.fromRGB(95,225,135),
 Mage=Color3.fromRGB(115,165,255),
}

local state=setmetatable({}, {__mode="k"})

local function clear(char)
 local old=char:FindFirstChild("AscensionRefinement")
 if old then old:Destroy() end
 local hi=char:FindFirstChild("AscensionRoleOutline")
 if hi then hi:Destroy() end
end

local function apply(player)
 local char=player.Character
 local data=PDS.Get(player)
 if not char or not data then return end
 clear(char)
 local color=COLORS[data.Role] or Color3.fromRGB(145,175,255)
 local folder=Instance.new("Folder");folder.Name="AscensionRefinement";folder.Parent=char
 local hi=Instance.new("Highlight")
 hi.Name="AscensionRoleOutline";hi.Adornee=char;hi.FillTransparency=1;hi.OutlineTransparency=.78;hi.OutlineColor=color;hi.DepthMode=Enum.HighlightDepthMode.Occluded;hi.Parent=char
 local torso=char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
 local light
 if torso then
  light=Instance.new("PointLight");light.Name="RoleAuraLight";light.Color=color;light.Range=7;light.Brightness=.18;light.Shadows=false;light.Parent=folder
  local weld=Instance.new("WeldConstraint")
  local anchor=Instance.new("Part");anchor.Name="RoleAuraAnchor";anchor.Size=Vector3.new(.2,.2,.2);anchor.Transparency=1;anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.Massless=true;anchor.CFrame=torso.CFrame;anchor.Parent=folder
  weld.Part0=torso;weld.Part1=anchor;weld.Parent=anchor
  light.Parent=anchor
 end
 state[player]={char=char,highlight=hi,light=light,color=color}
 player:SetAttribute("CharacterRefinementReady",true)
 player:SetAttribute("CharacterRoleVisual",data.Role)
end

local function onPlayer(p)
 p.CharacterAdded:Connect(function()task.wait(.45);apply(p)end)
 if p.Character then task.defer(apply,p) end
 for _,a in ipairs({"Sprinting","Blocking"}) do p:GetAttributeChangedSignal(a):Connect(function()end) end
end
for _,p in ipairs(Players:GetPlayers()) do onPlayer(p) end
Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(function(p)state[p]=nil end)
PDS.Changed:Connect(function(p,reason)
 if reason=="Loaded" or reason=="Role" then task.defer(apply,p) end
end)

RunService.Heartbeat:Connect(function()
 local now=Workspace:GetServerTimeNow()
 for p,s in pairs(state) do
  if not s.char.Parent then state[p]=nil;continue end
  local active=p:GetAttribute("Sprinting")==true or p:GetAttribute("Blocking")==true or (p:GetAttribute("CombatUntil") or 0)>now
  if s.highlight then s.highlight.OutlineTransparency=active and .38 or .82 end
  if s.light then s.light.Brightness=active and .85 or .12;s.light.Range=active and 11 or 6 end
 end
end)
print("[Ascension] Character refinement service ready")