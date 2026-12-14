# Suit Review: Leaves (`zelen` / Zeleň)

**Current Production Asset:** `assets/ui/suits/suit_zelen.png`  
**Private Raw Source:** `assets_raw_human/suits/zelen_raw.jpg` (gitignored)  
**Processing Method:** Deterministic Pillow + NumPy reflectance normalization & `#120D08` ink extraction.

## Side-by-Side Comparison

| A. Current In-Game (`suit_zelen.png`) | B. Original Human Sketch (Review Copy) | C. Cleaned Ink on Parchment (`#120D08`) |
|---|---|---|
| ![Current](../assets/suits/zelen_current.png) | ![Original](../assets/suits/zelen_original_review.jpg) | ![Cleaned Ink](../assets/suits/zelen_cleaned_ink.png) |

| D. Game-Ready LIALO Wash Candidate (`#2E6E46`) | E. Alternative Engraved Gilt & Walnut |
|---|---|
| ![Candidate Wash](../assets/suits/zelen_candidate_wash.png) | ![Gilt Alt](../assets/suits/zelen_alt_gilt.png) |

## Realistic In-Game Scale Preview (`128px HUD` / `64px Card` / `32px Corner`)

![Scale Strip](../assets/suits/zelen_scale_strip.png)

## Technical & Artistic Evaluation

- **Identity & Linework Preserved:** Authentic asymmetric Central European oak-leaf silhouette (far truer to Czech *Zeleň* than the symmetrical spade-like emblem currently in production).
- **Cleanliness:** Highest contrast paper scan of the four submissions; flood-fill emerald-sage wash fills all leaf lobes cleanly down the central vein without bleeding.
- **Readability at Small Scale:** Even at `32px`, the sage oak-leaf silhouette reads distinctly and clearly separates from Acorn, Hearts, and Bells.
- **Recommendation:** Adopt **D (`zelen_candidate_wash`)** directly.

## Owner Decision

- Status: `AWAITING_OWNER_REVIEW`
- [ ] Approve C (`zelen_cleaned_ink`)
- [ ] Approve D (`zelen_candidate_wash`) *(Recommended)*
- [ ] Approve E (`zelen_alt_gilt`)
- [ ] Keep current production icon
- [ ] Request manual artist adjustment
