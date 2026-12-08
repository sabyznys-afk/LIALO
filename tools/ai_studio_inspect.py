#!/usr/bin/env python3
"""Read-only inspector helper for the LIALO AI Studio environment.

Subcommands:
  summary  - List active root instructions, rules, skills, and studio docs
  tests    - Inventory verify_*.gd / verify_*.py suites cleanly
  assets   - Summarize asset counts, byte sizes, and sample PNG dimensions
  changes  - Map current git status/diff files to recommended Skills and verification suites
"""

from __future__ import annotations

import argparse
import json
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def read_png_info(path: Path) -> tuple[int, int, str] | None:
    """Read PNG width, height, and color mode directly from IHDR header."""
    try:
        with path.open("rb") as f:
            hdr = f.read(26)
        if len(hdr) < 26 or hdr[:8] != b"\x89PNG\r\n\x1a\n" or hdr[12:16] != b"IHDR":
            return None
        w, h, _bit_depth, color_type = struct.unpack(">IIBB", hdr[16:26])
        modes = {0: "L", 2: "RGB", 3: "P", 4: "LA", 6: "RGBA"}
        return w, h, modes.get(color_type, f"type={color_type}")
    except Exception:
        return None


def cmd_summary(as_json: bool) -> int:
    rules = sorted(p.name for p in (ROOT / ".agents" / "rules").glob("*.md")) if (ROOT / ".agents" / "rules").is_dir() else []
    skills = sorted(p.name for p in (ROOT / ".agents" / "skills").iterdir() if p.is_dir()) if (ROOT / ".agents" / "skills").is_dir() else []
    docs = sorted(p.name for p in (ROOT / "docs" / "ai-studio").glob("*.md")) if (ROOT / "docs" / "ai-studio").is_dir() else []
    data = {"root_instructions": ["AGENTS.md", "GEMINI.md"], "rules": rules, "skills": skills, "studio_docs": docs}
    if as_json:
        print(json.dumps(data, indent=2))
    else:
        print(f"Root Instructions: {', '.join(data['root_instructions'])}")
        print(f"Rules ({len(rules)}): {', '.join(rules)}")
        print(f"Skills ({len(skills)}): {', '.join(skills)}")
        print(f"Studio Docs ({len(docs)}): {', '.join(docs)}")
    return 0


def cmd_tests(as_json: bool) -> int:
    tools_dir = ROOT / "tools"
    gd_tests = sorted(tools_dir.glob("verify_*.gd"))
    py_tests = sorted(tools_dir.glob("verify_*.py")) + sorted(tools_dir.glob("validate_*.py"))
    entries = []
    for p in gd_tests:
        txt = p.read_text(encoding="utf-8", errors="ignore")
        has_timer = "create_timer(" in txt
        first_doc = ""
        for ln in txt.splitlines()[1:6]:
            if ln.startswith("##"):
                first_doc = ln.lstrip("# ").strip()
                break
        entries.append({"file": f"tools/{p.name}", "kind": "godot_headless", "failsafe_timer": has_timer, "summary": first_doc})
    for p in py_tests:
        entries.append({"file": f"tools/{p.name}", "kind": "python", "failsafe_timer": True, "summary": "Python validator"})

    if as_json:
        print(json.dumps(entries, indent=2))
    else:
        print(f"=== LIALO VERIFICATION SUITES ({len(entries)}) ===")
        for e in entries:
            flag = "timer:ok" if e["failsafe_timer"] else "timer:none"
            print(f"  {e['file']:42s} [{e['kind']:14s} | {flag}] {e['summary']}")
    return 0


def cmd_assets(as_json: bool) -> int:
    assets_dir = ROOT / "assets"
    summary: dict[str, dict[str, object]] = {}
    for sub in sorted(assets_dir.iterdir()):
        if not sub.is_dir():
            continue
        files = [p for p in sub.rglob("*") if p.is_file() and p.suffix.lower() != ".import"]
        total_bytes = sum(p.stat().st_size for p in files)
        pngs = [p for p in files if p.suffix.lower() == ".png"]
        dims: dict[str, int] = {}
        for png in pngs[:80]:
            info = read_png_info(png)
            if info:
                key = f"{info[0]}x{info[1]} {info[2]}"
                dims[key] = dims.get(key, 0) + 1
        summary[sub.name] = {
            "files": len(files),
            "size_mb": round(total_bytes / (1024.0 * 1024.0), 2),
            "png_count": len(pngs),
            "sample_dimensions": dims,
        }
    if as_json:
        print(json.dumps(summary, indent=2))
    else:
        print("=== LIALO ASSETS INVENTORY ===")
        for cat, info in summary.items():
            dims_s = ", ".join(f"{k} ({v})" for k, v in sorted(info["sample_dimensions"].items()))
            print(f"  assets/{cat:16s} files={info['files']:4d}  size={info['size_mb']:6.2f} MB  samples=[{dims_s}]")
    return 0


def cmd_changes(as_json: bool) -> int:
    res = subprocess.run(["git", "-C", str(ROOT), "status", "--porcelain"], capture_output=True, text=True)
    changed: list[str] = []
    for line in res.stdout.splitlines():
        if len(line) > 3:
            changed.append(line[3:].strip().strip('"'))

    skills: set[str] = set()
    suites: set[str] = set()
    for f in changed:
        fl = f.lower().replace("\\", "/")
        if "tutorial" in fl or "deck_builder" in fl:
            skills.update(["ux-tutorial-and-onboarding", "card-and-deckbuilder-design"])
            suites.update(["verify_v0431_tutorial_recovery.gd", "verify_v043_player_experience.gd"])
        if fl.startswith("scripts/mp/"):
            skills.add("multiplayer-and-network-engineering")
            suites.update(["verify_v041_mp_integrity.gd", "verify_progression_mp.gd"])
        if fl.startswith("scripts/campaign/"):
            skills.update(["campaign-and-level-design", "narrative-lore-and-dialogue"])
            suites.update(["verify_v041_campaign_integrity.gd", "verify_v042_world_identity.gd"])
        if fl.startswith("assets/i18n/"):
            skills.add("localization-and-accessibility")
            suites.update(["verify_i18n.py", "verify_i18n_runtime.gd", "verify_i18n_ui.gd"])
        if fl.startswith(".agents/") or fl.startswith("docs/ai-studio/") or f == "AGENTS.md":
            skills.add("tooling-and-development-automation")
            suites.add("validate_ai_studio.py")
        if fl.endswith(".gd"):
            skills.add("godot-gdscript-engineering")

    out = {"changed_files": changed, "recommended_skills": sorted(skills), "recommended_suites": sorted(suites)}
    if as_json:
        print(json.dumps(out, indent=2))
    else:
        print(f"Changed/Untracked files ({len(changed)}):")
        for f in changed[:25]:
            print(f"  - {f}")
        if len(changed) > 25:
            print(f"  ... (+{len(changed) - 25} more)")
        print("Recommended Skills:", ", ".join(out["recommended_skills"]) or "none")
        print("Recommended Verification:", ", ".join(out["recommended_suites"]) or "none")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Inspect LIALO AI Studio tree, tests, assets, and changes.")
    parser.add_argument("command", choices=("summary", "tests", "assets", "changes"))
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args()

    dispatch = {
        "summary": cmd_summary,
        "tests": cmd_tests,
        "assets": cmd_assets,
        "changes": cmd_changes,
    }
    return dispatch[args.command](args.json)


if __name__ == "__main__":
    sys.exit(main())
