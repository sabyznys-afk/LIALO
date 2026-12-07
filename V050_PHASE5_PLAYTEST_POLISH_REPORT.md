# LIALO `v0.5.0` Phase 5 — Playtest Polish Sprint Report

**Date:** 2026-12-07  
**Target Repo:** `D:\downpour-godot` (`release/v0.5.0-visual-renaissance`, Godot 4.7.2, GL Compatibility / OpenGL 3.3)  
**Mr. Mak Workspace:** `D:\mr-mak-workspace` (`LIALO — Game Production Hub`)  
**Constraint Compliance:** Original GLB assets untouched; Phase 5 implementation (`CharacterMotionProfiles`, `UiMotion`, `CameraRecoilSpring`) preserved; no git commit or push performed.

---

## 1. Visual Overview & Gameplay Evidence

- **Priority 1 — Foreground Stutter & Prewarm Fix:**  
  OpenGL 3.3 foreground profiling on `NVIDIA GeForce RTX 4060` (`D:\mr-mak-workspace\.cache\oss-eval-poc\profile_playtest_polish.gd`, driving real `Input.parse_input_event(KEY_S)` draw and `Input.parse_input_event(KEY_W)` play/place events) showed:
  - `_prewarm_battle_shaders_and_fx()` in `scripts/battle_table_3d.gd` was placing `ShaderPrewarmRig` at `Vector3(0.0, -24.0, 0.0)` with `scale = 0.01`, which OpenGL 3.3 frustum-culled (and skipped under `--script`), and did not prewarm `OmniLight3D` or `CPUParticles3D` permutations used on first card draw/play.
  - Moving `ShaderPrewarmRig` inside the camera frustum (`Vector3(0.0, 0.35, 0.0)`, `scale = 0.002`) with sub-pixel `OmniLight3D` + 1-particle `CPUParticles3D` and removing the `--script` skip produced the following measured OpenGL 3.3 deltas:
    - **Cold First Play (`KEY_W` max frame):** `205.18 ms → 16.98 ms` (`-91.7%`; `p95: 131.03 ms → 10.79 ms`)
    - **Cold First Draw (`KEY_S` max frame):** `198.15 ms → 28.88 ms` (`-85.4%`; `avg: 20.05 ms → 9.81 ms`)
    - **Warm First Draw (`KEY_S` max frame):** `134.74 ms → 27.25 ms` (`-79.8%`; `avg: 15.73 ms → 10.01 ms`)
    - **Warm Battle Init (sync):** `737.20 ms → 100.04 ms` (`-86.4%`; total 20-frame init `1268.48 ms → 698.10 ms`)
    - **Cold Battle Init (sync):** `732.17 ms → 535.16 ms` (`-26.9%`)
- **Priority 2 — Tutorial Welcome Before Lesson 1:**  
  Added a non-blocking candlelit welcome beat (`_tut_welcome_active`) before Lesson 1 (`TUT_1_FIRST_HAND`) in `scripts/battle_table_3d.gd` (`Begin Lesson ▸`, `Space` dismiss, preserved `Skip`/replay and immediate Step 0 card play). Captured live OpenGL 3.3 screenshot at `D:\mr-mak-workspace\workspace\2026-12-06_lialo-project-hub\screenshots\tutorial_welcome_preview.png`.
- **Priority 3 — Background Music Double-Switch Fix:**  
  Fixed duplicate `_play_bgm()` restarts, dual `GameAudio` deck overlap (`stop_bgm()`), and rapid `battle_active_tier` oscillation in `scripts/downpour_root.gd` and `scripts/core/game_audio.gd` via key + match-signature deduplication and a 10s hysteresis cooldown (`_battle_tier_switch_cooldown`).
- **Priority 4 — Mr. Mak Review:**  
  Added a **Playtest Polish Sprint — Live Evidence & Audio Review** section inside `HubOverview.tsx` (`LIALO — Game Production Hub`) showing the before/after benchmark table, Tutorial Welcome OpenGL 3.3 screenshot, and 4 manual-playback BGM `<audio controls preload="none">` previews (`bgm_lobby_znelka.mp3`, `bgm_campaign_map.mp3`, `bgm_battle_calm.mp3`, `bgm_battle_epic.mp3`).

---

## 2. Modified Files & Implemented Changes

- `D:\downpour-godot\scripts\battle_table_3d.gd`
  - `_prewarm_battle_shaders_and_fx()`: moved `ShaderPrewarmRig` inside camera frustum (`Vector3(0.0, 0.35, 0.0)`, `scale = 0.002`), added `OmniLight3D` + 1-particle `CPUParticles3D` prewarm, removed `--script` skip while preserving `DisplayServer.get_name() == "headless"` guard.
  - `_tut_welcome_active`: added atmospheric candlelit welcome before Lesson 1 Step 0 (`_deal_interactive_lesson_step`, `_sync_interactive_lesson_hud`, `_advance_tutorial_substep`, `_unhandled_input`, `_skip_interactive_lesson`).
- `D:\downpour-godot\data\i18n\*\ui.json` (all 10 locales: `cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`)
  - Extracted and translated keys `ui.battle_table_3d.15f039aa`, `ui.battle_table_3d.a3f0a23f`, `ui.battle_table_3d.afd59b21`.
- `D:\downpour-godot\scripts\core\game_audio.gd`
  - Added `stop_bgm()` to stop `GameAudio._bgm_decks` without silencing SFX.
- `D:\downpour-godot\scripts\downpour_root.gd`
  - Added `_current_battle_bgm_sig()`, `_active_battle_bgm_sig`, `_battle_tier_switch_cooldown` (10s hysteresis on `battle_active_tier`), `_bgm_switch_log`, duplicate-key deduplication in `_play_bgm()`, and `get_node_or_null("/root/GameAudio").call("stop_bgm")`.
- `D:\mr-mak-workspace\src\components\lialo\HubOverview.tsx`, `D:\mr-mak-workspace\src\components\lialo\lialo-studio.css`, `D:\mr-mak-workspace\workspace\2026-12-06_lialo-project-hub\reports.md`, `D:\mr-mak-workspace\workspace\workspace.json`
  - Added the Playtest Polish Review block, report index links, and updated `2026-12-07` timestamp.

---

## 3. Verification & Quality Check Results

| Check | Result | Notes |
|---|---|---|
| `res://tools/verify_v050_phase5_motion.gd` | `61 passed, 0 failed` | Headless |
| `res://tools/verify_v043_player_experience.gd` | `97 passed, 0 failed` | Headless |
| `res://tools/verify_v0431_tutorial_recovery.gd` | `49 passed, 0 failed` | Headless |
| `res://tools/verify_phase5b_tutorial_polish.gd` | `37 passed, 0 failed` | Headless |
| `res://tools/verify_audio_mix.gd` | `26 passed, 0 failed` | Headless |
| `verify_playtest_polish.gd` (OpenGL 3.3) | `12 passed, 0 failed` | Tutorial Welcome + screenshot + BGM dedup/cooldown |
| `downpour_root.gd --check-only` | `exit 0` | Syntax/compile clean |
| `python tools/verify_i18n.py --require-all-10` | `ALL CHECKS PASSED (0 errors)` | All 10 locales, 3250 EN keys |
| `python tools/validate_ai_studio.py --require-report` | `0 error(s), 0 warning(s)` | AI Studio manifest/docs check |

---

## 4. Remaining Issues & Next Steps

1. **Full-hand rebuild frame-0 spike (`26.29–39.56 ms`):** Every card draw (`KEY_S`) still triggers a single `>16.67 ms` frame-0 spike because `_rebuild_all_3d_hands()` frees and recreates `QuadMesh` / `BoxMesh` / `ShaderMaterial` nodes for every card in hand. Pooling card meshes & caching card-front textures across rebuilds is the next targeted optimization if strict `<16.67 ms` frame pacing on draw is required.
2. **Cold init shader compilation (`417.10 ms` frame-1 spike):** Moving `ShaderPrewarmRig` into the camera frustum intentionally shifts GPU shader compilation into battle init (`init_frames max 417.10 ms`), eliminating the `205.18 ms` mid-gameplay first-play hitch.
3. **Manual desktop visual spot-check:** Open Mr. Mak (`npm run dev` or desktop app) -> `LIALO — Game Production Hub` -> `Overview` to audition the 4 BGM tracks and inspect the embedded Tutorial Welcome preview in situ.
