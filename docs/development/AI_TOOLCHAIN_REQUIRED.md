# LIALO — Mandatory Pre-Commit & Pre-PR Requirements (`AI_TOOLCHAIN_REQUIRED.md`)

All contributors and agents must satisfy the mandatory baseline below without depending on any single developer's machine layout:

1. **Engine & Render Parity:** Godot `4.7.2.stable` (`GL Compatibility` / OpenGL 3.3). Verify changes at `1366×768` and `1920×1080` when touching maps or UI.
2. **Isolated Test Saves:** Always set `LIALO_TEST_PROFILE_DIR` to a disposable temp folder before running `tools/verify_*.gd` so real user saves remain untouched.
3. **Python Baseline:** Python `3.10+` with `Pillow` and `numpy` (`setup_windows.ps1 -InstallPythonDeps`).
4. **Creative Tool Freedom:** Krita, Blender, GIMP, Inkscape, manual illustration, and deterministic Python image scripts are all approved creative tools. Verify license compatibility for any third-party asset; never replace human artwork with generative AI redraws.
5. **Clean PR Diffs:** Keep generated knowledge-graph churn (`graphify-out/`) out of unrelated feature PRs.
6. **Mandatory Secret Scan Gate (Blocks PR on Failure):**
   ```powershell
   python tools\ai_toolchain\verification\verify_toolchain.py --secret-scan
   ```
   Must exit `0` (`0` leaked credentials found).
