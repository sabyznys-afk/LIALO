# Phase G — Story, Comics & Narrative Presentation Audit (`LIALO`)

**Scope:** `scripts/campaign/campaign_story_data.gd` (2,108 lines), `scripts/ui/comic_cutscene_player.gd` (1,869 lines), `assets/story/comics/` (27 `COMIC_*` scenes, 80 panels), `LIALO_COMIC_VISUAL_OVERHAUL_REPORT.md`, and direct visual inspection of `comic_prologue_intro_before_after.jpg` and `comic_era1_intro_before_after.jpg`.

---

## 1. Current Baseline (Verified)
The `v0.5.0` Art Renaissance pass already fixed **12 major comic presentation defects (C1–C12)**:
- Increased typography from `11–12 px` to `15 px` dialogue / `14 px` captions (`VC_CHARS_AFTER_SHAPING` eliminates line-jump while typing).
- Separated `SpeakerPlate` labels from inline quotes, moved narration plaques above panels, stopped persistent panel tilt overlaps, retired scratch-line `L2_fx` overlays, confined weather particles to revealed panels, and switched Theodoric's balloon from neon cyan to smoked-glass teal.
- Visually inspected `comic_prologue_intro_before_after.jpg` and `comic_era1_intro_before_after.jpg` confirm dramatic readability improvements.

---

## 2. Separated Recommendations (Smallest Changes, Highest Impact)

### A. Story Improvements (Preserve Lore & Continuity)
1. **Do NOT rewrite core plot or lore** (`LORE_BIBLE.md` and 10-locale `LialoI18n` translations are verified across 3,250 keys).
2. **Tighten Mid-Campaign Continuity Reminders (`P2`):** Add 1-line visual or caption bridges between Act III -> IV and Act V -> Act VI reinforcing *why* the Seals fracture across time (zero lore breakage, 1–2h).
3. **Human Read-Through Gate (`P1`):** Complete a full human Czech + English playthrough of `COMIC_PROLOGUE_INTRO` and `COMIC_ERA1..ERA5` wins to verify emotional pacing and natural phrasing (currently **Unverified** by human playtest).

### B. Comic Art Improvements
1. **Brighten Remaining Dark Night/Shadow Panels (`P1`):** In `comic_era1_intro_before_after.jpg` (panel 3 bottom-right) and `comic_prologue_intro_before_after.jpg` (panel 1 tavern exterior), deep shadow areas crush near `#000000` at `1366×768`. Selectively lift moonlight rim / warm lantern bounce on the ~6–8 darkest `L0_bg` / `L1_mid` panels (or let the human artist add warm rim strokes) instead of global gamma washes.
2. **Retire/Archive Legacy `L2_fx` Files (`P3`):** `53` `p*_L2_fx.png` scratch-line files remain on disk solely because `verify_alpha_readiness.gd` counts them; update that verifier check and archive unused `L2_fx` files to save disk/build size.
3. **Scroll Pseudo-Text on Scribe Comic Cut-outs (`P1`):** Harmonize `exp_unnamed_scribe` comic cut-out scroll markings alongside his rig fix.

### C. Presentation Improvements
1. **Printed Folio Header Styling (`P2`):** In `comic_prologue_intro_before_after.jpg`, the top header buttons (`PROLOGUE`, `<`, `MANUAL`, `>`, `Skip [ESC]`) still look like generic dark-walnut UI buttons floating on parchment. Styling them as etched folio tabs / running book headers completes the manuscript illusion (2–3h).
2. **Impact Shake & Audio Cue Sync (`P2`):** Keep `Reduced Motion` parity while tightening `SHING!` / `THUD!` / `DEAL!` stamp pop-in (`UiMotion`) to land on the exact SFX transient frame.
