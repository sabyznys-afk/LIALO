#!/usr/bin/env python3
"""Repeatable verified Windows export pipeline for LIALO (Godot 4.7.2).

Per target (demo | desktop | both):
  1. Generate assets/meta/build_manifest.json from live Git HEAD.
  2. Run Godot --headless --import (unless --skip-import) so uid_cache.bin & imports are fresh.
  3. Export via Godot --headless --export-release.
  4. Parse the embedded Godot 4.7 PCK v4 binary directly to assert:
       - assets/meta/build_manifest.json matches live HEAD, short_commit, branch, build_target.
       - Every uid:// referenced in project.binary resolves in .godot/uid_cache.bin.
       - Critical runtime scripts/resources exist inside the PCK.
  5. Launch the exported EXE for --smoke-seconds with an isolated temp LIALO_TEST_PROFILE_DIR
     and assert it stays alive, prints the matching LIALO BUILD banner, and emits 0 stderr errors.
  6. Compute exact file size & SHA-256 and optionally save a JSON receipt.
"""
from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import time

DEFAULT_GODOT = r"C:\Users\arnos\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
UID_ALPHABET = "abcdefghijklmnopqrstuvwxy012345678"
UID_BASE = len(UID_ALPHABET)
UID_MAP = {ch: idx for idx, ch in enumerate(UID_ALPHABET)}

TARGETS = {
    "demo": {
        "preset": "Windows Demo",
        "rel_out": os.path.join("dist", "demo", "LIALO_Demo.exe"),
    },
    "desktop": {
        "preset": "Windows Desktop",
        "rel_out": os.path.join("build", "windows", "v0.5.0", "LIALO.exe"),
    },
}

REQUIRED_PCK_ENTRIES = [
    "scripts/downpour_root.gdc",
    "scripts/battle_table_3d.gdc",
    "scripts/battle/prehistoric_log_table_builder.gdc",
    "scripts/world/rome_campaign_world_builder.gdc",
    "default_bus_layout.tres.remap",
    "assets/meta/build_manifest.json",
    "project.binary",
    ".godot/uid_cache.bin",
]

ERROR_MARKERS = ("Unrecognized UID", "ERROR:", "SCRIPT ERROR", "Parse Error")


def _git(repo_root: str, *args: str) -> str:
    return subprocess.check_output(["git", *args], cwd=repo_root, text=True).strip()


def _sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            chunk = f.read(1024 * 1024)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest().upper()


def _decode_godot_uid(uid_str: str) -> int | None:
    if not uid_str or any(ch not in UID_MAP for ch in uid_str):
        return None
    val = 0
    for ch in uid_str:
        val = val * UID_BASE + UID_MAP[ch]
    return val & ((1 << 64) - 1)


def _read_pck_info(exe_path: str) -> dict:
    with open(exe_path, "rb") as f:
        f.seek(0, 2)
        end = f.tell()
        f.seek(end - 12)
        pck_size = struct.unpack("<Q", f.read(8))[0]
        tail_magic = f.read(4)
        if tail_magic != b"GDPC":
            raise RuntimeError(f"Missing trailing GDPC magic in {exe_path}: {tail_magic!r}")
        pck_start = end - pck_size - 12
        f.seek(pck_start)
        magic = f.read(4)
        if magic != b"GDPC":
            pck_start = end - pck_size
            f.seek(pck_start)
            magic = f.read(4)
        if magic != b"GDPC":
            raise RuntimeError(f"Could not locate embedded PCK header in {exe_path}")

        fmt, maj, min_, pat, flags = struct.unpack("<IIIII", f.read(20))
        file_base, dir_base = struct.unpack("<QQ", f.read(16))
        f.seek(pck_start + dir_base)
        fcnt = struct.unpack("<I", f.read(4))[0]
        entries: dict[str, tuple[int, int]] = {}
        for _ in range(fcnt):
            plen = struct.unpack("<I", f.read(4))[0]
            path = f.read(plen).rstrip(b"\x00").decode("utf-8", errors="replace")
            off, sz = struct.unpack("<QQ", f.read(16))
            f.read(20)  # md5 (16) + flags (4)
            entries[path] = (pck_start + file_base + off, sz)

        def read_entry(name: str) -> bytes:
            o, s = entries[name]
            f.seek(o)
            return f.read(s)

        manifest_raw = read_entry("assets/meta/build_manifest.json").decode("utf-8", errors="replace") if "assets/meta/build_manifest.json" in entries else ""
        project_bin = read_entry("project.binary") if "project.binary" in entries else b""
        uid_cache_buf = read_entry(".godot/uid_cache.bin") if ".godot/uid_cache.bin" in entries else b""

    uid_cache: dict[int, str] = {}
    if len(uid_cache_buf) >= 4:
        cnt = struct.unpack_from("<I", uid_cache_buf, 0)[0]
        pos = 4
        for _ in range(cnt):
            uid_u64 = struct.unpack_from("<Q", uid_cache_buf, pos)[0]
            pos += 8
            plen = struct.unpack_from("<I", uid_cache_buf, pos)[0]
            pos += 4
            pa = uid_cache_buf[pos : pos + plen].decode("utf-8", errors="replace")
            pos += plen
            uid_cache[uid_u64] = pa

    project_uids = sorted(set(m.decode("ascii") for m in re.findall(rb"uid://([a-z0-9]+)", project_bin)))

    return {
        "pck_format": fmt,
        "engine_header": f"{maj}.{min_}.{pat}",
        "flags": flags,
        "file_count": len(entries),
        "entries": set(entries.keys()),
        "manifest": json.loads(manifest_raw) if manifest_raw else {},
        "uid_cache": uid_cache,
        "project_uids": project_uids,
    }


def _run_smoke(exe_path: str, smoke_seconds: int, expected_short_sha: str) -> dict:
    profile_dir = tempfile.mkdtemp(prefix="lialo_smoke_")
    env = os.environ.copy()
    env["LIALO_TEST_PROFILE_DIR"] = profile_dir
    stdout_path = os.path.join(profile_dir, "stdout.log")
    stderr_path = os.path.join(profile_dir, "stderr.log")
    alive_full = False
    exit_code: int | None = None
    try:
        with open(stdout_path, "w", encoding="utf-8") as f_out, open(stderr_path, "w", encoding="utf-8") as f_err:
            proc = subprocess.Popen(
                [exe_path],
                cwd=os.path.dirname(exe_path),
                env=env,
                stdout=f_out,
                stderr=f_err,
            )
            t0 = time.monotonic()
            while time.monotonic() - t0 < smoke_seconds:
                if proc.poll() is not None:
                    exit_code = proc.returncode
                    break
                time.sleep(0.25)
            else:
                alive_full = True
                proc.terminate()
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait(timeout=5)
        stdout_txt = open(stdout_path, "r", encoding="utf-8", errors="replace").read() if os.path.exists(stdout_path) else ""
        stderr_txt = open(stderr_path, "r", encoding="utf-8", errors="replace").read() if os.path.exists(stderr_path) else ""
    finally:
        shutil.rmtree(profile_dir, ignore_errors=True)

    stderr_lines = [ln for ln in stderr_txt.splitlines() if ln.strip()]
    stdout_lines = [ln for ln in stdout_txt.splitlines() if ln.strip()]
    banner_lines = [ln for ln in stdout_lines if "LIALO BUILD" in ln]
    banner_ok = any(expected_short_sha in ln for ln in banner_lines)
    error_lines = [ln for ln in stderr_lines if any(tok in ln for tok in ERROR_MARKERS)]

    return {
        "alive_full_window": alive_full,
        "early_exit_code": exit_code,
        "smoke_seconds": smoke_seconds,
        "stdout_line_count": len(stdout_lines),
        "stderr_line_count": len(stderr_lines),
        "stderr_lines": stderr_lines,
        "error_lines": error_lines,
        "banner_lines": banner_lines,
        "banner_matches_head": banner_ok,
    }


def _export_and_verify_target(
    repo_root: str,
    godot_bin: str,
    target: str,
    skip_import: bool,
    smoke_seconds: int,
    import_timeout: int,
    export_timeout: int,
) -> dict:
    cfg = TARGETS[target]
    exe_path = os.path.join(repo_root, cfg["rel_out"])
    os.makedirs(os.path.dirname(exe_path), exist_ok=True)

    head_full = _git(repo_root, "rev-parse", "HEAD")
    head_short = _git(repo_root, "rev-parse", "--short", "HEAD")
    head_branch = _git(repo_root, "rev-parse", "--abbrev-ref", "HEAD")

    print(f"\n=== [{target.upper()}] STEP 1: Generate live build manifest ({head_short} on {head_branch}) ===")
    manifest_script = os.path.join(repo_root, "tools", "generate_build_manifest.py")
    subprocess.run(
        [sys.executable, manifest_script, "--target", target, "--repo", repo_root],
        check=True,
        timeout=30,
    )

    if not skip_import:
        print(f"=== [{target.upper()}] STEP 2: Godot --headless --import ===")
        t_imp = time.monotonic()
        with tempfile.TemporaryFile(mode="w+", encoding="utf-8", errors="replace") as f_imp:
            res_imp = subprocess.run(
                [godot_bin, "--headless", "--path", repo_root, "--import"],
                timeout=import_timeout,
                stdout=f_imp,
                stderr=subprocess.STDOUT,
            )
            imp_rc = res_imp.returncode
            imp_tail = ""
            if imp_rc != 0:
                f_imp.seek(0)
                imp_tail = f_imp.read()[-1500:]
        print(f"Import finished in {time.monotonic() - t_imp:.1f}s (rc={imp_rc})")
        if imp_rc != 0:
            raise RuntimeError(f"Godot --import failed (rc={imp_rc}):\n{imp_tail}")
    else:
        print(f"=== [{target.upper()}] STEP 2: Skipping --import (--skip-import) ===")

    print(f"=== [{target.upper()}] STEP 3: Export release preset '{cfg['preset']}' -> {exe_path} ===")
    t_exp = time.monotonic()
    with tempfile.TemporaryFile(mode="w+", encoding="utf-8", errors="replace") as f_exp:
        res_exp = subprocess.run(
            [godot_bin, "--headless", "--path", repo_root, "--export-release", cfg["preset"], exe_path],
            timeout=export_timeout,
            stdout=f_exp,
            stderr=subprocess.STDOUT,
        )
        exp_rc = res_exp.returncode
        exp_tail = ""
        if exp_rc != 0 or not os.path.exists(exe_path):
            f_exp.seek(0)
            exp_tail = f_exp.read()[-2000:]
    export_secs = round(time.monotonic() - t_exp, 2)
    print(f"Export finished in {export_secs}s (rc={exp_rc})")
    if exp_rc != 0 or not os.path.exists(exe_path):
        raise RuntimeError(f"Godot export failed (rc={exp_rc}):\n{exp_tail}")

    print(f"=== [{target.upper()}] STEP 4: Verify embedded PCK v4 ===")
    pck = _read_pck_info(exe_path)
    missing_entries = [p for p in REQUIRED_PCK_ENTRIES if p not in pck["entries"]]
    manifest = pck["manifest"]
    manifest_ok = (
        manifest.get("full_commit") == head_full
        and manifest.get("short_commit") == head_short
        and manifest.get("branch") == head_branch
        and manifest.get("build_target") == target
    )

    unresolved_uids: list[str] = []
    resolved_uids: dict[str, str] = {}
    for uid_str in pck["project_uids"]:
        uid_int = _decode_godot_uid(uid_str)
        if uid_int is not None and uid_int in pck["uid_cache"]:
            resolved_uids[f"uid://{uid_str}"] = pck["uid_cache"][uid_int]
        else:
            unresolved_uids.append(f"uid://{uid_str}")

    reports_entries = [p for p in pck["entries"] if p.startswith("reports/")]

    size_bytes = os.path.getsize(exe_path)
    sha256 = _sha256_file(exe_path)

    print(f"  PCK files={pck['file_count']} fmt={pck['pck_format']} reports_entries={len(reports_entries)}")
    print(f"  Manifest match={manifest_ok} ({manifest.get('short_commit')} / {manifest.get('branch')} / {manifest.get('build_target')})")
    print(f"  project.binary UIDs resolved={len(resolved_uids)} unresolved={unresolved_uids}")
    print(f"  Missing required entries={missing_entries}")
    print(f"  EXE size={size_bytes:,} B SHA256={sha256}")

    smoke: dict = {}
    if smoke_seconds > 0:
        print(f"=== [{target.upper()}] STEP 5: Isolated {smoke_seconds}s smoke launch ===")
        smoke = _run_smoke(exe_path, smoke_seconds, head_short)
        print(f"  alive={smoke['alive_full_window']} banner_ok={smoke['banner_matches_head']} stderr_lines={smoke['stderr_line_count']}")
        for bl in smoke["banner_lines"]:
            print(f"    STDOUT: {bl}")
        for el in smoke["stderr_lines"][:10]:
            print(f"    STDERR: {el}")

    checks_passed = (
        not missing_entries
        and manifest_ok
        and not unresolved_uids
        and (smoke_seconds <= 0 or (smoke.get("alive_full_window") and smoke.get("banner_matches_head") and smoke.get("stderr_line_count", 1) == 0))
    )

    return {
        "target": target,
        "preset": cfg["preset"],
        "exe_path": exe_path,
        "size_bytes": size_bytes,
        "sha256": sha256,
        "export_seconds": export_secs,
        "expected_commit": head_full,
        "expected_short_commit": head_short,
        "expected_branch": head_branch,
        "pck_file_count": pck["file_count"],
        "pck_format": pck["pck_format"],
        "pck_reports_entries": len(reports_entries),
        "manifest": manifest,
        "manifest_matches_head": manifest_ok,
        "missing_required_entries": missing_entries,
        "resolved_project_uids": resolved_uids,
        "unresolved_project_uids": unresolved_uids,
        "smoke": smoke,
        "checks_passed": checks_passed,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Export & verify LIALO Windows builds.")
    parser.add_argument("--target", choices=("demo", "desktop", "both"), default="both")
    parser.add_argument("--repo", default=os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))
    parser.add_argument("--godot", default=DEFAULT_GODOT)
    parser.add_argument("--skip-import", action="store_true")
    parser.add_argument("--smoke-seconds", type=int, default=10)
    parser.add_argument("--import-timeout", type=int, default=240)
    parser.add_argument("--export-timeout", type=int, default=600)
    parser.add_argument("--receipt", default="")
    args = parser.parse_args()

    repo_root = os.path.abspath(args.repo)
    targets = ["demo", "desktop"] if args.target == "both" else [args.target]
    results = []
    any_failed = False

    for idx, tgt in enumerate(targets):
        # Only need to run --import once on the first target if both are exported sequentially
        do_skip_import = args.skip_import or idx > 0
        rec = _export_and_verify_target(
            repo_root=repo_root,
            godot_bin=args.godot,
            target=tgt,
            skip_import=do_skip_import,
            smoke_seconds=args.smoke_seconds,
            import_timeout=args.import_timeout,
            export_timeout=args.export_timeout,
        )
        results.append(rec)
        if not rec["checks_passed"]:
            any_failed = True

    receipt = {
        "generated_utc": dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "repo_root": repo_root,
        "godot_bin": args.godot,
        "all_passed": not any_failed,
        "exports": results,
    }
    if args.receipt:
        receipt_path = os.path.abspath(args.receipt)
        os.makedirs(os.path.dirname(receipt_path), exist_ok=True)
        with open(receipt_path, "w", encoding="utf-8", newline="\n") as f:
            json.dump(receipt, f, indent=2)
            f.write("\n")
        print(f"\nWROTE RECEIPT: {receipt_path}")

    print(f"\n=== EXPORT VERIFICATION SUMMARY: {'ALL PASSED' if not any_failed else 'FAILED'} ===")
    return 1 if any_failed else 0


if __name__ == "__main__":
    sys.exit(main())
