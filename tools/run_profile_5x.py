#!/usr/bin/env python3
"""Run tools/profile_performance_release.gd 5 times sequentially under OpenGL 3.3 and aggregate statistics."""

from __future__ import annotations

import json
import math
import os
import shutil
import statistics
import subprocess
import tempfile
from pathlib import Path

GODOT_EXE = r"C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
PROJECT_DIR = Path(r"D:\downpour-godot")
RESULTS_JSON = PROJECT_DIR / "reports" / "performance_implementation" / "profile_release_results.json"
OUT_SUMMARY = PROJECT_DIR / "reports" / "performance_implementation" / "profile_5x_summary.json"


def pct(sorted_vals: list[float], q: float) -> float:
    if not sorted_vals:
        return 0.0
    idx = max(0, min(len(sorted_vals) - 1, int(math.floor((len(sorted_vals) - 1) * q))))
    return sorted_vals[idx]


def summarize(vals: list[float]) -> dict[str, float]:
    s = sorted(vals)
    return {
        "min": round(s[0], 2),
        "median": round(statistics.median(s), 2),
        "mean": round(statistics.mean(s), 2),
        "p95": round(pct(s, 0.95), 2),
        "p99": round(pct(s, 0.99), 2),
        "max": round(s[-1], 2),
    }


def main() -> int:
    runs: list[dict] = []
    temp_root = Path(tempfile.gettempdir())

    for run_idx in range(1, 6):
        prof_dir = temp_root / f"lialo_prof_5x_{run_idx}"
        if prof_dir.exists():
            shutil.rmtree(prof_dir, ignore_errors=True)
        prof_dir.mkdir(parents=True, exist_ok=True)

        env = os.environ.copy()
        env["LIALO_TEST_PROFILE_DIR"] = str(prof_dir)

        cmd = [
            GODOT_EXE,
            "--path",
            str(PROJECT_DIR),
            "--rendering-driver",
            "opengl3",
            "--script",
            "res://tools/profile_performance_release.gd",
        ]
        print(f"=== Run {run_idx}/5 (profile={prof_dir}) ===", flush=True)
        proc = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=120)
        if proc.returncode != 0:
            print(f"Run {run_idx} FAILED rc={proc.returncode}")
            print(proc.stdout[-2000:])
            print(proc.stderr[-2000:])
            return proc.returncode

        if not RESULTS_JSON.exists():
            print(f"Missing output JSON after run {run_idx}: {RESULTS_JSON}")
            return 2
        with RESULTS_JSON.open("r", encoding="utf-8") as fh:
            data = json.load(fh)
        runs.append(data)
        shutil.rmtree(prof_dir, ignore_errors=True)

    scene_labels = [s["label"] for s in runs[0]["scenes"]]
    action_labels = [a["label"] for a in runs[0]["actions"]]

    scene_fields = [
        "load_ms",
        "avg_fps",
        "avg_ms",
        "median_ms",
        "p95_ms",
        "p99_ms",
        "max_ms",
        "draw_calls",
        "rendered_objects",
        "active_nodes",
        "vram_mb",
        "ram_mb",
    ]
    scenes_agg: dict[str, dict] = {}
    for label in scene_labels:
        rows = [next(s for s in r["scenes"] if s["label"] == label) for r in runs]
        scenes_agg[label] = {
            f: summarize([float(row[f]) for row in rows]) for f in scene_fields
        }

    action_fields = ["sync_ms", "next_frame_ms", "total_ms"]
    actions_agg: dict[str, dict] = {}
    for label in action_labels:
        rows = [next(a for a in r["actions"] if a["label"] == label) for r in runs]
        actions_agg[label] = {
            f: summarize([float(row[f]) for row in rows]) for f in action_fields
        }

    summary = {
        "run_count": len(runs),
        "hardware": runs[-1].get("hardware", {}),
        "exit_orphan_nodes": [r.get("exit_orphan_nodes", -1) for r in runs],
        "scenes": scenes_agg,
        "actions": actions_agg,
        "diagnostics_last_run": runs[-1].get("diagnostics", {}),
        "raw_runs": runs,
    }
    OUT_SUMMARY.parent.mkdir(parents=True, exist_ok=True)
    with OUT_SUMMARY.open("w", encoding="utf-8") as fh:
        json.dump(summary, fh, indent=2)
    print(f"AGGREGATED_5X_DONE out={OUT_SUMMARY}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
