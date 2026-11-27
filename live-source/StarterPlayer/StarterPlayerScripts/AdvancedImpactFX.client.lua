local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Lighting=game:GetService("Lighting")
local player=Players.LocalPlayer
local feedback=RS:WaitForChild("Remotes"):WaitForChild("CombatFeedback")

local function impact(pos,finisher)
 if typeof(pos)~="Vector3" then return end
 local p=Instance.new("Part");p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Shape=Enum.PartType.Ball;p.Material=Enum.Material.Neon;p.Color=finisher and Color3.fromRGB(255,155,55) or Color3.fromRGB(245,245,255);p.Transparency=.2;p.Size=Vector3.new(.8,.8,.8);p.Position=pos;p.Parent=workspace
 TweenService:Create(p,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(finisher and 7 or 4,finisher and 7 or 4,finisher and 7 or 4),Transparency=1}):Play();Debris:AddItem(p,.22)
 local ring=Instance.new("Part");ring.Anchored=true;ring.CanCollide=false;ring.CanQuery=false;ring.CanTouch=false;ring.Shape=Enum.PartType.Cylinder;ring.Material=Enum.Material.Neon;ring.Color=p.Color;ring.Transparency=.18;ring.Size=Vector3.new(.15,1,1);ring.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2);ring.Parent=workspace
 TweenService:Create(ring,TweenInfo.new(.22),{Size=Vector3.new(.15,finisher and 10 or 6,finisher and 10 or 6),Transparency=1}):Play();Debris:AddItem(ring,.25)
 if finisher then
  local cc=Instance.new("ColorCorrectionEffect");cc.Name="ImpactFlash";cc.Brightness=.22;cc.Contrast=.15;cc.Saturation=-.15;cc.Parent=Lighting
  TweenService:Create(cc,TweenInfo.new(.14),{Brightness=0,Contrast=0,Saturation=0}):Play();Debris:AddItem(cc,.18)
 end
end

feedback.OnClientEvent:Connect(function(kind,damage,combo,fx,pos)
 if kind=="Hit" then
  impact(pos,fx=="Finisher")
  player:SetAttribute("LastImpactFX",os.clock())
 end
end)
player:SetAttribute("AdvancedImpactFXReady",true)
print("[Ascension] Advanced combat impact FX ready")