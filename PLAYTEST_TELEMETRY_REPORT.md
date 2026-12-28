# LIALO — Playtest Telemetry & Player Experience Validation Report

## 1. Starting State & Branch Isolation

- **Worktree:** `D:\downpour-godot-wt-playtest-telemetry`
- **Branch:** `feat/playtest-telemetry`
- **Base Commit:** `a89671e4b0fde23ed0a12fffb7c98c577c0012c5` (`fix/phase-b-stabilization`)
- **PR #8 Scope Audit:** See `PR_REVIEW_SCOPE_REPORT.md` (`main` `ef255ea` → `fix/phase-b-stabilization` `a89671e`: `90` commits / `2,271` files, of which `86` commits / `2,234` files are inherited from `feat/ch1-bw-motion-comics`). PR #8 was **not** modified, merged, or closed.
- **Preserved baselines:** `main`, `release/v0.5.0-rc`, `fix/phase-b-stabilization`, all Phase A/B baseline reports, and `PHASE_B_STABILIZATION_REPORT.md` (addendum appended preserving historical notes).

---

## 2. Implemented Systems & Hardening

1. **Core Offline Logger & Bug Reporter:** `scripts/core/playtest_telemetry.gd` (`class_name PlaytestTelemetry`)
   - Strictly disabled by default; opt-in via **Options → Playtest Mode: ON**, `--playtest-mode`, or `LIALO_PLAYTEST_MODE=1`.
   - Anonymous `Crypto` hex `session_id` (zero gameplay RNG touch), `schema_version = 1`, flushed JSONL per event under `user://playtest_sessions/` (`LIALO_TEST_PROFILE_DIR` / `LIALO_PLAYTEST_DIR` isolated).
   - All **20 required event types** recorded (`session_started` → `feedback_submitted`).
   - **Strict Source Classification (Hardened):** `VALID_SOURCES = ["human", "simulation", "test"]`, `normalize_source()`, `_source = "unknown"`, `start_session(..., source: String = "unknown")` **never** coerces missing/empty/invalid sources to `"human"`. `load_session_jsonl()` inspects **every** event in a session, reporting `source_valid`, `source_conflict`, `sources_seen`, and `invalid_source_events` (mixed sources become `"conflict"`).
   - **Best-Effort Privacy Redaction:** Recursively strips disallowed keys (`email`, `ip`, `ip_address`, `username`, `user_name`, `hostname`, `host_name`, `machine_id`, `device_id`, `player_name`, `os_user`, `ai_hand`, `hidden_hand`, `rival_hand`, `draw_pile`, `deck_contents`, `unrevealed_cards`) and applies regex redaction for OS user home paths (`<redacted_user_path>`), email-like strings (`<redacted_email>`), and IPv4 strings (`<redacted_ip>`). **Free-text fields are NOT guaranteed completely PII-free.**
   - 25-event public ring buffer + local bug report JSON writer (`bug_reports/bug_*.json`, optional screenshot, zero upload, never loses current run).
   - Resilient JSONL recovery loader skipping corrupted/truncated lines and detecting interrupted sessions.
2. **Optional Post-Encounter Feedback Modal:** `scripts/ui/playtest_feedback_modal.gd` (`8` ratings `1–10`, `5` optional text prompts incl. *"What is the single biggest thing that would make you want to play LIALO again?"*, visible EN/CS warm-gold non-PII privacy reminder, Skip / Submit, `MOUSE_FILTER_IGNORE` when hidden).
3. **In-Duel `[F9]` Local Bug Report Modal:** `scripts/ui/playtest_bug_report_modal.gd` (compact modal, visible EN/CS non-PII privacy reminder, optional screenshot checkbox, resumes duel cleanly).
4. **Game Wiring:** `scripts/lialo_catalog.gd`, `scripts/lobby_options_3d.gd`, `scripts/downpour_root.gd`, `scripts/ui/deck_builder_panel.gd` (`selected_preset_id`), and `scripts/battle_table_3d.gd` (explicitly passes `source="human"` on live playtest sessions; Victory/Defeat `✦ Playtest Feedback` button & HUD `Report Issue [F9]` button visible only in Playtest Mode). Existing `GameplayAnalytics` kept intact.
5. **Offline Python Analyzer & Unit Tests:** `tools/analyze_playtest_sessions.py` + `tools/test_analyze_playtest_sessions.py`
   - Pure Python 3 stdlib, zero internet/CDN, generates `playtest_summary.json`, `playtest_events.csv`, `playtest_sessions.csv` (with `source_valid`, `source_conflict`, `sources_seen`, `invalid_source_events`, `rejection_reason`), `PLAYTEST_ANALYSIS_REPORT.md`, and `playtest_dashboard.html`.
   - Reads JSONL with `encoding="utf-8-sig"` so Windows PowerShell/Notepad UTF-8 BOM headers never corrupt line 1.
   - Strictly computes all human metrics/feedback/dashboard output from unanimous `source == "human"` sessions only; isolates valid `simulation`/`test` sessions, `unknown` sessions, and `conflict` sessions (`Isolated / Rejected Sessions` section).
6. **Documentation & 6-Session Protocol:** `PR_REVIEW_SCOPE_REPORT.md`, `PLAYTEST_TELEMETRY_SPEC.md`, `PLAYTEST_EVENT_SCHEMA.md`, updated `PHASE_B_HUMAN_PLAYTEST.md` (with Tester Quick-Start Guide), auditable addendum in `PHASE_B_STABILIZATION_REPORT.md`.

*(No new cards, relics, classes, encounters, campaign eras, or Phase C economy changes were added.)*

---

## 3. Automated Verification Results (Final Hardened Run)

| Gate | Result | Exit | Notes |
| :--- | :---: | :---: | :--- |
| `tools/verify_playtest_telemetry.gd` (`--verbose`) | **`31 passed, 0 failed`** | `0` | Opt-in default-off, 20 events, seq 1..20, strict `unknown`/`conflict`/omitted/invalid/`test` source checks, path/email/IPv4 redaction, zero hidden AI hand, RNG invariance, corrupt/interrupted recovery, bug report, modal UI smoke, **0 leaks** *(1 intentional `Parse JSON failed` log from `{TRUNCATED GARBAGE` recovery test)* |
| `tools/test_analyze_playtest_sessions.py` | **`5/5 tests OK`** (`0.832s`) | `0` | Missing source, invalid sources (`bot`/`""`/`None`/`42`), mixed sources (`human`+`simulation`, `human`+missing, `simulation`+`test`), corrupt/truncated JSONL & all-corrupt file, valid separation, case/whitespace normalization, UTF-8 BOM, zero external `http://`/`https://` links |
| Mixed-fixture BOM CLI e2e (`analyze_playtest_sessions.py`) | **PASS** | `0` | `human=1 \| synthetic_excluded=1 \| unknown_isolated=1 \| conflict_isolated=1 \| corrupted_lines=0` |
| `verify_phase_b_combo_and_presets.gd` | **`90 passed, 0 failed`** | `0` | Symmetrical combos, `MAGE`/`THIEF`, presets, 55 encounters |
| `verify_phase2_gameplay.gd` | **`54 passed, 0 failed`** | `0` | `GameplayAnalytics` intact |
| `verify_pre_playtest_gameplay.gd` (`--verbose`) | **`39 passed, 0 failed`** | `0` | **0 leaks**, **0 `opp_antika` warnings** |
| `verify_gameplay_overhaul.gd` | **7/7 groups & 6 shots** | `0` | Headless screenshot skips expected |
| `verify_campaign_encounters.gd` | **`695 passed, 0 failed`** | `0` | 50 encounters validated |
| `verify_v0431_tutorial_recovery.gd` | **`49 passed, 0 failed`** | `0` | All 4 lessons + Practice Duel |
| `verify_battle_redesign.gd` | **All checks passed** | `0` | Zero GLB warnings |
| `simulate_gameplay_balance.gd` (`--seed 20260401`, `20260501`, `20260601`) | **`810/810` (`270/270 × 3`)** | `0` | `0` softlocks, `0` invalid, `0` turn caps — distinct per-seed stats (`traveler win=86.7%/90.0%/92.2%`, `classic=84.4%/86.7%/80.0%`, `master=81.1%/81.1%/75.6%`) |
| `python tools/verify_i18n.py --require-all-10` | **PASS** | `0` | `0` errors, `3,849` keys, `10/10` locales |
| `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` | **PASS** | `0` | `0` leaked credentials |
| Offline zero-network scan | **PASS** | `0` | Zero `HTTPRequest`/`HTTPClient`/`urllib`/`requests`/`socket`/external URLs in telemetry & analyzer |
| Godot `--headless --import --quit` | **PASS** | `0` | `15m30s`, `939` steps, **`0` errors**, **`0` `opp_antika` warnings** |
| Windows Desktop Release Export | **PASS** | `0` | `868,192,160` bytes (`827.97 MB`, `1m13s`) |
| Exported EXE 10s OpenGL Smoke Launch (`--playtest-mode`) | **PASS** | `0` | `SMOKE_PID=14736 SMOKE_ALIVE_AT_10S=True`, isolated profile |

*(Full local run logs saved under `reports/playtest_telemetry/`.)*

---

## 4. Playtest Build & OpenGL 3.3 Visual Inspection

- **Telemetry-enabled EXE (`feat/playtest-telemetry`):** `D:\downpour-godot-wt-playtest-telemetry\build\windows\playtest_telemetry\LIALO.exe` (`868,192,160` bytes / `827.97 MB`, gitignored).
- **OpenGL 3.3 GPU Modal Captures (RTX 4060, `GPU_CAP_EXIT=0`):**
  - `1600x900_playtest_feedback_modal_v2.png` & `1366x768_playtest_feedback_modal_v2.png`: Obsidian Slate & brass border, crisp privacy reminder banner (*"Do NOT enter your name, email, or personal details — free-text fields cannot be guaranteed completely PII-free."*), 8 sliders, scrollable text prompts, Skip / Submit buttons, zero clipping or overlap.
  - `1600x900_playtest_bug_modal_v2.png` & `1366x768_playtest_bug_modal_v2.png`: Crimson-trimmed Obsidian Slate modal, metadata line, privacy reminder banner, description box, screenshot checkbox, Cancel / Save Local Report buttons, zero clipping or overlap.

---

## 5. Human Playtesting & Remaining Known Issues

- **Human Playtesting Status:** **Pending user testing.** Zero real human sessions exist yet; no synthetic data has been recorded as human feedback.
- **Known Limitations / Remaining Issues:**
  - Free-text feedback & bug descriptions receive best-effort redaction only (user paths, email-like strings, IPv4-like strings) — arbitrary personal details (e.g., full names, phone numbers, addresses) cannot be guaranteed stripped. Both UI modals warn testers not to enter personal details.
  - Late-era economy snowball (`stredovek`, `objavy`, `prohibicia`) intentionally deferred to Phase C pending human playtest data.
  - `PlaytestTelemetry.load_session_jsonl()` triggers Godot's built-in `ERROR: Parse JSON failed` console message when reading a deliberately corrupted line (the loader safely skips it and increments `corrupted_lines`).
  - `build/windows/playtest_telemetry/LIALO.exe` is gitignored and local to this workstation.
  - `.github/workflows/lialo-validation.yml` auto-triggers `pull_request` only on `branches: [main]`; PRs targeting `fix/phase-b-stabilization` require an explicit `workflow_dispatch` run on `feat/playtest-telemetry`.
  - Do **not** merge PR #8 or `feat/playtest-telemetry` without explicit approval and real human playtest review.
