#!/usr/bin/env python3
"""Automated 16-suite Pre-Playtest QA Gate for LIALO.

Runs every required verification suite sequentially with an isolated temp
LIALO_TEST_PROFILE_DIR per suite, captures exit codes, durations, warnings,
and ObjectDB leak counts, and emits reports/pre_playtest_qa/pre_playtest_summary.json.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
DEFAULT_GODOT = r"C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
DEFAULT_OUT = os.path.join(REPO_ROOT, "reports", "pre_playtest_qa", "pre_playtest_summary.json")

SUITES = [
    ("verify_ci_headless", "godot", "tools/verify_ci_headless.gd"),
    ("verify_phase8_p0_batch1", "godot", "tools/verify_phase8_p0_batch1.gd"),
    ("verify_phase8_batch_a", "godot", "tools/verify_phase8_batch_a.gd"),
    ("verify_phase8_batch_b", "godot", "tools/verify_phase8_batch_b.gd"),
    ("verify_phase8_comics_and_waterfall", "godot", "tools/verify_phase8_comics_and_waterfall.gd"),
    ("verify_global_opening_cinema", "godot", "tools/verify_global_opening_cinema.gd"),
    ("verify_pre_playtest_gameplay", "godot", "tools/verify_pre_playtest_gameplay.gd"),
    ("verify_phase7_living_opponents", "godot", "tools/verify_phase7_living_opponents.gd"),
    ("verify_phase6_stage_b", "godot", "tools/verify_phase6_stage_b.gd"),
    ("verify_phase6_stage_c", "godot", "tools/verify_phase6_stage_c.gd"),
    ("verify_phase6_stage_d", "godot", "tools/verify_phase6_stage_d.gd"),
    ("verify_campaign_overhaul", "godot", "tools/verify_campaign_overhaul.gd"),
    ("verify_egypt_rome_campaigns", "godot", "tools/verify_egypt_rome_campaigns.gd"),
    ("verify_loading_and_performance_matrix", "godot", "tools/verify_loading_and_performance_matrix.gd"),
    ("verify_i18n_all_10", "python", "tools/verify_i18n.py --require-all-10"),
    ("verify_toolchain_secret_scan", "python", "tools/ai_toolchain/verification/verify_toolchain.py --secret-scan"),
]


def _git(*args: str) -> str:
    try:
        return subprocess.check_output(["git", *args], cwd=REPO_ROOT, text=True, stderr=subprocess.DEVNULL).strip()
    except Exception:
        return "unknown"


def _parse_counts(combined: str) -> dict:
    passed = None
    failed = None
    # Match patterns like "30 passed, 0 failed", "30 PASS, 0 FAIL", "ALL PASSED"
    m = re.search(r"(\d+)\s+passed,\s*(\d+)\s+failed", combined, re.I)
    if m:
        passed, failed = int(m.group(1)), int(m.group(2))
    else:
        m2 = re.search(r"(\d+)\s+PASS,\s*(\d+)\s+FAIL", combined, re.I)
        if m2:
            passed, failed = int(m2.group(1)), int(m2.group(2))

    leaks = 0
    m_leak = re.search(r"(\d+)\s+resources?\s+still\s+in\s+use\s+at\s+exit", combined, re.I)
    if m_leak:
        leaks += int(m_leak.group(1))
    m_obj = re.search(r"Leaked\s+instance.*?(\d+)", combined, re.I)
    if not m_obj:
        m_obj_cnt = len(re.findall(r"ObjectDB instances leaked at exit", combined, re.I))
        if m_obj_cnt:
            m_num = re.search(r"(\d+)\s+ObjectDB\s+instances?", combined, re.I)
            leaks = max(leaks, int(m_num.group(1)) if m_num else m_obj_cnt)
    m_rid = re.search(r"(\d+)\s+RID allocations?", combined, re.I)
    rid_leaks = int(m_rid.group(1)) if m_rid else 0

    m_orphan = re.search(r"(\d+)\s+instances?\s+were\s+leaked", combined, re.I)
    if m_orphan:
        leaks = max(leaks, int(m_orphan.group(1)))

    # Also capture explicit "WARNING:" / "ERROR:" line counts
    err_lines = len(re.findall(r"(?m)^.*(?:SCRIPT ERROR|ERROR:).*$", combined))
    warn_lines = len(re.findall(r"(?m)^.*WARNING:.*$", combined))
    return {
        "passed": passed,
        "failed": failed,
        "objectdb_or_resource_leaks": leaks,
        "rid_leaks": rid_leaks,
        "error_lines": err_lines,
        "warning_lines": warn_lines,
    }


def _run_suite(name: str, kind: str, spec: str, godot_bin: str, timeout_sec: int) -> dict:
    profile_dir = tempfile.mkdtemp(prefix=f"lialo_qa_{name}_")
    env = os.environ.copy()
    env["LIALO_TEST_PROFILE_DIR"] = profile_dir
    if kind == "godot":
        cmd = [godot_bin, "--headless", "--path", REPO_ROOT, "-s", f"res://{spec}"]
    else:
        parts = spec.split()
        cmd = [sys.executable, os.path.join(REPO_ROOT, parts[0]), *parts[1:]]

    t0 = time.monotonic()
    timed_out = False
    rc = -1
    stdout = ""
    stderr = ""
    try:
        res = subprocess.run(
            cmd,
            cwd=REPO_ROOT,
            env=env,
            timeout=timeout_sec,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
        rc = res.returncode
        stdout = res.stdout or ""
        stderr = res.stderr or ""
    except subprocess.TimeoutExpired as exc:
        timed_out = True
        stdout = (exc.stdout.decode("utf-8", errors="replace") if isinstance(exc.stdout, bytes) else (exc.stdout or ""))
        stderr = (exc.stderr.decode("utf-8", errors="replace") if isinstance(exc.stderr, bytes) else (exc.stderr or ""))
    finally:
        shutil.rmtree(profile_dir, ignore_errors=True)

    elapsed = round(time.monotonic() - t0, 2)
    combined = stdout + "\n" + stderr
    metrics = _parse_counts(combined)
    tail_lines = [ln for ln in (stdout.splitlines() + stderr.splitlines()) if ln.strip()][-6:]

    ok = (not timed_out) and rc == 0
    return {
        "name": name,
        "kind": kind,
        "spec": spec,
        "ok": ok,
        "exit_code": rc,
        "timed_out": timed_out,
        "duration_sec": elapsed,
        "metrics": metrics,
        "tail": tail_lines,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Run LIALO 16-suite Pre-Playtest QA Gate.")
    parser.add_argument("--godot", default=DEFAULT_GODOT)
    parser.add_argument("--timeout", type=int, default=115)
    parser.add_argument("--output", default=DEFAULT_OUT)
    parser.add_argument("--export-receipt", default="")
    args = parser.parse_args()

    print(f"=== LIALO PRE-PLAYTEST QA GATE ({len(SUITES)} suites) ===")
    results = []
    passed_cnt = 0
    failed_cnt = 0

    for name, kind, spec in SUITES:
        print(f"  -> Running {name} ...", flush=True)
        rec = _run_suite(name, kind, spec, args.godot, args.timeout)
        results.append(rec)
        status = "PASS" if rec["ok"] else ("TIMEOUT" if rec["timed_out"] else f"FAIL(rc={rec['exit_code']})")
        leak_note = ""
        lk = rec["metrics"]["objectdb_or_resource_leaks"]
        if lk > 0:
            leak_note = f" | leaks={lk}"
        print(f"     [{status}] {name} ({rec['duration_sec']}s){leak_note}")
        if rec["ok"]:
            passed_cnt += 1
        else:
            failed_cnt += 1
            for tl in rec["tail"]:
                print(f"       {tl}")

    export_info = {}
    if args.export_receipt and os.path.exists(args.export_receipt):
        try:
            export_info = json.load(open(args.export_receipt, "r", encoding="utf-8"))
        except Exception as exc:
            export_info = {"error": str(exc)}

    summary = {
        "generated_utc": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "git_commit": _git("rev-parse", "HEAD"),
        "git_short_commit": _git("rev-parse", "--short", "HEAD"),
        "git_branch": _git("rev-parse", "--abbrev-ref", "HEAD"),
        "engine": "Godot 4.7.2.stable",
        "renderer": "gl_compatibility (headless dummy for CI suites)",
        "suites_total": len(SUITES),
        "suites_passed": passed_cnt,
        "suites_failed": failed_cnt,
        "all_passed": failed_cnt == 0,
        "suites": results,
        "exports": export_info.get("exports", []) if isinstance(export_info, dict) else [],
    }

    out_path = os.path.abspath(args.output)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(summary, f, indent=2)
        f.write("\n")

    print(f"\n=== QA GATE SUMMARY: {passed_cnt}/{len(SUITES)} PASSED ({failed_cnt} FAILED) ===")
    print(f"WROTE SUMMARY: {out_path}")
    return 0 if failed_cnt == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
