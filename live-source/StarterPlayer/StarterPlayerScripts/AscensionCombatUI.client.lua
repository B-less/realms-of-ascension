local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")

local player=Players.LocalPlayer
local remotes=RS:WaitForChild("Remotes")
local feedback=remotes:WaitForChild("CombatFeedback")
local attackRemote=remotes:WaitForChild("Attack")
local dashRemote=remotes:WaitForChild("DashRequest")
local Config=require(RS:WaitForChild("GameConfig"))
local Theme=require(RS:WaitForChild("UITheme"))

local gui=Instance.new("ScreenGui")
gui.Name="AscensionCombatUI"
gui.ResetOnSpawn=false
gui.DisplayOrder=12
Theme.applyScreenGui(gui)
gui.Parent=player:WaitForChild("PlayerGui")

local combo=Theme.makeLabel(gui,{
 Name="Combo",
 AnchorPoint=Vector2.new(.5,.5),
 Position=UDim2.fromScale(.5,.63),
 Size=UDim2.new(.3,0,.08,0),
 Font=Theme.Fonts.Black,
 TextSize=Theme.Type.Display,
 TextColor3=Theme.Palette.Gold,
 TextXAlignment=Enum.TextXAlignment.Center,
 TextTransparency=1,
})
combo.TextStrokeTransparency=.5
local comboLimit=Instance.new("UISizeConstraint")
comboLimit.MinSize=Vector2.new(180,44)
comboLimit.MaxSize=Vector2.new(280,64)
comboLimit.Parent=combo

local hit=Theme.makeLabel(gui,{
 Name="HitMarker",
 Text="✦",
 AnchorPoint=Vector2.new(.5,.5),
 Position=UDim2.fromScale(.5,.5),
 Size=UDim2.fromScale(.08,.08),
 Font=Theme.Fonts.Black,
 TextSize=38,
 TextColor3=Theme.Palette.Text,
 TextXAlignment=Enum.TextXAlignment.Center,
 TextTransparency=1,
})
hit.TextStrokeTransparency=.5
local hitLimit=Instance.new("UISizeConstraint")
hitLimit.MinSize=Vector2.new(48,48)
hitLimit.MaxSize=Vector2.new(72,72)
hitLimit.Parent=hit

local feedbackToken=0
local function worldDamage(pos,damage,finisher)
 local anchor=Instance.new("Part")
 anchor.Name="LocalDamagePopup"
 anchor.Anchored=true
 anchor.CanCollide=false
 anchor.CanQuery=false
 anchor.CanTouch=false
 anchor.Transparency=1
 anchor.Size=Vector3.one
 anchor.Position=pos+Vector3.new(0,2.5,0)
 anchor.Parent=workspace
 local bill=Instance.new("BillboardGui")
 bill.AlwaysOnTop=true
 bill.Size=UDim2.fromOffset(120,50)
 bill.StudsOffset=Vector3.zero
 bill.Parent=anchor
 local text=Instance.new("TextLabel")
 text.Size=UDim2.fromScale(1,1)
 text.BackgroundTransparency=1
 text.Font=Theme.Fonts.Black
 text.Text=tostring(damage)
 text.TextColor3=finisher and Theme.Palette.Warning or Theme.Palette.Text
 text.TextStrokeTransparency=.42
 text.TextSize=finisher and 30 or 24
 text.Parent=bill
 TweenService:Create(anchor,TweenInfo.new(.65,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=anchor.Position+Vector3.new(0,2,0)}):Play()
 TweenService:Create(text,TweenInfo.new(.65),{TextTransparency=1,TextStrokeTransparency=1}):Play()
 Debris:AddItem(anchor,.75)
end

feedback.OnClientEvent:Connect(function(kind,damage,comboStep,fxType,pos)
 if kind~="Hit" then return end
 feedbackToken+=1
 local token=feedbackToken
 player:SetAttribute("LastCombatFeedback",os.clock())
 hit.TextTransparency=0
 hit.TextSize=44
 TweenService:Create(hit,TweenInfo.new(.16),{TextTransparency=1,TextSize=30}):Play()
 if typeof(pos)=="Vector3" then worldDamage(pos,damage,fxType=="Finisher") end
 if comboStep and comboStep>1 then
  combo.Text=(fxType=="Finisher") and "FINISHER!" or ("COMBO x"..comboStep)
  combo.TextColor3=(fxType=="Finisher") and Theme.Palette.Warning or Theme.Palette.Gold
  combo.TextTransparency=0
  combo.TextSize=32
  task.delay(.8,function()
   if feedbackToken==token then TweenService:Create(combo,TweenInfo.new(.25),{TextTransparency=1,TextSize=24}):Play() end
  end)
 end
end)

if UIS.TouchEnabled then
 local function makeButton(text,pos)
  local b=Theme.makeButton(gui,{
   Text=text,
   AnchorPoint=Vector2.new(.5,.5),
   Position=pos,
   Size=UDim2.fromScale(.16,.12),
   BackgroundColor3=Theme.Palette.SurfaceRaised,
   HoverColor3=Theme.Palette.SurfaceHover,
   TextColor3=Theme.Palette.Text,
   Font=Theme.Fonts.Black,
   TextSize=Theme.Type.Subtitle,
   Radius=Theme.Radius.Pill,
   StrokeTransparency=.58,
  })
  local limit=Instance.new("UISizeConstraint")
  limit.MinSize=Vector2.new(68,68)
  limit.MaxSize=Vector2.new(88,88)
  limit.Parent=b
  return b
 end
 local attack=makeButton("ATTACK",UDim2.new(1,-82,1,-120))
 local dash=makeButton("DASH",UDim2.new(1,-172,1,-76))
 local lastAttack,lastDash=0,0
 attack.Activated:Connect(function()
  local now=os.clock()
  if now-lastAttack<.18 then return end
  lastAttack=now
  local char=player.Character
  local hrp=char and char:FindFirstChild("HumanoidRootPart")
  if not hrp then return end
  local aim=hrp.Position+workspace.CurrentCamera.CFrame.LookVector*25
  attackRemote:FireServer(nil,aim)
 end)
 dash.Activated:Connect(function()
  local now=os.clock()
  if now-lastDash<Config.DashCooldown*.8 then return end
  local char=player.Character
  local hrp=char and char:FindFirstChild("HumanoidRootPart")
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  if not hrp or not hum or hum.Health<=0 then return end
  lastDash=now
  local dir=hum.MoveDirection
  if dir.Magnitude<.1 then dir=hrp.CFrame.LookVector end
  dashRemote:FireServer(Vector3.new(dir.X,0,dir.Z))
 end)
end

print("[Ascension] Combat feedback UI ready")
