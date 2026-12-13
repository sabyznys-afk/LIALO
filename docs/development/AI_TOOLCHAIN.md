# LIALO — Shared AI & Graphics Development Toolchain

This document defines the portable development stack linking **LIALO (`D:\downpour-godot`)** with the shared studio toolchain (`D:\GameDevelopmentInfrastructure\`) so any team member on Windows x64 can clone the repo, run the verification gate, and work with identical AI agents, MCP servers, Godot rules, and deterministic art pipelines.

---

## 1. Core Stack Overview

| Component | Version / Standard | Role in LIALO |
|---|---|---|
| **Godot Engine** | `4.7.2.stable` (`GL Compatibility`, OpenGL 3.3, `1366x768`) | Game runtime, headless regression suites (`tools/verify_*.gd`), GPU profiling |
| **Python** | `3.10+` (`Pillow`, `numpy`, `httpx`) | Deterministic human-art normalization (`tools/human_art_ingest.py`), gallery expansion, audit & secret-scan tooling |
| **Antigravity / Gemini CLI** | Active Workspace (`GEMINI.md`, `.agents/rules/*.md`, `.agents/skills/*/SKILL.md`) | Multi-step planning/execution, OpenGL GPU inspection, headless QA |
| **Claude Code** | `model: sonnet`, `advisorModel: opus`, Stop hook `colab_session_guard.py` | Paired architectural coding, Stop-hook Colab safety |
| **MCP Servers** | `blender`, `colab-remote` (`https://colaboratory.googleapis.com/mcp` via `colab_remote_mcp_proxy.py`), `colab-mcp` (v2.14.5 browser fallback) | Optional 3D inspection, zero-click Colab ADC GPU offloads (never auto-billed) |
| **Knowledge Graph** | `graphify` (`graphify-out/`) | Fast structural lookup (`graphify query/path/explain`), updated via `graphify update .` after code changes |
| **Release & Steam Bridge** | `D:\GameDevelopmentInfrastructure\` + Steamworks SDK docs | Read-only packaging reference; publisher credentials stay strictly outside Git |

---

## 2. Quick Windows Setup

1. Clone `https://github.com/sabyznys-afk/LIALO` cleanly on Windows x64.
2. Copy `tools/ai_toolchain/setup/.env.example` to `.env` (already gitignored) and fill local non-committed paths (`GODOT_BIN`, optional `GOOGLE_CLOUD_PROJECT`, `STEAMCMD_PATH`). Never commit `.env` or raw tokens.
3. Run the idempotent setup/check script from repository root:
   ```powershell
   powershell -ExecutionPolicy Bypass -File tools\ai_toolchain\setup\setup_windows.ps1
   ```
4. Always run headless Godot checks with an isolated profile directory:
   ```powershell
   $env:LIALO_TEST_PROFILE_DIR = "$PWD\.tmp_test_prof"
   ```

---

## 3. MCP & Colab Zero-Click Policy

- **Primary Remote Colab:** Uses Google Application Default Credentials (`gcloud auth application-default login`) via `D:\GameDevelopmentInfrastructure\Gemini\autoconnect\colab_remote_mcp_proxy.py`. Tokens are refreshed automatically at runtime and are **never stored** inside project configs or `mcp_config.json`.
- **Browser Fallback:** `colab-mcp` v2.14.5 stays configured as fallback.
- **Blender MCP:** Used when inspecting or regenerating approved 3D meshes.
- **Cost & Billing Guardrail:** Never activate paid Google Cloud billing or purchase compute units without explicit studio owner sign-off.

---

## 4. Security & Pre-Push Verification Gate

Run before every commit/push:
```powershell
python tools\ai_toolchain\verification\verify_toolchain.py --secret-scan
```
The script checks local tool availability and scans all Git-tracked text files for accidental API keys, private keys, OAuth client secrets, or raw bearer tokens.
