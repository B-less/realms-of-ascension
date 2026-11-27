# Grand Ascension: 3D NPC Portal Wayfinders

**Saved to Roblox Team Create — version 223, November 27, 2026.** Not published to players.

## Implemented

Nine physical 3D NPCs: eight portal guardians positioned close to their matching gates, and a Grand Wayfinder in the main avenue. Every NPC's right arm and luminous gauntlet point at its correct portal. Approach an NPC and hold the **Show route** prompt. A 3D compass arrow points towards the assigned destination, with a shining 3D beacon above the gate. The arrow disappears within eight studs of the destination or after approximately eighty seconds.

**Class recommendations at the central Wayfinder**: Warrior → Titan Forge; Mage → Astral Academy; Archer → Celestial Sky Gateway; no class → Sky Gateway.

## NPC locations

| NPC model | Matching portal | Approximate NPC location (X,Z) |
|---|---|---|
| Wayfinder | Class-dependent | (18,455) |
| SkySentinel | SkygateFromCity | (22,630) |
| ForgeMarshal | ForgeGateFromCity | (-118,477) |
| AstralSage | AcademyGateFromCity | (118,477) |
| ForgeKeeper | TitanForgeGate | (-280,486) — relocated out of Goblin attack zone |
| AcademyNavigator | AcademyGate | (245,540) |
| SkySteward | SkyPalaceGate | (-36,1013) |
| GardenKeeper | SkyGardenGate | (-240,1057) |
| ArenaHerald | SkyArenaGate | (240,1127) |

## Roblox Studio paths

- Models: `Workspace/AscensionFull3DWorld/GrandAscensionV2/PortalGuideNPCs`
- Rebuild module (idempotent): `ServerStorage/GrandPortalGuideBuilder`
- Server security and prompt routing: `ServerScriptService/GrandPortalGuideService`
- 3D local arrows: `StarterPlayer/StarterPlayerScripts/GrandPortalGuideNavigation`
- Signal: `ReplicatedStorage/Remotes/PortalGuideSignal`

## Verification and limitations

All nine model positions, prompts and physical pointing directions were verified. Physical interaction smoke tests passed for SkySentinel, Wayfinder and ForgeKeeper in protected Studio Play; the arrow spawned locally and cleared on arrival. An initial ForgeKeeper test encountered enemy combat and was retested with temporary protection; ForgeKeeper has been moved to a safer location. No saved player rewards were changed, no temporary QA scripts remain and Studio's NoSave test flag was cleared. No public Publish performed. Physical mobile, controller and multiplayer acceptance remain outstanding.
