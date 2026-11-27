local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local Workspace=game:GetService("Workspace")
local player=Players.LocalPlayer
local currentTween
local landingSeen=0

local function desired()
 if player:GetAttribute("Blocking") then return 66 end
 if player:GetAttribute("Sprinting") then return 77 end
 return 70
end

local function applyFov(duration)
 local cam=Workspace.CurrentCamera
 if not cam then return end
 if currentTween then currentTween:Cancel() end
 local target=desired()
 player:SetAttribute("MovementRealismFOV",target)
 currentTween=TweenService:Create(cam,TweenInfo.new(duration or .24,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{FieldOfView=target})
 currentTween:Play()
end

player:GetAttributeChangedSignal("Sprinting"):Connect(function()applyFov(.22)end)
player:GetAttributeChangedSignal("Blocking"):Connect(function()applyFov(.16)end)
player:GetAttributeChangedSignal("LastFallImpact"):Connect(function()
 local impact=player:GetAttribute("LastFallImpact") or 0
 if impact<=0 or impact==landingSeen then return end
 landingSeen=impact
 local cam=Workspace.CurrentCamera
 if not cam then return end
 local normal=desired()
 local dip=math.max(60,normal-math.clamp((impact-60)/20,2,7))
 if currentTween then currentTween:Cancel() end
 currentTween=TweenService:Create(cam,TweenInfo.new(.07,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{FieldOfView=dip})
 currentTween:Play()
 task.delay(.09,function()applyFov(.28)end)
end)
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()task.defer(applyFov,.01)end)
applyFov(.01)
player:SetAttribute("MovementRealismReady",true)
print("[Ascension] Movement realism camera ready")