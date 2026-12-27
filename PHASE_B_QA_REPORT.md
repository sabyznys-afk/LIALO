# LIALO — Phase B QA Report

**Engine:** Godot `4.7.2.stable.official.ed1daf0bf` (`GL Compatibility`, OpenGL 3.3, RTX 4060, `i5-12400F`, `31.79 GB RAM`)  
**Branch / Worktree:** `feat/core-gameplay-phase-b` (`D:\downpour-godot-wt-core-gameplay-phase-b`)  
**Logs:** [`reports/phase_b_gameplay/`](reports/phase_b_gameplay/)

---

## 1. Automated Verification Matrix

| Check / Script | Phase A | Phase B | Exit | Status |
| :--- | :---: | :---: | :---: | :---: |
| Headless `--import --quit` (`6,581` lines) | `0 err / 0 warn` | `0 err / 0 warn` | `0` | **PASS** |
| `tools/verify_i18n.py --require-all-10` (`3,849` keys) | — | `10/10` locales, `0` errors | `0` | **PASS** |
| `tools/verify_phase_b_combo_and_presets.gd` *(new)* | — | **`80 passed, 0 failed`** | `0` | **PASS** |
| `tools/verify_phase2_gameplay.gd` | `54/0` | **`54 passed, 0 failed`** *(SPEC_MIDAS=26)* | `0` | **PASS** |
| `tools/verify_pre_playtest_gameplay.gd` | PASS (leaks) | **`39 passed, 0 failed`** *(residual leaks below)* | `0` | **PASS** |
| `tools/verify_gameplay_overhaul.gd` | PASS | **ALL 7 GROUPS & 6 SCREENSHOTS PASSED** | `0` | **PASS** |
| `tools/verify_campaign_encounters.gd` | FAIL (`694/1`) | **`695 passed, 0 failed`** | `0` | **PASS** |
| `tools/verify_v0431_tutorial_recovery.gd` | FAIL (`48/1`) | **`49 passed, 0 failed`** | `0` | **PASS** |
| `tools/verify_battle_redesign.gd` | FAIL (`3` err) | **ALL CHECKS PASSED** | `0` | **PASS** |
| `tools/simulate_gameplay_balance.gd` (`×3` seeds) | `210/270` | **`270/270 × 3` (`810/810`), 0/0/0** | `0` | **PASS** |
| `tools/sim_balance_telemetry.gd` (`250` runs) | FAIL (`SPEC_MIDAS`) | `MERCHANT_ECO 38%`; **`objavy 98.8%`** *(>98.0%)* | `1` | **WARN** |

### Documented Test Updates
- `verify_phase2_gameplay.gd:144`: `SPEC_MIDAS` cost `18 -> 26` reconciling conflict with `sim_balance_telemetry.gd:428` (`cost >= 25`).
- `verify_battle_redesign.gd`: `opp_eye_nodes` required only when rig defines `MeshInstance3D` `EyeL`/`EyeR` (`opp_antika.glb` has empty `Node3D` placeholders; `rim_centurion.glb` / `rim_caesar.glb` paint eyes onto `HeadPivot`; `CharacterPresenter` treats eyes as optional). `veto_standalone_panel` updated to assert `not visible` (relocated into `?` Help drawer in Wave 1 P5-18; buttons still verified mounted).

---

## 2. Resource-Leak & Import Notes

- **`verify_pre_playtest_gameplay.gd` Exit Leaks:** After adding `set_active(false)` and clearing 12 static caches (`Toon`, `Fx`, `BlenderVfx`, `CinematicDirector`, `SwordCardAnim`, `PowerCardVfxShowcase`, `MpAnimFx`, `MeshBatchHelper`, `SuitIdentityRegistry`, `LialoIcons`, `LialoTheme`, `CampaignAssetRegistry`, `WorldResourceManager.reset_shared_for_test()`), `--verbose` confirmed **residual `227` ObjectDB instances / `11` resources** (`12` materials, `3` shaders, `9` meshes, `56` textures, `12` instances, `16` shaped text, `8` fonts) traced to 3 orphaned `Label3D` nodes holding font/shader/`ZALUD_9.png` refs.
- **`opp_antika.glb.import` Extracted-Texture Warning:** `opp_antika.glb` embeds its PNGs internally (`bufferView 10/11/12`), but its `.import` uses `gltf/embedded_image_handling=1` (extract to disk), logging missing `opp_antika_diffuse/orm/normal.png` warnings after untracked extracted files are cleaned. Switching to `gltf/embedded_image_handling=2` is recommended as a follow-up outside Phase B.

---

## 3. OpenGL 3.3 GPU Visual Inspection (`RTX 4060`, `CAP_EXIT=0`)

Eight fresh PNGs captured in scratch `phase_b_captures/` (not committed as multi-MB binaries) and inspected via `read_file`:
- **`1600x900_battle_intro.png`:** Intro title (`Scribe Ptolemos`) cleanly anchored above discard card & Hearts; divider lines clear of text after `y=4 / sz.y-4, font_size=24` fix.
- **`1600x900_battle_cards_hand.png` & `1366x768_battle_cards_hand.png`:** Raised 3D player hand-fan clearly visible (2× `GUILD +10g` Tens, `Thief 7`, `Knight Jack`, `Mage Queen`). `RIVAL SIGIL` & `IGNIS (2x)` crisp & legible. Relic sockets clearly etched `RELIC` with brass rims. Discard ring softened to warm antique-gold & subtle blush.
- **`1600x900_battle_staged_10s.png` & `1366x768_battle_staged_10s.png`:** Both `10`s staged cleanly with legible table and discard card.
- **`1600x900_battle_victory.png`:** Clean victory summary overlay.
- **`1600x900_deck_wizard_step1.png` & `1366x768_deck_wizard_step1.png`:** Balanced viewport fill (no ~60% void), Quick Starter Presets show `[MIDAS • LEECH • CROWN]`, Selected Loadout Dossier populated cleanly.

---

## 4. GitHub CI Status

- Inspected `.github/workflows/lialo-validation.yml`: workflow triggers **only** on `pull_request` to `main` and `push` to `main` / `audit/lialo-independent-review-20261209`.
- **Pushing `feat/core-gameplay-phase-b` does NOT trigger GitHub Actions automatically.** Do not claim CI passed for this branch until a PR targeting `main` or manual `workflow_dispatch` completes.

---

## 5. Evidence Tier Honesty

- **Implemented:** Yes (all Phase B code/shader/preset/registry changes).
- **Tested (Automated Headless):** Yes (`7/7` verifiers `EXIT=0`, `3/3` simulation seeds `810/810`, `verify_i18n` `10/10`, import `0 err / 0 warn`).
- **Visually Inspected (OpenGL GPU):** Yes (8 real RTX 4060 frames at `1600×900` & `1366×768`).
- **Interactively Tested (Live UI/SceneTree):** Automated via `verify_v0431_tutorial_recovery.gd` & `verify_battle_redesign.gd`.
- **Human Tested (Mouse & Keyboard):** **Unverified — Pending user testing** (see `PHASE_B_HUMAN_PLAYTEST.md`).
