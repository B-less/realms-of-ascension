-- REALMS OF ASCENSION: unified in-game CODEX and cross-platform action bar.
-- Read-only snapshots come from the original PlayerDataService and server expansion.
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local Workspace=game:GetService("Workspace")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local guiRoot=player:WaitForChild("PlayerGui")
local remotes=RS:WaitForChild("Remotes")
local action=remotes:WaitForChild("ExpeditionAction")
local state=remotes:WaitForChild("ExpeditionState")
local fx=remotes:WaitForChild("ExpeditionFx")
local gameConfig=require(RS:WaitForChild("GameConfig"))
local data,extra={},{}
local tab="STATUS"
local trackedQuest=nil
local chosenWeapon=nil
local opened=false
local colors={Bg=Color3.fromRGB(12,20,35),Panel=Color3.fromRGB(19,32,51),
 Line=Color3.fromRGB(45,64,88),Gold=Color3.fromRGB(253,202,104),
 Text=Color3.fromRGB(235,242,252),Muted=Color3.fromRGB(173,187,206),
 Accent=Color3.fromRGB(59,112,166)}
local function corner(parent,r)
 local u=Instance.new("UICorner");u.CornerRadius=UDim.new(0,r or 10);u.Parent=parent
end
local function button(parent,name,title)
 local b=Instance.new("TextButton")
 b.Name=name;b.Text=title;b.Font=Enum.Font.GothamBold;b.TextSize=12
 b.BackgroundColor3=colors.Panel;b.TextColor3=colors.Text;b.BorderSizePixel=0
 b.AutoButtonColor=true;b.Parent=parent;corner(b,9)
 return b
end
local function makeLabel(parent,text,height,bold,tint)
 local label=Instance.new("TextLabel")
 label.BackgroundColor3=colors.Panel;label.BackgroundTransparency=.13
 label.TextColor3=tint or colors.Text;label.Text=text
 label.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham
 label.TextSize=13;label.TextWrapped=true
 label.TextXAlignment=Enum.TextXAlignment.Left
 label.TextYAlignment=Enum.TextYAlignment.Center
 label.Size=UDim2.new(1,-16,0,height or 46)
 label.LayoutOrder=parent:GetAttribute("OrderNumber") or 0
 parent:SetAttribute("OrderNumber",label.LayoutOrder+1)
 label.Parent=parent
 corner(label,7)
 local pad=Instance.new("UIPadding");pad.PaddingLeft=UDim.new(0,12);pad.PaddingRight=UDim.new(0,8);pad.Parent=label
 return label
end
local sg=Instance.new("ScreenGui")
sg.Name="AscensionCodexUI";sg.ResetOnSpawn=false;sg.DisplayOrder=166
sg.IgnoreGuiInset=false;sg.Parent=guiRoot
local openButton=button(sg,"CodexLauncher","CODEX [F3]")
openButton.Size=UDim2.fromOffset(147,38)
local slashButton=button(sg,"MasterySlash","RUNE STRIKE [Z]")
local airButton=button(sg,"AirStep","AIR STEP [N]")
slashButton.Size=UDim2.fromOffset(130,40);airButton.Size=UDim2.fromOffset(115,40)
slashButton.BackgroundColor3=Color3.fromRGB(42,73,105)
airButton.BackgroundColor3=Color3.fromRGB(42,65,88)
local shade=Instance.new("Frame")
shade.Name="ModalShade";shade.Visible=false;shade.BackgroundColor3=Color3.new(0,0,0)
shade.BackgroundTransparency=.33;shade.Size=UDim2.fromScale(1,1);shade.Parent=sg
local backdrop=Instance.new("Frame")
backdrop.Name="CodexPanel";backdrop.BackgroundColor3=colors.Bg
backdrop.BorderSizePixel=0;backdrop.Parent=shade;corner(backdrop,14)
local stroke=Instance.new("UIStroke");stroke.Color=colors.Line;stroke.Thickness=2;stroke.Parent=backdrop
local header=Instance.new("TextLabel")
header.Name="CodexTitle";header.Size=UDim2.new(1,-75,0,48);header.Position=UDim2.fromOffset(20,4)
header.Text="✦ REALMS CODEX";header.Font=Enum.Font.GothamBlack
header.TextSize=19;header.TextXAlignment=Enum.TextXAlignment.Left
header.TextColor3=colors.Gold;header.BackgroundTransparency=1;header.Parent=backdrop
local close=button(backdrop,"CloseCodex","CLOSE")
close.Size=UDim2.fromOffset(68,36);close.AnchorPoint=Vector2.new(1,0);close.Position=UDim2.new(1,-8,0,9)
local tabs=Instance.new("ScrollingFrame")
tabs.Name="Tabs";tabs.Size=UDim2.new(1,-20,0,43);tabs.Position=UDim2.fromOffset(10,57)
tabs.BackgroundTransparency=1;tabs.ScrollBarThickness=3
tabs.ScrollingDirection=Enum.ScrollingDirection.X;tabs.AutomaticCanvasSize=Enum.AutomaticSize.X
tabs.CanvasSize=UDim2.new();tabs.Parent=backdrop
local tabList=Instance.new("UIListLayout");tabList.FillDirection=Enum.FillDirection.Horizontal
tabList.Padding=UDim.new(0,6);tabList.Parent=tabs
local content=Instance.new("ScrollingFrame")
content.Name="Details";content.Size=UDim2.new(1,-24,1,-115);content.Position=UDim2.fromOffset(12,106)
content.BackgroundTransparency=1;content.ScrollBarThickness=5
content.AutomaticCanvasSize=Enum.AutomaticSize.Y
content.CanvasSize=UDim2.new();content.Parent=backdrop
local list=Instance.new("UIListLayout");list.Padding=UDim.new(0,8);list.Parent=content
local tabsOrder={"STATUS","QUESTS","WEAPONS","BAG","REALMS","FACTION","SEASON"}
local render
local function setOpen(value)
 opened=value;shade.Visible=value
 if value then action:FireServer("Sync");if render then render()end end
 player:SetAttribute("CodexOpen",value)
end
local function textLine(contentText,height,bold,tint)
 return makeLabel(content,contentText,height,bold,tint)
end
local function actionLine(title,callback)
 local b=button(content,"Action_"..tostring(content:GetAttribute("OrderNumber") or 0),title)
 b.Size=UDim2.new(1,-16,0,40);b.BackgroundColor3=colors.Accent
 b.LayoutOrder=content:GetAttribute("OrderNumber") or 0
 content:SetAttribute("OrderNumber",b.LayoutOrder+1)
 b.Activated:Connect(callback);return b
end
local function orderedKeys(t)
 local keys={}for key,val in pairs(t or {})do if val then table.insert(keys,tostring(key))end end
 table.sort(keys);return keys
end
local function renderStatus()
 local role=data.Role or extra.Role or "No role"
 local level=data.Level or extra.Level or 1
 textLine(("LEVEL %s   •   ROLE %s   •   GOLD %s"):format(tostring(level),tostring(role),tostring(data.Gold or extra.Gold or 0)),54,true,colors.Gold)
 local eq=data.Equipped or extra.Equipped or "-"
 local rank=player:GetAttribute("WeaponMasteryRank") or 0
 local pts=player:GetAttribute("WeaponMasteryPoints") or 0
 textLine(("EQUIPPED: %s\nMastery rank %s  |  %s points  |  Forge +%s  |  Socket %s"):format(eq,rank,pts,tostring(player:GetAttribute("WeaponForgeRank") or 0),tostring(player:GetAttribute("WeaponSocket") or "None")),72)
 local body=player.Character
 local human=body and body:FindFirstChildOfClass("Humanoid")
 local movement=body and body:GetAttribute("Mounted") and "Mounted" or human and (human.FloorMaterial==Enum.Material.Air and "Airborne" or human.MoveDirection.Magnitude>.1 and "Running" or "Idle") or "Respawning"
 textLine(("MOVEMENT: %s   •   GRAPHICS: %s\nAIR STEP [N] for midair movement; RUNE STRIKE [Z] for mastered swords."):format(movement,tostring(player:GetAttribute("PerformanceMode") or "Auto")),70)
 textLine(("WORLD: %s  /  %s\n%s"):format(tostring(Workspace:GetAttribute("RealmWeather") or "Clear"),tostring(Workspace:GetAttribute("RealmDayPhase") or "Day"),tostring(player:GetAttribute("WorldEventTitle") or "No active cooperative event")),67)
 actionLine("USE RUNE STRIKE [Z]",function()setOpen(false);action:FireServer("MasterySlash")end)
 actionLine("USE AIR STEP [N] (MIDAIR)",function()setOpen(false);action:FireServer("AirStep")end)
end
local function renderQuests()
 textLine("QUEST TRACKER\nChoose a quest below to mark it as your current objective. Quest progress is earned on the server.",64,true,colors.Gold)
 local count=0
 for _,q in ipairs(gameConfig.Quests or {})do
  local entry=(data.Quests or {})[q.Id]
  if entry and entry.state and entry.state~="completed" then
   count+=1
   local prefix=trackedQuest==q.Id and "▶ TRACKED  " or ""
   textLine(("%s%s\n%s / %s • %s"):format(prefix,q.Name,tostring(entry.progress or 0),tostring(q.Count),tostring(entry.state)),60)
   actionLine("TRACK "..q.Name,function()trackedQuest=q.Id;render()end)
  end
 end
 if count==0 then textLine("No active quests. Visit the Quest Giver to start your adventure.",58)end
 if trackedQuest then textLine("Current tracked quest: "..trackedQuest,40,true,colors.Gold)end
end
local function weaponPreview(id)
 local frame=Instance.new("ViewportFrame")
 frame.Name="WeaponSilhouette";frame.BackgroundColor3=colors.Panel
 frame.Size=UDim2.new(1,-16,0,138);frame.Parent=content;corner(frame,8)
 frame.LayoutOrder=content:GetAttribute("OrderNumber") or 0
 content:SetAttribute("OrderNumber",frame.LayoutOrder+1)
 frame.Ambient=Color3.fromRGB(170,180,210)
 frame.LightColor=Color3.fromRGB(255,245,220)
 local world=Instance.new("WorldModel");world.Parent=frame
 local cam=Instance.new("Camera");cam.CFrame=CFrame.lookAt(Vector3.new(9,6,11),Vector3.new(0,2.5,0))
 cam.Parent=frame;frame.CurrentCamera=cam
 local function part(name,size,pos,color,material)
  local p=Instance.new("Part");p.Name=name;p.Size=size;p.Anchored=true
  p.CanCollide=false;p.Material=material;p.Color=color
  p.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.rad(-17))
  p.Parent=world
 end
 local color=Color3.fromHSV((#id%13)/13,.63,.95)
 part("Blade",Vector3.new(.65,5.2,.3),Vector3.new(0,4,0),color,Enum.Material.Metal)
 part("Hilt",Vector3.new(.55,2.0,.45),Vector3.new(0,.8,0),Color3.fromRGB(78,57,45),Enum.Material.Wood)
 part("Crossguard",Vector3.new(2.2,.35,.7),Vector3.new(0,1.7,0),Color3.fromRGB(210,174,91),Enum.Material.Metal)
 textLine("Illustrative sword silhouette. The existing Sword Arsenal contains the real 3D models and collectible skins.",45,false,colors.Muted)
end
local function renderWeapons()
 local items=extra.Weapons or {}
 textLine("WEAPON MASTERY & COLLECTION\nEarn rank through genuine enemy kills. Rank 1 unlocks Rune Strike. Rune Polish empowers the next successful strike.",71,true,colors.Gold)
 if #items==0 then textLine("Waiting for owned weapons…",45)end
 for _,w in ipairs(items)do if not chosenWeapon or w.Equipped then chosenWeapon=w.Id end end
 if chosenWeapon then weaponPreview(chosenWeapon) end
 for _,w in ipairs(items)do
  textLine(("%s %s  •  DMG %d  •  %s\nMastery %d / 5 (%d points)"):format(w.Equipped and "★" or "◆",w.Name,tonumber(w.Damage) or 0,w.Type or "Sword",w.Rank or 0,w.Points or 0),66,w.Equipped)
  actionLine("PREVIEW "..w.Name,function()chosenWeapon=w.Id;render()end)
 end
 textLine("FORGE: the Adventure Journal → Mastery tab manages reforging, socket elements and soulbinding.",55)
end
local function renderBag()
 textLine("INVENTORY & MATERIALS\nRare boss sigils can drop from server-verified boss eliminations. Each second verified boss has a guaranteed sigil.",66,true,colors.Gold)
 for _,id in ipairs(orderedKeys(data.Inventory))do
  textLine(id.."  × "..tostring(data.Inventory[id]),38)
 end
 local mats=extra.Resources or data.Resources or {}
 for _,id in ipairs(orderedKeys(mats))do
  textLine(id.."  × "..tostring(mats[id]),38)
 end
 textLine("RUNE POLISH: Level 5, mastery rank 1, Boss Sigil, Ore and Crystal. Faction reputation can discount the recipe.",64)
 actionLine("CRAFT RUNE POLISH",function()action:FireServer("CraftRune");task.delay(.2,function()action:FireServer("Sync")end)end)
end
local function renderRealms()
 textLine("REALM EXPLORATION\nFive Forgotten Waystones are hidden outside the realm hubs. Discover each one to earn Rift Dust and the Seeker achievement.",76,true,colors.Gold)
 local discoveries=extra.Story and extra.Story.Discoveries or {}
 for _,z in ipairs(gameConfig.Zones or {})do
  textLine(("%s  •  Level %s\n%s"):format(z.Name,z.MinLevel or 1,discoveries[z.Id] and "✓ DISCOVERED" or "Not yet discovered — explore beyond the village hub"),56,discoveries[z.Id])
 end
 textLine(("CO-OP EVENT: %s\nWorld event wins: %s  •  Bosses defeated: %s"):format(tostring(player:GetAttribute("WorldEventTitle") or "Awaiting next challenge"),tostring(extra.Story and extra.Story.ExpansionEventWins or 0),tostring(extra.Story and extra.Story.ExpansionBossKills or 0)),75)
end
local function renderFaction()
 local story=extra.Story or {}
 textLine("FACTION ALLEGIANCE\nEarn reputation through authenticated gameplay. At 75 reputation, each faction awards a one-time privilege.",75,true,colors.Gold)
 textLine("STORY OATH: "..tostring(story.Path~="" and story.Path or "Not chosen"),42,true)
 for _,name in ipairs({"Wardens","Foragers","Archivists"})do
  local points=tonumber((extra.Reputation or data.Reputation or {})[name]) or 0
  local advantage=name=="Wardens" and "Rune gold discount" or name=="Foragers" and "Reduced ore cost" or "Reduced crystal cost"
  textLine(("%s  %d / 75\n%s%s"):format(name,points,advantage,points>=75 and " — UNLOCKED" or ""),62,points>=75)
 end
 local completed=story.Completed or {}
 textLine("WARDENS BOSS CHAPTER: "..(completed.ExpansionWardenOath and "COMPLETE" or "Defeat the Forest Warden after the Wardens finale."),56)
 textLine("ARCHIVIST BOSS CHAPTER: "..(completed.ExpansionScholarOath and "COMPLETE" or "Find Cave Waystone and defeat Skeleton King after the Scholar finale."),65)
 local names=orderedKeys(extra.Achievements or data.Achievements)
 textLine("ACHIEVEMENT BADGES\n"..(#names>0 and table.concat(names,", ") or "Your first badge is waiting."),math.min(190,math.max(80,30+#names*6)))
end
local function renderSeason()
 local season=extra.Season or {}
 textLine("FREE WEEKLY EXPEDITIONS\nEarn points by fighting, gathering, crafting and completing cooperative world events. No purchase required.",74,true,colors.Gold)
 textLine(("WEEK %s  •  %s / 100 POINTS"):format(tostring(season.Week or "—"),tostring(season.Score or 0)),52,true)
 for _,reward in ipairs(season.Tiers or {})do
  local claimed=season.Claims and season.Claims[tostring(reward.Score)]
  textLine(("%s  %s points\n%s  •  %s gold + 1 Boss Sigil"):format(claimed and "✓ CLAIMED" or "◉ AVAILABLE",reward.Score,reward.Name,reward.Gold),64,claimed)
 end
 local month=(data.Season or {}).MonthXP or 0
 textLine(("MONTHLY ASCENSION: %d points\nDaily challenges and monthly rewards remain in the Adventure Journal."):format(month),66)
end
local contents={STATUS=renderStatus,QUESTS=renderQuests,WEAPONS=renderWeapons,BAG=renderBag,REALMS=renderRealms,FACTION=renderFaction,SEASON=renderSeason}
-- Only a server-verified physical 3D world terminal can send this request.
local worldInteraction=remotes:WaitForChild("Full3DInteract",12)
if worldInteraction then
 worldInteraction.OnClientEvent:Connect(function(chosenTab)
  if type(chosenTab)~="string" or not contents[chosenTab] then return end
  tab=chosenTab
  if opened then render() else setOpen(true) end
 end)
end
render=function()
 if not opened then return end
 for _,item in ipairs(content:GetChildren())do if item~=list then item:Destroy()end end
 content:SetAttribute("OrderNumber",0)
 contents[tab]()
 content.CanvasPosition=Vector2.zero
end
for _,name in ipairs(tabsOrder)do
 local b=button(tabs,"Tab"..name,name)
 b.Size=UDim2.fromOffset(name=="WEAPONS" and 89 or name=="FACTION" and 84 or 73,35)
 b.Activated:Connect(function()tab=name;render()end)
end
local function reposition()
 local camera=Workspace.CurrentCamera
 local v=camera and camera.ViewportSize or Vector2.new(1000,650)
 local portrait=v.Y>v.X*1.12
 openButton.Size=UDim2.fromOffset(portrait and 125 or 140,36)
 openButton.Visible=not (player:GetAttribute("Immersive3D")==true)
 openButton.Position=UDim2.fromOffset(14,portrait and math.floor(math.clamp(v.Y*.36,215,275)) or math.floor(math.clamp(v.Y*.71,195,340)))
 slashButton.Size=UDim2.fromOffset(portrait and 137 or 128,40)
 airButton.Size=UDim2.fromOffset(portrait and 117 or 116,40)
 slashButton.Position=UDim2.fromOffset(14,portrait and math.floor(math.clamp(v.Y*.60,415,500)) or math.floor(math.clamp(v.Y*.79,320,600)))
 airButton.Position=UDim2.new(1,-(portrait and 131 or 134),0,portrait and math.floor(math.clamp(v.Y*.36,215,275)) or math.floor(math.clamp(v.Y*.79,320,600)))
 local maxX=math.max(280,v.X-22)
 local maxY=math.max(290,v.Y-34)
 local w=math.min(750,maxX);local h=math.min(610,maxY)
 backdrop.Size=UDim2.fromOffset(w,h)
 backdrop.Position=UDim2.fromOffset(math.floor((v.X-w)*.5),math.floor((v.Y-h)*.5))
 local touchControls=UIS.TouchEnabled and not UIS.KeyboardEnabled
 slashButton.Visible=touchControls and (player:GetAttribute("WeaponMasteryRank") or 0)>=1
 airButton.Visible=touchControls
end
openButton.Activated:Connect(function()setOpen(not opened)end)
close.Activated:Connect(function()setOpen(false)end)
-- Allow other local UI panels and protected Studio tests to open the shared Codex.
player:GetAttributeChangedSignal("CodexOpenRequest"):Connect(function()
 local wanted=player:GetAttribute("CodexOpenRequest")
 if type(wanted)=="boolean" and wanted~=opened then setOpen(wanted)end
end)
slashButton.Activated:Connect(function()action:FireServer("MasterySlash")end)
airButton.Activated:Connect(function()action:FireServer("AirStep")end)
UIS.InputBegan:Connect(function(input,consumed)
 if consumed then return end
 if input.KeyCode==Enum.KeyCode.F3 or input.KeyCode==Enum.KeyCode.DPadUp then setOpen(not opened)
 elseif input.KeyCode==Enum.KeyCode.Z or input.KeyCode==Enum.KeyCode.ButtonY then
  if not opened then action:FireServer("MasterySlash") end
 elseif input.KeyCode==Enum.KeyCode.N then
  if not opened then action:FireServer("AirStep")end
 elseif input.KeyCode==Enum.KeyCode.Escape and opened then setOpen(false) end
end)
remotes:WaitForChild("DataUpdate").OnClientEvent:Connect(function(snapshot)
 if type(snapshot)~="table" then return end
 data=snapshot;if opened then render()end
end)
state.OnClientEvent:Connect(function(payload)
 if type(payload)~="table" then return end
 extra=payload;if opened then render()end
end)
fx.OnClientEvent:Connect(function(startPos,endPos,rank,element)
 if typeof(startPos)~="Vector3" or typeof(endPos)~="Vector3" then return end
 local palette={Fire=Color3.fromRGB(255,110,47),Ice=Color3.fromRGB(116,213,255),
  Lightning=Color3.fromRGB(234,221,90),Void=Color3.fromRGB(159,96,255),
  Air=Color3.fromRGB(155,216,255)}
 local color=palette[element] or Color3.fromRGB(107,175,255)
 local distance=(endPos-startPos).Magnitude
 if distance<.1 then distance=4 end
 local p=Instance.new("Part")
 p.Name="LocalCodexAbilityFx";p.Material=Enum.Material.Neon;p.Color=color
 p.Transparency=.25;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.Size=Vector3.new(.35+math.min(rank or 0,5)*.06,.35,distance)
 p.CFrame=CFrame.lookAt((startPos+endPos)*.5,endPos)
 p.Parent=Workspace
 TweenService:Create(p,TweenInfo.new(.26),{Transparency=1,Size=Vector3.new(.1,.1,distance)}):Play()
 Debris:AddItem(p,.33)
end)
player:GetAttributeChangedSignal("WeaponMasteryRank"):Connect(reposition)
player:GetAttributeChangedSignal("Immersive3D"):Connect(reposition)
local cameraConn
local function watchCamera()
 if cameraConn then cameraConn:Disconnect()end
 local camera=Workspace.CurrentCamera
 if camera then cameraConn=camera:GetPropertyChangedSignal("ViewportSize"):Connect(reposition)end
 reposition()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()
task.delay(.6,function()action:FireServer("Sync");reposition()end)
player:SetAttribute("CodexReady",true)
print("[Ascension] Codex ready: unified stats, quests, weapons, materials, realms, factions and free seasons")
