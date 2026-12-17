# LIALO — Chapter 1 B&W Motion Comics: Anti-AI Visual Polishing Audit

**Branch:** `feat/ch1-bw-motion-comics`  
**Scope:** Individual full-resolution (`1600×900`) inspection of all **33** Chapter 1 B&W motion-comic plates (`assets/story/comics/*/p*_L0_bg.png`).  
**Refinement Tool:** Krea Native Browser → **`Nano Banana 3`** (`Unlimited` ON, `16:9`, `2K`, `Medium`, `PNG`, `Batch size = 1`).  
**Preservation Policy:** Strict pure grayscale (`R == G == B`, `diff = 0.000`), zero color/sepia/gradients, zero artificial scratches/noise, `1600×900` full-bleed output, preserve all approved (`PASS`) plates, preserve all animation & transparency layers.

---

## Audit Criteria (8 Pillars)

1. **Anatomy** — Hands, fingers, faces, eyes, body proportions, animal anatomy.
2. **Consistency** — Canonical character likeness, clothing, scars, gear, and recurring artifacts vs. gold standards (`gold_01`–`gold_04`, `ERA1_INTRO/p5`).
3. **Architecture** — Perspective, structural geometry, historical accuracy.
4. **AI Artifacts** — Distorted/fused props, anachronisms, duplicated/mirrored elements, pseudo-text.
5. **Composition** — Silhouettes, depth, focal clarity, cinematic readability.
6. **Linework** — Hand-drawn engraving variation, crisp contours, believable ink weight.
7. **Textures** — Cross-hatching, shadow depth, controlled paper grain (no over-smoothing or artificial noise).
8. **Backgrounds** — Natural crowds, vegetation, terrain, and atmosphere without repetitive AI tiling.

---

## 33-Panel Inspection Matrix

| Scene | Panel | Initial Verdict | Key Audit Notes (Full-Res `1600×900`) | Final Status |
|---|---|---|---|---|
| `COMIC_GLOBAL_OPENING` | `p1` (`gold_01`) | `PASS` | Clean engraved Earth, full-bleed auto-trimmed, crisp temporal halo. | `KEPT (PASS)` |
| `COMIC_GLOBAL_OPENING` | `p2` | `PASS` | Accurate Europe/Mediterranean geography, clean aurora arcs. | `KEPT (PASS)` |
| `COMIC_GLOBAL_OPENING` | `p3` | `PASS` | Crisp desert research facility, straight towers/fences, zero pseudo-text. | `KEPT (PASS)` |
| `COMIC_GLOBAL_OPENING` | `p4` | `PASS` | Coherent toroidal ring and steel ribs; tiny distant figures read naturally. | `KEPT (PASS)` |
| `COMIC_GLOBAL_OPENING` | `p5` | **`REFINE_KREA`** | **AI Artifacts / Composition:** Bottom-left broken wooden crank/gear arm fused oddly; two hourglasses mirrored/copy-pasted left/right with somewhat flat swirl rings. | **`ACCEPTED (POLISHED)`** — Single shattered toroidal ring & cracking hourglass inside vaulted chamber; zero fused levers or duplicate props. |
| `COMIC_GLOBAL_OPENING` | `p6` | `PASS` | Accurate Europe/Africa/Greenland/Caspian geography, clean engraved oceans and motes. | `KEPT (PASS)` |
| `COMIC_GLOBAL_OPENING` | `p7` | `PASS` | Woodcut clouds, Desna River bend, natural distant mammoth silhouettes. | `KEPT (PASS)` |
| `COMIC_GLOBAL_OPENING` | `p8` | `PASS` | Crisp traveler silhouette, stance, backpack, bone shelters, distant herd. | `KEPT (PASS)` |
| `COMIC_PRAVEK_UA_INTRO` | `p1` | `PASS` | Desna valley establishing view, rhinos/mammoths, aurora, footprints. | `KEPT (PASS)` |
| `COMIC_PRAVEK_UA_INTRO` | `p2` | `PASS` | Woolly mammoth herd + calf silhouettes with natural anatomy. | `KEPT (PASS)` |
| `COMIC_PRAVEK_UA_INTRO` | `p3` | `PASS` | Natural hands/fingers, winter coat folds, falling temporal particles. | `KEPT (PASS)` |
| `COMIC_PRAVEK_UA_INTRO` | `p4` | **`REFINE_KREA`** | **AI Artifacts / Historical Accuracy:** Villagers hold modern steel-bladed hatchets/axes (anachronistic for ~15,000 BC Mezin); outer two mammoth-bone domes are nearly mirrored copy-pastes with twin vertical smoke plumes. | **`ACCEPTED (POLISHED)`** — Three asymmetric shelters of distinct size/angle, wind-drifted smoke, Paleolithic flint/bone/antler tools (no metal axes). |
| `COMIC_PRAVEK_UA_INTRO` | `p5` (`gold_02`) | `PASS` | Canonical Elder Bone-Carver anchor (braided grey beard strands, tooth/bone necklace collar, fur mantle). | `KEPT (PASS)` |
| `COMIC_PRAVEK_UA_INTRO` | `p6` | `PASS` | Hands carving ivory bone cards with flint burin; 5 clean fingers on each hand. | `KEPT (PASS)` |
| `COMIC_PRAVEK_UA_INTRO` | `p7` | `PASS` | Consistent Elder likeness/beard/cloak; 4 crisp bone cards. | `KEPT (PASS)` |
| `COMIC_PRAVEK_UA_WIN` | `p1` | **`REFINE_KREA`** | **Consistency / Anatomy:** Mammoth skull on left has malformed tusk curving out of cheek/jaw with odd rib cluster behind it; Elder missing braided beard & tooth/bone necklace collar from `gold_02`; right hand holding flint burin looks stiff. | **`ACCEPTED (POLISHED)`** — Anchored to `gold_02` (exact braided beard strands, tooth/bone collar, fur mantle); clean mammoth-rib rafters (no malformed skull), 5-fingered hands & crisp ivory cards. |
| `COMIC_PRAVEK_UA_WIN` | `p2` | `PASS` | Clean aerial tundra-to-Giza pyramids geographic transition. | `KEPT (PASS)` |
| `COMIC_ERA1_INTRO` | `p1` | `PASS` | Nile valley, Karnak pylons, sphinx avenue, felucca boats clean. | `KEPT (PASS)` |
| `COMIC_ERA1_INTRO` | `p2` | `PASS` | Great Hypostyle Hall perspective, straight architraves/columns, grounded scribes. | `KEPT (PASS)` |
| `COMIC_ERA1_INTRO` | `p3` | `PASS` | Desert dunes, sandstone obelisk, crisp wind-snapped banners. | `KEPT (PASS)` |
| `COMIC_ERA1_INTRO` | `p4` (`gold_03`) | `PASS` | Canonical Ramesses II anchor (gaunt weathered angular face, crossed leather chest harness with scarab seal, wide shoulder straps, criss-cross bicep bands, heavy carved bracers). | `KEPT (PASS)` |
| `COMIC_ERA1_INTRO` | `p5` | `PASS` | Canonical ornate winged Sun Scarab medallion macro, crisp anatomical legs/wings and engraved rays. | `KEPT (PASS)` |
| `COMIC_ERA1_INTRO` | `p6` | **`REFINE_KREA`** | **Consistency:** Ramesses II drifts younger/softer and bare-chested without his canonical gaunt weathered face, crossed diagonal chest harness, shoulder straps, and criss-cross bicep bands from `gold_03` (`p4`). Table/columns/scales/cards are strong — refine Ramesses likeness & costume while preserving layout. | **`ACCEPTED (POLISHED)`** — Anchored to `gold_03` (gaunt stern Ramesses II, crossed leather chest harness, criss-cross bicep bands, bronze bracers); crisp sphinx throne, scale & aligned cards. |
| `COMIC_ERA1_WIN` | `p1` | **`REFINE_KREA`** | **Consistency / AI Artifacts:** Severe drift — boyish smooth-faced Pharaoh in white draped tunic instead of `gold_03`; broken seal on table looks like a cracked smooth stone loaf/coffee-bean with no wings or ornate relief (directly contradicts the winged Sun Scarab medallion relief tablet right beside it and `ERA1_INTRO/p5`). | **`ACCEPTED (POLISHED)`** — Anchored to `gold_03` + `ERA1_INTRO/p5`; gaunt harnessed Ramesses II leaning over ornate circular winged Sun Scarab medallion splitting cleanly in two. |
| `COMIC_ERA1_WIN` | `p2` | `PASS` | Atmospheric moonlit Mediterranean copperplate engraving. | `KEPT (PASS)` |
| `COMIC_ERA2_INTRO` | `p1` | `PASS` | Crisp panoramic Ancient Rome (aqueducts, seven hills, Tiber, Colosseum, rising smoke). | `KEPT (PASS)` |
| `COMIC_ERA2_INTRO` | `p2` | `PASS` | Coherent triumphal arch perspective, crisp marching legion shields/standards/aquila, burning hills. | `KEPT (PASS)` |
| `COMIC_ERA2_INTRO` | `p3` | `PASS` | Nocturnal Colosseum arches, straight avenue, clean iron fire braziers. | `KEPT (PASS)` |
| `COMIC_ERA2_INTRO` | `p4` (`gold_04`) | `PASS` | Canonical Julius Caesar anchor. | `KEPT (PASS)` |
| `COMIC_ERA2_INTRO` | `p5` | `PASS` | Macro forged Iron Laurel wreath on veined marble. | `KEPT (PASS)` |
| `COMIC_ERA2_INTRO` | `p6` | `PASS` | Strong Caesar likeness vs. `gold_04`, clean 5-fingered hand on card, crisp traveler profile, smoky battlefield and distant horsemen. | `KEPT (PASS)` |
| `COMIC_ERA2_WIN` | `p1` | `PASS` | Strong Caesar likeness vs. `gold_04`, clean 5-fingered hands, crisp shattering Iron Laurel wreath on cracked marble. White civic toga reads cleanly as a post-battle Senate moment (intentionally kept rather than over-regenerating a clean image). | `KEPT (PASS)` |
| `COMIC_ERA2_WIN` | `p2` | `PASS` | Damp Roman cobblestone road leading northward to rain-swept Gothic spires of Prague. | `KEPT (PASS)` |

---

## Summary Counts

- **Total panels audited:** 33
- **Approved unchanged (`PASS`):** 28
- **Flagged & refined via Krea `Nano Banana 3` (`Unlimited`, 0 credits):** 5 (`5/5 ACCEPTED` on first pass, 0 rejected, 0 retries needed)
  1. `COMIC_GLOBAL_OPENING/p5` — [comparison](polish_comparisons/COMIC_GLOBAL_OPENING_p5_compare.png)
  2. `COMIC_PRAVEK_UA_INTRO/p4` — [comparison](polish_comparisons/COMIC_PRAVEK_UA_INTRO_p4_compare.png)
  3. `COMIC_PRAVEK_UA_WIN/p1` — [comparison](polish_comparisons/COMIC_PRAVEK_UA_WIN_p1_compare.png) (ref: `gold_02`)
  4. `COMIC_ERA1_INTRO/p6` — [comparison](polish_comparisons/COMIC_ERA1_INTRO_p6_compare.png) (ref: `gold_03`)
  5. `COMIC_ERA1_WIN/p1` — [comparison](polish_comparisons/COMIC_ERA1_WIN_p1_compare.png) (refs: `gold_03` + `ERA1_INTRO/p5`)

---

## Backup Locations

Original full-resolution Krea source PNGs (`2720×1530`) for all 5 flagged panels are preserved untouched at:
- `assets/story/source/pre_polish_backup/COMIC_GLOBAL_OPENING/p5.png`
- `assets/story/source/pre_polish_backup/COMIC_PRAVEK_UA_INTRO/p4.png`
- `assets/story/source/pre_polish_backup/COMIC_PRAVEK_UA_WIN/p1.png`
- `assets/story/source/pre_polish_backup/COMIC_ERA1_INTRO/p6.png`
- `assets/story/source/pre_polish_backup/COMIC_ERA1_WIN/p1.png`
