# Card Suit Emblems — Human Drawing Ingestion & Comparison

All four original pencil suit drawings were ingested non-destructively via `tools/human_art_ingest.py` (deterministic Pillow + NumPy reflectance division + `#120D08` carved woodcut ink extraction — **zero AI redraws**). Camera-phone shadows across **Červeň** and **Guľa** were mathematically removed while retaining pencil filigree, line variation, and original proportions.

## Suit Pages

| Suit | Sketch Match | Primary Challenge | Review Page | Candidate Preview (`512px` Wash) |
|---|---|---|---|---|
| **Acorn (`Zaluď`)** | Filigree acorn cap & twin-lobed body with side curls | Clean graphite contrast & filigree gaps | [zalud.md](zalud.md) | <img src="../assets/suits/zalud_candidate_wash.png" width="160"/> |
| **Leaves (`Zeleň`)** | Five-lobed oak leaf with central midrib & tendrils | Preserve organic oak asymmetry vs current spade-like icon | [zelen.md](zelen.md) | <img src="../assets/suits/zelen_candidate_wash.png" width="160"/> |
| **Hearts (`Červeň`)** | Ornate heart scroll with inner twin hearts & side curls | Heavy lower-half camera phone shadow removed cleanly | [cerven.md](cerven.md) | <img src="../assets/suits/cerven_candidate_wash.png" width="160"/> |
| **Bells (`Guľa`)** | Hawkesbell crest with crown loop, three resonators & filigree | Heavy lower-half camera phone shadow removed + brass fill | [gula.md](gula.md) | <img src="../assets/suits/gula_candidate_wash.png" width="160"/> |

## Technical Notes

- **32px Readability Consideration:** Intricate pencil scrollwork shines at `128px` and `64px` inspect scale, whereas `32px` card corners may benefit from keeping the inner silhouette fill (`candidate_wash`) high-contrast or slightly thickening outer ink by `1px` during final production export.
- **Spot Clean Note (`cerven` / `gula`):** A very faint (~15% opacity) inflection hairline along the bottom outer border from the sharp camera shadow edge remains outside the main heart/bell shapes in the raw extraction and takes ~10 seconds to spot-erase before final `assets/ui/suits/` replacement.
