#!/usr/bin/env python3
"""Generate D:/downpour-godot/assets/meta/build_manifest.json from live Git state."""
from __future__ import annotations

import datetime as dt
import json
import os
import subprocess
import sys

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_PATH = os.path.join(REPO_ROOT, "assets", "meta", "build_manifest.json")


def _git(*args: str) -> str:
    try:
        out = subprocess.check_output(
            ["git", *args],
            cwd=REPO_ROOT,
            stderr=subprocess.DEVNULL,
            text=True,
        )
        return out.strip()
    except Exception:
        return "unknown"


def main() -> int:
    full_commit = _git("rev-parse", "HEAD")
    short_commit = _git("rev-parse", "--short", "HEAD")
    branch = _git("rev-parse", "--abbrev-ref", "HEAD")
    porcelain_raw = _git("status", "--porcelain", "--untracked-files=no")
    dirty_lines = [
        ln for ln in porcelain_raw.splitlines()
        if ln.strip() and "assets/meta/build_manifest.json" not in ln.replace("\\", "/")
    ]
    dirty = bool(dirty_lines and porcelain_raw != "unknown")
    remote_commit = _git("rev-parse", f"origin/{branch}") if branch != "unknown" else "unknown"
    build_config = os.environ.get("LIALO_BUILD_CONFIG", "demo-qa-phase4_1")
    version = os.environ.get("LIALO_BUILD_VERSION", "0.5.0-demo-phase4.1")
    renderer = "GL_COMPATIBILITY"
    timestamp = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

    manifest = {
        "game_version": version,
        "full_commit": full_commit,
        "short_commit": short_commit,
        "branch": branch,
        "remote_branch_commit": remote_commit,
        "dirty": dirty,
        "build_timestamp_utc": timestamp,
        "renderer": renderer,
        "build_config": build_config,
        "engine": "Godot 4.7.2.stable",
    }

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with open(OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    print(f"WROTE {OUT_PATH}")
    print(json.dumps(manifest, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
