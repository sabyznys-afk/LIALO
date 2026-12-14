# Pre-Merge Complete 29-Character Asymmetry & Authenticity Audit

**Audit Tool:** `tools/audit_character_asymmetry.py` (`exit 0`, **29/29 rigs covered**)  
**Metrics Artifact:** [`docs/art_review/metadata/character_asymmetry_metrics.json`](../../docs/art_review/metadata/character_asymmetry_metrics.json)  
**Gallery Review Sheets:** `docs/art_review/assets/characters_audit/` (`exp_8_symmetry_audit_sheet.png`, `core_21_symmetry_audit_sheet_a.png`, `core_21_symmetry_audit_sheet_b.png`, `exp_*_paintover_guide.png`) + [`docs/art_review/characters/index.md`](../../docs/art_review/characters/index.md)  
**Integrity Guarantee:** Zero production PNGs in `assets/characters/` were modified or overwritten.

---

## 1. Root Cause Found During Audit Expansion

Earlier gallery generation scanned only flat `assets/characters/25d/<cid>_L1_torso.png` paths, skipping **6 core rigs** stored in subdirectories under `assets/characters/25d_multi/<cid>/L1_torso.png` (`antika_hypatia`, `objavy_norrington`, `prohibicia_warden`, `rim_flavius`, `stredovek_enrico`, `theodoric`). Fixing subdirectory resolution uncovered several blind `Approved` tags masking severe bilateral symmetry — notably `antika_hypatia` (`face_sym = 0.612`) and `stredovek_enrico` (`face_sym = 0.477`, `torso = 0.305`).

---

## 2. Summary Findings & Status Revocations

- **Priority `8` Expansion Rigs (`exp_*`):** All `8` re-audited (`exp_8_symmetry_audit_sheet.png` visually inspected via `read_file`). Highest AI-symmetry / synthetic smoothness risks:
  - `exp_vaelen` (`face_sym = 0.422`, `torso = 0.142`, composite `0.66`) -> **`Needs Human Artist`** (strictly centered sundial hood/face geometry)
  - `exp_unnamed_scribe` (`composite = 0.634`) -> **`Needs Human Artist`**
  - `exp_zdislava` (`face_sym = 0.327`, `torso = 0.472`) -> **`Needs Human Artist`** (symmetrical hood/draping & smooth cheeks; paintover guide generated)
  - `exp_tommy_twohats` (`face_sym = 0.385`, `torso = 0.575`) -> **`Needs Human Artist`** (twin mirrored hat brims/lapels)
  - Remaining `exp_vexillus`, `exp_ptolemos`, `exp_barnabas`, `exp_barnacle_bob` logged with individual face/torso/smoothness metrics and targeted asymmetry paint-over notes.
- **`21` Core Rigs — Blind `Approved` Revoked Where Warranted:** Inspected both `core_21_symmetry_audit_sheet_a.png` and `core_21_symmetry_audit_sheet_b.png` via `read_file`:
  - **Downgraded for high facial/torso bilateral symmetry (`Needs Human Artist` / `Needs Revision`):**
    - `antika_hypatia` (`face_sym = 0.612`)
    - `stredovek_enrico` (`face_sym = 0.477`, `torso_sym = 0.305`)
    - `rim_flavius` (`face_sym = 0.370`)
    - `prohibicia_nitti` (`face_sym = 0.312`)
    - `objavy_bartholomew` (`face_sym = 0.302`)
    - `stredovek_jindrich` (`face_sym = 0.286`)
    - `objavy_norrington` (`face_sym = 0.271`)
    - `rim_cassius` (`face_sym = 0.263`)
  - **Flagged for plastic surface smoothness (`>= 35%` smooth gradient area -> hand-ink cross-hatching / asymmetry paintover needed):**
    - `theodoric` (`smooth = 52.2%`)
    - `antika_ramesses` (`smooth = 43.9%`)
    - `rim_crixus` (`smooth = 38.1%`)
    - `rim_caesar` (`smooth = 37.0%`)
    - `stredovek_karel` (`smooth = 35.2%`)
    - `prohibicia_capone` (`smooth = 35.0%`)

---

## 3. Recommended Artist Execution Order

1. **Wave 1 (Pre-Public Polish Priority):** `exp_zdislava`, `exp_tommy_twohats`, `exp_vaelen`, `exp_unnamed_scribe`, `antika_hypatia`, `stredovek_enrico`.
2. **Wave 2 (Era Boss & Core Poster Contrast):** `rim_flavius`, `rim_crixus`, `rim_caesar`, `antika_ramesses`, `theodoric`, `prohibicia_capone`, `prohibicia_nitti`.
3. **Requirements for Any Replacement:** Preserve existing `L1_torso` / `L2_head` / `L3_prop` / `L4_fx` (`768×1024`) registration and cutout silhouettes so comic and battle rigs remain 100% compatible without re-rigging. Introduce purposeful character-driven asymmetry (tilted posture, brows, folds, scars, uneven contour weight `#120D08`, hand-drawn hatching).
