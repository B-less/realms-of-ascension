local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local Theme=require(RS:WaitForChild("UITheme"))
local R=RS:WaitForChild("Remotes")
local dataRemote=R:WaitForChild("WorldEventData")
local actionRemote=R:WaitForChild("WorldEventAction")

local gui=Instance.new("ScreenGui")
gui.Name="WorldEventUI"
gui.ResetOnSpawn=false
gui.DisplayOrder=20
Theme.applyScreenGui(gui)
gui.Parent=player:WaitForChild("PlayerGui")

local frame=Theme.makePanel(gui,{Name="EventBanner",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,-92),Size=UDim2.new(.48,0,0,82),BackgroundColor3=Theme.Palette.Surface,BackgroundTransparency=.04,Visible=false,Radius=Theme.Radius.Large,StrokeTransparency=.35})
local frameLimit=Instance.new("UISizeConstraint");frameLimit.MinSize=Vector2.new(300,82);frameLimit.MaxSize=Vector2.new(460,82);frameLimit.Parent=frame

local liveDot=Instance.new("Frame")
liveDot.Size=UDim2.fromOffset(8,8);liveDot.Position=UDim2.fromOffset(12,12)
liveDot.BackgroundColor3=Theme.Palette.Danger;liveDot.BorderSizePixel=0;liveDot.Parent=frame
Instance.new("UICorner",liveDot).CornerRadius=UDim.new(1,0)

local liveText=Instance.new("TextLabel")
liveText.BackgroundTransparency=1;liveText.Position=UDim2.fromOffset(25,5);liveText.Size=UDim2.fromOffset(46,20)
liveText.Font=Theme.Fonts.Black;liveText.TextSize=Theme.Type.Caption;liveText.Text="LIVE";liveText.TextColor3=Theme.Palette.Danger;liveText.TextXAlignment=Enum.TextXAlignment.Left;liveText.Parent=frame

local title=Instance.new("TextLabel")
title.BackgroundTransparency=1;title.Position=UDim2.fromOffset(72,4);title.Size=UDim2.new(1,-84,0,22)
title.Font=Theme.Fonts.Black;title.TextSize=Theme.Type.Subtitle;title.TextColor3=Theme.Palette.Warning;title.TextXAlignment=Enum.TextXAlignment.Left;title.TextTruncate=Enum.TextTruncate.AtEnd;title.Parent=frame

local info=Instance.new("TextLabel")
info.BackgroundTransparency=1;info.Position=UDim2.fromOffset(12,28);info.Size=UDim2.new(1,-24,0,28)
info.Font=Theme.Fonts.Bold;info.TextSize=Theme.Type.Caption;info.TextColor3=Theme.Palette.Text;info.TextWrapped=true;info.TextXAlignment=Enum.TextXAlignment.Left;info.TextYAlignment=Enum.TextYAlignment.Top;info.Parent=frame

local barBg=Instance.new("Frame")
barBg.Position=UDim2.new(0,12,1,-20);barBg.Size=UDim2.new(1,-24,0,9);barBg.BackgroundColor3=Theme.Palette.SurfaceHover;barBg.BorderSizePixel=0;barBg.Parent=frame
Instance.new("UICorner",barBg).CornerRadius=UDim.new(1,0)
local bar=Instance.new("Frame")
bar.Size=UDim2.fromScale(0,1);bar.BackgroundColor3=Theme.Palette.Accent;bar.BorderSizePixel=0;bar.Parent=barBg
Instance.new("UICorner",bar).CornerRadius=UDim.new(1,0)
local progressText=Instance.new("TextLabel")
progressText.BackgroundTransparency=1;progressText.Size=UDim2.fromScale(1,1);progressText.Font=Theme.Fonts.Black;progressText.TextSize=Theme.Type.Caption;progressText.TextColor3=Theme.Palette.Text;progressText.TextStrokeTransparency=.55;progressText.Parent=barBg

local current=nil
local token=0
local shown=false
local pulse=0

local function show()
 if shown then return end
 shown=true;frame.Visible=true;frame.Position=UDim2.new(.5,0,0,-92)
 TweenService:Create(frame,TweenInfo.new(.2,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,0,44)}):Play()
end

local function hide(my)
 TweenService:Create(frame,TweenInfo.new(.16,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=UDim2.new(.5,0,0,-92)}):Play()
 task.delay(.18,function()if token==my then frame.Visible=false;shown=false end end)
end

local function render()
 if not current or not current.Active then return end
 local elapsed=os.clock()-(current.receivedAt or os.clock())
 local remain=math.max(0,math.ceil((current.Remaining or 0)-elapsed))
 local kills=current.Kills or 0
 local target=math.max(1,current.Target or 1)
 title.Text=current.Title or "WORLD EVENT"
 info.Text=("%s\nTime remaining: %d:%02d"):format(current.Description or "",math.floor(remain/60),remain%60)
 progressText.Text=("Progress: %d / %d"):format(kills,target)
 bar:TweenSize(UDim2.fromScale(math.clamp(kills/target,0,1),1),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,.2,true)
end

dataRemote.OnClientEvent:Connect(function(p)
 if type(p)~="table" then return end
 token+=1
 local my=token
 if p.Active then
  current=p;current.receivedAt=os.clock()
  title.TextColor3=Theme.Palette.Warning
  liveText.Visible=true;liveDot.Visible=true;barBg.Visible=true
  show();render()
 elseif p.Completed~=nil then
  current=nil;show()
  liveText.Visible=false;liveDot.Visible=false;barBg.Visible=false
  title.Text=p.Completed and "WORLD EVENT COMPLETE" or "WORLD EVENT ENDED"
  title.TextColor3=p.Completed and Theme.Palette.Positive or Theme.Palette.Warning
  info.Text=p.Message or ""
  task.delay(5,function()if token==my then hide(my) end end)
 else
  current=nil
  if shown then hide(my) end
 end
end)

RunService.RenderStepped:Connect(function(dt)
 if current and current.Active then
  render()
  pulse+=dt
  liveDot.BackgroundTransparency=.15+.55*((math.sin(pulse*5)+1)/2)
 end
end)

actionRemote:FireServer("Refresh")
print("[Ascension] World event UI ready")
