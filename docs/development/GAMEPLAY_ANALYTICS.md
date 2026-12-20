# LIALO — Development-Only Gameplay Analytics

Lightweight local match telemetry for playtesting and balance diagnostics.

## Safety & Privacy Guarantees
- **Off by default** in normal play and release builds.
- **Zero remote telemetry** — writes strictly to local disk.
- **Zero personal information** — records only match/mechanics counters.
- **Zero runtime overhead** when disabled (single early-return guard per hook).

## How to Enable

Option 1 — Launch flag:
```powershell
.\LIALO_Demo.exe --gameplay-analytics
```

Option 2 — Environment variable:
```powershell
$env:LIALO_GAMEPLAY_ANALYTICS = "1"
.\LIALO_Demo.exe
```

Optional custom output directory:
```powershell
$env:LIALO_ANALYTICS_DIR = "D:\my_playtest_logs"
```

Default output path: `user://analytics/` (typically `%APPDATA%\Godot\app_userdata\LIALO\analytics\`).

## Exported Files
- `match_<timestamp>_<encounter_id>.json` — Full match summary including `special_cards_played` and `card_effect_counts` dictionaries.
- `matches.csv` — Flat append-only table across matches (`encounter_id`, `era_id`, `opponent_id`, `ai_strategy`, `difficulty`, `encounter_rule`, `objective_type`, `seed`, `result`, `duration_s`, `total_turns`, `player_turns`, `ai_turns`, `avg_legal_actions`, `forced_player_turns`, `zero_action_turns`, `player_cards_drawn`, `ai_cards_drawn`, `player_redraws_used`, `player_combos_played`, `ai_combos_played`, `avg_ai_think_ms`, `player_final_score`, `ai_final_score`, `target_score`).

## Diagnostic Questions Supported
- Are specific encounters dragging past target turn counts?
- Which Power Cards are rarely played or dominate play counts?
- How often do players hit `forced_player_turns` (0 or 1 legal action) or `zero_action_turns`?
- Are AI `ai_strategy` profiles producing expected combo rates and fast `avg_ai_think_ms`?
