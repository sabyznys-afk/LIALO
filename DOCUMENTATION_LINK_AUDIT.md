# LIALO — Documentation Link Audit (`release/v0.5.0-rc`)

**Baseline SHA:** `ef255ea094ab0b345efd5449eb02efbba21e6c28` (`origin/main`)  
**Audit Date:** 2026-12-27  
**Scope:** Root `*.md` files and all `docs/**/*.md` files (excluding fenced code blocks).

---

## 1. Summary Metrics

| Metric | Count |
| :--- | ---: |
| Markdown files scanned | **`23`** |
| Total local links checked | **`60`** |
| Valid relative links | **`32`** |
| **Broken relative links** | **`23`** |
| Hardcoded local absolute `file:///` links | **`5`** |
| External links (`http`/`https`/`mailto`) | `0` |

### Per-File Breakdown

| File | Local Links | Valid | Broken | Local Abs `file:///` |
| :--- | ---: | ---: | ---: | ---: |
| `AGENTS.md` | `12` | `12` | `0` | `0` |
| `README.md` | `19` | `11` | **`8`** | `0` |
| `TO-DO-LIST.md` | `11` | `1` | **`10`** | `0` |
| `docs/LORE_BIBLE.md` | `4` | `0` | `0` | **`4`** |
| `docs/ai-studio/FEEDBACK_AND_CORRECTION_GUIDE.md` | `1` | `1` | `0` | `0` |
| `docs/ai-studio/NEVER_GET_TO_BACKLOG.md` | `1` | `1` | `0` | `0` |
| `docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md` | `2` | `1` | `0` | `1` *(placeholder example `file:///...`)* |
| `docs/ai-studio/PROJECT_CONTEXT.md` | `5` | `0` | **`5`** | `0` |
| `docs/development/CAMPAIGN_STORYLINE_MASTER.md` | `2` | `2` | `0` | `0` |
| `docs/development/EGYPT_HORIZON_TODO.md` | `2` | `2` | `0` | `0` |
| `docs/development/GLOBE_AND_EGYPT_REFINEMENT_PLAN.md` | `1` | `1` | `0` | `0` |

---

## 2. Complete List of Broken Relative Links (`23`)

| # | Source (`file:line`) | Link Text | Target Path | Reason | Assigned Phase 1 Fix |
| ---: | :--- | :--- | :--- | :--- | :--- |
| 1 | `README.md:8` | Art Review Portal | `docs/art_review/README.md` | File absent on `main` (images exist under `docs/art_review/assets/`) | Remove link or point to existing docs/create portal |
| 2 | `README.md:8` | Complete Comics Gallery (27 Sequences) | `docs/art_review/comics/COMICS_GALLERY.md` | File absent on `main` | Remove/replace link in README rewrite |
| 3 | `README.md:8` | Complete Character Gallery (29 Rigs) | `docs/art_review/characters/CHARACTER_GALLERY.md` | File absent on `main` | Remove/replace link in README rewrite |
| 4 | `README.md:8` | Suit Symbols Usage Map | `docs/art_review/suits/SYMBOL_USAGE_MAP.md` | File absent on `main` | Remove/replace link in README rewrite |
| 5 | `README.md:8` | Critics & Press Dossier | `docs/press_kit/LIALO_CRITICS_REVIEW_DOSSIER.md` | File absent on `main` (`docs/press_kit/` only holds `audio/*.mp3`) | Remove link or restore dossier |
| 6 | `README.md:8` | Real GPU FPS Benchmark | `docs/press_kit/BENCHMARK_GPU_REPORT.md` | File absent on `main` | Replace with verified Phase 7 `PERFORMANCE_BASELINE.md` |
| 7 | `README.md:8` | Audio Samples (4 MP3s) | `docs/press_kit/audio/README_AUDIO_SAMPLES.md` | File absent on `main` | Remove link or add index for the 4 MP3s |
| 8 | `README.md:20` | See Full 16-Shot Dossier | `docs/press_kit/LIALO_CRITICS_REVIEW_DOSSIER.md` | File absent on `main` | Replace with current release screenshots |
| 9 | `TO-DO-LIST.md:3` | `V050_PRODUCTION_TRACKER.md` | `V050_PRODUCTION_TRACKER.md` | File absent on `main` | Update header to point to real files |
| 10 | `TO-DO-LIST.md:3` | `V050_FINAL_QA_REPORT.md` | `V050_FINAL_QA_REPORT.md` | File absent on `main` | Update header to point to real files |
| 11 | `TO-DO-LIST.md:4` | `docs/MASTER_PLAN_V0431_TUTORIAL_RECOVERY.md` | `docs/MASTER_PLAN_V0431_TUTORIAL_RECOVERY.md` | File absent on `main` | Mark historical / remove dead link |
| 12 | `TO-DO-LIST.md:5` | `LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md` | `LIALO_PLAYER_EXPERIENCE_OVERHAUL_REPORT.md` | File absent on `main` | Mark historical / remove dead link |
| 13 | `TO-DO-LIST.md:6` | `NEW_PLAYER_TESTING_GUIDE.md` | `NEW_PLAYER_TESTING_GUIDE.md` | File absent on `main` | Point to `docs/alpha/README_TESTERS_CZ_EN.txt` or new guide |
| 14 | `TO-DO-LIST.md:7` | `SOUNDTRACK_AUDIT.md` | `SOUNDTRACK_AUDIT.md` | File absent on `main` | Point to Phase 5 `AUDIO_QA_REPORT.md` |
| 15 | `TO-DO-LIST.md:8` | `docs/archive/` | `docs/archive/` | Directory absent on `main` | Remove dead link |
| 16 | `TO-DO-LIST.md:2363` | `V050_IMPLEMENTATION_REPORT.md` | `V050_IMPLEMENTATION_REPORT.md` | File absent on `main` | Remove/annotate historical reference |
| 17 | `TO-DO-LIST.md:2414` | `docs/SOCIAL_MEDIA_CONTENT_PLAN.md` | `docs/SOCIAL_MEDIA_CONTENT_PLAN.md` | File absent on `main` | Remove/annotate historical reference |
| 18 | `TO-DO-LIST.md:2414` | `docs/SFX_GENERATION_LIST.md` | `docs/SFX_GENERATION_LIST.md` | File absent on `main` | Point to `docs/ai-studio/AUDIO_AND_ELEVENLABS_PROMPTS.md` |
| 19 | `docs/ai-studio/PROJECT_CONTEXT.md:52` | `LIALO_TUTORIAL_PLAYTEST_GUIDE.md` | `../../LIALO_TUTORIAL_PLAYTEST_GUIDE.md` | File absent on `main` | Refresh snapshot links in Phase 1 |
| 20 | `docs/ai-studio/PROJECT_CONTEXT.md:53` | `V050_FINAL_QA_REPORT.md` | `../../V050_FINAL_QA_REPORT.md` | File absent on `main` | Refresh snapshot links in Phase 1 |
| 21 | `docs/ai-studio/PROJECT_CONTEXT.md:53` | `CHANGELOG.md` | `../../CHANGELOG.md` | File absent on `main` | Create `CHANGELOG.md` in Phase 1 |
| 22 | `docs/ai-studio/PROJECT_CONTEXT.md:53` | `V050_VISUAL_GOLD_STANDARD.md` | `../../V050_VISUAL_GOLD_STANDARD.md` | File absent on `main` | Remove/point to `ART_DIRECTION_MASTER.md` |
| 23 | `docs/ai-studio/PROJECT_CONTEXT.md:53` | `V050_PLAYTEST_CHECKLIST.md` | `../../V050_PLAYTEST_CHECKLIST.md` | File absent on `main` | Remove/replace in Phase 1 |

---

## 3. Hardcoded Local `file:///` Links (`5`)

These links break on GitHub and any machine that does not match `d:/downpour-godot/`:

| # | Source (`file:line`) | Link Text | Target | Phase 1 Action |
| ---: | :--- | :--- | :--- | :--- |
| 1 | `docs/LORE_BIBLE.md:3` | `campaign_story_data.gd` | `file:///d:/downpour-godot/scripts/campaign/campaign_story_data.gd` | Convert to `../scripts/campaign/campaign_story_data.gd` |
| 2 | `docs/LORE_BIBLE.md:3` | `lialo_catalog.gd` | `file:///d:/downpour-godot/scripts/lialo_catalog.gd` | Convert to `../scripts/lialo_catalog.gd` |
| 3 | `docs/LORE_BIBLE.md:3` | `mp_config.gd` | `file:///d:/downpour-godot/scripts/mp/mp_config.gd` | Convert to `../scripts/mp/mp_config.gd` |
| 4 | `docs/LORE_BIBLE.md:3` | `TUTORIAL_DESIGN.md` | `file:///d:/downpour-godot/docs/TUTORIAL_DESIGN.md` | Target also absent on `main`; remove or create |
| 5 | `docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md:17` | `filename` | `file:///...` | Template placeholder (leave as formatting example) |

---

## 4. Major Documentation Contradictions Observed

1. **`README.md` (`Closed Beta v0.3.0`)** vs **`TO-DO-LIST.md` (`v0.5.0 Visual Renaissance RC`)** vs **`scripts/lialo_catalog.gd` (`Visual Renaissance v0.5.0`)** vs **`docs/ai-studio/PROJECT_CONTEXT.md` (`Campaign Visual Quality Overhaul` / mentions `main` = `v0.5.1`)** vs **`AGENTS.md` (states baseline `v0.4.3.1`)**.
2. **`docs/alpha/README_TESTERS_CZ_EN.txt`** still says `Closed Beta v0.3.0` and instructs users to extract `LIALO_ClosedBeta_v0.3.0`.
3. **`Exportuj_Hru.bat`** echoes `LIALO Closed Beta v0.3.0` and writes to `build\windows\LIALO.exe`, while `export_presets.cfg` writes to `build/windows/v0.5.0/LIALO.exe`.
4. **`PLAY_LIALO_DIRECT_GLOBE.bat`** and **`PLAY_LIALO_GLOBE_EGYPT_ROME.bat`** hardcode `C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\...` and `D:\downpour-godot-wt-globe`.
5. **`docs/media/*.jpg`** showcase screenshots are outdated (`v0.3.0` era) and must be recaptured in Phase 1 / Phase 4 before marketing/README reuse.
