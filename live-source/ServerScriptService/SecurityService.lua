local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Security = {}
local state = setmetatable({}, {__mode = "k"})
local MAX_STRIKES = 20
local STRIKE_WINDOW = 12

local function getState(player)
 local s = state[player]
 if not s then
  s = {buckets = {}, strikes = {}, total = 0}
  state[player] = s
 end
 return s
end

local function addStrike(player, reason)
 local s = getState(player)
 local now = os.clock()
 local kept = {}
 for _,t in ipairs(s.strikes) do
  if now - t <= STRIKE_WINDOW then table.insert(kept,t) end
 end
 table.insert(kept, now)
 s.strikes = kept
 s.total += 1
 player:SetAttribute("SecurityStrikes", #kept)
 player:SetAttribute("SecurityLifetimeViolations", s.total)
 if #kept >= MAX_STRIKES then
  warn(("[SECURITY] %s exceeded abuse threshold: %s"):format(player.Name, tostring(reason)))
  if not RunService:IsStudio() then
   player:Kick("Abnormal request traffic detected.")
  end
 end
end

function Security.Allow(player, channel, limit, window)
 if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
 if type(channel) ~= "string" or type(limit) ~= "number" or type(window) ~= "number" then return false end
 local s = getState(player)
 local now = os.clock()
 player:SetAttribute("SecurityLastChannel", channel)
 player:SetAttribute("SecurityRequestCount", (player:GetAttribute("SecurityRequestCount") or 0) + 1)
 local b = s.buckets[channel]
 if not b or now - b.started >= window then
  s.buckets[channel] = {started = now, count = 1}
  return true
 end
 b.count += 1
 if b.count > limit then
  addStrike(player, channel)
  return false
 end
 return true
end

function Security.String(value, maxLen)
 return type(value) == "string" and #value <= (maxLen or 128)
end

function Security.FiniteNumber(value, minValue, maxValue)
 if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then return false end
 if minValue and value < minValue then return false end
 if maxValue and value > maxValue then return false end
 return true
end

function Security.Vector3(value, maxMagnitude)
 if typeof(value) ~= "Vector3" then return false end
 if value.X ~= value.X or value.Y ~= value.Y or value.Z ~= value.Z then return false end
 if math.abs(value.X) == math.huge or math.abs(value.Y) == math.huge or math.abs(value.Z) == math.huge then return false end
 return not maxMagnitude or value.Magnitude <= maxMagnitude
end

function Security.GetStatus(player)
 local s = getState(player)
 local channels = {}
 for name,b in pairs(s.buckets) do
  channels[name] = b.count
 end
 return {activeStrikes = #s.strikes, lifetimeViolations = s.total, channels = channels}
end

Players.PlayerRemoving:Connect(function(player)
 state[player] = nil
end)

return Security
