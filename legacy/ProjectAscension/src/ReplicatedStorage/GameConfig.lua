--[[
	GameConfig (ModuleScript) -> ReplicatedStorage
	Project Ascension. All balance numbers live here, so you can tweak the game without touching the logic.
]]

local Config = {}

-- ===== LEVELS & TIERS =====
Config.MaxLevel = 100

-- Checked from highest to lowest.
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
	return math.floor(100 * level ^ 1.5) -- level 1 = 100 XP, level 2 = 282 XP, etc.
end

function Config.TierForLevel(level)
	for _, tier in ipairs(Config.Tiers) do
		if level >= tier.minLevel then
			return tier.name
		end
	end
	return "F"
end

-- ===== PLAYER BASE STATS =====
Config.BaseHealth = 100
Config.HealthPerLevel = 2 -- extra max HP per level above 1
Config.DamagePerLevel = 0.03 -- +3% damage per level above 1

-- ===== ROLES (chosen at the Trainer) =====
Config.RoleChangeCost = 200 -- the first pick is free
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

-- ===== WEAPONS (sold by the Weapon Merchant) =====
-- Type decides the attack effect: Melee, Ranged or Magic.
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

-- ===== ITEMS (sold by the Shop Keeper) =====
Config.Items = {
	Potion = { Price = 25, Heal = 50, Description = "Restores 50 health. Press H to drink." },
}

-- ===== TRAINING DUMMIES =====
Config.Dummy = {
	XP = 10, -- XP per hit
	MaxLevel = 5, -- dummies stop giving XP at this level, so nobody farms them forever
}

-- ===== ENEMIES =====
Config.SafeRadius = 45 -- enemies never spawn or chase inside this distance of the SpawnLocation
Config.LeashRadius = 70 -- enemies give up and walk home beyond this distance from their spawn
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
}
Config.EnemyDisplayNames = { Goblin = "Goblin", GoblinBrute = "Goblin Brute" }

-- ===== QUESTS (given by the Quest Giver) =====
-- Kind "hit"  : hit a training dummy (Target "Dummy")
-- Kind "kill" : kill an enemy type (Target = key from Config.Enemies)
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

return Config
