# Realms of Ascension — Combat Evolution V4 (Team Create 239)

Saved to Roblox Team Create version 239 on 2026-11-27; not publicly published.

## Implemented
- Added server CombatRulesV4 module and 19 exact guarded source patches to existing CombatService. Backup: ServerStorage.OldScripts_Backup.CombatService_PreV4_20261127.
- Validate finite attack/skill aim vectors (invalid aim falls back to forward direction) and reject invalid dash vectors.
- Combo continuity now requires same weapon and character within original combo window; ranged attacks and respawns clear the combo. Existing five-hit moves, damage multipliers and cooldowns retained.
- Line skills now require targets within 8 studs vertically, existing horizontal width and range; solid-world raycast prevents hits through walls while preserving enemy piercing. This is a new gameplay constraint.
- Stun and slow cannot shorten existing longer effects; buff timers use unique tokens so old callbacks do not clear newer buffs. Respawn clears attack-speed and damage buffs.
- Server diagnostics: LastAcceptedSkillV4, AcceptedSkillCountV4, LastSkillHitCountV4 (regular area/line skills).

## Verification
- All 13 pure combat-rule assertions passed in protected Studio Play (finite vectors, combo continuity, line geometry). Startup console showed prior world, 3D NPC, boss, defense, mastery, skills and animation services ready.
- Initial live test failed on player-data availability, not rule assertions; subsequent inspection confirmed PDS.Get returned nil and Role/Level attributes absent. Normal skill activation, live wall hit tests, mastery and all boss fights remain unverified. No progression was granted or persisted during tests.
- Stopped Play, confirmed original village and V3 boss presentation remain, backup and V4 patch intact, cleared NoSave. Team Create save explicitly confirmed version 239. Edit runtime reported PlaceVersion 197 before save, but the V238 scripts and village were present; Team Create version is the save receipt.

## Next
Investigate protected player-data initialization, test real class inputs and enemy hits, verify mastery and full fights across all five bosses, and test mobile/multiplayer. Do not publicly publish until acceptance.
