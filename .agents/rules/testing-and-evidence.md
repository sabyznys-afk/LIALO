---
trigger: model_decision
description: "Apply when planning verification, running Godot tests, capturing OpenGL GPU screenshots, exporting builds, or reporting results."
---

# Testing & Evidence Rules

1. **Post-Edit Verification Required:** Only report tests, screenshots, or smoke launches as passing if run **after** the final edit to tested files. State exact pass/fail counts, skipped checks, and scope.
2. **Headless vs OpenGL 3.3 Rendering:**
   - Logic/i18n/integrity checks run under `--headless` with `$env:LIALO_TEST_PROFILE_DIR` isolated and `NotificationTimeoutSeconds <= 120`.
   - Visual framing, shaders, UI contrast, and screenshot checks MUST run without `--headless` using `--rendering-driver opengl3`, capturing both `1920×1080` and `1366×768`, then be inspected via `read_file`. Clean up temporary capture scripts before handoff.
3. **Strict Evidence Separation:** Never equate automated SceneTree calls with human playtesting or screenshot inspection with interactive mouse/keyboard desktop tests; label each check accurately (`Tested`, `Visually Inspected`, `Interactively Tested`, `Human Tested`, `Unverified`).
4. **Sound Checks (`verify_audio_mix.gd` + EBU R128):** Verify audio routing across the 5 buses (`Master <= -0.49 dB`) and inspect LUFS/peak envelopes for new music/SFX.
