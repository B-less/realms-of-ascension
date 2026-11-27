local Workspace=game:GetService("Workspace")

local roots={
 Workspace:WaitForChild("AscensionRedesign"),
 Workspace:FindFirstChild("Village"),
 Workspace:FindFirstChild("Zones"),
 Workspace:FindFirstChild("TrainingGrounds"),
 Workspace:FindFirstChild("PortalDecor"),
}

local visualWords={"Water","Lava","Banner","Vine","Crystal","Flame","Window","TreeCrown","TreeSnow","Leaf","Balloon","Blade","Rig","Rune","Glow","EnergyRing","Canopy","Awning","Cage","Chain"}
local forceWords={"Wall","Floor","Ground","Bridge","Deck","Rail","Post","Pillar","Stair","Foundation","Body","Roof","Door","Gate","Platform","Terrace","Plateau","Mesa","Citadel","Fortress","Tower","Stone","Rock","Island","Sanctum","Scaffold","Canyon","Temple","House","Arch"}

local function containsAny(name,list)
 for _,w in ipairs(list) do if string.find(name,w,1,true) then return true end end
 return false
end

local function shouldSolid(p)
 if not p:IsA("BasePart") then return false end
 if p.Transparency>=0.45 then return false end
 if p.Material==Enum.Material.Neon or p.Material==Enum.Material.Glass then return false end
 if containsAny(p.Name,visualWords) then return false end
 if p:GetAttribute("NoCollision")==true then return false end
 if containsAny(p.Name,forceWords) then return true end
 local s=p.Size
 local largeWall=(s.Y>=7 and (s.X>=4 or s.Z>=4))
 local largeFloor=(s.Y>=1 and s.X>=8 and s.Z>=8)
 return largeWall or largeFloor
end

local function sanitize(x)
 if shouldSolid(x) then
  x.CanCollide=true
  x.CanQuery=true
  x:SetAttribute("CollisionProtected",true)
 end
end

local fixed=0
for _,root in ipairs(roots) do
 if root then
  for _,x in ipairs(root:GetDescendants()) do
   if x:IsA("BasePart") then
    local before=x.CanCollide
    sanitize(x)
    if not before and x.CanCollide then fixed+=1 end
   end
  end
  root.DescendantAdded:Connect(function(x)task.defer(sanitize,x)end)
 end
end
Workspace:SetAttribute("CollisionWatchdogReady",true)
Workspace:SetAttribute("CollisionWatchdogFixed",fixed)
print("[Ascension] Collision watchdog ready; fixed",fixed)
