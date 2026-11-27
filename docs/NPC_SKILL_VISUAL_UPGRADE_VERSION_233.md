# Realms of Ascension — NPC and Skill Appearance Upgrade

**Saved to Roblox Team Create version 233 on November 27, 2026. NOT publicly published.**

## Goal

Improve the look of original NPCs, portal guides, and class skill visual effects while preserving all original Roblox R6 NPC interactions, animations, combat damage, cooldowns, unlock logic, mastery and saved player progression.

## Upgraded original NPCs

- Ten actual character models in `Workspace.NPCs` each received a model child named `AscensionNPCVisualsV2`.
- Added **207 welded 3D detail Parts** in total: expressive eyes/irises/brows/noses, embossed cloth, collar and metal inlay, shoulder details, boots, glow core and role-specific gear. Each Part is massless, CanCollide=false, CanQuery=false and welded to existing R6 body parts.
- Role treatment: Trainer guardian crest/scabbard, Gunslinger ammunition harness, QuestGiver circlet, WeaponMerchant reinforced forge gear, ShopKeeper coin purse/merchant detailing, Wilds ranger antlers/leaves, Cave miner headlamp, Snow ice-crystal shoulders, Desert sun emblem, Volcano obsidian horns.
- Existing NPCStyler and NPCLife scripts retain responsibility for clothing, animation and ProximityPrompt interactions. New visuals are additive/idempotent and do not change NPC combat or quest reward logic.

## Upgraded portal guides

- Nine real existing 3D NPCs in `Workspace.AscensionFull3DWorld.GrandAscensionV2.PortalGuideNPCs` each received `AscensionGuideDetailsV2`.
- Added **243 anchored, noncolliding 3D detail Parts** total: facial details, jeweled foreheads, ceremonial shoulders and chestplates, gauntlets, hovering physical compass runestones and etched pedestal gems. All existing point-to-portal arm geometry and ProximityPrompts retained.
- Edit verification confirmed all 9 guide models still had their existing PortalGuidePrompt, and none of the new Parts obstruct player interactions.

## Improved class skill effects

- NEW `StarterPlayer.StarterPlayerScripts.AscensionSkillCinematicsV2` is an additive visual-only LocalScript listening to the trusted existing server-generated `ReplicatedStorage.Remotes.SkillFx` signal. Never sends gameplay remotes to the server or changes damage, rank, cooldowns, or unlocked skills.
- Warrior Self skills: glowing 3D sword-crescent segments and expanding impact runes; ground slam also crystal-burst shards.
- Archer Line skills: triple rune-colored trails and an impact crystal burst. In Low graphics quality, reduced to a single main trail.
- Mage Aim skills: target-area 3D circular rune, crystal shards, vertical strikes or stylized jagged lightning patterns.
- Buff: rising physical rune rings and temporary character Highlight.
- Impact uses short-lived particle sparkles and debris-cleaned 3D geometry. Graphics quality and distance culling limit effects; quality Low uses fewer segments and particles, distance cutoff 220 studs. Each effect cleans up in 1.0-1.8 seconds; at most 12 simultaneous effect models.

## Studio tests

- In protected Play with workspace.NoSave=true, NPC visual forge service started, all 10 original R6 NPC models remained fully Styled and had their V2 enhancements; 207 details verified live.
- Skill cinematic LocalScript started with its local Workspace effect folder and no game-script startup exceptions. An initial live FX probe could not catch short-lived effects and was not accepted as evidence; diagnostic counters were added and Play restarted.
- With direct protected server-to-client `SkillFx:FireClient` visual-only messages, **4/4 skill archetypes** (Cleave, Power Shot, Lightning Storm, Berserk) arrived client-side, rendered 4 effect models and generated **121 3D FX Parts**. The diagnostic properties are EventsReceived, CastsRendered, VisualPartsCreated, LastSkillName, LastFXQuality on the local effect folder.
- With the local PerformanceMode temporarily changed from Auto to Low, a fifth skill event rendered in quality=0; cumulative 135 effect Parts. Local PerformanceMode restored to Auto before exiting.
- The Roblox CoreGui exhibited unrelated CorePackages script-timeout warnings during Studio Play startup, but newly added NPC and Skill scripts logged ready and their tested features ran. Mobile device framerate and multiplayer remain unverified.
- After Play stopped, nine guide models received the new 243 anchored detail Parts and the runtime NPC service was updated to handle future guide regeneration. These additions passed complete Edit-mode model/geometry/prompt checks, but were not separately play-tested after the final change.
- Final Edit integrity: original NPCs 10, portal guides 9, total new details 450, all additions nonblocking and idempotent; NoSave=nil; original floating village remains active.

## Roblox Studio implementation

- `ServerStorage/AscensionNPCVisualForgeV2` — safe, repeatable original NPC visual builder.
- `ServerStorage/AscensionGuideVisualForgeV2` — safe, repeatable portal guide detail builder.
- `ServerScriptService/AscensionNPCVisualForgeService` — automatic styling for existing/new NPCs and newly regenerated portal guides.
- `StarterPlayer/StarterPlayerScripts/AscensionSkillCinematicsV2` — new 3D cinematic skill VFX; original ClientMain skill logic unchanged.
- Original models include submodels `AscensionNPCVisualsV2` and `AscensionGuideDetailsV2`. To roll back just appearance, remove the two new model groups and these four new scripts/modules. No edits to original NPCStyler, NPCLife, CombatService, PlayerDataService, GameConfig, or player inventories were made.

**Cloud Save:** `{location:"TeamCreate", status:"Saved", version:233}`. **Not published to players.**
