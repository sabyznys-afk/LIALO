# LIALO — Human Art Integration & Visual Review Gallery

> **Review Policy:** Every asset shown on branch `art/human-artist-review-gallery` is a **review candidate only**. Production files under `assets/` remain completely untouched (`main` baseline `600325c`) until the Owner explicitly approves individual replacements. Raw full-resolution original sketches are archived locally under gitignored `assets_raw_human/` and excluded from the public repository.

---

## Gallery Navigation

| Category | Scope | Review Link |
|---|---|---|
| **1. Hand-Drawn Suit Symbols (New)** | 4 uploaded pencil drawings processed deterministically (`zalud`, `zelen`, `cerven`, `gula`) — shadow normalization, `#120D08` woodcut ink extraction, LIALO color-wash & gilt candidates, and 128/64/32px scale checks | [Suits Review Index](suits/index.md) |
| **2. Expansion Characters (`exp_*`)** | All 8 `exp_*` 2.5D rigs (`exp_zdislava`, `exp_tommy_twohats`, `exp_vexillus`, `exp_ptolemos`, `exp_vaelen`, `exp_barnabas`, `exp_barnacle_bob`, `exp_unnamed_scribe`) with `body` + `glow` layer breakdowns | [Characters Review Index](characters/index.md) |
| **3. Weak Campaign Maps** | Side-by-side baseline & audit-callout overlays for `region_stredovek`, `region_rim`, and `region_antika` (preserving pin alignment and excluding strong `objavy`/`prohibicia`) | [Maps Review Index](maps/index.md) |
| **4. Tabletop Relics** | 10 sculpted `TRELIC_*` tabletop assets flagged for clay/render consistency vs woodcut finish | [Relics Review Sheet](relics/index.md) |
| **How to Review & Decide** | Standards for fair side-by-side comparison, deterministic processing rules, and decision workflow | [GALLERY_GUIDE.md](GALLERY_GUIDE.md) |
| **Machine Manifest** | Full provenance, private SHA-256 checksums, dimensions, and statuses | [asset_manifest.json](metadata/asset_manifest.json) |

---

## Priority Human-Artist Focus

1. **Ready for Owner Selection:** 4 hand-drawn Card Suits ([Suits Index](suits/index.md)).
2. **Highest Priority Paint-Over / Redraw Candidates:** [`exp_zdislava`](characters/exp_zdislava.md), [`exp_tommy_twohats`](characters/exp_tommy_twohats.md), [`exp_vexillus`](characters/exp_vexillus.md).
3. **Campaign Map Polish (No Pin-Breakage):** [`region_rim`](maps/region_rim.md), [`region_stredovek`](maps/region_stredovek.md), [`region_antika`](maps/region_antika.md).
