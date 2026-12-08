---
name: tooling-and-development-automation
description: Builds and maintains safe, deterministic Python and GDScript developer tools in LIALO/tools for asset inspection, localization checks, contact sheets, and AI Studio validation without duplicating existing scripts.
---

# Tooling & Development Automation

## When to Use
- Inspecting or extending repository automation scripts (`tools/validate_ai_studio.py`, `tools/ai_studio_inspect.py`, `tools/verify_i18n.py`, or new `v0.5.0` contact-sheet / asset validators).
- Converting repetitive deterministic chores from `NEVER_GET_TO_BACKLOG.md` into reliable CLI tools.

## When NOT to Use
- Ad-hoc one-liner tasks faster to perform directly, or creating redundant scripts duplicating existing `tools/*.py` utilities.

## LIALO Context & Key Files
- Existing tools: `tools/validate_ai_studio.py`, `tools/ai_studio_inspect.py`, `tools/extract_i18n.py`, `tools/verify_i18n.py`, plus Blender/Pillow asset scripts in `tools/`.

## Workflow
1. **Inspect `tools/` Before Coding:** Check existing Python & GDScript helpers first so you extend rather than duplicate.
2. **Keep CLI Helpers Safe & Non-Destructive:** Validation/inspection scripts must be read-only by default (explicit flags/output dirs for generated sheets), never deleting `assets/`, mutating `%APPDATA%` saves, or force-pushing Git.
3. **Prefer Zero-Dependency Python Stdlib Where Possible:** Use pure Python (`pathlib`, `json`, `re`, `struct`, `argparse`) for universal validators/inspectors; limit Pillow/Blender dependencies strictly to actual image/3D pipeline scripts.
4. **Always Set Fail-Safe Timeouts in GDScript Tools:** Include `create_timer(60..90)` quit guards cleanly.

## Decision Criteria & Quality Checklist
- [ ] Usage (`--help`), exit codes (`0` pass, `1` fail), and `--json` support cleanly documented.
- [ ] Zero side effects on source assets, saves, or Git state.

## Verification & Expected Output
- Run the script end-to-end against the real LIALO repo (`validate_ai_studio.py`, `ai_studio_inspect.py`) and show exact command exit status & output.
