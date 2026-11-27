-- REALMS OF ASCENSION / FULL 3D IMMERSIVE VIEW.
-- Desktop: physical 3D world with optional 2D interfaces hidden by default.
-- F10 restores the legacy HUD. Touch-only platforms retain necessary controls.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local StarterGui=game:GetService("StarterGui")
local player=Players.LocalPlayer
local guiRoot=player:WaitForChild("PlayerGui")
local world=workspace:WaitForChild("AscensionFull3DWorld",18)
if not world then return end
local defaultImmersive=UIS.KeyboardEnabled and not UIS.TouchEnabled
local immersive=false
local previous=setmetatable({},{__mode="k"})
local connections=setmetatable({},{__mode="k"})
local function isCodex(gui)
 return gui.Name=="AscensionCodexUI" or gui.Name=="ProximityPrompts" or gui.Name=="AscensionAdminLauncher"
end
local function adminOverride(gui)
 return (gui.Name=="AscensionWindows" and gui:GetAttribute("AdminModalOpen")==true) or (gui.Name=="GodPowersPanel" and gui:GetAttribute("AdminAuthorized")==true)
end
local function manage(gui)
 if not gui:IsA("ScreenGui") then return end
 if isCodex(gui) then
  gui.Enabled=true
  return
 end
 if previous[gui]==nil then previous[gui]=gui.Enabled end
 if immersive then
  if gui.Enabled and not adminOverride(gui) then gui.Enabled=false end
 else
  local prior=previous[gui]
  if prior~=nil then gui.Enabled=prior end
 end
 if not connections[gui] then
  connections[gui]=gui:GetPropertyChangedSignal("Enabled"):Connect(function()
   if immersive and gui.Enabled and not adminOverride(gui) then
    task.defer(function()
     if immersive and gui.Parent and gui.Enabled and not adminOverride(gui) then gui.Enabled=false end
    end)
   end
  end)
  gui.Destroying:Once(function()
   if connections[gui] then connections[gui]:Disconnect();connections[gui]=nil end
   previous[gui]=nil
  end)
 end
end
local function apply(mode)
 immersive=mode
 player:SetAttribute("Immersive3D",mode)
 for _,gui in ipairs(guiRoot:GetChildren())do manage(gui)end
end
guiRoot.ChildAdded:Connect(function(gui)
 task.defer(function()if gui.Parent then manage(gui)end end)
end)
-- A local request also allows protected tests and future in-world mode switches.
player:GetAttributeChangedSignal("Immersive3DRequest"):Connect(function()
 local wanted=player:GetAttribute("Immersive3DRequest")
 if type(wanted)=="boolean" then apply(wanted) end
end)
UIS.InputBegan:Connect(function(input,processed)
 if processed then return end
 if input.KeyCode==Enum.KeyCode.F10 then
  apply(not immersive)
  pcall(function()
   StarterGui:SetCore("SendNotification",{Title="Realms of Ascension",
    Text=immersive and "FULL 3D VIEW | F10 for HUD" or "Classic HUD restored | F10 for 3D",
    Duration=3})
  end)
 end
end)
apply(defaultImmersive)
print("[Ascension] Full 3D immersive view ready: desktop="..tostring(defaultImmersive).." F10 toggle; touch controls protected")