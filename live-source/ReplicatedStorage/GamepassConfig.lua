-- GamepassConfig: every game pass in one place.
--
-- HOW TO SET UP A PASS
--   1. Create the pass on the Creator Hub (Creations > your experience > Monetization > Passes).
--   2. Copy its numeric ID into `Id` below. While Id = 0 the pass shows "Coming soon" and can't be bought.
--   3. Price, icon and name shown in the store are read live from Roblox, so changing them on the
--      Creator Hub is enough. `FallbackPrice` is only used if the lookup fails.
--
-- PERKS are additive: two passes giving XP = 1 and XP = 0.25 make XP x2.25. MaxMultiplier caps the total.
--   XP     multiplies all XP earned          Gold   multiplies gold from kills and dungeons
--   Health multiplies max health             Speed  multiplies walk speed (and mount speed)
--   Daily  multiplies the daily reward gold
-- GRANTS are delivered once per account on top of the perks: Weapons (re-checked every join),
--   Gold and Items (claimed once, remembered in the player's save).

local GP = {}

GP.Passes = {
	{
		Key = "VIP", Id = 2098967769, FallbackPrice = 499,
		Name = "VIP", Icon = "★", Color = Color3.fromRGB(255, 205, 70),
		Description = "Join the VIPs: faster progress everywhere and a golden chat tag.",
		Perks = { XP = 0.25, Gold = 0.25, Speed = 0.10, Daily = 0.5 },
		ChatTag = { Text = "VIP", Color = "#FFD25A" },
	},
	{
		Key = "DoubleXP", Id = 0, FallbackPrice = 299,
		Name = "Double XP", Icon = "XP", Color = Color3.fromRGB(88, 140, 255),
		Description = "Level up twice as fast, forever.",
		Perks = { XP = 1 },
	},
	{
		Key = "DoubleGold", Id = 0, FallbackPrice = 299,
		Name = "Double Gold", Icon = "G", Color = Color3.fromRGB(255, 190, 60),
		Description = "Enemies and dungeons drop twice the gold.",
		Perks = { Gold = 1 },
	},
	{
		Key = "IronBody", Id = 0, FallbackPrice = 199,
		Name = "Iron Constitution", Icon = "HP", Color = Color3.fromRGB(220, 70, 70),
		Description = "A sturdier body for the toughest zones.",
		Perks = { Health = 0.25 },
	},
	{
		Key = "SwiftBoots", Id = 0, FallbackPrice = 149,
		Name = "Swift Boots", Icon = ">>", Color = Color3.fromRGB(90, 210, 150),
		Description = "Cross the big zones faster, on foot and on mounts.",
		Perks = { Speed = 0.20 },
	},
	{
		Key = "Founder", Id = 0, FallbackPrice = 799,
		Name = "Founder's Pack", Icon = "F", Color = Color3.fromRGB(185, 110, 255),
		Description = "A starter bundle for new heroes: an exclusive blade, gold and potions.",
		Grants = { Weapons = { "Founder's Blade" }, Gold = 5000, Items = { Potion = 10 } },
	},
}

-- Hard limits on the combined perk multipliers (protects balance if you stack many passes).
GP.MaxMultiplier = { XP = 5, Gold = 5, Health = 2, Speed = 1.5, Daily = 4 }

-- Studio testing: in Studio the store shows a "Test" button on every pass that toggles its perks on and off
-- without buying anything. Set to false to hide those buttons.
GP.StudioTestButtons = true

-- Lookups (built automatically)
GP.ByKey = {}
GP.ById = {}
for _, pass in ipairs(GP.Passes) do
	GP.ByKey[pass.Key] = pass
	if pass.Id > 0 then
		GP.ById[pass.Id] = pass
	end
end

-- Human-readable perk lines, used by the store UI.
local PERK_TEXT = {
	XP = "+%d%% XP",
	Gold = "+%d%% gold from kills and dungeons",
	Health = "+%d%% max health",
	Speed = "+%d%% move speed",
	Daily = "+%d%% daily reward gold",
}
local PERK_ORDER = { "XP", "Gold", "Health", "Speed", "Daily" }

function GP.DescribePerks(pass)
	local lines = {}
	for _, key in ipairs(PERK_ORDER) do
		local v = pass.Perks and pass.Perks[key]
		if v then
			table.insert(lines, PERK_TEXT[key]:format(math.floor(v * 100 + 0.5)))
		end
	end
	local g = pass.Grants
	if g then
		for _, w in ipairs(g.Weapons or {}) do
			table.insert(lines, "Exclusive weapon: " .. w)
		end
		if g.Gold then
			table.insert(lines, ("%d bonus gold (one time)"):format(g.Gold))
		end
		for item, qty in pairs(g.Items or {}) do
			table.insert(lines, ("%d x %s (one time)"):format(qty, item))
		end
	end
	if pass.ChatTag then
		table.insert(lines, ("[%s] chat tag"):format(pass.ChatTag.Text))
	end
	return lines
end

return GP
