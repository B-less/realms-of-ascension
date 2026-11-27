local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Theme=require(RS:WaitForChild("UITheme"))
local player=Players.LocalPlayer
local R=RS:WaitForChild("Remotes")
local dataRemote=R:WaitForChild("TradeData")
local actionRemote=R:WaitForChild("TradeAction")
local inviteRemote=R:WaitForChild("TradeInvite")
local gui=Instance.new("ScreenGui");gui.Name="TradeUI";gui.ResetOnSpawn=false;gui.DisplayOrder=13;Theme.applyScreenGui(gui);gui.Parent=player:WaitForChild("PlayerGui")
local function corner(x,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or Theme.Radius.Medium);c.Parent=x end
local function label(p,t,pos,size,fs)return Theme.makeLabel(p,{Text=t or "",TextColor3=Theme.Palette.Text,Font=Theme.Fonts.Regular,TextSize=fs or Theme.Type.Body,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,Position=pos,Size=size}) end
local function button(p,t,pos,size)return Theme.makeButton(p,{Text=t,Font=Theme.Fonts.Bold,TextSize=Theme.Type.Caption,TextColor3=Theme.Palette.Text,BackgroundColor3=Theme.Palette.Accent,HoverColor3=Theme.Palette.AccentHover,Position=pos,Size=size,Radius=Theme.Radius.Medium}) end
local open=button(gui,"Trade [T]",UDim2.new(0,246,0,8),UDim2.fromOffset(108,34))
local panel=Theme.makePanel(gui,{Name="Panel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.92,.84),BackgroundColor3=Theme.Palette.Surface,Visible=false,Radius=Theme.Radius.Large});local panelLimit=Instance.new("UISizeConstraint");panelLimit.MinSize=Vector2.new(340,330);panelLimit.MaxSize=Vector2.new(660,500);panelLimit.Parent=panel
local title=label(panel,"SECURE TRADE",UDim2.new(0,16,0,10),UDim2.new(1,-70,0,30),Theme.Type.Title);title.Font=Theme.Fonts.Black
local close=button(panel,"X",UDim2.new(1,-48,0,10),UDim2.fromOffset(34,30))
local status=label(panel,"Choose a nearby player.",UDim2.new(0,16,0,48),UDim2.new(1,-32,0,30),14)
local idle=Instance.new("ScrollingFrame");idle.Position=UDim2.new(0,16,0,84);idle.Size=UDim2.new(1,-32,1,-102);idle.BackgroundColor3=Theme.Palette.SurfaceRaised;idle.BorderSizePixel=0;idle.AutomaticCanvasSize=Enum.AutomaticSize.Y;idle.CanvasSize=UDim2.new();idle.ScrollBarThickness=4;idle.Parent=panel;corner(idle,8);local il=Instance.new("UIListLayout");il.Padding=UDim.new(0,5);il.Parent=idle
local active=Instance.new("Frame");active.Position=UDim2.new(0,16,0,84);active.Size=UDim2.new(1,-32,1,-102);active.BackgroundTransparency=1;active.Visible=false;active.Parent=panel
local offerText=label(active,"",UDim2.new(0,0,0,0),UDim2.new(.5,-8,0,120),13)
local theirText=label(active,"",UDim2.new(.5,8,0,0),UDim2.new(.5,-8,0,120),13)
local gold=Instance.new("TextBox");gold.PlaceholderText="Gold";gold.Text="0";gold.Font=Theme.Fonts.Regular;gold.TextSize=Theme.Type.Body;gold.TextColor3=Theme.Palette.Text;gold.BackgroundColor3=Theme.Palette.SurfaceRaised;gold.BorderSizePixel=0;gold.Position=UDim2.new(0,0,0,128);gold.Size=UDim2.fromOffset(120,34);gold.Parent=active;corner(gold,7)
local pot=Instance.new("TextBox");pot.PlaceholderText="Potions";pot.Text="0";pot.Font=Theme.Fonts.Regular;pot.TextSize=Theme.Type.Body;pot.TextColor3=Theme.Palette.Text;pot.BackgroundColor3=Theme.Palette.SurfaceRaised;pot.BorderSizePixel=0;pot.Position=UDim2.new(0,128,0,128);pot.Size=UDim2.fromOffset(120,34);pot.Parent=active;corner(pot,7)
local apply=button(active,"APPLY AMOUNTS",UDim2.new(0,256,0,128),UDim2.fromOffset(130,34))
local items=Instance.new("ScrollingFrame");items.Position=UDim2.new(0,0,0,174);items.Size=UDim2.new(1,0,1,-226);items.BackgroundColor3=Theme.Palette.SurfaceRaised;items.BorderSizePixel=0;items.AutomaticCanvasSize=Enum.AutomaticSize.Y;items.CanvasSize=UDim2.new();items.ScrollBarThickness=4;items.Parent=active;corner(items,8);local li=Instance.new("UIListLayout");li.Padding=UDim.new(0,4);li.Parent=items
local lock=button(active,"LOCK OFFER",UDim2.new(0,0,1,-44),UDim2.fromOffset(150,38))
local confirm=button(active,"CONFIRM",UDim2.new(.5,-75,1,-44),UDim2.fromOffset(150,38))
local cancel=button(active,"CANCEL",UDim2.new(1,-150,1,-44),UDim2.fromOffset(150,38))
local latest={Active=false}
local function setSummary(o,prefix)
 local xs={prefix,("Gold: %d  Potions: %d"):format(o.Gold or 0,o.Potion or 0)}
 for _,pair in ipairs({{"Weapons","Weapons"},{"Gear","Gear"},{"Pets","Pets"},{"Mounts","Mounts"}})do local a={}for id in pairs(o[pair[1]] or {})do table.insert(a,id)end;table.sort(a);if #a>0 then table.insert(xs,pair[2]..": "..table.concat(a,", "))end end
 return table.concat(xs,"\n")
end
local function clear(x)for _,c in ipairs(x:GetChildren())do if not c:IsA("UIListLayout")then c:Destroy()end end end
local function redraw()
 idle.Visible=not latest.Active;active.Visible=latest.Active
 if not latest.Active then
  status.Text=latest.Message or "Choose a nearby player."
  clear(idle)
  for _,p in ipairs(Players:GetPlayers())do if p~=player then local row=Instance.new("Frame");row.Size=UDim2.new(1,-6,0,48);row.BackgroundColor3=Theme.Palette.SurfaceHover;row.BorderSizePixel=0;row.Parent=idle;corner(row,Theme.Radius.Small);label(row,p.DisplayName,UDim2.new(0,8,0,4),UDim2.new(1,-110,1,-8),14);local b=button(row,"TRADE",UDim2.new(1,-96,0,8),UDim2.fromOffset(88,30));b.Activated:Connect(function()actionRemote:FireServer("Invite",p.UserId)end)end end
  return
 end
 status.Text="Trading with "..(latest.Partner and latest.Partner.DisplayName or "?").." — both players must lock, then confirm."
 offerText.Text=setSummary(latest.YourOffer or {},"YOUR OFFER")
 theirText.Text=setSummary(latest.TheirOffer or {},"THEIR OFFER")
 lock.Text=latest.YourLocked and "UNLOCK" or "LOCK OFFER"
 confirm.Text=latest.YourConfirmed and "CONFIRMED" or "CONFIRM"
 confirm.BackgroundColor3=(latest.YourLocked and latest.TheirLocked) and Theme.Palette.Positive or Theme.Palette.SurfaceHover
 clear(items)
 local inv=latest.Inventory or {}
 for _,entry in ipairs({{"Weapon","Weapons"},{"Gear","Gear"},{"Pet","Pets"},{"Mount","Mounts"}})do for _,id in ipairs(inv[entry[2]] or {})do
  local row=Instance.new("Frame");row.Size=UDim2.new(1,-6,0,42);row.BackgroundColor3=Theme.Palette.SurfaceHover;row.BorderSizePixel=0;row.Parent=items;corner(row,Theme.Radius.Small)
  label(row,entry[1]..": "..id,UDim2.new(0,8,0,4),UDim2.new(1,-110,1,-8),12)
  local selected=(latest.YourOffer and latest.YourOffer[entry[2]] and latest.YourOffer[entry[2]][id])==true
  local b=button(row,selected and "REMOVE" or "ADD",UDim2.new(1,-96,0,7),UDim2.fromOffset(88,28));b.Activated:Connect(function()actionRemote:FireServer("Toggle",entry[1],id)end)
 end end
end
dataRemote.OnClientEvent:Connect(function(p)if type(p)=="table"then latest=p;redraw()end end)
apply.Activated:Connect(function()actionRemote:FireServer("SetGold",tonumber(gold.Text)or 0);actionRemote:FireServer("SetPotion",tonumber(pot.Text)or 0)end)
lock.Activated:Connect(function()actionRemote:FireServer("Lock")end);confirm.Activated:Connect(function()actionRemote:FireServer("Confirm")end);cancel.Activated:Connect(function()actionRemote:FireServer("Cancel")end)
inviteRemote.OnClientEvent:Connect(function(p)if type(p)~="table"then return end;local pop=Theme.makePanel(gui,{Name="TradeInvite",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.22),Size=UDim2.new(.74,0,0,110),BackgroundColor3=Theme.Palette.SurfaceRaised,Radius=Theme.Radius.Large});local popLimit=Instance.new("UISizeConstraint");popLimit.MinSize=Vector2.new(290,110);popLimit.MaxSize=Vector2.new(370,110);popLimit.Parent=pop;label(pop,(p.FromName or "Player").." wants to trade.",UDim2.new(0,12,0,10),UDim2.new(1,-24,0,40),14);local y=button(pop,"ACCEPT",UDim2.new(0,12,1,-44),UDim2.fromOffset(145,32));local n=button(pop,"DECLINE",UDim2.new(1,-157,1,-44),UDim2.fromOffset(145,32));y.Activated:Connect(function()actionRemote:FireServer("Accept",p.FromUserId);pop:Destroy()end);n.Activated:Connect(function()actionRemote:FireServer("Decline",p.FromUserId);pop:Destroy()end);task.delay(p.Expires or 30,function()if pop.Parent then pop:Destroy()end end)end)
local function setOpen(v)if v then actionRemote:FireServer("Refresh");redraw();Theme.tweenOpen(panel) else Theme.tweenClose(panel) end end
open.Activated:Connect(function()setOpen(not panel.Visible)end);close.Activated:Connect(function()setOpen(false)end)
UIS.InputBegan:Connect(function(i,p)if not p and not UIS:GetFocusedTextBox()and i.KeyCode==Enum.KeyCode.T then setOpen(not panel.Visible)end end)
Players.PlayerAdded:Connect(redraw);Players.PlayerRemoving:Connect(redraw);actionRemote:FireServer("Refresh")
print("[Ascension] Trade UI ready")
