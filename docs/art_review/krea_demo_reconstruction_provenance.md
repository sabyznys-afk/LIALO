# LIALO — Demo Reconstruction Asset Provenance Record

Honest record of every asset generated, reused, refined, or rejected during the **Premium Demo Reconstruction** on branch `feat/ch1-bw-motion-comics` (starting commit `abccc7681e92212affae5be65fb5f86d892862f3`).

**Rule:** No Blender-procedural asset is ever labeled as Krea-generated. Only assets actually generated, downloaded, processed, and verified from Krea are recorded under Krea below.

---

## 1. Krea 3D Generated Assets (Native Browser Workflow)

- **Account Usage:** Starting balance `16,905 credits available` (15% used of 20,000/month) → Ending balance `15,738 credits available` (21% used).
- **Total Credits Spent:** `1,167 credits` (~`389 credits` per Hunyuan3D 3.1 Pro Text-to-3D + PBR generation).
- **Tool & Mode:** `https://www.krea.ai/3d` — **Hunyuan3D 3.1 Pro**, **Text to 3D**, **PBR ON**.
- **Post-Processing:** `tools/build_prehistoric_opponents.py` (Blender 5.3 headless):
  - Grounded to `Z=0`, centered X/Y, scaled to match seated opponent height (`0.85–0.96 m`).
  - Decimated from ~500k raw faces with **UV-delimited (`delimit={'UV'}`)** collapse to `18,000–20,000` face budgets (eliminates UV-gutter black speckling).
  - Downscaled embedded 4096×4096 PBR maps (albedo, metallic-roughness ORM, normal) to 1024×1024.
  - Clamped unlinked roughness `>= 0.76` and metallic `<= 0.18` for natural candlelight hide/fur/skin response.
  - Wrapped in LIALO pivot rig (`TorsoPivot`, `HeadPivot`, `ArmLPivot`, `ArmRPivot`).

| Asset ID | Role | Krea Session URL | Direct GLB Source | Raw Size | Optimized Export Path | Integration Target | Status |
|---|---|---|---|---:|---|---|---|
| `prv_steppe_scout` | Prehistoric Encounter 1 (`PRV_01_STEPPE_THRESHOLD`) | `https://www.krea.ai/3d/01a29450-60f7-7cca-9c25-06e075cc024d` | `https://app-uploads.krea.ai/public/7d6b0f0a-a50d-41cf-80b4-e81ae73938f.glb` | 47,390,512 B | `assets/models/opponents/prv_steppe_scout.glb` (18,000 faces, 3.59 MB) | `BattleTable3D` via `CharacterRig3D` | Visually Verified (`sheet_03` & GPU `battle_prv_1`) |
| `prv_young_spear_bearer` | Prehistoric Encounter 2 (`PRV_02_IVORY_TRIAL`) | `https://www.krea.ai/3d/01a29455-4bdb-744d-81a3-9171ff5b84c6` | `https://app-uploads.krea.ai/public/27be0179-1a48-4a63-8dd9-5b8f283cdc5b.glb` | 46,342,404 B | `assets/models/opponents/prv_young_spear_bearer.glb` (18,000 faces, 3.57 MB) | `BattleTable3D` via `CharacterRig3D` | Visually Verified (`sheet_03` & GPU `battle_prv_2_portrait`) |
| `prv_elder_bone_carver` | Prehistoric Boss (`PRV_03_ELDER_BOSS`) | `https://www.krea.ai/3d/01a29458-ec3f-7995-9f52-550eb61e7c9c` | `https://app-uploads.krea.ai/public/1d6a760d-8226-444d-878c-249c1aee91fb.glb` | 45,414,292 B | `assets/models/opponents/prv_elder_bone_carver.glb` (20,000 faces, 3.48 MB) | `BattleTable3D` via `CharacterRig3D` | Visually Verified (`sheet_03` & GPU `battle_prv_3_portrait`) |

### Exact Krea Prompts

- **`prv_steppe_scout`:**
  > Stylized low-poly 3D game character bust, torso-up upper body from waist up, facing straight forward, neutral arms slightly down at sides holding nothing. Upper Paleolithic prehistoric hunter man from Ukrainian steppe, rugged weathered face, stern brow, short shaggy dark brown hair, light stubble, wearing thick stitched brown animal hide and grey wolf fur cloak over leather tunic, carved bone tooth necklace, simple braided leather headband. Hand-painted stylized textures, muted earthy warm tones, clean game-ready low-poly geometry, zero Egyptian elements, no pedestal, no background.
- **`prv_young_spear_bearer`:**
  > Stylized low-poly 3D game character bust, torso-up upper body from waist up, facing straight forward, neutral arms slightly down at sides. Young lean prehistoric tribal warrior man in his early twenties, distinct youthful sharp face, clean-shaven, reddish-brown hair tied back in a topknot, wearing asymmetric sleeveless tanned buckskin hide tunic with leather cross-strap across chest, carved bone amulet and wooden bead bracelet, small bone-tipped wooden spear strapped diagonally across his back. Hand-painted stylized textures, warm ochre and umber tones, clean game-ready low-poly geometry, no pedestal, no background.
- **`prv_elder_bone_carver`:**
  > Stylized low-poly 3D game character bust, torso-up upper body from waist up, facing straight forward, imposing broad-shouldered silhouette, neutral arms slightly down at sides. Aged Upper Paleolithic tribal elder and shaman boss, deeply weathered wise face, long braided grey-and-white beard with small bone beads, long grey hair under a ceremonial carved mammoth-ivory and small deer-antler headdress, heavy dark fur-lined ceremonial hide mantle with carved ivory chest ornaments and bone-carving tools tucked into leather belt. Hand-painted stylized textures, earthy bone ivory dark fur and muted ochre tones, clean game-ready low-poly geometry, no pedestal, no background.

### Raw Archival Copies
- `art_src/krea_demo_reconstruction/raw_characters/prv_steppe_scout.glb`
- `art_src/krea_demo_reconstruction/raw_characters/prv_young_spear_bearer.glb`
- `art_src/krea_demo_reconstruction/raw_characters/prv_elder_bone_carver.glb`

---

## 2. Pre-Existing Krea Assets Audited (Asset Quality Gate)

| Asset Path | Tool Origin | QA Verdict | Reason / Action |
|---|---|---|---|
| `assets/models/campaigns/pravek_ua/krea_pravek_mammoth_hut.glb` | Pre-existing Krea 3D | **KEPT** | Visually verified in `sheet_02_pravek_buildings.png`; crisp mammoth-bone hut silhouette, coherent muted tones, grounded cleanly. |
| `assets/models/campaigns/rim/krea_rim_olive_tree.glb` | Pre-existing Krea 3D | **REJECTED** | Visually failed `sheet_06_rome_trees.png`: embedded texture atlas (`krea_rim_olive_tree_0.png`) is pitch-black/blotched. Removed from `generate_campaign_asset_packs.py` manifest and replaced with distinct Blender `tree_olive_gnarled.glb` in `regional_env_diorama_25d.gd`. |

---

## 3. Blender 5.3 Procedural Environment Packs (NOT Krea)

All upgraded trees, shrubs, vegetation, rocks, and prehistoric structures listed in `assets/campaigns/asset_quality_manifest.json` (41 tracked entries, 30 unique tree builder functions with zero cross-species reuse across all 6 eras) were generated via **`tools/generate_campaign_asset_packs.py`** in **Blender 5.3 headless**.

Key fixes completed under the Asset Quality Gate:
- **Zero shared tree builders:** Replaced all previous reuse (e.g., Nile Sycamore, Sweet Bay Laurel, Banyan reusing Broad Oak; Linden reusing Birch; Beech reusing Scots Pine; Apple Orchard reusing Olive; Sea Grape reusing Tamarisk) with distinct species geometry functions.
- **Prehistoric trees (`sheet_01_pravek_trees.png`):** Fixed weeping willow hanging curtains to drape vertically (`-Z`) via `add_hanging_curtain()`.
- **Prehistoric buildings (`sheet_02_pravek_buildings.png`):** Fixed `add_cyl()` horizontal rotation offset so ridge poles sit grounded on `prv_hide_long_tent`, `prv_drying_rack_frame`, and `prv_pelts_workshop_awning`.
- **Egyptian trees (`sheet_04_egypt_trees.png`):** Distinct Date Palm, Y-forked Doum Palm with palmate fan leaves, Umbrella Acacia, Nile Sycamore, and pink-bloom Tamarisk.
- **Roman trees (`sheet_06_rome_trees.png`):** Distinct Gnarled Olive, Italian Cypress, Stone Pine, Sweet Bay Laurel, and Mediterranean Fig/Oak.
- **Vegetation & rocks (`sheet_08_veg_and_rocks.png`):** Muted vertex colors converted linearly, zero white clipping.
- **Egyptian & Roman architectural kits (`assets/models/env_kits/egypt/*.glb`, `assets/models/env_kits/rome/*.glb`):** Pre-existing project GLB assets; raw glTF materials appear bright white standalone (`sheet_05`, `sheet_07`) and are darkened/toned at runtime via `regional_env_diorama_25d.gd::_get_woodcut_mat_for_slot()`.

---

## 4. Verification Status

- `tools/verify_asset_diversity_and_manifests.py`: **PASSED (`passed=103 failed=0`)**
- Contact sheets rendered via OpenGL 3.3 (`tools/render_asset_review_sheets.gd`) and visually inspected: all 8/8 (`sheet_01` through `sheet_08`).
- In-game `1600x900` and `1366x768` OpenGL 3.3 GPU captures (`tools/verify_demo_reconstruction.gd`): **PASSED (`passed=40 failed=0`)** and visually inspected across lobby, opening comic, Prehistoric/Egypt/Rome maps, and tavern battles.
