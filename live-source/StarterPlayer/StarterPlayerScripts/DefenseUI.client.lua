local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Theme=require(RS:WaitForChild("UITheme"))
local player=Players.LocalPlayer
local remotes=RS:WaitForChild("Remotes")
local action=remotes:WaitForChild("DefenseAction")
local feedback=remotes:WaitForChild("DefenseFeedback")

local gui=Instance.new("ScreenGui");gui.Name="AscensionDefense";gui.ResetOnSpawn=false;gui.DisplayOrder=13;Theme.applyScreenGui(gui);gui.Parent=player:WaitForChild("PlayerGui")
local frame=Theme.makePanel(gui,{Name="GuardBar",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-142),Size=UDim2.new(.26,0,0,18),BackgroundColor3=Theme.Palette.Surface,BackgroundTransparency=.08,Radius=Theme.Radius.Pill});local frameLimit=Instance.new("UISizeConstraint");frameLimit.MinSize=Vector2.new(170,18);frameLimit.MaxSize=Vector2.new(250,20);frameLimit.Parent=frame
local fill=Instance.new("Frame");fill.Size=UDim2.fromScale(1,1);fill.BackgroundColor3=Theme.Palette.Accent;fill.BorderSizePixel=0;fill.Parent=frame;local fillCorner=Instance.new("UICorner");fillCorner.CornerRadius=UDim.new(0,Theme.Radius.Pill);fillCorner.Parent=fill
local label=Theme.makeLabel(frame,{Name="GuardValue",Size=UDim2.fromScale(1,1),Font=Theme.Fonts.Black,TextSize=Theme.Type.Caption,TextColor3=Theme.Palette.Text,TextXAlignment=Enum.TextXAlignment.Center,ZIndex=2});label.TextStrokeTransparency=.65

local held=false
local function setBlock(v)
 if held==v then return end
 held=v;action:FireServer(v)
end
UIS.InputBegan:Connect(function(i,p)
 if p then return end
 if i.UserInputType==Enum.UserInputType.MouseButton2 or i.KeyCode==Enum.KeyCode.X or i.KeyCode==Enum.KeyCode.ButtonL2 then setBlock(true) end
end)
UIS.InputEnded:Connect(function(i)
 if i.UserInputType==Enum.UserInputType.MouseButton2 or i.KeyCode==Enum.KeyCode.X or i.KeyCode==Enum.KeyCode.ButtonL2 then setBlock(false) end
end)

if UIS.TouchEnabled then
 local b=Theme.makeButton(gui,{Name="GuardButton",AnchorPoint=Vector2.new(1,1),Position=UDim2.new(1,-112,1,-170),Size=UDim2.new(.18,0,.085,0),BackgroundColor3=Theme.Palette.SurfaceRaised,HoverColor3=Theme.Palette.SurfaceHover,Text="GUARD",TextColor3=Theme.Palette.Text,Font=Theme.Fonts.Black,TextSize=Theme.Type.Button,Radius=Theme.Radius.Large});local bLimit=Instance.new("UISizeConstraint");bLimit.MinSize=Vector2.new(70,52);bLimit.MaxSize=Vector2.new(96,64);bLimit.Parent=b
 b.MouseButton1Down:Connect(function()setBlock(true)end);b.MouseButton1Up:Connect(function()setBlock(false)end);b.MouseLeave:Connect(function()setBlock(false)end)
end

local function redraw()
 local g=player:GetAttribute("Guard") or 100;local m=player:GetAttribute("MaxGuard") or 100;local r=math.clamp(g/math.max(1,m),0,1)
 TweenService:Create(fill,TweenInfo.new(.12),{Size=UDim2.fromScale(r,1)}):Play()
 fill.BackgroundColor3=r<.25 and Theme.Palette.Danger or (player:GetAttribute("Blocking") and Theme.Palette.Positive or Theme.Palette.Accent)
 label.Text=(player:GetAttribute("Blocking") and "GUARD  " or "DEFENSE  ")..g
 frame.Visible=g<m or player:GetAttribute("Blocking")==true
end
for _,a in ipairs({"Guard","MaxGuard","Blocking"}) do player:GetAttributeChangedSignal(a):Connect(redraw) end
redraw()

local function flash(color,text)
 local t=Theme.makeLabel(gui,{Name="DefenseFlash",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.42),Size=UDim2.new(.42,0,.12,0),Font=Theme.Fonts.Black,Text=text,TextColor3=color,TextSize=38,TextTransparency=0,TextXAlignment=Enum.TextXAlignment.Center});t.TextStrokeTransparency=.35;local limit=Instance.new("UISizeConstraint");limit.MinSize=Vector2.new(240,64);limit.MaxSize=Vector2.new(360,90);limit.Parent=t
 TweenService:Create(t,TweenInfo.new(.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{TextSize=52,TextTransparency=1,TextStrokeTransparency=1}):Play();Debris:AddItem(t,.45)
end
feedback.OnClientEvent:Connect(function(kind,damage,guard)
 if kind=="Parry" then flash(Theme.Palette.AccentHover,"PERFECT PARRY");player:SetAttribute("LastParryFeedback",os.clock())
 elseif kind=="Dodge" then flash(Theme.Palette.Positive,"PERFECT DODGE");player:SetAttribute("LastDodgeFeedback",os.clock())
 elseif kind=="GuardBreak" then flash(Theme.Palette.Danger,"GUARD BROKEN")
 elseif kind=="Block" then flash(Theme.Palette.Accent,"BLOCK")
 end
end)
player:SetAttribute("DefenseUIReady",true)
print("[Ascension] Defense UI ready")