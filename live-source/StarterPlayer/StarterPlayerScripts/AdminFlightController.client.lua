local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local Run=game:GetService("RunService")
local p=Players.LocalPlayer
local remote=RS:WaitForChild("Remotes"):WaitForChild("AdminFlightInput")
local up,down=false,false
local controls
task.spawn(function()
 local ok,mod=pcall(function()return require(p:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()end)
 if ok then controls=mod end
end)
local function vertical(action,state)
 if action=="AdminFlightUp" then up=state==Enum.UserInputState.Begin or state==Enum.UserInputState.Change else down=state==Enum.UserInputState.Begin or state==Enum.UserInputState.Change end
 return Enum.ContextActionResult.Sink
end
local function sync()
 up=false;down=false
 CAS:UnbindAction("AdminFlightUp");CAS:UnbindAction("AdminFlightDown")
 if p:GetAttribute("AdminFlying")~=true then return end
 CAS:BindActionAtPriority("AdminFlightUp",vertical,true,3000,Enum.KeyCode.Space,Enum.KeyCode.E,Enum.KeyCode.ButtonR1)
 CAS:BindActionAtPriority("AdminFlightDown",vertical,true,3000,Enum.KeyCode.LeftControl,Enum.KeyCode.Q,Enum.KeyCode.ButtonL1)
 CAS:SetTitle("AdminFlightUp","UP");CAS:SetTitle("AdminFlightDown","DOWN")
 CAS:SetPosition("AdminFlightUp",UDim2.new(1,-140,1,-230));CAS:SetPosition("AdminFlightDown",UDim2.new(1,-220,1,-230))
end
p:GetAttributeChangedSignal("AdminFlying"):Connect(sync);sync()
local t=0
Run.Heartbeat:Connect(function(dt)
 if p:GetAttribute("AdminFlying")~=true then t=0;return end
 t+=dt;if t<.075 then return end;t=0
 local d=Vector3.zero
 if not UIS:GetFocusedTextBox() then
  local cam=workspace.CurrentCamera
  if cam then
   local move=controls and controls:GetMoveVector() or Vector3.zero
   if UIS.KeyboardEnabled then
    local x=(UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0)-(UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
    local z=(UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)-(UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
    if x~=0 or z~=0 then move=Vector3.new(x,0,z) end
   end
   local look=cam.CFrame.LookVector;local flat=Vector3.new(look.X,0,look.Z)
   if flat.Magnitude<.01 then flat=Vector3.new(0,0,-1) else flat=flat.Unit end
   local right=flat:Cross(Vector3.yAxis)
   d=right*move.X-flat*move.Z+Vector3.yAxis*((up and 1 or 0)-(down and 1 or 0))
   if d.Magnitude>1 then d=d.Unit end
  end
 end
 remote:FireServer(d)
end)