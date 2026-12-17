# LIALO — Art Direction Reset & Egyptian Character Redesign Audit (Stage 1)

**Branch:** `feat/ch1-bw-motion-comics`  
**Stage:** Stage 1 — Complete Audit + Canonical Egyptian Character Sheet (v2) + Representative Panel (`COMIC_ERA1_INTRO/p4`)  
**Production Plates Status:** **UNTOUCHED** — awaiting user approval of Stage 1 before regenerating `COMIC_ERA1_INTRO/p6` & `COMIC_ERA1_WIN/p1` or overwriting any shipped plate.  
**Generation Tool:** Krea Native Browser → **`Nano Banana 3`** (`Unlimited` ON, `16:9`, `2K`, `Medium`, `PNG`, `Batch size = 1`).

---

## 1. Art Direction Reset Rules

| Reference Asset | Status | Role Moving Forward |
|---|---|---|
| `Pravek P4 Camp Polished` (`COMIC_PRAVEK_UA_INTRO/p4_L0_bg.png`) | **APPROVED PRIMARY STYLE REFERENCE** | Primary anchor for restrained pen-and-ink engraving density, clean open white paper, crisp silhouettes, natural historical atmosphere, balanced foreground/background hierarchy, and organic hand-drawn linework. *(Style only — NOT a character-identity reference for Egypt.)* |
| `gold_01` (Earth in space, `COMIC_GLOBAL_OPENING/p1`) | **KEEP APPROVED** | Approved environmental & compositional anchor from `ch1_bw_gold_standard_sheet.png`. |
| `gold_02` (Elder Bone-Carver) | **RETIRED** | Do NOT use as a character/style anchor for new generations. |
| `gold_03` (Ramesses II) | **RETIRED** | Do NOT attach to any new generation. Rejected for AI-generated supervillain face, bare bodybuilder physique, fantasy leather X-harness, glowing chest scarab, and symmetrical kneeling clone priests. |
| `gold_04` (Julius Caesar) | **RETIRED** | Do NOT use as a character/style anchor for new generations. |

### Non-Negotiable Quality Mandate
- Pure grayscale black-and-white (`R == G == B`, `diff = 0.000`), zero color, zero sepia, zero gradients, zero white margins.
- Traditional historical graphic-novel pen-and-ink / woodcut engraving — clean silhouettes, intentional white negative space, restrained cross-hatching, believable human faces and hands.
- **No intentional full-frame blur** — keep focal details, faces, hands, and silhouettes crisp.
- **No artificial aging** — no random scratches, fake dust, or heavy noise overlays.

---

## 2. Global Batch Sheet Critique (`ch1_batch1_global_sheet.png`)

Per creative-director review, **no non-Egyptian panels are regenerated in Stage 1**, but the following visual-noise observations are logged for a future simplification pass:

- **`p1` (Earth):** Approved (`gold_01`).
- **`p2` (Europe horizon / aurora):** Readable geography, slightly dense cloud/ocean hatching.
- **`p3` (2027 facility):** Cleanest global panel; strong architectural silhouette.
- **`p4` (Time Machine ring):** **High visual noise** — excessive lightning arcs, dense ceiling girders, busy background rooms competing with the toroidal ring.
- **`p5` (Shattered ring):** **High visual noise** — clean after artifact fix, but dense flying rubble/vault arches/sparks overwhelm the single focal ring.
- **`p6` (Orbital scattering):** Attractive composition, though high-frequency ocean cross-hatching competes with the temporal streaks.
- **`p7` (Descent to Desna):** Airier than `p4`/`p5`; slight cloud-hatching density.
- **`p8` (Traveler arriving):** Strongest storytelling silhouette; dark sky could be simplified slightly in a future pass.

---

## 3. Complete 8-Panel Egyptian Motion-Comic Audit

Every monochrome Egyptian plate in Chapter 1 (`COMIC_ERA1_INTRO/p1–p6` + `COMIC_ERA1_WIN/p1–p2`) was audited at full resolution (`1600×900`) across all 8 criteria:  
`1. Human anatomy` · `2. Facial quality` · `3. Character consistency` · `4. Historical authenticity` · `5. Composition` · `6. Linework` · `7. Detail restraint` · `8. Overall hand-drawn appearance`.

| Panel | Decision | Anatomy | Faces | Consistency | Hist. Auth. | Composition | Linework | Restraint | Hand-Drawn | Rationale |
|---|---|---|---|---|---|---|---|---|---|---|
| `COMIC_ERA1_INTRO/p1` (Nile & Karnak pylons) | **KEEP** | N/A (tiny figures) | N/A | PASS | PASS | PASS | PASS | PASS | PASS | Airy open sky, clean river, restrained engraving density close to `Pravek P4`. |
| `COMIC_ERA1_INTRO/p2` (Hypostyle Hall wide) | **KEEP** | PASS (distant scribes) | N/A | PASS | PASS | PASS | PASS | PASS | PASS | Strong perspective; 3 small scribes sit naturally in scale without AI face flaws. |
| `COMIC_ERA1_INTRO/p3` (Desert obelisk & flags) | **KEEP** | N/A (tiny figures) | N/A | PASS | PASS | PASS | PASS | PASS | PASS | Pure atmospheric landscape; restrained dunes and clean silhouette. |
| **`COMIC_ERA1_INTRO/p4`** (Ramesses II reveal — old `gold_03`) | **REDESIGN (Stage 1)** | FAIL | FAIL | RETIRED | FAIL | FAIL | FAIL | FAIL | FAIL | Over-inked black void, dead-center symmetry, identical kneeling clone priests, bare bodybuilder torso, fantasy leather X-harness, glowing chest scarab, comic-villain sneer. |
| `COMIC_ERA1_INTRO/p5` (Sun Scarab medallion macro) | **KEEP** | N/A (artifact) | N/A | PASS | PASS | PASS | PASS | MED | PASS | Canonical First Seal object close-up; no human characters. |
| **`COMIC_ERA1_INTRO/p6`** (Card-table encounter) | **REDESIGN (Stage 2)** | MED | FAIL | RETIRED (`gold_03`) | FAIL | MED | FAIL | FAIL | FAIL | Directly propagates retired `gold_03` Ramesses likeness & fantasy X-harness; overly heavy dark cross-hatching and rigid throne symmetry. |
| **`COMIC_ERA1_WIN/p1`** (First Seal breaking) | **REDESIGN (Stage 2)** | FAIL | FAIL | RETIRED (`gold_03`) | FAIL | FAIL | FAIL | FAIL | FAIL | Directly propagates retired `gold_03` likeness & harness; stiff splayed-finger pose pressed into table against crushed black void. |
| `COMIC_ERA1_WIN/p2` (Mediterranean map transition) | **KEEP** | N/A | N/A | PASS | PASS | PASS | PASS | PASS | PASS | Pure cartographic engraving linking Egypt to Rome. |

- **Legacy non-monochrome scenes excluded:** `COMIC_BOSS1_PHASE2` (2 panels) and `COMIC_CITY_ALEXANDRIA` (1 panel) are legacy color stacked cut-ins with no foreground Egyptian character portraits; left untouched.
- **Totals:** **5 KEEP** untouched · **3 REDESIGN** (`p4` in Stage 1; `p6` and `win/p1` in Stage 2 after user approval).

---

## 4. Canonical Egyptian Character Design Specification (v2)

All new Egyptian panels MUST anchor strictly to `egypt_char_sheet_v2.png` (generated from `Pravek P4` style only — **never** `gold_03`).

### A. Pharaoh Ramesses II
- **Age & Build:** Historical New Kingdom monarch, ~48–55 years old; **lean, wiry, natural human proportions** (NOT muscular bodybuilder, NOT gaunt skeletal demon).
- **Face:** Distinctive **prominent aquiline (hooked) nose**, calm composed imperial gaze, slightly asymmetric natural eyes/brows, mature weathered cheek & brow lines, closed dignified mouth. **NO villain sneer, NO comic wrinkles/cracks on skin.**
- **Clothing & Accessories:**
  - Pleated white-linen royal *shendyt* kilt with **lightweight draped pleated linen mantle/wrap across one shoulder** (historically grounded, modest fabric folds — NOT bare heroic chest).
  - Restrained striped *nemes* headcloth with **small plain bronze uraeus cobra** and narrow traditional ceremonial beard.
  - Simple geometric beaded *usekh* collar and plain bronze/linen wrist cuffs.
  - Simple curved wooden royal crook (*heka*) held casually with relaxed natural 5-fingered hand.
- **Explicitly Banned Elements:** Bare superhero pecs, leather X-harness chest straps, glowing chest scarab emblem, random cracks/scratches on face or body, excessive micro-ornament noise.

### B. Solar Scribes of Karnak
- **Ages & Faces:** Varied real-world ages (~25–60), clean-shaven heads, **individually distinct natural human faces** (different noses, jawlines, heights, postures).
- **Clothing & Props:** Simple knee-length pleated white-linen kilts & light shoulder sashes; carrying rolled papyrus tallies, wooden palette, and reed styluses.
- **Staging:** Natural asymmetric interaction (standing, seated cross-legged, leaning over a plinth). **NEVER** identical mirrored kneeling clones.

### C. Time-Displaced Traveler
- **Build & Face:** Lean adult (~32–40), short trimmed beard, calm alert expression, natural hands.
- **Clothing:** Simple hooded dark-wool traveling cloak over modest tunic; clean silhouette matching `Pravek P4` pen-and-ink line density.

---

## 5. Backups Preserved

Original full-res `2720×1530` PNGs preserved untouched under `assets/story/source/pre_egypt_redesign_backup/` (separate from `pre_polish_backup/`):
- `assets/story/source/pre_egypt_redesign_backup/COMIC_ERA1_INTRO_p4.png`
- `assets/story/source/pre_egypt_redesign_backup/COMIC_ERA1_INTRO_p6.png`
- `assets/story/source/pre_egypt_redesign_backup/COMIC_ERA1_WIN_p1.png`

---

## 6. Stage 1 Candidate Review Log

Generated via Krea Native Browser → **`Nano Banana 3`** (`Unlimited` ON, `16:9`, `2K`, `Medium`, `PNG`, `Batch size = 1`). **`gold_03`, `gold_02`, and `gold_04` were NOT attached.** Production plates under `assets/story/comics/` remain **untouched**.

| Candidate | Preview / Sheet | Style Ref | Char Ref | 8-Criteria Assessment | Verdict |
|---|---|---|---|---|---|
| Canonical Character Sheet (v2) | [review sheet](egypt_redesign_v2/egypt_canonical_character_sheet_v2_review.png) · [1600×900](egypt_redesign_v2/egypt_char_sheet_v2_preview_1600x900.png) | `COMIC_PRAVEK_UA_INTRO_p4_refined` | None (fresh design) | Anatomy `PASS` · Faces `PASS` · Consistency `PASS` · Hist. Auth `PASS` · Composition `PASS` (3 clean studies; **note:** omitted Time-Displaced Traveler, add in Stage 2 mini-sheet before `p6`) · Linework `PASS` · Restraint `PASS` · Hand-Drawn `PASS`. Pure grayscale `diff=0.000`. | **`READY FOR USER APPROVAL`** |
| `COMIC_ERA1_INTRO/p4` (v2) | [Before/After compare](egypt_redesign_v2/COMIC_ERA1_INTRO_p4_redesign_compare.png) · [1600×900](egypt_redesign_v2/COMIC_ERA1_INTRO_p4_redesign_v2_preview_1600x900.png) | `COMIC_PRAVEK_UA_INTRO_p4_refined` | `egypt_char_sheet_v2` | Anatomy `PASS` · Faces `PASS` · Consistency `PASS` (exact match to v2 sheet!) · Hist. Auth `PASS` · Composition `PASS` (asymmetric sunlit courtyard; **note:** Ramesses holds the same standing pose/crook angle from the sheet, slightly stiff if user prefers more dynamic staging) · Linework `PASS` · Restraint `PASS` · Hand-Drawn `PASS`. Pure grayscale `diff=0.000`. | **`READY FOR USER APPROVAL`** |

### Stage 1 Source Files (Untracked, Ignored by Godot)
- `assets/story/source/egypt_redesign_v2/egypt_char_sheet_v2.png` (`2720×1530`, `7,468,339` bytes) — Krea URL: `https://app-uploads.krea.ai/public/f01e08c2-aac2-48b3-8135-43d364a023be-70db6725adf0b9ba21b1dad9fdb08bcb-image.png`
- `assets/story/source/egypt_redesign_v2/COMIC_ERA1_INTRO_p4_redesign_v2.png` (`2720×1530`, `10,657,317` bytes) — Krea URL: `https://app-uploads.krea.ai/public/cf336284-6df8-4b6b-b022-bdae64d94fa0-d48a78dcca2fbe979b6c6e469670953c-image.png`

## 7. Stage 2 Execution & Final QA Log

All 4 Stage 2 assets generated via Krea Native Browser → **`Nano Banana 3`** (`Unlimited` ON, 0 credits, `16:9`, `2K`, `Medium`, `PNG`, `Batch size = 1`). **`gold_02`, `gold_03`, and `gold_04` were strictly excluded on every generation.** All 4 passed 8-criteria visual QA on the first pass (0 retries needed).

| Asset | Preview / Sheet | Refs Attached (`+ → Select asset`) | 8-Criteria Summary | Final Decision |
|---|---|---|---|---|
| `traveler_sheet_v2` | [review sheet](egypt_redesign_v2/traveler_canonical_sheet_v2_review.png) · [1600×900](egypt_redesign_v2/traveler_sheet_v2_preview_1600x900.png) | `COMIC_PRAVEK_UA_INTRO_p4_refined` (1 ref) | Anatomy `PASS` · Faces `PASS` · Consistency `PASS` · Hist. Auth `PASS` · Composition `PASS` · Linework `PASS` · Restraint `PASS` · Hand-Drawn `PASS`. Pure grayscale `diff=0.000`. | **CANONICAL v2 REF** |
| `COMIC_ERA1_INTRO/p4` (`p4_alt_v2`) | [v2 vs Alt compare](egypt_redesign_v2/COMIC_ERA1_INTRO_p4_v2_vs_alt_compare.png) · [1600×900](egypt_redesign_v2/COMIC_ERA1_INTRO_p4_alt_v2_preview_1600x900.png) | `egypt_char_sheet_v2`, `COMIC_PRAVEK_UA_INTRO_p4_refined` (2 refs) | Relaxed natural 3/4 turn, open gesturing right hand (5 crisp fingers), angled wooden crook, 3 distinct Solar Scribes of varied age/posture, sunlit open Karnak colonnade. Clearly stronger and less static than Stage 1 `p4_redesign_v2`. | **`PROMOTED (WINNER)`** *(Stage 1 `p4_redesign_v2` kept backed up)* |
| `COMIC_ERA1_INTRO/p6` (`p6_redesign_v2`) | [Before/After compare](egypt_redesign_v2/COMIC_ERA1_INTRO_p6_redesign_compare.png) · [1600×900](egypt_redesign_v2/COMIC_ERA1_INTRO_p6_redesign_v2_preview_1600x900.png) | `egypt_char_sheet_v2`, `traveler_sheet_v2`, `COMIC_PRAVEK_UA_INTRO_p4_refined` (3 refs) | Exact 1:1 identity match on BOTH Ramesses II and Traveler; clean hands, bronze balance scale, 4 aligned engraved cards, airy sunlit colonnade (zero dark void, zero X-harness). | **`PROMOTED`** |
| `COMIC_ERA1_WIN/p1` (`win_p1_redesign_v2`) | [Before/After compare](egypt_redesign_v2/COMIC_ERA1_WIN_p1_redesign_compare.png) · [1600×900](egypt_redesign_v2/COMIC_ERA1_WIN_p1_redesign_v2_preview_1600x900.png) | `egypt_char_sheet_v2`, `COMIC_ERA1_INTRO_p5` (artifact only), `COMIC_PRAVEK_UA_INTRO_p4_refined` (3 refs) | Exact Ramesses II likeness in quiet stunned recognition; clean 5-fingered hands; ornate winged Sun Scarab medallion elevated cleanly in midground above bottom caption zone; bright airy stone chamber. | **`PROMOTED`** |

### Stage 2 Master & Contact Sheets
- Master Redesign Sheet: [egypt_redesign_v2_master_sheet.png](egypt_redesign_v2/egypt_redesign_v2_master_sheet.png)
- Updated Campaign 02 Sheet: [ch1_batch4_egypt_sheet.png](ch1_batch4_egypt_sheet.png)

### Stage 2 Source Files (Untracked, Ignored by Godot)
- `assets/story/source/egypt_redesign_v2/traveler_sheet_v2.png` (`2720×1530`, `8,046,525` bytes) — Krea URL: `https://app-uploads.krea.ai/public/88ba8b7c-e58a-4e1b-bf41-8d934882f637-9d43c2a450293a8dd39a527aa227b7b1-image.png`
- `assets/story/source/egypt_redesign_v2/COMIC_ERA1_INTRO_p4_alt_v2.png` (`2720×1530`, `11,225,165` bytes) — Krea URL: `https://app-uploads.krea.ai/public/32399cfb-6bfd-45f7-ac2c-e7f30926718e-6dc09be438d62190d1fe4d57370f7179-image.png`
- `assets/story/source/egypt_redesign_v2/COMIC_ERA1_INTRO_p6_redesign_v2.png` (`2720×1530`, `11,591,852` bytes) — Krea URL: `https://app-uploads.krea.ai/public/a74eb8bc-b066-42ab-8c6a-ae682f4785a1-bdc0a3c19da89dffc72b2fd0f45dbac7-image.png`
- `assets/story/source/egypt_redesign_v2/COMIC_ERA1_WIN_p1_redesign_v2.png` (`2720×1530`, `11,684,287` bytes) — Krea URL: `https://app-uploads.krea.ai/public/23b39d1f-d728-4e1f-961f-e001afa3eb8e-385ea885ec294e6f9d0daa73128fbf0b-image.png`
