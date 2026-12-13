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

![Scale Strip & Card Check](../assets/suits/cerven_scale_card_check.png)

## Technical & Artistic Evaluation

- **Shadow Recovery & Gap Closure:** Deterministic reflectance normalization removed the heavy smartphone shadow, outer margin inflection suppression removed faint boundary hairlines, and the `MaxFilter(15)` flood barrier + isotropic circular interior expansion closed the upper heart lobe gaps cleanly — producing full crimson wash inside the pencil contours across `128px`, `64px`, and `32px` corners.
- **Recommendation:** Candidate **D (`cerven_candidate_wash` / `cerven_candidate_32px`)** is visually balanced and ready for owner sign-off; **E (`cerven_alt_gilt`)** remains available for dark HUD medallions.

## Owner Decision

- Status: `AWAITING_OWNER_REVIEW`
- [ ] Approve C (`cerven_cleaned_ink` + 10s spot clean)
- [ ] Approve D (`cerven_candidate_wash` + full crimson heart fill) *(Recommended)*
- [ ] Approve E (`cerven_alt_gilt`)
- [ ] Keep current production icon
- [ ] Request manual artist adjustment
