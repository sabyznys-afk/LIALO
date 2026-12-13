# Suit Review: Bells (`gula` / Guľa)

**Current Production Asset:** `assets/ui/suits/suit_gula.png`  
**Private Raw Source:** `assets_raw_human/suits/gula_raw.jpg` (gitignored)  
**Processing Method:** Deterministic Pillow + NumPy high-pass reflectance normalization (recovering the bell resonators and bottom scrollwork from camera-phone shadow).

## Side-by-Side Comparison

| A. Current In-Game (`suit_gula.png`) | B. Original Human Sketch (Review Copy) | C. Cleaned Ink on Parchment (`#120D08`) |
|---|---|---|
| ![Current](../assets/suits/gula_current.png) | ![Original](../assets/suits/gula_original_review.jpg) | ![Cleaned Ink](../assets/suits/gula_cleaned_ink.png) |

| D. Game-Ready LIALO Wash Candidate (`#C89B3C`) | E. Alternative Engraved Gilt & Walnut |
|---|---|
| ![Candidate Wash](../assets/suits/gula_candidate_wash.png) | ![Gilt Alt](../assets/suits/gula_alt_gilt.png) |

## Realistic In-Game Scale Preview (`128px HUD` / `64px Card` / `32px Corner`)

![Scale Strip](../assets/suits/gula_scale_strip.png)

## Technical & Artistic Evaluation

- **Shadow Recovery & Authenticity:** Successfully extracted top ring loop, upper filigree swirls, waist band, three bell resonators, and base scrolls cleanly out of the cast phone shadow.
- **Manual Polish Notes:**
  1. Like `cerven`, a faint ~15% opacity shadow-inflection hairline to the left of the lower scroll needs a 10-second eraser sweep on the transparent master (`gula_cleaned_transparent.png`).
  2. Closing the faint top bell arc allows full antique-brass watercolor fill across the upper dome for strong contrast at `32px` scale.
- **Recommendation:** Spot-clean outer inflection + fill upper dome brass wash (`D`).

## Owner Decision

- Status: `AWAITING_OWNER_REVIEW`
- [ ] Approve C (`gula_cleaned_ink` + spot clean)
- [ ] Approve D (`gula_candidate_wash` + upper dome fill) *(Recommended)*
- [ ] Approve E (`gula_alt_gilt`)
- [ ] Keep current production icon
- [ ] Request manual artist adjustment
