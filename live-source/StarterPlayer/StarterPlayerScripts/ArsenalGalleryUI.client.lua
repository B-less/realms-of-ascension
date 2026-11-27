-- REALMS OF ASCENSION ? ARSENAL GALLERY
-- Preview-only: never grants skins, items, stats or ownership.
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local Config=require(ReplicatedStorage:WaitForChild("GameConfig"))
local SwordBuilders=require(ReplicatedStorage:WaitForChild("SwordVisuals"))
local pg=player:WaitForChild("PlayerGui")
local existing=pg:FindFirstChild("ArsenalGalleryUI")
if existing then existing:Destroy()end
local gui=Instance.new("ScreenGui")
gui.Name="ArsenalGalleryUI"
gui.ResetOnSpawn=false
gui.IgnoreGuiInset=false
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.DisplayOrder=142
gui.Parent=pg
local function round(x,r)local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 9);c.Parent=x end
local function text(parent,t,size,bold)
 local x=Instance.new("TextLabel");x.BackgroundTransparency=1;x.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham
 x.Text=t or "";x.TextColor3=Color3.fromRGB(239,244,255);x.TextSize=size or 14;x.TextWrapped=true;x.TextXAlignment=Enum.TextXAlignment.Left
 x.Parent=parent;return x
end
local function button(parent,t,size)
 local b=Instance.new("TextButton");b.BackgroundColor3=Color3.fromRGB(35,51,77);b.TextColor3=Color3.fromRGB(234,243,255)
 b.Font=Enum.Font.GothamBold;b.TextSize=size or 13;b.Text=t;b.AutoButtonColor=true;b.Parent=parent;round(b,7);return b
end
local launch=button(gui,"SWORD ARSENAL",12)
launch.Name="OpenArsenal";launch.AnchorPoint=Vector2.new(0,1)
launch.Position=UDim2.new(0,14,1,-132);launch.Size=UDim2.fromOffset(138,37)
launch.BackgroundColor3=Color3.fromRGB(45,63,97)
local overlay=Instance.new("Frame");overlay.Name="ArsenalOverlay";overlay.Size=UDim2.fromScale(1,1)
overlay.BackgroundColor3=Color3.fromRGB(2,5,15);overlay.BackgroundTransparency=.18;overlay.Visible=false;overlay.Parent=gui
local panel=Instance.new("Frame");panel.Name="GalleryPanel";panel.AnchorPoint=Vector2.new(.5,.5)
panel.Position=UDim2.fromScale(.5,.5);panel.BackgroundColor3=Color3.fromRGB(15,23,39);panel.Parent=overlay;round(panel,13)
local heading=text(panel,"REALMS / SWORD ARSENAL",19,true);heading.Name="GalleryHeading"
heading.Position=UDim2.fromOffset(18,13);heading.Size=UDim2.new(1,-85,0,29)
local hint=text(panel,"3D sword previews | Cosmetic previews do not grant ownership",11,false)
hint.TextColor3=Color3.fromRGB(170,187,210);hint.Position=UDim2.fromOffset(18,44);hint.Size=UDim2.new(1,-34,0,20)
local close=button(panel,"X",17);close.Name="CloseArsenal";close.AnchorPoint=Vector2.new(1,0)
close.Position=UDim2.new(1,-14,0,12);close.Size=UDim2.fromOffset(35,35)
local list=Instance.new("ScrollingFrame")
list.Name="SwordList";list.BackgroundColor3=Color3.fromRGB(19,31,51)
list.ScrollBarThickness=4;list.ScrollBarImageColor3=Color3.fromRGB(93,132,193)
list.AutomaticCanvasSize=Enum.AutomaticSize.Y;list.CanvasSize=UDim2.new();list.Parent=panel;round(list,9)
local swordLayout=Instance.new("UIListLayout");swordLayout.Padding=UDim.new(0,6);swordLayout.SortOrder=Enum.SortOrder.LayoutOrder;swordLayout.Parent=list
local pad=Instance.new("UIPadding");pad.PaddingLeft=UDim.new(0,6);pad.PaddingTop=UDim.new(0,6);pad.PaddingBottom=UDim.new(0,6);pad.PaddingRight=UDim.new(0,7);pad.Parent=list
local display=Instance.new("ViewportFrame");display.Name="SwordViewport";display.BackgroundColor3=Color3.fromRGB(18,27,46)
display.Ambient=Color3.fromRGB(195,205,239);display.LightColor=Color3.fromRGB(239,220,255)
display.LightDirection=Vector3.new(-1,-1,-1);display.Parent=panel;round(display,10)
local camera=Instance.new("Camera");camera.FieldOfView=43;camera.Parent=display;display.CurrentCamera=camera
local world=Instance.new("WorldModel");world.Parent=display
local stats=text(panel,"",13,false);stats.Name="SwordStats";stats.TextColor3=Color3.fromRGB(197,219,245)
local skinInfo=text(panel,"REFERENCE SKIN (PREVIEW ONLY)",12,true);skinInfo.TextColor3=Color3.fromRGB(125,191,249)
local skinScroll=Instance.new("ScrollingFrame");skinScroll.Name="SkinSelector"
skinScroll.BackgroundTransparency=1;skinScroll.CanvasSize=UDim2.new()
skinScroll.AutomaticCanvasSize=Enum.AutomaticSize.X;skinScroll.ScrollingDirection=Enum.ScrollingDirection.X
skinScroll.ScrollBarThickness=3;skinScroll.Parent=panel
local skinLayout=Instance.new("UIListLayout");skinLayout.FillDirection=Enum.FillDirection.Horizontal
skinLayout.SortOrder=Enum.SortOrder.LayoutOrder;skinLayout.Padding=UDim.new(0,6);skinLayout.Parent=skinScroll
local swordIds={}
for id,def in pairs(Config.Weapons)do if def.Type=="Melee" and SwordBuilders[id] then table.insert(swordIds,id)end end
table.sort(swordIds)
local skins={"Default","Azure","Crimson","Emerald","Void","Ash","Moss","Rust"}
local selectedSword=swordIds[1]
local selectedSkin="Default"
local previewModel
local modelStart
local modelPivot
local modelCenter
local totalParts=0
local swordButtons={}
local skinButtons={}
local function makePreview()
 for _,x in ipairs(world:GetChildren())do x:Destroy()end
 previewModel=nil;totalParts=0
 local def=selectedSword and Config.Weapons[selectedSword]
 local builder=selectedSword and SwordBuilders[selectedSword]
 if not def or not builder then stats.Text="No sword design available";return end
 local model=Instance.new("Model");model.Name="Preview_"..selectedSword.."_"..selectedSkin
 local p={main=Color3.fromRGB(170,190,225),trim=Color3.fromRGB(48,61,85),glow=Color3.fromRGB(148,170,245),mat=Enum.Material.Metal}
 local ok,handle=pcall(function()local h=builder(model,def,p,selectedSkin~="Default",selectedSkin);return h end)
 if not ok or typeof(handle)~="Instance" or not handle:IsA("BasePart")then
  model:Destroy();stats.Text="Unable to build preview: "..selectedSword;return
 end
 for _,v in ipairs(model:GetDescendants())do
  if v:IsA("BasePart")then
   v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false
   totalParts+=1
  elseif v:IsA("ParticleEmitter") or v:IsA("Trail")then v.Enabled=false end
 end
 model.PrimaryPart=handle;model.Parent=world
 local bound,size=model:GetBoundingBox()
 modelCenter=bound.Position
 modelPivot=model:GetPivot()
 modelStart=os.clock()
 previewModel=model
 local extent=math.max(size.X,size.Y,size.Z)
 -- Frame the long blade perpendicular to its length, with its tip above the guard.
 -- The original diagonal angle foreshortened the sword into a tiny speck.
 camera.FieldOfView=38
 local distance=extent/(2*math.tan(math.rad(camera.FieldOfView)*.5))*1.27
 local eye=bound.Position+Vector3.new(.20,1,.22).Unit*distance
 camera.CFrame=CFrame.lookAt(eye,bound.Position,Vector3.new(0,0,-1))
 stats.Text=selectedSword.."  |  "..tostring(def.Damage or "?").." base damage  |  "..selectedSkin.." finish\n"..totalParts.." preview parts | 3D inspection only"
 for id,b in pairs(swordButtons)do b.BackgroundColor3=id==selectedSword and Color3.fromRGB(48,90,136) or Color3.fromRGB(35,51,77)end
 for id,b in pairs(skinButtons)do b.BackgroundColor3=id==selectedSkin and Color3.fromRGB(75,58,137) or Color3.fromRGB(35,51,77)end
 player:SetAttribute("SwordGalleryParts",totalParts)
 player:SetAttribute("SwordGallerySelection",selectedSword)
 player:SetAttribute("SwordGallerySkin",selectedSkin)
end
for i,id in ipairs(swordIds)do
 local b=button(list,id,12);b.Name="SwordChoice"..i;b.LayoutOrder=i;b.Size=UDim2.new(1,-5,0,33)
 b.Activated:Connect(function()selectedSword=id;makePreview()end)
 swordButtons[id]=b
end
for i,skin in ipairs(skins)do
 local b=button(skinScroll,skin,11);b.Name="SkinChoice"..skin;b.LayoutOrder=i;b.Size=UDim2.fromOffset(skin=="Default" and 89 or 76,30)
 b.Activated:Connect(function()selectedSkin=skin;makePreview()end)
 skinButtons[skin]=b
end
local function resize()
 local v=overlay.AbsoluteSize
 if v.X<160 or v.Y<160 then
  local scene=workspace.CurrentCamera
  v=scene and scene.ViewportSize or Vector2.new(1280,720)
 end
 if v.X<160 or v.Y<160 then v=Vector2.new(1280,720)end
 local w=math.max(282,math.min(v.X-18,916))
 local h=math.max(310,math.min(v.Y-18,575))
 panel.Size=UDim2.fromOffset(w,h)
 local narrow=w<630
 heading.TextSize=narrow and 15 or 19
 if narrow then
  list.Position=UDim2.fromOffset(13,75)
  list.Size=UDim2.new(1,-26,0,42)
  list.ScrollingDirection=Enum.ScrollingDirection.X
  list.AutomaticCanvasSize=Enum.AutomaticSize.X
  swordLayout.FillDirection=Enum.FillDirection.Horizontal
  for _,b in pairs(swordButtons)do b.Size=UDim2.fromOffset(112,30) end
  display.Position=UDim2.fromOffset(13,125)
  display.Size=UDim2.new(1,-26,1,-269)
  stats.Position=UDim2.new(0,15,1,-135)
  stats.Size=UDim2.new(1,-30,0,44)
  skinInfo.Position=UDim2.new(0,15,1,-88)
  skinInfo.Size=UDim2.new(1,-30,0,18)
  skinScroll.Position=UDim2.new(0,15,1,-64)
  skinScroll.Size=UDim2.new(1,-30,0,47)
 else
  list.Position=UDim2.fromOffset(14,80)
  list.Size=UDim2.new(0,213,1,-99)
  list.ScrollingDirection=Enum.ScrollingDirection.Y
  list.AutomaticCanvasSize=Enum.AutomaticSize.Y
  swordLayout.FillDirection=Enum.FillDirection.Vertical
  for _,b in pairs(swordButtons)do b.Size=UDim2.new(1,-5,0,33) end
  display.Position=UDim2.fromOffset(239,80)
  display.Size=UDim2.new(1,-254,1,-214)
  stats.Position=UDim2.new(0,240,1,-129)
  stats.Size=UDim2.new(1,-255,0,44)
  skinInfo.Position=UDim2.new(0,240,1,-86)
  skinInfo.Size=UDim2.new(1,-255,0,20)
  skinScroll.Position=UDim2.new(0,240,1,-63)
  skinScroll.Size=UDim2.new(1,-255,0,46)
 end
end
local function show(v)
 overlay.Visible=v;launch.Visible=not v
 if v then
  resize()
  makePreview()
  GuiService.SelectedObject=close
 else
  GuiService.SelectedObject=nil
 end
 player:SetAttribute("SwordGalleryOpen",v)
end
launch.Activated:Connect(function()show(true)end)
close.Activated:Connect(function()show(false)end)
UIS.InputBegan:Connect(function(i,processed)
 if i.KeyCode==Enum.KeyCode.Escape and overlay.Visible then show(false)end
end)
overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
overlay:GetPropertyChangedSignal("Size"):Connect(resize)
local spin=0
RunService.Heartbeat:Connect(function(dt)
 if not overlay.Visible or not previewModel or not modelPivot or not modelCenter then return end
 spin+=dt
 if spin<.045 then return end
 spin=0
 if player:GetAttribute("PerformanceTier")=="Low"then return end
 if not previewModel.Parent then return end
 local t=(os.clock()-modelStart)*.60
 -- A gentle sway preserves the blade silhouette instead of spinning it edge-on.
 previewModel:PivotTo(CFrame.new(modelCenter)*CFrame.Angles(0,math.sin(t)*.18,math.sin(t*.5)*.07)*CFrame.new(-modelCenter)*modelPivot)
end)
resize()
player:SetAttribute("SwordGalleryReady",true)
player:SetAttribute("SwordGalleryDesignCount",#swordIds)
print("[Ascension] Sword gallery ready: "..#swordIds.." melee designs, "..#skins.." cosmetic views")