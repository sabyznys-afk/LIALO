# LIALO — Phase B Final Stabilization & Playtest Readiness Report

## 1. Starting Repository State

- **Repository:** `https://github.com/sabyznys-afk/LIALO`
- **Worktree:** `D:\downpour-godot-wt-core-gameplay-phase-b`
- **Stabilization branch:** `fix/phase-b-stabilization`
- **Parent Phase B branch / SHA:** `feat/core-gameplay-phase-b` @ `e8f915bd37b2f2caca13cb7cb7b0917045bf6d41`
- **Phase A audit baseline SHA:** `2c3b50f09c9d5c010ac11f06f805c9edd3c15205`
- **Preserved baseline reports:** All Phase A (`GAMEPLAY_CORE_AUDIT.md`, `CARD_AND_BUILD_BALANCE_MATRIX.csv`, `ENCOUNTER_QUALITY_MATRIX.csv`, `PLAYER_FRICTION_LOG.md`, `reports/phase_a_gameplay_audit/*`) and Phase B (`PHASE_B_IMPLEMENTATION_REPORT.md`, `PHASE_B_COMBO_RULES.md`, `PHASE_B_BALANCE_REPORT.md`, `PHASE_B_QA_REPORT.md`, `reports/phase_b_gameplay/*`) files verified untouched (`git diff e8f915b` exit `0`, zero diffs).
- **Protected branches untouched:** `main`, `release/v0.5.0-rc`, `feat/core-gameplay-phase-b`, `audit/core-gameplay-phase-a`, and `D:\downpour-godot` were not modified.

---

## 2. All Modifications & Root Causes Fixed

| File | Root Cause / Purpose | Change |
| :--- | :--- | :--- |
| `scripts/battle_table_3d.gd` | `_build_3d_card_node()` performed bare dict indexing on `card_data["suit"]`, `card_data["rank"]`, and `card_data["pts"]` (lines 5466, 5616–5617, 5798, 5819). When synthetic or incomplete card dicts lacked `"pts"`, GDScript threw `SCRIPT ERROR: Invalid access to property or key 'pts'` **after** allocating `card_root` + `CardFaceMesh` + 3 `Label3D` children (holding `ZALUD_9.png`, shaders, and fonts) and **before** attaching `card_root` to the tree — leaking them permanently. | Guarded all 5 accesses in `_build_3d_card_node()` with `.get(...)` defaults (`pts` falls back to `ScoreEng.get_base_card_chips(r_id, 10)`). |
| `tools/verify_pre_playtest_gameplay.gd` | Synthetic `bt.player_hand` dicts at line 224 omitted `"pts"` and `"rname"`. | Added explicit `"pts"` (`10`, `10`, `9`) and `"rname"` matching real card shape. |
| `assets/models/opponents/opp_antika.glb.import` | Only GLB in the repo with embedded textures lacking committed extracted PNGs (`3` embedded PNGs: diffuse, normal, ORM) while using `gltf/embedded_image_handling=1` (extract to disk), causing missing-texture warnings when untracked extracted PNGs were cleaned. | Switched **only** `opp_antika.glb.import` to `gltf/embedded_image_handling=2` (embed inside `.scn`). Reimported cleanly (`3.63 MB` `.scn`, zero extracted PNGs). |
| `scripts/scoring_engine.gd` | `MAGE` 2/2 burst (`+20, ×2.0, -12 Rival`) compounded too aggressively across symmetrical combos (`MISTBLADE_DUELIST` `82%`), while `THIEF` Shadow Cut (`+10`, `0` drain, `×1.0`) starved `CHAOS_JESTER` (`26%`). | Tuned `MAGE` 2/2 to **`+15, ×1.55, -10 Rival`** and `THIEF` Shadow Cut to **`+12, -8 Rival`** plus **`×1.25` ambush** on 2+ combo / `7` / Power Card. Updated breakdown chips and step labels to match exact math. |
| `scripts/lialo_catalog.gd` | Keep UI class descriptions honest and aligned with `ScoringEngine`. | Updated `MAGE` and `THIEF` `desc` / `desc_cs` strings. |
| `tools/sim_balance_telemetry.gd` | Seed was hardcoded (`20260301`), preventing multi-seed stability checks. | Added `--seed <int>` CLI arg (default `20260301`) and printed the active seed in the report header. |
| `tools/verify_phase_b_combo_and_presets.gd` | Needed regression coverage for updated `MAGE`/`THIEF` effects and 4-class `ANT_03_PTOLEMOS` entry. | Added `MAGE` 2/2 (`score=39, xm=1.55, drain=10`), `THIEF` single/`7`/pair/Power, and 4-class `ANT_03_PTOLEMOS` scoring assertions (using `Atlas.get_encounter("antika", 2)`). |
| `tools/verify_phase2_gameplay.gd` | `SPEC_HEX` (`edition: "THIEF"`) asserted old `rival_drain == 12`; with the intentional `THIEF` Shadow Cut bonus (`+8`), total drain is `20` (`12 + 8`). | Updated assertion to `rival_drain == 20` with explanatory comment. |

*(No new cards, relics, classes, encounters, or unrelated mechanics were added.)*

---

## 3. Resource Leak Verification (Before vs After)

| Check | Phase B (`e8f915b`) | Stabilization (`fix/phase-b-stabilization`) |
| :--- | :---: | :---: |
| `verify_pre_playtest_gameplay.gd` (normal) | `39/0`, `227 ObjectDB / 11 resources` leaked | **`39/0`, `EXIT=0`, `0` errors, `0` warnings, `0` ObjectDB/RID/resource/orphan leaks** |
| `verify_pre_playtest_gameplay.gd` (`--verbose`, UTF-16 decoded) | 3 orphaned `Label3D`s holding `ZALUD_9.png`, shaders, fonts | **`39/0`, `EXIT=0`, `0` errors, `0` warnings, `0` ObjectDB/RID/resource/orphan leaks** (`998` lines scanned) |

---

## 4. `opp_antika.glb` Import Audit (Before vs After)

- **Audit scope:** All `222` tracked `.glb.import` files (`gltf/embedded_image_handling=1`). Only 5 GLBs contain embedded images; 4 `characters_renaissance` GLBs already have committed extracted PNGs, leaving **`opp_antika.glb.import`** as the sole fragile configuration.
- **Before:** Missing `opp_antika_diffuse.png`, `opp_antika_orm.png`, `opp_antika_normal.png` warnings when untracked extracted PNGs were cleaned.
- **After (`gltf/embedded_image_handling=2`):**
  - Full `--headless --import --quit`: **`EXIT=0`** (reimported `opp_antika.glb` at `92%`, produced `3,627,325` byte embedded `.scn`, zero extracted PNGs created).
  - Runtime logs (`verify_pre_playtest_gameplay.gd`, `verify_battle_redesign.gd`, `verify_v0431_tutorial_recovery.gd`, `phase_b_stab_capture_gpu.gd`): **`0` `opp_antika_*.png` warnings**.
  - GPU scene audit (`ANT_03_PTOLEMOS`): `OPP_ANTIKA_AUDIT node=OppWoodcut3D_exp_ptolemos stats={ "meshes": 4, "shader_mats": 4 }` (`fallback=false`).
  - Visually inspected via OpenGL 3.3 screenshots at `1600×900` and `1366×768` (`1365×768` windowed): golden Egyptian woodcut bust renders cleanly with full surface detail and zero missing-texture artifacts.

---

## 5. Economy Telemetry & Build Balance (3 Seeds, `750` Runs Total)

### Full 5-Era Campaign Clear Rate by Archetype

| Archetype | Phase B (`20260301`) | Stab `20260301` | Stab `20260701` | Stab `20260801` | 3-Seed Mean |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `MISTBLADE_DUELIST` | `82.0%` | `52.0%` | `62.0%` | `80.0%` | **`64.7%`** |
| `MIRROR_MONARCH` | `68.0%` | `62.0%` | `62.0%` | `54.0%` | **`59.3%`** |
| `GUILLOTINE_ACES` | `48.0%` | `64.0%` | `50.0%` | `56.0%` | **`56.7%`** |
| `MERCHANT_ECO` | `38.0%` | `58.0%` | `48.0%` | `44.0%` | **`50.0%`** |
| `CHAOS_JESTER` | `26.0%` | `50.0%` | `58.0%` | `40.0%` | **`49.3%`** |

### Per-Era Duel Win-Rate, Tempo & Shop Gold Curve

| Era | Phase B (`20260301`) | Stab `20260301` | Stab `20260701` | Stab `20260801` | Telemetry Band `[45..98%]` |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `antika` | `93.4%` (`4.07t`, `87 Fl`) | `92.8%` (`4.02t`, `87 Fl`) | `94.2%` (`4.05t`, `87 Fl`) | `92.9%` (`4.00t`, `87 Fl`) | PASS |
| `rim` | `96.3%` (`4.39t`, `90 Fl`) | `96.6%` (`4.26t`, `91 Fl`) | `95.4%` (`4.65t`, `92 Fl`) | `96.2%` (`4.41t`, `91 Fl`) | PASS |
| `stredovek` | `97.7%` (`5.32t`, `112 Fl`) | `98.1%` (`5.69t`, `119 Fl`) | `98.1%` (`5.91t`, `117 Fl`) | `98.1%` (`5.65t`, `119 Fl`) | **FAIL (>98.0%)** |
| `objavy` | `98.8%` (`7.25t`, `170 Fl`) | `99.2%` (`7.37t`, `193 Fl`) | `98.7%` (`8.18t`, `193 Fl`) | `99.1%` (`7.78t`, `191 Fl`) | **FAIL (>98.0%)** |
| `prohibicia` | `97.8%` (`7.95t`, `256 Fl`) | `99.5%` (`9.25t`, `312 Fl`) | `99.1%` (`9.40t`, `313 Fl`) | `98.9%` (`9.02t`, `303 Fl`) | **FAIL (>98.0%)** |

- **Max Single-Hand Combo Score:** `1,267 pts` (Phase B) → **`769` / `755` / `922 pts`**.
- **Difficulty Full Clear Rates (`classic` band `[25..65%]`):**
  - `traveler`: `68.0% / 50.7% / 66.7%`
  - `classic`: **`60.0% / 59.2% / 48.0%`** (all 3 seeds PASS)
  - `master`: `34.0% / 56.0% / 54.0%`
- **`SPEC_MIDAS` check:** PASS (`cost=26, yield=10`).
- **Simulator Exit Codes:** `EXIT=1` on all 3 seeds solely due to the 3 late-era duel win-rate flags (`stredovek`, `objavy`, `prohibicia`). Neither `ERA_BASE_TARGETS` nor telemetry thresholds were altered.

### Explicit Phase C Task: Late-Era Campaign Economy & Scaling

**Decision (Option A):** Archetype diversity is now healthy (`49.3–64.7%` across 750 runs) and `MAGE` burst spikes are tamed. Dialing `MAGE`/`THIEF` lower lengthened late-era duels (`+0.4` to `+1.3` turns), which **increased** per-card `gold_bonus` yield (`prohibicia` avg shop gold `256 → 303–313 Fl`) and gave the player extra turns to drain the linear, zero-relic AI. Solving `stredovek/objavy/prohibicia` cleanly belongs in **Phase C** after human playtest feedback, specifically investigating:
1. Late-era `inf_budget` saturation in `sim_balance_telemetry.gd` (at `inf_budget = 16`, 100% of `E/K/H/7` and 72% of remaining cards become class-infused).
2. Multiplicative relic + infusion stacking vs linear AI scoring.
3. Per-card `gold_bonus` accumulation across longer duels (shop sink pacing and gold cap options).

---

## 6. Automated Verification Results (`reports/phase_b_stabilization/`)

| Verifier / Gate | Result | Exit | Notes |
| :--- | :---: | :---: | :--- |
| `verify_phase_b_combo_and_presets.gd` | **`90 passed, 0 failed`** | `0` | Includes `MAGE` 2/2, `THIEF` ambush, 4-class `ANT_03_PTOLEMOS` |
| `verify_phase2_gameplay.gd` | **`54 passed, 0 failed`** | `0` | Updated `SPEC_HEX (THIEF)` drain expectation `12 → 20` |
| `verify_pre_playtest_gameplay.gd` | **`39 passed, 0 failed`** | `0` | `0` leaks on normal & `--verbose` |
| `verify_gameplay_overhaul.gd` | **All 7 groups & 6 shots passed** | `0` | Headless screenshot skips expected |
| `verify_campaign_encounters.gd` | **`695 passed, 0 failed`** | `0` | 50 encounters validated |
| `verify_v0431_tutorial_recovery.gd` | **`49 passed, 0 failed`** | `0` | All 4 lessons + Practice Duel |
| `verify_battle_redesign.gd` | **All checks passed** | `0` | `0` `opp_antika_*.png` warnings |
| `python tools/verify_i18n.py --require-all-10` | **PASS** | `0` | `0` errors, `3,849` keys, `10/10` locales |
| `python tools/ai_toolchain/verification/verify_toolchain.py --secret-scan --fresh-env` | **PASS** | `0` | `0` leaked credentials |
| Godot `--headless --import --quit` | **PASS** | `0` | `13m15s`, `opp_antika.glb` reimported embedded |

### 3-Seed Gameplay Simulation (`simulate_gameplay_balance.gd`, `810/810` Matches)

| Seed | Matches | Softlocks / Invalid / TurnCaps | `traveler` (win / forced / p_combo / ai_combo / p_legal) | `classic` | `master` |
| :--- | :---: | :---: | :---: | :---: | :---: |
| `20260401` | **`270/270`** | `0 / 0 / 0` | `86.7% / 58.2% / 17.6% / 21.3% / 1.39` | `84.4% / 58.7% / 17.8% / 21.2% / 1.37` | `81.1% / 66.4% / 17.5% / 32.0% / 1.20` |
| `20260501` | **`270/270`** | `0 / 0 / 0` | `90.0% / 54.5% / 18.6% / 27.1% / 1.49` | `86.7% / 63.9% / 17.6% / 30.7% / 1.28` | `81.1% / 66.4% / 17.7% / 34.8% / 1.18` |
| `20260601` | **`270/270`** | `0 / 0 / 0` | `92.2% / 60.6% / 18.0% / 23.1% / 1.37` | `80.0% / 62.1% / 18.4% / 27.9% / 1.37` | `75.6% / 66.7% / 18.6% / 25.1% / 1.21` |

---

## 7. Playable Windows Build & Visual Evidence

- **Standalone Windows Release Export:** `D:\downpour-godot-wt-core-gameplay-phase-b\build\windows\phase_b_playtest\LIALO.exe` (`827.93 MB`, `EXPORT_EXIT=0`, `0` export errors/warnings; `build/` is gitignored; prior `build/windows/v0.4.*` builds untouched).
- **10s Isolated OpenGL Smoke Launch:** Launched `LIALO.exe --rendering-driver opengl3` with isolated `LIALO_TEST_PROFILE_DIR`. Confirmed **`SMOKE_ALIVE_AT_10S=True`** (cleanly terminated after 10s, zero crash; release `--log-file` created empty/clean).
- **OpenGL 3.3 GPU Captures (`CAP_EXIT=0`, RTX 4060):** 12 screenshots captured in scratch (`phase_b_stab_captures/`) at `1600×900` and `1366×768` (`1365×768` windowed border):
  1. `01_battle_intro`: Scribe Ptolemos Egyptian woodcut bust renders cleanly; intro title/subtitle sits cleanly above the discard card (zero overlap).
  2. `02_starting_hand`: Raised hand fan legible (`GUILD +10g`, `THIEF`, `KNIGHT`, `MAGE 0/2`), warm astrolabe ring, inscribed `RELIC` sockets, clear `IGNIS (2×)` and `RIVAL SIGIL` labels.
  3. `03_staged_combo_preview`: Both `10`s raised forward in hand *(note: synthetic capture script assigned `staged_card_indices` directly without invoking the click handler that displays the combo preview pill)*.
  4. `04_ai_response`: Captured real symmetrical AI combo **`◀ RIVAL COMBO 2× Nine | +18 pts to Rival`** mid-slash over discard with `+18 RIVAL` popup.
  5. `05_victory_screen`: Clean walnut-and-gold victory modal.
  6. `06_deck_wizard_preset`: Clean Step 1 with `[MIDAS · LEECH · CROWN]` preset and `Selected Loadout Dossier`.
- **Human Playtesting Status:** **Pending user testing** (see `PHASE_B_HUMAN_PLAYTEST.md`). Automated tests and GPU captures do NOT substitute for human mouse-and-keyboard testing.

---

## 8. GitHub PR & CI Status

- **Branch pushed:** `origin/fix/phase-b-stabilization` (code & report commit `f4f3a307a6f90db75fa689f380f1926666a7c592`; see `git rev-parse HEAD` for the doc-update SHA below)
- **Compare URL:** `https://github.com/sabyznys-afk/LIALO/compare/main...fix/phase-b-stabilization?expand=1`
- **PR Status:** **Blocked — GitHub authentication required.** The browser session is not signed into GitHub (shows `Sign in`, no `Create pull request` button), and `gh` CLI / `GH_TOKEN` / `GITHUB_TOKEN` are not configured in this environment. Additionally, GitHub's unauthenticated compare page returned `"This comparison is taking too long to generate."`
- **Actions Run URL:** **None yet** (`.github/workflows/lialo-validation.yml` triggers only on PRs targeting `main`, pushes to `main` / `audit/lialo-independent-review-20261209`, manual dispatch, or weekly schedule). **CI has NOT run and is NOT claimed as passed.**
- **To unblock:** Sign into GitHub (or install/authenticate the GitHub plugin / `gh` CLI), open a PR from `fix/phase-b-stabilization` targeting `main` (do not merge before review + human playtest), and monitor `LIALO Validation` (`i18n-static`, `headless-core`).

> **Auditable Addendum (2026-12-28 — Post-Plugin GitHub Update):**  
> After the original commit above was pushed and the GitHub plugin was connected, PR **#8** was opened targeting `main` (**not merged**):
> - **PR #8 URL:** https://github.com/sabyznys-afk/LIALO/pull/8 (`OPEN`, `MERGEABLE`, `CLEAN`, base `main` → head `fix/phase-b-stabilization`)
> - **Exact CI-Tested HEAD SHA:** `a89671e4b0fde23ed0a12fffb7c98c577c0012c5`
> - **GitHub Actions Run (`pull_request`):** https://github.com/sabyznys-afk/LIALO/actions/runs/52271110578 — **`completed / success`**
>   - `Localization packs + glyph coverage` (`i18n-static`): **`success`**
>   - `Godot import + core headless suites` (`headless-core`): **`success`** (Godot `4.7.2.stable`, double import, `verify_ci_headless.gd`, `verify_texture_cache_recovery.gd`, `verify_audio_wav_isolation.gd`, `verify_audit_closure.gd`, artifact upload)
>   - `Extended suite (manual/weekly only)`: `skipped` (expected on `pull_request`)
> - **PR Scope Audit:** See `PR_REVIEW_SCOPE_REPORT.md` for why PR #8 shows `90` commits (`86` inherited from `feat/ch1-bw-motion-comics`, `1` Phase A, `1` Phase B, `2` stabilization). The historical note above is preserved verbatim for auditability.

---

## 9. Remaining Risks & Evidence Distinction

- **Implemented:** Leak guard, `opp_antika.glb` embedded import, `MAGE`/`THIEF` rebalance, matching catalog copy, telemetry `--seed`, verifier expectations, reports.
- **Tested (Automated):** All 7 verifiers, `810/810` gameplay sim matches, `750` telemetry runs, `i18n`, secret scan, headless import, 10s EXE smoke launch.
- **Visually Inspected (OpenGL GPU):** 12 screenshots across `1600×900` and `1366×768` (`1365×768`).
- **Human Tested:** **Pending user testing.**
- **Unverified / Remaining:**
  - Late-era economy snowball (`stredovek 98.1%`, `objavy 98.7–99.2%`, `prohibicia 98.9–99.5%`, `303–313 Fl`) queued for Phase C.
  - Capture script frame `03_staged_combo_preview` did not trigger the interactive click handler's preview pill (human playtester will verify staging click flow directly).
  - Real `EncounterIntegrityResolver` warning (`target_rounds (4) > max_rounds (3); clamping to max_rounds`) observed during `verify_v0431_tutorial_recovery.gd` and `verify_battle_redesign.gd` (pre-existing, non-blocking).
