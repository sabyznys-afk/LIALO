# LIALO — Playtest Telemetry Specification

## 1. Goals & Design Principles

- **Local-first & Offline:** Zero cloud SDKs, zero HTTP uploads, zero external CDNs.
- **Disabled by default:** Normal players and standard release runs write **zero** playtest telemetry files.
- **Privacy-friendly (Best-Effort Redaction Only):** Strips disallowed PII keys (`email`, `ip`, `ip_address`, `username`, `user_name`, `hostname`, `host_name`, `machine_id`, `device_id`, `player_name`, `os_user`) and applies best-effort regex redaction to user home paths (`<redacted_user_path>`), email-like strings (`<redacted_email>`), and IPv4 strings (`<redacted_ip>`). **Important:** Free-text feedback and bug descriptions are **NOT guaranteed completely PII-free** — both modals display an explicit reminder telling testers not to enter personal information.
- **Fairness & Anti-Leak:** Never logs hidden AI hands (`ai_hand`, `rival_hand`, `hidden_hand`) or unrevealed draw piles (`draw_pile`, `deck_contents`, `unrevealed_cards`).
- **Zero RNG Perturbation:** Anonymous session IDs come from `Crypto.new().generate_random_bytes(8).hex_encode()` (with monotonic counter fallback). Gameplay `battle_rng` and global RNG are never touched.
- **Low Overhead:** Fires strictly on discrete gameplay/UX events (no per-frame logging).
- **Godot 4.7.2 & Save Isolation:** Uses `SaveStore.resolve_path("user://playtest_sessions")`, honoring `LIALO_TEST_PROFILE_DIR` during automated runs and `LIALO_PLAYTEST_DIR` if overridden directly.

## 2. Activation Paths

Playtest Mode activates ONLY when at least one of the following is true:
1. **In-game Options toggle:** `Options → Playtest Mode = ON` (persisted as `[general] playtest_mode=true` in options config; default `false`).
2. **CLI launch flag:** `--playtest-mode`
3. **Environment variable:** `LIALO_PLAYTEST_MODE=1`

## 3. Architecture & Components

| Component | Path | Responsibility |
| :--- | :--- | :--- |
| Core logger & bug reporter | `scripts/core/playtest_telemetry.gd` | Opt-in gate, PII/hidden-AI sanitizer, flushed JSONL writer, 25-event public ring buffer, resilient JSONL recovery loader, local bug report writer |
| Post-encounter feedback modal | `scripts/ui/playtest_feedback_modal.gd` | Optional modal accessible from Victory/Defeat overlays (Playtest Mode only); 8 numeric ratings (1–10), 5 optional text fields, Skip / Submit |
| In-duel bug reporter modal | `scripts/ui/playtest_bug_report_modal.gd` | Compact `[F9]` modal (Playtest Mode only) saving encounter/turn/class, explanation, recent public events, and optional screenshot locally without losing the run |
| Options integration | `scripts/lialo_catalog.gd`, `scripts/lobby_options_3d.gd`, `scripts/downpour_root.gd` | Adds `playtest_mode` option (default `false`) and propagates live changes to active `BattleTable3D` |
| Duel instrumentation | `scripts/battle_table_3d.gd`, `scripts/ui/deck_builder_panel.gd` | Records all 20 events cleanly and captures `selected_preset_id` |
| Offline analyzer | `tools/analyze_playtest_sessions.py` | Pure Python 3 stdlib analyzer producing JSON, 2 CSVs, Markdown report, and self-contained offline HTML dashboard |

## 4. Flush, Crash Safety & Corrupted Log Handling

- Every `record_event()` call appends one JSON line and calls `_file.flush()` immediately so sudden crashes or process kills preserve every completed event.
- `PlaytestTelemetry.load_session_jsonl()` and `tools/analyze_playtest_sessions.py` both skip malformed/truncated lines gracefully (tracking `corrupted_lines`) and flag sessions lacking a terminal event (`encounter_won`, `encounter_lost`, `session_abandoned`) as `interrupted: true`.

## 5. Strict Source Classification & Human vs Synthetic Separation

- Allowed valid event sources: `VALID_SOURCES = ["human", "simulation", "test"]`.
- `PlaytestTelemetry.start_session()` defaults `source` to `"unknown"` and **never** coerces missing/empty/invalid sources to `"human"`. Live duel callers (`battle_table_3d.gd`) explicitly pass `"human"`.
- Both `PlaytestTelemetry.load_session_jsonl()` and `tools/analyze_playtest_sessions.py` validate `source` on **every** parsed event in a session (case-insensitive, trimmed):
  - **Valid unanimous session:** every event has the exact same value in `{"human", "simulation", "test"}`.
  - **`unknown` (isolated / rejected):** missing, empty, non-string, or unrecognized `source` across the session (`source_valid = false`).
  - **`conflict` (isolated / rejected):** two or more distinct normalized sources (including `"unknown"`) appear within the same session (`source_conflict = true`, `source_valid = false`).
- `tools/analyze_playtest_sessions.py` computes **all primary statistics, report tables, written feedback, and HTML dashboard metrics strictly from unanimous `source == "human"` sessions only**. Valid `simulation`/`test` sessions are excluded (optionally summarized separately via `--include-synthetic-summary`). `unknown` and `conflict` sessions are isolated under `rejected_sessions` and never enter human or synthetic summaries.

## 6. Storage Layout

- Sessions: `user://playtest_sessions/session_<YYYY-MM-DD_HH-MM-SS>_<anon_hex>.jsonl`
- Bug reports: `user://playtest_sessions/bug_reports/bug_<YYYY-MM-DD_HH-MM-SS>_<anon_hex>.json`
- Optional screenshots: `user://playtest_sessions/bug_reports/shot_<unix>_<anon_hex>.png`
