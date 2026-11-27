local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Theme=require(RS:WaitForChild("UITheme"))
local player=Players.LocalPlayer
local R=RS:WaitForChild("Remotes")
local dataRemote=R:WaitForChild("GuildData")
local actionRemote=R:WaitForChild("GuildAction")
local inviteRemote=R:WaitForChild("GuildInvite")

local gui=Instance.new("ScreenGui"); gui.Name="GuildUI"; gui.ResetOnSpawn=false; gui.DisplayOrder=10; Theme.applyScreenGui(gui); gui.Parent=player:WaitForChild("PlayerGui")
local function corner(x,r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or Theme.Radius.Medium); c.Parent=x end
local function label(p,t,pos,size,fs) return Theme.makeLabel(p,{Text=t or "",TextColor3=Theme.Palette.Text,Font=Theme.Fonts.Regular,TextSize=fs or Theme.Type.Body,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,Position=pos,Size=size}) end
local function button(p,t,pos,size) return Theme.makeButton(p,{Text=t,Font=Theme.Fonts.Bold,TextSize=Theme.Type.Caption,TextColor3=Theme.Palette.Text,BackgroundColor3=Theme.Palette.Accent,HoverColor3=Theme.Palette.AccentHover,Position=pos,Size=size,Radius=Theme.Radius.Medium}) end

local open=button(gui,"Guild [U]",UDim2.new(0,130,0,8),UDim2.fromOffset(108,34))
local panel=Theme.makePanel(gui,{Name="Panel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.9,.82),BackgroundColor3=Theme.Palette.Surface,Visible=false,Radius=Theme.Radius.Large});local panelLimit=Instance.new("UISizeConstraint");panelLimit.MinSize=Vector2.new(330,320);panelLimit.MaxSize=Vector2.new(600,470);panelLimit.Parent=panel
local title=label(panel,"GUILD",UDim2.new(0,16,0,10),UDim2.new(1,-70,0,30),Theme.Type.Title);title.Font=Theme.Fonts.Black
local close=button(panel,"X",UDim2.new(1,-48,0,10),UDim2.fromOffset(34,30))
local info=label(panel,"No guild",UDim2.new(0,16,0,48),UDim2.new(1,-32,0,42),15)
local nameBox=Instance.new("TextBox");nameBox.PlaceholderText="Guild name";nameBox.Text="";nameBox.Font=Theme.Fonts.Regular;nameBox.TextSize=Theme.Type.Body;nameBox.TextColor3=Theme.Palette.Text;nameBox.PlaceholderColor3=Theme.Palette.TextMuted;nameBox.BackgroundColor3=Theme.Palette.SurfaceRaised;nameBox.BorderSizePixel=0;nameBox.Position=UDim2.new(0,16,0,94);nameBox.Size=UDim2.fromOffset(240,36);nameBox.Parent=panel;corner(nameBox,Theme.Radius.Medium)
local create=button(panel,"CREATE GUILD",UDim2.new(0,266,0,94),UDim2.fromOffset(130,36))
local leave=button(panel,"LEAVE",UDim2.new(1,-116,0,94),UDim2.fromOffset(100,36))
local members=Instance.new("ScrollingFrame");members.Position=UDim2.new(0,16,0,146);members.Size=UDim2.new(.58,-20,1,-164);members.BackgroundColor3=Theme.Palette.SurfaceRaised;members.BorderSizePixel=0;members.AutomaticCanvasSize=Enum.AutomaticSize.Y;members.CanvasSize=UDim2.new();members.ScrollBarThickness=4;members.Parent=panel;corner(members,8)
local ml=Instance.new("UIListLayout");ml.Padding=UDim.new(0,5);ml.Parent=members
local online=Instance.new("ScrollingFrame");online.Position=UDim2.new(.58,4,0,146);online.Size=UDim2.new(.42,-20,1,-164);online.BackgroundColor3=Theme.Palette.SurfaceRaised;online.BorderSizePixel=0;online.AutomaticCanvasSize=Enum.AutomaticSize.Y;online.CanvasSize=UDim2.new();online.ScrollBarThickness=4;online.Parent=panel;corner(online,8)
local ol=Instance.new("UIListLayout");ol.Padding=UDim.new(0,5);ol.Parent=online

local latest={Guild=nil}
local function clear(x) for _,c in ipairs(x:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end end
local function redraw()
 clear(members);clear(online)
 local g=latest.Guild
 nameBox.Visible=not g;create.Visible=not g;leave.Visible=g~=nil
 if not g then info.Text=("No guild  •  Creation cost: %d gold"):format(latest.CreateCost or 2000);return end
 info.Text=("%s  •  Lv %d  •  XP %d/%d  •  Rank: %s"):format(g.Name,g.Level or 1,g.Progress or 0,g.Need or 0,g.Rank or "Member")
 for _,m in ipairs(g.Members or {}) do
  local row=Instance.new("Frame");row.Size=UDim2.new(1,-6,0,50);row.BackgroundColor3=Theme.Palette.SurfaceHover;row.BorderSizePixel=0;row.Parent=members;corner(row,Theme.Radius.Small)
  label(row,m.Name.."  ["..m.Rank.."]",UDim2.new(0,8,0,4),UDim2.new(1,-155,1,-8),12)
  if g.Rank=="Owner" and m.UserId~=player.UserId then
   local promote=button(row,m.Rank=="Officer" and "DEMOTE" or "PROMOTE",UDim2.new(1,-146,0,8),UDim2.fromOffset(72,30))
   promote.Activated:Connect(function() actionRemote:FireServer(m.Rank=="Officer" and "Demote" or "Promote",m.UserId) end)
   local kick=button(row,"KICK",UDim2.new(1,-68,0,8),UDim2.fromOffset(60,30));kick.Activated:Connect(function() actionRemote:FireServer("Kick",m.UserId) end)
  end
 end
 local canInvite=g.Rank=="Owner" or g.Rank=="Officer"
 local inGuild={} for _,m in ipairs(g.Members or {}) do inGuild[m.UserId]=true end
 for _,p in ipairs(Players:GetPlayers()) do if p~=player and not inGuild[p.UserId] then
  local row=Instance.new("Frame");row.Size=UDim2.new(1,-6,0,46);row.BackgroundColor3=Theme.Palette.SurfaceHover;row.BorderSizePixel=0;row.Parent=online;corner(row,Theme.Radius.Small)
  label(row,p.DisplayName,UDim2.new(0,7,0,4),UDim2.new(1,-76,1,-8),12)
  if canInvite then local inv=button(row,"INVITE",UDim2.new(1,-68,0,8),UDim2.fromOffset(60,28));inv.Activated:Connect(function() actionRemote:FireServer("Invite",p.UserId) end) end
 end end
end

dataRemote.OnClientEvent:Connect(function(p) if type(p)=="table" then latest=p;redraw() end end)
create.Activated:Connect(function() actionRemote:FireServer("Create",nameBox.Text) end)
leave.Activated:Connect(function() actionRemote:FireServer("Leave") end)
inviteRemote.OnClientEvent:Connect(function(p)
 if type(p)~="table" then return end
 if p.System then info.Text=p.Message or "Guild updated";return end
 local pop=Theme.makePanel(gui,{Name="GuildInvite",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.22),Size=UDim2.new(.76,0,0,115),BackgroundColor3=Theme.Palette.SurfaceRaised,Radius=Theme.Radius.Large});local popLimit=Instance.new("UISizeConstraint");popLimit.MinSize=Vector2.new(300,115);popLimit.MaxSize=Vector2.new(380,115);popLimit.Parent=pop
 label(pop,(p.FromName or "Player").." invited you to "..(p.GuildName or "a guild"),UDim2.new(0,12,0,10),UDim2.new(1,-24,0,45),14)
 local y=button(pop,"ACCEPT",UDim2.new(0,12,1,-46),UDim2.fromOffset(150,34));local n=button(pop,"DECLINE",UDim2.new(1,-162,1,-46),UDim2.fromOffset(150,34))
 y.Activated:Connect(function() actionRemote:FireServer("Accept",p.FromUserId);pop:Destroy() end);n.Activated:Connect(function() actionRemote:FireServer("Decline",p.FromUserId);pop:Destroy() end)
 task.delay(p.Expires or 45,function() if pop.Parent then pop:Destroy() end end)
end)
local function setOpen(v) if v then actionRemote:FireServer("Refresh");redraw();Theme.tweenOpen(panel) else Theme.tweenClose(panel) end end
open.Activated:Connect(function()setOpen(not panel.Visible)end);close.Activated:Connect(function()setOpen(false)end)
UIS.InputBegan:Connect(function(i,p)if not p and not UIS:GetFocusedTextBox() and i.KeyCode==Enum.KeyCode.U then setOpen(not panel.Visible)end end)
Players.PlayerAdded:Connect(redraw);Players.PlayerRemoving:Connect(redraw)
actionRemote:FireServer("Refresh")
print("[Ascension] Guild UI ready")
