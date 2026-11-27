local Config = {}

Config.MaxLevel = 100

Config.Tiers = {
	{ minLevel = 60, name = "S" },
	{ minLevel = 50, name = "A" },
	{ minLevel = 40, name = "B" },
	{ minLevel = 30, name = "C" },
	{ minLevel = 20, name = "D" },
	{ minLevel = 10, name = "E" },
	{ minLevel = 1, name = "F" },
}

function Config.XPToNext(level)
	return math.floor(100 * level ^ 1.5)
end

function Config.TierForLevel(level)
	for _, tier in ipairs(Config.Tiers) do
		if level >= tier.minLevel then
			return tier.name
		end
	end
	return "F"
end

Config.BaseHealth = 100
Config.HealthPerLevel = 2
Config.DamagePerLevel = 0.03

Config.RoleChangeCost = 200
Config.Roles = {
	Warrior = {
		Description = "Frontline fighter. Lots of health, strong melee weapons.",
		MaxHealth = 130,
		DamageMult = 1.15,
	},
	Archer = {
		Description = "Ranged attacker. Medium health, bows hit from far away.",
		MaxHealth = 100,
		DamageMult = 1.0,
	},
	Mage = {
		Description = "Glass cannon. Low health, staffs deal the most damage.",
		MaxHealth = 90,
		DamageMult = 1.25,
	},
}
Config.RoleOrder = { "Warrior", "Archer", "Mage" }

Config.WeaponOrder = {
	"Wooden Sword",
	"Iron Sword",
	"Hunting Bow",
	"Apprentice Staff",
	"Knight's Blade",
	"Elm Longbow",
	"Oak Staff",
}
local ALL = { Warrior = true, Archer = true, Mage = true, None = true }
Config.Weapons = {
	["Wooden Sword"] = { Price = 0, MinLevel = 1, Damage = 8, Range = 8, Cooldown = 0.6, Type = "Melee", Roles = ALL },
	["Iron Sword"] = { Price = 150, MinLevel = 5, Damage = 16, Range = 9, Cooldown = 0.55, Type = "Melee", Roles = { Warrior = true } },
	["Hunting Bow"] = { Price = 120, MinLevel = 3, Damage = 12, Range = 45, Cooldown = 0.9, Type = "Ranged", Roles = { Archer = true } },
	["Apprentice Staff"] = { Price = 120, MinLevel = 3, Damage = 14, Range = 35, Cooldown = 1.0, Type = "Magic", Roles = { Mage = true } },
	["Knight's Blade"] = { Price = 600, MinLevel = 15, Damage = 32, Range = 9, Cooldown = 0.5, Type = "Melee", Roles = { Warrior = true } },
	["Elm Longbow"] = { Price = 600, MinLevel = 15, Damage = 26, Range = 55, Cooldown = 0.8, Type = "Ranged", Roles = { Archer = true } },
	["Oak Staff"] = { Price = 600, MinLevel = 15, Damage = 34, Range = 40, Cooldown = 0.9, Type = "Magic", Roles = { Mage = true } },
}
Config.StartingWeapon = "Wooden Sword"

Config.Items = {
	Potion = { Price = 25, Heal = 50, Description = "Restores 50 health. Press H to drink." },
}

Config.Dummy = {
	XP = 10,
	MaxLevel = 5,
}

Config.SafeRadius = 45
Config.LeashRadius = 70
Config.Enemies = {
	Goblin = {
		Health = 40, Damage = 6, XP = 20, Gold = 8,
		Speed = 12, AggroRange = 28, AttackRange = 5, AttackCooldown = 1.5,
		Respawn = 15, Scale = 1, Color = Color3.fromRGB(90, 160, 70), Count = 8,
	},
	GoblinBrute = {
		Health = 120, Damage = 14, XP = 60, Gold = 25,
		Speed = 10, AggroRange = 24, AttackRange = 6, AttackCooldown = 2.0,
		Respawn = 30, Scale = 1.6, Color = Color3.fromRGB(60, 110, 50), Count = 2,
	},
	GoblinArcher = {
		Health = 55, Damage = 9, XP = 32, Gold = 12,
		Speed = 12, AggroRange = 38, AttackRange = 28, AttackCooldown = 1.8,
		Respawn = 20, Scale = 1, Color = Color3.fromRGB(105, 155, 65), Count = 4,
	},
}
Config.EnemyDisplayNames = { Goblin = "Goblin", GoblinBrute = "Goblin Brute", GoblinArcher = "Goblin Archer" }

Config.Quests = {
	{
		Id = "training_basics", Name = "Training Basics",
		Description = "Hit the training dummies 5 times to learn how to fight.",
		Kind = "hit", Target = "Dummy", Count = 5,
		RewardXP = 60, RewardGold = 20, MinLevel = 1,
	},
	{
		Id = "goblin_trouble", Name = "Goblin Trouble",
		Description = "Goblins are raiding the forest. Defeat 5 of them.",
		Kind = "kill", Target = "Goblin", Count = 5,
		RewardXP = 150, RewardGold = 50, MinLevel = 1, Requires = "training_basics",
	},
	{
		Id = "brute_hunt", Name = "Brute Hunt",
		Description = "Two Goblin Brutes lead the raiders. Take them down.",
		Kind = "kill", Target = "GoblinBrute", Count = 2,
		RewardXP = 400, RewardGold = 150, MinLevel = 5, Requires = "goblin_trouble",
	},
	{
		Id = "forest_cleanup", Name = "Forest Cleanup",
		Description = "Clear the forest for good. Defeat 15 goblins.",
		Kind = "kill", Target = "Goblin", Count = 15,
		RewardXP = 800, RewardGold = 300, MinLevel = 8, Requires = "brute_hunt",
	},
}

function Config.GetQuest(id)
	for _, q in ipairs(Config.Quests) do
		if q.Id == id then
			return q
		end
	end
	return nil
end

-- ===== SKILLS (hotkeys Q / F / R, per role) =====
-- Kind: Self = burst around you, Aim = burst where you point, Line = piercing beam, Buff = self buff.
Config.Skills = {
	Warrior = {
		{ Key = "Q", Name = "Cleave", Level = 3, Cooldown = 5, Kind = "Self", Radius = 12, Mult = 1.8, Color = Color3.fromRGB(255, 200, 90) },
		{ Key = "F", Name = "Ground Slam", Level = 8, Cooldown = 12, Kind = "Self", Radius = 20, Mult = 2.6, Stun = 2, Color = Color3.fromRGB(255, 120, 60) },
		{ Key = "R", Name = "Berserk", Level = 15, Cooldown = 30, Kind = "Buff", Duration = 8, DamageBuff = 1.6, Color = Color3.fromRGB(255, 60, 60) },
	},
	Archer = {
		{ Key = "Q", Name = "Power Shot", Level = 3, Cooldown = 5, Kind = "Line", Range = 70, Mult = 2.6, Color = Color3.fromRGB(190, 255, 140) },
		{ Key = "F", Name = "Arrow Volley", Level = 8, Cooldown = 12, Kind = "Aim", AimRange = 60, Radius = 15, Mult = 2.3, Color = Color3.fromRGB(150, 230, 255) },
		{ Key = "R", Name = "Rapid Fire", Level = 15, Cooldown = 30, Kind = "Buff", Duration = 8, SpeedBuff = 2.2, Color = Color3.fromRGB(120, 255, 180) },
	},
	Mage = {
		{ Key = "Q", Name = "Fireball", Level = 3, Cooldown = 5, Kind = "Aim", AimRange = 50, Radius = 10, Mult = 2.4, Color = Color3.fromRGB(255, 130, 40) },
		{ Key = "F", Name = "Frost Nova", Level = 8, Cooldown = 12, Kind = "Self", Radius = 18, Mult = 1.6, Slow = 4, Color = Color3.fromRGB(140, 210, 255) },
		{ Key = "R", Name = "Meteor", Level = 15, Cooldown = 30, Kind = "Aim", AimRange = 60, Radius = 22, Mult = 5, Stun = 1.5, Color = Color3.fromRGB(255, 80, 30) },
	},
}

-- ===== GEAR (sold by the Shop Keeper) =====
Config.Gear = {
	Armor = {
		["Leather Vest"] = { Price = 80, MinLevel = 2, Health = 15, Damage = 0 },
		["Chain Mail"] = { Price = 300, MinLevel = 10, Health = 40, Damage = 0 },
		["Dragon Plate"] = { Price = 1200, MinLevel = 20, Health = 90, Damage = 0.05 },
	},
	Accessory = {
		["Ring of Power"] = { Price = 150, MinLevel = 3, Health = 0, Damage = 0.08 },
		["Amulet of Vigor"] = { Price = 500, MinLevel = 12, Health = 25, Damage = 0.12 },
		["Crown of Ascension"] = { Price = 2000, MinLevel = 25, Health = 50, Damage = 0.2 },
	},
}
Config.GearOrder = {
	{ Slot = "Armor", Id = "Leather Vest" },
	{ Slot = "Armor", Id = "Chain Mail" },
	{ Slot = "Armor", Id = "Dragon Plate" },
	{ Slot = "Accessory", Id = "Ring of Power" },
	{ Slot = "Accessory", Id = "Amulet of Vigor" },
	{ Slot = "Accessory", Id = "Crown of Ascension" },
}

function Config.FindGear(id)
	for slot, items in pairs(Config.Gear) do
		if items[id] then
			return slot, items[id]
		end
	end
	return nil, nil
end

-- ===== COMBO / DASH =====
Config.ComboWindow = 1.4 -- seconds between melee hits to keep the combo going
Config.ComboFinisherMult = 1.7 -- every 3rd melee hit
Config.DashCooldown = 3

-- ===== ZONES (extra maps, reached by portals from the village) =====
-- Every zone is 1140 x 1140 studs (about 10x the old 360 x 360). The hub sits at the south edge, the boss at the far north end.
local function zone(id, name, minLevel, cx, cz, color, light, extra)
	local z = {
		Id = id, Name = name, MinLevel = minLevel, Size = 1140, Color = color, Light = light,
		Center = Vector3.new(cx, 0, cz), Hub = Vector3.new(cx, 0, cz - 520),
		SpawnCenter = Vector3.new(cx, 0, cz + 40), SpawnRadius = 480, BossSpot = Vector3.new(cx, 0, cz + 480),
	}
	return z
end
Config.Zones = {
	zone("Wilds", "Verdant Wilds", 1, 6000, 6000, Color3.fromRGB(110, 210, 110), { ClockTime = 14, Ambient = Color3.fromRGB(135, 160, 120), FogColor = Color3.fromRGB(190, 215, 235), FogEnd = 1400 }),
	zone("Cave", "Dark Cave", 20, 6000, 0, Color3.fromRGB(150, 90, 220), { ClockTime = 0, Ambient = Color3.fromRGB(40, 35, 60), FogColor = Color3.fromRGB(15, 10, 25), FogEnd = 450 }),
	zone("Snow", "Snow Peak", 30, -6000, 0, Color3.fromRGB(150, 220, 255), { ClockTime = 12, Ambient = Color3.fromRGB(140, 160, 190), FogColor = Color3.fromRGB(210, 225, 245), FogEnd = 900 }),
	zone("Desert", "Desert Ruins", 40, 0, 6000, Color3.fromRGB(240, 200, 110), { ClockTime = 14, Ambient = Color3.fromRGB(190, 160, 110), FogColor = Color3.fromRGB(235, 205, 150), FogEnd = 1400 }),
	zone("Volcano", "Volcano", 50, 0, -6000, Color3.fromRGB(255, 110, 40), { ClockTime = 19, Ambient = Color3.fromRGB(120, 50, 30), FogColor = Color3.fromRGB(60, 15, 5), FogEnd = 700 }),
}
Config.ZoneSafeRadius = 40
Config.ZoneCountMult = 10 -- regular enemies per zone = Count x this (bosses stay at 1)

function Config.GetZone(id)
	for _, z in ipairs(Config.Zones) do
		if z.Id == id then
			return z
		end
	end
	return nil
end

-- Drop-only weapons and gear (never sold in shops)
local function dropWeapon(name, level, damage, range, cooldown, kind, role)
	Config.Weapons[name] = { Price = 0, MinLevel = level, Damage = damage, Range = range, Cooldown = cooldown, Type = kind, Roles = { [role] = true }, DropOnly = true }
end
local function dropGear(slot, name, health, damage)
	Config.Gear[slot][name] = { Price = 0, MinLevel = 1, Health = health, Damage = damage, DropOnly = true }
end

local ZG = {
	Cave = { armor = "Bone Armor", acc = "Skull Pendant", weps = { "Bone Blade", "Bone Bow", "Bone Staff" } },
	Snow = { armor = "Frost Plate", acc = "Glacier Charm", weps = { "Frostbrand", "Glacier Bow", "Frost Staff" } },
	Desert = { armor = "Pharaoh's Shroud", acc = "Scarab Amulet", weps = { "Sun Scimitar", "Sandstorm Bow", "Scarab Staff" } },
	Volcano = { armor = "Dragon Scale", acc = "Dragon Heart", weps = { "Magma Edge", "Inferno Bow", "Dragon Staff" } },
	Wilds = { armor = "Warden's Mail", acc = "Oak Charm", weps = { "Warden Blade", "Warden Bow", "Warden Staff" } },
}
-- zone: { level, melee dmg, bow dmg, staff dmg, armor hp, armor dmg, acc hp, acc dmg }
local ZT = {
	Cave = { 22, 55, 48, 58, 70, 0.02, 20, 0.15 },
	Wilds = { 8, 34, 30, 36, 45, 0.01, 15, 0.1 },
	Snow = { 32, 85, 75, 90, 130, 0.04, 40, 0.22 },
	Desert = { 42, 125, 110, 130, 200, 0.06, 60, 0.30 },
	Volcano = { 52, 185, 165, 195, 300, 0.08, 100, 0.40 },
}
for zone, g in pairs(ZG) do
	local t = ZT[zone]
	dropWeapon(g.weps[1], t[1], t[2], 9, 0.5, "Melee", "Warrior")
	dropWeapon(g.weps[2], t[1], t[3], 55, 0.75, "Ranged", "Archer")
	dropWeapon(g.weps[3], t[1], t[4], 40, 0.85, "Magic", "Mage")
	dropGear("Armor", g.armor, t[5], t[6])
	dropGear("Accessory", g.acc, t[7], t[8])
end

local function mobDrops(zone)
	return {
		{ Kind = "Gear", Id = ZG[zone].armor, Chance = 0.04 },
		{ Kind = "Gear", Id = ZG[zone].acc, Chance = 0.04 },
	}
end
local function bossDrops(zone)
	local list = {
		{ Kind = "Gear", Id = ZG[zone].armor, Chance = 0.6 },
		{ Kind = "Gear", Id = ZG[zone].acc, Chance = 0.6 },
	}
	for _, w in ipairs(ZG[zone].weps) do
		table.insert(list, { Kind = "Weapon", Id = w, Chance = 0.3 })
	end
	return list
end

local function mob(zone, props)
	props.Zone = zone
	props.Drops = props.Boss and bossDrops(zone) or mobDrops(zone)
	return props
end

Config.Enemies.Bat = mob("Cave", { Health = 90, Damage = 10, XP = 35, Gold = 12, Speed = 20, AggroRange = 30, AttackRange = 5, AttackCooldown = 1.1, Respawn = 20, Scale = 0.7, Color = Color3.fromRGB(80, 50, 110), Count = 8 })
Config.Enemies.Skeleton = mob("Cave", { Health = 220, Damage = 22, XP = 70, Gold = 25, Speed = 11, AggroRange = 26, AttackRange = 6, AttackCooldown = 1.6, Respawn = 25, Scale = 1.1, Color = Color3.fromRGB(220, 220, 205), Count = 6 })
Config.Enemies.SkeletonKing = mob("Cave", { Boss = true, Health = 1600, Damage = 45, XP = 600, Gold = 300, Speed = 10, AggroRange = 40, AttackRange = 8, AttackCooldown = 1.8, Respawn = 90, Scale = 2.4, Color = Color3.fromRGB(190, 170, 90), Count = 1, Glow = Color3.fromRGB(150, 90, 220) })

Config.Enemies.Boar = mob("Wilds", { Health = 70, Damage = 6, XP = 40, Gold = 10, Speed = 14, AggroRange = 24, AttackRange = 5, AttackCooldown = 1.4, Respawn = 20, Scale = 1, Color = Color3.fromRGB(130, 95, 70), Count = 10, Band = { 70, 330 } })
Config.Enemies.Bandit = mob("Wilds", { Health = 190, Damage = 14, XP = 90, Gold = 28, Speed = 13, AggroRange = 28, AttackRange = 6, AttackCooldown = 1.5, Respawn = 25, Scale = 1.1, Color = Color3.fromRGB(150, 70, 70), Count = 8, Band = { 330, 640 } })
Config.Enemies.ForestWolf = mob("Wilds", { Health = 420, Damage = 24, XP = 190, Gold = 55, Speed = 18, AggroRange = 32, AttackRange = 5, AttackCooldown = 1.2, Respawn = 28, Scale = 1.1, Color = Color3.fromRGB(95, 100, 105), Count = 6, Band = { 640, 900 } })
Config.Enemies.Troll = mob("Wilds", { Health = 950, Damage = 38, XP = 380, Gold = 110, Speed = 9, AggroRange = 26, AttackRange = 7, AttackCooldown = 2.0, Respawn = 40, Scale = 2, Color = Color3.fromRGB(95, 125, 80), Count = 4, Band = { 900, 1150 } })
Config.Enemies.ForestWarden = mob("Wilds", { Boss = true, Health = 3600, Damage = 65, XP = 4500, Gold = 1200, Speed = 10, AggroRange = 44, AttackRange = 9, AttackCooldown = 2.0, Respawn = 120, Scale = 3, Color = Color3.fromRGB(70, 110, 60), Count = 1, Glow = Color3.fromRGB(110, 230, 110) })

Config.Enemies.Wolf = mob("Snow", { Health = 380, Damage = 32, XP = 110, Gold = 40, Speed = 19, AggroRange = 34, AttackRange = 5, AttackCooldown = 1.2, Respawn = 25, Scale = 1, Color = Color3.fromRGB(190, 195, 205), Count = 8 })
Config.Enemies.IceGolem = mob("Snow", { Health = 900, Damage = 55, XP = 200, Gold = 75, Speed = 8, AggroRange = 24, AttackRange = 7, AttackCooldown = 2.2, Respawn = 35, Scale = 2, Color = Color3.fromRGB(140, 200, 240), Count = 4 })
Config.Enemies.FrostGiant = mob("Snow", { Boss = true, Health = 5000, Damage = 85, XP = 1500, Gold = 700, Speed = 9, AggroRange = 42, AttackRange = 9, AttackCooldown = 2.2, Respawn = 120, Scale = 3.2, Color = Color3.fromRGB(120, 170, 230), Count = 1, Glow = Color3.fromRGB(150, 220, 255) })

Config.Enemies.Scorpion = mob("Desert", { Health = 650, Damage = 50, XP = 220, Gold = 85, Speed = 15, AggroRange = 30, AttackRange = 5, AttackCooldown = 1.3, Respawn = 25, Scale = 1.2, Color = Color3.fromRGB(190, 120, 60), Count = 8 })
Config.Enemies.Mummy = mob("Desert", { Health = 1300, Damage = 70, XP = 380, Gold = 140, Speed = 9, AggroRange = 26, AttackRange = 6, AttackCooldown = 1.9, Respawn = 35, Scale = 1.5, Color = Color3.fromRGB(215, 205, 170), Count = 5 })
Config.Enemies.Pharaoh = mob("Desert", { Boss = true, Health = 8000, Damage = 100, XP = 3000, Gold = 1500, Speed = 10, AggroRange = 44, AttackRange = 9, AttackCooldown = 2.0, Respawn = 150, Scale = 3, Color = Color3.fromRGB(230, 190, 60), Count = 1, Glow = Color3.fromRGB(255, 220, 80) })

Config.Enemies.FireImp = mob("Volcano", { Health = 1400, Damage = 90, XP = 520, Gold = 200, Speed = 17, AggroRange = 32, AttackRange = 5, AttackCooldown = 1.2, Respawn = 25, Scale = 1, Color = Color3.fromRGB(230, 70, 30), Count = 8, Glow = Color3.fromRGB(255, 120, 40) })
Config.Enemies.LavaGolem = mob("Volcano", { Health = 3000, Damage = 130, XP = 900, Gold = 350, Speed = 9, AggroRange = 26, AttackRange = 7, AttackCooldown = 2.2, Respawn = 40, Scale = 2.2, Color = Color3.fromRGB(70, 30, 25), Count = 4, Glow = Color3.fromRGB(255, 90, 20) })
Config.Enemies.Dragon = mob("Volcano", { Boss = true, Health = 12000, Damage = 160, XP = 8000, Gold = 4000, Speed = 11, AggroRange = 48, AttackRange = 11, AttackCooldown = 2.2, Respawn = 200, Scale = 4.5, Color = Color3.fromRGB(150, 25, 25), Count = 1, Glow = Color3.fromRGB(255, 140, 30) })
for _, id in ipairs({ "Bat", "Wolf", "Scorpion", "FireImp" }) do
	Config.Enemies[id].Band = { 70, 800 }
end
for _, id in ipairs({ "Skeleton", "IceGolem", "Mummy", "LavaGolem" }) do
	Config.Enemies[id].Band = { 350, 1250 }
end

for id, name in pairs({
	Bat = "Cave Bat", Skeleton = "Skeleton", SkeletonKing = "Skeleton King",
	Wolf = "Frost Wolf", IceGolem = "Ice Golem", FrostGiant = "Frost Giant",
	Scorpion = "Giant Scorpion", Mummy = "Mummy", Pharaoh = "Pharaoh",
	FireImp = "Fire Imp", LavaGolem = "Lava Golem", Dragon = "Ancient Dragon",
}) do
	Config.EnemyDisplayNames[id] = name
end
Config.EnemyDisplayNames.Boar = "Wild Boar"
Config.EnemyDisplayNames.Bandit = "Bandit"
Config.EnemyDisplayNames.ForestWolf = "Forest Wolf"
Config.EnemyDisplayNames.Troll = "Troll"
Config.EnemyDisplayNames.ForestWarden = "Forest Warden"

-- Zone quest chains (Zone = which Quest Giver offers them)
local function zq(q)
	table.insert(Config.Quests, q)
end
zq({ Id = "boar_hunt", Zone = "Wilds", Name = "Boar Trouble", Description = "Boars are wrecking the farms. Defeat 15.", Kind = "kill", Target = "Boar", Count = 15, RewardXP = 500, RewardGold = 90, MinLevel = 1 })
zq({ Id = "bandit_camp", Zone = "Wilds", Name = "Bandit Camp", Description = "Clear out the bandits. Defeat 12.", Kind = "kill", Target = "Bandit", Count = 12, RewardXP = 1400, RewardGold = 220, MinLevel = 6, Requires = "boar_hunt" })
zq({ Id = "wolf_pack", Zone = "Wilds", Name = "The Wolf Pack", Description = "Thin the forest wolves. Defeat 10.", Kind = "kill", Target = "ForestWolf", Count = 10, RewardXP = 3200, RewardGold = 420, MinLevel = 11, Requires = "bandit_camp" })
zq({ Id = "troll_bridge", Zone = "Wilds", Name = "Troll Trouble", Description = "Trolls guard the deep forest. Defeat 6.", Kind = "kill", Target = "Troll", Count = 6, RewardXP = 6500, RewardGold = 800, MinLevel = 15, Requires = "wolf_pack" })
zq({ Id = "forest_warden", Zone = "Wilds", Name = "The Forest Warden", Description = "Defeat the Warden to earn passage to the greater lands.", Kind = "kill", Target = "ForestWarden", Count = 1, RewardXP = 12000, RewardGold = 2000, MinLevel = 18, Requires = "troll_bridge" })
zq({ Id = "bat_swarm", Zone = "Cave", Name = "Bat Swarm", Description = "Thin out the cave bats. Defeat 10.", Kind = "kill", Target = "Bat", Count = 10, RewardXP = 700, RewardGold = 200, MinLevel = 20 })
zq({ Id = "cave_boss", Zone = "Cave", Name = "The Skeleton King", Description = "Defeat the Skeleton King deep in the cave.", Kind = "kill", Target = "SkeletonKing", Count = 1, RewardXP = 1800, RewardGold = 600, MinLevel = 22, Requires = "bat_swarm" })
zq({ Id = "wolf_hunt", Zone = "Snow", Name = "Wolf Hunt", Description = "Frost wolves are attacking travelers. Defeat 12.", Kind = "kill", Target = "Wolf", Count = 12, RewardXP = 2500, RewardGold = 500, MinLevel = 30 })
zq({ Id = "frost_giant", Zone = "Snow", Name = "Giant of the Peak", Description = "Slay the Frost Giant.", Kind = "kill", Target = "FrostGiant", Count = 1, RewardXP = 6000, RewardGold = 1500, MinLevel = 32, Requires = "wolf_hunt" })
zq({ Id = "scorpion_sting", Zone = "Desert", Name = "Scorpion Sting", Description = "Clear the ruins of giant scorpions. Defeat 12.", Kind = "kill", Target = "Scorpion", Count = 12, RewardXP = 6000, RewardGold = 1000, MinLevel = 40 })
zq({ Id = "pharaoh_curse", Zone = "Desert", Name = "Curse of the Pharaoh", Description = "End the Pharaoh's curse.", Kind = "kill", Target = "Pharaoh", Count = 1, RewardXP = 14000, RewardGold = 3000, MinLevel = 42, Requires = "scorpion_sting" })
zq({ Id = "imp_purge", Zone = "Volcano", Name = "Imp Purge", Description = "Burn out the fire imps. Defeat 15.", Kind = "kill", Target = "FireImp", Count = 15, RewardXP = 14000, RewardGold = 2500, MinLevel = 50 })
zq({ Id = "dragon_slayer", Zone = "Volcano", Name = "Dragon Slayer", Description = "Slay the Ancient Dragon.", Kind = "kill", Target = "Dragon", Count = 1, RewardXP = 40000, RewardGold = 8000, MinLevel = 52, Requires = "imp_purge" })

-- ===== SKILL POINTS =====
-- 1 point per level above 1. Ranks 1-5 on Q/F/R add damage and cut cooldown. V is a 4th skill you learn.
Config.MaxSkillRank = 5
Config.SkillRankDamage = 0.12
Config.SkillRankCooldown = 0.06
Config.UnlockSkillCost = 3
function Config.SkillCost(ranks)
	local used = 0
	for key, r in pairs(ranks) do
		if r > 0 then
			used += (key == "V") and (Config.UnlockSkillCost + (r - 1)) or r
		end
	end
	return used
end
table.insert(Config.Skills.Warrior, { Key = "V", Name = "Shadow Rift", Level = 20, Cooldown = 25, Kind = "ShadowRift", Range = 40, Mult = 1, Color = Color3.fromRGB(146, 35, 255) })
table.insert(Config.Skills.Archer, { Key = "V", Name = "Shadow Barrage", Level = 20, Cooldown = 15, Kind = "Line", Range = 85, Mult = 3.6, Color = Color3.fromRGB(170, 120, 255) })
table.insert(Config.Skills.Mage, { Key = "V", Name = "Lightning Storm", Level = 20, Cooldown = 18, Kind = "Aim", AimRange = 55, Radius = 20, Mult = 4.2, Stun = 1, Color = Color3.fromRGB(255, 240, 120) })

-- ===== PETS AND MOUNTS (dropped by zone bosses) =====
Config.Pets = {
	BonePup = { Name = "Bone Pup", Boss = "SkeletonKing", Health = 25, Damage = 0.04, Color = Color3.fromRGB(225, 220, 200), Glow = Color3.fromRGB(160, 100, 230), Scale = 0.6 },
	FrostCub = { Name = "Frost Cub", Boss = "FrostGiant", Health = 45, Damage = 0.06, Color = Color3.fromRGB(190, 225, 250), Glow = Color3.fromRGB(150, 220, 255), Scale = 0.65 },
	GoldenScarab = { Name = "Golden Scarab", Boss = "Pharaoh", Health = 70, Damage = 0.08, Color = Color3.fromRGB(235, 195, 70), Glow = Color3.fromRGB(255, 225, 100), Scale = 0.6 },
	EmberWyrmling = { Name = "Ember Wyrmling", Boss = "Dragon", Health = 110, Damage = 0.12, Color = Color3.fromRGB(190, 50, 40), Glow = Color3.fromRGB(255, 140, 30), Scale = 0.75 },
}
Config.Mounts = {
	BoneCharger = { Name = "Bone Charger", Boss = "SkeletonKing", Speed = 1.35, Color = Color3.fromRGB(225, 220, 200), Glow = Color3.fromRGB(160, 100, 230) },
	FrostElk = { Name = "Frost Elk", Boss = "FrostGiant", Speed = 1.45, Color = Color3.fromRGB(190, 225, 250), Glow = Color3.fromRGB(150, 220, 255) },
	DuneRunner = { Name = "Dune Runner", Boss = "Pharaoh", Speed = 1.55, Color = Color3.fromRGB(225, 185, 110), Glow = Color3.fromRGB(255, 225, 100) },
	LavaDrake = { Name = "Lava Drake", Boss = "Dragon", Speed = 1.7, Color = Color3.fromRGB(120, 35, 30), Glow = Color3.fromRGB(255, 130, 30) },
}
Config.PetOrder = { "BonePup", "FrostCub", "GoldenScarab", "EmberWyrmling" }
Config.MountOrder = { "BoneCharger", "FrostElk", "DuneRunner", "LavaDrake" }
for id, pet in pairs(Config.Pets) do
	table.insert(Config.Enemies[pet.Boss].Drops, { Kind = "Pet", Id = id, Chance = 0.35 })
end
for id, mount in pairs(Config.Mounts) do
	table.insert(Config.Enemies[mount.Boss].Drops, { Kind = "Mount", Id = id, Chance = 0.12 })
end

-- ===== MUSIC =====
-- Paste Roblox audio asset ids here (e.g. "rbxassetid://123456") to play a looping track in each area.
-- Leave "" to use the built-in low ambience instead. Audio must be public or owned by your experience.
-- Master volumes (0 = off, 1 = full).
Config.SfxVolume = 0.45
-- The low looping rumble used for area ambience. 0 = off. Try 0.5 if you like it.
Config.AmbienceVolume = 0
-- Replace any built-in sound with your own audio, e.g. Config.SfxOverride.swing = "rbxassetid://123456".
-- Names: swing heavy draw bow cast flash thud bass beam glass dash hit metal splat victory ping chime click mount portal growl
Config.SfxOverride = {}
Config.ZoneMusic = { Village = "", Cave = "", Snow = "", Desert = "", Volcano = "" }

-- ===== WEAPON SKINS (cosmetic only: they change how your weapon looks, never its stats) =====
local c3 = Color3.fromRGB
Config.RarityOrder = { "Common", "Rare", "Epic", "Legendary" }
Config.Rarities = {
	Common = { Weight = 60, Refund = 60, Color = c3(190, 195, 205) },
	Rare = { Weight = 28, Refund = 180, Color = c3(80, 150, 255) },
	Epic = { Weight = 9, Refund = 600, Color = c3(185, 110, 255) },
	Legendary = { Weight = 3, Refund = 2000, Color = c3(255, 190, 70) },
}
Config.Skins = {
	{ Id = "Ash", Name = "Faceted Darksteel", Rarity = "Common", Main = c3(93, 98, 109), Mat = "Metal" },
	{ Id = "Moss", Name = "Mossbound Forest", Rarity = "Common", Main = c3(122, 98, 71), Mat = "Wood", Glow = c3(115, 220, 51) },
	{ Id = "Rust", Name = "Rusted Low-Poly Sword", Rarity = "Common", Main = c3(140, 87, 63), Mat = "Metal" },
	{ Id = "Azure", Name = "Azure Crystal Sword", Rarity = "Rare", Main = c3(32, 91, 205), Mat = "Glass", Glow = c3(38, 206, 255) },
	{ Id = "Crimson", Name = "Crimson Vein Shadowblade", Rarity = "Rare", Main = c3(105, 18, 40), Mat = "Metal", Glow = c3(255, 31, 65) },
	{ Id = "Emerald", Name = "Emerald Crystal Shardblade", Rarity = "Rare", Main = c3(12, 125, 66), Mat = "Glass", Glow = c3(29, 255, 112) },
	{ Id = "Amethyst", Name = "Amethyst Bloom", Rarity = "Epic", Main = c3(150, 90, 220), Mat = "Glass", Glow = c3(200, 130, 255) },
	{ Id = "Solar", Name = "Solar Flare", Rarity = "Epic", Main = c3(255, 190, 60), Mat = "Neon", Glow = c3(255, 210, 90) },
	{ Id = "Frostfire", Name = "Frostfire", Rarity = "Epic", Main = c3(120, 210, 255), Mat = "Ice", Glow = c3(255, 140, 70) },
	{ Id = "Galaxy", Name = "Galaxy", Rarity = "Legendary", Main = c3(40, 30, 90), Mat = "Neon", Glow = c3(160, 120, 255) },
	{ Id = "Void", Name = "Mystical Purple Void Sword", Rarity = "Legendary", Main = c3(24, 9, 51), Mat = "Glass", Glow = c3(158, 36, 255) },
	{ Id = "Aurora", Name = "Aurora", Rarity = "Legendary", Main = c3(80, 255, 200), Mat = "Neon", Glow = c3(120, 255, 230) },
}
Config.SkinById = {}
for _, sk in ipairs(Config.Skins) do
	Config.SkinById[sk.Id] = sk
end
-- Roll costs and pity: every 10th roll is Epic or better, every 40th is Legendary.
Config.Shop = { RollCost = 400, Roll10Cost = 3600, PityEpic = 10, PityLegendary = 40 }
Config.ItemPacks = { { Qty = 1, Price = 25 }, { Qty = 5, Price = 110 }, { Qty = 20, Price = 400 } }
Config.DailyRewards = { 100, 200, 300, 500, 750, 1000, 2000 } -- day 7 also gives a free skin roll

-- ===== AVATAR =====
Config.SkinTones = { c3(255, 224, 189), c3(241, 194, 125), c3(224, 172, 105), c3(198, 134, 66), c3(141, 85, 36), c3(96, 60, 33), c3(255, 205, 170), c3(170, 190, 230) }
Config.OutfitColors = {
	{ Name = "Crimson", Color = c3(190, 50, 60) }, { Name = "Orange", Color = c3(235, 130, 50) }, { Name = "Gold", Color = c3(230, 190, 60) },
	{ Name = "Forest", Color = c3(60, 130, 80) }, { Name = "Teal", Color = c3(50, 160, 160) }, { Name = "Azure", Color = c3(60, 120, 220) },
	{ Name = "Violet", Color = c3(130, 80, 200) }, { Name = "Rose", Color = c3(230, 110, 160) }, { Name = "Snow", Color = c3(235, 238, 245) },
	{ Name = "Ash", Color = c3(130, 134, 145) }, { Name = "Coal", Color = c3(40, 42, 50) }, { Name = "Sand", Color = c3(200, 175, 130) },
}
Config.Cosmetics = {
	Hat = {
		{ Id = "TopHat", Name = "Top Hat", Price = 600, Color = c3(35, 35, 45) },
		{ Id = "WizardHat", Name = "Wizard Hat", Price = 900, Color = c3(90, 70, 190) },
		{ Id = "Horns", Name = "Demon Horns", Price = 1400, Color = c3(190, 40, 50) },
		{ Id = "Crown", Name = "Royal Crown", Price = 2500, Color = c3(255, 205, 70) },
		{ Id = "Halo", Name = "Halo", Price = 3500, Color = c3(255, 240, 160) },
	},
	Cape = {
		{ Id = "RedCape", Name = "Red Cape", Price = 500, Color = c3(180, 40, 50) },
		{ Id = "BlueCape", Name = "Blue Cape", Price = 500, Color = c3(50, 90, 190) },
		{ Id = "BlackCape", Name = "Shadow Cape", Price = 900, Color = c3(30, 28, 38) },
		{ Id = "GoldCape", Name = "Golden Cape", Price = 3000, Color = c3(235, 190, 70) },
	},
	Aura = {
		{ Id = "Nature", Name = "Nature Aura", Price = 1200, Color = c3(110, 230, 120) },
		{ Id = "Ember", Name = "Ember Aura", Price = 1800, Color = c3(255, 140, 50) },
		{ Id = "Frost", Name = "Frost Aura", Price = 1800, Color = c3(150, 220, 255) },
		{ Id = "Arcane", Name = "Arcane Aura", Price = 2400, Color = c3(190, 120, 255) },
	},
}
Config.CosmeticById = { Hat = {}, Cape = {}, Aura = {} }
for slot, list in pairs(Config.Cosmetics) do
	for _, it in ipairs(list) do
		Config.CosmeticById[slot][it.Id] = it
	end
end
Config.AvatarScale = { Min = 0.9, Max = 1.15 }

-- ===== ADMINS =====
-- The game's creator is always an admin. Add other Roblox UserIds here to give them the admin panel too.
-- (In Roblox Studio every tester is treated as an admin so you can try the panel.)
Config.AdminIds = {}

-- ===== ACCOUNT MODIFIERS (admins can set these per player; 1 = normal) =====
Config.ModDefs = {
	{ Key = "SkillCooldown", Label = "Skill cooldowns", Min = 0.1, Max = 3, Hint = "0.5 = skills recharge twice as fast" },
	{ Key = "DashCooldown", Label = "Dash cooldown", Min = 0.1, Max = 3, Hint = "0.5 = dash recharges twice as fast" },
	{ Key = "AttackSpeed", Label = "Attack speed", Min = 0.2, Max = 5, Hint = "2 = attacks twice as often" },
	{ Key = "Damage", Label = "Damage dealt", Min = 0.1, Max = 10, Hint = "2 = double damage" },
	{ Key = "Health", Label = "Max health", Min = 0.1, Max = 10, Hint = "2 = double health" },
	{ Key = "MoveSpeed", Label = "Move speed", Min = 0.5, Max = 3, Hint = "1.5 = 50% faster" },
	{ Key = "XP", Label = "XP gained", Min = 0.1, Max = 10, Hint = "2 = double XP" },
	{ Key = "Gold", Label = "Gold from enemies", Min = 0.1, Max = 10, Hint = "2 = double gold" },
}
Config.ModByKey = {}
for _, m in ipairs(Config.ModDefs) do
	Config.ModByKey[m.Key] = m
end

-- Gamepass-exclusive weapon (delivered by GamepassService, never sold in a shop)
Config.Weapons["Founder's Blade"] = { Price = 0, MinLevel = 10, Damage = 40, Range = 9, Cooldown = 0.5, Type = "Melee", Roles = ALL, DropOnly = true }

return Config
