local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local rem = RS:FindFirstChild("AscensionEmote")
if rem and not rem:IsA("RemoteEvent") then
	rem:Destroy()
	rem = nil
end
if not rem then
	rem = Instance.new("RemoteEvent")
	rem.Name = "AscensionEmote"
	rem.Parent = RS
end
local ids = {
 Wave={507770239,128777973}, Point={507770453,128853357},
 Cheer={507770677,129423131}, Laugh={507770818,129423030},
 Dance={507771019,182435998}, Dance2={507776043,182436842},
 Dance3={507777268,182436935}
}
local active, last = {}, {}
local function stop(p)
 local a=active[p]
 if not a then return end
 active[p]=nil
 p:SetAttribute("CurrentEmote", nil)
 for _,c in ipairs(a.connections) do c:Disconnect() end
 a.track:Stop(0.15)
 a.track:Destroy()
 a.animation:Destroy()
end
rem.OnServerEvent:Connect(function(p,key)
 if typeof(key)~="string" or #key>16 then return end
 local now=os.clock()
 if now-(last[p] or -10)<0.4 then return end
 last[p]=now
 if key=="Stop" then stop(p); return end
 local id=ids[key]
 if not id then return end
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if not h or h.Health<=0 or h.MoveDirection.Magnitude>0.1 or h.SeatPart then return end
 local animator=h:FindFirstChildOfClass("Animator")
 if not animator then
  animator=Instance.new("Animator")
  animator.Parent=h
 end
 stop(p)
 local anim=Instance.new("Animation")
 anim.AnimationId="rbxassetid://"..id[h.RigType==Enum.HumanoidRigType.R15 and 1 or 2]
 local ok,track=pcall(function() return animator:LoadAnimation(anim) end)
 if not ok then anim:Destroy(); return end
 track.Priority=Enum.AnimationPriority.Action
 track.Looped=key:sub(1,5)=="Dance"
 local a={track=track,animation=anim,connections={}}
 active[p]=a
 p:SetAttribute("CurrentEmote", key)
 local function cancel() if active[p]==a then stop(p) end end
 table.insert(a.connections,h.Running:Connect(function(speed) if speed>1 then cancel() end end))
 table.insert(a.connections,h.Jumping:Connect(function(j) if j then cancel() end end))
 table.insert(a.connections,h.StateChanged:Connect(function(_,state)
  if state==Enum.HumanoidStateType.Freefall or state==Enum.HumanoidStateType.Climbing or state==Enum.HumanoidStateType.Swimming then cancel() end
 end))
 table.insert(a.connections,h.Died:Connect(cancel))
 table.insert(a.connections,track.Stopped:Connect(cancel))
 track:Play(0.15)
 task.delay(30,cancel)
end)
local function bind(p) p.CharacterRemoving:Connect(function() stop(p) end) end
Players.PlayerAdded:Connect(bind)
for _,p in Players:GetPlayers() do bind(p) end
Players.PlayerRemoving:Connect(function(p) stop(p); last[p]=nil end)
print("[Ascension] Emote service ready")
