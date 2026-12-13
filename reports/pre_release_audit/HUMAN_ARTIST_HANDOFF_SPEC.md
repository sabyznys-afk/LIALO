# Phase C — Human Artist Handoff Specification (`LIALO`)

**Target Aesthetic:** Central European Woodcut Renaissance — carved ink contours (`#120D08`), muted hand-tinted washes, warm aged rag parchment (`#F0E4CB`), candlelit `2700K–3200K` tavern atmosphere.  
**Note for the Artist:** You do **not** need to open or understand Godot. Deliver clean layered `.ora` / `.psd` / `.kra` masters + flat transparent `.png` exports following the specs below; Gemini handles technical cleanup, palette harmonization, and Godot import.

---

## 1. Asset Specifications by Category

| Asset Type | Exact Export Size (px) | Format & Alpha | Layer Structure (Top to Bottom) | Line Weight & Style Notes |
| :--- | :---: | :--- | :--- | :--- |
| **2.5D Character Rig** | **`768 × 1024`** | PNG RGBA (transparent bg) + layered `.kra`/`.ora`/`.psd` | 1. `L3_prop` (held lantern/weapon/scroll)<br>2. `L2_head` (head + hat/crown/hair, slight neck overlap)<br>3. `L1_torso` (shoulders, robe/coat, waist-up)<br>4. `glow` *(optional)* (soft additive light mask only) | Outer contour `2–3 px` `#120D08`; interior hatching `1 px`. **CRITICAL:** Taper lower torso cleanly into shadow/alpha at bottom — **NO horizontal desk/table edge or props cut off at `y > 880`**. |
| **Character Portrait / Codex** | `768 × 1024` or `512 × 512` | PNG RGBA | Same character bust without prop overlap | Keep eyes, brows, and distinctive silhouette unmistakable at 25% scale. |
| **Suit & Power Cards** | **`540 × 810`** | PNG RGBA | `frame_border`, `illustration_center`, `parchment_bg` | Leave nameplate banner & cost hex uncluttered if reusing LIALO's card frame; match `#F0E4CB` rag paper tone. |
| **Relics, Swords & Shop Icons** | **`512 × 512`** | PNG RGBA | Single centered object with `~36 px` margin | Engraved ink + hammered brass/steel wash. Avoid glossy 3D plastic shading or neon outlines. |
| **Campaign World/Era Maps** | **`1376 × 768`** (or `2752 × 1536` 2× master) | PNG RGB (opaque parchment) | `landmarks_ink`, `coastlines_rivers_hatching`, `watercolor_wash`, `parchment_base` | Keep city pin zones readable; avoid huge empty flat parchment voids; no AI/faux Latin gibberish labels. |
| **Comic Panels** | **`1024 × 1280`** | PNG RGBA per layer | `pN_L3_fg` (foreground frame), `pN_L1_mid` (character/action), `pN_L0_bg` (environment), `pN_emissive` *(optional)* | Leave bottom `18%` and top `14%` relatively calm for speech balloons & narration plaques. |
| **Environmental Props / Decals** | `512 × 512` or `1024 × 1024` | PNG RGBA | Single object, neutral front/top lighting | Match warm tavern wood `#17110C` and antique brass `#D6A84C`. |

---

## 2. Color & Line Rules (Quick Reference)
- **Ink Contours:** `#120D08` (never pure digital `#000000` vector smoothness; keep natural nib/brush tooth).
- **Parchment Lights:** `#F0E4CB` / `#FFF0D1` (never sterile pure `#FFFFFF` highlights on paper or cloth).
- **Dark Walnut Framing:** `#17110C` / `#0F0B08`.
- **Antique Gold / Brass:** `#D6A84C` / `#FFE076`.
- **Proportions & Anatomy:** Grounded `7–7.5` head heroic-historical proportions; natural asymmetry (never mirrored passport-photo faces); clean 5-finger hands; real historical costume construction.

---

## 3. Accepted Formats & Naming Conventions
- **Traditional Paper Scans / Photos:** Scan at **300–600 DPI** (lossless `.tiff` or `.png`), flat even lighting, no harsh phone shadows, keep paper margin intact so Gemini can perspective-crop cleanly.
- **Digital Drawings:** `.kra`, `.ora`, `.psd` (unflattened layers) **plus** exported `PNG` per layer.
- **File Naming:**
  - Characters: `<era>_<char_id>_<layer>.png` (e.g., `exp_zdislava_L1_torso.png`, `exp_zdislava_L2_head.png`, `exp_zdislava_L3_prop.png`)
  - Maps: `region_<era_id>_master.ora` / `region_<era_id>.png`
  - Relics / Icons: `REL_<ID>.png` / `shop_<id>.png`
  - Comics: `<COMIC_ID>_p<N>_<layer>.png`
