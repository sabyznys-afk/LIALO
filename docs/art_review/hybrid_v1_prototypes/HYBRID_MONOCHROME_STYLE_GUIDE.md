# LIALO — Hybrid Monochrome Motion Comic Style Guide (v1 Draft)

**Status:** Proof-of-Style Prototypes Ready for Creative Director Review  
**Branch:** `feat/ch1-bw-motion-comics`  
**Supersedes:** Candidate 3 full-color default direction (all Candidate 3 & pure B&W originals remain preserved untouched).

---

## 1. Core Visual Identity

> **Black-and-white historical illustrations brought to life by selectively colored motion.**

- **Static base artwork (`pN_base_bw.png`):** Strict pure grayscale RGB (`R == G == B`, verified `max_channel_diff == 0.000`), hand-drawn woodcut & copperplate engraving linework, cross-hatching, strong silhouettes, zero sepia/watercolor/background color grading.
- **Selective color overlays (`pN_L2_color_fx.png`):** Transparent RGBA layers tinting **only** animated or narratively critical elements while **preserving dark engraving ink lines** (`luma < 0.14` remains pure dark ink). Zero color bleeding into stone, snow, sky, architecture, faces, or playing cards.
- **Monochrome environmental FX (`pN_L2_fx_bw.png`):** Ordinary smoke, drifting dust, fog, rain, and distant atmospheric motion stay **monochrome** unless a clear narrative reason justifies color.

---

## 2. Canonical Selective-Color Accent Palette

| Narrative Element | Accent Family | Base Hex | Highlight Hex | Usage Rules |
|---|---|---|---|---|
| **Temporal particles, fracture energy, crystal shards** | Icy Cyan / Turquoise | `#44C8D6` | `#C4F8FC` | Only temporal anomaly sources & scattered particles |
| **Temporal mechanism reflections** | Controlled Cold Blue | `#4480A8` | `#8CC8E0` | Subtle metallic rim reflections inside 2027 Time Machine |
| **Campfires, iron braziers, torches, distant fires, warning beacons** | Restrained Warm Amber / Orange | `#E4802A` | `#FACE78` | Practical fire & industrial hazard light only |
| **Historical Seals (Sun Scarab, Iron Laurel, etc.)** | Muted Antique Gold / Amber | `#C29848` | `#ECCE86` | Only when narratively spotlighting a Seal heirloom |
| **Smoke, mist, snow, clouds, debris** | Pure Monochrome | `#C3C3C3` | `#E8E8E8` | Always grayscale unless illuminated immediately adjacent to fire |

**Intensity Tiers Tested (Side-by-Side Comparison):**
- `0%` — Pure B&W base (zero color overlay).
- `35%` — Subtle archival tint (very quiet, atmospheric).
- **`65%` — Balanced (Recommended Default):** Immediately readable focus without breaking the monochrome graphic-novel feel.
- `100%` — Strong accent (highest pop; reserve only if Director prefers bolder separation).

---

## 3. Technical Layer Contract

```text
<SCENE_ID>/
  pN_base_bw.png           # 1600x900 RGB strict grayscale (R==G==B, diff=0.000)
  pN_L0_bg.png             # Background plate (when parallax-split)
  pN_L1_mid.png            # Midground cutout (RGBA, optional)
  pN_L2_fx_bw.png          # 1600x900 RGBA monochrome FX (smoke, dust, snow)
  pN_L2_color_fx.png       # 1600x900 RGBA selective-color overlay (ink preserved)
  pN_reduced_motion.png    # Static single calm frame (zero pulsing/flashing)
  frames/frame_00..07.png  # Seamless 8-frame RGBA overlay loop
```

### Reduced Motion Contract
When `Reduced Motion` is enabled in LIALO settings:
- Display **one stable calm frame** of `pN_L2_color_fx.png` (recommended `60%` opacity).
- Disable looping smoke drift, flickering flames, sweeping glints, and particle pulsing.
- Preserve color readability so narrative focus remains identical.

---

## 4. Canonical Lore & Visual Guardrails (Non-Negotiable)

1. **Protagonist:** Originally a **prehistoric human (~15,000 BC Mammoth Steppe)** struck by a temporal particle from the 2027 experiment — **NOT** a modern traveler arriving from 2027.
2. **Historical opponents:** **Ordinary humans** with **no supernatural abilities**. Intimidation comes from presence, silhouette, authority, and posture.
3. **Card duels:** **Real card games** — **zero magical card glows or spell effects** without explicit canonical justification.
4. **No glossy CGI:** Every colored element must preserve ink linework underneath and blend like hand-tinted engraving pigment.

---

## 5. Proof-of-Style Batch Summary

| # | Prototype | Source Plate | Selective Color Element | Base B&W Diff | Color Coverage | Known Minor Rollout Note |
|---|---|---|---|---:|---:|---|
| 01 | `01_global_time_machine` | `g4_machine_failure_v2.png` | Cyan fracture + cold blue ring rim + amber crane beacon + mono smoke | `0.000` | `1.91%` | Clean; ready as Global standard |
| 02 | `02_prehistory_ivory` | `p3_ivory_discovery.png` | Cyan temporal crystal embedded in tusk + drifting cyan motes | `0.000` | `1.11%` | Clean; ready as Prehistory standard |
| 03 | `03_egypt_seal` | `e6_egypt_seal_handoff.png` | Muted antique-gold winged Sun Scarab heirloom + soft glint | `0.000` | `3.60%` | Clean; zero stone bleed, zero glowing cards |
| 04 | `04_rome_brazier` | `r5_caesar_card_table.png` | Warm amber brazier flame + hillside fires + mono smoke | `0.000` | `0.55%` | Minor tiny ember tint on right balustrade lip (`x≈0.81`) to tighten in rollout |
