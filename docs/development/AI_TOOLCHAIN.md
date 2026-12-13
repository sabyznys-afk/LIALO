# LIALO — Portable Shared AI & Creative Development Toolchain

This guide defines the **portable, non-exclusive** setup for **LIALO** (`sabyznys-afk/LIALO`) on any fresh Windows x64 machine—without requiring any developer-specific directory paths or private local infrastructure.

---

## 1. Mandatory Project Baseline vs. Optional Tools

### Mandatory Baseline (Required for Every Contributor & PR)
| Component | Version / Standard | Role |
|---|---|---|
| **Godot Engine** | `4.7.2.stable` (`GL Compatibility`, OpenGL 3.3, `1366x768`) | Game runtime, headless suites (`tools/verify_*.gd`), dual-res captures |
| **Git** | `2.40+` | Version control on dedicated feature branches (never push broken code or merge directly to `main`) |
| **Python** | `3.10+` (`Pillow`, `numpy`) | Deterministic art pipeline (`tools/human_art_ingest.py`, audit scripts) & pre-commit secret scan |
| **Project Standards** | `AGENTS.md`, `GEMINI.md`, `CLAUDE.md`, `.agents/rules/*.md` | `LIALO_TEST_PROFILE_DIR` save isolation, `LialoI18n` localization, zero `frame_post_draw` in headless |
| **Security Gate** | `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | Zero tolerance for leaked tokens, OAuth secrets, or `.env` commits |

### Optional AI & Creative Software (Non-Exclusive)
Contributors and agents are **explicitly encouraged** to choose whichever properly licensed free/open-source creative or coding tool produces the strongest craftsmanship for maps, 2.5D worlds, characters, and comics:
- **2D / Illustration / Paintover:** Krita, GIMP, Inkscape, OpenRaster, paper scans, or hand drawing.
- **3D / Environment Modeling:** Blender (`>= 4.x`, optional `blender` MCP).
- **AI Coding Assistants (Optional):** Antigravity / Gemini CLI, Claude Code (`sonnet` + `opus` advisor, `colab_session_guard.py`), or standard IDE workflows.
- **Optional External Infrastructure (`LIALO_INFRA_DIR`):** If a teammate also clones the separate studio GPU/Steam repo and sets `LIALO_INFRA_DIR`, `colab-remote` (`https://colaboratory.googleapis.com/mcp`) / `colab-mcp` work optionally via per-user OAuth/ADC. **Nothing in LIALO fails if `LIALO_INFRA_DIR` is unset.**
- **Knowledge Graph (`graphify`):** Optional AST-based structural index (`graphify update .`); generated output belongs locally and must not pollute game feature PR diffs unless requested.

> **Paid Billing Rule:** Paid APIs, paid cloud GPUs, or third-party paid subscriptions remain disabled by default and require explicit studio-owner authorization before activation.

---

## 2. Fresh-Machine Windows x64 Setup

1. **Install Godot 4.7.2-stable (Windows x64)** and set `GODOT_BIN` (or add the Godot console binary directory to `PATH`).
2. **Install Python 3.10+ and Git.**
3. Clone `https://github.com/sabyznys-afk/LIALO` into any local folder.
4. Copy `tools/ai_toolchain/setup/.env.example` to `.env` (gitignored) only if you need local overrides (`GODOT_BIN`, optional `LIALO_TEST_PROFILE_DIR`).
5. **Install Python dependencies & verify:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\ai_toolchain\setup\setup_windows.ps1 -InstallPythonDeps
   ```
   *(Running `setup_windows.ps1` without flags operates in safe **[VERIFY-ONLY MODE]** and prints actionable remediation commands if anything is missing.)*
6. **Per-User Authentication (Optional Cloud Tools Only):** Run `gcloud auth application-default login` on your own workstation if using `colab-remote`; never copy credentials into repository files.
