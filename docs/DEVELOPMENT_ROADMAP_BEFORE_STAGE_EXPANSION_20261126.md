# Realms of Ascension â€” Development Roadmap
Last updated: 2026-11-26 (Ghana / UTC)
Place ID: 95987416412462 | Universe ID: 10778918237
Owner-approved scope: stages 1â€“35. Approval of scope is not approval to publish/save or create paid passes.

## Tracking rules
- [x] Verified acceptance criteria; [~] implemented or partially verified; [ ] outstanding; [!] blocked.
- Update this file after every development session: status, actual changes, test evidence, remaining defects, next action.
- Never treat a proposal, tool submission, or passing isolated test as a completed live feature.
- Read current live scripts before editing; back up modified scripts in ServerStorage.OldScripts_Backup; use targeted edits.
- Do not overwrite concurrent edits. List Studio instances before changes; use Edit mode.
- Use protected playtests (NoSave), restore prior flag and remove temporary objects afterward.
- No save/publish without explicit owner approval. No paid pass creation or real purchase without explicit approval.
- Server-authoritative combat, currency, inventory and permissions; validate remote inputs and rate-limit.
- Preserve existing player data, weapon IDs, stats, and compatibility. Test desktop, mobile and multiplayer.
- Screenshot bridge: mcp-bridge/out/captures; bridge logs: mcp-bridge/*.txt and out/.
- Separate implemented, verified, and released status. No overall completion percentage until acceptance criteria are agreed.

## Current state / immediate priorities
- [~] Stage 3: 12 ClientMain edits + 6 AscensionResponsiveUI edits confirmed. Live test discovered 17 managed navigation buttons; no runtime errors observed in console.
- [!] Screenshot shows new right-side navigation and upper-right map, but Daily Reward obscures the center; minimap/nav overlap remains. Inspect after dismissing modal, fix safe-area offsets, sidebar spacing and scaling, verify multiple viewport sizes.
- [~] Stage 4: procedural R15 running implemented; movement, attack event, sprint, emote state, guard, parry service and respawn tested. Clear visual gait, actual mount and multiplayer remain.
- [~] Stage 5: nine sword builders and WeaponService integration implemented. Geometry 9/9; skin combinations 108/108; 12 replicated previews; combat event passed. Individual rendered screenshots, multiplayer, part-count optimization outstanding.
- [~] Stage 10: six passes exist; VIP ID 2098967769 in live audit; other five IDs zero. Verify current config before editing. No real purchases performed.
- Last protected layout test stopped; NoSave restored to nil. New changes not explicitly saved/published by assistant.

## Master roadmap
| Stage | Feature | Status | Remaining acceptance criteria |
|---:|---|---|---|
| 1 | Shared UI design system | Implemented | Regression across screens; consistent tokens, focus, contrast |
| 2 | Social and gameplay interfaces | Implemented | Party/guild/trade/emote/evolution/event flows, mobile and multiplayer regression |
| 3 | ClientMain redesign | Partial | Compact modal stacking and Daily Gift launcher tested; real button input and full safe-area captures pending |
| 4 | Heroic running animation | Partial | Clear walk/run/sprint captures, smooth transitions, mount, combat/emote handover, respawn, remote replication |
| 5 | Sword redesign | Partial | Individual screenshots of nine swords; skins, welds, combat, multiplayer and performance |
| 6 | Inventory and equipment | Existing foundation / upgrade pending | Filters, comparisons, rarity, 3D preview, server-validated equip |
| 7 | Character progression | Existing foundation / upgrade pending | Skill trees, quests, realm and role progression; persistence and balance |
| 8 | Advanced visual effects | Existing foundation / upgrade pending | Elemental/combat feedback, environmental polish, quality tiers |
| 9 | Cross-platform optimization | Partial | 360px journal layout test and iPhone simulator modal tests passed; actual touch/controller/FPS pending |
| 10 | Gamepass verification | Existing foundation / verification pending | Studio toggles, perk caps, VIP tags, one-time grants, real IDs/purchases only with approval |
| 11 | Security and regression | Existing foundation / verification pending | Remote validation, data integrity, rate limits, exploit-resistant rewards, multiplayer, release checklist |
| 12 | Advanced combat | Planned | Combos, charged attacks, perfect dodge, posture/stagger, aerial attacks, weapon-specific animations |
| 13 | Character evolution | Planned expansion | Fâ€“EX ranks, awakening transformations, gated unlocks; thresholds subject to balance and existing config |
| 14 | Role branching / hidden classes | Planned | Warrior/Archer/Mage branches, secret classes, quests and boss unlocks |
| 15 | Dynamic open world | Partial | Day/night + rotating weather implemented; hazards, encounters, realm bosses and visual weather cycles unverified |
| 16 | Intelligent NPCs | Planned | Routines, dialogue, factions, reinforcement/retreat AI, bounded server workload |
| 17 | Legendary weapon progression | Partial | Server-validated NPC-kill mastery and journal; live earned rank, reforging, sockets and soulbinding pending |
| 18 | Elemental combat | Planned | Fire, Water, Ice, Lightning, Earth, Wind, Light, Darkness, Void; reactions and resistances |
| 19 | Mount evolution | Planned expansion | Flying mounts, abilities, racing, safe dismount and progression |
| 20 | Pet intelligence | Planned expansion | Pet abilities, behavior, evolution and ownership checks |
| 21 | Guild kingdoms | Planned expansion | Bases, territory, guild wars and permission checks |
| 22 | PvP arenas | Planned | Duels, ranked matches, tournaments, anti-abuse and reward limits |
| 23 | Crafting | Partial | Gather nodes and 3 potion recipes verified; smithing, alchemy trees and resource balancing pending |
| 24 | Player economy | Planned expansion | Auction house, market prices, trade history, anti-duplication |
| 25 | Procedural dungeons | Planned expansion | Seeded rooms, traps, enemies, rewards, deterministic tests |
| 26 | Raids | Planned | Cooperative mechanics, boss phases, group rewards and reconnect handling |
| 27 | Housing | Planned | Personal homes, estates, placement rules and persistence |
| 28 | Reputation | Partial | Wardens/Foragers/Archivists built; Foragers tested; thresholds, alliances and unique rewards pending |
| 29 | Story campaign | Partial | Three linear chapters; chapter 1 server-verified; branching and cinematics pending |
| 30 | Achievements | Partial | Five server-validated milestones; First Lesson and Apprentice verified; titles and comprehensive medals pending |
| 31 | Seasons | Partial | Three UTC daily contracts and two reward paths verified; annual schedule and seasonal campaigns pending |
| 32 | Cinematic engine | Planned | Boss introductions, awakening scenes, skip and accessibility options |
| 33 | Audio overhaul | Planned expansion | Adaptive music, ambient audio, transitions, volume controls |
| 34 | Intelligent game director | Planned | Bounded adaptive encounters based on progression, fairness and reproducible rules |
| 35 | Developer command center | Planned | Authorized diagnostics, balancing, test tools, monitoring and audit logs |

## Signature systems (cross-stage)
- Ascension Awakening: 13/14/32
- Reality Rifts: 15/25/31
- World Calamities: 15/26/34
- Living Skill Tree: 7/13/14
- Soulbound Weapons: 17/18

## Evidence and change log
### 2026-11-26 â€” Baseline and UI integration
- SwordVisuals ModuleScript: nine designs. WeaponService targeted edits: four. Backups: ClientMain_PreSwordRun, WeaponService_PreSwordRun.
- Layout backups: ClientMain_PreApprovedLayout, AscensionResponsiveUI_PreApprovedLayout.
- ClientMain approved layout: 12 edits. Responsive manager: 6 edits. Evidence: approved-client-layout.txt, approved-responsive-edit.txt.
- Live layout test: approved-layout-live.txt; 17 managed buttons; no observed console errors; playtest stopped and temporary flag restored.
- Screenshot inspected: mcp-bridge/out/captures/1795703379284-16028-screen_capture-3-0.jpg. Daily Reward covers central UI; navigation appears at right, minimap appears at top right but overlaps navigation. Not approved as final.
- Live geometry readout: HUD (14,6), minimap (827,-44), quests (14,128), skill bar (320,322); negative minimap Y and navigation positioning require correction.
- Sword evidence: sword-geometry-test.txt, sword-skin-test.txt, sword-runtime-test.txt. Tests passed 9 geometry, 108 skin variants, 12 preview models, equipped combat event.
- Animation evidence: heroic-run-test.txt, heroic-combat-test.txt, heroic-state-test.txt, heroic-guard-test.txt, heroic-protected-test.txt. Mount test setup failed; visual gait not approved.
- Bridge captures native screenshots in JPEG/PNG/WebP; single and batch verified. Video workflow not verified.
- Read GAMEPASS_HANDOFF.md; live configuration supersedes old ID status.
- No save/publish performed. No paid pass creation.

## Next session checklist
- [ ] List current Studio instance and verify live source matches latest edits.
- [ ] Fix Stage 3 safe-area and map/sidebar layout, then capture without Daily Reward overlay.
- [ ] Verify menu callbacks, desktop/mobile sizes, skills/stamina/guard, quests, world events.
- [ ] Capture each of the nine sword models and inspect visually.
- [ ] Complete mount and gait verification without altering persistent data.
- [ ] Verify gamepass Studio toggles and security; no real purchase without permission.
- [ ] Implement next expansion feature in small independently tested increments.
- [ ] Update this roadmap with evidence, changed scripts and remaining blockers.

### 2026-11-26 â€” Stage 5 elemental reference rebuild and FX
- Owner supplied authoritative sword artwork (chat image, shared link https://chatgpt.com/s/i_6b084405ff5c8191880fbdc8aef5f64c). Five visual families: Inferno, Radiant, Abyssal, Nature, Frost. Use artwork for visual comparison; procedural interpretation is not an exact verified match.
- SwordVisuals backup SwordVisuals_PreElementalReference; 9 targeted edits confirmed. Fresh cloned module tests avoid stale require cache. Geometry, grip, blade extent, collision and trail tests passed 9/9; six swords have elemental ribbon, seven have core gems; 25â€“87 parts per model. Evidence: reference-fresh-geometry.txt.
- Created ElementalSwordFX LocalScript: distance-capped shimmer, core/pommel pulse, lighting, low-tier throttling, character/weapon tracking. Source confirmed; live behavior still to test.
- Next: protected playtest, animated high-tier equipped sword verification, individual visual screenshots, fresh skin tests, performance and multiplayer. Mastery, awakening and element-specific attacks remain pending. No save/publish.

### 2026-11-26 â€” Stage 5 corrective all-tier geometry
- User rejected basic-looking equipped sword screenshot. Live audit found plain guard and no crown/core/ribbon; starter designs had intentionally been plain. Changed both starter profiles to ornamental styles, enlarged gemstone cores, added swept engraved horns, thickened blades and widened 32-segment ribbons; native elemental glow retained under skins. Backup SwordVisuals_PreAllTierOrnaments; 15 edits confirmed.
- Fresh tests passed 18/18 (nine base and nine sample-skinned models), core/horn and safe part flags, unchanged handle. Part counts 79â€“125; performance budget needs review. Evidence sword-all-tier-test.txt.
- Protected live test: equipped Wooden Sword had 79 parts, CoreGem and SweptHorn; ElementalSwordFXReady=true. Console showed successful startup, no errors observed. Screenshot 1795707398827-21188-screen_capture-3-0.jpg was obscured by Daily Reward; visual acceptance NOT established. Test stopped and NoSave restored. Evidence sword-all-tier-live.txt.
- Stage 5 remains partial: nine unobstructed individual screenshots, close reference comparison, all actual skins, high-tier animation, multiplayer and performance tests. No save/publish performed.

### 2026-11-26 â€” Stage 5 custom 3D master assets
- Generated five custom continuous 3D mesh masters from approved reference: Inferno, Radiant, Abyssal, Nature, Frost. Exported GLB plus OBJ/MTL, source generator, rendered preview, stats and import instructions in Realms_of_Ascension_5_3D_Swords.zip (delivered in ChatGPT; not copied to PC).
- All five GLB reimports validated geometry/material counts and finite vertices. Master triangle counts 19,020â€“23,156; seven material groups each. Preview inspected; closer curved silhouettes and broad energy ribbons, but not an exact replica.
- Pending: import meshes into Studio, scale/align to existing Handle, adapt SwordVisuals and ElementalSwordFX, produce low-poly LODs, nine variants, visual/equip/skin/multiplayer tests. No Roblox upload or save performed. Stage 5 remains partial.

## 2026-11-26 â€” Cinematic in-hand sword inspection (verified, unsaved Studio edits)
- Replaced the giant rotating cloned-weapon ViewportFrame with a timed real in-hand sword inspection invoked by T / ButtonR3 / mobile Inspect control. Keeps the equipped HeldWeapon and all five authentic mesh-family assets intact.
- Live R15 rig uses AnimationConstraint rather than Motor6D. Updated procedural shoulder, elbow, wrist, waist and neck pose layering to use Transform during RunService.PreSimulation; backward-compatible with Motor6D. No C0/rig attachments are edited.
- Normal inspection: 4.5s; every fifth inspection: 6.7s Ascended Weapon Awakening. Family-specific movement profiles (Inferno/Radiant/Abyssal/Nature/Frost), wrist flip, torso/arm choreography, dynamic front-facing camera, elemental lights, particles, blade orbs and rare-stage pulses.
- Cinematic temporarily hides other ScreenGui panels (including overlapping Daily Reward/Admin windows) and restores prior enabled GUIs afterward. Minimal title and cancel hint. Movement, attack, dash, block, special keys, death, respawn and unequip interrupt; cleanup restores camera type/subject/FOV, HUD and temporary visual instances.
- PROTECTED LIVE TESTS PASSED: T event enabled WeaponInspection GUI; camera switched to Scriptable; right shoulder AnimationConstraint.Transform nonidentity; old ViewportFrame absent; nature sword clearly lifted in hand; fifth Ascended inspection visibly played; regular and rare inspection cleanup returned CameraType.Custom, restored 16 other ScreenGuis and removed LocalInspectionFX; W movement cancelled correctly; no combat/inspection Lua error in console.
- Screenshots on development PC: mcp-bridge/out/captures/1795714412220-17832-screen_capture-1-0.jpg (regular Nature inspection), 1795714582772-19792-screen_capture-1-0.jpg (Ascended raised sword).
- Source: StarterPlayer.StarterPlayerScripts.LivingWeaponFX. Final text separator repaired. Temporary workspace.NoSave=true from protected test was restored to nil in Edit mode. PLACE WAS NOT SAVED/PUBLISHED.
- STILL UNVERIFIED: full in-game visual inspection of other four weapon families, mobile/console inspection controls, multiplayer visibility of locally applied procedural joint poses, custom published R15 animation assets and performance under several players inspecting simultaneously.


## 2026-11-26 â€” Seven uploaded sword references / weapon trail & equip animation upgrade (unsaved Studio edits)
- Sources: seven user-uploaded PNG reference illustrations (Azure Crystal Fantasy Sword; Crimson Vein Shadowblade; Emerald Crystal Shardblade; Mystical Purple Void Sword; Faceted Darksteel Fantasy Sword; Mossbound Forest Sword; Rusted Low-Poly Fantasy Sword) and user's Realm Of Mayhem R15 combat-system text. These are 2D concept references, not direct meshes or animation assets.
- Integrated seven existing server-validated cosmetic skin IDs without adding prices, modifying rarities, changing ownership rules, adding a paid pass, or replacing any weapon statistics:
  - Azure -> Azure Crystal Sword (Frost mesh, cyan crystalline facets)
  - Crimson -> Crimson Vein Shadowblade (Inferno mesh, glowing red veins)
  - Emerald -> Emerald Crystal Shardblade (Frost mesh with emerald material and spurs)
  - Void -> Mystical Purple Void Sword (Abyssal mesh, dark-purple void facets)
  - Ash -> Faceted Darksteel (Radiant mesh with darksteel inlays)
  - Moss -> Mossbound Forest (Nature mesh with wood/green vines/leaves)
  - Rust -> Rusted Low-Poly Sword (Radiant mesh with oxide facet geometry)
- Source changes confirmed: ReplicatedStorage.GameConfig (seven display names/palette adjustments), ReplicatedStorage.SwordVisuals (7 reference profiles, visual mesh selection by skin, 6-9 noncolliding decorative parts per reference, effect color attributes and separate gameplay-family attribute), ServerScriptService.WeaponService (skin ID into the sword visual builder and preview builder), ServerScriptService.CombatService (server ultimate uses SwordCombatFamily, not cosmetic SwordMeshFamily), StarterPlayerScripts.LivingWeaponFX (visual colors from SwordEffectColor), StarterPlayerScripts.ElementalSwordFX (procedural equip glow fragments, local R15 AnimationConstraint/Motor6D attack/equip poses, and server-confirmed SwingTrail activation on AttackFx).
- Safeguard: cosmetics can change the visible SwordMeshFamily and particle palette but cannot change SwordCombatFamily used for ultimate damage mechanics; original weapon IDs and progression preserved. Existing bows/staves still use their original builders; extra cosmetic skinId argument is ignored there.
- Backups in ServerStorage.OldScripts_Backup: GameConfig_PreSevenReferenceSkins, SwordVisuals_PreSevenReferenceSkins, WeaponService_PreSevenReferenceSkins, CombatService_PreSevenReferenceSkins, LivingWeaponFX_PreSevenReferenceSkins, ElementalSwordFX_PreSevenReferenceSkins.
- FRESH EDIT TESTS PASSED: seven reference skin models 7/7, default sword regression 1/1; each 7 imported MeshParts + 6-9 added decals/facets/leaf pieces; total part counts 14-17, all massless/noncollidable/nonquery/nontouch and Offset CFrames present. Original Radiant SwordCombatFamily kept while all seven skin visuals vary.
- PROTECTED LIVE TEST PASSED: all seven SkinPreviews/Melee instances built with correct skin and expected visual family; equipped starting Wooden Sword retains Nature combat family and working trail; client attributes ElementalSwordFXReady, LivingWeaponFXReady, SwordCombatCinematicsReady true; equip VFX count incremented on character equipment. Native M1 user-input playtest triggered server LastComboStep=1 and local SwingTrail.Lifetime shifted from .28 to .16; SwordSwingVisualCount registered and subsequent five-click testing registered additional event counts. Console reported no new Lua exceptions in the altered scripts, but a testing/UI focus warning from an invalid GuiService.SelectedObject was observed.
- NOT YET VERIFIED: each of the seven skins visibly worn by a character, close visual match of silhouettes to individual references, actual photographed swing-trail frames, 5th-hit Finisher animation, mobile/controller performance, multi-player visibility of local procedural poses, or custom published animation IDs. An attempt to access admin All-skins grant testing was blocked; not bypassed. Source sketches are approximate cosmetic geometry over five existing imported 3D families, NOT seven exact independent custom mesh uploads.
- Temporary Edit-mode 3D gallery removed (14 test objects), fresh ModuleScript test clones removed. Protected Play ended and workspace.NoSave restored to nil; Studio Device Simulator default. No Studio place save or publish and no new permanent Roblox assets or paid passes.
- Next Stage 5: capture each skin fully equipped using normal acquisition in protected testing, produce optimized custom 3D master meshes if separately authorized, inspect finisher/attack overlays, record FPS/mobile/multiplayer budget, and revisit Stage 3 modal-layer issue (latest submitted edit never confirmed).


## 2026-11-26 â€” Void swordsman reference motion & purple blade effects (unsaved Studio edits)
- Inputs: user-provided 6-frame Neon Void Swordsman Run Cycle GIF (120 ms/frame), five pose/reference PNGs showing a crouched black-clad Roblox swordfighter, extended black-and-violet blade, turbulent purple energy, and wooden katana stance. These are visual references, not importable R15 animation assets or 3D avatar accessories.
- Actual game changes: StarterPlayer.StarterPlayerScripts.ClientMain and StarterPlayer.StarterPlayerScripts.ElementalSwordFX. Preserved pre-change backup copies in ServerStorage.OldScripts_Backup: ClientMain_PreVoidAnimeReferenceMotion, ElementalSwordFX_PreVoidAnimeReferenceMotion. No new remote, server damage method, player-data write, marketplace item or asset upload was introduced.
- ClientMain: Added distinct R15 animation frame sequences ANIMS.VoidMelee, VoidMelee2 and VoidFinisher (low heavy windup, backhand slash, plunging finisher). Wooden starter sword now selects ANIMS.WoodMelee and ANIMS.WoodFinisher for grounded two-hand katana-style moves. Server-confirmed AttackFx dispatch now chooses based on actual equipped HeldWeapon SwordReferenceSkin and SwordCombatFamily; uses same server-authenticated combat and existing cooldowns.
- ClientMain: Added STANCE.VoidReference and STANCE.WoodenReference plus STANCE.VoidRunner; Void cosmetics and unskinned Abyssal swords run in a low six-phase-like alternating-leg stance, torso leaned forward, off-hand pumping and sword-hand trailing. Does not alter velocity, locomotion authority, or body collision. Existing heroic running still handles other swords. VoidSwordRunActive local attribute indicates activation. Runner root transform resets when style ends.
- ClientMain: Removed duplicate melee swingTrail disable timer in its AttackFx listener to avoid cutting off the server-confirmed trail already owned by ElementalSwordFX; ranged and magic trail logic left unchanged.
- ElementalSwordFX: Local-only registered FX for Void cosmetic/Abyssal blade: 3 budgeted ParticleEmitters (black smoke, purple flame, neon violet sparks), PointLight, translucent blade-ghost afterimages while sprinting and noncolliding temporary purple impact shards. For Wooden Sword added splinter-like local debris on confirmed attacks, with no permanent parts. Distance/performance guards limit effects: only nearby swords, <=6 tracked players, Low tier limits emissions and disables distant remote effects and afterimages. Debris/Tween handles cleanup.
- FIXED IMPORTANT BUILD BLOCKER: First protected startup reported 'ClientMain: Out of local registers when trying to allocate show: exceeded limit 200' after new animation scope was added. Changed the four newly added top-level local symbols into fields of the existing STANCE table to reduce Luau local register pressure. Second protected Play compile succeeded; MainGUI returned and no new client script compilation errors were observed.
- VERIFIED: Protected Play had NoSave=true throughout; ClientMain GUI present, ReferenceBladeFXReady=true, SwordCombatCinematicsReady=true. Native left-click with Wooden Sword registered server combo=1, SwordSwingVisualCount and ReferenceBladeImpactCount incremented, idle SwingTrail lifetime changed to active .16s. Additional click sequence incremented effect counts to 11, and after .87 seconds temporary WoodenKatanaChip/VoidShatter/Afterimage parts were zero. Runtime Output after compiler fix had only system/service ready logs, no new Lua exceptions. Screenshot from test was mostly obstructed by environment, not valid visual sign-off.
- NOT VERIFIED: visually inspecting the actual equipped Void skin + six-frame run on a Void-equipped player; cinematic fifth-hit finisher appearance, smoke texture rendering on client, black clothing/hair/accessories (not applied), multiplayer movement replication visibility, low-end/mobile FPS. No exact avatar outfit or animation asset created from reference images; poses are procedural.
- State after test: Game Stopped, Studio Edit mode, workspace.NoSave restored nil, Device Simulator default. Source changed in live edit session, no place Save/Publish. Continue by testing a normally owned/equipped Void sword and recording footage, then check performance and fifth-hit actual animation.


## 2026-11-26 - Five-hit visual practice combo / verified server combo safety
- Continued development from the Void sword and R15 sword-combat roadmap. Existing training grounds contain three real TrainingDummy parts, and server findTarget already accepts these parts within reach with line-of-sight. No new NPCs, dummy fixtures, accounts, skins, or privileged grants were created.
- ServerScriptService.CombatService modified: the five-step MELEE animation sequence (Melee, Melee2, Melee, Melee, Finisher) now progresses on both hits and whiffs, still respecting existing attack cooldown, combo timeout, security rate limiting, player roles, range, and server-authoritative damage.
- Important anti-exploit separation: each combo maintains a visual step (c.n) and a separate confirmed-hit streak (c.hits). Whiffs immediately reset c.hits to zero, do no damage, give no hit rewards or XP, and cannot build a high-damage finisher. The original multipliers 1,1.25,1.5,1.875,2.75 apply according to c.hits only when an actual target is found. Extra finisher stun (.65s) and NPC knockback (42) now require all five confirmed consecutive hits; visual-only finishers do not receive these hit-only benefits.
- Local/replicated telemetry for test auditing: player.LastComboStep (already existing) plus new player.LastComboHitStreak (confirmed server target hits).
- BACKUP: ServerStorage.OldScripts_Backup.CombatService_PrePracticeComboFix (disabled clone). No GameConfig, PlayerDataService, datastore, economy, client ownership, or weapon mesh changes in this update.
- PROTECTED LIVE VERIFICATION 1: from fresh spawn, server received five regular attack requests against EXISTING TrainingGrounds.TrainingDummy2. It returned exact steps 1,2,3,4,5 and FX Melee,Melee2,Melee,Melee,Finisher, with confirmed hit streak 1,2,3,4,5; the character survived the fifth strike. No test-only server damage bypass.
- PROTECTED LIVE VERIFICATION 2: after normal movement away from dummies, an independent mixed miss/hit sequence registered visual steps 1,2,3,4,5 while confirmed hits progressed 0,1,0,1,2 and server LastAttackHadTarget toggled false/true appropriately; fifth swing emitted Finisher FX without qualifying for the five-hit damage/stun/knockback bonuses. This is direct evidence that missed swings do not charge up damage multipliers.
- Earlier manual approach tests were interrupted by nearby hostile NPC damage and player death. Raycast and code inspection confirmed the original real training dummy detection was correct; did not change its targeting path.
- Final runtime console: standard service READY messages only, no new CombatService/ClientMain Lua errors. Play stopped. workspace.NoSave restored to nil; Studio Device Simulator default; current Studio in Edit. Unsaved/unpublished project edits; NO place save or cloud publish.
- NEXT: visually capture full five-hit finisher and real Void-equipped sprint using legitimate acquisition (unowned skin was not granted); finish mobile Stage 3 modal layering, inspect 3D sword silhouette precision, validate multiplayer and mobile performance.


## 2026-11-26 — Roadmap-wide expansion build: Adventure Journal and Dynamic Weather (UNSAVED STUDIO SOURCE)
- Requested complete construction of all still-unbuilt stages. Scope remains 35 stages; this session delivered bounded, testable foundations in Stages 15, 23, 28, 29, 30 and 31. Other unbuilt stages remain NOT complete; no full-project acceptance or release claim.
- New scripts: ServerScriptService.AdventureJournalService (13,711 bytes); StarterPlayer.StarterPlayerScripts.AdventureJournalUI (11,327 bytes); ServerScriptService.RealmAtmosphereService (2,676 bytes); StarterPlayer.StarterPlayerScripts.RealmWeatherFX (4,067 bytes).
- Modified PlayerDataService: added Resources, Reputation, Achievements, Story, Season and Crafting fields to both default data and client snapshots; nested migration fillDefaults added. Server-only ReportEvent now fires Changed(player, Activity, kind, target) after genuine combat/quest actions. PRIOR BACKUP: ServerStorage.OldScripts_Backup.PlayerDataService_PreAdventureJournal. Existing DataStore name, revision-aware UpdateAsync logic and NoSave protection unchanged. No new paid passes, asset uploads or datastore names.
- Stage 23 gathering/crafting: 20 server-created resource nodes across four village spawn regions; collectible Moonleaf Herb, Iron Ore and Rift Crystal. Server verifies player Humanoid health, live HumanoidRootPart-to-node range <=16, one pickup per node/player per 18s, global pickup throttle and max 99 per resource. Original ProximityPrompt retained plus server-calculated closest available-node JournalRequest/Gather fallback and a mobile-friendly 'GATHER NEARBY' journal control. Three level-gated recipes produce 1, 3 or 5 existing Potion items; materials and gold are consumed atomically on the server after validating ownership, level, bag capacity and node counters. No client-supplied quantities or resource identities.
- Stage 28 reputation: Wardens (combat kills), Foragers (gathering), Archivists (story completions), bounded 0-1000, rank descriptions in journal. Threshold-based faction rewards and alliances not built.
- Stage 29 story: three sequential chapters ('The First Trial', 'Shadows at the Gate', 'The Goblin General') driven by real server training-dummy hits / goblin defeats / goblin-brute defeats; level and prerequisite gates and exactly-once completion rewards. Branching choices, chapter cinematics and full campaign remain pending.
- Stage 30 achievements: five one-time rewarded milestones (First Lesson, Apprentice Artisan, Living Off the Land, Goblin Hunter, Ascendant Initiate); idempotent award flags in player data and bounded gold rewards. Titles/medals/large achievement catalog pending.
- Stage 31 season: UTC daily contracts for gathering 3, training 5 dummy hits and defeating 5 goblins. Each claimed once per UTC day with counters and automatic day rollover; long-form seasonal calendars, season-pass rewards and cross-server events pending.
- Stage 15 dynamic environment: 20-minute full day/night cycle, deterministic 180-second weather selection (Clear/Breeze/Rain/Fog/Ash), server-controlled Atmosphere and Clouds interpolation, replicated RealmWeather/RealmTimeOfDay/RealmDayPhase, distance/capability-safe local rain/ash/breeze particles and sky HUD. Dynamic encounters, hazards, world calamities and transition/performance soak tests pending.
- Journal UI has Story, Crafting, Reputation, Achievements and Season tabs, server-returned state, close/open panel and keyboard semicolon/gamepad Y/mobile button bindings; panel auto-scales to real overlay dimensions when Studio camera ViewportSize reports transient (1,1). Native Studio input bridge did not reliably open the panel; content rendering and user-facing click flow need hands-on regression before declaring fully verified. J remains reserved for EvolutionUI; avoided altering old bindings.
- PROTECTED LIVE TESTS PASSED: new services and clients start without Lua errors; 20 resource nodes; JournalState Sync returned level/gold/potion/resources/achievements/story/season/recipes. Story tab data binding rendered all 3 chapter rows at 720x510 (manual panel visibility for render test only, not proof of button click).
- VALIDATED server-checked remote gather at actual spawn-node distance ~10.25 studs, credited Herb=1 / Foragers=1 / scouting=1. Cooldown-aware nearest-node selector then collected 2 unique herbs; after node regrowth third legal Herb pickup made Herbs=3, Foragers=3, daily Scouting=completed and Gold=20.
- VALIDATED crafting: server crafted Herbal Remedy from 3 herbs +8 gold -> Herbs=0, Potions 2->3, Crafted=1; first-craft Apprentice achievement granted exactly once (+35 gold), final Gold=47. Repeated craft request with 0 herbs changed no gold, potions, material count, or earned achievement.
- VALIDATED story/achievement/season: 5 legitimate validated hits against existing TrainingGrounds.TrainingDummy2 yielded story dummyCount=5, Prologue complete, First Lesson achievement unlocked, daily Training Discipline complete, total Gold=75. No fabricated NPCs or reward tests.
- WEATHER startup verified: client reported RealmWeather=Clear, RealmTimeOfDay~13.89, RealmDayPhase=Day, RealmWeatherUIReady=true; 20 gathering nodes and journal UI ready. Weather rotation and visual rain/ash in action not yet verified.
- FINAL CONSOLE: expected service READY messages, no new Lua exceptions. Play ended; workspace.NoSave restored nil; StudioDeviceSimulatorService default. CURRENT PLACE NOT SAVED OR PUBLISHED. Project source edits are in the live Studio Edit session only.
- NEXT: manual GUI open/close and responsive tests on desktop/mobile, physical prompt tests (Studio simulated key prompt did not trigger but server-validated Gather fallback did), persistent save/load outside NoSave with controlled test account (requires authorized staging), 3 additional recipes with gathering/mining crafting expansion, weather transition/fps, multiplayer economy, remaining stages 12-14 and 16-35 acceptance criteria.


## 2026-11-26 — Earned achievement titles, cosmetic overhead labels, protected tests
- User requested future continuation without repeating instructions. An independent daily ChatGPT automation "Daily Realms Development" was created at about 15:00 Africa/Accra starting 2026-11-27; it attempts the same safe development workflow when the authorized Nexaos/Roblox Studio bridge is available, and reports blockers instead of assuming changes. Task scheduling does not constitute an authorized save, publish or live unattended script execution.
- Stage 30 achievements extension built: five pre-existing achievement records now unlock selectable cosmetic title labels. Mapping: FirstLesson => Novice Blade, Apprentice => Realm Artisan, Gatherer => Wildwood Forager, GoblinHunter => Goblin Bane, LevelTen => Ascendant Initiate.
- PlayerDataService extended backward-compatibly with Title = "" in default persisted schema and Title in Snapshot. Existing revision-aware DataStore/NoSave logic unchanged. SERVER AdventureJournalService now handles JournalRequest("Title", achievementId), allows only static known titles already earned on server or empty string for unequip, and rejects unknown/unearned titles. Exposes equipped title to journal client state and server-owned AscensionTitle player attribute. Adds/updates a replication-safe BillboardGui above the real character Head, capped at 65 studs; title display restores after CharacterAdded and valid PDS load. Titles have NO combat, inventory, economy, reward or permission modifiers.
- AdventureJournalUI Achievements tab shows an EQUIP/REMOVE control only for earned achievements, highlights selected title, and sends only the chosen ID (or empty for removal). No new hotkey conflicts.
- Three backups created under ServerStorage.OldScripts_Backup: PlayerDataService_PreAchievementTitles, AdventureJournalService_PreAchievementTitles, AdventureJournalUI_PreAchievementTitles.
- Protected live test PASS: locked GoblinHunter title request rejected without changing player attribute or spawning any billboard. A genuine validated single TrainingDummy2 hit unlocked FirstLesson. Subsequent Title FirstLesson request returned Title=FirstLesson; overhead BillboardGui displayed Novice Blade; AscensionTitle attribute replicated. Attempting still-locked LevelTen while Novice Blade was equipped preserved the current earned title; empty Title request removed the BillboardGui and cleared state. A second fresh protected play test confirmed corrected ASCII overhead rendering "* Novice Blade *", no new Lua startup errors in final console.
- Known remaining checks: hands-on UI click/touch/controller operation for Title EQUIP/REMOVE, respawn display restoration, actual persistence across real safe staging DataStore save/reload (not run under protected NoSave), multiplayer label visibility and 65-stud clipping. Do not classify those as verified.
- Studio stop + cleanup verified: current Edit mode, workspace.NoSave restored nil, device simulator default, no save/publish. These remain UNSAVED SOURCE EDITS; continue using roadmap and source backups before next change.


## 2026-11-26 - Immediate hourly development run: compact UI, Daily Gift launcher, and weapon mastery
- This run was manually triggered after updating the hourly development automation to TARGET a substantial ~20-45 minute session with multiple related features when available execution time permits. Target duration is not an independently verified elapsed-time measurement.
- Studio session d383bfe5-73b8-498d-8643-4c4c0abcd95c, PlaceId 95987416412462. Precondition: Edit mode, workspace.NoSave=nil, no user-authorized Save/Publish.
- STAGE 3 / 9: AscensionResponsiveUI now orders AscensionWindows at DisplayOrder=120 above quick-menu DisplayOrder=100; detects visible direct modal GuiObjects, JournalOverlay and WeaponInspection. Collapses quick menu and hides toggle during modals; restores it when modal closes. Protected iPhone 17 Pro simulator test PASS (4/4): Daily open=>quick hidden; Daily closed=>quick shown; Journal open=>quick hidden; Journal closed=>quick shown. The simulator reported camera.ViewportSize=(1,1), so this is not a real device touch test.
- STAGE 3: ClientMain no longer automatically opens the Daily Rewards popup four seconds after login; instead creates a visible, low-obstruction DailyRewardLauncher button in AscensionUI. It reads the existing authoritative snapshot DailyReady flag, displays GIFT READY! when eligible, and opens the original Daily modal upon activation. Original ClaimDaily server action preserved unchanged. Live restart PASS: Daily.Visible=false, GiftButton=GIFT READY!, Journal Open button remains visible, no new startup errors. Native button activation not reliably verified because Studio's mouse bridge stalled and the keyboard bridge did not open the Journal.
- STAGE 17: new ReplicatedStorage.WeaponMasteryRules pure ModuleScript (5 ranks with thresholds 12/36/80/150/240; bounded progression), ServerScriptService.WeaponMasteryService server Script (adds mastery only for authenticated PDS.Changed(Activity,kill,enemyType) events from EnemyService for equipped, owned Config.Weapons). Enemy type and boss status validated against GameConfig.Enemies; no player-supplied award remote. No dummy training mastery, free points, equipment unlock bypass, gold reward or combat damage changes. On rank change, player gets a notice; WeaponMasteryRank/Points/Weapon attributes reflect server state.
- STAGE 17: PlayerDataService newData and Snapshot extended with backward-compatible per-weapon WeaponMastery map. AdventureJournalService Sync exposes owned weapon mastery progress and thresholds; AdventureJournalUI now has sixth Mastery tab. Server-limited to owned weapon IDs, with tab showing equipped weapon, level, points and next threshold. This is a foundation; reforging, sockets, awakenings, perks and soulbound are still unbuilt.
- STAGE 9 / Journal: replaced five-tab row with responsive six-tab layout (desktop 6 columns, narrow display 2 rows x3). Fixed actual resize issue by connecting overlay.Size changed in addition to overlay.AbsoluteSize changed. Protected viewport simulation PASS: overlay 360x650 -> panel 340x510, content top=157, two rows (STORY CRAFT REP / BADGES DAILY MASTERY), and restored original overlay. Actual iPhone simulator reported overlay=800x504 regardless of Portrait orientation; native touch/layout not certified.
- VERIFIED: Pure WeaponMasteryRules fresh-require tests 21/21 across rank boundaries, caps and valid/invalid NPCs. Protected Play startup: WeaponMasteryService READY, UI READY, JournalState Sync had owned Wooden Sword 0 points rank0 and correct threshold list; no errors. Client attempted forged JournalRequest(Mastery,999999) and JournalRequest(Mastery,Wooden Sword) produced no change to mastery (0->0) and no MasteryAward/MasteryRequest remote exists. Protected real goblin encounter accepted legitimate sword hits, but the player died before enemy defeat, so NPC-kill mastery award remains UNVERIFIED end-to-end.
- UNVERIFIED: actual manual Journal / Gift button touch and controller activation, screenshots of revised UI (screen capture bridge stalled), earned mastery after full NPC kill, datastore persistence, actual on-device FPS and multiplayer/visual mastery aura. Test-only JournalOverlay visibility was restored false; one UI input and one screenshot bridge process had to be terminated after hanging. No faked pass claims.
- Backups in ServerStorage.OldScripts_Backup: AscensionResponsiveUI_PreHourlyUITriage_20261126, AdventureJournalUI_PreHourlyUITriage_20261126, PlayerDataService_PreWeaponMastery_20261126, AdventureJournalService_PreWeaponMastery_20261126, AdventureJournalUI_PreWeaponMastery_20261126, ClientMain_PreDailyRewardLauncher_20261126. All confirmed in Edit mode; ChangeHistoryService waypoint set.
- Final protected state verified: Game stopped, Edit mode, workspace.NoSave=nil, StudioDeviceSimulatorService=default, all six backups and scripts present. Final console had normal service READY logs and no new Luau errors. Roblox place was NOT saved/published.
- NEXT: confirm real click/touch path in Studio, stage actual mobile screen and capture; verify mastered NPC kill award using legitimate battle, rank update and saved reload on authorized staging; apply rank-aware cosmetic VFX; tune Stage 12/17 balance; then progress remaining roadmap items.

## 2026-11-26 — User-authorized cloud save to Roblox
- User explicitly requested saving everything to Roblox server. Saved active Team Create Studio place via official Roblox Studio save_place action.
- Tool returned: status Saved; location TeamCreate; Roblox place version 185; message Saved to Roblox.
- PlaceId 95987416412462; UniverseId 10778918237. Pre-save verified Edit mode, workspace.NoSave=nil, and current WeaponMasteryService, AdventureJournalService, RealmAtmosphereService, AdventureJournalUI, AscensionResponsiveUI and ClientMain sources present; no temporary sword gallery.
- This is a Roblox cloud place SAVE, not Publish. Players will not see the current source changes until a separate Publish action. Future automated saves/publication remain subject to explicit permission.
