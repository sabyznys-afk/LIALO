# LIALO — Mandatory AI Toolchain Requirements (`AI_TOOLCHAIN_REQUIRED.md`)

All contributors and coding agents working on `sabyznys-afk/LIALO` MUST satisfy these baseline requirements before merging any pull request into `main`:

1. **Engine Baseline:** Godot `4.7.2.stable` Windows x64 (`GL Compatibility` / OpenGL 3.3). Never commit scenes/shaders broken under OpenGL 3.3 or `1366x768`.
2. **Project Rules Preserved:** Obey `AGENTS.md`, `GEMINI.md`, `CLAUDE.md`, and `.agents/rules/*.md` (no `frame_post_draw` in `--headless`, mandatory `LIALO_TEST_PROFILE_DIR` isolation during tests, mandatory localization through `LialoI18n`).
3. **Python Tooling (`3.10+`):** `Pillow` and `numpy` installed for deterministic art pipeline scripts (`tools/human_art_ingest.py`, `tools/build_art_review_expansion.py`). Zero generative replacement of human-artist originals.
4. **Graphify Currency:** Run `graphify update .` after substantive `.gd` / `.py` code edits so `graphify-out/` stays synchronized.
5. **Pre-Push Secret Scan (Zero Tolerance):** Execute:
   ```powershell
   python tools\ai_toolchain\verification\verify_toolchain.py --secret-scan
   ```
   A pull request is **blocked** if `--secret-scan` exits non-zero.
6. **Manifest:** Exact dependency pins live in [`tools/ai_toolchain/manifest.yaml`](../../tools/ai_toolchain/manifest.yaml) and setup template in [`tools/ai_toolchain/setup/.env.example`](../../tools/ai_toolchain/setup/.env.example).
