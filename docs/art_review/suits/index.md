# Card Suit Emblems — Human Drawing Ingestion & Comparison

All four original pencil suit drawings were ingested non-destructively via `tools/human_art_ingest.py` (deterministic Pillow + NumPy reflectance division + `#120D08` carved woodcut ink extraction — **zero AI redraws**). Camera-phone shadows across **Červeň** and **Guľa** were mathematically removed while retaining pencil filigree, line variation, and original proportions.

## Suit Pages

| Suit | Sketch Match | Primary Challenge | Review Page | `128 / 64 / 32px` & Card-Corner Sheet |
|---|---|---|---|---|
| **Acorn (`Zaluď`)** | Filigree acorn cap & twin-lobed body with side curls | Crisp twin-lobe fill; strong `32px` readability | [zalud.md](zalud.md) | <img src="../assets/suits/zalud_scale_card_check.png" width="260"/> |
| **Leaves (`Zeleň`)** | Five-lobed oak leaf with central midrib & tendrils | Full botanical green wash; reads cleanly at `32px` | [zelen.md](zelen.md) | <img src="../assets/suits/zelen_scale_card_check.png" width="260"/> |
| **Hearts (`Červeň`)** | Ornate heart scroll with inner twin hearts & side curls | Phone shadow removed & upper lobe outline gaps closed (`MaxFilter(15)` barrier + isotropic circular fill); full crimson wash at `32px` | [cerven.md](cerven.md) | <img src="../assets/suits/cerven_scale_card_check.png" width="260"/> |
| **Bells (`Guľa`)** | Hawkesbell crest with crown loop, three resonators & filigree | Phone shadow removed & upper bell dome closed deterministically; full antique brass wash & crisp `32px` corner weight | [gula.md](gula.md) | <img src="../assets/suits/gula_scale_card_check.png" width="260"/> |

## Technical Notes (`128px` / `64px` / `32px` Inspection)

- **`32px` Corner Stabilization:** `tools/human_art_ingest.py` generates both `<suit>_candidate_32px.png` (subtle contour stabilization before `32×32` LANCZOS downsampling) and `<suit>_scale_card_check.png` (`128px` / `64px` / `32px` + simulated `VII` card corner comparison).
- **Closed Interior Washes (`Červeň` & `Guľa`):** Using a `MaxFilter(15)` exterior flood barrier followed by isotropic circular interior expansion (`GaussianBlur(4.2) > 68.0`, `< 80px` island cleanup) fills the full heart lobes and bell dome evenly inside the hand-drawn ink strokes without modifying private raw sources or production `assets/ui/suits/` icons.
- **Visual Weight Parity (`128px / 64px / 32px`):** Visual inspection via `read_file` confirms consistent silhouette readability and balanced tonal weight across all 4 suits (`Zaluď`, `Zeleň`, `Červeň`, `Guľa`) down to `32px` native card corners.
