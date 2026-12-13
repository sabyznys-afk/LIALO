"""LIALO Shared AI Development Toolchain Verifier & Secret Scanner.

Checks required local tools/files safely (without reading/printing credential contents)
and performs --secret-scan across Git-tracked files to prevent credential leaks.
"""

from __future__ import annotations

import argparse
import importlib.util
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]

BINARY_EXTS = {
    ".png", ".jpg", ".jpeg", ".webp", ".svg", ".ico", ".mp3", ".wav", ".ogg",
    ".ttf", ".otf", ".woff", ".woff2", ".glb", ".gltf", ".blend", ".fbx",
    ".exe", ".dll", ".so", ".dylib", ".zip", ".7z", ".pdf", ".ctex",
}

SECRET_PATTERNS = [
    ("RSA/SSH Private Key", re.compile(r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----")),
    ("Google API Key", re.compile(r"AIza[0-9A-Za-z\-_]{35}")),
    ("GitHub Classic Token", re.compile(r"\bghp_[0-9A-Za-z]{36}\b")),
    ("GitHub Fine-Grained PAT", re.compile(r"\bgithub_pat_[0-9A-Za-z_]{30,}\b")),
    ("OpenAI/Anthropic Key", re.compile(r"\bsk-(?:proj-|ant-)?[0-9A-Za-z\-_]{24,}\b")),
    ("Google OAuth Bearer", re.compile(r"\bya29\.[0-9A-Za-z\-_]{20,}\b")),
    ("Raw OAuth Client Secret JSON", re.compile(r'"client_secret"\s*:\s*"[^"]{12,}"')),
]


def find_godot() -> str | None:
    env_bin = os.environ.get("GODOT_BIN", "").strip()
    if env_bin and Path(env_bin).exists():
        return env_bin
    for name in ("godot", "Godot_v4.7.2-stable_win64_console.exe"):
        found = shutil.which(name)
        if found:
            return found
    downloads = Path.home() / "Downloads" / "Godot_v4.7.2-stable_win64.exe" / "Godot_v4.7.2-stable_win64_console.exe"
    if downloads.exists():
        return str(downloads)
    return None


def check_tools() -> list[tuple[str, bool, str]]:
    results: list[tuple[str, bool, str]] = []
    results.append(("python>=3.10", sys.version_info >= (3, 10), sys.version.split()[0]))
    for mod in ("PIL", "numpy"):
        ok = importlib.util.find_spec(mod) is not None
        results.append((f"python:{mod}", ok, "installed" if ok else "missing"))
    git_bin = shutil.which("git")
    results.append(("git", git_bin is not None, git_bin or "missing"))
    godot_bin = find_godot()
    results.append(("godot-4.7.2", godot_bin is not None, godot_bin or "not found in GODOT_BIN/Downloads"))
    req_files = [
        "docs/development/AI_TOOLCHAIN.md",
        "docs/development/AI_TOOLCHAIN_REQUIRED.md",
        "tools/ai_toolchain/manifest.yaml",
        "tools/ai_toolchain/setup/.env.example",
        "tools/ai_toolchain/setup/setup_windows.ps1",
    ]
    for rf in req_files:
        p = ROOT / rf
        results.append((f"doc:{rf}", p.exists(), "present" if p.exists() else "missing"))
    mcp_cfg = Path.home() / ".gemini" / "config" / "mcp_config.json"
    if not mcp_cfg.exists():
        mcp_cfg = Path.home() / ".gemini" / "antigravity" / "mcp_config.json"
    results.append(("mcp_config_local", True, "present (uninspected)" if mcp_cfg.exists() else "optional / not present"))
    return results


def scan_tracked_secrets() -> list[str]:
    proc = subprocess.run(
        ["git", "ls-files"],
        cwd=str(ROOT),
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        return ["git ls-files failed"]
    findings: list[str] = []
    self_rel = Path(__file__).resolve().relative_to(ROOT.resolve()).as_posix()
    for rel in proc.stdout.splitlines():
        rel_clean = rel.strip()
        if not rel_clean or rel_clean == self_rel:
            continue
        p = ROOT / rel_clean
        if not p.is_file() or p.suffix.lower() in BINARY_EXTS:
            continue
        try:
            text = p.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        for label, rx in SECRET_PATTERNS:
            if rx.search(text):
                findings.append(f"{rel_clean}: matched {label}")
    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify LIALO shared AI toolchain and scan for secrets.")
    parser.add_argument("--secret-scan", action="store_true", help="Scan git-tracked text files for credentials.")
    args = parser.parse_args()

    checks = check_tools()
    failed = False
    for name, ok, info in checks:
        tag = "PASS" if ok else "FAIL"
        print(f"[{tag}] {name}: {info}")
        if not ok:
            failed = True

    if args.secret_scan:
        findings = scan_tracked_secrets()
        if findings:
            for f in findings:
                print(f"[SECRET_ALERT] {f}")
            failed = True
        else:
            print("[PASS] secret-scan: 0 leaked credentials found across git-tracked text files.")

    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
