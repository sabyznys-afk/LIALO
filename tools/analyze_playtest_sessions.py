#!/usr/bin/env python3
"""
Offline Playtest Session Analyzer for LIALO.
Pure Python 3 stdlib — zero internet calls, zero CDN links.

Reads JSONL session logs produced by PlaytestTelemetry (user://playtest_sessions/)
and generates:
  1. playtest_summary.json
  2. playtest_events.csv
  3. playtest_sessions.csv
  4. PLAYTEST_ANALYSIS_REPORT.md
  5. playtest_dashboard.html

Strictly separates real human sessions (every event explicitly source == "human")
from valid automated/synthetic sessions (every event explicitly "simulation" or "test").
Sessions with missing/invalid source are classified "unknown"; sessions with mixed
sources across events are classified "conflict". Neither "unknown" nor "conflict"
nor synthetic sessions are ever blended into human statistics or feedback averages.
"""

from __future__ import annotations

import argparse
import csv
import html
import json
import math
import pathlib
import statistics
from collections import Counter, defaultdict
from typing import Any, Dict, List, Tuple

VALID_SOURCES = {"human", "simulation", "test"}

RATING_KEYS = [
    "enjoyment",
    "rules_clarity",
    "decision_meaningfulness",
    "ai_fairness",
    "combo_satisfaction",
    "difficulty_rating",
    "pacing_satisfaction",
    "replay_likelihood",
]

COMMENT_KEYS = [
    "most_satisfying",
    "most_frustrating",
    "most_confusing",
    "one_change",
    "play_again_driver",
]

TERMINAL_TYPES = {"encounter_won", "encounter_lost", "session_abandoned"}


def percentile(vals: List[float], pct: float) -> float:
    if not vals:
        return 0.0
    s = sorted(vals)
    idx = (len(s) - 1) * (pct / 100.0)
    lo = math.floor(idx)
    hi = math.ceil(idx)
    if lo == hi:
        return round(s[lo], 2)
    return round(s[lo] + (s[hi] - s[lo]) * (idx - lo), 2)


def normalize_source(raw: Any) -> str:
    if isinstance(raw, str):
        s = raw.strip().lower()
        if s in VALID_SOURCES:
            return s
    return "unknown"


def safe_mean(vals: List[float]) -> float:
    return round(statistics.fmean(vals), 2) if vals else 0.0


def load_sessions(input_dir: pathlib.Path) -> Tuple[List[Dict[str, Any]], int]:
    sessions: List[Dict[str, Any]] = []
    total_corrupt = 0
    if not input_dir.is_dir():
        return sessions, 0

    for fp in sorted(input_dir.glob("*.jsonl")):
        events: List[Dict[str, Any]] = []
        corrupt = 0
        try:
            text = fp.read_text(encoding="utf-8-sig", errors="replace")
        except OSError:
            continue
        for raw_line in text.splitlines():
            line = raw_line.strip()
            if not line:
                continue
            try:
                obj = json.loads(line)
            except json.JSONDecodeError:
                corrupt += 1
                continue
            if not isinstance(obj, dict) or "event_type" not in obj or "event_seq" not in obj:
                corrupt += 1
                continue
            events.append(obj)
        total_corrupt += corrupt
        if not events:
            continue
        events.sort(key=lambda e: int(e.get("event_seq", 0)))
        first = events[0]
        last = events[-1]
        has_term = any(e.get("event_type") in TERMINAL_TYPES for e in events)

        sources_seen: set[str] = set()
        invalid_source_events = 0
        for ev in events:
            ev_src = normalize_source(ev.get("source"))
            sources_seen.add(ev_src)
            if ev_src == "unknown":
                invalid_source_events += 1

        sorted_sources = sorted(sources_seen)
        if len(sorted_sources) > 1:
            source = "conflict"
            source_valid = False
            source_conflict = True
            rejection_reason = f"conflicting event sources: {', '.join(sorted_sources)}"
        elif sorted_sources == ["unknown"]:
            source = "unknown"
            source_valid = False
            source_conflict = False
            rejection_reason = "missing or invalid source"
        else:
            source = sorted_sources[0]
            source_valid = True
            source_conflict = False
            rejection_reason = ""

        sessions.append(
            {
                "file": fp.name,
                "session_id": str(first.get("session_id", fp.stem)),
                "source": source,
                "source_valid": source_valid,
                "source_conflict": source_conflict,
                "sources_seen": sorted_sources,
                "invalid_source_events": invalid_source_events,
                "rejection_reason": rejection_reason,
                "build_sha": str(first.get("build_sha", "unknown")),
                "game_version": str(first.get("game_version", "unknown")),
                "difficulty": str(first.get("difficulty", "unknown")),
                "class": str(first.get("class", "NORMAL")),
                "preset": str(first.get("preset", "")),
                "encounter_id": str(first.get("encounter_id", "")),
                "resolution": str(first.get("resolution", "")),
                "platform": str(first.get("platform", "")),
                "start_utc": str(first.get("timestamp_utc", "")),
                "end_utc": str(last.get("timestamp_utc", "")),
                "elapsed_ms": int(last.get("elapsed_ms", 0)),
                "corrupted_lines": corrupt,
                "interrupted": not has_term,
                "events": events,
            }
        )
    return sessions, total_corrupt


def compute_metrics(sessions: List[Dict[str, Any]]) -> Dict[str, Any]:
    legal_counts: List[float] = []
    constrained_turns = 0
    total_player_turns = 0
    max_constrained_streak = 0
    forced_draws = 0
    voluntary_draws = 0
    penalty_draws = 0
    decision_times: List[float] = []
    canceled_selections = 0

    card_plays: Counter[str] = Counter()
    card_scores: Dict[str, List[float]] = defaultdict(list)
    card_by_class: Dict[str, Counter[str]] = defaultdict(Counter)
    card_by_preset: Dict[str, Counter[str]] = defaultdict(Counter)
    card_held_playable: Counter[str] = Counter()
    card_held_unplayable: Counter[str] = Counter()
    effect_counts: Counter[str] = Counter()

    combos_total = 0
    combo_sizes: List[float] = []
    combo_ranks: Counter[str] = Counter()
    combo_success: List[Dict[str, Any]] = []
    combo_cancels = 0
    combo_stage_times: List[float] = []

    ai_actions: Counter[str] = Counter()
    ai_think_ms: List[float] = []
    ai_combos = 0
    ai_counters = 0
    ai_invalid = 0
    ai_by_strategy: Dict[str, Counter[str]] = defaultdict(Counter)

    class_stats: Dict[str, Dict[str, Any]] = {}
    preset_stats: Dict[str, Dict[str, Any]] = {}

    duel_durations_s: List[float] = []
    duel_turns: List[float] = []
    turn_durations_ms: List[float] = []
    dmg_received_total = 0
    dmg_dealt_total = 0
    wins = 0
    losses = 0
    abandoned = 0
    interrupted = 0
    frustrating_sequences: List[Dict[str, Any]] = []

    invalid_actions = 0
    help_opens = 0
    time_to_first_valid: List[float] = []
    repeated_invalid_clusters = 0

    ratings_acc: Dict[str, List[float]] = defaultdict(list)
    written_feedback: List[Dict[str, Any]] = []

    for s in sessions:
        cls = s["class"] or "NORMAL"
        preset = s["preset"] or "NONE"
        enc = s["encounter_id"] or "UNKNOWN"
        if cls not in class_stats:
            class_stats[cls] = {
                "sessions": 0, "wins": 0, "losses": 0, "remaining_hps": [],
                "durations_s": [], "combos": 0, "abilities": 0,
                "gold_earned": 0, "gold_spent": 0, "cards_played": 0,
            }
        if preset not in preset_stats:
            preset_stats[preset] = {"sessions": 0, "wins": 0, "losses": 0, "combos": 0}
        class_stats[cls]["sessions"] += 1
        preset_stats[preset]["sessions"] += 1

        if s["interrupted"]:
            interrupted += 1
        duel_durations_s.append(round(s["elapsed_ms"] / 1000.0, 2))
        class_stats[cls]["durations_s"].append(round(s["elapsed_ms"] / 1000.0, 2))

        cur_streak = 0
        cur_forced_draw_streak = 0
        last_turn_start_ms = None
        first_valid_recorded = False
        turn_start_anchor_ms = None
        last_ai_cat = ""
        ai_repeat_count = 0
        inv_streak = 0
        max_turn = 0
        enc_outcome = "unknown"
        rem_hp_final = None

        for ev in s["events"]:
            et = str(ev.get("event_type", ""))
            pl = ev.get("payload", {}) or {}
            ems = int(ev.get("elapsed_ms", 0))
            t_idx = int(ev.get("turn_index", 0))
            if t_idx > max_turn:
                max_turn = t_idx

            if et == "turn_started":
                if last_turn_start_ms is not None and ems >= last_turn_start_ms:
                    turn_durations_ms.append(float(ems - last_turn_start_ms))
                last_turn_start_ms = ems
                turn_start_anchor_ms = ems
                total_player_turns += 1
            elif et == "decision_snapshot":
                lc = int(pl.get("legal_actions_count", 0))
                legal_counts.append(float(lc))
                if lc <= 1:
                    constrained_turns += 1
                    cur_streak += 1
                    max_constrained_streak = max(max_constrained_streak, cur_streak)
                else:
                    cur_streak = 0
                for c in (pl.get("playable_cards", []) or []):
                    card_held_playable[str(c)] += 1
                for c in (pl.get("unplayable_cards", []) or []):
                    card_held_unplayable[str(c)] += 1
            elif et == "card_played":
                inv_streak = 0
                cur_forced_draw_streak = 0
                if turn_start_anchor_ms is not None and ems >= turn_start_anchor_ms:
                    decision_times.append(float(ems - turn_start_anchor_ms))
                    turn_start_anchor_ms = None
                if not first_valid_recorded:
                    first_valid_recorded = True
                    time_to_first_valid.append(float(ems))
                sc = float(pl.get("score_gained", 0))
                for c in (pl.get("cards", []) or []):
                    cid = str(c.get("id", c.get("rank", "?"))) if isinstance(c, dict) else str(c)
                    card_plays[cid] += 1
                    card_scores[cid].append(sc)
                    card_by_class[cls][cid] += 1
                    card_by_preset[preset][cid] += 1
                    class_stats[cls]["cards_played"] += 1
                for ef in (pl.get("effects", []) or []):
                    effect_counts[str(ef)] += 1
            elif et == "card_drawn":
                dk = str(pl.get("draw_kind", "voluntary"))
                cnt = int(pl.get("count", 1))
                if dk == "forced_no_play":
                    forced_draws += cnt
                    cur_forced_draw_streak += 1
                    if cur_forced_draw_streak >= 2:
                        frustrating_sequences.append(
                            {"session_id": s["session_id"], "encounter_id": enc, "turn": t_idx, "kind": "forced_draw_streak", "length": cur_forced_draw_streak}
                        )
                elif dk == "penalty":
                    penalty_draws += cnt
                else:
                    voluntary_draws += cnt
                    cur_forced_draw_streak = 0
                if turn_start_anchor_ms is not None and ems >= turn_start_anchor_ms:
                    decision_times.append(float(ems - turn_start_anchor_ms))
                    turn_start_anchor_ms = None
                if not first_valid_recorded:
                    first_valid_recorded = True
                    time_to_first_valid.append(float(ems))
            elif et == "combo_cancelled":
                combo_cancels += 1
                canceled_selections += 1
                dur = float(pl.get("stage_duration_ms", 0))
                if dur > 0:
                    combo_stage_times.append(dur)
            elif et == "combo_resolved":
                combos_total += 1
                class_stats[cls]["combos"] += 1
                preset_stats[preset]["combos"] += 1
                csz = float(pl.get("cards_played", 2))
                combo_sizes.append(csz)
                rk = str(pl.get("rank", "?"))
                combo_ranks[rk] += 1
                combo_success.append(
                    {"rank": rk, "cards_played": int(csz), "final_score": int(pl.get("final_score", 0)), "encounter_id": enc}
                )
                dur = float(pl.get("stage_duration_ms", 0))
                if dur > 0:
                    combo_stage_times.append(dur)
            elif et == "ability_used":
                aid = str(pl.get("ability_id", ""))
                if aid == "help_overlay":
                    help_opens += 1
                else:
                    class_stats[cls]["abilities"] += 1
                    effect_counts[aid or str(pl.get("ability_kind", "ability"))] += 1
            elif et == "ai_action":
                cat = str(pl.get("action_category", "play"))
                ai_actions[cat] += 1
                ai_think_ms.append(float(pl.get("think_ms", 0.0)))
                if pl.get("is_combo"):
                    ai_combos += 1
                if pl.get("is_counter"):
                    ai_counters += 1
                if pl.get("invalid_ai_action"):
                    ai_invalid += 1
                st = str(pl.get("ai_strategy", "unknown"))
                ai_by_strategy[st][cat] += 1
                if cat == last_ai_cat and cat != "":
                    ai_repeat_count += 1
                last_ai_cat = cat
            elif et == "damage_received":
                dmg_received_total += int(pl.get("amount", 0))
            elif et == "damage_dealt":
                dmg_dealt_total += int(pl.get("amount", 0))
            elif et == "resource_changed":
                if str(pl.get("resource", "")) == "gold":
                    dlt = int(pl.get("delta", 0))
                    if dlt > 0:
                        class_stats[cls]["gold_earned"] += dlt
                    else:
                        class_stats[cls]["gold_spent"] += abs(dlt)
            elif et == "invalid_action":
                invalid_actions += 1
                inv_streak += 1
                if inv_streak == 2:
                    repeated_invalid_clusters += 1
                    frustrating_sequences.append(
                        {"session_id": s["session_id"], "encounter_id": enc, "turn": t_idx, "kind": "invalid_action_cluster", "reason": str(pl.get("reason", ""))}
                    )
            elif et == "encounter_won":
                wins += 1
                class_stats[cls]["wins"] += 1
                preset_stats[preset]["wins"] += 1
                enc_outcome = "win"
                rem_hp_final = int(pl.get("remaining_hp", 0))
                class_stats[cls]["remaining_hps"].append(float(rem_hp_final))
                max_turn = max(max_turn, int(pl.get("total_turns", max_turn)))
            elif et == "encounter_lost":
                losses += 1
                class_stats[cls]["losses"] += 1
                preset_stats[preset]["losses"] += 1
                enc_outcome = "loss"
                rem_hp_final = int(pl.get("remaining_hp", 0))
                class_stats[cls]["remaining_hps"].append(float(rem_hp_final))
                max_turn = max(max_turn, int(pl.get("total_turns", max_turn)))
            elif et == "session_abandoned":
                abandoned += 1
                enc_outcome = "abandoned"
            elif et == "feedback_submitted":
                rats = pl.get("ratings", {}) or {}
                for rk in RATING_KEYS:
                    if rk in rats:
                        try:
                            ratings_acc[rk].append(float(rats[rk]))
                        except (TypeError, ValueError):
                            pass
                cmts = pl.get("comments", {}) or {}
                if any(str(cmts.get(ck, "")).strip() for ck in COMMENT_KEYS):
                    written_feedback.append(
                        {
                            "session_id": s["session_id"],
                            "encounter_id": enc,
                            "class": cls,
                            "preset": preset,
                            "outcome": enc_outcome,
                            "comments": {ck: str(cmts.get(ck, "")).strip() for ck in COMMENT_KEYS},
                        }
                    )

        if max_turn > 0:
            duel_turns.append(float(max_turn))

    n_sessions = len(sessions)
    completed = wins + losses
    total_draws = forced_draws + voluntary_draws + penalty_draws

    class_summary: Dict[str, Any] = {}
    for cls, cs in class_stats.items():
        fin = cs["wins"] + cs["losses"]
        class_summary[cls] = {
            "sessions": cs["sessions"],
            "wins": cs["wins"],
            "losses": cs["losses"],
            "win_rate_pct": round(cs["wins"] * 100.0 / fin, 1) if fin else 0.0,
            "avg_remaining_hp": safe_mean(cs["remaining_hps"]),
            "avg_duration_s": safe_mean(cs["durations_s"]),
            "combos_per_session": round(cs["combos"] / cs["sessions"], 2) if cs["sessions"] else 0.0,
            "abilities_per_session": round(cs["abilities"] / cs["sessions"], 2) if cs["sessions"] else 0.0,
            "gold_earned": cs["gold_earned"],
            "gold_spent": cs["gold_spent"],
            "top_cards": card_by_class[cls].most_common(5),
        }

    preset_summary: Dict[str, Any] = {}
    for pr, ps in preset_stats.items():
        fin = ps["wins"] + ps["losses"]
        preset_summary[pr] = {
            "sessions": ps["sessions"],
            "wins": ps["wins"],
            "losses": ps["losses"],
            "win_rate_pct": round(ps["wins"] * 100.0 / fin, 1) if fin else 0.0,
            "combos_per_session": round(ps["combos"] / ps["sessions"], 2) if ps["sessions"] else 0.0,
        }

    combo_success.sort(key=lambda x: x["final_score"], reverse=True)
    card_avg_score = {k: safe_mean(v) for k, v in card_scores.items()}

    return {
        "overview": {
            "sessions": n_sessions,
            "completed_encounters": completed,
            "wins": wins,
            "losses": losses,
            "abandoned": abandoned,
            "interrupted": interrupted,
            "completion_rate_pct": round(completed * 100.0 / n_sessions, 1) if n_sessions else 0.0,
            "abandonment_rate_pct": round((abandoned + interrupted) * 100.0 / n_sessions, 1) if n_sessions else 0.0,
            "avg_duration_s": safe_mean(duel_durations_s),
            "avg_turns": safe_mean(duel_turns),
            "avg_enjoyment": safe_mean(ratings_acc["enjoyment"]),
            "avg_replay_likelihood": safe_mean(ratings_acc["replay_likelihood"]),
        },
        "agency": {
            "avg_legal_actions": safe_mean(legal_counts),
            "constrained_turn_pct": round(constrained_turns * 100.0 / len(legal_counts), 1) if legal_counts else 0.0,
            "max_constrained_streak": max_constrained_streak,
            "forced_draws": forced_draws,
            "voluntary_draws": voluntary_draws,
            "penalty_draws": penalty_draws,
            "forced_draw_rate_pct": round(forced_draws * 100.0 / total_draws, 1) if total_draws else 0.0,
            "voluntary_draw_rate_pct": round(voluntary_draws * 100.0 / total_draws, 1) if total_draws else 0.0,
            "avg_decision_time_ms": safe_mean(decision_times),
            "canceled_selections": canceled_selections,
        },
        "cards": {
            "most_played": card_plays.most_common(10),
            "least_played": sorted(card_plays.items(), key=lambda kv: kv[1])[:10],
            "avg_score_by_card": card_avg_score,
            "effect_frequency": effect_counts.most_common(15),
            "held_unplayable_top": card_held_unplayable.most_common(10),
            "held_playable_top": card_held_playable.most_common(10),
        },
        "combos": {
            "total": combos_total,
            "per_encounter": round(combos_total / n_sessions, 2) if n_sessions else 0.0,
            "avg_size": safe_mean(combo_sizes),
            "popular_ranks": combo_ranks.most_common(10),
            "top_combos": combo_success[:5],
            "cancellations": combo_cancels,
            "avg_stage_time_ms": safe_mean(combo_stage_times),
            "sessions_discovering_combos": sum(1 for s in sessions if any(e.get("event_type") == "combo_resolved" for e in s["events"])),
        },
        "ai": {
            "action_categories": dict(ai_actions),
            "avg_think_ms": safe_mean(ai_think_ms),
            "combo_count": ai_combos,
            "counter_opportunities": ai_counters,
            "invalid_ai_actions": ai_invalid,
            "by_strategy": {k: dict(v) for k, v in ai_by_strategy.items()},
        },
        "classes": class_summary,
        "presets": preset_summary,
        "pacing": {
            "turn_duration_ms": {
                "p25": percentile(turn_durations_ms, 25),
                "p50": percentile(turn_durations_ms, 50),
                "p75": percentile(turn_durations_ms, 75),
                "p90": percentile(turn_durations_ms, 90),
            },
            "damage_received_total": dmg_received_total,
            "damage_dealt_total": dmg_dealt_total,
            "frustrating_sequences": frustrating_sequences,
        },
        "ux_friction": {
            "invalid_actions": invalid_actions,
            "repeated_invalid_clusters": repeated_invalid_clusters,
            "canceled_selections": canceled_selections,
            "combo_staging_mistakes": combo_cancels,
            "help_opens": help_opens,
            "avg_time_to_first_valid_ms": safe_mean(time_to_first_valid),
        },
        "feedback": {
            "rating_counts": {k: len(ratings_acc[k]) for k in RATING_KEYS},
            "ratings_avg": {k: safe_mean(ratings_acc[k]) for k in RATING_KEYS},
            "written_feedback": written_feedback,
        },
    }


def write_csvs(sessions: List[Dict[str, Any]], out_dir: pathlib.Path) -> None:
    sess_path = out_dir / "playtest_sessions.csv"
    with sess_path.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow([
            "session_id", "source", "source_valid", "source_conflict", "sources_seen",
            "invalid_source_events", "rejection_reason", "file", "build_sha", "game_version",
            "difficulty", "class", "preset", "encounter_id", "platform",
            "resolution", "start_utc", "end_utc", "elapsed_ms",
            "event_count", "corrupted_lines", "interrupted",
        ])
        for s in sessions:
            w.writerow([
                s["session_id"], s["source"], s["source_valid"], s["source_conflict"],
                ";".join(s["sources_seen"]), s["invalid_source_events"], s["rejection_reason"],
                s["file"], s["build_sha"], s["game_version"],
                s["difficulty"], s["class"], s["preset"], s["encounter_id"], s["platform"],
                s["resolution"], s["start_utc"], s["end_utc"], s["elapsed_ms"],
                len(s["events"]), s["corrupted_lines"], s["interrupted"],
            ])

    ev_path = out_dir / "playtest_events.csv"
    with ev_path.open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow([
            "session_id", "source", "event_seq", "event_type", "timestamp_utc",
            "elapsed_ms", "turn_index", "encounter_id", "class", "preset",
            "difficulty", "payload_json",
        ])
        for s in sessions:
            for ev in s["events"]:
                w.writerow([
                    ev.get("session_id", s["session_id"]),
                    normalize_source(ev.get("source")),
                    ev.get("event_seq", 0),
                    ev.get("event_type", ""),
                    ev.get("timestamp_utc", ""),
                    ev.get("elapsed_ms", 0),
                    ev.get("turn_index", 0),
                    ev.get("encounter_id", ""),
                    ev.get("class", ""),
                    ev.get("preset", ""),
                    ev.get("difficulty", ""),
                    json.dumps(ev.get("payload", {}), ensure_ascii=False),
                ])


def write_markdown(summary: Dict[str, Any], out_path: pathlib.Path) -> None:
    h = summary["human"]
    ov = h["overview"]
    ag = h["agency"]
    cb = h["combos"]
    ai = h["ai"]
    fx = h["ux_friction"]
    fb = h["feedback"]
    lines = [
        "# LIALO — Playtest Analysis Report (Offline)",
        "",
        f"- **Real Human Sessions Analyzed:** `{ov['sessions']}` (only sessions where EVERY event is explicitly `source == \"human\"`)",
        f"- **Valid Synthetic / Test Sessions Excluded:** `{summary['synthetic_sessions_count']}`",
        f"- **Unknown-Source Sessions Isolated (Rejected):** `{summary['unknown_sessions_count']}`",
        f"- **Conflicting-Source Sessions Isolated (Rejected):** `{summary['conflicting_sessions_count']}`",
        f"- **Corrupted JSONL Lines Skipped Safely:** `{summary['total_corrupted_lines']}`",
        "",
        "> **Strict Separation:** Every table below reflects unanimous **`source == \"human\"`** sessions only. Missing, invalid, conflicting, or synthetic sources are never blended into human metrics or feedback. If `0` human sessions exist yet, all metrics stay at zero.",
        "",
        "## Overview",
        f"- Completed Encounters: `{ov['completed_encounters']}` (Wins: `{ov['wins']}`, Losses: `{ov['losses']}`, Abandoned: `{ov['abandoned']}`, Interrupted: `{ov['interrupted']}`)",
        f"- Avg Duration: `{ov['avg_duration_s']}s` | Avg Turns: `{ov['avg_turns']}`",
        f"- Avg Enjoyment: `{ov['avg_enjoyment']}/10` | Replay Intention: `{ov['avg_replay_likelihood']}/10`",
        "",
        "## Player Agency & UX Friction",
        f"- Avg Legal Actions/Turn: `{ag['avg_legal_actions']}` | 1-Action Constrained Turns: `{ag['constrained_turn_pct']}%` (Max Streak: `{ag['max_constrained_streak']}`)",
        f"- Draws — Forced: `{ag['forced_draws']}` (`{ag['forced_draw_rate_pct']}%`) | Voluntary: `{ag['voluntary_draws']}` (`{ag['voluntary_draw_rate_pct']}%`) | Penalty: `{ag['penalty_draws']}`",
        f"- Avg Decision Time: `{ag['avg_decision_time_ms']} ms` | Invalid Actions: `{fx['invalid_actions']}` | Canceled Selections: `{fx['canceled_selections']}` | Help Opens: `{fx['help_opens']}`",
        "",
        "## Combos & AI",
        f"- Combos/Encounter: `{cb['per_encounter']}` (Total: `{cb['total']}`, Avg Size: `{cb['avg_size']}`, Cancels: `{cb['cancellations']}`, Avg Stage Time: `{cb['avg_stage_time_ms']} ms`)",
        f"- AI Actions: `{ai['action_categories']}` | Avg Think: `{ai['avg_think_ms']} ms` | AI Combos: `{ai['combo_count']}` | Invalid AI: `{ai['invalid_ai_actions']}`",
        "",
        "## Feedback Ratings (1–10)",
    ]
    for rk in RATING_KEYS:
        lines.append(f"- `{rk}`: `{fb['ratings_avg'][rk]}/10` (`n={fb['rating_counts'][rk]}`)")
    if fb["written_feedback"]:
        lines.extend(["", "### Written Feedback (Grouped by Encounter & Class)"])
        for wf in fb["written_feedback"]:
            lines.append(f"- **{wf['encounter_id']} / {wf['class']}** (`{wf['outcome']}`): {wf['comments']}")
    if summary["rejected_sessions"]:
        lines.extend(["", "## Isolated / Rejected Sessions (Unknown or Conflicting Source)"])
        lines.append("| File | Session ID | Classification | Sources Seen | Invalid Events | Reason |")
        lines.append("| :--- | :--- | :---: | :--- | :---: | :--- |")
        for rs in summary["rejected_sessions"]:
            lines.append(
                f"| `{rs['file']}` | `{rs['session_id']}` | `{rs['source']}` | "
                f"`{', '.join(rs['sources_seen'])}` | `{rs['invalid_source_events']}` | {rs['rejection_reason']} |"
            )
    out_path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def write_html_dashboard(summary: Dict[str, Any], out_path: pathlib.Path) -> None:
    h = summary["human"]
    ov = h["overview"]
    ag = h["agency"]
    cb = h["combos"]
    cr = h["cards"]
    fb = h["feedback"]

    def esc(v: Any) -> str:
        return html.escape(str(v))

    def list_rows(items: List[Any]) -> str:
        if not items:
            return "<li><em>No human data yet</em></li>"
        return "".join(f"<li><code>{esc(k)}</code>: {esc(v)}</li>" for k, v in items)

    class_rows = "".join(
        f"<tr><td>{esc(c)}</td><td>{d['sessions']}</td><td>{d['win_rate_pct']}%</td><td>{d['avg_remaining_hp']}</td><td>{d['avg_duration_s']}s</td><td>{d['combos_per_session']}</td></tr>"
        for c, d in h["classes"].items()
    ) or "<tr><td colspan='6'><em>No human sessions recorded yet</em></td></tr>"

    rating_rows = "".join(
        f"<tr><td>{esc(rk)}</td><td>{fb['ratings_avg'][rk]} / 10</td><td>{fb['rating_counts'][rk]}</td></tr>"
        for rk in RATING_KEYS
    )

    fb_cards = "".join(
        f"<div class='card'><strong>{esc(wf['encounter_id'])} · {esc(wf['class'])} · {esc(wf['outcome'])}</strong>"
        + "".join(f"<p><b>{esc(k)}:</b> {esc(v)}</p>" for k, v in wf["comments"].items() if v)
        + "</div>"
        for wf in fb["written_feedback"]
    ) or "<p><em>No written human feedback yet.</em></p>"

    rejected_section = ""
    if summary["rejected_sessions"]:
        rej_rows = "".join(
            f"<tr><td><code>{esc(rs['file'])}</code></td><td><code>{esc(rs['session_id'])}</code></td>"
            f"<td><code>{esc(rs['source'])}</code></td><td>{esc(', '.join(rs['sources_seen']))}</td>"
            f"<td>{esc(rs['invalid_source_events'])}</td><td>{esc(rs['rejection_reason'])}</td></tr>"
            for rs in summary["rejected_sessions"]
        )
        rejected_section = (
            "<h2>Isolated / Rejected Sessions (Unknown or Conflicting Source)</h2>"
            "<table><thead><tr><th>File</th><th>Session ID</th><th>Class</th><th>Sources Seen</th>"
            f"<th>Invalid Events</th><th>Reason</th></tr></thead><tbody>{rej_rows}</tbody></table>"
        )

    doc = f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>LIALO Offline Playtest Dashboard</title>
<style>
body{{font-family:Georgia,serif;background:#0d1014;color:#f2efe9;margin:0;padding:24px;line-height:1.45}}
h1,h2{{color:#c9a44c;margin-top:24px}}
.banner{{background:#14181e;border:1px solid #c9a44c;padding:12px 16px;border-radius:8px;margin-bottom:20px}}
.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:12px}}
.card{{background:#14181e;border:1px solid #3b4350;border-radius:8px;padding:12px 14px}}
.big{{font-size:1.6em;color:#c9a44c;font-weight:bold}}
table{{width:100%;border-collapse:collapse;background:#14181e;margin-top:8px}}
th,td{{border:1px solid #3b4350;padding:8px 10px;text-align:left}}
th{{color:#c9a44c}}
code{{background:#1e242d;padding:2px 5px;border-radius:4px}}
</style></head><body>
<h1>LIALO — Offline Playtest Dashboard</h1>
<div class="banner"><strong>Data Separation Guarantee:</strong> Showing <b>{ov['sessions']}</b> unanimous human sessions (<code>source="human"</code>) only. <b>{summary['synthetic_sessions_count']}</b> valid synthetic/test sessions excluded. <b>{summary['unknown_sessions_count']}</b> unknown-source and <b>{summary['conflicting_sessions_count']}</b> conflicting-source sessions isolated/rejected. <b>{summary['total_corrupted_lines']}</b> corrupted lines skipped safely.</div>
<h2>Overview</h2>
<div class="grid">
  <div class="card"><div>Human Sessions</div><div class="big">{ov['sessions']}</div></div>
  <div class="card"><div>Completed Encounters</div><div class="big">{ov['completed_encounters']}</div></div>
  <div class="card"><div>Avg Duration</div><div class="big">{ov['avg_duration_s']}s</div></div>
  <div class="card"><div>Avg Enjoyment</div><div class="big">{ov['avg_enjoyment']}/10</div></div>
  <div class="card"><div>Replay Intention</div><div class="big">{ov['avg_replay_likelihood']}/10</div></div>
</div>
<h2>Gameplay</h2>
<div class="grid">
  <div class="card"><div>Avg Legal Actions</div><div class="big">{ag['avg_legal_actions']}</div></div>
  <div class="card"><div>Constrained Turns (1 action)</div><div class="big">{ag['constrained_turn_pct']}%</div></div>
  <div class="card"><div>Forced Draw Rate</div><div class="big">{ag['forced_draw_rate_pct']}%</div></div>
  <div class="card"><div>Combos / Encounter</div><div class="big">{cb['per_encounter']}</div></div>
  <div class="card"><div>Avg Turns</div><div class="big">{ov['avg_turns']}</div></div>
  <div class="card"><div>Avg Decision Time</div><div class="big">{ag['avg_decision_time_ms']} ms</div></div>
</div>
<h2>Cards &amp; Builds</h2>
<div class="grid">
  <div class="card"><strong>Most Played Cards</strong><ul>{list_rows(cr['most_played'])}</ul></div>
  <div class="card"><strong>Least Played Cards</strong><ul>{list_rows(cr['least_played'])}</ul></div>
  <div class="card"><strong>Popular Combo Ranks</strong><ul>{list_rows(cb['popular_ranks'])}</ul></div>
</div>
<table><thead><tr><th>Class</th><th>Sessions</th><th>Win Rate</th><th>Avg HP</th><th>Avg Duration</th><th>Combos/Session</th></tr></thead><tbody>{class_rows}</tbody></table>
<h2>Player Experience &amp; Feedback</h2>
<table><thead><tr><th>Rating (1–10)</th><th>Average</th><th>Responses</th></tr></thead><tbody>{rating_rows}</tbody></table>
<h3>Written Feedback</h3>
{fb_cards}
{rejected_section}
</body></html>"""
    out_path.write_text(doc, encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description="Analyze local LIALO JSONL playtest sessions offline.")
    parser.add_argument("--input", required=True, help="Directory containing session_*.jsonl files")
    parser.add_argument("--out", required=True, help="Output directory for JSON/CSV/MD/HTML reports")
    parser.add_argument("--include-synthetic-summary", action="store_true", help="Include separate valid synthetic/test section in summary JSON")
    args = parser.parse_args()

    in_dir = pathlib.Path(args.input)
    out_dir = pathlib.Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)

    all_sessions, total_corrupt = load_sessions(in_dir)
    human_sessions = [
        s for s in all_sessions
        if s["source"] == "human" and s["source_valid"] and not s["source_conflict"]
    ]
    synthetic_sessions = [
        s for s in all_sessions
        if s["source"] in {"simulation", "test"} and s["source_valid"] and not s["source_conflict"]
    ]
    unknown_sessions = [s for s in all_sessions if s["source"] == "unknown"]
    conflicting_sessions = [
        s for s in all_sessions
        if s["source"] == "conflict" or s["source_conflict"]
    ]
    rejected_sessions = unknown_sessions + conflicting_sessions

    summary: Dict[str, Any] = {
        "input_dir": str(in_dir),
        "total_sessions_found": len(all_sessions),
        "human_sessions_count": len(human_sessions),
        "synthetic_sessions_count": len(synthetic_sessions),
        "unknown_sessions_count": len(unknown_sessions),
        "conflicting_sessions_count": len(conflicting_sessions),
        "rejected_sessions_count": len(rejected_sessions),
        "rejected_sessions": [
            {
                "file": s["file"],
                "session_id": s["session_id"],
                "source": s["source"],
                "sources_seen": s["sources_seen"],
                "invalid_source_events": s["invalid_source_events"],
                "rejection_reason": s["rejection_reason"],
            }
            for s in rejected_sessions
        ],
        "total_corrupted_lines": total_corrupt,
        "human": compute_metrics(human_sessions),
    }
    if args.include_synthetic_summary:
        summary["synthetic_excluded_from_human_metrics"] = compute_metrics(synthetic_sessions)

    (out_dir / "playtest_summary.json").write_text(json.dumps(summary, indent=2, ensure_ascii=False), encoding="utf-8")
    write_csvs(all_sessions, out_dir)
    write_markdown(summary, out_dir / "PLAYTEST_ANALYSIS_REPORT.md")
    write_html_dashboard(summary, out_dir / "playtest_dashboard.html")

    print(
        f"[analyze_playtest_sessions] OK | human={len(human_sessions)} "
        f"| synthetic_excluded={len(synthetic_sessions)} "
        f"| unknown_isolated={len(unknown_sessions)} "
        f"| conflict_isolated={len(conflicting_sessions)} "
        f"| corrupted_lines={total_corrupt} "
        f"| out={out_dir}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
