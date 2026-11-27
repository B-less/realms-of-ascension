local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")

local Theme=require(RS:WaitForChild("UITheme"))
local player=Players.LocalPlayer
local R=RS:WaitForChild("Remotes")
local dataRemote=R:WaitForChild("PartyData")
local actionRemote=R:WaitForChild("PartyAction")
local inviteRemote=R:WaitForChild("PartyInvite")

local gui=Instance.new("ScreenGui"); gui.Name="PartyUI"; gui.ResetOnSpawn=false; gui.DisplayOrder=10; Theme.applyScreenGui(gui); gui.Parent=player:WaitForChild("PlayerGui")
local function corner(x,r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or Theme.Radius.Medium); c.Parent=x end
local function button(parent,text,pos,size)
 return Theme.makeButton(parent,{Text=text,Font=Theme.Fonts.Bold,TextSize=Theme.Type.Button,TextColor3=Theme.Palette.Text,BackgroundColor3=Theme.Palette.Accent,HoverColor3=Theme.Palette.AccentHover,Position=pos,Size=size,Radius=Theme.Radius.Medium})
end
local function label(parent,text,pos,size,fontSize)
 return Theme.makeLabel(parent,{Text=text or "",TextColor3=Theme.Palette.Text,Font=Theme.Fonts.Regular,TextSize=fontSize or Theme.Type.Body,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,Position=pos,Size=size})
end

local open=button(gui,"Party [L]",UDim2.new(0,14,0,8),UDim2.fromOffset(108,34))
local panel=Theme.makePanel(gui,{Name="Panel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.88,.8),BackgroundColor3=Theme.Palette.Surface,Visible=false,Radius=Theme.Radius.Large}); local panelLimit=Instance.new("UISizeConstraint");panelLimit.MinSize=Vector2.new(320,300);panelLimit.MaxSize=Vector2.new(540,440);panelLimit.Parent=panel
local title=label(panel,"PARTY",UDim2.new(0,16,0,10),UDim2.new(1,-70,0,30),Theme.Type.Title); title.Font=Theme.Fonts.Black
local close=button(panel,"X",UDim2.new(1,-48,0,10),UDim2.fromOffset(34,30))
local status=label(panel,"Not in a party",UDim2.new(0,16,0,48),UDim2.new(1,-32,0,24),14)
local create=button(panel,"CREATE PARTY",UDim2.new(0,16,0,78),UDim2.fromOffset(140,34))
local leave=button(panel,"LEAVE PARTY",UDim2.new(0,166,0,78),UDim2.fromOffset(140,34))
local rosterTitle=label(panel,"Party members",UDim2.new(0,16,0,124),UDim2.fromOffset(210,22),15); rosterTitle.Font=Theme.Fonts.Bold
local roster=Instance.new("ScrollingFrame"); roster.Position=UDim2.new(0,16,0,150); roster.Size=UDim2.new(.48,-20,1,-168); roster.BackgroundColor3=Theme.Palette.SurfaceRaised; roster.BorderSizePixel=0; roster.AutomaticCanvasSize=Enum.AutomaticSize.Y; roster.CanvasSize=UDim2.new(); roster.ScrollBarThickness=4; roster.Parent=panel; corner(roster,8)
local rl=Instance.new("UIListLayout"); rl.Padding=UDim.new(0,5); rl.Parent=roster
local playersTitle=label(panel,"Online players",UDim2.new(.52,4,0,124),UDim2.fromOffset(210,22),15); playersTitle.Font=Theme.Fonts.Bold
local online=Instance.new("ScrollingFrame"); online.Position=UDim2.new(.52,4,0,150); online.Size=UDim2.new(.48,-20,1,-168); online.BackgroundColor3=Theme.Palette.SurfaceRaised; online.BorderSizePixel=0; online.AutomaticCanvasSize=Enum.AutomaticSize.Y; online.CanvasSize=UDim2.new(); online.ScrollBarThickness=4; online.Parent=panel; corner(online,8)
local ol=Instance.new("UIListLayout"); ol.Padding=UDim.new(0,5); ol.Parent=online

local latest={Members={},LeaderUserId=0}
local function clear(container) for _,x in ipairs(container:GetChildren()) do if not x:IsA("UIListLayout") then x:Destroy() end end end
local function redraw()
 clear(roster); clear(online)
 local inParty=latest.PartyId~=nil
 create.Visible=not inParty; leave.Visible=inParty
 status.Text=inParty and ("Party "..#latest.Members.."/"..tostring(latest.MaxSize or 4)) or "Not in a party"
 for _,m in ipairs(latest.Members or {}) do
  local row=Instance.new("Frame"); row.Size=UDim2.new(1,-6,0,48); row.BackgroundColor3=Theme.Palette.SurfaceHover; row.BorderSizePixel=0; row.Parent=roster; corner(row,Theme.Radius.Small)
  label(row,(m.Leader and "★ " or "")..m.DisplayName,UDim2.new(0,8,0,4),UDim2.new(1,-80,1,-8),13)
  if latest.LeaderUserId==player.UserId and m.UserId~=player.UserId then
   local k=button(row,"KICK",UDim2.new(1,-66,0,8),UDim2.fromOffset(58,30)); k.Activated:Connect(function() actionRemote:FireServer("Kick",m.UserId) end)
  end
 end
 local memberSet={} for _,m in ipairs(latest.Members or {}) do memberSet[m.UserId]=true end
 for _,p in ipairs(Players:GetPlayers()) do
  if p~=player and not memberSet[p.UserId] then
   local row=Instance.new("Frame"); row.Size=UDim2.new(1,-6,0,48); row.BackgroundColor3=Theme.Palette.SurfaceHover; row.BorderSizePixel=0; row.Parent=online; corner(row,Theme.Radius.Small)
   label(row,p.DisplayName,UDim2.new(0,8,0,4),UDim2.new(1,-84,1,-8),13)
   if inParty and latest.LeaderUserId==player.UserId and #(latest.Members or {})<(latest.MaxSize or 4) then
    local inv=button(row,"INVITE",UDim2.new(1,-74,0,8),UDim2.fromOffset(66,30)); inv.Activated:Connect(function() actionRemote:FireServer("Invite",p.UserId) end)
   end
  end
 end
end

dataRemote.OnClientEvent:Connect(function(p) if type(p)=="table" then latest=p; redraw() end end)
create.Activated:Connect(function() actionRemote:FireServer("Create") end)
leave.Activated:Connect(function() actionRemote:FireServer("Leave") end)

inviteRemote.OnClientEvent:Connect(function(p)
 if type(p)~="table" then return end
 if p.System then
  status.Text=p.Message or "Party updated."; return
 end
 local pop=Theme.makePanel(gui,{Name="PartyInvite",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.22),Size=UDim2.new(.72,0,0,110),BackgroundColor3=Theme.Palette.SurfaceRaised,Radius=Theme.Radius.Large});local popLimit=Instance.new("UISizeConstraint");popLimit.MinSize=Vector2.new(280,110);popLimit.MaxSize=Vector2.new(360,110);popLimit.Parent=pop
 label(pop,(p.FromName or "Player").." invited you to a party.",UDim2.new(0,12,0,10),UDim2.new(1,-24,0,42),15)
 local yes=button(pop,"ACCEPT",UDim2.new(0,12,1,-46),UDim2.fromOffset(140,34))
 local no=button(pop,"DECLINE",UDim2.new(1,-152,1,-46),UDim2.fromOffset(140,34))
 yes.Activated:Connect(function() actionRemote:FireServer("Accept",p.FromUserId); pop:Destroy() end)
 no.Activated:Connect(function() actionRemote:FireServer("Decline",p.FromUserId); pop:Destroy() end)
 task.delay(p.Expires or 30,function() if pop.Parent then pop:Destroy() end end)
end)

local function setOpen(v) if v then actionRemote:FireServer("Refresh");redraw();Theme.tweenOpen(panel) else Theme.tweenClose(panel) end end
open.Activated:Connect(function() setOpen(not panel.Visible) end); close.Activated:Connect(function() setOpen(false) end)
UIS.InputBegan:Connect(function(i,p) if not p and not UIS:GetFocusedTextBox() and i.KeyCode==Enum.KeyCode.L then setOpen(not panel.Visible) end end)
Players.PlayerAdded:Connect(redraw); Players.PlayerRemoving:Connect(redraw)
actionRemote:FireServer("Refresh")
print("[Ascension] Party UI ready")
