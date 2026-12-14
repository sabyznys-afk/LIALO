# AI Tool Usage Report — Phase 7: Mandatory Shared AI Development Toolchain

- **Phase:** 7 (Reproducible shared team setup & credential hygiene verification)
- **Branch:** `feat/campaign-overhaul-renaissance`
- **Telemetry Honest Disclosure:** Token counts and API USD cost are unavailable (`UNAVAILABLE / NOT MEASURED`).

## Toolchain Deliverables & Verification Output

| File / Script | Purpose | Outcome |
|---|---|---|
| `docs/development/AI_TOOLCHAIN.md` & `AI_TOOLCHAIN_REQUIRED.md` | Windows x64 contributor onboarding & mandatory baseline policy covering Antigravity, Gemini CLI, Claude Code, MCPs (`blender`, `colab-remote`, `colab-mcp`), Graphify, and Steamworks bridge | Created & cross-linked in `AGENTS.md` + `CLAUDE.md` |
| `tools/ai_toolchain/manifest.yaml` & `setup/.env.example` & `setup/setup_windows.ps1` | Versioned toolchain pins, secret-free env template, and idempotent Windows verifier wrapper | Created |
| `tools/ai_toolchain/verification/verify_toolchain.py --secret-scan` | Checks `python>=3.10`, `PIL`, `numpy`, `git`, `godot-4.7.2`, docs, local MCP presence, and scans all Git-tracked text files for leaked keys/tokens | **`TC_EXIT=0`** (`0` leaked credentials across tracked text files; Python 3.14.6, Godot 4.7.2 verified) |
