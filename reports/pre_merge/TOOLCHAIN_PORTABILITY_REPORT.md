# Pre-Merge Toolchain Portability, Canonical UX Metric & Diff Hygiene Report

**Scope:** `AGENTS.md`, `docs/development/AI_TOOLCHAIN.md`, `docs/development/AI_TOOLCHAIN_REQUIRED.md`, `tools/ai_toolchain/*`, UX metric harmonization across campaign overhaul reports, and `graphify-out/` diff cleanup.

---

## 1. Portable Mandatory Baseline vs Optional Infrastructure

- **Decoupled Personal Paths:** Removed hardcoded dependency on one developer's external directory (`D:\GameDevelopmentInfrastructure`). External GPU/automation helpers now resolve through an **optional** `LIALO_INFRA_DIR` environment variable and are never required to build, test, or verify LIALO on a fresh machine.
- **Explicit Mode Honesty in [`setup_windows.ps1`](../../tools/ai_toolchain/setup/setup_windows.ps1):**
  - Default invocation prints **`[VERIFY-ONLY MODE]`** without falsely claiming packages were installed.
  - Passing `-InstallPythonDeps` explicitly installs Python requirements inside `.venv/`.
- **Clean Secret & Fresh-Environment Gate:** Updated [`verify_toolchain.py`](../../tools/ai_toolchain/verification/verify_toolchain.py) with `--fresh-env` (verifying clean execution when `LIALO_INFRA_DIR=""` and optional keys unset) and optimized `--secret-scan` (skipping `graphify-out/cache/`, `.import/`, `.uid`). Verified exit `0` with `0` leaked secrets.
- **Creative Tool Freedom (Zero Unapproved Spend):** Mandatory CI/localization/secret gates stay standardized, while artists and contributors remain free to use zero-cost creative software (**Krita**, **Blender**, **GIMP**, **Inkscape**, manual drawing, deterministic Python/PIL scripts). Paid services / billing remain disabled unless explicitly approved by the owner.

---

## 2. Canonical Gameplay UX Reduction Methodology (Inconsistency Resolved)

Earlier drafts cited conflicting denominators (`24`, `20`, `19` HUD channels). All three reference documents — [`EXECUTIVE_PLAN.md`](../campaign_overhaul/EXECUTIVE_PLAN.md), [`GAMEPLAY_UX_AUDIT.md`](../campaign_overhaul/GAMEPLAY_UX_AUDIT.md), and [`phase_3_gameplay_ux.md`](../ai_tool_usage/phase_3_gameplay_ux.md) — plus `verify_campaign_overhaul.gd` checks `[213..215]` are now unified under **one deterministic methodology**:

- **Total Audited Recurring Combat/HUD Channels:** `16`
- **Excluded Pure Numeric Equation:** `1` (`Score = Card × Chain` equation display)
- **Canonical Eligible Text-Bearing Channels:** **`15`**
- **Outcome Breakdown:**
  - **Replaced by Procedural Pictograms / Animation (`GameplayVisualGrammar`):** **`9 / 15` (`60.0%`)** — suit/action cues, combo chain beads, opponent played-card badges, suit lock glyph, powder keg multiplier tag, draw/pass indicators, power card crest icons, victory/defeat visual banners.
  - **Visually Transformed (retained concise micro-badge + pictogram):** **`1 / 15` (`6.7%`)**
  - **Combined Visually Replaced or Transformed:** **`10 / 15` (`66.7%`)** — exceeds the **`>= 50%`** target without removing accessible tooltips or localization.
  - **Shortened Text Only *(explicitly excluded from visual-replacement numerator)*:** **`1 / 15`** (`6.7%`)
  - **Unchanged Concise / Structural UI Labels:** **`4 / 15`** (`26.7%`)

---

## 3. Diff Hygiene Against `main` / PR #5 (`5b1be28`)

Generated `graphify-out/` artifacts (`graph.json`, `manifest.json`, `.graphify_build_state.json`, `GRAPH_REPORT.md`) previously polluted branch diffs against PR #5. All generated `graphify-out/` changes relative to `5b1be28` were reverted (`git diff --stat 5b1be28..HEAD -- graphify-out/` verified at **0 files**).
