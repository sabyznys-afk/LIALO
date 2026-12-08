# LIALO — Comic Visual Overhaul Report (v0.5.0 Art Renaissance)

**Status:** READY FOR REVIEW · **Branch:** `art/v0.5.0-art-renaissance`
**Evidence:** [`docs/art_renaissance/comic_*.jpg`](docs/art_renaissance/) (before/after at 1366×768), full captures in `screenshots/v050_art_renaissance/{before,after}/comic_*`.

---

## 1. System audit — how story is actually rendered

| Piece | Path | Role |
| :--- | :--- | :--- |
| Player | `scripts/ui/comic_cutscene_player.gd` (`ComicCutscenePlayer`) | Builds a page per scene, reveals panels one at a time, types dialogue, plays SFX, parallax, weather, impact shake |
| Content | `scripts/campaign/campaign_story_data.gd` | 27 scenes (`COMIC_ORDER`), 7 templates (`STACKED_SPLIT_4`, `TRIPTYCH_TALL`, `MID_BATTLE_CUTIN`, `SPLASH_HERO`, `FLASHBACK_TORN`, `DIAGONAL_SLASH`, `STAIRCASE_4`), per-panel caption / bubble / speaker / stamp / sfx, EN + CS fields routed through `LialoI18n.tr_field` |
| Art | `assets/story/comics/<SCENE>/p<N>_{L0_bg,L1_mid,L2_fx,L3_fg,emissive}.png` (1024×1280) | Layered panels: background, character cut-out, FX lines, foreground frame, additive emissive |
| Hosts | `downpour_root.gd` (campaign), `story_lore_dev_tool.gd` (codex/dev viewer, embedded mode) | Unchanged |
| Shaders | `comic_ink_reveal`, `comic_woodcut_post`, `comic_puppet_sway` (+ new `comic_panel_grade`) | |

The story interlude modal (`story_interlude_modal.gd`) and Act VI epilogue modal are separate text-first systems and were not changed.

## 2. Problems found (baseline captures)

| # | Problem | Evidence |
| :--- | :--- | :--- |
| C1 | Dialogue and captions at **11–12 px** on a 768-line canvas — the smallest reading text in the game | every `comic_*_before` |
| C2 | Speaker baked inline (`Theodoric: "…"`), so name and line compete | prologue p2, era1 p2 |
| C3 | Balloons had a fixed height; long lines (DE/RU, or two sentences) overflowed the stroke | prologue p4 after first pass |
| C4 | A **screen-wide** woodcut post-filter (Sobel edges + hatch + boil jitter) ran over captions, balloons and buttons | header buttons and captions show hatching |
| C5 | `p*_L2_fx` layers are random straight lines; composited additively they read as **scratches across the art** | era1 intro, era2 win, boss1 |
| C6 | Panels entered with ±0.5–1.6° tilts and stayed tilted, so frames overlapped and gutters were uneven | era1 intro p1/p2 |
| C7 | Triple-rule frame + corner rivets + tick marks + periodic glint sweep: visual noise around every panel | all |
| C8 | Foreground layer offset −10 px outside the clip: **corner brackets poked past the ink frame** and drew over balloons | era1 intro p3 |
| C9 | Caption plaque under the art: narration read after dialogue | all |
| C10 | Unrevealed panels left a blank half-page | era2 win, era4 win |
| C11 | Rain/sand/embers drawn across the whole screen, including the parchment page and text | prologue |
| C12 | Theodoric's balloon in saturated cyan — against the "no neon" rule | prologue, era2 win |

## 3. Changes (Implemented, Visually Inspected)

All in `scripts/ui/comic_cutscene_player.gd` plus one new shader. Story data, dialogue, order, localization, input, autoplay, skip and progression are untouched.

| Fix | Change |
| :--- | :--- |
| C1 | Typography constants: dialogue **15 px** (18 large-text), captions **14 px** (17), nameplate 12 px display caps |
| C2 | Speaker nameplate label (`SpeakerPlate`) above the line; dialogue in curly quotes; nameplate colour per balloon style (oxblood / smoked teal / gold) |
| C3 | `_fit_bubbles()` measures wrapped text; `_fit_bubble()` re-fits on container resize; `VC_CHARS_AFTER_SHAPING` stops words jumping lines while typing |
| C4 | Screen post-filter disabled when the new grade shader is present; grading, sepia and the impact flash now run per art layer (`shaders/comic_panel_grade.gdshader`, texture-space, GL Compatibility-safe) |
| C5 | `L2_fx` no longer loaded or drawn; emissive bloom kept |
| C6 | Panels settle at 0°; revealed panels are snapped square on relayout; cut-ins keep a ±1.2° kick |
| C7 | One 1 px era-accent keyline inside a 4 px ink border; glint alpha 0.14 → 0.05 |
| C8 | Foreground layer moved inside the art clip, under the balloon |
| C9 | Narration box moved to the top of the panel (parchment, ink border, 3 px bottom rule) |
| C10 | `_draw_upcoming_slots()` draws faint ink outlines + sparse hatching where later panels will land |
| C11 | Weather particles drawn only inside revealed panels |
| C12 | Theodoric balloon: smoked-glass teal fill, muted lantern-teal stroke |
| — | Read panels recede toward the page (`u_dim`) instead of turning grey, keeping their captions fully legible |
| — | Gutter constant `PANEL_GUTTER = 14` |

Contracts kept for existing suites: `_panel_nodes` entries (`card`, `bubble_lbl`, `caption_lbl`, `base_rect`, `solo_rect`), `_folio_ornament`, `_stage_area`, `set_large_text_mode`, the three original shaders still load.

## 4. Artwork

- Panel art itself was **not repainted**: no image generator is configured on this machine (no fal.ai key, no Higgsfield CLI, no Blender). The grade, framing and removal of the scratch layer are what changed visually.
- Character continuity between panels holds because cut-outs come from the rigs (§4.4 of the art direction master). The glowing-ring mismatch found during the audit is fixed in all three Caesar cut-outs so they match the corrected `rim_caesar` rig (character audit §5).
- `L2_fx` PNGs remain on disk (53 files) because `verify_alpha_readiness.gd` counts layered panels; they can be archived once that suite counts L0/L1 only.

## 5. Verification

| Check | Result |
| :--- | :--- |
| In-engine captures, 7 scenes × 2 states (first panel, all panels) × 2 resolutions | Visually inspected — see `docs/art_renaissance/` |
| `tools/verify_story_comics.gd` | See final report §5 |
| `tools/verify_i18n_ui.gd` (DE comic: centering, non-intersecting rects, large text grows fonts, autowrap) | See final report §5 |
| Human read-through | **Not done** — needs a playtest of the prologue and one era win on the target display |

## 6. Remaining comic debt

1. Repaint or regenerate `L2_fx` as sparse ink-dust motes, or archive them (P3).
2. Act-pill and header buttons still use generic walnut buttons; a printed folio header (running title + page number) would finish the "book" read (P2).
3. Per-scene art: several night panels (prologue p1, era2-win p3) are very dark at 1366×768; brighten `L0_bg` or add a moonlight rim in the art (P2, needs artwork).
