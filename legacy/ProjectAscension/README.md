# Project Ascension: Phase 2

Adds everything that was missing from Place4.rbxl: roles, gold, NPC shops and quests, combat, enemies, UI.

## Install (about 2 minutes, in Roblox Studio)

Nothing in the place file is replaced except the old `PlayerData` script. Create each item below, set its type, and paste the file contents.

| File | Studio object | Parent |
|---|---|---|
| `src/ReplicatedStorage/GameConfig.lua` | **ModuleScript** named `GameConfig` | ReplicatedStorage |
| `src/ServerScriptService/PlayerDataService.lua` | **ModuleScript** named `PlayerDataService` | ServerScriptService |
| `src/ServerScriptService/PlayerData.server.lua` | **Script** named `PlayerData` (paste over the old one) | ServerScriptService |
| `src/ServerScriptService/NPCService.server.lua` | **Script** named `NPCService` | ServerScriptService |
| `src/ServerScriptService/CombatService.server.lua` | **Script** named `CombatService` | ServerScriptService |
| `src/ServerScriptService/EnemyService.server.lua` | **Script** named `EnemyService` | ServerScriptService |
| `src/StarterPlayer/StarterPlayerScripts/ClientMain.client.lua` | **LocalScript** named `ClientMain` | StarterPlayer > StarterPlayerScripts |

Names must match exactly. Scripts find each other by name.

Rojo users: `rojo serve` with `default.project.json` does all of this for you.

Remote events are created automatically in `ReplicatedStorage/Remotes`. The `Enemies` folder is created in Workspace.

For saving to work in Studio: Game Settings > Security > turn on **Enable Studio Access to API Services**.

## What you get

- **Roles:** talk to the Trainer. The first pick is free; switching costs 200 gold. Warrior (130 HP, melee), Archer (ranged), Mage (high damage, 90 HP).
- **Combat:** click to attack. The server checks range, cooldown and damage. Weapons are role-locked and some need a minimum level.
- **Training dummies:** hit them for 10 XP each, up to level 5.
- **Enemies:** 8 Goblins and 2 Goblin Brutes spawn in the forest, chase you, hit back, drop XP and gold, and respawn. They won't spawn or chase inside the village safe radius (45 studs around the spawn).
- **Gold:** earned from kills and quests, spent at shops and on role changes.
- **Quest Giver:** 4 chained quests (Training Basics, Goblin Trouble, Brute Hunt, Forest Cleanup) with a tracker on screen.
- **Weapon Merchant:** 6 weapons across 3 roles and 2 tiers.
- **Shop Keeper:** potions (buy 1 or 5); press **H** to drink.
- **UI:** HUD with HP, XP, level, tier, role, gold; NPC windows; messages. Built entirely from code.

## Tuning

Everything numeric is in `GameConfig`: XP curve, tiers, role stats, weapon stats and prices, enemy stats and counts, quest goals and rewards.

## Known rough edges (worth checking when you first play)

- Enemies are simple part-built goblins. If they sink or float, adjust `HipHeight` in `buildEnemy` (EnemyService).
- Spawn points are picked around the middle of your Forest folder. If the forest is big or oddly shaped, change `areaRadius` in EnemyService.
- NPCs are anchored in place. `HumanoidRootPart` of each is where the Talk prompt lives.
- Attack effects are simple neon shapes. Swap them out in the `FX` table in `ClientMain`.
