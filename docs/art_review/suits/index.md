# Card Suit Emblems — Human Drawing Ingestion & Comparison

All four original pencil suit drawings were ingested non-destructively via `tools/human_art_ingest.py` (deterministic Pillow + NumPy reflectance division + `#120D08` carved woodcut ink extraction — **zero AI redraws**). Camera-phone shadows across **Červeň** and **Guľa** were mathematically removed while retaining pencil filigree, line variation, and original proportions.

## Suit Pages

| Suit | Sketch Match | Primary Challenge | Review Page | `128 / 64 / 32px` & Card-Corner Sheet |
|---|---|---|---|---|
| **Acorn (`Zaluď`)** | Filigree acorn cap & twin-lobed body with side curls | Crisp twin-lobe fill; strong `32px` readability | [zalud.md](zalud.md) | <img src="../assets/suits/zalud_scale_card_check.png" width="260"/> |
| **Leaves (`Zeleň`)** | Five-lobed oak leaf with central midrib & tendrils | Full botanical green wash; reads cleanly at `32px` | [zelen.md](zelen.md) | <img src="../assets/suits/zelen_scale_card_check.png" width="260"/> |
| **Hearts (`Červeň`)** | Ornate heart scroll with inner twin hearts & side curls | Camera shadow removed; outer heart lobes have open stroke gaps leaving upper wash un-filled at `32px` | [cerven.md](cerven.md) | <img src="../assets/suits/cerven_scale_card_check.png" width="260"/> |
| **Bells (`Guľa`)** | Hawkesbell crest with crown loop, three resonators & filigree | Camera shadow removed; upper dome open stroke leaves wash on lower skirt only at `32px` | [gula.md](gula.md) | <img src="../assets/suits/gula_scale_card_check.png" width="260"/> |

## Technical Notes (`128px` / `64px` / `32px` Inspection)

- **`32px` Corner Stabilization:** `tools/human_art_ingest.py` now generates both `<suit>_candidate_32px.png` (subtle contour stabilization before `32×32` LANCZOS downsampling) and `<suit>_scale_card_check.png` (`128px` / `64px` / `32px` + simulated `VII` card corner comparison).
- **`Zaluď` & `Zeleň` Small-Scale Parity:** Both retain clear silhouette weight down to `32px` native card corners without AI redraws.
- **`Červeň` & `Guľa` Wash Note:** Margin camera-shadow inflection hairlines are suppressed deterministically, while open stroke gaps in the upper heart lobes (`cerven`) and bell dome (`gula`) keep flood-fill wash restricted to the smaller enclosed inner regions. Closing those two outline gaps before production export will give all 4 suits matching `32px` visual weight.
