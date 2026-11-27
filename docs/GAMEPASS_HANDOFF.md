# Gamepass system: handoff notes

Written by Claude. Please read this before editing anything gamepass-related.

## Status
The gamepass system is built and installed in the open Studio place (Realms of Ascension, placeId 95987416412462).
It has NOT been playtested. Everything was checked by reading code only. The place was never saved by Claude.

## What exists
- `ReplicatedStorage.GamepassConfig` (ModuleScript): the 6 passes (VIP, DoubleXP, DoubleGold, IronBody, SwiftBoots,
  Founder). All `Id = 0` for now, so they show "Coming soon". Perks are additive, capped by `GP.MaxMultiplier`.
- `ServerScriptService.GamepassService` (Script): ownership check on join (3 retries), purchase handling via
  `PromptGamePassPurchaseFinished`, perk application, one-time grants. Remotes: `Remotes.GamepassData`,
  `Remotes.GamepassAction` ("Refresh", "Prompt", "StudioToggle", the last only in Studio).
- `StarterPlayer.StarterPlayerScripts.GamepassUI` (LocalScript): store window (button at top centre, key G), VIP chat tag.
  NOTE: this has been edited since Claude wrote it (it now uses `UITheme`). Do not overwrite it from the old file in
  `ProjectAscension/src`; read the live script first.
- Perks are published as player attributes: `GP_XP`, `GP_Gold`, `GP_Health`, `GP_Speed`, `GP_Daily`, `GP_Tag`, `GP_TagColor`.
  Patched to read them: PlayerDataService.AddXP, EnemyService (kill gold), DungeonService (clear gold and cache),
  CombatService (max health, walk speed), PetService (walk speed, mount speed), ShopService (daily reward).
  SprintStaminaService and TreasureHuntService also read them (added by someone else).
- `PlayerDataService.newData()` has a new field `GamepassClaims = {}` (one-time bonus tracking).
- `GameConfig.Weapons["Founder's Blade"]` (DropOnly, granted by the Founder pass).

## Remaining work
1. Playtest: start a play session, confirm there are no errors, then in the store press "Test" on a pass and check the
   attributes on the player (VIP + DoubleXP + IronBody + SwiftBoots should give XP 2.25, Gold 1.25, Health 1.25, Speed 1.3).
   Test toggles only change boosts, never grant items.
2. Create the real passes on the Creator Hub and paste their IDs into `GamepassConfig`. Do NOT create paid passes through
   Open Cloud without the owner's explicit approval.
3. Real purchase test (Studio buy prompts work for the owner's account), including the Founder's Pack one-time grant.
4. Save the place (Claude never did).

## Cautions
- The place is being edited by more than one tool or person at once. Use small targeted edits, not whole-script rewrites.
- The Studio instance ID changes whenever Studio reloads the place. Call `list_roblox_studios` again if a call says
  "studio_id is not connected".
- A Node bridge to the Roblox Studio MCP server is in `mcp-bridge\bridge.js`
  (`node bridge.js list | call <tool> <json|@file> | batch @file`, results in `mcp-bridge\out\`).
