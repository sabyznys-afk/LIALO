# Feature Verification Matrix

All counts and outcomes below are backed by direct tool execution on `fix/performance-release-jan-2027` with isolated `LIALO_TEST_PROFILE_DIR`.

| System / Feature | Count / Scope | Verification Method | Result |
|---|---|---|---|
| `EncounterRulesEngine` Modifiers | 17 rule modifiers | `verify_feature_usage_audit.gd`, `verify_engine_30.gd` | VERIFIED (17/17) |
| Campaign Stop Profiles | 20 stops (5 eras × 4) + Act VI | `verify_feature_usage_audit.gd` | VERIFIED (20/20 + Act VI) |
| Side Contracts & Tavern Events | 12 contracts, 14 events | `verify_feature_usage_audit.gd` | VERIFIED (12 / 14) |
| Power Cards + True-3D FX + Stems | 20 cards (15 core + 5 era) | `verify_power_25d_p2b.gd` | VERIFIED (20/20, 4/4 SFX) |
| Relics & Sword Skins | 13 passive + 10 tabletop + 5 swords | `verify_feature_usage_audit.gd` | VERIFIED |
| 4-Lesson Tutorial + Practice Duel | 4 lessons + Theodoric duel | `verify_v0431_tutorial_recovery.gd` | VERIFIED (49/49 PASS) |
| Player Experience Sweep | Campaign, shop, UX flows | `verify_v043_player_experience.gd` | VERIFIED (97/97 PASS) |
| Motion, Idle & Reduced Motion | Shared `UiMotion` + MP + Cutscenes | `verify_v050_phase5_motion.gd` | VERIFIED (175/175 PASS) |
| 10-Language `LialoI18n` | 10 locales | `verify_feature_usage_audit.gd`, `verify_i18n_*`, `verify_audio_mix.gd` | VERIFIED (10/10) |
| 5-Bus `GameAudio` & Mix | 5 buses + limiter + duck + throttle | `verify_audio_mix.gd` | VERIFIED (26/26 PASS) |
| Multiplayer Integrity & Woodcut GLBs | 4 modes, `MpAuthority`, GLB shader | `verify_v041_mp_integrity.gd`, `mp_arena_4p.png` | VERIFIED (22/22 PASS) |
| Persistence (`SaveStore` v3) | Schema v3 atomic read/write/migrate | `verify_save_migration.gd`, `verify_progression_mp.gd` | VERIFIED |
| Extended Aggregate Runner (pre-MP-fix) | 18 registered checks | `run_all_verifiers_headless.gd -- --extended` | PARTIAL (14 PASS, 2 FAIL fixed afterwards, 2 DISABLED) |
| WAN Internet Multiplayer | Cross-host NAT/WAN sessions | Not testable on single host | UNVERIFIED |
| Steamworks Native GDExtension / AppID | `scripts/core/steam_service.gd` (untracked WIP) | Left unstaged outside perf branch | PRESENT UNTRACKED / BLOCKED ON ONBOARDING |
