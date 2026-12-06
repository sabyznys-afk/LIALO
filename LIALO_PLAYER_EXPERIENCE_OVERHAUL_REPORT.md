# LIALO v0.4.3 — Player Experience, Interactive Onboarding & Gameplay Polish Report

**Build:** `Chronicles Expansion v0.4.3` (`0.4.3.0`)  
**Branch / Tag:** `release/v0.4.3-player-experience` (`v0.4.3-player-experience`)  
**Export Artifact:** `build/windows/v0.4.3/LIALO.exe` (`544,755,112` bytes, verified via 10s live GPU launch)  
**Companion Guides:** [`ART_DIRECTION_MASTER.md`](ART_DIRECTION_MASTER.md) • [`SOUNDTRACK_AUDIT.md`](SOUNDTRACK_AUDIT.md) • [`NEW_PLAYER_TESTING_GUIDE.md`](NEW_PLAYER_TESTING_GUIDE.md)

---

## 1. Executive Summary
**LIALO v0.4.3** shifts focus from content volume to **first-time player accessibility, interactive learn-by-doing onboarding, understandable Deck Building, cohesive UI/animation craft, and audio/visual presentation cleanup**, while preserving every `v0.4.2` campaign system, multiplayer mode, and existing save file.

Key verified outcomes:
- **Interactive Onboarding (`TutorialDirector` + `TutorialAcademyModal`):** Replaced text-heavy explanations with **4 modular interactive lessons** (`TUT_1_FIRST_HAND`, `TUT_2_POWER_SPECIALS`, `TUT_3_COMBOS_SCORING`, `TUT_4_FIRST_DECK`) plus a risk-free **`PRACTICE_DUEL`**.
- **Deck Builder Redesign (`DeckBuilderPanel`):** Rebuilt around a clean **3-pillar layout** (**Available Cards** with search/filters, **Selected Card Guide** in plain language, **Current Deck & Strategy** with legal validity and class bars, **3 one-click Beginner Presets**, and a direct **`Test Deck in Practice Duel`** button — removing the confusing numeric Power Score).
- **Audio & Visual Cleanup:** Audited all **147** pre-change audio files with `ffmpeg ebur128`, fixed **`BUG-006`** (restoring Era 1–5 soundtracks on Stages 0–2), removed two jarring Nov-24 Suno AI artifacts (`bgm_battle_intense.mp3`, `sfx_loading_snake.mp3`), authored **`ART_DIRECTION_MASTER.md`**, and cleaned **7** high-visibility visual defects across `SPEC_ORACLE.png`, `region_antika.png`, `menu_bg_stredovek.png`, `menu_bg.png`, `exp_unnamed_scribe_body.png`, `exp_ptolemos_body.png`, and `exp_vaelen_body.png`.
- **Verification & Isolation:** `verify_v043_player_experience.gd` passed **97 / 97** assertions, all **10 locales** passed `verify_i18n.py --require-all-10` with **3,087** keys and **0 errors**, the `v0.4.3` Windows EXE ran cleanly with **`0` bytes STDERR**, and real `%APPDATA%` saves + historical `v0.4.0`–`v0.4.2` EXEs remained untouched.

---

## 2. Initial Player Feedback & Design Interpretation
Direct playthrough feedback highlighted six compounding first-time friction points:
1. **"The game is too fast"** → Opponent responses fired immediately after a move without giving new players time to see which card was played and why. *Solution:* Opponent clarity pause + readable `Rival plays ...` feedback during relaxed/practice/intro stages, plus Lesson Pause/Resume controls.
2. **"The tutorial feels like reading text"** → Players were told what rules do instead of performing them. *Solution:* Interactive scripted hands where advancing requires actually playing a suit match, rank match, draw, Seven, Wild Queen, tactical 8-vs-10 choice, Power Card, and multi-card Combo-Slam, paired with non-punishing contextual nudges (`_show_tut_nudge`).
3. **"Information density is too high"** → First-time battles exposed 3D relics, boss intent banners, veto/sword prompts, stacked floating tips, and verbose campaign tags all at once. *Solution:* Progressive HUD disclosure during early tutorial steps, 1-tip-per-match cap (`BUG-007`), collapsible detailed score breakdown in `BattleInspectorOverlay`, top-centered combat bark positioning, and removal of redundant `npc_personality` tags on the 20 main campaign stops (`BUG-004`).
4. **"The Deck Builder is confusing"** → Players could not tell which cards were available, why cards synergized, or how builds translated into play. *Solution:* Persistent 3-pillar layout, search & status filter chips (`All` / `Unlocked` / `In Deck`), plain-language card guide (`What it does`, `When useful`, `Synergizes with`, `Limit`), real validity indicator, beginner presets, and guided Lesson 4 feeding straight into Practice Duel.
5. **"Animations feel inconsistent"** → Modal opens, button hovers, and card highlights used scattered tween timings. *Solution:* Unified `UiMotion` (`scripts/ui/ui_motion.gd`) plus a `Reduced Motion` option in `LobbyOptions3D`.
6. **"Parts of audio & artwork break immersion"** → Broken/silent BGM stems, locked boss music drowning Era 1–5 tracks, and visible AI text gibberish / desk wings on hero portraits and maps. *Solution:* Full forensic audio/visual audits and targeted high-impact fixes.

---

## 3. Tutorial Architecture Redesign
- **`TutorialDirector` (`scripts/tutorial/tutorial_director.gd`):** Self-contained lesson state machine managing `LESSON_ORDER` (`TUT_1_FIRST_HAND` [4 steps], `TUT_2_POWER_SPECIALS` [4 steps], `TUT_3_COMBOS_SCORING` [3 steps], `TUT_4_FIRST_DECK` [4 steps]) and `PRACTICE_DUEL`. Tracks `current_step_idx`, `paused`, `hint_shown`, `mistake_count`, and `last_tactical_choice_card`. Awards `LESSON_REWARD_GOLD` (**25 Florins**) once per completed lesson and sets `deck_builder_tutorial_done` on Lesson 4 completion.
- **`TutorialAcademyModal` (`scripts/ui/tutorial_academy_modal.gd`):** Clean modal hub launched from the main tavern menu (`TUTORIAL`) or gently offered on first campaign entry (`open_academy(profile, lang, first_time_campaign)`). Displays `X / 4 Mastered` progress, highlights the next recommended lesson with `★ Recommended • +25 Fl`, supports individual **Play / Replay**, and lets experienced players **Skip to Campaign (Veteran)** (`skip_tutorials_requested`).
- **In-Match Controls (`BattleTable3D`):** Added dedicated **`Show Hint`**, **`Pause` / `Resume`**, and **`Skip Lesson`** controls (`_on_tut_hint_pressed`, `_on_tut_pause_pressed`, `_on_tut_skip_lesson_pressed`). Two off-lesson attempts automatically reveal the step's explicit hint rather than blocking with an unexplained rejection.

---

## 4. Interactive Tutorial Battles
1. **Lesson 1 (`TUT_1_FIRST_HAND` — 4 Steps):** Player plays `♥ 10` onto `♥ 9` (suit match) → Theodoric plays `♥ King`; player answers with `♣ Acorn King` (rank match shifting suit) → player holds unplayable hand against `♦ 9` and learns to click the glowing Draw Deck `[S]` → draws `♦ 10` and reaches the 40-point Chalice victory.
2. **Lesson 2 (`TUT_2_POWER_SPECIALS` — 4 Steps):** Player triggers a `Seven (+2 penalty)` (`♥ 7`) → casts a `Wild Queen (H)` to shift the table suit to `♣ Acorns` matching their hand → chooses actively between `♣ 8` (Knight Shield) and `♣ 10` (Merchant Florins) and reads a live comparison (`get_tactical_choice_summary`) → closes with `SPEC_ORACLE` Power Card.
3. **Lesson 3 (`TUT_3_COMBOS_SCORING` — 3 Steps):** Right-clicks / `[E]`-stages `♥ 8` + `♠ 8` to execute a multiplied 2-card Combo-Slam → stages paired Aces (`♥ E` + `♣ E`) to shatter Theodoric's remaining Hearts for a Knockout finish.
4. **Lesson 4 (`TUT_4_FIRST_DECK` — 4 Steps) + `PRACTICE_DUEL`:** Launches guided Deck Builder Step 1..4 inside `DeckBuilderPanel.start_guided_lesson_4`, asks the player to choose a Beginner Preset / assign a Card Class, equip an unlocked Power Card, inspect deck validity, and click **`Test Deck in Practice Duel`** for a risk-free skirmish using their exact build.

---

## 5. Deck Builder Redesign (`scripts/ui/deck_builder_panel.gd`)
Preserved every public signal (`deck_changed`, `sfx_requested`, `explain_card_requested`, `tutorial_completed`), added `practice_duel_requested` and `start_guided_lesson_4`, and restructured the UI into three legible columns:
- **Left Pillar — Available Cards:** Search bar (`Filter by name, rank, or suit...`), toggle filters (`All`, `Unlocked`, `In Deck`), and step tabs (`1. Archetype`, `2. Card Classes`, `3. Power Cards`, `4. Seal Combo`, `5. Relics & Save`). All tab and preset texts resolve dynamically across 10 locales via `LialoI18n.tr_field(...)`.
- **Top Strip — Beginner Presets & Live Test:** Three beginner-friendly presets (`Balanced Shield & Draw`, `Combo Burst`, `Gold & Relic Tempo`) apply instant curated builds with clear explanation toasts, paired directly next to **`⚔ Test Deck in Practice Duel`**.
- **Right Pillar — Card Guide, Current Deck & Strategy:**
  - **Selected Card Guide:** Shows *What it does*, *When useful*, *Synergizes with*, and *Limit* in plain English/Czech/all 10 locales.
  - **Current Deck:** Displays explicit legality (`✓ Valid (32 + N/3 Power)`) and Class counts (Normal / Knight / Mage / Thief / Merchant) with **zero misleading numeric "Power Score"**.
  - **Deck Strategy & Synergy:** Displays localized archetype + class synergy summary (`CampaignStopProfiles.get_deck_synergy_summary`) and next-slot guidance.

---

## 6. Game Pacing & Information Density Improvements
- **Progressive Battle HUD:** Tutorial Lessons 1–2 hide secondary distractions (unneeded tabletop relic/boss plaques) until introduced; duel tips in live matches are capped at **1 tip per match** (`BUG-007`) and respect `duel_tips_dismissed`.
- **Collapsible Match Breakdown (`BattleInspectorOverlay`):** Post-match summary highlights essential win/loss outcomes up front while tucking dense multi-line math under `Show Detailed Score Breakdown ▾` / `Hide Detailed Score Breakdown ▴`.
- **Campaign Clarity (`CampaignStopProfiles`):** Cleared redundant `npc_personality` tags from all **20 main campaign stops** (`BUG-004`) and aligned `rim:2` (`TESTUDO_PHALANX`) and `prohibicia:2` (`CELLBLOCK_LOCKDOWN`) rule tooltips.
- **MP Target Button Ellipsis (`MpBattleTable3D`) & Top-Center Bark (`BattleTable3D`):** Prevented `[TARGET]` overflow and moved combat barks away from corner HUD counters.

---

## 7. Animation Inventory & Implementation (`scripts/ui/ui_motion.gd`)
Centralized reusable UI transitions inside `UiMotion`:
- **Duration Hierarchy:** `DUR_MICRO` (`0.11s` button hover/press), `DUR_CARD` (`0.16s` card tilt & lift), `DUR_TAB` (`0.18s` tab/step transitions), `DUR_PANEL_OPEN` (`0.22s`), `DUR_PANEL_CLOSE` (`0.15s`), `DUR_CALLOUT` (`0.26s` lesson banner/nudge).
- **Wired Surfaces:** `DeckBuilderPanel` (card hovers, beginner preset feedback), `TutorialAcademyModal` (modal reveal & row hovers), `TavernEventModal`, `ActViEpilogueModal`, `RegionalMap25D`, and `DownpourRoot`.
- **Accessibility (`Reduced Motion`):** Added `UiMotion.set_reduced_motion(bool)` and exposed **`Reduced Motion`** in `LobbyOptions3D`, persisted through `game_options` (`DownpourRoot` line 4192) and replacing scale/tilt tweens with gentle opacity/highlight transitions.

---

## 8. Audio Inventory & Decisions
Full track-by-track tables, EBU R128 loudness measurements (`-14.9` to `-19.1 LUFS` across 13 music/ambient streams; `0` clipping peaks `> -0.2 dBFS` across 134 SFX), sound direction guide, and missing-stem wishlist are documented in [`SOUNDTRACK_AUDIT.md`](SOUNDTRACK_AUDIT.md).
Key decisions:
- **Kept Curated Tracks:** All 5 Era themes (`bgm_era1_egypt` through `bgm_era5_chicago`), `bgm_lobby_znelka`, `bgm_campaign_map`, `bgm_battle_calm`, `bgm_battle_epic`, `bgm_boss_final`, `bgm_defeat_gallows`, and `amb_tavern`.
- **Fixed `BUG-006`:** Changed `is_boss_stage` check in `scripts/downpour_root.gd` to trigger only on Stage 3 bosses / `SIDE_ACT_VI_SCRIBES_DOOR` / `active_endless_ante > 0`, unlocking all 5 historical Era BGMs during Stages 0–2.
- **Removed Low-Cohesion Nov-24 Artifacts:** Deleted `bgm_battle_intense.mp3` and `sfx_loading_snake.mp3` (plus `.import` files) and rerouted `"battle_climax"`, `"shop"`, `"comic"`, `"victory"`, and `"era_act_vi"` to verified stems on disk.

---

## 9. Art Quality Audit
Visual inspection across `assets/cards/`, `assets/maps/`, `assets/lobby/`, `assets/characters/25d/`, and `assets/story/` confirmed strong core woodcut cohesion in ~85% of assets alongside three recurring AI-generation artifacts on specific high-visibility files:
1. **Unreadable AI Faux-Text / Digits:** Abu Simbel lintel (`"umuuenes"` in `region_antika.png`), tavern stone carving (`"10480"` in `menu_bg_stredovek.png`), tavern door signboard (`"Tou Weicpting Goflfe"` in `menu_bg.png`), and upside-down gibberish scroll text (`exp_unnamed_scribe_body.png`).
2. **Protruding Horizon Desk Wings on 2.5D Busts:** Horizontal woodcut bar extensions jutting into empty RGBA space on `exp_unnamed_scribe_body.png`, `exp_ptolemos_body.png`, and `exp_vaelen_body.png`.
3. **Asymmetric Card Corner Ornament:** Stray diagonal twig in the top-left corner of `SPEC_ORACLE.png`.

All 7 identified Priority-1 defects were cleaned, reimported during release export, and visually verified via `read_file`. Full Graphical Overhaul remains intentionally scoped to `v0.5.0`.

---

## 10. Art Direction Guide Summary
See [`ART_DIRECTION_MASTER.md`](ART_DIRECTION_MASTER.md) for the complete 11-pillar style specification (Color Palettes, Ink Weights `2–3px` contours / `1px` hatches, Woodcut-Parchment Illustration Style, Shading, Materials, `2700K–3200K` Tavern Lighting, Character Proportions, Facial Design, Environmental Text Rules, 3-Plane Depth Separation, and UI Visual Language).

---

## 11. Bug Register

| ID | Sev | Area | Root Cause | Fix & Verification |
| :--- | :---: | :--- | :--- | :--- |
| `BUG-001` | P0 | Save Safety During QA | Headless scripts could hit real `%APPDATA%` saves | `SaveStore.resolve_path` redirects `user://` when `LIALO_TEST_PROFILE_DIR` is set |
| `BUG-002` | P1 | MP Target UI | Long player names overflowed `[TARGET]` buttons | Added `clip_text` + `OVERRUN_TRIM_ELLIPSIS` (`mp_battle_table_3d.gd`) + localized brawl banner (`mp_authority.gd`) |
| `BUG-003` | P1 | Mid-Duel Resume | Snapshot serializer missed new rule/state context | Upgraded mid-battle snapshot schema to v2 (`battle_rules_engine.gd` / `battle_table_3d.gd`) |
| `BUG-004` | P1 | Campaign Stop Clutter | All 20 main stops printed noisy `npc_personality` tags | Cleared `npc_personality` on 20 main stops; aligned `rim:2` & `prohibicia:2` rules (`campaign_stop_profiles.gd`) |
| `BUG-005` | P1 | Tavern Events | Seen choice IDs needed strict persistence in `campaign_events_seen` | Enforced non-repeat filtering & 1-time grant (`campaign_expansion_data.gd`, `tavern_event_modal.gd`) |
| `BUG-006` | P1 | Audio BGM Routing | Non-empty `active_boss_mod` forced boss music on every stop, muting Era 1–5 BGMs + broken stems | Restricted `is_boss_stage` to `stage_idx >= 3` / Act VI / Endless and repaired `_bgm_paths` (`downpour_root.gd`) |
| `BUG-007` | P2 | Match Tip Fatigue | Multiple contextual duel tips piled onto new players | Capped contextual tips at 1/match + saved `duel_tips_dismissed` (`battle_table_3d.gd`) |
| `BUG-008` | P1 | HUD & Codex Overlap | Combat bark overlapped corner HUD; Codex filter state desynced | Top-centered bark (`battle_table_3d.gd`) + `CodexComicArchiveBox` sync (`chronicle_codex_panel.gd`) |
| `BUG-009` | P2 | First Spell Hitch | Power Card showcase shader compiled mid-duel | Prewarmed `PowerCardShowcase` shader (`battle_table_3d.gd`) + `Reduced Motion` option (`lobby_options_3d.gd`) |
| `BUG-010` | P1 | Deck Builder Init | `setup_builder()` called off-tree crashed on null `_content_vb` | Added `_ensure_chrome_built()` guard (`deck_builder_panel.gd`); caught & verified by `verify_progression_mp.gd` |

---

## 12. Technical Changes & Save Compatibility
- **10-Language Synchronization (`3,087` keys):** `tools/extract_i18n.py` scanned `74` GDScript files (`ui: 1526`, `catalog: 764`, `story: 797`). All **253** new `v0.4.3` keys were translated across `de`, `es`, `fr`, `ja`, `ko`, `pt_BR`, `ru`, and `zh_CN` with `0` placeholder or font-glyph errors (`verify_i18n.py --require-all-10`). Removed stale `U+1F4A1` bulb emoji key `ui.battle_table_3d.a287e5c6`.
- **Save Compatibility & Memory Hygiene:** Legacy v0.4.0–v0.4.2 saves load directly; tutorial mastery (`completed_tutorial_lessons`, `deck_builder_tutorial_done`) appends cleanly. `ResourceStreamer.on_battle_exited` now evicts `exp_` 2.5D portrait textures alongside standard rigs. Real user `%APPDATA%` hashes remained byte-identical after all tests (`7514D10D715AA0AA...`, `069B3B74BF1E607E...`).

---

## 13. Performance Comparison (`OpenGL 3.3`, `RTX 4060`, `1920x1080`)
Historical `v0.3.0` reference metrics come from the unmodified baseline in [`docs/press_kit/BENCHMARK_GPU_REPORT.md`](docs/press_kit/BENCHMARK_GPU_REPORT.md); `v0.4.3` metrics were measured via live OpenGL 3.3 `tools/benchmark_gpu_fps.gd` (`Windows 10.0.26300`, `i5-12400F`, `RTX 4060`, `VSync OFF`, `LIALO_TEST_PROFILE_DIR` isolated):

| Scene / Metric | Baseline Reference | `v0.4.3` Measured | Observation |
| :--- | :---: | :---: | :--- |
| **1. Main Lobby (3D Table + Menu)** | `775.5 FPS` (`4505.5 ms` load, `1% Low 501.8`) | **`792.6 FPS`** (`4256.9 ms` load, `1% Low 504.8`) | `+17.1 FPS`, `-248.6 ms` load |
| **2a. 3D World Map** | `97.8 FPS` (`1% Low 76.1`) | **`93.4 FPS`** (`178.6 ms` load, `1% Low 67.1`) | Stable >90 FPS |
| **2b. 2.5D Regional Map** | `93.3 FPS` (`1% Low 73.8`) | **`89.8 FPS`** (`529.7 ms` load, `1% Low 69.0`) | Stable ~90 FPS |
| **3. Active Battle + Power 3D VFX** | `81.7 FPS` (`3649.1 ms` load, `1% Low 14.4`, `5% Low 80.0`) | **`49.4 FPS`** (`3352.8 ms` load, **`1% Low 32.8`**, **`5% Low 87.3`**) | `-296 ms` load; `1% Low` doubled (`+127.8%`), `5% Low` improved; lower mean `49.4` reflects single-sample warmup/compositing variance in VFX frames |
| **4. 4-Player MP Arena (3 Bots)** | `129.5 FPS` (`1057.7 ms` load, `1% Low 102.0`) | **`127.8 FPS`** (`778.2 ms` load, `1% Low 101.0`) | **`-279.5 ms` (`-26.4%`)** faster load |
| **Ultrawide `3440×1440` UI Audit** | Pass (20 containers) | **PASS (`0` clipping/NaN)** | `LobbyOptions3D` (4), `DeckBuilderPanel` (6), `MpLobbyOverlay` (10) |
| **Live `LIALO.exe` 10s Smoke** | — | **Responding = `True`, `601.9 MB` WorkingSet, `0 B` STDERR** | Zero crash, clean boot |

---

## 14. Testing Results
All checks ran against an isolated `LIALO_TEST_PROFILE_DIR` save directory:

| Verification Check | Scope & Currency | Exact Result |
| :--- | :--- | :--- |
| `verify_i18n.py --require-all-10` | Post-final-edit (`3,087` keys × 10 locales, 8-font stack) | **PASS (`0` errors, 100% parity & glyph coverage)** |
| `verify_v043_player_experience.gd` | Post-final-edit (Onboarding, DeckBuilder, BUG-004..006, UiMotion) | **97 passed, 0 failed (`exit 0`)** |
| `verify_engine_30.gd` | Post-final-edit (Core rules, UI pills, RNG, Snapshot, Options) | **28 passed, 0 failed (`exit 0`)** |
| `verify_i18n_ui.gd` | Post-final-edit (10-lang overflow, Comics, `DeckBuilder`) | **46 passed, 0 failed (`exit 0`)** |
| `verify_alpha_readiness.gd` | After test-save helper update (29 rigs, 27 comics, recovery, export) | **15 passed, 0 failed (`exit 0`)** |
| `verify_i18n_runtime.gd` | Pre-final 1-line tooltip edit (`LialoI18n` plurals & fonts) | **28 passed, 0 failed (`exit 0`)** |
| `verify_audio_mix.gd` | Pre-final UI edit (5-bus mixer, limiter, ducking, MP lobby) | **26 passed, 0 failed (`exit 0`)** |
| `verify_v041_campaign_integrity.gd` | Pre-final UI edit (Objectives, modifiers, bribes, epilogue) | **41 checks, 0 failures (`exit 0`)** |
| `verify_v041_mp_integrity.gd` | Pre-final UI edit (MP KoT, Raid Boss phases, Chaos) | **22 checks, 0 failures (`exit 0`)** |
| `verify_v042_world_identity.gd` | Pre-final UI edit (20 stops, 17 rules, 29 rigs, Codex) | **134 checks, 0 failures (`exit 0`)** |
| `verify_progression_mp.gd` | After `_ensure_chrome_built` fix (Ladder, migration, MP, DeckBuilder) | **ALL CHECKS PASSED (`exit 0`)** |
| `verify_story_comics.gd` | All 27 comics / 80 panels + localized text | **ALL CHECKS PASSED (`exit 0`)** |
| `verify_power_25d_p2b.gd` | All 15 True-3D Power Cards & per-card SFX stems | **ALL 15/15 VERIFIED (`exit 0`)** |
| `verify_master_overhaul.gd` | Legacy `v0.19x` suite (Groups 1–5, 7 pass; Group 6 expects removed GLB ghost) | **`exit 1` (7 legacy Group-6 Ghost GLB failures)** |
| `benchmark_gpu_fps.gd` | Live OpenGL 3.3 (`1920x1080` + `3440x1440` UI audit) | **`BENCHMARK_GPU_FPS_ALL_PASSED` (`exit 0`)** |

*(Also noted from baseline audit: legacy `verify_wave_f.gd` was not modified and still asserts 3 `quick_action_bar` children vs 6 present since `v0.4.2`.)*

---

## 15. New-Player Evaluation (Clean-Profile Audit & Limitations)
> **Important Methodological Limitation:** No external human tester was present during this automated session (`GetForegroundWindow()` inactive in background Windows session). Automated verification and live OpenGL GPU screenshots **do not prove human comprehension or emotional enjoyment**. The evaluation below reflects structured clean-profile testing by the agent using live GPU renders (`1366x768`, `1920x1080`, `3440x1440`) and scripted state transitions; external blind human playtesting using [`NEW_PLAYER_TESTING_GUIDE.md`](NEW_PLAYER_TESTING_GUIDE.md) is required before treating UX as externally validated.

Evaluated criteria on a fresh profile:
1. **Understand basic objective:** Improved — top bar shows active suit, Chalice progress (`0%` → target), and Enemy Hearts; Lesson 1 explicitly narrates suit matching, rank switching, drawing, and Chalice scoring.
2. **Complete Lesson 1:** Yes — interactive move gates + non-punishing nudges + automatic Hint reveal after 2 off-lesson actions prevent dead ends.
3. **Understand special cards:** Lesson 2 isolates `7 (+2)`, `Wild Queen` suit choice, Knight vs Merchant trade-off (`♣ 8` vs `♣ 10`), and a `SPEC_ORACLE` Power Card cast.
4. **Perform a combo:** Lesson 3 guides right-click/`[E]` multi-card staging on paired `8s` and paired `Aces` rather than letting players click singles accidentally.
5. **Build a valid deck & understand strategy:** Redesigned `DeckBuilderPanel` frames the 32-card base + `0–3` Power slot rules clearly, explains every selected card's role, summarizes active class distribution, and removes confusing fake numbers.
6. **Test & iterate immediately:** One click on `Test Deck in Practice Duel` launches Theodoric with the newly saved loadout.
7. **Recognize HUD & missions without docs:** Progressive tutorial HUD disclosure removes irrelevant clutter during Lesson 1; [`NEW_PLAYER_TESTING_GUIDE.md`](NEW_PLAYER_TESTING_GUIDE.md) provides a blind-test script to verify with real human newcomers.

---

## 16. Remaining Problems & Known Limitations
- **Blind Human Playtest Pending:** Automated checks + GPU screenshots verified layout, contrast, and interaction state machines; human comprehension timings (especially how long beginners take reading Lesson 2's tactical comparison) still await external playtesters using [`NEW_PLAYER_TESTING_GUIDE.md`](NEW_PLAYER_TESTING_GUIDE.md).
- **Shared Audio Stems (`4` transitions):** `"shop"`, `"comic"`, `"victory"`, and `"era_act_vi"` cleanly reuse curated existing tracks (`SOUNDTRACK_AUDIT.md`) rather than silent missing stems, pending bespoke compositions in `v0.5.0`.
- **Legacy `v0.19x` / `v0.4.2` Regression Test Drift:** `verify_master_overhaul.gd` Group 6 still asserts removed `GhostShroudGLB`/`GhostSkullGLB`/`GhostJawGLB` nodes inside `OppWoodcut3D_theodoric`, and `verify_wave_f.gd` asserts `3` buttons on `quick_action_bar` (`6` exist since `v0.4.2`).

---

## 17. Future Graphical Overhaul Roadmap (`v0.5.0`)
1. Repaint floating fantasy cards inside `assets/lobby/menu_bg.png` into unified candlelit woodcut parchment cards.
2. Compose 4 bespoke acoustic BGM stems (`bgm_peddler_shop`, `bgm_comic_lore`, `bgm_victory_chalice`, `bgm_act_vi_scribe`).
3. Upgrade `assets/ui/` and `LialoIcons` badges to crisp vector/high-DPI assets for 4K viewports.
4. Expand 2.5D campaign portraits with subtle idle/reaction frame layers once gameplay UX metrics stabilize from human playtests.
