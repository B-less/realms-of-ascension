local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")

local Theme=require(RS:WaitForChild("UITheme"))
local player=Players.LocalPlayer
local remote=RS:WaitForChild("Remotes"):WaitForChild("SprintAction")

local gui=Instance.new("ScreenGui")
gui.Name="AscensionStamina"
gui.ResetOnSpawn=false
gui.DisplayOrder=8
Theme.applyScreenGui(gui)
gui.Parent=player:WaitForChild("PlayerGui")

local frame=Theme.makePanel(gui,{
 Name="StaminaBar",
 AnchorPoint=Vector2.new(.5,1),
 Position=UDim2.new(.5,0,1,-112),
 Size=UDim2.new(.3,0,0,24),
 BackgroundTransparency=.08,
 Radius=Theme.Radius.Pill,
})
local frameLimit=Instance.new("UISizeConstraint")
frameLimit.MinSize=Vector2.new(180,22)
frameLimit.MaxSize=Vector2.new(320,26)
frameLimit.Parent=frame

local fill=Instance.new("Frame")
fill.Name="Fill"
fill.Size=UDim2.fromScale(1,1)
fill.BackgroundColor3=Theme.Palette.Positive
fill.BorderSizePixel=0
fill.Parent=frame
local fillCorner=Instance.new("UICorner")
fillCorner.CornerRadius=UDim.new(0,Theme.Radius.Pill)
fillCorner.Parent=fill

local text=Theme.makeLabel(frame,{
 Name="Value",
 Text="STAMINA 100",
 Font=Theme.Fonts.Bold,
 TextSize=Theme.Type.Caption,
 TextColor3=Theme.Palette.Text,
 TextXAlignment=Enum.TextXAlignment.Center,
 Size=UDim2.fromScale(1,1),
 ZIndex=2,
})
text.TextStrokeTransparency=.72

local sprintHeld=false
local function request(on)
 sprintHeld=on
 remote:FireServer(on)
end

UIS.InputBegan:Connect(function(input,processed)
 if processed then return end
 if input.KeyCode==Enum.KeyCode.LeftShift or input.KeyCode==Enum.KeyCode.RightShift or input.KeyCode==Enum.KeyCode.ButtonL3 then request(true) end
end)
UIS.InputEnded:Connect(function(input)
 if input.KeyCode==Enum.KeyCode.LeftShift or input.KeyCode==Enum.KeyCode.RightShift or input.KeyCode==Enum.KeyCode.ButtonL3 then request(false) end
end)

if UIS.TouchEnabled then
 local b=Theme.makeButton(gui,{
  Name="SprintButton",
  Text="SPRINT",
  AnchorPoint=Vector2.new(1,1),
  Position=UDim2.new(1,-24,1,-116),
  Size=UDim2.new(.2,0,.075,0),
  BackgroundColor3=Theme.Palette.SurfaceRaised,
  HoverColor3=Theme.Palette.SurfaceHover,
  Radius=Theme.Radius.Large,
 })
 local limit=Instance.new("UISizeConstraint")
 limit.MinSize=Vector2.new(72,44)
 limit.MaxSize=Vector2.new(104,58)
 limit.Parent=b
 b.Activated:Connect(function()
  request(not sprintHeld)
  b.Text=sprintHeld and "STOP" or "SPRINT"
 end)
end

local lastRatio=1
local function redraw()
 local max=player:GetAttribute("MaxStamina") or 100
 local cur=player:GetAttribute("Stamina") or max
 local ratio=math.clamp(cur/math.max(max,1),0,1)
 text.Text=(player:GetAttribute("Sprinting") and "SPRINT  " or "STAMINA  ")..tostring(cur)
 if math.abs(ratio-lastRatio)>.005 then
  lastRatio=ratio
  TweenService:Create(fill,TweenInfo.new(.12,Enum.EasingStyle.Quad),{Size=UDim2.fromScale(ratio,1)}):Play()
 end
 fill.BackgroundColor3=ratio<.25 and Theme.Palette.Danger or Theme.Palette.Positive
 frame.Visible=ratio<.995 or player:GetAttribute("Sprinting")==true
end

for _,a in ipairs({"Stamina","MaxStamina","Sprinting"}) do player:GetAttributeChangedSignal(a):Connect(redraw) end
redraw()
player:SetAttribute("StaminaUIReady",true)
print("[Ascension] Stamina UI ready")
