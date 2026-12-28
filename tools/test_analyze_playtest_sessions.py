#!/usr/bin/env python3
"""
Standalone regression test suite for tools/analyze_playtest_sessions.py.
Pure Python 3 stdlib (unittest). Exit code 0 when all assertions pass.

Covers:
  - Missing source -> classified 'unknown', excluded from human metrics/feedback
  - Invalid source ('bot', '', None, 42) -> classified 'unknown', excluded from human stats
  - Mixed sources within one session ('human'+'simulation', 'human'+missing,
    'simulation'+'test') -> classified 'conflict', isolated from human AND synthetic stats
  - Malformed/truncated JSONL lines mixed with valid human events & all-corrupt file
  - Valid 'human', 'simulation', and 'test' sessions together (zero contamination)
  - Full CLI run producing all 5 output files, CSV columns, zero external links
"""

from __future__ import annotations

import csv
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

TOOLS_DIR = pathlib.Path(__file__).resolve().parent
ANALYZER_PATH = TOOLS_DIR / "analyze_playtest_sessions.py"
sys.path.insert(0, str(TOOLS_DIR))
import analyze_playtest_sessions as aps  # noqa: E402


def _ev(
    session_id: str,
    seq: int,
    event_type: str,
    source: object = ...,
    elapsed_ms: int = 1000,
    turn_index: int = 1,
    cls: str = "MAGE",
    enc: str = "ANT_03_PTOLEMOS",
    payload: dict | None = None,
) -> dict:
    obj = {
        "schema_version": 1,
        "session_id": session_id,
        "event_seq": seq,
        "event_type": event_type,
        "timestamp_utc": "2026-12-28T12:00:00Z",
        "elapsed_ms": elapsed_ms,
        "build_sha": "testsha",
        "game_version": "0.5.0-test",
        "platform": "Windows",
        "resolution": "1600x900",
        "difficulty": "classic",
        "class": cls,
        "preset": "PRESET_COMBO_BURST",
        "encounter_id": enc,
        "turn_index": turn_index,
        "payload": payload or {},
    }
    if source is not ...:
        obj["source"] = source
    return obj


def _write_jsonl(path: pathlib.Path, items: list) -> None:
    lines = []
    for it in items:
        lines.append(it if isinstance(it, str) else json.dumps(it))
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def _feedback_payload(enjoyment: int, comment: str) -> dict:
    return {
        "ratings": {k: enjoyment for k in aps.RATING_KEYS},
        "comments": {
            "most_satisfying": comment,
            "most_frustrating": "",
            "most_confusing": "",
            "one_change": "",
            "play_again_driver": "",
        },
        "skipped": False,
    }


class AnalyzePlaytestSessionsTests(unittest.TestCase):
    def _run_cli(self, in_dir: pathlib.Path, out_dir: pathlib.Path) -> tuple[subprocess.CompletedProcess, dict]:
        proc = subprocess.run(
            [
                sys.executable,
                str(ANALYZER_PATH),
                "--input",
                str(in_dir),
                "--out",
                str(out_dir),
                "--include-synthetic-summary",
            ],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"CLI failed:\nSTDOUT={proc.stdout}\nSTDERR={proc.stderr}")
        summary = json.loads((out_dir / "playtest_summary.json").read_text(encoding="utf-8"))
        return proc, summary

    def test_missing_and_invalid_sources_isolated_as_unknown(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td)
            in_dir, out_dir = root / "in", root / "out"
            in_dir.mkdir()

            _write_jsonl(in_dir / "missing.jsonl", [
                _ev("s_miss", 1, "session_started"),
                _ev("s_miss", 2, "encounter_won", payload={"remaining_hp": 10, "total_turns": 4}),
                _ev("s_miss", 3, "feedback_submitted", payload=_feedback_payload(10, "MISSING_SOURCE_LEAK")),
            ])
            for idx, bad_src in enumerate(["bot", "", None, 42]):
                _write_jsonl(in_dir / f"invalid_{idx}.jsonl", [
                    _ev(f"s_bad_{idx}", 1, "session_started", source=bad_src),
                    _ev(f"s_bad_{idx}", 2, "encounter_won", source=bad_src, payload={"remaining_hp": 10, "total_turns": 4}),
                    _ev(f"s_bad_{idx}", 3, "feedback_submitted", source=bad_src, payload=_feedback_payload(10, f"BAD_SRC_LEAK_{idx}")),
                ])

            _, summary = self._run_cli(in_dir, out_dir)
            self.assertEqual(summary["human_sessions_count"], 0)
            self.assertEqual(summary["synthetic_sessions_count"], 0)
            self.assertEqual(summary["unknown_sessions_count"], 5)
            self.assertEqual(summary["conflicting_sessions_count"], 0)
            self.assertEqual(summary["rejected_sessions_count"], 5)
            self.assertEqual(summary["human"]["overview"]["sessions"], 0)
            self.assertEqual(summary["human"]["feedback"]["ratings_avg"]["enjoyment"], 0.0)
            self.assertEqual(summary["human"]["feedback"]["written_feedback"], [])

            md_txt = (out_dir / "PLAYTEST_ANALYSIS_REPORT.md").read_text(encoding="utf-8")
            html_txt = (out_dir / "playtest_dashboard.html").read_text(encoding="utf-8")
            self.assertNotIn("MISSING_SOURCE_LEAK", md_txt)
            self.assertNotIn("MISSING_SOURCE_LEAK", html_txt)
            self.assertNotIn("BAD_SRC_LEAK_0", html_txt)

            with (out_dir / "playtest_events.csv").open(encoding="utf-8") as f:
                rows = list(csv.DictReader(f))
            self.assertTrue(rows)
            self.assertTrue(all(r["source"] == "unknown" for r in rows))

    def test_mixed_sources_isolated_as_conflict(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td)
            in_dir, out_dir = root / "in", root / "out"
            in_dir.mkdir()

            _write_jsonl(in_dir / "mix_hs.jsonl", [
                _ev("m1", 1, "session_started", source="human"),
                _ev("m1", 2, "encounter_won", source="simulation", payload={"remaining_hp": 10, "total_turns": 5}),
                _ev("m1", 3, "feedback_submitted", source="human", payload=_feedback_payload(10, "CONFLICT_HS_LEAK")),
            ])
            _write_jsonl(in_dir / "mix_hm.jsonl", [
                _ev("m2", 1, "session_started", source="human"),
                _ev("m2", 2, "encounter_won"),  # missing source!
            ])
            _write_jsonl(in_dir / "mix_st.jsonl", [
                _ev("m3", 1, "session_started", source="simulation"),
                _ev("m3", 2, "encounter_won", source="test"),
            ])

            _, summary = self._run_cli(in_dir, out_dir)
            self.assertEqual(summary["human_sessions_count"], 0)
            self.assertEqual(summary["synthetic_sessions_count"], 0)
            self.assertEqual(summary["unknown_sessions_count"], 0)
            self.assertEqual(summary["conflicting_sessions_count"], 3)
            self.assertEqual(summary["rejected_sessions_count"], 3)
            self.assertEqual(summary["human"]["feedback"]["written_feedback"], [])
            self.assertEqual(summary["synthetic_excluded_from_human_metrics"]["overview"]["sessions"], 0)

            with (out_dir / "playtest_sessions.csv").open(encoding="utf-8") as f:
                srows = list(csv.DictReader(f))
            self.assertEqual(len(srows), 3)
            self.assertTrue(all(r["source"] == "conflict" and r["source_conflict"] == "True" for r in srows))

            html_txt = (out_dir / "playtest_dashboard.html").read_text(encoding="utf-8")
            self.assertNotIn("CONFLICT_HS_LEAK", html_txt)
            self.assertIn("Isolated / Rejected Sessions", html_txt)

    def test_valid_separation_and_corrupt_jsonl_recovery(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td)
            in_dir, out_dir = root / "in", root / "out"
            in_dir.mkdir()

            _write_jsonl(in_dir / "human_ok.jsonl", [
                _ev("h1", 1, "session_started", source="human", elapsed_ms=0),
                "{TRUNCATED_LINE",
                json.dumps({"no_event_type": True}),
                _ev("h1", 2, "turn_started", source="human", elapsed_ms=500, turn_index=1),
                _ev("h1", 3, "decision_snapshot", source="human", elapsed_ms=600, turn_index=1, payload={"legal_actions_count": 3}),
                _ev("h1", 4, "combo_resolved", source="human", elapsed_ms=1500, turn_index=1, payload={"rank": "10", "cards_played": 2, "final_score": 20, "stage_duration_ms": 900}),
                _ev("h1", 5, "encounter_won", source="human", elapsed_ms=6000, turn_index=4, payload={"remaining_hp": 8, "total_turns": 4}),
                _ev("h1", 6, "feedback_submitted", source="human", elapsed_ms=7000, turn_index=4, payload=_feedback_payload(7, "REAL_HUMAN_COMMENT")),
            ])
            _write_jsonl(in_dir / "all_corrupt.jsonl", [
                "not json at all",
                "{broken",
            ])
            _write_jsonl(in_dir / "sim_ok.jsonl", [
                _ev("sim1", 1, "session_started", source="simulation", elapsed_ms=0),
                _ev("sim1", 2, "encounter_won", source="simulation", elapsed_ms=2000, turn_index=2, payload={"remaining_hp": 10, "total_turns": 2}),
                _ev("sim1", 3, "feedback_submitted", source="simulation", elapsed_ms=2100, turn_index=2, payload=_feedback_payload(10, "SIM_COMMENT_EXCLUDED")),
            ])
            _write_jsonl(in_dir / "test_ok.jsonl", [
                _ev("tst1", 1, "session_started", source="test", elapsed_ms=0),
                _ev("tst1", 2, "encounter_lost", source="test", elapsed_ms=1200, turn_index=3, payload={"remaining_hp": 0, "total_turns": 3}),
                _ev("tst1", 3, "feedback_submitted", source="test", elapsed_ms=1300, turn_index=3, payload=_feedback_payload(1, "TEST_COMMENT_EXCLUDED")),
            ])

            _, summary = self._run_cli(in_dir, out_dir)
            self.assertEqual(summary["total_sessions_found"], 3)
            self.assertEqual(summary["human_sessions_count"], 1)
            self.assertEqual(summary["synthetic_sessions_count"], 2)
            self.assertEqual(summary["unknown_sessions_count"], 0)
            self.assertEqual(summary["conflicting_sessions_count"], 0)
            self.assertEqual(summary["total_corrupted_lines"], 4)

            self.assertEqual(summary["human"]["overview"]["sessions"], 1)
            self.assertEqual(summary["human"]["overview"]["wins"], 1)
            self.assertEqual(summary["human"]["overview"]["avg_enjoyment"], 7.0)
            self.assertEqual(summary["human"]["feedback"]["ratings_avg"]["enjoyment"], 7.0)
            self.assertEqual(len(summary["human"]["feedback"]["written_feedback"]), 1)
            self.assertEqual(
                summary["human"]["feedback"]["written_feedback"][0]["comments"]["most_satisfying"],
                "REAL_HUMAN_COMMENT",
            )
            self.assertEqual(summary["synthetic_excluded_from_human_metrics"]["overview"]["sessions"], 2)

            for fname in (
                "playtest_summary.json",
                "playtest_sessions.csv",
                "playtest_events.csv",
                "PLAYTEST_ANALYSIS_REPORT.md",
                "playtest_dashboard.html",
            ):
                self.assertTrue((out_dir / fname).is_file(), f"Missing output {fname}")

            html_txt = (out_dir / "playtest_dashboard.html").read_text(encoding="utf-8")
            self.assertIn("REAL_HUMAN_COMMENT", html_txt)
            self.assertNotIn("SIM_COMMENT_EXCLUDED", html_txt)
            self.assertNotIn("TEST_COMMENT_EXCLUDED", html_txt)
            self.assertNotIn("http://", html_txt)
            self.assertNotIn("https://", html_txt)

    def test_qa_smoke_session_excluded_from_human_stats(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td)
            in_dir, out_dir = root / "in", root / "out"
            in_dir.mkdir()
            _write_jsonl(in_dir / "session_qa_smoke.jsonl", [
                _ev("qa_smoke_1", 1, "session_started", source="test", elapsed_ms=0, turn_index=0),
                _ev("qa_smoke_1", 2, "encounter_started", source="test", elapsed_ms=50, turn_index=0),
                _ev("qa_smoke_1", 3, "turn_started", source="test", elapsed_ms=100, turn_index=1),
                _ev("qa_smoke_1", 4, "decision_snapshot", source="test", elapsed_ms=120, turn_index=1, payload={"legal_actions_count": 2}),
                _ev("qa_smoke_1", 5, "feedback_submitted", source="test", elapsed_ms=400, turn_index=1, payload=_feedback_payload(10, "AUTOMATED_QA_SMOKE_MARKER")),
                _ev("qa_smoke_1", 6, "session_abandoned", source="test", elapsed_ms=500, turn_index=1, payload={"reason": "qa_smoke_complete"}),
            ])
            _, summary = self._run_cli(in_dir, out_dir)
            self.assertEqual(summary["human_sessions_count"], 0)
            self.assertEqual(summary["synthetic_sessions_count"], 1)
            self.assertEqual(summary["human"]["overview"]["sessions"], 0)
            self.assertEqual(summary["human"]["feedback"]["written_feedback"], [])
            md_txt = (out_dir / "PLAYTEST_ANALYSIS_REPORT.md").read_text(encoding="utf-8")
            html_txt = (out_dir / "playtest_dashboard.html").read_text(encoding="utf-8")
            self.assertNotIn("AUTOMATED_QA_SMOKE_MARKER", md_txt)
            self.assertNotIn("AUTOMATED_QA_SMOKE_MARKER", html_txt)

    def test_utf8_bom_handled_cleanly(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td)
            in_dir, out_dir = root / "in", root / "out"
            in_dir.mkdir()
            (in_dir / "bom.jsonl").write_text(
                json.dumps(_ev("b1", 1, "session_started", source="human")) + "\n",
                encoding="utf-8-sig",
            )
            _, summary = self._run_cli(in_dir, out_dir)
            self.assertEqual(summary["total_corrupted_lines"], 0)
            self.assertEqual(summary["human_sessions_count"], 1)

    def test_case_insensitive_whitespace_normalization(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            root = pathlib.Path(td)
            in_dir, out_dir = root / "in", root / "out"
            in_dir.mkdir()
            _write_jsonl(in_dir / "norm.jsonl", [
                _ev("n1", 1, "session_started", source=" Human "),
                _ev("n1", 2, "encounter_won", source="HUMAN", payload={"remaining_hp": 9, "total_turns": 5}),
            ])
            _, summary = self._run_cli(in_dir, out_dir)
            self.assertEqual(summary["human_sessions_count"], 1)
            self.assertEqual(summary["conflicting_sessions_count"], 0)


if __name__ == "__main__":
    unittest.main(verbosity=2)
