# ASCENSION VILLAGE — COMPLETE REPLACEMENT V229

**Saved successfully to Roblox Team Create, version 229, November 27, 2026.** This is a Save Place cloud revision, NOT a public Publish.

## Goal fulfilled

The owner requested destruction of the old Ascension Village and installation of the new colorful floating-island image-referenced design **as Ascension Village itself**. The previous project only elevated the old village and added scenery. This revision completely replaces the active old village folder and ground footprint, rather than leaving both active.

## New canonical layout

`Workspace > AscensionRedesign > AscensionVillage > ReferenceArchipelagoV1`

The canonical `AscensionVillage` folder itself is a **new instance**. Its only child is the new floating-world construction. It has **2,044 new physical 3D Parts** and seven connected floating islands, including the original six themed areas plus a new dedicated Sword Gallery island and bridge.

Visual design: bright green floating stone platforms, castle and red turrets, striped market stalls and new complete shop architecture, blue neon skyscrapers, tropical ruins, a forest/jungle, erupting volcano, animated waterfalls, wooden bridges, and a stepped route to Grand Ascension.

## Destruction of the obsolete playable village

- Destroyed 135 original old village decor objects and the original canonical village folder.
- Destroyed the old `Workspace.Village` shop folder with its 3 old rectangular shop block Parts, replacing them with new 3D shop walls/interiors.
- Removed 34 original lower-elevation Forest tree models (new jungle scenery stays); retained an empty `Workspace.Forest` folder because the enemy service uses it.
- Removed all old ground-level Citadel decorations, archway, and walls (156 former children). Kept the functional nine-sword model at the same path under `AscensionFull3DWorld.AscensionCitadel` but moved it to the new physical Sword Gallery island centered near (0,130,-342).
- Removed legacy ground terrain in a 560 x 180 x 420 stud volume under the village (x±280, y=-110..70, z=-290..130). Verified no Terrain hit in 7 samples. The rest of the world and Grand Ascension V2 remain intact.
- Stored exact pre-removal originals and a TerrainRegion backup in ServerStorage, not in active Workspace.

## Gameplay entities retained and relocated

- All 5 functioning village realm portals and their 15 decoration parts moved to their respective themed locations: Wilds (-194,131,-190), Snow (-164,131.58,27), Cave (203,131.5,34), Desert (82,129,-3), Volcano (237,131,-268). PortalService and destination attributes remain unchanged.
- All 5 village NPCs retained as working original model instances (QuestGiver, WeaponMerchant, ShopKeeper, Trainer, Gunslinger) and moved to new shop/training positions. The other 5 realm quest NPCs were untouched.
- All 4 live world Codex/Quest/Forge/Chronicle interaction stations preserved and moved near the new central village.
- Four village spawn pads retained from the prior move; the central Workspace.SpawnLocation moved up into the floating design.
- All four TrainingGrounds items relocated onto the new village.
- The original Slime model relocated to forest island; EnemyService default monster region updated to the new jungle with collision-respecting floor raycast. Original EnemyService saved in backups.

## Protected testing

In Roblox Studio Play with NoSave=true, game startup succeeded and the player spawned at the new floating village near (0,124.5,72). Existing main RPG services started without new script errors. The new scene's local visual effect became active. Client-only teleport test attempts were inconclusive because the engine corrected non-authoritative character positioning. Retested using the server to place the character near physical prompts:

- **Wilds portal entry passed**: activated real prompt on the relocated jungle island gate; arrived in Wilds near (6058,33,6025).
- **Wilds portal return passed**: activated Wilds return gate; returned to the new floating village near (0,125.2,-72).
- **Relocated Celestial Codex passed**: real physical prompt triggered and CodexOpen=true.

Protected Play was stopped. Workspace NoSave was cleared (nil). No temporary QA scripts were added.

## Roblox Studio backup and rebuild resources

- Full rollback folder: `ServerStorage/OldScripts_Backup/AscensionVillageBeforeCompleteReplacement_20261127` — includes original models, NPC-adjacent objects and `ArchivedLegacyVillageTerrainRegion`.
- Enemy service source rollback: `ServerStorage/OldScripts_Backup/EnemyService_PreFloatingVillageReplacement_20261127`.
- Earlier archive before original 120-stud elevation: `ServerStorage/OldScripts_Backup/AscensionVillageBeforeFloatingRebuild_20261127`.
- Original new-world generator: `ServerStorage/AscensionVillageReferenceBuilder`.
- Visual controller: `StarterPlayer/StarterPlayerScripts/AscensionFloatingVillageVisuals`.

## Release caveats

This is a procedural 3D reconstruction based on the reference composition, not pixel-identical imported art. All five realm portal objects and destinations were structurally verified, but only Wilds was end-to-end tested after this replacement. Other portaled regions, mobile/controller performance, complete bridge walking, multiplayer, and save/rejoin need additional device acceptance. Backups remain in ServerStorage and can raise place file size; delete only if sure they are no longer needed. Saved V229, not published.
