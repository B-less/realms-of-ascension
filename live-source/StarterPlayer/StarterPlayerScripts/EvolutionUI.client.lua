local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Theme = require(RS:WaitForChild("UITheme"))

local player = Players.LocalPlayer
local R = RS:WaitForChild("Remotes")
local dataRemote = R:WaitForChild("EvolutionData")
local actionRemote = R:WaitForChild("EvolutionAction")

local gui = Instance.new("ScreenGui")
gui.Name = "EvolutionUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 11
Theme.applyScreenGui(gui)
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(x,r)
 local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or Theme.Radius.Medium); c.Parent=x
end
local function label(parent,text,size,pos,sz)
 return Theme.makeLabel(parent,{Text=text or "",TextColor3=Theme.Palette.Text,Font=Theme.Fonts.Regular,TextSize=size or Theme.Type.Body,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,Position=pos or UDim2.new(),Size=sz or UDim2.new(1,0,0,24)})
end
local function button(parent,text,pos,sz)
 return Theme.makeButton(parent,{Text=text,Font=Theme.Fonts.Bold,TextSize=Theme.Type.Button,TextColor3=Theme.Palette.Text,BackgroundColor3=Theme.Palette.Accent,HoverColor3=Theme.Palette.AccentHover,Position=pos,Size=sz,Radius=Theme.Radius.Medium})
end

local open=button(gui,"Evolution [J]",UDim2.new(1,-142,0,8),UDim2.fromOffset(130,34))
local panel=Instance.new("Frame")
panel.AnchorPoint=Vector2.new(.5,.5); panel.Position=UDim2.fromScale(.5,.5); panel.Size=UDim2.fromScale(.84,.72)
panel.BackgroundColor3=Theme.Palette.Surface; panel.BorderSizePixel=0; panel.Visible=false; panel.Parent=gui; corner(panel,Theme.Radius.Large)
local limit=Instance.new("UISizeConstraint"); limit.MinSize=Vector2.new(320,300); limit.MaxSize=Vector2.new(480,390); limit.Parent=panel

local title=label(panel,"ROLE EVOLUTION",Theme.Type.Title,UDim2.new(0,18,0,12),UDim2.new(1,-70,0,30)); title.Font=Theme.Fonts.Black
local close=button(panel,"X",UDim2.new(1,-48,0,12),UDim2.fromOffset(34,30))
local role=label(panel,"Role: -",18,UDim2.new(0,18,0,56),UDim2.new(1,-36,0,28)); role.Font=Theme.Fonts.Bold
local current=label(panel,"Current evolution: Base",15,UDim2.new(0,18,0,91),UDim2.new(1,-36,0,48))
local bonuses=label(panel,"",14,UDim2.new(0,18,0,139),UDim2.new(1,-36,0,48))
local nextLabel=label(panel,"",16,UDim2.new(0,18,0,198),UDim2.new(1,-36,0,68)); nextLabel.Font=Theme.Fonts.Bold
local req=label(panel,"",14,UDim2.new(0,18,0,266),UDim2.new(1,-36,0,32))
local advance=button(panel,"EVOLVE",UDim2.new(.5,-100,1,-64),UDim2.fromOffset(200,44))

local latest
local function refresh(p)
 latest=p
 role.Text="Role: "..tostring(p.Role or "None")
 local cur=p.Current
 current.Text=cur and ("Current evolution: "..cur.Name.."\n"..(cur.Description or "")) or "Current evolution: Base role"
 bonuses.Text=cur and ("Bonuses  •  Damage x%.2f   Health x%.2f   Speed x%.2f"):format(cur.Damage or 1,cur.Health or 1,cur.Speed or 1) or "Bonuses  •  Damage x1.00   Health x1.00   Speed x1.00"
 local n=p.Next
 if n then
  nextLabel.Text=("Next: %s\n%s"):format(n.Name,n.Description or "")
  req.Text=("Requires Level %d  •  %d Gold   |   You: Lv %d, %d Gold"):format(n.Level,n.Gold,p.Level or 0,p.Gold or 0)
  advance.Text="EVOLVE TO "..string.upper(n.Name)
  advance.BackgroundColor3=p.CanAdvance and Theme.Palette.Positive or Theme.Palette.SurfaceHover
  advance.AutoButtonColor=p.CanAdvance
 else
  nextLabel.Text=(p.Role=="None") and "Choose Warrior, Archer, or Mage at the Trainer first." or "MAX EVOLUTION REACHED"
  req.Text=""
  advance.Text="COMPLETE"
  advance.BackgroundColor3=Theme.Palette.SurfaceHover; advance.AutoButtonColor=false; advance.Active=false
 end
end

dataRemote.OnClientEvent:Connect(function(p) if type(p)=="table" then refresh(p) end end)
advance.Activated:Connect(function() if latest and latest.Next then actionRemote:FireServer("Advance") end end)
local function setOpen(v) if v then actionRemote:FireServer("Refresh");Theme.tweenOpen(panel) else Theme.tweenClose(panel) end end
open.Activated:Connect(function() setOpen(not panel.Visible) end)
close.Activated:Connect(function() setOpen(false) end)
UIS.InputBegan:Connect(function(input,processed)
 if not processed and not UIS:GetFocusedTextBox() and input.KeyCode==Enum.KeyCode.J then setOpen(not panel.Visible) end
end)
actionRemote:FireServer("Refresh")
print("[Ascension] Evolution UI ready")
