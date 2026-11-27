local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Theme=require(RS:WaitForChild("UITheme"))
local remote=RS:WaitForChild("AscensionEmote",20)
if not remote then return end
local gui=Instance.new("ScreenGui")
gui.Name="AscensionEmotes"
gui.ResetOnSpawn=false
gui.DisplayOrder=15
Theme.applyScreenGui(gui)
gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
local function button(parent,name,pos,size)
 return Theme.makeButton(parent,{Text=name,Position=pos,Size=size,BackgroundColor3=Theme.Palette.SurfaceRaised,HoverColor3=Theme.Palette.SurfaceHover,TextColor3=Theme.Palette.Text,Font=Theme.Fonts.Bold,TextSize=Theme.Type.Button,Radius=Theme.Radius.Medium})
end
local toggle=button(gui,"Emotes [B]",UDim2.new(0,14,0.68,0),UDim2.fromOffset(108,42))
local panel=Theme.makePanel(gui,{Name="EmoteWheel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(300,300),BackgroundColor3=Theme.Palette.Surface,BackgroundTransparency=.05,Visible=false,Radius=Theme.Radius.Pill,StrokeTransparency=.45})
Theme.makeResponsiveScale(panel,{Reference=Vector2.new(900,650),MinScale=.72,MaxScale=1})
local title=Theme.makeLabel(panel,{Name="Title",AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,.07),Size=UDim2.fromOffset(180,28),Text="EMOTE WHEEL",Font=Theme.Fonts.Bold,TextSize=Theme.Type.Subtitle,TextColor3=Theme.Palette.Text,TextXAlignment=Enum.TextXAlignment.Center})
local names={"Wave","Point","Cheer","Laugh","Dance","Dance2","Dance3"}
for i,name in ipairs(names) do
 local theta=(i-1)*2*math.pi/#names-math.pi/2
 local b=button(panel,name,UDim2.fromScale(0.5+0.36*math.cos(theta),0.5+0.36*math.sin(theta)),UDim2.fromOffset(70,40))
 b.AnchorPoint=Vector2.new(0.5,0.5)
 b.Activated:Connect(function() remote:FireServer(name); Theme.tweenClose(panel) end)
end
local stop=button(panel,"Stop",UDim2.fromScale(0.5,0.5),UDim2.fromOffset(70,42))
stop.AnchorPoint=Vector2.new(0.5,0.5)
stop.Activated:Connect(function() remote:FireServer("Stop"); Theme.tweenClose(panel) end)
local function togglePanel()
 if panel.Visible then Theme.tweenClose(panel) else Theme.tweenOpen(panel) end
end
toggle.Activated:Connect(togglePanel)
UIS.InputBegan:Connect(function(input,processed)
 if not processed and input.KeyCode==Enum.KeyCode.B then togglePanel() end
end)
