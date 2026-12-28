#!/usr/bin/env python3
"""
Deterministic packager for LIALO Closed Playtest Windows ZIP distributions.
Pure Python 3 stdlib — zero external dependencies, zero network calls.

Bundles ONLY clean release files:
  - LIALO.exe (must have embedded PCK + MZ PE header)
  - Play_LIALO_Playtest_Mode.bat (isolated playtest_data/, OpenGL 3.3, --playtest-mode)
  - Play_LIALO_Session1_FTUE.bat (isolated playtest_data_ftue/, OpenGL 3.3, --playtest-mode --no-dev-unlock)
  - Play_LIALO_Normal.bat (OpenGL 3.3, Playtest Mode OFF)
  - README.txt (setup, Playtest Mode, privacy, troubleshooting, provenance)
  - PLAYTEST_GUIDE_6_SESSIONS.md
  - SHA256SUMS.txt (per-file checksums inside the archive)

Writes:
  - <out-dir>/LIALO_Closed_Playtest_<version>_win64.zip
  - <out-dir>/LIALO_Closed_Playtest_<version>_win64.zip.sha256
"""

from __future__ import annotations

import argparse
import hashlib
import json
import pathlib
import shutil
import sys
import zipfile

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent

DISALLOWED_PATTERNS = (
    ".env",
    ".pdb",
    ".import",
    ".uid",
    ".jsonl",
    "playtest_data",
    "ledger.jsonl",
    ".tmp",
    ".log",
    ".bak",
    "__pycache__",
)


def sha256_file(path: pathlib.Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while True:
            chunk = f.read(1024 * 1024)
            if not chunk:
                break
            h.update(chunk)
    return h.hexdigest()


def build_readme(version: str, manifest: dict) -> str:
    return (
        f"================================================================\n"
        f"LIALO — Closed Playtest Build {version} (Windows x64)\n"
        f"Fujira Studios\n"
        f"================================================================\n\n"
        f"BUILD PROVENANCE\n"
        f"----------------\n"
        f"Game Version : {manifest.get('game_version', 'unknown')}\n"
        f"Build Config : {manifest.get('build_config', 'unknown')}\n"
        f"Git Branch   : {manifest.get('branch', 'unknown')}\n"
        f"Git Commit   : {manifest.get('full_commit', 'unknown')}\n"
        f"Dirty Source : {manifest.get('dirty_source', manifest.get('dirty', 'unknown'))}\n"
        f"Engine       : {manifest.get('engine', 'Godot 4.7.2.stable')}\n"
        f"Renderer     : {manifest.get('renderer', 'GL_COMPATIBILITY')} (OpenGL 3.3)\n"
        f"Built (UTC)  : {manifest.get('build_timestamp_utc', 'unknown')}\n\n"
        f"SYSTEM REQUIREMENTS\n"
        f"-------------------\n"
        f"- Windows 10 or Windows 11 (64-bit)\n"
        f"- OpenGL 3.3-compatible GPU with up-to-date drivers\n"
        f"- ~1.2 GB free disk space after extraction\n"
        f"- No additional runtime or Godot installation required (PCK embedded in LIALO.exe)\n\n"
        f"SETUP & LAUNCH\n"
        f"--------------\n"
        f"1. Extract the ENTIRE ZIP archive to a normal writable folder, for example:\n"
        f"   C:\\Games\\LIALO_Closed_Playtest_{version}_win64\\\n"
        f"   Do NOT launch directly from inside the ZIP viewer or Program Files.\n"
        f"2. For playtesting Sessions 1-6 (all eras accessible, clean UI, no dev banners):\n"
        f"   Double-click Play_LIALO_Playtest_Mode.bat\n"
        f"   This enables Playtest Mode and isolates saves, telemetry logs, and bug\n"
        f"   reports inside .\\playtest_data\\ so your personal Godot saves are untouched.\n"
        f"3. Optional pure first-time progression (standard campaign locks):\n"
        f"   Double-click Play_LIALO_Session1_FTUE.bat\n"
        f"   Uses isolated .\\playtest_data_ftue\\ with --no-dev-unlock.\n"
        f"4. For normal play (Playtest Mode OFF), double-click:\n"
        f"   Play_LIALO_Normal.bat\n\n"
        f"HOW TO ENABLE PLAYTEST MODE MANUALLY\n"
        f"------------------------------------\n"
        f"Playtest Mode is strictly OFF by default. Enable it via ANY of:\n"
        f"  - Double-clicking Play_LIALO_Playtest_Mode.bat (recommended)\n"
        f"  - In-game Options -> Playtest Mode: ON\n"
        f"  - Passing --playtest-mode on the command line\n"
        f"  - Setting environment variable LIALO_PLAYTEST_MODE=1\n\n"
        f"FEEDBACK, BUG REPORTING & LOCAL PRIVACY\n"
        f"---------------------------------------\n"
        f"- Post-duel feedback: Click \"Playtest Feedback\" on the Victory/Defeat screen.\n"
        f"- Mid-duel bug report: Press [F9] (or click \"Report Issue [F9]\" bottom-right).\n"
        f"  Saves a local JSON report + optional screenshot without losing your duel.\n"
        f"- OFFLINE ONLY: Zero cloud analytics and ZERO automatic network uploads.\n"
        f"- Storage locations:\n"
        f"    With Play_LIALO_Playtest_Mode.bat : .\\playtest_data\\playtest_sessions\\\n"
        f"    Without isolated launcher         : %APPDATA%\\Godot\\app_userdata\\LIALO\\playtest_sessions\\\n"
        f"- Privacy reminder: Please do NOT enter your real name, email, phone number,\n"
        f"  or personal information in free-text feedback or bug reports. Free-text\n"
        f"  redaction is best-effort only (strips disallowed keys and redacts user paths,\n"
        f"  email-like tokens, and IPv4-like strings).\n"
        f"- Follow PLAYTEST_GUIDE_6_SESSIONS.md to complete and record the 6 sessions.\n\n"
        f"TROUBLESHOOTING\n"
        f"---------------\n"
        f"1. Windows SmartScreen warning (\"Windows protected your PC\"):\n"
        f"   This closed playtest EXE is unsigned. Click \"More info\" -> \"Run anyway\".\n"
        f"2. Game closes immediately or shows black/blank window:\n"
        f"   - Make sure the full ZIP was extracted to a writable folder.\n"
        f"   - Update your GPU driver (must support OpenGL 3.3).\n"
        f"   - On dual-GPU laptops, set LIALO.exe to \"High performance\" GPU in\n"
        f"     Windows Settings -> System -> Display -> Graphics.\n"
        f"   - Run Play_LIALO_Playtest_Mode.bat from Command Prompt to see error text.\n"
        f"3. Antivirus false positive:\n"
        f"   Unsigned Godot EXEs can occasionally trigger heuristic warnings.\n"
        f"   Verify SHA256SUMS.txt matches your archive before whitelisting.\n"
        f"4. Permissions / OneDrive lock issues:\n"
        f"   Avoid launching inside OneDrive-synced Desktop/Documents or Program Files.\n"
        f"   Move the extracted folder to C:\\Games\\LIALO_Playtest_{version}\\.\n"
        f"5. Resolution / UI scaling:\n"
        f"   Tested at 1366x768 and 1600x900. Adjust Windows display scaling or toggle\n"
        f"   Fullscreen/Windowed inside Options if UI feels tight.\n"
        f"6. Resetting playtest data:\n"
        f"   Delete the playtest_data\\ folder to start completely fresh.\n"
        f"   (Back up playtest_data\\playtest_sessions\\ first if you want to share logs!)\n\n"
        f"INTEGRITY CHECK\n"
        f"---------------\n"
        f"To verify LIALO.exe against SHA256SUMS.txt in PowerShell:\n"
        f"  Get-FileHash .\\LIALO.exe -Algorithm SHA256\n"
    )


def build_playtest_bat() -> str:
    return (
        "@echo off\r\n"
        "setlocal\r\n"
        "set \"SCRIPT_DIR=%~dp0\"\r\n"
        "set \"LIALO_TEST_PROFILE_DIR=%SCRIPT_DIR%playtest_data\"\r\n"
        "if not exist \"%LIALO_TEST_PROFILE_DIR%\" mkdir \"%LIALO_TEST_PROFILE_DIR%\"\r\n"
        "echo Launching LIALO Closed Playtest Mode (offline local telemetry enabled)...\r\n"
        "echo Local logs: %LIALO_TEST_PROFILE_DIR%\\playtest_sessions\\\r\n"
        "start \"\" \"%SCRIPT_DIR%LIALO.exe\" --rendering-driver opengl3 --playtest-mode\r\n"
    )


def build_ftue_bat() -> str:
    return (
        "@echo off\r\n"
        "setlocal\r\n"
        "set \"SCRIPT_DIR=%~dp0\"\r\n"
        "set \"LIALO_TEST_PROFILE_DIR=%SCRIPT_DIR%playtest_data_ftue\"\r\n"
        "if not exist \"%LIALO_TEST_PROFILE_DIR%\" mkdir \"%LIALO_TEST_PROFILE_DIR%\"\r\n"
        "echo Launching LIALO Session 1 FTUE Mode (standard progression + offline telemetry)...\r\n"
        "echo Local logs: %LIALO_TEST_PROFILE_DIR%\\playtest_sessions\\\r\n"
        "start \"\" \"%SCRIPT_DIR%LIALO.exe\" --rendering-driver opengl3 --playtest-mode --no-dev-unlock\r\n"
    )


def build_normal_bat() -> str:
    return (
        "@echo off\r\n"
        "setlocal\r\n"
        "start \"\" \"%~dp0LIALO.exe\" --rendering-driver opengl3\r\n"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description="Package LIALO Closed Playtest Windows ZIP.")
    parser.add_argument("--exe", required=True, help="Path to exported Windows LIALO.exe")
    parser.add_argument("--out-dir", required=True, help="Output directory for ZIP and .sha256")
    parser.add_argument("--version", default="0.1", help="Playtest build label (default: 0.1)")
    args = parser.parse_args()

    exe_path = pathlib.Path(args.exe).resolve()
    out_dir = pathlib.Path(args.out_dir).resolve()
    if not exe_path.is_file():
        print(f"ERROR: EXE not found: {exe_path}", file=sys.stderr)
        return 1

    exe_size = exe_path.stat().st_size
    if exe_size < 100 * 1024 * 1024:
        print(f"ERROR: EXE unexpectedly small ({exe_size} bytes); embedded PCK may be missing.", file=sys.stderr)
        return 1

    with exe_path.open("rb") as f:
        magic = f.read(2)
    if magic != b"MZ":
        print(f"ERROR: Invalid Windows PE header (expected MZ, got {magic!r})", file=sys.stderr)
        return 1

    guide_src = REPO_ROOT / "PLAYTEST_GUIDE_6_SESSIONS.md"
    manifest_src = REPO_ROOT / "assets" / "meta" / "build_manifest.json"
    if not guide_src.is_file():
        print(f"ERROR: Missing guide: {guide_src}", file=sys.stderr)
        return 1

    manifest = {}
    if manifest_src.is_file():
        manifest = json.loads(manifest_src.read_text(encoding="utf-8"))

    pkg_name = f"LIALO_Closed_Playtest_{args.version}_win64"
    stage_dir = out_dir / pkg_name
    zip_path = out_dir / f"{pkg_name}.zip"
    sha_path = out_dir / f"{pkg_name}.zip.sha256"

    if stage_dir.exists():
        shutil.rmtree(stage_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    stage_dir.mkdir(parents=True, exist_ok=True)

    # Copy strictly allowlisted release artifacts only
    shutil.copy2(exe_path, stage_dir / "LIALO.exe")
    shutil.copy2(guide_src, stage_dir / "PLAYTEST_GUIDE_6_SESSIONS.md")
    (stage_dir / "Play_LIALO_Playtest_Mode.bat").write_bytes(build_playtest_bat().encode("ascii"))
    (stage_dir / "Play_LIALO_Session1_FTUE.bat").write_bytes(build_ftue_bat().encode("ascii"))
    (stage_dir / "Play_LIALO_Normal.bat").write_bytes(build_normal_bat().encode("ascii"))
    (stage_dir / "README.txt").write_bytes(build_readme(args.version, manifest).replace("\n", "\r\n").encode("utf-8"))

    # Generate SHA256SUMS.txt for all staged payload files
    payload_files = sorted(p for p in stage_dir.iterdir() if p.is_file())
    sum_lines = [f"{sha256_file(p)}  {p.name}" for p in payload_files]
    (stage_dir / "SHA256SUMS.txt").write_bytes(("\r\n".join(sum_lines) + "\r\n").encode("ascii"))

    # Create ZIP archive with normalized forward-slash paths
    all_files = sorted(p for p in stage_dir.rglob("*") if p.is_file())
    for p in all_files:
        low = p.name.lower()
        for pat in DISALLOWED_PATTERNS:
            if pat in low:
                print(f"ERROR: Disallowed file in staging dir: {p}", file=sys.stderr)
                return 1

    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for p in all_files:
            arcname = f"{pkg_name}/{p.relative_to(stage_dir).as_posix()}"
            zf.write(p, arcname)

    # Verify archive integrity and contents
    with zipfile.ZipFile(zip_path, "r") as zf:
        bad = zf.testzip()
        if bad is not None:
            print(f"ERROR: Corrupt ZIP member: {bad}", file=sys.stderr)
            return 1
        names = zf.namelist()

    zip_sha = sha256_file(zip_path)
    zip_size = zip_path.stat().st_size
    sha_path.write_text(f"{zip_sha}  {zip_path.name}\n", encoding="ascii")

    # Clean temporary staging directory so only ZIP + .sha256 remain in out-dir
    shutil.rmtree(stage_dir)

    print(f"PACKAGED_ZIP={zip_path}")
    print(f"ZIP_SIZE_BYTES={zip_size}")
    print(f"ZIP_SIZE_MB={zip_size / (1024 * 1024):.2f}")
    print(f"ZIP_SHA256={zip_sha}")
    print(f"SHA_FILE={sha_path}")
    print("ARCHIVE_ENTRIES:")
    for n in names:
        print(f"  - {n}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
