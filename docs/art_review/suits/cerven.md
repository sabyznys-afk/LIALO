# Suit Review: Hearts (`cerven` / Červeň)

**Current Production Asset:** `assets/ui/suits/suit_cerven.png`  
**Private Raw Source:** `assets_raw_human/suits/cerven_raw.jpg` (gitignored)  
**Processing Method:** Deterministic Pillow + NumPy high-pass reflectance normalization (eliminating camera-phone shadow across the lower heart point while preserving fine graphite swirls).

## Side-by-Side Comparison

| A. Current In-Game (`suit_cerven.png`) | B. Original Human Sketch (Review Copy) | C. Cleaned Ink on Parchment (`#120D08`) |
|---|---|---|
| ![Current](../assets/suits/cerven_current.png) | ![Original](../assets/suits/cerven_original_review.jpg) | ![Cleaned Ink](../assets/suits/cerven_cleaned_ink.png) |

| D. Game-Ready LIALO Wash Candidate (`#A62C2B`) | E. Alternative Engraved Gilt & Walnut |
|---|---|
| ![Candidate Wash](../assets/suits/cerven_candidate_wash.png) | ![Gilt Alt](../assets/suits/cerven_alt_gilt.png) |

## Realistic In-Game Scale Preview (`128px HUD` / `64px Card` / `32px Corner`)

![Scale Strip](../assets/suits/cerven_scale_strip.png)

## Technical & Artistic Evaluation

- **Shadow Recovery:** Removing the heavy smartphone shadow exposed clean twin-heart curls and outer tendrils on the lower half.
- **Transparency / Manual Polish Notes:**
  1. Faint ~15% opacity shadow-inflection edge outside the lower-left curl remains from the abrupt camera shadow boundary (10-second manual erase before final export).
  2. Light pencil stroke gaps in the upper heart lobes prevented automatic flood-fill from tinting the top halves; closing two hairlines gives a full crimson heart fill with warm parchment inner highlights.
- **Recommendation:** Spot-clean outer border inflection + close upper heart outline for crimson wash (`D`), or keep **E (`cerven_alt_gilt`)** for dark HUD medallions.

## Owner Decision

- Status: `AWAITING_OWNER_REVIEW`
- [ ] Approve C (`cerven_cleaned_ink` + 10s spot clean)
- [ ] Approve D (`cerven_candidate_wash` + full crimson heart fill) *(Recommended)*
- [ ] Approve E (`cerven_alt_gilt`)
- [ ] Keep current production icon
- [ ] Request manual artist adjustment
