local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local camera=workspace.CurrentCamera

local launcherTexts={
 ["Party [L]"]="Party",["Guild [U]"]="Guild",["Trade [T]"]="Trade",["Style [Y]"]="Style",
 ["Evolution [J]"]="Evolve",["Passes [G]"]="Passes",["Gamepasses [G]"]="Passes",["Emotes [B]"]="Emotes",
}
local menuNames={H="Potion",M="Ride",P="Pets",K="Skills",["?"]="Help",B="Shop",L="Avatar",I="Stats",O="Options",ADM="Admin"}
local order={Shop=1,Avatar=2,Stats=3,Skills=4,Pets=5,Ride=6,Potion=7,Evolve=8,Party=9,Guild=10,Trade=11,Style=12,Passes=13,Emotes=14,Options=15,Help=16,Admin=17}
local managed={}
local panelManaged={}
local specialLauncherPositions=setmetatable({}, {__mode="k"})
local menuExpanded=false
local quickButton
local qualityButton
local savedMinimap
local schedule
local isModalOpen
local lastModalState=false


local function viewport()
 return camera and camera.ViewportSize or Vector2.new(1280,720)
end

local function launcherName(x)
 if not x:IsA("TextButton") or not x.Parent or not x.Parent:IsA("ScreenGui") then return nil end
 return menuNames[x:GetAttribute("AscensionNavKey")] or launcherTexts[x.Text] or x:GetAttribute("AscensionManagedName")
end

local function collect()
 table.clear(managed)
 for _,g in ipairs(pg:GetChildren()) do
  if g:IsA("ScreenGui") then
   for _,x in ipairs(g:GetChildren()) do
    local name=launcherName(x)
    if name then
     x:SetAttribute("AscensionManagedName",name)
     table.insert(managed,x)
     if not x:GetAttribute("AscensionQuickCloseBound") then
      x:SetAttribute("AscensionQuickCloseBound",true)
      x.Activated:Connect(function()
       if menuExpanded then
        menuExpanded=false
        if schedule then schedule() end
       end
      end)
     end
    end
   end
  end
 end
 table.sort(managed,function(a,b)return (order[launcherName(a)] or 99)<(order[launcherName(b)] or 99) end)
end

local function ensurePanelScale(gui)
 for _,x in ipairs(gui:GetChildren()) do
  if x:IsA("Frame") and x.AnchorPoint==Vector2.new(.5,.5) then
   if not panelManaged[x] then
    local existing=x:FindFirstChildOfClass("UIScale")
    if not existing then
     local s=Instance.new("UIScale");s.Name="AscensionResponsiveScale";s.Parent=x
     panelManaged[x]=s
    elseif existing.Name=="AscensionResponsiveScale" then panelManaged[x]=existing end
   end
  end
 end
end

local function apply()
 collect()
 local v=viewport()
 local mobile=UIS.TouchEnabled and not UIS.KeyboardEnabled
 local compact=mobile or v.X<750 or v.Y<480
 local portrait=compact and v.Y>v.X*1.12
 local portraitRowTop=portrait and math.clamp(math.floor(v.Y*.44),240,math.max(240,v.Y-255)) or 0
 if not compact then menuExpanded=false end
 local gap=4
 local margin=math.max(12,math.floor(v.X*.015))
 local main=pg:FindFirstChild("AscensionUI")
 local windows=pg:FindFirstChild("AscensionWindows")
 if windows and windows.DisplayOrder<120 then windows.DisplayOrder=120 end
 local modalBlocked=isModalOpen and isModalOpen() or false
 if modalBlocked then menuExpanded=false end
 local map=main and main:FindFirstChild("Minimap")
 local title=main and main:FindFirstChild("MinimapTitle")
 local mapSize=portrait and math.clamp(math.floor(v.X*.22),72,92) or (compact and math.clamp(math.floor(v.Y*.29),90,120) or math.clamp(math.floor(v.Y*.23),120,150))
 local mapTop=compact and 50 or 14
 if map then
  map.AnchorPoint=Vector2.new(1,0)
  map.Size=UDim2.fromOffset(mapSize,mapSize)
  map.Position=UDim2.new(1,-margin,0,mapTop)
 end
 if title then
  title.AnchorPoint=Vector2.new(1,0)
  title.Position=UDim2.new(1,-margin,0,mapTop+mapSize+6)
  title.Size=UDim2.fromOffset(math.max(mapSize,120),17)
  title.TextSize=compact and 11 or 13
 end
 if compact and menuExpanded and not savedMinimap then
  savedMinimap={map=map and map.Visible,title=title and title.Visible}
 end
 if not menuExpanded and savedMinimap then
  if map then map.Visible=savedMinimap.map == true end
  if title then title.Visible=savedMinimap.title == true end
  savedMinimap=nil
 end
 if compact and menuExpanded then
  if map then map.Visible=false end
  if title then title.Visible=false end
 end
 local h=compact and (v.Y<440 and 30 or 34) or 34
 local w=compact and (v.X<550 and 46 or 66) or 80
 local cols=compact and 4 or 3
 local rows=math.ceil(#managed/cols)
 local reserve=compact and 95 or 96
 local start=compact and math.max(54,math.min(76,v.Y-reserve-rows*(h+gap))) or mapTop+mapSize+36
 if not compact and start+rows*(h+gap)>v.Y-reserve then
  start=math.max(mapTop+mapSize+21,v.Y-reserve-rows*(h+gap))
 end
 for i,b in ipairs(managed) do
  local row=math.floor((i-1)/cols)
  local col=(i-1)%cols
  local name=launcherName(b)
  b.Text=name
  b.Visible=not compact or menuExpanded
  b.AnchorPoint=Vector2.new(1,0)
  b.Size=UDim2.fromOffset(w,h)
  b.Position=UDim2.new(1,-margin-(cols-1-col)*(w+gap),0,start+row*(h+gap))
  b.TextSize=compact and (v.X<550 and 9 or 11) or 12
  b.BackgroundColor3=Color3.fromRGB(22,30,46)
  if name=="Admin" then b.BackgroundColor3=Color3.fromRGB(70,28,36) end
  b.BackgroundTransparency=.08
  b.TextColor3=Color3.fromRGB(229,234,245)
  b.AutoButtonColor=true
  b.ZIndex=50
  local c=b:FindFirstChildOfClass("UICorner")
  if c then c.CornerRadius=UDim.new(0,8) end
 end
 if quickButton then
  quickButton.Visible=compact and not modalBlocked
  quickButton.Text=menuExpanded and "CLOSE MENU" or "MENU"
  quickButton.Size=UDim2.fromOffset(122,44)
  quickButton.Position=portrait and UDim2.new(1,-margin,0,portraitRowTop+92) or UDim2.new(1,-margin,1,-96)
 end
 if qualityButton then
  qualityButton.Visible=compact and not modalBlocked
  qualityButton.Text="FX: "..string.upper(tostring(player:GetAttribute("PerformanceMode") or "Auto"))
  qualityButton.Size=UDim2.fromOffset(118,44)
  qualityButton.Position=portrait and UDim2.new(1,-margin,0,portraitRowTop+44) or UDim2.new(1,-margin-128,1,-96)
 end
 -- Keep Journal/Arsenal away from touch joysticks and the quick-menu buttons.
 local function placeSpecialLauncher(guiName,buttonName,offset)
  local gui=pg:FindFirstChild(guiName)
  local b=gui and gui:FindFirstChild(buttonName)
  if not b or not b:IsA("GuiButton") then return end
  if not specialLauncherPositions[b] then specialLauncherPositions[b]=b.Position end
  if portrait then
   b.Position=UDim2.fromOffset(margin,portraitRowTop+offset)
  else
   b.Position=specialLauncherPositions[b]
  end
 end
 placeSpecialLauncher("ArsenalGalleryUI","OpenArsenal",42)
 placeSpecialLauncher("AdventureJournalUI","OpenJournal",90)
 player:SetAttribute("QuickMenuOpen",compact and menuExpanded)
 for _,gui in ipairs(pg:GetChildren()) do
  if gui:IsA("ScreenGui") then
   ensurePanelScale(gui)
  end
 end
 for frame,scale in pairs(panelManaged) do
  if frame.Parent then
   local abs=frame.AbsoluteSize
   if abs.X>0 and abs.Y>0 then
    local availX=math.max(180,v.X-24)
    local availY=math.max(160,v.Y-40)
    local unscaledX=abs.X/math.max(scale.Scale,.01)
    local unscaledY=abs.Y/math.max(scale.Scale,.01)
    scale.Scale=math.clamp(math.min(availX/unscaledX,availY/unscaledY,1),.35,1)
   end
  end
 end
 player:SetAttribute("ResponsiveUIButtonCount",#managed)
 player:SetAttribute("ResponsiveUIReady",true)
end

local pending=false
schedule=function()
 if pending then return end
 pending=true
 task.defer(function() pending=false;apply() end)
end
pg.DescendantAdded:Connect(function(x)
 if x:IsA("ScreenGui") or (x:IsA("GuiObject") and x.Parent and x.Parent:IsA("ScreenGui")) then schedule() end
end)
pg.DescendantRemoving:Connect(function(x)
 if x:IsA("ScreenGui") or (x:IsA("GuiObject") and x.Parent and x.Parent:IsA("ScreenGui")) then schedule() end
end)
-- Small-screen navigation is collapsed until explicitly opened; full desktop menu remains visible.
local quickGui=Instance.new("ScreenGui")
quickGui.Name="AscensionQuickMenu"
quickGui.ResetOnSpawn=false
quickGui.DisplayOrder=100
quickGui.Parent=pg
quickButton=Instance.new("TextButton")
quickButton.Name="NavigationToggle"
quickButton.AnchorPoint=Vector2.new(1,1)
quickButton.BackgroundColor3=Color3.fromRGB(30,43,66)
quickButton.BackgroundTransparency=.05
quickButton.TextColor3=Color3.fromRGB(250,240,209)
quickButton.Font=Enum.Font.GothamBold
quickButton.TextSize=13
quickButton.ZIndex=15
quickButton.AutoButtonColor=true
quickButton.Parent=quickGui
local toggleCorner=Instance.new("UICorner")
toggleCorner.CornerRadius=UDim.new(0,10)
toggleCorner.Parent=quickButton
quickButton.Activated:Connect(function()
 if isModalOpen and isModalOpen() then return end
 menuExpanded=not menuExpanded
 schedule()
end)
qualityButton=Instance.new("TextButton")
qualityButton.Name="GraphicsQualityToggle"
qualityButton.AnchorPoint=Vector2.new(1,1)
qualityButton.BackgroundColor3=Color3.fromRGB(34,52,62)
qualityButton.BackgroundTransparency=.05
qualityButton.TextColor3=Color3.fromRGB(232,249,245)
qualityButton.Font=Enum.Font.GothamBold
qualityButton.TextSize=12
qualityButton.ZIndex=15
qualityButton.AutoButtonColor=true
qualityButton.Parent=quickGui
local qualityCorner=Instance.new("UICorner")
qualityCorner.CornerRadius=UDim.new(0,10)
qualityCorner.Parent=qualityButton
qualityButton.Activated:Connect(function()
 if isModalOpen and isModalOpen() then return end
 local modes={"Auto","Low","Full"}
 local current=table.find(modes,player:GetAttribute("PerformanceMode")) or 1
 player:SetAttribute("PerformanceMode",modes[current%#modes+1])
 schedule()
end)
player:GetAttributeChangedSignal("PerformanceMode"):Connect(schedule)
isModalOpen=function()
 -- Real modal overlays sit in their own ScreenGuis and must outrank navigation.
 local win=pg:FindFirstChild("AscensionWindows")
 if win then
  for _,child in ipairs(win:GetChildren())do
   if (child:IsA("Frame") or child:IsA("TextButton")) and child.Visible then
    return true
   end
  end
 end
 local journal=pg:FindFirstChild("AdventureJournalUI")
 local overlay=journal and journal:FindFirstChild("JournalOverlay")
 if overlay and overlay.Visible then return true end
 local arsenal=pg:FindFirstChild("ArsenalGalleryUI")
 local arsenalOverlay=arsenal and arsenal:FindFirstChild("ArsenalOverlay")
 if arsenalOverlay and arsenalOverlay.Visible then return true end
 local inspect=pg:FindFirstChild("WeaponInspection")
 if inspect and inspect.Enabled then return true end
 return false
end
task.spawn(function()
 while quickGui.Parent do
  local blocked=isModalOpen()
  if blocked~=lastModalState then
   lastModalState=blocked
   if blocked then menuExpanded=false end
   schedule()
  end
  task.wait(.18)
 end
end)
local cameraConn
local function watchCamera()
 if cameraConn then cameraConn:Disconnect() end
 camera=workspace.CurrentCamera
 if camera then cameraConn=camera:GetPropertyChangedSignal("ViewportSize"):Connect(schedule) end
 schedule()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()
task.delay(1,schedule)
task.delay(3,schedule)
print("[Ascension] Responsive UI manager ready")