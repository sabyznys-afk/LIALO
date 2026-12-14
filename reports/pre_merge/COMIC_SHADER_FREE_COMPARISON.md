# Pre-Merge Comic Shader-Free Experiment & Brightness Audit

**Scope:** `scripts/ui/comic_cutscene_player.gd`, `tools/audit_comic_shader_free_and_correct.py`, `docs/art_review/comics/shader_free_comparison.md`  
**Quantitative Metrics Source:** [`docs/art_review/metadata/comic_clarity_metrics.json`](../../docs/art_review/metadata/comic_clarity_metrics.json)  
**Live OpenGL 3.3 Captures Inspected:** [`1366x768_COMIC_ERA5_INTRO_shader_on.png`](../../docs/art_review/assets/pre_merge/1366x768_COMIC_ERA5_INTRO_shader_on.png), [`1366x768_COMIC_ERA5_INTRO_shader_free.png`](../../docs/art_review/assets/pre_merge/1366x768_COMIC_ERA5_INTRO_shader_free.png), [`1366x768_COMIC_ERA2_WIN_shader_on.png`](../../docs/art_review/assets/pre_merge/1366x768_COMIC_ERA2_WIN_shader_on.png), [`1366x768_COMIC_ERA2_WIN_shader_free.png`](../../docs/art_review/assets/pre_merge/1366x768_COMIC_ERA2_WIN_shader_free.png)

---

## 1. Shader-Free Presentation Mode Implementation

In [`scripts/ui/comic_cutscene_player.gd`](../../scripts/ui/comic_cutscene_player.gd):
- Added `shader_free_mode: bool = true` (default) and `set_shader_free_mode(enabled: bool)`.
- When enabled, global woodcut vignette post-processing, per-layer panel color grading, shader ink-reveal, and shader puppet sway materials are bypassed (`get_active_shader_count() == 0` verified both headless and under OpenGL 3.3).
- Presentation motion is preserved using native Godot animation techniques: layered `Control` parallax (`Vector2` sway + tween drift), opacity fade-in / panel reveal clipping, subtle non-shader L1 character sway, floating ember dust particles, and popped comic SFX burst badges (`CREAK!`, `SHING!`), while honoring `UiMotion.is_reduced_motion()`.

**Live Runtime Shader & Draw-Call A/B (`1366×768`, RTX 4060 OpenGL 3.3):**

| Scene & Mode | Active `ShaderMaterial`s | Draw Calls | Visually Inspected Observation |
|---|---:|---:|---|
| `COMIC_ERA5_INTRO` — Shader-On | `11` | `44` | Dark vignette + heavy black crushing on speak-easy timber silhouettes |
| `COMIC_ERA5_INTRO` — Shader-Free | **`0`** | `43` | Slightly cleaner warm highlights, **but interior remains near-black silhouette** (`orig_mean = 33.2`), proving the source PNG itself is underexposed |
| `COMIC_ERA2_WIN` — Shader-On | `8` | `68` (`44 FPS`) | Warm tint + dark shadow crush obscures shelves, pottery amphoras, and Roman wall masonry |
| `COMIC_ERA2_WIN` — Shader-Free | **`0`** | `50` (`56 FPS`) | **Clearly superior readability**: amphoras, wooden shelving, red marble cracks, and table gouges are crisp and legible without losing LIALO warmth |

---

## 2. Offline Source Illumination & Severity Audit (`12` Evaluated Panels)

Evaluated all `7` `HIGH`-severity panels (`8` darkest candidates including duplicate plates) plus `1` `MEDIUM` debt ledger and `4` historical era intro representatives (`12` total in [`comic_clarity_metrics.json`](../../docs/art_review/metadata/comic_clarity_metrics.json)), generating non-destructive corrected preview candidates in `docs/art_review/assets/comics_corrected/` (production PNGs untouched):

| Comic & Panel | Severity | Orig Mean Lum | Orig Dark (<40) % | Corrected Mean Lum | Corrected Dark % | Recommendation |
|---|---|---:|---:|---:|---:|---|
| `COMIC_ERA5_INTRO` `p1` | `HIGH` | `33.2` | `81.0%` | `42.5` | `77.0%` | Shader-Free + Corrected Source + Artist Paintover |
| `COMIC_EPILOGUE_THRONE` `p1` *(same source plate)* | `HIGH` | `33.2` | `81.0%` | `42.5` | `77.0%` | Shader-Free + Corrected Source + Artist Paintover |
| `COMIC_CITY_VENICE` `p2` | `HIGH` | `35.6` | `71.3%` | `47.6` | `68.2%` | Shader-Free + Corrected Source + Artist Paintover |
| `COMIC_CITY_ALCATRAZ` `p2` | `HIGH` | `35.8` | `74.7%` | `45.4` | `71.9%` | Shader-Free + Corrected Source + Artist Paintover |
| `COMIC_EPILOGUE_DEATH` `p3` | `HIGH` | `38.6` | `80.4%` | `56.5` | `45.6%` | Shader-Free + Corrected Source + Artist Paintover |
| `COMIC_ERA5_INTRO` `p2` | `HIGH` | `39.0` | `73.8%` | `53.5` | `68.7%` | Shader-Free + Corrected Source + Artist Paintover |
| `COMIC_ERA2_WIN` `p3` | `HIGH` | `40.2` | `79.4%` | `68.9` | `17.1%` | Shader-Free + Corrected Source + Artist Paintover |
| `COMIC_FLASHBACK_DEBT_LEDGER` `p3` | `MEDIUM` | `50.5` | `59.6%` | `82.5` | `11.1%` | Shader-Free Candidate |
| `COMIC_ERA2_INTRO` `p1` | `LOW` | `53.6` | `59.6%` | `71.7` | `55.6%` | Shader-Free Candidate |
| `COMIC_ERA3_INTRO` `p1` | `LOW` | `53.9` | `57.5%` | `72.1` | `54.8%` | Shader-Free Candidate |
| `COMIC_ERA4_INTRO` `p1` | `LOW` | `53.9` | `53.9%` | `74.5` | `50.3%` | Shader-Free Candidate |
| `COMIC_ERA1_INTRO` `p1` | `OK` | `59.8` | `42.7%` | `84.7` | `39.5%` | Shader-Free Candidate |

---

## 3. Written Recommendation

1. **Adopt `shader_free_mode = true` as the default comic renderer:** Eliminates all `8–11` comic shaders (`0` shader compilation hitches), improves dark-scene midtone legibility immediately (especially `COMIC_ERA2_WIN` and `COMIC_FLASHBACK_DEBT_LEDGER`), and retains full non-shader parallax/tween storytelling.
2. **Route the `7` `HIGH`-severity source panels to human paint-over / brightness candidate sign-off:** Disabling shaders alone cannot recover pixels that were crushed at `mean <= 40` in the source PNG (most visibly `COMIC_ERA5_INTRO` `p1`/`p2`, duplicate plate `COMIC_EPILOGUE_THRONE p1`, and `COMIC_CITY_VENICE p2`). All `12` 3-column comparison sheets await owner selection in [`docs/art_review/comics/shader_free_comparison.md`](../../docs/art_review/comics/shader_free_comparison.md).
