# LIALO — Playtest Telemetry & Player Experience Validation Report

## 1. Starting State & Branch Isolation

- **Worktree:** `D:\downpour-godot-wt-playtest-telemetry`
- **Branch:** `feat/playtest-telemetry`
- **Base Commit:** `a89671e4b0fde23ed0a12fffb7c98c577c0012c5` (`fix/phase-b-stabilization`)
- **PR #8 Scope Audit:** See `PR_REVIEW_SCOPE_REPORT.md` (`main` `ef255ea` → `fix/phase-b-stabilization` `a89671e`: `90` commits / `2,271` files, of which `86` commits / `2,234` files are inherited from `feat/ch1-bw-motion-comics`). PR #8 was **not** modified, merged, or closed.
- **Preserved baselines:** `main`, `release/v0.5.0-rc`, `fix/phase-b-stabilization`, all Phase A/B baseline reports (`git diff a89671e` clean), and `PHASE_B_STABILIZATION_REPORT.md` (addendum appended preserving historical notes).

---

## 2. Implemented Systems

1. **Core Offline Logger & Bug Reporter:** `scripts/core/playtest_telemetry.gd` (`class_name PlaytestTelemetry`)
   - Strictly disabled by default; opt-in via **Options → Playtest Mode: ON**, `--playtest-mode`, or `LIALO_PLAYTEST_MODE=1`.
   - Anonymous `Crypto` hex `session_id` (zero gameplay RNG touch), `schema_version = 1`, flushed JSONL per event under `user://playtest_sessions/` (`LIALO_TEST_PROFILE_DIR` / `LIALO_PLAYTEST_DIR` isolated).
   - All **20 required event types** recorded (`session_started` → `feedback_submitted`).
   - Recursive PII & hidden-AI sanitizer (`email`, `ip`, `username`, `machine_id`, `ai_hand`, `draw_pile`, user home path redaction).
   - 25-event public ring buffer + local bug report JSON writer (`bug_reports/bug_*.json`, optional screenshot, zero upload, never loses current run).
   - Resilient JSONL recovery loader skipping corrupted/truncated lines and detecting interrupted sessions.
2. **Optional Post-Encounter Feedback Modal:** `scripts/ui/playtest_feedback_modal.gd` (`8` ratings `1–10`, `5` optional text prompts incl. *"What is the single biggest thing that would make you want to play LIALO again?"*, Skip / Submit, `MOUSE_FILTER_IGNORE` when hidden).
3. **In-Duel `[F9]` Local Bug Report Modal:** `scripts/ui/playtest_bug_report_modal.gd` (compact modal, optional screenshot checkbox, resumes duel cleanly).
4. **Game Wiring:** `scripts/lialo_catalog.gd`, `scripts/lobby_options_3d.gd`, `scripts/downpour_root.gd`, `scripts/ui/deck_builder_panel.gd` (`selected_preset_id`), and `scripts/battle_table_3d.gd` (`24` surgical edits; Victory/Defeat `✦ Playtest Feedback` button & HUD `Report Issue [F9]` button visible only in Playtest Mode). Existing `GameplayAnalytics` kept intact.
5. **Offline Python Analyzer:** `tools/analyze_playtest_sessions.py` (pure Python 3 stdlib, zero internet/CDN, generates `playtest_summary.json`, `playtest_events.csv`, `playtest_sessions.csv`, `PLAYTEST_ANALYSIS_REPORT.md`, `playtest_dashboard.html`; strictly separates `source == "human"` from synthetic/test data).
6. **Documentation & 6-Session Protocol:** `PR_REVIEW_SCOPE_REPORT.md`, `PLAYTEST_TELEMETRY_SPEC.md`, `PLAYTEST_EVENT_SCHEMA.md`, updated `PHASE_B_HUMAN_PLAYTEST.md`, auditable addendum in `PHASE_B_STABILIZATION_REPORT.md`.

*(No new cards, relics, classes, encounters, campaign eras, or Phase C economy changes were added.)*

---

## 3. Automated Verification Results

| Gate | Result | Exit | Notes |
| :--- | :---: | :---: | :--- |
| `verify_playtest_telemetry.gd` (normal + `--verbose`) | **`20 passed, 0 failed`** | `0` | All 20 events, seq 1..20, zero PII/AI hand, RNG invariance, corrupt/interrupted recovery, bug report, modal UI smoke, **0 leaks** *(1 intentional `Parse JSON failed` log from `{TRUNCATED GARBAGE` recovery test)* |
| `verify_phase_b_combo_and_presets.gd` | **`90 passed, 0 failed`** | `0` | Symmetrical combos, `MAGE`/`THIEF`, presets, 55 encounters |
| `verify_phase2_gameplay.gd` | **`54 passed, 0 failed`** | `0` | `GameplayAnalytics` intact |
| `verify_pre_playtest_gameplay.gd` | **`39 passed, 0 failed`** | `0` | **0 leaks**, **0 `opp_antika_*.png` warnings** |
| `verify_gameplay_overhaul.gd` | **7/7 groups & 6 shots** | `0` | Headless screenshot skips expected |
| `verify_campaign_encounters.gd` | **`695 passed, 0 failed`** | `0` | 50 encounters validated |
| `verify_v0431_tutorial_recovery.gd` | **`49 passed, 0 failed`** | `0` | All 4 lessons + Practice Duel |
| `verify_battle_redesign.gd` | **All checks passed** | `0` | Zero GLB warnings |
| `simulate_gameplay_balance.gd` (`20260401`, `20260501`, `20260601`) | **`810/810` (`270/270 × 3`)** | `0` | `0` softlocks, `0` invalid, `0` turn caps — bit-identical to Phase B stabilization |
| `tools/analyze_playtest_sessions.py` (temp fixture self-test) | **PASS** | `0` | `human=1`, `synthetic_excluded=1`, `corrupted_lines=1`, `avg_enjoyment=9.0`, zero synthetic leakage into HTML/JSON |
| `python tools/verify_i18n.py --require-all-10` | **PASS** | `0` | `0` errors, `3,849` keys, `10/10` locales |
| `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` | **PASS** | `0` | `0` leaked credentials |
| Godot `--headless --import --quit` | **PASS** | `0` | `11m24s`, registered `PlaytestTelemetry`, `PlaytestFeedbackModal`, `PlaytestBugReportModal` |

---

## 4. Playtest Builds & OpenGL 3.3 Visual Inspection

- **Prior pre-telemetry EXE verified present:** `D:\downpour-godot-wt-core-gameplay-phase-b\build\windows\phase_b_playtest\LIALO.exe` (`868,151,624` bytes / `827.93 MB`, built 2026-12-27 from `fix/phase-b-stabilization`).
- **New telemetry-enabled EXE (`feat/playtest-telemetry`):** `D:\downpour-godot-wt-playtest-telemetry\build\windows\playtest_telemetry\LIALO.exe` (`827.97 MB`, `PT_EXPORT_EXIT=0`, `0` export errors/warnings; 10s isolated OpenGL smoke launch with `--playtest-mode`: **`SMOKE_ALIVE_AT_10S=True`**, zero crash).
- **OpenGL 3.3 GPU Modal Captures (`1600×900`, RTX 4060, `PT_GPU2_EXIT=0`):**
  - `1600x900_playtest_feedback_modal.png`: Obsidian Slate & brass border, crisp 8 sliders (`5 / 10` gold readouts), scrollable text prompts, Skip / Submit buttons, zero overlap.
  - `1600x900_playtest_bug_modal.png`: Crimson-trimmed Obsidian Slate modal, metadata line, description box, screenshot checkbox, Cancel / Save Local Report buttons.
  - `1600x900_options_playtest_toggle.png`: **`Playtest Mode | ON`** aligned cleanly under `Reduced Motion` on the right parchment page of the 3D Options book.

---

## 5. Human Playtesting & Remaining Limitations

- **Human Playtesting Status:** **Pending user testing.** Zero real human sessions exist yet; no synthetic data has been recorded as human feedback.
- **Known Limitations:**
  - Late-era economy snowball (`stredovek 98.1%`, `objavy 98.7–99.2%`, `prohibicia 98.9–99.5%`) intentionally deferred to Phase C pending human playtest data.
  - `PlaytestTelemetry.load_session_jsonl()` triggers Godot's built-in `ERROR: Parse JSON failed` console message when encountering a deliberately corrupted line (the loader handles it safely and increments `corrupted_lines`).
  - `build/windows/playtest_telemetry/LIALO.exe` is gitignored and local to this workstation.
  - Do **not** merge PR #8 or `feat/playtest-telemetry` until human playtest sessions are reviewed.
