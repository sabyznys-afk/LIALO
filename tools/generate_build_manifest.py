#!/usr/bin/env python3
"""Generate assets/meta/build_manifest.json from live Git state."""
from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import subprocess
import sys

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
DEFAULT_OUT_PATH = os.path.join(REPO_ROOT, "assets", "meta", "build_manifest.json")

TARGET_DEFAULTS = {
    "demo": {
        "version": "0.5.0-demo-phase8",
        "config": "demo-release-phase8",
    },
    "desktop": {
        "version": "0.5.0-phase8",
        "config": "desktop-release-phase8",
    },
    "dev": {
        "version": "0.5.0-dev-phase8",
        "config": "dev-local-phase8",
    },
}


def _git(repo_root: str, *args: str) -> str:
    try:
        out = subprocess.check_output(
            ["git", *args],
            cwd=repo_root,
            stderr=subprocess.DEVNULL,
            text=True,
        )
        return out.rstrip("\r\n")
    except Exception:
        return "unknown"


def _parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Generate live build_manifest.json from Git state.")
    parser.add_argument(
        "--target",
        choices=("demo", "desktop", "dev"),
        default=os.environ.get("LIALO_BUILD_TARGET", "demo"),
        help="Build target identifier (demo, desktop, dev).",
    )
    parser.add_argument(
        "--version",
        default=os.environ.get("LIALO_BUILD_VERSION", ""),
        help="Game version string (overrides target default).",
    )
    parser.add_argument(
        "--config",
        default=os.environ.get("LIALO_BUILD_CONFIG", ""),
        help="Build config string (overrides target default).",
    )
    parser.add_argument(
        "--output",
        default=DEFAULT_OUT_PATH,
        help="Output JSON path (default: assets/meta/build_manifest.json).",
    )
    parser.add_argument(
        "--repo",
        default=REPO_ROOT,
        help="Repository root path (defaults to parent of tools/).",
    )
    return parser.parse_args()


def main() -> int:
    args = _parse_args()
    repo_root = os.path.abspath(args.repo)
    out_path = os.path.abspath(args.output)
    defaults = TARGET_DEFAULTS[args.target]

    full_commit = _git(repo_root, "rev-parse", "HEAD").strip()
    short_commit = _git(repo_root, "rev-parse", "--short", "HEAD").strip()
    branch = _git(repo_root, "rev-parse", "--abbrev-ref", "HEAD").strip()
    remote_commit = _git(repo_root, "rev-parse", f"origin/{branch}").strip() if branch != "unknown" else "unknown"

    porcelain_raw = _git(repo_root, "status", "--porcelain", "--untracked-files=no")
    if porcelain_raw == "unknown":
        dirty_lines: list[str] = []
        source_dirty_lines: list[str] = []
        dirty = False
        dirty_source = False
    else:
        dirty_lines = []
        source_dirty_lines = []
        for ln in porcelain_raw.splitlines():
            if not ln.strip():
                continue
            norm = ln[3:].strip().replace("\\", "/") if len(ln) > 3 else ln.strip().replace("\\", "/")
            if norm == "assets/meta/build_manifest.json":
                continue
            dirty_lines.append(norm)
            if not norm.startswith("graphify-out/"):
                source_dirty_lines.append(norm)
        dirty = bool(dirty_lines)
        dirty_source = bool(source_dirty_lines)

    version = args.version or defaults["version"]
    build_config = args.config or defaults["config"]
    renderer = "GL_COMPATIBILITY"
    timestamp = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")

    manifest = {
        "game_version": version,
        "build_target": args.target,
        "full_commit": full_commit,
        "short_commit": short_commit,
        "branch": branch,
        "remote_branch_commit": remote_commit,
        "dirty": dirty,
        "dirty_source": dirty_source,
        "build_timestamp_utc": timestamp,
        "renderer": renderer,
        "build_config": build_config,
        "engine": "Godot 4.7.2.stable",
    }

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    print(f"WROTE {out_path}")
    print(json.dumps(manifest, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
