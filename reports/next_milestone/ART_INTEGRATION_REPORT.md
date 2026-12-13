# LIALO Art Pipeline & Asset Integration Report (`feat/post-merge-milestone-v051`)

**Strict Safety Rule Honored:** Zero production artwork files under `assets/ui/suits/`, `assets/characters/`, `assets/comics/`, or `assets/relics/` were overwritten. All new/regenerated images live under `docs/art_review/` as owner-reviewable candidates.

---

## 1. Hand-Drawn Card Suits (`Zaluď`, `Zeleň`, `Červeň`, `Guľa`)

Upgraded [`tools/human_art_ingest.py`](../../tools/human_art_ingest.py) across `3bce8aa` and `88e902f`:
- Portable `REPO_ROOT = Path(__file__).resolve().parent.parent` path resolution.
- Outer-margin faint camera-phone shadow inflection hairline suppression while preserving delicate graphite filigree tendrils and dots.
- `AssetManifest` non-destructive update (preserving existing expanded `29`-character and comic metadata keys).
- Smooth enclosed interior wash algorithm (`MaxFilter(15)` barrier + isotropic circular `GaussianBlur(4.2) > 68.0` + `< 80px` exterior island cleanup), removing both upper outline wash leaks in `cerven`/`gula` and square-filter corner artifacts.
- Deterministic **`32px`-stabilized corner sprites** (`docs/art_review/assets/suits/<suit>_candidate_32px.png`) and **`128px` / `64px` / `32px` + Simulated `VII` Card-Corner Comparison Sheets** (`docs/art_review/assets/suits/<suit>_scale_card_check.png`).

**Visual Inspection Findings (All 4 Updated Sheets Read via `read_file` after `88e902f`):**
- **`Zaluď` (Acorn) & `Zeleň` (Leaves):** Crisp olive/gold washes cleanly bounded inside authentic graphite strokes at `128px`, `64px`, and `32px` native card corners ([`zalud_scale_card_check.png`](../../docs/art_review/assets/suits/zalud_scale_card_check.png), [`zelen_scale_card_check.png`](../../docs/art_review/assets/suits/zelen_scale_card_check.png)).
- **`Červeň` (Hearts) & `Guľa` (Bells):** Upper outline gaps closed deterministically; full crimson heart and full antique gold bell washes now hold clean visual weight alongside `zalud`/`zelen` at `32px` card-corner scale ([`cerven_scale_card_check.png`](../../docs/art_review/assets/suits/cerven_scale_card_check.png), [`gula_scale_card_check.png`](../../docs/art_review/assets/suits/gula_scale_card_check.png), [`docs/art_review/suits/index.md`](../../docs/art_review/suits/index.md)). Ready for owner visual approval prior to copying into `assets/ui/suits/`.

---

## 2. All 8 Expansion Characters (`exp_*`) & Core Roster Parity

Verified on disk that all **`8` expansion opponents (`exp_zdislava`, `exp_tommy_twohats`, `exp_vexillus`, `exp_ptolemos`, `exp_vaelen`, `exp_barnabas`, `exp_barnacle_bob`, `exp_unnamed_scribe`)** already have genuine `768×1024` **4-layer articulated rigs** (`L1_torso.png`, `L2_head.png`, `L3_prop.png`, `glow.png`) wired cleanly in `BattleTable3D._resolve_opponent_character_25d_id()` (`scripts/battle_table_3d.gd:7362`), NOT flat single-layer cutouts.

| Priority | Character ID | `25d_multi` Alpha Fill (`L1 / L2 / L3`) | Audit Finding (`character_asymmetry_metrics.json`) | Gallery Status |
|---|---|---|---|---|
| **Priority 1** | `exp_zdislava` | `35.4% / 12.1% / 8.0%` | `face_sym = 0.327`, `torso_sym = 0.472` (AI smoothness & symmetry) | `Needs Human Artist` |
| **Priority 1** | `exp_tommy_twohats` | `29.7% / 7.7% / 5.6%` | `face_sym = 0.385`, `torso_sym = 0.575` (mirrored hats/lapels) | `Needs Human Artist` |
| **Priority 1** | `exp_vexillus` | `37.4% / 10.0% / 10.2%` | Synthetic brass/plume gloss | `Needs Revision` / Paintover |
| Priority 2 | `exp_vaelen` | `37.1% / 9.5% / 9.2%` | Highest AI composite `0.66` (`face_sym = 0.422`) | `Needs Human Artist` |
| Priority 2 | `exp_unnamed_scribe` | `35.2% / 10.2% / 9.0%` | Composite `0.634`; uniform cloak drape | `Needs Human Artist` |
| Priority 2 | `exp_ptolemos` | `40.0% / 9.7% / 8.8%` | Smooth drapery transitions; needs hand hatching | `Needs Revision` |
| Priority 2 | `exp_barnabas` | `34.1% / 9.4% / 8.8%` | Readable tavern silhouette; reduce specular smoothness | `Needs Revision` |
| Priority 2 | `exp_barnacle_bob` | `31.6% / 8.0% / 7.5%` | Trim contour halos; sharpen ink lineweight | `Needs Revision` |

Core roster parity (`21` rigs including `antika_hypatia` `0.612` face sym, `stredovek_enrico` `0.477`, `theodoric` `52.2%` smooth area) remains tracked in [`docs/art_review/characters/index.md`](../../docs/art_review/characters/index.md).

---

## 3. Regional Maps Lighting & Tabletop Relics Baseline

- **Maps (`antika`, `rim`, `stredovek`, `prohibicia`):** Lighting energy balanced (`1.02–1.12`) and terrain vertex colors deepened in [`scripts/ui/regional_env_diorama_25d.gd`](../../scripts/ui/regional_env_diorama_25d.gd). Visually inspected updated OpenGL 3.3 captures at `1366×768` and `1920×1080`: Medieval meadow/Vltava depth, Egypt warm ochre contrast against white obelisks/pyramids, Roman olive hills against marble temples/Colosseum, and Chicago lifted slate-indigo waterfront render cleanly at `151–186` draw calls.
- **Tabletop Relics (`10 TRELIC_*`):** [`docs/art_review/relics/index.md`](../../docs/art_review/relics/index.md) locks all 10 tabletop relics as **`Approved` (Frozen Baseline — Do Not Redesign)**.
- **Comics (`Shader-Free` Production Path):** Retained `ComicCutscenePlayer.shader_free_mode = true` (`0` active shaders, clean dialogue/typography contrast in `COMIC_ERA2_WIN`) while leaving the `7` `HIGH`-severity underexposed source plates queued in [`docs/art_review/comics/shader_free_comparison.md`](../../docs/art_review/comics/shader_free_comparison.md).
