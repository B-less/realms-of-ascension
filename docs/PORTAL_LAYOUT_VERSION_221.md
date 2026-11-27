# Grand Ascension — Distinct Portal Locations

Saved to Roblox Team Create **Version 221** on 2026-11-27. Not published.

| Model | New location | Crystal center (x, y, z) | Server destination |
|---|---|---|---|
| SkygateFromCity | Grand Avenue near palace | (0, 7.52, 630) | SKY |
| ForgeGateFromCity | Western guild bridge | (-118, 7.38, 487) | FORGE |
| AcademyGateFromCity | Eastern guild bridge | (118, 7.38, 487) | ACADEMY |
| TitanForgeGate | Outer Titan Forge plaza | (-260, 7.38, 520) | CITY |
| AcademyGate | Outer Academy plaza | (260, 7.38, 520) | CITY |
| SkyPalaceGate | Sky Palace approach | (-55, 104.13, 1028) | CITY |
| SkyGardenGate | Sky Garden island | (-257, 105.08, 1070) | CITY |
| SkyArenaGate | Sky Arena island | (257, 105.08, 1145) | CITY |

Minimum center-to-center spacing: approximately **145 studs**. Exact portal travel attributes preserved; site prompts renamed and recolored. All candidate locations passed solid-ground and obstacle probes.

## Roblox Studio paths

- Current live gates: `Workspace > AscensionFull3DWorld > GrandAscensionV2 > GrandTravelers`
- Original model copies: `ServerStorage > OldScripts_Backup > GrandPortalLocationsBeforeSeparation_20261127`

## Testing

Protected playtest passed physical activation for the SKY and FORGE routes. The six other gates were structurally validated for location, separation and retained destinations but not individually entered in this session. Protected NoSave flag cleared after stopping play; cloud **Save Place** succeeded. Not published to live players.
