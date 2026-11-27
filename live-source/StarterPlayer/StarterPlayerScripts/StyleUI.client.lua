local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Theme=require(RS:WaitForChild("UITheme"))
local player=Players.LocalPlayer
local R=RS:WaitForChild("Remotes")
local dataRemote=R:WaitForChild("StyleData")
local actionRemote=R:WaitForChild("StyleAction")
local gui=Instance.new("ScreenGui");gui.Name="StyleUI";gui.ResetOnSpawn=false;gui.DisplayOrder=12;Theme.applyScreenGui(gui);gui.Parent=player:WaitForChild("PlayerGui")
local function corner(x,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or Theme.Radius.Medium);c.Parent=x end
local function button(p,t,pos,size)return Theme.makeButton(p,{Text=t,Font=Theme.Fonts.Bold,TextSize=Theme.Type.Caption,TextColor3=Theme.Palette.Text,BackgroundColor3=Theme.Palette.Accent,HoverColor3=Theme.Palette.AccentHover,Position=pos,Size=size,Radius=Theme.Radius.Medium}) end
local function label(p,t,pos,size,fs)return Theme.makeLabel(p,{Text=t or "",TextColor3=Theme.Palette.Text,Font=Theme.Fonts.Regular,TextSize=fs or Theme.Type.Body,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,Position=pos,Size=size}) end
local open=button(gui,"Style [Y]",UDim2.new(0,362,0,8),UDim2.fromOffset(108,34))
local panel=Theme.makePanel(gui,{Name="Panel",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.88,.82),BackgroundColor3=Theme.Palette.Surface,Visible=false,Radius=Theme.Radius.Large});local panelLimit=Instance.new("UISizeConstraint");panelLimit.MinSize=Vector2.new(340,340);panelLimit.MaxSize=Vector2.new(540,460);panelLimit.Parent=panel
local title=label(panel,"CHARACTER STYLE",UDim2.new(0,16,0,10),UDim2.new(1,-70,0,30),Theme.Type.Title);title.Font=Theme.Fonts.Black
local close=button(panel,"X",UDim2.new(1,-48,0,10),UDim2.fromOffset(34,30))
local summary=label(panel,"",UDim2.new(0,16,0,48),UDim2.new(1,-32,0,58),14)
local random=button(panel,"RANDOMIZE",UDim2.new(0,16,0,112),UDim2.fromOffset(140,34))
local roblox=button(panel,"ROBLOX OUTFIT",UDim2.new(0,164,0,112),UDim2.fromOffset(150,34))
local scaleMinus=button(panel,"SIZE -",UDim2.new(0,322,0,112),UDim2.fromOffset(76,34))
local scalePlus=button(panel,"SIZE +",UDim2.new(0,406,0,112),UDim2.fromOffset(76,34))
local controls={{"SKIN","CycleSkin"},{"SHIRT","CycleShirt"},{"PANTS","CyclePants"},{"HAT","CycleHat"},{"CAPE","CycleCape"},{"AURA","CycleAura"}}
for i,c in ipairs(controls) do
 local y=160+math.floor((i-1)/2)*44;local x=(i-1)%2==0 and 16 or 252
 label(panel,c[1],UDim2.new(0,x,0,y),UDim2.fromOffset(64,32),13)
 local prev=button(panel,"◀",UDim2.new(0,x+68,0,y),UDim2.fromOffset(54,32));local next=button(panel,"▶",UDim2.new(0,x+128,0,y),UDim2.fromOffset(54,32))
 prev.Activated:Connect(function()actionRemote:FireServer(c[2],-1)end);next.Activated:Connect(function()actionRemote:FireServer(c[2],1)end)
end
label(panel,"PRESETS",UDim2.new(0,16,0,302),UDim2.fromOffset(100,24),Theme.Type.Subtitle).Font=Theme.Fonts.Bold
local presetStatus={}
for slot=1,3 do
 local y=330+(slot-1)*30
 local l=label(panel,"Slot "..slot,UDim2.new(0,16,0,y),UDim2.fromOffset(80,26),12);presetStatus[slot]=l
 local save=button(panel,"SAVE",UDim2.new(0,100,0,y),UDim2.fromOffset(86,26));local load=button(panel,"LOAD",UDim2.new(0,194,0,y),UDim2.fromOffset(86,26));local del=button(panel,"DELETE",UDim2.new(0,288,0,y),UDim2.fromOffset(86,26))
 save.Activated:Connect(function()actionRemote:FireServer("SavePreset",slot)end);load.Activated:Connect(function()actionRemote:FireServer("LoadPreset",slot)end);del.Activated:Connect(function()actionRemote:FireServer("DeletePreset",slot)end)
end
local latest
local function redraw(p)
 latest=p;local a=p.Avatar or {}
 summary.Text=("Mode: %s  •  Skin %s  •  Shirt %s  •  Pants %s  •  Scale %.2f\nHat: %s   Cape: %s   Aura: %s"):format(a.Custom and "Custom" or "Roblox",tostring(a.SkinIdx or 1),tostring(a.ShirtIdx or 0),tostring(a.PantsIdx or 0),tonumber(a.Scale)or 1,a.Hat~="" and a.Hat or "None",a.Cape~="" and a.Cape or "None",a.Aura~="" and a.Aura or "None")
 for i=1,3 do presetStatus[i].Text="Slot "..i..(p.Presets and p.Presets[tostring(i)] and " ✓" or " —") end
end
dataRemote.OnClientEvent:Connect(function(p)if type(p)=="table"then redraw(p)end end)
random.Activated:Connect(function()actionRemote:FireServer("Randomize")end);roblox.Activated:Connect(function()actionRemote:FireServer("RobloxOutfit")end);scaleMinus.Activated:Connect(function()actionRemote:FireServer("Scale",-0.05)end);scalePlus.Activated:Connect(function()actionRemote:FireServer("Scale",0.05)end)
local function setOpen(v)if v then actionRemote:FireServer("Refresh");Theme.tweenOpen(panel) else Theme.tweenClose(panel) end end
open.Activated:Connect(function()setOpen(not panel.Visible)end);close.Activated:Connect(function()setOpen(false)end)
UIS.InputBegan:Connect(function(i,p)if not p and not UIS:GetFocusedTextBox()and i.KeyCode==Enum.KeyCode.Y then setOpen(not panel.Visible)end end)
actionRemote:FireServer("Refresh")
print("[Ascension] Style UI ready")
