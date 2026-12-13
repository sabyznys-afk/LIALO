# Phase A — Tooling and Infrastructure Audit (`LIALO`)

**Audit Date:** `2026-12-13`  
**Repository:** `D:\downpour-godot` (`main` @ `7392ce8`, in sync with `origin/main`; 2 untracked Steamworks adapter files `scripts/core/steam_service.gd` and `tools/verify_steam_service.gd`)  
**Current Workstation:** Windows 11 x64, `NVIDIA GeForce RTX 4060` (`8188 MiB`, driver `610.88`), Godot `4.7.2.stable` (`GL Compatibility` / OpenGL 3.3), Python `3.14.6`, Blender `5.3.0`, FFmpeg `9.1`, `gcloud 595.0.0`, Steamworks SDK `v1.65` (`D:\steamworks_sdk_165\sdk`).

---

## 1. Current Infrastructure & Branch Reconciliation
- **Production Branch:** `main` (`7392ce8`) includes `v0.5.0` Visual Renaissance, `v0.4.3.1` Tutorial Recovery, Phase 5 motion/presentation, texture compression (`518 MB -> 385 MB`), and post-playtest UX fixes (`a09c6cb`, `7392ce8`).
- **Active Side Branches:** `future-update` (`FR-004`–`FR-006` deferred), `integration/v050-friend-updates`, `art/v0.5.0-art-renaissance`, `release/v0.5.0-visual-renaissance`, `chore/lialo-ai-studio-portable`.
- **Knowledge Graph:** `graphify-out/graph.json` is present and usable for structural dependency queries across `scripts/`.
- **Cloud GPU:** Zero-click Google Colab Pro (`https://colaboratory.googleapis.com/mcp`, `NVIDIA L4` `22.03 GB` VRAM, quota project `lialo-517519`) is operational via `D:\GameDevelopmentInfrastructure\Gemini\autoconnect\`.
- **External Playtest Signal vs. Owner Assessment:** Three external playtesters did not flag overwhelming AI art defects, whereas the owner personally perceives AI-style traits in characters and uneven campaign map quality. Treating the owner's visual bar as a P1 publication gate prevents shipping inconsistent art on Steam.

---

## 2. Minimal Effective Toolkit Evaluation

| Tool | What It Does | Why LIALO Needs It | Installed? | Cost | Commercial Licence | Integration Complexity | Expected Measurable Benefit | Adopt? |
| :--- | :--- | :--- | :---: | :---: | :--- | :---: | :--- | :---: |
| **Godot 4.7.2 Built-in Profiler + `Performance` Monitors** | Measures CPU/GPU frame times, P95/P99/max spikes, draw calls, rendered objects, VRAM, static RAM, and orphan nodes in OpenGL 3.3. | Pinpoints exact P0/P1 frame hitches across Battle Table, Maps, Deck Builder, and MP without external hooks. | Yes | Free | MIT | Low | Quantifies every spike `>16.67 ms` before/after optimization. | **YES** |
| **RenderDoc** | Frame-by-frame OpenGL 3.3 GPU draw-call, shader, and texture-bind inspection. | Isolates overdraw, redundant shader binds, or large mip uploads if Godot monitors show GPU-bound frames. | No (optional) | Free | MIT | Low | Identifies exact OpenGL 3.3 draw-call/overdraw waste. | **ONLY IF GPU-BOUND** |
| **Python Pillow / NumPy (`tools/v050_*.py`)** | Deterministic alpha matting, bottom-wing tapering, palette harmonization, contact sheets, WebP/PNG inspection. | Essential for human-artist cleanup (paper noise removal, alpha normalization, `768×1024` rig slicing) with zero AI hallucination. | Yes | Free | HPND / BSD | Low | Reproducible, lossless human-art ingestion pipeline. | **YES** |
| **Krita (`.kra` / `.ora`)** | Open-source digital painting & layered OpenRaster workflow (already supported in `033f8fc`). | Gives the human artist a free, layered handoff format (`L1_torso`, `L2_head`, `L3_prop`, `glow`) with zero subscription. | Free download | Free | GPLv3 (output unrestricted) | Low | Eliminates manual layer re-slicing & preserves hand linework. | **YES** |
| **Graphify (`graphify-out/`)** | AST-based dependency & caller graph over `scripts/`. | Safely maps callers of `battle_table_3d.gd` and `downpour_root.gd` before extracting pools/helpers. | Yes | Free | MIT | Low | Prevents regressions during performance & code-debt refactors. | **YES** |
| **Colab Remote GPU (`NVIDIA L4` 22 GB)** | Zero-click cloud GPU (`colab_autoconnect.py`). | Useful *only* for optional batch background segmentation (`rembg`/SAM on paper scans), high-res upscaling, or Blender Cycles trailer renders. | Yes | Colab Pro (existing) | Existing entitlement (`allow_paid_billing: false`) | Low | Offloads batch processing without blocking local workstation. | **SELECTIVE** |
| **Steamworks SDK v1.65 + `steam_package.py`** | Local SteamPipe VDF generation, `steam_api64.dll` bundling, `steamcmd.exe`. | Required for Steam Early Access packaging once Steam Partner tax onboarding clears. | Yes | Free (Partner fee separate) | Valve SDK Agreement | Medium | Repeatable Steam staging with zero credential leakage. | **YES** |
| **Extra Paid AI Art Generators** | Cloud generative image APIs. | Counterproductive while transitioning weak characters/maps to original human hand-drawn artwork. | N/A | Paid | Varies | High | Negative artistic cohesion ROI. | **NO** |
