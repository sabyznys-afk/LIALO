# LIALO Post-Merge Milestone (`v0.5.1`) — Executive Report

**Repository:** `sabyznys-afk/LIALO`  
**Development Branch:** `feat/post-merge-milestone-v051` (branched cleanly off `feat/campaign-overhaul-renaissance` @ `908dc9e`)  
**Reference Ancestors (`UNTOUCHED`):** `main` (`600325c`), PR #5 `fix/performance-release-jan-2027` (`5b1be28`), PR #6 `art/human-artist-review-gallery` (`aa905ea`)  
**Engine / GPU Test Target:** Godot `4.7.2.stable`, `GL Compatibility / OpenGL 3.3`, Windows x64, `NVIDIA GeForce RTX 4060` (`610.88`)  

---

## 1. Milestone Outcome & Gate Verdict

**Verdict:** **READY FOR OWNER REVIEW** *(technical code, progression integrity, suit art pipeline, end-to-end UX regression coverage, and dual-res OpenGL 3.3 QA all green; `main` untouched; human playtest and owner/artist visual sign-off pending).*

| Area | What Changed on `feat/post-merge-milestone-v051` | Commit | Verified Result |
|---|---|---|---|
| **Campaign Progression & G1 QA Repair** | Fixed 3 real progression bugs in [`scripts/downpour_root.gd`](../../scripts/downpour_root.gd) (`city_stars` key collision across 10 encounters, tutorial match leak into `era_stage`/`era_encounter_idx`/`completed_encounters`, and Boss replay re-triggering interlude/Ascension + Ascension reset leaving stale `era_encounter_idx`/`completed_encounters`); updated [`tools/verify_campaign_g1.gd`](../../tools/verify_campaign_g1.gd) to validate lazy World3D boot explicitly. | `d9888f7` | Automated Tested (`G1=0`, `UX=0`, `CO=0`, `V042=0`) |
| **Regional Diorama Lighting & Contrast** | Tuned sun intensity, ambient colors, and terrain vertex albedo across `stredovek`, `antika`, `rim`, and `prohibicia` in [`scripts/ui/regional_env_diorama_25d.gd`](../../scripts/ui/regional_env_diorama_25d.gd) while preserving `<= 2` active lights, `MultiMeshInstance3D` instancing, and `MeshBatchHelper` batching (`151–186` dc `< 450`). | `7bf18e4` | Visually Inspected (`1366×768` & `1920×1080` PNGs) + Automated Tested |
| **Suit Art Pipeline & Relics Reconciliation** | Updated [`tools/human_art_ingest.py`](../../tools/human_art_ingest.py) (`Path(__file__).resolve().parent.parent` portability, non-destructive `asset_manifest.json` preservation, margin phone-shadow hairline suppression, `*_candidate_32px.png`, `*_scale_card_check.png` `128/64/32px` + `VII` card corners); updated [`docs/art_review/suits/index.md`](../../docs/art_review/suits/index.md) and aligned [`docs/art_review/relics/index.md`](../../docs/art_review/relics/index.md) with the frozen Approved baseline. Zero production PNGs touched. | `3bce8aa` | Script Executed (`exit 0`) + All 4 scale sheets Visually Inspected |
| **End-to-End Player Journey UX Suite** | Created [`tools/verify_player_journey_ux.gd`](../../tools/verify_player_journey_ux.gd) (**24 checks**) covering Main Menu lazy boot through Tutorial (4 lessons), Deck Builder, Atlas, Maps, Bug 1/2/3 regressions, Act VI epilogue, Shop, Shader-Free Comics, and MP 4 modes; registered `campaign-g1`, `campaign-overhaul`, `player-journey-ux` in [`tools/run_all_verifiers_headless.gd`](../../tools/run_all_verifiers_headless.gd). | `2890ce0` | Automated Tested (**24/24 PASS**, CORE aggregate **6/6 PASS**) |
| **Full Regression & Dual-Res OpenGL 3.3 QA** | Executed all `12/12` headless verification suites (`0` failures), `verify_toolchain.py --secret-scan --fresh-env` (`0` secrets), and fresh-profile OpenGL 3.3 GPU captures at `1366×768` and `1920×1080` (`151–186` map dc `< 450`, `797` live battle dc `< 900`, `1.66s–2.47s` boot `< 5s`). | Final milestone commit | Automated Tested + Visually Inspected |

---

## 2. Deliverable Suite Index (`reports/next_milestone/`)

- [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) — Subsystem status matrix with file paths, test coverage, screenshot references, and limitations.
- [TECHNICAL_FINDINGS.md](TECHNICAL_FINDINGS.md) — Root-cause analysis of Graphify's 112,268-line `graph.json` minification diff, PR #5/PR #6 architecture notes, disabled verifier findings (`verify_master_overhaul.gd`, `verify_gameplay_overhaul.gd`), Steamworks isolation status, and progression fixes.
- [ART_INTEGRATION_REPORT.md](ART_INTEGRATION_REPORT.md) — `128px / 64px / 32px` hand-drawn suit check findings, `exp_*` `25d_multi/` 4-layer audit, regional map contrast pass, and frozen Relic reconciliation.
- [UX_AUDIT.md](UX_AUDIT.md) — Full player loop audit, progression bug closures, `GameplayVisualGrammar` canonical `10/15 = 66.7%` metric, and `verify_player_journey_ux.gd` results.
- [QA_RESULTS.md](QA_RESULTS.md) — Complete ledger across 12 headless suites, CORE runner, toolchain scan, and dual-resolution OpenGL 3.3 metrics with strict evidence labels.
- [REMAINING_BACKLOG.md](REMAINING_BACKLOG.md) — Actionable owner sign-off, foreground human playtesting, artist painting waves, Steamworks Partner onboarding, and WAN multiplayer testing.
