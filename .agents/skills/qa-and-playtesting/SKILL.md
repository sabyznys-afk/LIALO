---
name: qa-and-playtesting
description: Plans and executes LIALO verification across headless regression suites, isolated test profiles, OpenGL 3.3 multi-resolution screenshot inspection, and structured human playtesting.
---

# QA, Automated Verification & Human Playtesting

## When to Use
- Running regression sweeps, authoring new `tools/verify_*.gd` suites, capturing OpenGL GPU screenshots, verifying EXE launches, or drafting human playtest guides.

## When NOT to Use
- Skipping verification after edits or claiming automated tests equal human playtest approval.

## LIALO Context & Key Files
- Suite catalog & run commands: [`references/verification-suites.md`](./references/verification-suites.md)
- Mandatory profile isolation env: `$env:LIALO_TEST_PROFILE_DIR`
- Playtest templates: `LIALO_TUTORIAL_PLAYTEST_GUIDE.md`, `NEW_PLAYER_TESTING_GUIDE.md`

## Workflow
1. **Isolate User Data Always:** Export `$env:LIALO_TEST_PROFILE_DIR` to a scratch folder before every single Godot/EXE run. Confirm `%APPDATA%` saves stay untouched.
2. **Run Domain & Regression Suites:** Execute relevant `tools/verify_*.gd` headless scripts (`NotificationTimeoutSeconds <= 120`, internal `create_timer(60..90)` failsafe) and `python tools/verify_i18n.py --require-all-10`. Fix zero-tolerance failures immediately.
3. **Verify Visually Under OpenGL 3.3:** For UI/art/3D changes, run without `--headless` using `--rendering-driver opengl3`, capture BOTH `1920×1080` and `1366×768` PNGs into `scratch/`, inspect every image with `read_file`, then delete temporary `_tmp_*` scripts immediately.
4. **Prepare Human Playtests Honestly:** When desktop window focus or real user feel requires human hands, say so explicitly and provide/update a clear playtest route guide rather than guessing player feel.

## Decision Criteria & Quality Checklist
- [ ] All assertions ran **after** the final file edit; zero `SCRIPT ERROR` lines.
- [ ] Screenshots inspected at both `1920×1080` and `1366×768` via `read_file`.
- [ ] Real `%APPDATA%` saves & prior release builds verified untouched.

## Verification & Expected Output
- Report exact per-suite pass/fail counts, OpenGL GPU device, screenshot findings, and any remaining `Human Tested` / `Unverified` items cleanly.
