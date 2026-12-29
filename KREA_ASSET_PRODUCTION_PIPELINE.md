# LIALO — Krea Asset Production Pipeline (Milestone 2, Stage B)

**Tooling Confirmed Active:**  
- **Krea Pro Browser Session:** Signed in (`Individual Pro`, **15,198 credits remaining** / 20,000 monthly, renews Jan 14).  
- **Krea 3D (`https://www.krea.ai/3d`):** Image-to-3D & Text-to-3D across 13 models (`TRELLIS 2`, `Hunyuan3D 3.6`, `Hunyuan3D 3.1 Rapid/Pro`, `Rodin V2.5 / Fast`, etc.) with verified **`.glb` textured mesh download**.  
- **Krea Image (`https://www.krea.ai/image`):** 53 image models (`Krea 3`, `Flux 3.1`, `Nano Banana`, etc.) for concept sheets and texture references.  
- **Local Blender Normalizer:** `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` + [`tools/normalize_krea_character_bust.py`](tools/normalize_krea_character_bust.py).

---

## 1. End-to-End Krea-3D Character Production Workflow

1. **Historical & Lore Brief:** Anchor attire, headgear, materials, and silhouette to canonical campaign lore (`docs/story/LIALO_LORE_CANON.md` & `CAMPAIGN_CONTENT_MASTERPLAN.md`).
2. **Generate in Krea 3D (`krea.ai/3d`):**
   - Model priority: **TRELLIS 2** (proven on `prv_*` & `rim_*`) or **Hunyuan3D 3.6** / **Hunyuan3D 3.1 Rapid** / **Rodin V2.5 Fast**.
   - Mode: **Text to 3D** (Textured Mesh) or Image-to-3D when iterating from a concept sheet.
   - Standard Prompt Suffix:  
     *"Stylized Central European woodcut-and-gouache historical tabletop bust, waist-up portrait sculpture, facing straight forward, matte hand-painted textures, grounded proportions, warm candlelight palette, no base pedestal, no floating parts, no text, no logos, no neon."*
3. **Download Raw `.glb`:** Save into untracked `art_src/krea_m2_raw/<char_id>.glb` (raw Krea downloads are NOT committed).
4. **Normalize via Blender 5.3:**
   ```powershell
   & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background `
     --python "D:\downpour-godot-wt-expansion\tools\normalize_krea_character_bust.py" -- `
     --in "art_src\krea_m2_raw\<char_id>.glb" `
     --out "assets\models\opponents\<char_id>.glb" `
     --preview "scratch\m2_previews\<char_id>.png" `
     --height 0.88 --max-tris 18000 --max-tex 1024 --rot-z 0
   ```
5. **Preview Gate (`read_file` on `640×640` preview PNG):** Verify facing direction (dead-front toward Godot `+Z`; adjust `--rot-z 90|180|-90` if rotated), face integrity, period costume fidelity, zero pseudo-text, zero floating fragments, and clean waist cut.
6. **Engine Integration:** Wire `model_glb`, `preserve_pbr_textures: true`, `has_own_boss_regalia` (if crowned/helmeted), and archetype motion profile in `character_rig_3d.gd` + `character_motion_profiles.gd` + `battle_table_3d.gd`.
7. **Live OpenGL 3.3 Inspection Gate:** Capture real in-arena screenshot at `1920×1080` and inspect via `read_file`.

---

## 2. Reusable Asset Acceptance Rubric

- **File Budget:** `1.8–4.5 MB` normalized `.glb`, `<= 20,000` tris, `1–3` embedded `<= 1024px` textures.
- **Materials:** Matte `Roughness >= 0.74`, `Metallic <= 0.22` (no glossy plastic read under `2700K–3200K` candlelight).
- **Hierarchy:** `TorsoPivot` at `(0, 0, 0)` → `HeadPivot`, `ArmLPivot`, `ArmRPivot`.
- **Anti-AI Gate:** Zero pseudo-text, zero distorted hands/eyes, zero fantasy neon glow, zero pedestal blocks, zero desk-wing artifacts.
- **Provenance:** Track exact Krea model & generation status inside [`CHARACTER_MODEL_PRODUCTION_TRACKER.md`](CHARACTER_MODEL_PRODUCTION_TRACKER.md). Never mark a procedural placeholder as Krea-generated.
