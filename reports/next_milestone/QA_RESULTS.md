# LIALO Post-Merge QA Results (`feat/post-merge-milestone-v051`)

All automated tests below executed after the final code/art commits (`2d05ff3`) under isolated scratch profiles (`LIALO_TEST_PROFILE_DIR`) on Godot `4.7.2.stable`, Windows x64, `NVIDIA GeForce RTX 4060`. Real `%APPDATA%` user saves were never touched.

---

## 1. Automated Headless Regression Matrix (`18 / 18` Executed Suites PASS + CORE Aggregate)

| Suite | Batch | Scope | Exact Result | Exit Code | Evidence Category |
|---|---|---|---|---:|---|
| `tools/run_all_verifiers_headless.gd` *(CORE)* | `q1` | `ci-smoke`, `tex-cache-regression`, `wav-isolation-regression`, `audit-closure`, `audio-mix`, `progression-mp` | **`6 PASS, 0 FAIL, 0 SKIP, 0 TIMEOUT`** | `0` | Automated Tested |
| `tools/verify_campaign_encounters.gd` | `q1` | Deterministic 50-encounter schema, `30` rules, `5` objectives/era, reachability & sequential era locks | **`695 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_campaign_overhaul.gd` | `q1` | `50` encounters, `v250` migration, `5` maps (`10` landmarks + keyboard nav), `MusicDirector`, `0` comic shaders, `29` chars, UX metric | **`215 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_player_journey_ux.gd` | `q1` | Main Menu lazy boot -> Tutorial -> Deck Builder -> Atlas -> Live Battle -> Bug 1/2/3/Optional-stop -> Act VI -> Shop -> Comics -> Reduced Motion -> MP | **`33 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_campaign_g1.gd` | `q1` | 20 legacy locations, lazy `world_3d_root` deferral + `5` storm clouds, map transitions, replay guard | **`PASSED`** | `0` | Automated Tested |
| `tools/verify_gameplay_overhaul.gd` | `q1` | Gameplay overhaul Track A + B (repaired headless camera settle preserving `-74.0 ± 3.0`) | **`ALL 7 GROUPS & 6 SCREENSHOTS PASSED`** *(shots skipped headless)* | `0` | Automated Tested |
| `tools/verify_v042_world_identity.gd` | `q2` | World identity, historical era bosses, relics parity | **`134 checks, 0 failures`** | `0` | Automated Tested |
| `tools/verify_v043_player_experience.gd` | `q2` | Campaign/shop/UX flow regression sweep | **`97 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_v0431_tutorial_recovery.gd` | `q2` | All 4 tutorial lessons + Practice Duel | **`49 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_audio_mix.gd` | `q2` | 5-bus `GameAudio`, limiter `-0.50 dB`, ducking, throttle, MP arena HUD + `JA` locale | **`26 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_v041_mp_integrity.gd` | `q2` | Authoritative host checks, MP rules, woodcut GLBs | **`22 checks, 0 failures`** | `0` | Automated Tested |
| `tools/verify_progression_mp.gd` | `q3` | Vault, migration, Blacksmith repair, MP protocol `0.9.4-chronicles`, `15 SPEC / 10 TRELIC` | **`ALL CHECKS PASSED`** | `0` | Automated Tested |
| `tools/verify_save_migration.gd` | `q3` | Fujira save dir migration, backups, Fujira branding, dev gating, telemetry cap | **`12 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_v050_phase5_motion.gd` | `q3` | `UiMotion`, Reduced Motion, mid-effect cancellation across SP/MP/cutscenes | **`175 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_feature_usage_audit.gd` | `q3` | Live inventory: `17` modifiers, `20` power cards, `10` locales, `5` audio buses, `3` save schema | **`FEATURE_USAGE_AUDIT_ALL_PASSED`** | `0` | Automated Tested |
| `tools/verify_engine_30.gd` | `q3` | 30-item engine & campaign HUD roadmap checks (`BattleRulesEngine`, `ScoringEngine`, RNG determinism) | **`28 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_mp_expansion.gd` | `q4` | `FFA`, `TEAM_2V2`, `KING_OF_TABLE`, `COOP_RAID` expansion contracts | **`48 checks, 0 failures`** | `0` | Automated Tested |
| `tools/verify_v050_character_state.gd` | `q4` | `v0.5.0` character state ownership & MP host overrides | **`147 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_v050_presentation_integration.gd` | `q4` | `CombatPresentationDirector` contract validation, priority arbitration & MP parity | **`46 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_i18n_runtime.gd` | `q4` | 10-language runtime lookup (`3,250` keys), CS/EN plurals, CJK/symbol font fallbacks | **`28 passed, 0 failed`** | `0` | Automated Tested |
| `tools/verify_i18n_ui.gd` | `q4` | 10-locale key parity, plurals, comic centering, `0` UI overflow issues in DE/RU/ZH_CN/JA/KO | **`46 passed, 0 failed`** | `0` | Automated Tested |

*Intentionally Disabled / Not Applicable (Documented Honestly):*
- `tools/verify_master_overhaul.gd` stays `confirmed_headless: false` due to `7` obsolete assertions expecting legacy `GhostShroudGLB` instead of active `25d_multi/theodoric/`.
- **`.NET Contracts`:** **`N/A`** — Pure GDScript Godot project (`0` `.csproj` / `.sln` files in repository).

---

## 2. Fresh-Profile OpenGL 3.3 Dual-Resolution GPU Captures (`RTX 4060`, `35af0c9` Baseline)

Measured via [`tools/capture_pre_merge_dual_res.gd`](../../tools/capture_pre_merge_dual_res.gd) into [`reports/pre_merge/gpu_dual_res_metrics.json`](../pre_merge/gpu_dual_res_metrics.json) (zero 3D/rendering scripts modified after `35af0c9`):

| Scene | `1366×768` Draw Calls | `1920×1080` Draw Calls | Target | Load (`1366` / `1920` ms) | VRAM (`1366` / `1920` MB) | Visual Inspection (`read_file`) |
|---|---:|---:|---:|---:|---:|---|
| `global_atlas` | `147` | `147` | `< 450` | `1,661` / `2,467` boot | `373.7` / `387.5` | Pass (`< 5s` boot target) |
| `region_stredovek` | `186` | `186` | `< 450` | `322` / `317` | `406.3` / `425.4` | Inspected at `1366×768` & `1920×1080` |
| `region_antika` | `185` | `185` | `< 450` | `148` / `142` | `406.6` / `425.6` | Inspected (`1366×768`) — ochre desert & Nile clear |
| `region_rim` | `186` | `186` | `< 450` | `165` / `156` | `406.7` / `425.8` | Inspected (`1366×768`) — Colosseum & aqueduct clear |
| `region_objavy` | `166` | `166` | `< 450` | `186` / `192` | `439.6` / `454.6` | `< 450` dc target, lighthouse sweep preserved |
| `region_prohibicia` | `151` | `151` | `< 450` | `155` / `150` | `439.8` / `454.7` | Inspected (`1366×768`) — lifted slate & anti-overlap badge |
| `battle_live_ux` | `797` | — (`--maps-only`) | `< 900` | Live post-loader | `682.6` | `152.0 FPS` at capture tick |
| `comic_shader_on_COMIC_ERA5_INTRO` | `44` (`11` shaders) | — | — | — | `218.2` | Baseline (`COMIC_ERA5_INTRO` dark source) |
| `comic_shader_free_COMIC_ERA5_INTRO` | `43` (`0` shaders) | — | — | — | `218.2` | `0` active shaders |
| `comic_shader_on_COMIC_ERA2_WIN` | `52` (`8` shaders) | — | — | — | `281.4` | Baseline warm shadow crush |
| `comic_shader_free_COMIC_ERA2_WIN` | `50` (`0` shaders) | — | — | — | `281.4` | `0` active shaders, clear midtones |

---

## 3. Toolchain, Diff Hygiene & Non-Verified Categories

- **Toolchain / Secret Scan (`LIALO_INFRA_DIR=''`):** `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` -> **`exit 0` (`0` leaked credentials)**.
- **Suit Art Pipeline (`tools/human_art_ingest.py`):** **`exit 0`** (`4` suits + `32px` checks; all `4` updated `*_scale_card_check.png` visually inspected cleanly at `88e902f`).
- **Graphify Diff vs PR #5 (`5b1be28`):** `git diff --stat 5b1be28..HEAD -- graphify-out/` -> **`0` files**.
- **Human Tested:** **None** in this milestone (`Unverified` foreground mouse feel, live tutorial cadence, full 50-encounter desktop playthrough).
- **Unverified Infrastructure:** Cross-machine WAN/NAT multiplayer session (`verify_v041_mp_integrity.gd`, `verify_mp_expansion.gd`, and `verify_progression_mp.gd` cover localhost/logic only) and live Steamworks Partner authentication (`scripts/core/steam_service.gd` stays untracked/unmerged).
