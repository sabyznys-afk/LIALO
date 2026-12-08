---
name: debugging-root-cause-analysis
description: Diagnoses LIALO runtime freezes, input blockers, tutorial stalls, rendering glitches, and rule mismatches by reproducing failures and tracing root causes before patching.
---

# Debugging & Root-Cause Analysis

## When to Use
- Any bug report, `SCRIPT ERROR`, gameplay deadlock, blocked player input, save failure, audio silence, or failing `verify_*.gd` assertion.

## When NOT to Use
- Pure greenfield feature specs or aesthetic polish without an observed defect.

## LIALO Context & Key Files
- Diagnostics: `scripts/ui/alpha_diagnostics.gd`
- Recent root-cause reference: `LIALO_TUTORIAL_RECOVERY_REPORT.md` (how `tutorial_step == 0`, `mouse_filter`, and missing bolt `pts` combined to block play)
- Watchdog / headless traps: `GEMINI.md` (`frame_post_draw`, `--headless --import`)

## Workflow
1. **Reproduce First:** Trigger the exact path in headless SceneTree or `--rendering-driver opengl3` (under `LIALO_TEST_PROFILE_DIR`) so the failure is directly observed.
2. **Trace Upstream Causes:** Ask *why* the state became invalid (e.g., an init reset leaving `tutorial_step = 0` upstream of 12 downstream guards, rather than patching only 1 click handler).
3. **Check Cross-System State Leaks:** Audit shared booleans (`tutorial_mode`, `busy_animating`, `intro_animating`, `cam_impact_active`, modal visibility, `_root.mouse_filter`).
4. **Apply Minimal Reliable Fix:** Fix the root state transition or gate cleanly; re-run without leaving band-aids that mask bad state.
5. **Lock With a Regression Check:** Add or extend an assertion in `tools/verify_*.gd` proving the failure stays fixed.

## Decision Criteria & Quality Checklist
- [ ] Root cause proven by code + reproduced symptom, not guessed.
- [ ] Fix verified against both the failing path and adjacent normal campaign/MP paths.
- [ ] Zero leftover debug prints or temporary `_tmp_*` scripts.

## Verification & Expected Output
- Re-run reproduction test + impacted suites after the final fix; summarize exact symptom, root file/line cause, smallest fix, and observed test output.
