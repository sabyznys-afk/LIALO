# Suit Review: Acorn (`zalud` / Zaluď)

**Current Production Asset:** `assets/ui/suits/suit_zalud.png`  
**Private Raw Source:** `assets_raw_human/suits/zalud_raw.jpg` (gitignored)  
**Processing Method:** Deterministic Pillow + NumPy reflectance normalization (`MaxFilter(13)` + `GaussianBlur(5.0)`) & `#120D08` ink extraction.

## Side-by-Side Comparison

| A. Current In-Game (`suit_zalud.png`) | B. Original Human Sketch (Review Copy) | C. Cleaned Ink on Parchment (`#120D08`) |
|---|---|---|
| ![Current](../assets/suits/zalud_current.png) | ![Original](../assets/suits/zalud_original_review.jpg) | ![Cleaned Ink](../assets/suits/zalud_cleaned_ink.png) |

| D. Game-Ready LIALO Wash Candidate (`#7A5230`) | E. Alternative Engraved Gilt & Walnut |
|---|---|
| ![Candidate Wash](../assets/suits/zalud_candidate_wash.png) | ![Gilt Alt](../assets/suits/zalud_alt_gilt.png) |

## Realistic In-Game Scale Preview (`128px HUD` / `64px Card` / `32px Corner`)

![Scale Strip](../assets/suits/zalud_scale_strip.png)

## Technical & Artistic Evaluation

- **Identity & Linework Preserved:** 100% original pencil stem, acorn cap curls, twin interior acorn chambers, and flanking filigree retained untouched.
- **No AI Hallucinations:** Zero generative synthesis or added ornaments.
- **Advantages:** Much stronger handmade Renaissance woodcut authenticity compared to the polished shield icon.
- **Watchouts:** At `32px`, note that open cap curls stay un-filled by automatic flood-fill where pencil lines lightly gap; artist or technical artist can close two tiny cap curl pixels if full-cap brown wash is desired.
- **Recommendation:** Adopt **D (`zalud_candidate_wash`)** with closed cap wash for primary suit badge (`assets/ui/suits/suit_zalud.png`).

## Owner Decision

- Status: `AWAITING_OWNER_REVIEW`
- [ ] Approve C (`zalud_cleaned_ink`)
- [ ] Approve D (`zalud_candidate_wash`) *(Recommended)*
- [ ] Approve E (`zalud_alt_gilt`)
- [ ] Keep current production icon
- [ ] Request manual artist adjustment
