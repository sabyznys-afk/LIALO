# LIALO Art Pipeline — Guide

Two routes produce art into the same staging area, `assets/_generated/` (Godot imports it, but no scene uses it until a person reviews and moves a file).

| Route | Tool | Cost | Use it for |
| :--- | :--- | :--- | :--- |
| A. Cloud generation | `tools/art_generation/lialo_art.py` (fal.ai) | ≈ $0.15–0.17 per image, $65/month cap | New portraits, comic panels, props, environments, card art |
| B. Hand painting | Krita + `tools/art_generation/krita/ora_tool.py` | free | Repainting rig layers, cleaning AI output, comic layer fixes |

Blender 5.3 is installed (`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`) for later 3D or Grease Pencil work; no step below needs it.

## A. Cloud generation

```text
python tools/art_generation/lialo_art.py generate --kind portrait --character rim_caesar --name caesar_portrait
python tools/art_generation/lialo_art.py generate --kind comic_panel --character theodoric --prompt "Theodoric steps out of the rain into a candlelit tavern" --name era1_tavern_door
python tools/art_generation/lialo_art.py generate --kind prop --prompt "a brass candle lantern with a horn window" --name brass_lantern
python tools/art_generation/lialo_art.py generate --kind portrait --ref path/to/extra.png --name x --dry-run   # shows the request, spends nothing
python tools/art_generation/lialo_art.py budget
```

- **Kinds** (`config.json → presets`): portrait, fullbody, variation, comic_panel, comic_bg, environment, prop, ui, card_art, card_texture. Each sets the aspect ratio, resolution and minimum size; `prop` and `ui` also run background removal and are checked for transparency.
- **Character consistency:** `characters/<id>.json` holds a written identity and the rig layers used as references. With references the tool uses `fal-ai/nano-banana-pro/edit` (Gemini 3 Pro Image, up to several reference images); without, `fal-ai/nano-banana-pro`. Add `--ref` for extra references (a previous approved panel keeps a scene consistent).
- **Style:** every prompt starts with the LIALO woodcut/parchment rules from `LIALO_ART_DIRECTION_MASTER.md` (`config.json → style`).
- **Output:** `assets/_generated/<kind>/<name>_v###.png` plus a `.json` sidecar (full prompt, model, settings, reference hashes, request IDs, estimated cost, validation, review status). Existing files are never overwritten. Everything is appended to `assets/_generated/manifest.jsonl`.
- **Safety:** retries transient errors 3×, stops on auth/balance errors, refuses a job that would pass `monthly_cap_usd`. Spend is logged in the gitignored `tools/art_generation/ledger.jsonl`.

## B. Krita round trip

```text
python tools/art_generation/krita/ora_tool.py rig exp_ptolemos            # -> art_src/krita/exp_ptolemos.ora
python tools/art_generation/krita/ora_tool.py comic COMIC_ERA2_INTRO 2    # -> art_src/krita/COMIC_ERA2_INTRO_p2.ora
python tools/art_generation/krita/ora_tool.py new prop lantern            # blank 1024x1024
# open the .ora in Krita, paint, keep layer names, File > Save (OpenRaster)
python tools/art_generation/krita/ora_tool.py export art_src/krita/exp_ptolemos.ora --name ptolemos_repaint
```

- Load the palette once: Krita → Settings → Manage Resources → Import → `tools/art_generation/krita/lialo_palette.gpl`.
- Layers that start with `_` (the parchment preview) are not exported. Hidden layers (glow, L2_fx, emissive) are kept and exported.
- Export restores the full canvas size even if Krita cropped a layer, so the PNGs drop into the rig/comic folder layout unchanged.

## Check in Godot, then promote

```text
C:\Users\arnos\Godot\Godot.exe --headless --path . --import
C:\Users\arnos\Godot\Godot.exe --headless --path . -s res://tools/art_generation/verify_import.gd
python tools/art_generation/gallery.py     # assets/_generated/gallery.html
```

Promotion is manual: a person reviews the image, copies it over the production file (git keeps the old one), sets `review` in its sidecar to `APPROVED`, and runs the game capture (`tools/capture_v050_art_renaissance.gd`).
