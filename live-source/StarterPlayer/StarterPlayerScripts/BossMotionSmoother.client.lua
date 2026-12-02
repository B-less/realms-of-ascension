-- BossMotionSmoother: boss projectiles, leaps and meteors are positioned by the server in discrete network
-- updates, which looks choppy. The server now publishes the analytic motion (origin, velocity, start time on the
-- shared server clock) and this script draws it every render frame: constant-velocity bolts with a ribbon trail,
-- a ballistic parabola with body pitch for leaps, and an accelerating fall with a flaming trail for meteors.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local bolts, leapers, rocks = {}, {}, {}

local function ribbon(part, color, width, life)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, width / 2, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -width / 2, 0)
	a1.Parent = part
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(color)
	tr.LightEmission = 1
	tr.Lifetime = life
	tr.MinLength = 0.05
	tr.FaceCamera = true
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	tr.Parent = part
end

CollectionService:GetInstanceAddedSignal("BossProjectile"):Connect(function(p)
	if not p:IsA("BasePart") then return end
	bolts[p] = true
	ribbon(p, p.Color, p.Size.X * 1.1, 0.35)
end)
CollectionService:GetInstanceRemovedSignal("BossProjectile"):Connect(function(p) bolts[p] = nil end)
for _, p in ipairs(CollectionService:GetTagged("BossProjectile")) do bolts[p] = true end

CollectionService:GetInstanceAddedSignal("BossLeaper"):Connect(function(p) leapers[p] = true end)
CollectionService:GetInstanceRemovedSignal("BossLeaper"):Connect(function(p) leapers[p] = nil end)

CollectionService:GetInstanceAddedSignal("BossMeteor"):Connect(function(p)
	if not p:IsA("BasePart") then return end
	rocks[p] = true
	ribbon(p, p.Color, p.Size.X * 1.3, 0.6)
	local fire = Instance.new("ParticleEmitter")
	fire.Color = ColorSequence.new(p.Color, Color3.fromRGB(255, 120, 40))
	fire.LightEmission = 1
	fire.Rate = 90
	fire.Lifetime = NumberRange.new(0.4, 0.8)
	fire.Speed = NumberRange.new(3, 9)
	fire.SpreadAngle = Vector2.new(35, 35)
	fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, p.Size.X * 0.6), NumberSequenceKeypoint.new(1, 0) })
	fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	fire.Parent = p
end)
CollectionService:GetInstanceRemovedSignal("BossMeteor"):Connect(function(p) rocks[p] = nil end)

RunService.PreRender:Connect(function()
	local now = workspace:GetServerTimeNow()
	for p in pairs(bolts) do
		local o, d, sp = p:GetAttribute("PJ_Origin"), p:GetAttribute("PJ_Dir"), p:GetAttribute("PJ_Speed")
		local t0, range = p:GetAttribute("PJ_T0"), p:GetAttribute("PJ_Range")
		if p.Parent and o and d and sp and t0 then
			local dist = math.min(math.max(now - t0, 0) * sp, range or 1e9)
			p.CFrame = CFrame.lookAt(o + d * dist, o + d * (dist + 1))
		else
			bolts[p] = nil
		end
	end
	for r in pairs(leapers) do
		local from, to, look = r:GetAttribute("LeapFrom"), r:GetAttribute("LeapTo"), r:GetAttribute("LeapLook")
		local dur, h, t0 = r:GetAttribute("LeapDur"), r:GetAttribute("LeapHeight"), r:GetAttribute("LeapT0")
		if r.Parent and from and to and look and dur and h and t0 then
			local a = math.clamp((now - t0) / dur, 0, 1)
			local pos = from:Lerp(to, a) + Vector3.new(0, 4 * a * (1 - a) * h, 0)
			-- body pitches with the flight path: nose up on the way up, nose down coming in
			local vy = 4 * (1 - 2 * a) * h / dur
			local tilt = math.clamp(vy * 0.012, -0.5, 0.5)
			r.CFrame = CFrame.lookAt(pos, pos + look) * CFrame.Angles(tilt, 0, 0)
		else
			leapers[r] = nil
		end
	end
	for m in pairs(rocks) do
		local from, to, dur, t0 = m:GetAttribute("MT_From"), m:GetAttribute("MT_To"), m:GetAttribute("MT_Dur"), m:GetAttribute("MT_T0")
		if m.Parent and from and to and dur and t0 then
			local a = math.clamp((now - t0) / dur, 0, 1)
			m.CFrame = CFrame.new(from:Lerp(to, a * a)) * CFrame.Angles(a * 9, a * 6, 0)
		else
			rocks[m] = nil
		end
	end
end)
print("[Ascension] Boss motion smoother ready")
