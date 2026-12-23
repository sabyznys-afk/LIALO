# LIALO — Anti-Regression Workflow & Technical Debt Ledger

> **Updated:** 2026-12-23 (`feat/ch1-bw-motion-comics`)  
> **Engine:** Godot `4.7.2.stable` • `GL Compatibility` (`OpenGL 3.3`) • Windows x64 Desktop & Demo  
> **Automated QA Gate:** [`tools/run_pre_playtest_qa_gate.py`](../../tools/run_pre_playtest_qa_gate.py) → `reports/pre_playtest_qa/pre_playtest_summary.json`  
> **Verified Export Pipeline:** [`tools/export_release_verified.py`](../../tools/export_release_verified.py)

---

## 1. Mandatory Anti-Regression Engineering Workflow (Rules A–J)

- **Rule A — Understand Before Modifying:** Inspect callers, dependencies, existing tests, and shared eras before changing any file. Prefer the smallest targeted fix over speculative rewrites.
- **Rule B — Baseline First:** Capture existing test statuses, warnings, and baseline screenshots/perf numbers before starting an implementation batch so pre-existing issues are never confused with regressions.
- **Rule C — Small Independent Batches:** Implement one cohesive task at a time → compile → test → inspect diff → verify runtime → capture proof → commit → advance.
- **Rule D — Strict Evidence Tiers:** Never conflate verification levels. Every report MUST separate:
  1. Code modified
  2. Code compiled
  3. Automated headless tests passed
  4. Runtime scene verified (GPU / OpenGL 3.3)
  5. Exported EXE PCK verified + smoke launched
  6. Human live playtest confirmed
- **Rule E — Protect Shared Gameplay Systems:** Before touching `battle_table_3d.gd`, `downpour_root.gd`, `regional_env_diorama_25d.gd`, `campaign_camera_config.gd`, `rome_campaign_world_builder.gd`, or `campaign_world_system.gd`, verify all affected eras (`pravek_ua`, `antika`, `rim`) and modes (Demo vs Release). Use explicit era guards.
- **Rule F — Defensive Lifecycle Management:** Cancel tweens, async loaders, camera overrides, and choreographers cleanly in `_exit_tree()`, cancel paths, and scene teardown. Never leave hidden nodes or stale overrides.
- **Rule G — Reproducibility & Live Provenance:** Never ship a manually edited or stale `build_manifest.json`. Always export via `tools/export_release_verified.py`, which regenerates the manifest from live Git state, verifies every `project.binary` `uid://` resolves in `.godot/uid_cache.bin`, parses the embedded PCK v4 directly, and checks the live startup banner + `STDERR_LINES=0`.
- **Rule H — Clean-Clone Verification Before External Sharing:** A build is not ready for external playtesting until a fresh clone of the pushed branch imports, compiles, passes core checks, and exports a working EXE without depending on local untracked files.
- **Rule I — Zero Weakened Assertions / Zero Hidden Warnings:** Fix root causes rather than masking warnings, loosening tolerances, or silencing stderr.
- **Rule J — Honest Technical Debt Ledger:** Track known non-blocking leaks, untested hardware tiers, untracked files, and deferred visual work openly below.

---

## 2. Technical Debt Ledger (Honest Pre-Playtest Inventory)

| ID | Category | Issue / Limitation | Severity | Evidence / Source | Planned Resolution |
|---|---|---|---|---|---|
| `TD-01` | Memory / Exit Cleanup | Pre-existing `ObjectDB` / resource exit leaks in headless test teardown: latest QA gate recorded `verify_campaign_overhaul` (`175`), `verify_pre_playtest_gameplay` (`11`), and `0` in the other 11 suites. Exact counts live in `reports/pre_playtest_qa/pre_playtest_summary.json`. | Low–Medium (test teardown; verify in long play sessions) | QA Gate summary JSON | Audit freed references after external playtest (`P7-12`) |
| `TD-02` | Hardware Coverage | Performance and rendering verified on **RTX 4060** (`OpenGL 3.3.0 NVIDIA 610.88`) only. Integrated Intel/AMD GPUs, low-end laptops, and older drivers are **UNTESTED**. | Medium | `reports/phase7_perf/` + Phase 8 perf check | Recruit diverse tester GPUs during external playtest |
| `TD-03` | External Code Signing | Windows executables (`LIALO_Demo.exe`, `LIALO.exe`) are unsigned (`codesign/enable=false`). Windows SmartScreen may show an "Unknown publisher" prompt on clean machines. | Low (external distribution UX) | `export_presets.cfg` | Document SmartScreen steps in Playtest Package; sign before Steam/public launch |
| `TD-04` | Untracked Local Assets | 1,826 local untracked files exist in dev workspace (`docs/`, `art_src/`, `reports/`, `.import`/`.uid` sidecars, `dist/`, `graphify-out/`, `steam_service.gd`, `lialo_loading_compass_1080p.ogv`, and 9 GLB-embedded textures). Verified **zero** required runtime dependencies are missing from Git (clean clone proves this). | Low (workspace hygiene) | `PRE_PLAYTEST_READINESS_REPORT.md` §1 & Clean-Clone Audit | Keep `art_src/`/`dist/` local; decide later whether to track `steam_service.gd` when Steamworks ships |
| `TD-05` | Informational Audit Ref | `tools/verify_feature_usage_audit.gd:85` checks `FileAccess.file_exists("res://scripts/core/steam_service.gd")` purely as an informational field (`steam_service_file_present_untracked`). Does not affect gameplay or fail any suite. | Info | `tools/verify_feature_usage_audit.gd` | Leave intact until Steamworks integration PR |
| `TD-06` | Build Hygiene (`dirty` flag) | Local dev-tree exports report `dirty=true` due to the 9 pre-existing `graphify-out/` modifications, while `dirty_source=false`. Clean-clone exports report both `dirty=false` and `dirty_source=false`. | Info | `tools/generate_build_manifest.py` | Expected while local `graphify-out/` cache is preserved |
| `TD-07` | Deferred Feature Scope | Phase 8 Batch B/C visual & creative items remain intentionally NOT IMPLEMENTED (`P8-04..09`, `P8-11..15`, `P8-17..22`, `P8-26`, `P8-28`, `P8-29`, `P8-31..33`). | Info (roadmap scope) | `TO-DO-LIST.md` | Execute after stabilization & external playtest feedback |
| `TD-08` | Legacy Local EXEs | 14 historical EXEs remain in `build/windows/v0.3–v0.4.3.1` and `dist/qa/` (preserved per release-preservation rule; must NOT be distributed to testers). | Low (confusion hazard) | `PROJECT_STATE_AUDIT.md` §3.1 | Share only `dist/demo/LIALO_Demo.exe` with verified SHA-256 |
| `TD-09` | Export Manifest Quirk | In `tools/generate_build_manifest.py`, `_git()` calls `.strip()`, stripping the leading space of `" M assets/meta/build_manifest.json"` on line 1 when running a second sequential export in the same tree (`ln[3:]` becomes `"ssets/meta/build_manifest.json"`). As a result, clean-clone `LIALO_Demo.exe` (first export) printed clean (`dirty=false`), while clean-clone `LIALO.exe` (second export) printed `DIRTY` despite zero source edits. | Low (cosmetic provenance flag on 2nd sequential export) | Clean-clone export receipts (`f193d98`) | Fix `_git()` to `rstrip("\r\n")` in next maintenance commit |
