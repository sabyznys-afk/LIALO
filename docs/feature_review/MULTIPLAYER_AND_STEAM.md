# Implemented Multiplayer & Steamworks Integration Status

Evidence source: `scripts/mp/mp_config.gd`, `scripts/mp/mp_authority.gd`, `scripts/mp/mp_battle_table_3d.gd`, `scripts/battle/tavern_scene_builder.gd`, `tools/verify_audio_mix.gd`, `tools/verify_v041_mp_integrity.gd`, `scripts/core/steam_service.gd` (untracked WIP).

## 1. Multiplayer Architecture (4 Game Modes)

- **Modes (`MpConfig`):** `FFA`, `TEAM_2V2` (Tavern Pact), `KING_OF_TABLE`, and `COOP_RAID`.
- **Authoritative Host & Arena Rendering (`MpAuthority`, `MpBattleTable3D`):**
  - Host validates plays, chaos events, raid phases, and crown usurpation (`verify_v041_mp_integrity.gd`: **22 passed, 0 failed**, after preserving per-mesh `ShaderMaterial` `material_override` on `mp_char_*.glb` rigs).
  - Tavern backdrop extracted into shared `TavernBuilder` (`scripts/battle/tavern_scene_builder.gd`) with `StaticRoomArch` batching and 3 live table candle lights (`_mp_candle_lights.size() == 3`, `verify_audio_mix.gd`: **26 passed, 0 failed**).
  - Visual presentation inspected via real OpenGL screenshot `mp_arena_4p.png` (4 seats, 3 3D rival avatars, table candles, held card fan, turn highlights).
- **Network Scope Limitation:** All multiplayer tests in this audit exercised localhost ENet loopback and simulated bot seats; real cross-machine WAN / port-forwarded sessions remain **UNVERIFIED / REQUIRES EXTERNAL PLAYTEST**.

## 2. Steamworks Integration Status

- **Current Repo State:** Untracked work-in-progress files `scripts/core/steam_service.gd` and `tools/verify_steam_service.gd` exist locally on disk (detected by `verify_feature_usage_audit.gd`), intentionally **left unstaged and excluded** from `fix/performance-release-jan-2027` so Steam integration changes remain cleanly separated.
- **External Blocker:** Live Steamworks Store / Depot / Achievement / Cloud publication cannot be finalized or live-tested on Partner servers until Steamworks onboarding (tax/identity validation reported in `RELEASE_READINESS_AND_FORECAST.md`) and native GDExtension (GodotSteam) packaging are completed.
