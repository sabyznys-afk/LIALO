# LIALO — Playtest Event Schema (`schema_version = 1`)

Format: **JSONL** (UTF-8, one JSON object per line, flushed after every event).

## 1. Common Event Envelope

```json
{
  "schema_version": 1,
  "session_id": "<16-char anonymous hex>",
  "source": "human",
  "event_seq": 1,
  "event_type": "combo_resolved",
  "timestamp_utc": "2026-12-28T12:30:00Z",
  "elapsed_ms": 184000,
  "game_version": "0.5.0-demo-phase8",
  "build_sha": "a89671e",
  "platform": "Windows",
  "resolution": "1600x900",
  "difficulty": "classic",
  "class": "MAGE",
  "preset": "PRESET_COMBO_BURST",
  "encounter_id": "ANT_03_PTOLEMOS",
  "seed": 12345,
  "turn_index": 8,
  "payload": {}
}
```

- `event_seq` increments strictly `1, 2, 3, ...` per session.
- `source` MUST be explicitly `"human"`, `"simulation"`, or `"test"` on every event (trimmed, case-insensitive). Missing/invalid values normalize to `"unknown"` (never `"human"`). If events within one session disagree on normalized `source`, the session is classified `"conflict"` (`source_conflict = true`, `source_valid = false`) and isolated from both human and synthetic summaries.
- Disallowed keys stripped recursively on write: `email`, `ip`, `ip_address`, `username`, `user_name`, `hostname`, `host_name`, `machine_id`, `device_id`, `player_name`, `os_user`, `ai_hand`, `hidden_hand`, `rival_hand`, `draw_pile`, `deck_contents`, `unrevealed_cards`.
- Best-effort string redaction replaces OS user home path segments (`C:\Users\<name>`, `/Users/<name>`, `/home/<name>`) with `<redacted_user_path>`, email-like tokens with `<redacted_email>`, and IPv4-like strings with `<redacted_ip>`. **Free-text feedback is not guaranteed completely PII-free.**

---

## 2. All 20 Event Types

| # | `event_type` | `payload` Fields |
| :---: | :--- | :--- |
| 1 | `session_started` | `session_start_utc`, `source`, `engine_version`, `renderer`, `ai_strategy`, `encounter_rule`, `objective_type`, `tutorial_mode` |
| 2 | `encounter_started` | `era_id`, `opponent_id`, `target_score`, `encounter_rule`, `objective_type`, `ai_strategy` |
| 3 | `turn_started` | `player_score`, `ai_score`, `player_hp`, `ai_hp`, `active_suit`, `pending_draw`, `pending_skip` |
| 4 | `decision_snapshot` | `legal_actions_count`, `hand_size`, `playable_cards[]`, `unplayable_cards[]`, `active_suit`, `redraws_left`, `player_shields`, `player_gold` |
| 5 | `card_selected` | `card_id`, `rank`, `suit`, `is_playable`, `from_arena_drop` |
| 6 | `card_played` | `cards[]` (`id`, `rank`, `suit`, `class`, `power_id`), `cards_played`, `score_gained`, `chosen_suit`, `effects[]`, `is_combo` |
| 7 | `card_drawn` | `count`, `draw_kind` (`"penalty"` \| `"forced_no_play"` \| `"voluntary"`), `pending_draw_before` |
| 8 | `combo_staged` | `rank`, `staged_count`, `card_ids[]` |
| 9 | `combo_cancelled` | `rank`, `staged_count`, `stage_duration_ms`, `reason` |
| 10 | `combo_resolved` | `rank`, `cards_played`, `base_score`, `final_score`, `bonus_effects[]`, `stage_duration_ms` |
| 11 | `ability_used` | `ability_id`, `ability_kind` (`"power_card"` \| `"mulligan"` \| `"ux_help"`), contextual fields |
| 12 | `ai_action` | `action_category` (`"card_play"` \| `"combo_play"` \| `"draw"` \| `"skip"`), `think_ms`, `is_combo`, `is_counter`, `ai_strategy`, `invalid_ai_action`, public played rank/suit/score or draw count (`NO` hidden AI hand) |
| 13 | `damage_received` | `amount`, `remaining_hp`, `reason` |
| 14 | `damage_dealt` | `amount`, `target_remaining_hp`, `reason` |
| 15 | `resource_changed` | `resource` (`"gold"` \| `"shields"` \| `"score"`), `delta`, `new_value`, `reason` |
| 16 | `invalid_action` | `action_type`, `reason`, optional `staged_count` |
| 17 | `encounter_won` | `player_score`, `ai_score`, `remaining_hp`, `total_turns`, `duel_gold_delta`, `combos_played`, `session_end_utc` |
| 18 | `encounter_lost` | `player_score`, `ai_score`, `remaining_hp`, `total_turns`, `duel_gold_delta`, `combos_played`, `ko_loss`, `session_end_utc` |
| 19 | `session_abandoned` | `reason`, `session_end_utc` |
| 20 | `feedback_submitted` | `session_id`, `ratings` (8 keys, integers `1–10`: `enjoyment`, `rules_clarity`, `decision_meaningfulness`, `ai_fairness`, `combo_satisfaction`, `difficulty_rating`, `pacing_satisfaction`, `replay_likelihood`), `comments` (5 optional keys: `most_satisfying`, `most_frustrating`, `most_confusing`, `one_change`, `play_again_driver`), `skipped` |

---

## 3. Local Bug Report Schema (`bug_reports/bug_*.json`)

```json
{
  "schema_version": 1,
  "timestamp_utc": "2026-12-28T12:35:00Z",
  "session_id": "<anon-hex>",
  "source": "human",
  "build_sha": "a89671e",
  "game_version": "0.5.0-demo-phase8",
  "encounter_id": "ANT_03_PTOLEMOS",
  "turn_index": 5,
  "class": "MAGE",
  "preset": "PRESET_COMBO_BURST",
  "difficulty": "classic",
  "explanation": "Player-entered description",
  "error_messages": ["<redacted recent invalid/error messages>"],
  "screenshot_path": "<redacted_user_path>/...",
  "recent_public_events": [ /* up to 25 most recent sanitized public events */ ]
}
```

---

## 4. Offline Analyzer CSV & Summary Outputs

- **`playtest_sessions.csv` columns:** `session_id`, `source` (`human` \| `simulation` \| `test` \| `unknown` \| `conflict`), `source_valid`, `source_conflict`, `sources_seen` (semicolon-delimited), `invalid_source_events`, `rejection_reason`, `file`, `build_sha`, `game_version`, `difficulty`, `class`, `preset`, `encounter_id`, `platform`, `resolution`, `start_utc`, `end_utc`, `elapsed_ms`, `event_count`, `corrupted_lines`, `interrupted`.
- **`playtest_events.csv` columns:** `session_id`, `source` (per-event normalized value — `unknown` if missing/invalid, never coerced to `human`), `event_seq`, `event_type`, `timestamp_utc`, `elapsed_ms`, `turn_index`, `encounter_id`, `class`, `preset`, `difficulty`, `payload_json`.
- **`playtest_summary.json` top-level counts:** `total_sessions_found`, `human_sessions_count`, `synthetic_sessions_count`, `unknown_sessions_count`, `conflicting_sessions_count`, `rejected_sessions_count`, `rejected_sessions[]`, `total_corrupted_lines`, `human`.
