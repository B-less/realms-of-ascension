# Ascension Village — Floating Archipelago Rebuild (V226)

**Saved to Roblox Team Create, place version 226 — November 27, 2026. Not publicly published.**

## Reference

Rebuilt from the user-provided visual showing a bright floating fantasy hub: central castle and open-air bazaar, satellite futuristic city, jungle ruins, tropical island, volcanic island, bridges, waterfalls and a turquoise sky. Actual assets are independent original Roblox Part geometry, not an identical copy of the image's models/textures.

## Built 3D structures

- New `Workspace/AscensionRedesign/AscensionVillage/ReferenceArchipelagoV1`: 1,889 initial physical parts, plus 48 rounded island refinements, plus 42 shop / stair refinements = **1,979 new 3D Parts**.
- Six connected landmasses: original central village island, neon-tech city island on the left (X=-190), tropical ruin island on the right (X=190), a royal castle terrace at Z=-185, a jungle island near (-220,-215), and a volcanic island near (220,-215).
- Stone castle: corner towers and red conical roofs, keep, courtyard, battlements, royal banners and stone entry arches.
- Bright open-air market: six new striped 3D shop awnings, goods displays, cobblestone paths, lanterns, trees, flowers. Polished all three original shop exteriors with pitched colored roofs, windows and doors. Existing CentralPlaza lightened to pale cobblestone.
- Cyan glass skyscrapers and light strips, ruin arch and tropical palms, rich green jungle, physical basalt volcano and glowing lava streams.
- Physical solid timber bridges from the central hub to cyber city, ruins, royal castle, jungle and volcano, with rails. Original connected island objects were moved intact.
- Multiple waterfall streams, 3D glowing stones and foliage. Client-only `StarterPlayer/StarterPlayerScripts/AscensionFloatingVillageVisuals` makes waterfall droplets move and enables saturation/color grading only while the player is in the floating-village area.
- Elevation shift: village platform and original interactables moved upward **120 studs**. An 80-step walkable descent, plus three additional end-landing slabs, links back to the ground-level Grand Ascension region. The main circle and two side islands were resurfaced with actual rounded green stone platforms; eight original rectangular foundation parts kept hidden as collision safety underlay.

## Original game content preserved

167 existing objects moved, without replacing their instances: 135 older Village decoration objects, 3 Village shop and quest building parts, 5 local realm portals, 15 matching local portal decor pieces, 4 village SpawnLocation instances, and 5 village NPC models. One original decorative house at the rear castle site moved to the forest island. Remote return portals and non-village world structures not moved.

Exact full original clone archive: `ServerStorage/OldScripts_Backup/AscensionVillageBeforeFloatingRebuild_20261127` with six grouping folders. Pre-migration CFrames/Pivots recorded on original objects. To restore, remove new ReferenceArchipelagoV1 scenery and restore archived original objects or CFrames with a tested rollback script; never delete archive before confirming restoration. All persisted PlayerDataService, RealmSpawnService, PortalService and NPCService scripts remain unchanged.

## Protected verification

- Studio protected Play tested with `workspace.NoSave=true`. Player appeared in the elevated village around Y=127; local village color grade enabled. Game server and all major legacy systems booted without new Lua startup errors.
- **Physical portal round-trip passed:** Using relocated `Workspace.Portals.Portal_Wilds`, server moved the test player into the Wilds near (5987,46,5981); activating `Workspace.Portals.Portal_Village_Wilds` returned the player to the elevated village near (0,124.5,-72).
- Edit integrity: all 4 village spawns elevated, all 5 local realm portal parts elevated, 5 original NPCs elevated, 80 descent steps, 135 original village decoration copies in archive, full scene 1,979 parts, idempotent scene builder. Play stopped, `NoSave=nil` before saving.
- Roblox Studio saved to **TeamCreate Version 226** (status Saved). **Not Published**.
- Limitations: visual recreation uses procedural 3D Parts rather than identical source art. The old ground-level landscape remains beneath the floating village. Physical mobile/controller performance, full walking traversal of every bridge/stair, multiplayer, and post-rejoin persisted data require additional validation before a public release.

## File locations

- Rebuild scenery: `Workspace/AscensionRedesign/AscensionVillage/ReferenceArchipelagoV1`
- Reusable builder: `ServerStorage/AscensionVillageReferenceBuilder`
- Runtime local visuals: `StarterPlayer/StarterPlayerScripts/AscensionFloatingVillageVisuals`
- Backup: `ServerStorage/OldScripts_Backup/AscensionVillageBeforeFloatingRebuild_20261127`
- Aerial screenshot of the actual Studio village after rebuilding: `C:\Users\BBF\Desktop\Roblox\mcp-bridge\out\captures\1795740973751-15712-screen_capture-0.jpg`
