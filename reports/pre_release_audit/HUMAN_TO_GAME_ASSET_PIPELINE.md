# Phase C — Human-to-Game Asset Pipeline (`LIALO`)

**Core Rule:** The human artist remains the author of the illustration. AI and scripts assist strictly with **technical preparation** (perspective crop, paper cleanup, alpha matting, palette matching, slicing), never inventing extra fingers, pseudo-text, or costume parts.

---

## 1. Proposed Directory Structure
```text
D:\downpour-godot\
├── assets_raw_human\                # Untouched artist originals (git-LFS or local archive; NEVER overwritten)
│   ├── characters\<char_id>\
│   ├── maps\
│   ├── relics_shop\
│   └── comics\<comic_id>\
├── assets_master_editable\          # Layered .kra / .ora / .psd working masters + provenance JSON
│   └── <asset_id>\master.ora + provenance.json
└── assets\                          # Production Godot runtime assets (PNG/WebP imported by Godot)
```

---

## 2. Repeatable 13-Stage Pipeline (Select Only Stages Needed Per Asset Type)

| Stage | Operation | Paper Scan / Photo | Digital Layered (`.kra`/`.ora`/`.psd`) | Tooling |
| :---: | :--- | :---: | :---: | :--- |
| **1** | **Original Source Preservation** (immutable copy + SHA-256 log) | **Required** | **Required** | Python (`provenance.json`) |
| **2** | **Crop & Perspective Correction** (dewarp paper edges) | **Required** | Skip | OpenCV / Krita |
| **3** | **Background Removal & Alpha Matting** (paper -> transparent alpha) | **Required** (chars/cards/icons) | Export transparent PNG | Pillow / Krita / optional Colab `rembg` |
| **4** | **Paper Noise Cleanup** (suppress scanner speckle, keep tooth) | **Required** | Skip | Krita / Pillow median-levels |
| **5** | **Broken Line Restoration** (reconnect scan-dropout contours only) | Selective | Skip | Krita manual touch-up |
| **6** | **Transparent-Background Export** (`RGBA`, premultiplied-safe) | **Required** | **Required** | Krita / Pillow |
| **7** | **Layer Separation** (`L1_torso`, `L2_head`, `L3_prop`, `glow`) | Characters / Comics | Already layered | Krita `.ora` export |
| **8** | **Controlled Color Correction** (warm `#FFF0D1` paper white point) | **Required** | Light check | `tools/v050_character_harmonize.py` (calibrated) |
| **9** | **Palette Harmonization** (match era mean luminance `~0.24–0.27`, sat `~0.32`) | Chars / Icons | Chars / Icons | Pillow / NumPy |
| **10** | **Resolution & Padding Prep** (`768×1024`, `540×810`, `512×512`, `1376×768`) | **Required** | **Required** | Pillow (`LANCZOS`) |
| **11** | **Godot Import Config** (`.import` WebP `q=0.88` or lossless UI PNG) | **Required** | **Required** | `Godot --headless --import` |
| **12** | **Contact-Sheet & In-Game OpenGL QA** (768p + 1080p capture) | **Required** | **Required** | `capture_v050_art_renaissance.gd` |
| **13** | **Owner Approval** (before/after comparison sign-off) | **Required** | **Required** | Human Review |

---

## 3. Worked Example: Replacing `exp_zdislava` (Paper/Digital Drawing -> 2.5D Rig)
1. **Receive:** Artist submits `exp_zdislava_scan_600dpi.png` (ink + watercolor on paper) or `exp_zdislava.kra` (`L1_torso`, `L2_head`, `L3_prop`).
2. **Preserve:** Copy untouched file to `assets_raw_human/characters/exp_zdislava/` and log timestamp/author in `provenance.json`.
3. **Separate & Clean (Krita + Python):** Extract head, torso, and prayer/relic prop into `768×1024 RGBA` layers; taper lower cloak alpha smoothly below `y=860` so there is no desk-slab collision with the 3D battle table.
4. **Harmonize:** Apply conservative `#FFF0D1` paper-tone match (`mean_lum ~0.24`, `sat ~0.33`) preserving original ink line weight and facial likeness.
5. **Import & Verify:** Place layers in `assets/characters/25d_multi/exp_zdislava/`, run `Godot --headless --import`, capture OpenGL 3.3 battle-table view at `1366×768` and `1920×1080`, and verify idle sway/blink in `CharacterPresenter`.
