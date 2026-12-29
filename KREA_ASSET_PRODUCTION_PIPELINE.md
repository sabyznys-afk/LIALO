# LIALO — Krea Asset Production Pipeline (Milestone 2 — Finalized)

**Tooling Active & Verified:**  
- **Krea Pro Browser Session:** Signed in (`Individual Pro`, **`10,883 / 20,000` credits remaining**, renews Jan 14).  
- **Krea 3D (`https://www.krea.ai/3d`):** Text-to-3D / Image-to-3D with direct `.glb` textured PBR downloads.  
- **Local Blender Normalizer:** `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` + [`tools/normalize_krea_character_bust.py`](tools/normalize_krea_character_bust.py).

---

## 1. Key Production Learnings (Milestone 2)

1. **`Hunyuan3D 3.1 Rapid` >> `TRELLIS 2` for LIALO Busts:**
   - **`Hunyuan3D 3.1 Rapid`**: Generates ~50k clean manifold triangles → decimated cleanly to **`20,000` tris (`~1.6–2.3 MB`)** with silky-smooth organic shading and `1` crisp embedded PBR albedo atlas in **~30–45 seconds per bust**. Used on **11 of 12** final M2 busts (upgraded `vikings_astrid_jarl` and `vikings_ulf_berserker` from earlier `TRELLIS 2` outputs).
   - **`TRELLIS 2`**: Generates ~470k raw triangles with split UV seams that create slightly faceted shading and **`~4.5 MB`** files (`vikings_bjorn.glb` kept as it passed live OpenGL inspection cleanly).
2. **Direct CDN `.glb` Extraction (Headless-Safe Download):**
   - Krea's UI `Download GLB` button wraps the model in a client-side `blob:` `.zip` that returns `path: null` in browser automation sandboxes. Reading the direct `https://app-uploads.krea.ai/public/<uuid>.glb` URL from `page.networkRequests()` enables reliable host-side downloading via `Invoke-WebRequest`.
3. **Blender 5.3 Smooth-Normal & Stray-Geometry Fixes:**
   - Always call `customdata_custom_splitnormals_clear()` and `use_smooth=True` so Krea exports shade smoothly under Godot OpenGL 3.3 point lights.
   - Use **`--crop-z-frac 0.24`** instead of `--keep-largest-island` when removing flat floating trays/bases (`prohibicia_capone.glb` dropped cleanly from broken tray geometry to a `1,627.7 KB` 19,999-tri pinstripe bust).
   - Note Blender 6.0 deprecation hygiene: check `if mat.node_tree:` instead of `mat.use_nodes`.
4. **Exposure Calibration for Pale/Alabaster Busts:**
   - Characters with very light albedo (`vikings_astrid_jarl` fair skin, `antika_hypatia` white marble) can wash out under the battle table's strong warm front key light. Apply optional per-character `pbr_albedo_tint` and `pbr_roughness_min` in `CharacterRig3D` (`battle_table_3d.gd`) rather than darkening global lighting for every other bust.

---

## 2. End-to-End Krea-3D Character Production Workflow

1. **Historical & Lore Brief:** Anchor attire, headgear, materials, and silhouette to [`docs/story/LIALO_LORE_CANON.md`](docs/story/LIALO_LORE_CANON.md) & [`CAMPAIGN_CONTENT_MASTERPLAN.md`](CAMPAIGN_CONTENT_MASTERPLAN.md).
2. **Generate in Krea 3D (`krea.ai/3d`):**
   - Preferred model: **`Hunyuan3D 3.1 Rapid`** (Text-to-3D, Textured Mesh).
   - Standard Prompt Suffix: *"Stylized Central European woodcut-and-gouache historical tabletop bust, waist-up portrait sculpture, facing straight forward, matte hand-painted textures, grounded proportions, warm candlelight palette, no base pedestal, no floating parts, no text, no logos, no neon."*
3. **Download Raw `.glb`:** Pull CDN URL into untracked `art_src/krea_m2_raw/<char_id>.glb` (deleted prior to git commit).
4. **Normalize via Blender 5.3:**
   ```powershell
   & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background `
     --python "D:\downpour-godot-wt-expansion\tools\normalize_krea_character_bust.py" -- `
     --in "art_src\krea_m2_raw\<char_id>.glb" `
     --out "assets\models\opponents\<char_id>.glb" `
     --preview "scratch\m2_previews\<char_id>.png" `
     --height 0.92 --max-tris 20000 --max-tex 1024 --rot-z 0
   ```
   *(Add `--crop-z-frac 0.24` only when a flat base/tray must be cleanly trimmed from the bottom.)*
5. **Anti-AI Preview Gate (`read_file`):** Inspect `640×640` render for dead-front `+Z` orientation, clean eyes/face (no paint smudges — `objavy_anne_bonny` v1 rejected & re-rolled!), zero pseudo-text, zero floating fragments, and clean waist cut.
6. **Engine Integration:** Wire `model_glb`, `preserve_pbr_textures: true`, `has_own_boss_regalia`, optional `pbr_albedo_tint`/`pbr_roughness_min` in `scripts/battle/character_rig_3d.gd`, add motion archetype in `scripts/battle/character_motion_profiles.gd`, and register in `scripts/battle_table_3d.gd` (`_resolve_opponent_character_25d_id()` + `era_opp_map`).
7. **Live OpenGL 3.3 Verification Gate:** Capture & inspect real in-arena screenshots via `read_file` before marking **PROD** in [`CHARACTER_MODEL_PRODUCTION_TRACKER.md`](CHARACTER_MODEL_PRODUCTION_TRACKER.md).

---

## 3. Reusable Asset Acceptance Rubric
- **Budget:** `1.6–4.6 MB` normalized `.glb`, `<= 20,000` tris, `1` material, `1–3` embedded `<= 1024px` textures (`1` draw call).
- **Materials:** Matte `Roughness >= 0.74` (up to `0.86` for marble/fair skin), `Metallic <= 0.22`.
- **Hierarchy:** `TorsoPivot` at `(0, 0, 0)` → `HeadPivot`, `ArmLPivot`, `ArmRPivot`.
- **Anti-AI Gate:** Zero pseudo-text, zero distorted hands/eyes, zero neon glow, zero stray trays/floating debris.
