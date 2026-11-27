
local Players=game:GetService("Players")
local R=game:GetService("ReplicatedStorage")
local CAS=game:GetService("ContextActionService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local remotes=R:WaitForChild("Remotes")
local action=remotes:WaitForChild("AdminAction")
local data=remotes:WaitForChild("AdminData")
local fx=remotes:WaitForChild("AdminPowerFX")
local powers={{"blackhole","Black Hole",25},{"timestop","Time Stop",45},{"dragonwrath","Dragon Wrath",20},{"worldbreaker","Worldbreaker",30},{"shadowemperor","Shadow Emperor",10},{"divine","Divine",10},{"phantomrush","Phantom Rush",15},{"demonlord","Demon Lord",10},{"realitybreak","Reality Break",35},{"thundergod","Thunder God",25},{"apocalypse","Apocalypse",60},{"rift","Dimension Rift",20}}
local authorized=false
local gui=Instance.new("ScreenGui");gui.Name="GodPowersPanel";gui.ResetOnSpawn=false;gui.Enabled=false;gui.Parent=player:WaitForChild("PlayerGui")
local frame=Instance.new("Frame");frame.Size=UDim2.fromScale(.72,.74);frame.Position=UDim2.fromScale(.14,.13);frame.BackgroundColor3=Color3.fromRGB(15,18,30);frame.Parent=gui
local size=Instance.new("UISizeConstraint");size.MaxSize=Vector2.new(720,640);size.Parent=frame
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,16);corner.Parent=frame
local function label(parent,txt,pos,sz)
 local l=Instance.new("TextLabel");l.BackgroundTransparency=1;l.Text=txt;l.Position=pos;l.Size=sz;l.TextColor3=Color3.fromRGB(244,218,143);l.Font=Enum.Font.GothamBold;l.TextSize=18;l.Parent=parent;return l
end
label(frame,"GOD POWERS  /  ADMIN",UDim2.fromOffset(12,4),UDim2.new(1,-64,0,42))
local close=Instance.new("TextButton");close.Text="X";close.Size=UDim2.fromOffset(40,36);close.Position=UDim2.new(1,-48,0,8);close.BackgroundColor3=Color3.fromRGB(52,40,55);close.TextColor3=Color3.new(1,1,1);close.Parent=frame;close.Activated:Connect(function()gui.Enabled=false end)
local target=Instance.new("TextBox");target.PlaceholderText="Exact username for Dimension Rift";target.Text="";target.ClearTextOnFocus=false;target.Size=UDim2.new(1,-24,0,36);target.Position=UDim2.fromOffset(12,50);target.BackgroundColor3=Color3.fromRGB(32,36,52);target.TextColor3=Color3.new(1,1,1);target.PlaceholderColor3=Color3.fromRGB(160,165,180);target.Font=Enum.Font.Gotham;target.TextSize=15;target.Parent=frame
local list=Instance.new("ScrollingFrame");list.Position=UDim2.fromOffset(12,96);list.Size=UDim2.new(1,-24,1,-108);list.BackgroundTransparency=1;list.ScrollBarThickness=5;list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.CanvasSize=UDim2.new();list.Parent=frame
local grid=Instance.new("UIGridLayout");grid.CellSize=UDim2.new(.5,-7,0,62);grid.CellPadding=UDim2.fromOffset(8,8);grid.Parent=list
local buttons,ends={},{}
for i,p in ipairs(powers)do
 local b=Instance.new("TextButton");b.Name=p[1];b.LayoutOrder=i;b.Text=p[2].."  /  "..p[3].."s";b.TextWrapped=true;b.Font=Enum.Font.GothamBold;b.TextSize=15;b.TextColor3=Color3.fromRGB(245,220,160);b.BackgroundColor3=Color3.fromRGB(35,40,58);b.Parent=list
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,9);c.Parent=b;buttons[p[1]]=b
 b.Activated:Connect(function()if authorized and (ends[p[1]] or 0)<=os.clock() then action:FireServer("GodPower",p[1],target.Text) end end)
end
local function toggle(_,state)if state==Enum.UserInputState.Begin and authorized then gui.Enabled=not gui.Enabled end;return Enum.ContextActionResult.Sink end
data.OnClientEvent:Connect(function(kind,payload)
 if kind=="Role" and payload==true and not authorized then authorized=true;gui:SetAttribute("AdminAuthorized",true);CAS:BindAction("GodPowersMenu",toggle,true,Enum.KeyCode.F8);CAS:SetTitle("GodPowersMenu","God");CAS:SetPosition("GodPowersMenu",UDim2.new(1,-100,0,100))
 elseif kind=="PowerCooldown" and type(payload)=="table" and buttons[payload.Name] then ends[payload.Name]=os.clock()+math.clamp(tonumber(payload.Seconds) or 0,0,120) end
end)
action:FireServer("Hello")
task.spawn(function()while gui.Parent do
 for _,p in ipairs(powers)do local left=math.max(0,math.ceil((ends[p[1]] or 0)-os.clock()));local b=buttons[p[1]];b.Text=p[2].."  /  "..(left>0 and left.."s" or "READY");b.BackgroundColor3=left>0 and Color3.fromRGB(25,28,39) or Color3.fromRGB(35,40,58) end
 task.wait(.25)
end end)
local function part(pos,color,shape,sz)
 local p=Instance.new("Part");p.Name="AdminPowerVisual";p.Shape=shape;p.Size=sz;p.CFrame=CFrame.new(pos);p.Color=color;p.Material=Enum.Material.Neon;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=workspace;return p
end
local function fade(p,sz,duration,cf)
 Tween:Create(p,TweenInfo.new(duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=sz,Transparency=1,CFrame=cf or p.CFrame}):Play();Debris:AddItem(p,duration+.1)
end
local lastFX=0;local tokens=30
fx.OnClientEvent:Connect(function(name,pos,radius,color)
 if typeof(pos)~="Vector3" or typeof(color)~="Color3" or type(name)~="string" then return end
 local cam=workspace.CurrentCamera;if not cam or (cam.CFrame.Position-pos).Magnitude>160 then return end
 local now=os.clock();tokens=math.min(30,tokens+(now-lastFX)*20);lastFX=now;if tokens<1 then return end;tokens-=1
 radius=math.clamp(tonumber(radius) or 8,1,50)
 local low=player:GetAttribute("PerformanceTier")=="Low"
 local orb=part(pos,color,Enum.PartType.Ball,Vector3.one*2);orb.Transparency=.45;fade(orb,Vector3.one*radius*1.4,.55)
 local ring=part(pos,color,Enum.PartType.Cylinder,Vector3.new(.1,1,1));ring.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2);ring.Transparency=.35;fade(ring,Vector3.new(.1,radius*2,radius*2),.7)
 if name=="thundergod" then
  local prev=pos
  for i=1,(low and 3 or 7)do local nextPos=pos+Vector3.new(math.sin(i*7)*2,i*4,math.cos(i*5)*2);local d=(nextPos-prev).Magnitude;local b=part((prev+nextPos)/2,color,Enum.PartType.Block,Vector3.new(.25,.25,d));b.CFrame=CFrame.lookAt((prev+nextPos)/2,nextPos);fade(b,b.Size,.25);prev=nextPos end
 elseif name=="apocalypse" then
  local meteor=part(pos+Vector3.new(0,35,0),color,Enum.PartType.Ball,Vector3.one*5);fade(meteor,Vector3.one*2,.32,CFrame.new(pos))
 else
  for i=1,(low and 3 or 8)do local a=i*math.pi/4;local dir=Vector3.new(math.cos(a),.3,math.sin(a));local b=part(pos+dir,color,Enum.PartType.Block,Vector3.new(.2,1.8,.2));b.CFrame=CFrame.lookAt(pos+dir,pos+dir*2);fade(b,b.Size*1.5,.5,b.CFrame+dir*radius*.7)end
 end
end)
player:SetAttribute("AdminPowerFXReady",true)
print("[Ascension] Admin God Powers interface and effects ready")
