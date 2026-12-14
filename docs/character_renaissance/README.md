# LIALO — Character Renaissance Review Package

**Branch:** `feat/character-renaissance-theodoric-capone`  
**Scope:** Two non-destructive 3D character production benchmarks — **Magister Theodoric** (`theodoric`) and **Al Capone** (`prohibicia_capone`)  
**Selected Direction:** **Option C — 3D Woodcut Renaissance**  
**Target Runtime:** Godot `4.7.2.stable`, `GL Compatibility` (`OpenGL 3.3`), RTX 4060 (`1920×1080` & `1366×768`)

---

## 1. Art Direction Selection (Option A vs Option B vs Option C)

All three art directions were sculpted, lit, and rendered in Blender 5.3 Cycles for both characters before locking production:

- **Visual Matrix:** [`01_direction_comparison/direction_comparison_board.png`](01_direction_comparison/direction_comparison_board.png)
- **Theodoric Study:** [`01_direction_comparison/direction_comparison_theodoric.png`](01_direction_comparison/direction_comparison_theodoric.png)
- **Al Capone Study:** [`01_direction_comparison/direction_comparison_capone.png`](01_direction_comparison/direction_comparison_capone.png)

| Evaluation Criterion | Option A — Premium Stylized 3D | Option B — Sculptural / Faceted 3D | **Option C — 3D Woodcut Renaissance (Selected)** |
| :--- | :--- | :--- | :--- |
| **Artistic Quality** | Smooth painterly finish, strong anatomy | Bold angular planes, distinct cubist chisel marks | Combines sculpted asymmetry with carved walnut/parchment chiaroscuro & ink contours |
| **Distinctiveness** | Clean stylized game look, closer to mainstream AA | Visually arresting, higher risk of reading as low-poly from distance | Unmistakably authored; echoes Central European Renaissance woodcuts |
| **Historical Authenticity** | Neutral modern stylization | Abstracted modernist geometry clashes subtly with period props | Native to 14th-c. Bohemia and easily carries 1929 noir chiaroscuro |
| **Compatibility with LIALO** | Fits 3D table physically, slightly softer than inked cards | Planar facets fight against smooth tabletop wood and etched cards | Shares the exact `#120D08` ink, aged parchment, and `2700K` candlelight grammar of LIALO's cards & UI |
| **Readability at Table Distance** | Good silhouettes; soft shading loses micro-relief across table | Facet seams create busy specular noise at `z=1.48m` | Ink rim & shadow-terminator cross-hatching separate face planes clearly at both `1080p` and `768p` |
| **Facial Expressiveness** | Clean shape-key deformation | Flat facets crease sharply during blink/smirk morphs | Smooth Voxel-Remeshed clay surface deforms cleanly across 7 facial shape keys while keeping sculptural character |
| **Animation Potential** | High | Medium (faceted normals pop under extreme squash/lean) | High — weighted skeleton + shape keys retain coherent lighting & contour ink during hits/defeat |
| **Production Feasibility** | Fast procedural painting | Slow manual plane topology per character | Repeatable pipeline (`sculpt_core.py` + `texture_painter.py` + Cycles AO/Normal/Zone baking + `character_renaissance_3d.gdshader`) |
| **OpenGL 3.3 Performance** | Fast | Fast | `175.6–176.0 FPS` (`5.68–5.69 ms/frame`) on RTX 4060 with single-pass PBR + woodcut hatch/ink shader |

### Why Option C Beats the Legacy 2.5D Presentation

1. **Eliminates Flat Cutout Disconnect:** The 3D table, candles, cards, and goblets cast and receive perspective light, whereas legacy 2.5D sprites sat as flat billboards with baked studio shading. Option C receives real tabletop directional lighting, cast shadows, and Theodoric's local teal lantern bounce.
2. **True Structural Asymmetry & Material Separation:** Instead of symmetric AI-smoothed illustrations, both heads are sculpted from asymmetric anatomical forms (hooded hollow cheeks, brow ridge, broken nose/cheek scar on Capone) with distinct roughness/normal response across matte wool/linen, leather bindings, wet glossy corneas, wool felt fedora, cigar ash/ember, and brass lantern trim.
3. **Expressive Real-Time Reactions:** Skeletal Spine/Neck/Head/Shoulder/Hand animation paired with 7 facial shape keys (`Blink_L`, `Blink_R`, `Brow_Furrow`, `Brow_Raise`, `Smirk_Asym`, `Snarl_Hit`, `Jaw_Open`) lets characters physically lean, recoil, raise the lantern, or drop their chin in defeat without sprite distortion.

---

## 2. Character Prototypes & Animations

### Magister Theodoric (`theodoric`)
- **Identity & Sculpture:** Hooded sage of Medieval Bohemia with asymmetrical sunken cheeks, heavy brow, weathered nose, layered capelet collar, parchment/quill details, and brass/iron lantern with glowing teal glass.
- **Materials (5):** `Mat_Theodoric_Cloth`, `Mat_Theodoric_Eye`, `Mat_Theodoric_LanternGlow`, `Mat_Theodoric_Props`, `Mat_Theodoric_Skin`.
- **In-Game Lighting:** Spawns a `BoneAttachment3D` `OmniLight3D` on `Lantern_Pivot` (`Color(0.30, 0.92, 0.88)`, `omni_range = 1.35`, no shadow map to stay within OpenGL 3.3 light limits) that illuminates Theodoric's hood, sleeve, and tabletop surface live.
- **Animations (`idle`, `thinking`, `attack_dramatic`, `hit_reaction`, `victory`, `defeat`):** Measured, controlled breathing; thoughtful head tilt while planning; purposeful lantern raise on attack; upward recoil with squinting eyes on hit; calm nod on victory; slumped shoulders and lowered hood/lantern on defeat.

### Al Capone (`prohibicia_capone`)
- **Identity & Sculpture:** Prohibition-era Chicago syndicate boss with thick bull neck, square asymmetrical jaw, iconic left cheek scar, off-white wool fedora with dark band, double-breasted pinstriped suit, crimson boutonniere, burgundy tie with gold clasp, and a lit cigar with glowing ember.
- **Materials (5):** `Mat_Capone_CigarEmber`, `Mat_Capone_Cloth`, `Mat_Capone_Eye`, `Mat_Capone_Props`, `Mat_Capone_Skin`.
- **Animations (`idle`, `thinking`, `attack_dramatic`, `hit_reaction`, `victory`, `defeat`):** Slow confident chest sway and cigar poise; calculating brow-furrowed lean when thinking; intimidating forward jab on attack; snapping head tilt with fedora tip on hit; arrogant smirk/chin raise on victory; heavy head drop hiding eyes beneath the fedora brim on defeat.

---

## 3. Verification Metrics (Exact Observed Numbers)

### Asset Gate (`D:\AIDevToolkit\blender\asset_audit.py` & `validate.js`)

| Deliverable GLB | Meshes | Tris | Verts | Materials | Non-Manifold / Loose Verts | Missing UVs | Armatures | Actions | GLTF Errors | Result |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `theodoric_renaissance.glb` (LOD0) | 15 | 21,086 | 17,511 | 5 | 0 / 0 | 0 | 1 | 6 | 0 | `passed: true` |
| `theodoric_renaissance_lod1.glb` (LOD1) | 15 | 8,464 | 8,486 | 5 | 0 / 0 | 0 | 1 | 6 | 0 | `passed: true` |
| `prohibicia_capone_renaissance.glb` (LOD0) | 15 | 22,672 | 17,238 | 5 | 0 / 0 | 0 | 1 | 6 | 0 | `passed: true` |
| `prohibicia_capone_renaissance_lod1.glb` (LOD1) | 15 | 9,348 | 8,620 | 5 | 0 / 0 | 0 | 1 | 6 | 0 | `passed: true` |

### Live Godot 4.7.2 OpenGL 3.3 Performance (`NVIDIA GeForce RTX 4060`, `1920×1080`)
Source: [`06_performance_and_audit/godot_opengl3_perf_report.json`](06_performance_and_audit/godot_opengl3_perf_report.json) (45 settled frames after battle load):

| Configuration | Avg FPS | Avg Frame Time | Draw Calls | Primitives | Video Memory |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Theodoric — Original 2.5D | `157.4 FPS` | `6.35 ms` | `1,014` | `1,798,225` | `363.0 MB` |
| **Theodoric — New 3D LOD0** | **`175.6 FPS`** | **`5.69 ms`** | `1,089` (+75) | `1,940,620` (+142,395) | `427.0 MB` (+64.0 MB) |
| Capone — Original 2.5D | `177.7 FPS` | `5.63 ms` | `1,073` | `1,921,083` | `509.6 MB` |
| **Capone — New 3D LOD0** | **`176.0 FPS`** | **`5.68 ms`** | `1,091` (+18) | `1,972,078` (+50,995) | `540.0 MB` (+30.4 MB) |

---

## 4. Review Package & Source Asset Index

### Visual Review Folder (`docs/character_renaissance/`)
- **01 Direction Comparison:** `direction_comparison_board.png`, `direction_comparison_theodoric.png`, `direction_comparison_capone.png`
- **02 Character Sheets (Front, 3/4, Side, Back, Face Close-Up, Wireframe):**
  - [`02_character_sheets/theodoric_character_sheet.png`](02_character_sheets/theodoric_character_sheet.png)
  - [`02_character_sheets/capone_character_sheet.png`](02_character_sheets/capone_character_sheet.png)
- **03 Side-by-Side Comparisons (Original 2.5D vs New 3D):**
  - [`03_side_by_side_comparisons/theodoric_original_vs_3d.png`](03_side_by_side_comparisons/theodoric_original_vs_3d.png) & [`theodoric_multiview_sheet.png`](03_side_by_side_comparisons/theodoric_multiview_sheet.png)
  - [`03_side_by_side_comparisons/capone_original_vs_3d.png`](03_side_by_side_comparisons/capone_original_vs_3d.png) & [`capone_multiview_sheet.png`](03_side_by_side_comparisons/capone_multiview_sheet.png)
- **04 Turntables & Animations:**
  - `theodoric_turntable.mp4` / `.gif`, `theodoric_idle_anim.gif`, `theodoric_reaction_anim.gif`, [`theodoric_anim_strip.png`](04_turntables_and_animations/theodoric_anim_strip.png)
  - `capone_turntable.mp4` / `.gif`, `capone_idle_anim.gif`, `capone_reaction_anim.gif`, [`capone_anim_strip.png`](04_turntables_and_animations/capone_anim_strip.png)
- **05 Live Godot OpenGL 3.3 Battle Table Screenshots (`1920×1080` & `1366×768`):**
  - [`05_ingame_battle_table/ingame_theodoric_comparison.png`](05_ingame_battle_table/ingame_theodoric_comparison.png)
  - [`05_ingame_battle_table/ingame_capone_comparison.png`](05_ingame_battle_table/ingame_capone_comparison.png)
  - [`05_ingame_battle_table/ingame_reactions_sheet.png`](05_ingame_battle_table/ingame_reactions_sheet.png)
- **06 Audits & Performance JSONs:** `theodoric_renaissance_{audit,gltf_validate}.json`, `theodoric_renaissance_lod1_{audit,gltf_validate}.json`, `prohibicia_capone_renaissance_{audit,gltf_validate}.json`, `prohibicia_capone_renaissance_lod1_{audit,gltf_validate}.json`, `godot_opengl3_perf_report.json`

### Editable Source Files & Godot Integration
- **Editable Blender Projects:**
  - `assets/characters_renaissance/src/theodoric_renaissance.blend`
  - `assets/characters_renaissance/src/capone_renaissance.blend`
- **Procedural / Artist-Authored Pipeline (`tools/character_renaissance/`):**
  - `sculpt_core.py`, `texture_painter.py`, `build_theodoric.py`, `build_capone.py`, `animate_and_export.py`, `render_directions.py`, `render_review_package.py`, `compose_boards.py`
- **Exported GLBs & Textures:**
  - `assets/characters_renaissance/models/*.glb` (LOD0 + LOD1 for both characters)
  - `assets/characters_renaissance/textures/{theodoric,capone}/*.png` (Albedo, Normal, Roughness, Baked AO, Zone Masks, Eye, Lantern Emission)
- **Godot Runtime Files (Non-Destructive Opt-In):**
  - `shaders/character_renaissance_3d.gdshader`
  - `scripts/battle/character_renaissance_rig.gd`
  - `scripts/battle_table_3d.gd` (`use_character_renaissance_prototypes: bool = false`, defaults **off** so production 2.5D pipeline is untouched)
  - `scenes/experimental/character_renaissance_showcase.tscn` + `scripts/experimental/character_renaissance_showcase.gd`

---

## 5. How to Test Non-Destructively

1. **Standalone 3D Inspection & Animation Preview Scene:**
   Open or run `res://scenes/experimental/character_renaissance_showcase.tscn` in Godot `4.7.2.stable` to inspect both models side-by-side, switch lighting/LODs, and trigger all 6 animation clips interactively.
2. **In-Game Battle Table Opt-In (Zero Production Disruption):**
   Launch Godot with environment variable `LIALO_CHARACTER_RENAISSANCE=1` (checked by `CharacterRenaissanceRig.is_enabled()`), or toggle `use_character_renaissance_prototypes = true` on `BattleTable3D`. Default gameplay keeps existing `2.5D` rigs untouched until owner review approves rollout.
