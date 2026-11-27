-- REALMS OF ASCENSION: ADVENTURE JOURNAL UI
-- Journal on J, gamepad Y or mobile button. Server owns all progression and purchases.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local folder=ReplicatedStorage:WaitForChild("Remotes")
local request=folder:WaitForChild("JournalRequest",20)
local stateEvent=folder:WaitForChild("JournalState",20)
if not request or not stateEvent then warn("[Ascension] Journal remotes missing");return end
local gui=Instance.new("ScreenGui")
gui.Name="AdventureJournalUI";gui.ResetOnSpawn=false;gui.DisplayOrder=75;gui.IgnoreGuiInset=false
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=pg
local COLORS={Bg=Color3.fromRGB(15,21,34),Surface=Color3.fromRGB(25,35,54),Edge=Color3.fromRGB(65,99,154),Text=Color3.fromRGB(239,246,255),Muted=Color3.fromRGB(173,187,210),Accent=Color3.fromRGB(103,186,251),Gold=Color3.fromRGB(254,206,107),Green=Color3.fromRGB(105,220,158)}
local function corner(p,r)
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 9);c.Parent=p;return c
end
local function stroke(p)
 local s=Instance.new("UIStroke");s.Color=COLORS.Edge;s.Transparency=.34;s.Thickness=1;s.Parent=p
end
local function label(parent,text,size,bold,color)
 local t=Instance.new("TextLabel")
 t.BackgroundTransparency=1
 t.Text=text or ""
 t.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham
 t.TextSize=size or 15
 t.TextColor3=color or COLORS.Text
 t.TextWrapped=true;t.TextXAlignment=Enum.TextXAlignment.Left;t.TextYAlignment=Enum.TextYAlignment.Center
 t.Parent=parent
 return t
end
local function button(parent,title)
 local b=Instance.new("TextButton")
 b.Name="JournalButton";b.Text=title;b.Font=Enum.Font.GothamBold;b.TextColor3=COLORS.Text
 b.TextSize=14;b.AutoButtonColor=true;b.BackgroundColor3=COLORS.Surface
 b.Parent=parent;corner(b,8);stroke(b);return b
end
local openButton=button(gui,";  JOURNAL")
openButton.Name="OpenJournal"
openButton.AnchorPoint=Vector2.new(0,1)
openButton.Size=UDim2.fromOffset(122,42)
openButton.Position=UDim2.new(0,14,1,-80)
openButton.BackgroundColor3=Color3.fromRGB(34,57,83)
local overlay=Instance.new("Frame")
overlay.Name="JournalOverlay";overlay.Size=UDim2.fromScale(1,1);overlay.BackgroundColor3=Color3.fromRGB(2,6,17)
overlay.BackgroundTransparency=.28;overlay.Visible=false;overlay.Parent=gui
local panel=Instance.new("Frame")
panel.Name="AdventureJournalPanel";panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.5)
panel.BackgroundColor3=COLORS.Bg;panel.Parent=overlay;corner(panel,14);stroke(panel)
local heading=label(panel,"REALMS  /  ADVENTURE JOURNAL",19,true,COLORS.Accent)
heading.Position=UDim2.fromOffset(18,10);heading.Size=UDim2.new(1,-96,0,34)
local subtitle=label(panel,"",12,false,COLORS.Muted)
subtitle.Position=UDim2.fromOffset(18,42);subtitle.Size=UDim2.new(1,-110,0,20)
local close=button(panel,"X")
close.Name="CloseJournal";close.Size=UDim2.fromOffset(38,34);close.AnchorPoint=Vector2.new(1,0)
close.Position=UDim2.new(1,-14,0,12)
local tabBar=Instance.new("Frame")
tabBar.Name="Tabs";tabBar.BackgroundTransparency=1;tabBar.Position=UDim2.fromOffset(13,71)
tabBar.Size=UDim2.new(1,-26,0,42);tabBar.Parent=panel
-- Tab positions are calculated responsively: six wide on desktop, two rows on phones.
local body=Instance.new("ScrollingFrame")
body.Name="JournalContent";body.Position=UDim2.fromOffset(15,124)
body.Size=UDim2.new(1,-30,1,-137);body.BackgroundTransparency=1
body.ScrollBarThickness=5;body.AutomaticCanvasSize=Enum.AutomaticSize.Y;body.CanvasSize=UDim2.new()
body.Parent=panel
local bodyPadding=Instance.new("UIPadding")
bodyPadding.PaddingBottom=UDim.new(0,12);bodyPadding.PaddingRight=UDim.new(0,7);bodyPadding.Parent=body
local stack=Instance.new("UIListLayout")
stack.SortOrder=Enum.SortOrder.LayoutOrder;stack.Padding=UDim.new(0,9);stack.Parent=body
local tabs={"Story","Crafting","Reputation","Achievements","Season","Mastery"}
local current="Story"
local state=nil
local tabButtons={}
local render
local function addLine(text,accent)
 local row=Instance.new("Frame")
 row.Name="JournalRow";row.BackgroundColor3=COLORS.Surface;row.Size=UDim2.new(1,-7,0,65)
 row.Parent=body;corner(row,9)
 local textObj=label(row,text,14,accent,COLORS.Text)
 textObj.Position=UDim2.fromOffset(15,7);textObj.Size=UDim2.new(1,-26,1,-14)
 return row,textObj
end
local function clearBody()
 for _,x in ipairs(body:GetChildren())do
  if x:IsA("Frame") then x:Destroy()end
 end
 body.CanvasPosition=Vector2.zero
end
local function integer(n)
 return math.max(0,math.floor(tonumber(n) or 0))
end
local function addRecipe(id,recipe)
 local summary=recipe.Output=="Weapon" and ("Weapon: "..tostring(recipe.Item)) or ("%d Potion%s"):format(recipe.Amount,recipe.Amount==1 and "" or "s")
 local row,textObj=addLine(recipe.Name.."  |  "..summary,true)
 row.Size=UDim2.new(1,-7,0,96)
 textObj.Size=UDim2.new(1,-26,0,29)
 local material={}
 for kind,needed in pairs(recipe.Needs)do table.insert(material,kind.." "..needed)end
 table.sort(material)
 local cost=label(row,table.concat(material," + ").."  |  "..recipe.Cost.." gold  |  Lv "..recipe.MinLevel,12,false,COLORS.Muted)
 cost.Position=UDim2.fromOffset(15,39);cost.Size=UDim2.new(1,-132,0,38)
 local craft=button(row,"CRAFT")
 craft.Size=UDim2.fromOffset(94,34);craft.AnchorPoint=Vector2.new(1,1);craft.Position=UDim2.new(1,-12,1,-12)
 craft.BackgroundColor3=Color3.fromRGB(42,96,79)
 craft.Activated:Connect(function()request:FireServer("Craft",id)end)
end
local function currentDay()
 return math.floor(os.time()/86400)
end
render=function()
 if not overlay.Visible then return end
 clearBody()
 for _,name in ipairs(tabs)do
  tabButtons[name].BackgroundColor3=name==current and Color3.fromRGB(51,93,141) or COLORS.Surface
 end
 if not state then addLine("Loading your adventure progress...",false);return end
 subtitle.Text=("%s    /    LEVEL %d    /    %d GOLD    /    %d POTIONS"):format(player.DisplayName,integer(state.Level),integer(state.Gold),integer(state.Potions))
 if current=="Crafting"then
  local r=state.Resources or {}
  addLine(("MATERIALS    MOONLEAF %d     IRON %d     CRYSTAL %d\nGather glowing nodes near the village; hold E to collect."):format(integer(r.Herb),integer(r.Ore),integer(r.Crystal)),true)
  local gatherRow,txt=addLine("Collect from the closest nearby resource node.")
  txt.Size=UDim2.new(1,-175,1,-14)
  local gatherButton=button(gatherRow,"GATHER NEARBY")
  gatherButton.Size=UDim2.fromOffset(139,36)
  gatherButton.AnchorPoint=Vector2.new(1,.5)
  gatherButton.Position=UDim2.new(1,-12,.5,0)
  gatherButton.BackgroundColor3=Color3.fromRGB(47,96,72)
  gatherButton.Activated:Connect(function()request:FireServer("Gather")end)
  addLine("ALCHEMY   /   POTION CRAFTING",true)
  for _,id in ipairs({"HerbalPotion","RiftTonic","IronBarkBlend","AlchemistBundle","SmithsSupplies"})do
   local recipe=state.Recipes and state.Recipes[id]
   if recipe then addRecipe(id,recipe)end
  end
  addLine("SMITHING   /   PERMANENT WEAPONS",true)
  for _,id in ipairs({"IronSwordForge","KnightBladeForge"})do
   local recipe=state.Recipes and state.Recipes[id]
   if recipe then addRecipe(id,recipe)end
  end
  addLine(("Total crafts: %d   |   Forged weapons: %d"):format(integer(state.Crafted),integer(state.Forged)))
 elseif current=="Reputation"then
  local names={"Wardens","Foragers","Archivists"}
  for _,name in ipairs(names)do
   local score=integer((state.Reputation or {})[name])
   local rank=score>=200 and "Champion" or score>=75 and "Ally" or score>=20 and "Known" or "Outsider"
   local tiers=(state.ReputationMilestones or {})[name] or {}
   local unlocked="No crest yet"
   local nextGoal=nil
   for _,tier in ipairs(tiers)do
    if score>=tier.Score then unlocked=tier.Crest else nextGoal=tier;break end
   end
   local nextText=nextGoal and ("Next crest: "..nextGoal.Crest.." at "..nextGoal.Score.." rep") or "All faction crests earned"
   addLine(("%s / %s\nReputation: %d / 1000  |  %s\n%s"):format(name:upper(),rank,score,unlocked,nextText),score>=20).Size=UDim2.new(1,-7,0,90)
  end
  addLine("Your visible crest: "..(state.FactionCrest~="" and state.FactionCrest or "None")..". Milestone rewards are credited once by the server.")
 elseif current=="Achievements"then
  local defs=state.AchievementDefs or {}
  for _,id in ipairs({"FirstLesson","Apprentice","Gatherer","GoblinHunter","LevelTen","Pathfinder","ForgeMaster","SeasonStarter","DefenderLegend","RiftScholar"})do
   local def=defs[id]
   if def then
    local earned=(state.Achievements or {})[id]
    local equipped=state.Title==id
    local row,txt=addLine((equipped and "[EQUIPPED]  " or earned and "[UNLOCKED]  " or "[LOCKED]  ")..def.Name.."\n"..def.Description.."   |   "..def.Gold.." gold",earned)
    row.Size=UDim2.new(1,-7,0,79)
    txt.Size=UDim2.new(1,earned and -137 or -26,1,-14)
    if earned then
     local toggle=button(row,equipped and "REMOVE" or "EQUIP")
     toggle.Name="EquipTitle"..id
     toggle.AnchorPoint=Vector2.new(1,.5)
     toggle.Position=UDim2.new(1,-12,.5,0)
     toggle.Size=UDim2.fromOffset(94,35)
     toggle.BackgroundColor3=equipped and COLORS.Surface or Color3.fromRGB(49,87,107)
     toggle.Activated:Connect(function()request:FireServer("Title",equipped and "" or id)end)
    end
   end
  end
 elseif current=="Story"then
  local story=state.Story or {}
  local path=story.Path or ""
  local prologue=(story.Completed or {}).Prologue
  if prologue and path=="" then
   local choiceRow,choiceLabel=addLine("CHOOSE YOUR OATH / PERMANENT STORY BRANCH\nDefend the village with Wardens, or study the rift with Archivists.",true)
   choiceRow.Size=UDim2.new(1,-7,0,118)
   choiceLabel.Size=UDim2.new(1,-24,0,57)
   for i,id in ipairs({"Wardens","Archivists"})do
    local choose=button(choiceRow,id=="Wardens" and "DEFENDER" or "SCHOLAR")
    choose.Name="Choose"..id
    choose.Size=UDim2.new(.5,-21,0,36)
    choose.Position=UDim2.new((i-1)*.5,14,1,-43)
    choose.BackgroundColor3=Color3.fromRGB(40,78,112)
    local armedUntil=0
     choose.Activated:Connect(function()
      if os.clock()<=armedUntil then
       armedUntil=0
       choose.Active=false
       request:FireServer("StoryPath",id)
      else
       armedUntil=os.clock()+8
       choose.Text="CONFIRM"
       choiceLabel.Text="FINAL CHOICE: "..(id=="Wardens" and "Defender's Oath" or "Scholar's Oath").."\nTap CONFIRM within 8 seconds. This choice cannot be reversed."
      end
     end)
   end
  elseif path~="" then
   local selected=(story.Branches or {})[path]
   addLine("STORY ALLEGIANCE: "..(selected and selected.Name or path).."\nYour choice cannot be changed.",true)
  end
  for _,entry in ipairs(state.StoryDefs or {})do
   local completed=(state.Story.Completed or {})[entry.Id]
   local available=(not entry.Requires or (state.Story.Completed or {})[entry.Requires]) and (not entry.PathRequired or (state.Story.Path or "")~="") and (not entry.Path or entry.Path==path)
   local progress=integer((state.Story.Counters or {})[entry.Track])
   local status=completed and "COMPLETE" or (entry.Path and entry.Path~=path and "OTHER OATH" or available and state.Level>=entry.MinLevel and "IN PROGRESS" or "LOCKED")
   addLine(("[%s]  %s\n%s  (%d/%d)   |   Reward: %d gold"):format(status,entry.Name,entry.Description,math.min(progress,entry.Goal),entry.Goal,entry.Gold),completed)
  end
 elseif current=="Mastery"then
  local mastery=state.Mastery or {}
  local weapons=mastery.Weapons or {}
  local thresholds=mastery.Thresholds or {}
  addLine("WEAPON MASTERY / COMBAT EXPERTISE\nDefeat real enemies with each owned weapon to master it. Practice dummies give no mastery.",true)
  if #weapons==0 then addLine("No mastered weapons yet. Equip a weapon to begin.") end
  for _,w in ipairs(weapons)do
   local rank=integer(w.Rank)
   local points=integer(w.Points)
   local nextGoal=thresholds[rank+1]
   local progress=nextGoal and ("%d / %d mastery"):format(points,integer(nextGoal)) or "MAXIMUM MASTERY"
   local marker=mastery.Equipped==w.Id and "[EQUIPPED] " or ""
   local row,textObj=addLine(("%s%s\nMastery %d / 5 | %s | Reforge +%d | Socket %s | %s"):format(marker,w.Name or w.Id,rank,progress,integer(w.Reforge),w.Socket~="" and w.Socket or "Empty",w.Bound and "SOULBOUND" or "Tradeable until modified"),rank>=1)
   row.Size=UDim2.new(1,-7,0,155)
   textObj.Position=UDim2.fromOffset(14,5)
   textObj.Size=UDim2.new(1,-28,0,51)
   local choices={
    {"REFORGE", "Reforge", ""},
    {"FIRE", "Socket", "Fire"},
    {"ICE", "Socket", "Ice"},
    {"LIGHTNING", "Socket", "Lightning"},
    {"VOID", "Socket", "Void"},
    {"SOULBIND", "Bind", ""},
   }
   for i,item in ipairs(choices)do
    local b=button(row,item[1])
    b.Name="Forge"..item[2]..item[3]
    b.AnchorPoint=Vector2.zero
    b.Size=UDim2.new(1/3,-14,0,37)
    b.Position=UDim2.new(((i-1)%3)/3,10,0,62+math.floor((i-1)/3)*44)
    b.TextSize=11
    if item[2]=="Reforge" and rank<=integer(w.Reforge) or item[2]=="Bind" and w.Bound or item[2]=="Socket" and item[3]==w.Socket then
     b.BackgroundColor3=Color3.fromRGB(51,54,66)
     b.AutoButtonColor=false
    end
    b.Activated:Connect(function()
     request:FireServer("ForgeAction",w.Id.."|"..item[2].."|"..item[3])
    end)
   end
  end
 elseif current=="Season"then
  local monthly=integer((state.Season or {}).MonthXP)
  local monthId=integer((state.Season or {}).Month)
  local monthYear=monthId>0 and math.floor((monthId-1)/12) or 0
  local monthNumber=monthId>0 and ((monthId-1)%12)+1 or 0
  addLine(("REALM SEASON  %04d-%02d   /   MONTHLY MASTERY\n%d season points, free track with five one-time tier rewards."):format(monthYear,monthNumber,monthly),true)
  for _,tier in ipairs((state.Season or {}).MonthMilestones or {})do
   local done=((state.Season or {}).MonthClaims or {})[tostring(tier.Points)]==true
   addLine(("[%s]  %s\n%d / %d points   |   %d gold"):format(done and "CLAIMED" or "ACTIVE",tier.Name,math.min(monthly,tier.Points),tier.Points,tier.Gold),done)
  end
  local day=state.Season.Day or currentDay()
  addLine("DAILY CONTRACTS  /  RESET 00:00 UTC\nRewards can be earned once each UTC day.",true)
  for _,id in ipairs({"Scouting","Practice","Defense"})do
   local d=state.ChallengeDefs and state.ChallengeDefs[id]
   if d then
    local progress=integer((state.Season.Counters or {})[d.Track])
    local claimed=(state.Season.Claimed or {})[id]
    addLine(("[%s]  %s\n%d / %d   |   Reward: %d gold"):format(claimed and "COMPLETE" or "ACTIVE",d.Name,math.min(d.Goal,progress),d.Goal,d.Gold),claimed)
   end
  end
 end
end
for _,name in ipairs(tabs)do
 local b=button(tabBar,name)
 b.Name="Tab"..name
 b.Size=UDim2.new(1/#tabs,-5,1,0)
 b.TextSize=12
 b.Activated:Connect(function()current=name;render()end)
 tabButtons[name]=b
end
local function resize()
 local camera=workspace.CurrentCamera
 local view=camera and camera.ViewportSize or Vector2.new(1280,720)
 -- Roblox Studio's camera sometimes reports a transient 1x1 viewport.
 if view.X<160 or view.Y<160 then view=overlay.AbsoluteSize end
 if view.X<160 or view.Y<160 then view=Vector2.new(1280,720) end
 -- Prefer the actual GUI container when Roblox Studio simulates a smaller device
 -- inside a larger camera viewport. Never size a modal outside its parent.
 local container=overlay.AbsoluteSize
 if container.X>=160 and container.Y>=160 and (container.X<view.X-2 or container.Y<view.Y-2) then
  view=container
 end
 local w=math.max(260,math.min(view.X-20,720))
 local h=math.max(270,math.min(view.Y-20,510))
 panel.Size=UDim2.fromOffset(w,h)
 openButton.Visible=not overlay.Visible
 heading.TextSize=view.X<650 and 15 or 19
 local narrow=w<540
 tabBar.Size=UDim2.new(1,-26,0,narrow and 78 or 42)
 local columns=narrow and 3 or #tabs
 local cellW=(w-26-(columns-1)*5)/columns
 local labels={Story="STORY",Crafting="CRAFT",Reputation="REP",Achievements="BADGES",Season="DAILY",Mastery="MASTERY"}
 for i,name in ipairs(tabs)do
  local b=tabButtons[name]
  b.Size=UDim2.fromOffset(cellW,narrow and 34 or 40)
  b.Position=UDim2.fromOffset(((i-1)%columns)*(cellW+5),math.floor((i-1)/columns)*(narrow and 39 or 42))
  b.Text=narrow and labels[name] or name
  b.TextSize=narrow and 11 or 12
 end
 local top=narrow and 157 or 124
 body.Position=UDim2.fromOffset(15,top)
 body.Size=UDim2.new(1,-30,1,-(top+13))
end
local function setOpen(open)
 overlay.Visible=open
 openButton.Visible=not open
 if open then request:FireServer("Sync");render() end
 resize()
end
openButton.Activated:Connect(function()setOpen(true)end)
close.Activated:Connect(function()setOpen(false)end)
UIS.InputBegan:Connect(function(input,processed)
 if input.KeyCode==Enum.KeyCode.Semicolon and not processed then setOpen(not overlay.Visible) end
 if input.KeyCode==Enum.KeyCode.Escape and overlay.Visible then setOpen(false) end
end)
CAS:BindAction("AscensionJournalGamepad",function(_,state)
 if state==Enum.UserInputState.Begin then setOpen(not overlay.Visible) end
 return Enum.ContextActionResult.Sink
end,false,Enum.KeyCode.ButtonY)
stateEvent.OnClientEvent:Connect(function(nextState)
 if type(nextState)~="table"then return end
 state=nextState
 render()
end)
local camConnection
local function watchCamera()
 if camConnection then camConnection:Disconnect()end
 local camera=workspace.CurrentCamera
 if camera then camConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end
 resize()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
overlay:GetPropertyChangedSignal("Size"):Connect(resize)
watchCamera()
player:SetAttribute("AdventureJournalReady",true)
print("[Ascension] Adventure Journal UI ready")
