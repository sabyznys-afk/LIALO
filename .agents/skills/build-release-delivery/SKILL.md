---
name: build-release-delivery
description: Executes LIALO release versioning, Godot Windows Desktop EXE exports, isolated 10s OpenGL smoke launches, save/legacy-build preservation checks, release reports, and Git release tags.
---

# Build, Release & Delivery

## When to Use
- Preparing an official version bump, exporting `build/windows/vX.Y.Z/LIALO.exe`, running live smoke verification, checking release readiness, or writing final delivery notes/playtest guides.

## When NOT to Use
- Mid-feature coding before regression tests and localization checks are clean.

## LIALO Context & Key Files
- Version & export config: `scripts/lialo_catalog.gd` (`ALPHA_VERSION`), `export_presets.cfg` (`export_path`, version fields), `tools/verify_alpha_readiness.gd`
- Preserved prior EXEs: `build/windows/{v0.4.0,v0.4.1,v0.4.2,v0.4.3,v0.4.3.1}/LIALO.exe`

## Workflow
1. **Version Sync:** Update `Catalog.ALPHA_VERSION`, `export_presets.cfg` (`export_path` to new versioned folder `build/windows/vX.Y.Z/LIALO.exe`), and `verify_alpha_readiness.gd` assertions cleanly without overwriting older release folders.
2. **Pre-Export Gate:** Confirm `verify_i18n.py --require-all-10`, full `verify_*.gd` regression sweep, and OpenGL `1920×1080` & `1366×768` visual inspection all passed after final code edits.
3. **Export Release Binary:** Run `Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop"` from the repository root (`NotificationTimeoutSeconds: 300`).
4. **Live 10s Smoke Test (Save-Isolated):** Launch exported `LIALO.exe --rendering-driver opengl3` with `$env:LIALO_TEST_PROFILE_DIR` set for 10s; check `HasExited == false`, `Responding == true`, `WorkingSet64`, `STDERR_LINES == 0`, then stop cleanly. Verify legacy EXEs & `%APPDATA%` saves remain untouched.
5. **Document & Tag (When Authorized):** Produce release report + human playtest guide, update `TO-DO-LIST.md`, commit, tag, and push cleanly.

## Decision Criteria & Quality Checklist
- [ ] Exported EXE responds cleanly for 10s with `0` STDERR lines.
- [ ] Prior `v0.4.*` EXEs and real `%APPDATA%` user saves untouched.

## Verification & Expected Output
- Report exact EXE byte size, smoke-test telemetry (`HasExited`, `Responding`, `WorkingSet64`, `STDERR`), suite counts, and release commit/tag SHA.
