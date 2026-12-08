---
name: image-generation-and-asset-production
description: Executes LIALO's disciplined asset production pipeline from controlled image briefs and multi-candidate generation through alpha/text repair, export formatting, provenance logging, and contact-sheet review.
---

# Image Generation & Asset Production

## When to Use
- Producing new or revised illustrations, card faces, backdrops, UI ornaments, or comic panels via `image-generator` or Python Pillow/Blender tooling in `tools/`.

## When NOT to Use
- Conceptual style audits without asset creation (`art-direction-and-anti-ai-authenticity`) or GDScript wiring.

## LIALO Context & Key Files
- Existing Python asset pipelines: `tools/build_v042_bespoke_25d.py`, `tools/generate_character_woodcut_assets.py`, `tools/remaster_cards_woodcut.py`, `tools/build_detailed_relics_and_cards.py`
- Canvas standards: Cards `540×810` RGBA; 2.5D layers `768×1024` RGBA; Maps/Lobby `1376×768` RGB

## Workflow
1. **Lock Purpose & References First:** Check `ART_DIRECTION_MASTER.md`, approved Gold Standard references, and target canvas size/pivot before prompting or painting.
2. **Generate Multiple Candidates:** Never ship the first raw generation; generate variations targeting woodcut silhouette and clean hatch planes (not a woodcut filter slapped onto generic painting).
3. **Human-Style Defect Repair:** Inspect candidate PNGs full-resolution via `read_file`; paint out/clean any AI pseudo-text, asymmetric corners, anatomical errors, or stray alpha pixels (`tools/` post-processing or image editing).
4. **Enforce Spec Dimensions & Clean Alpha:** Verify target pixel dimensions, smooth alpha edges (`0.0` at `(0,0)` outer corners for cutouts), and crisp corner symmetry (`540×810` cards).
5. **Distinguish Pipeline States:** Log provenance (prompt/brief, generator/script, manual edits, commercial usage clearance, target `assets/...` path) and explicitly separate *Concept* -> *Approved* -> *Integrated in Godot*.

## Decision Criteria & Quality Checklist
- [ ] Passed 10-point `anti-ai-quality-checklist.md`.
- [ ] Exact resolution & alpha verified (`ai_studio_inspect.py assets`).
- [ ] No unedited AI raw output promoted directly to `assets/`.

## Verification & Expected Output
- Assemble a side-by-side contact sheet + in-game OpenGL render inspectable via `read_file`; update `V050_ASSET_REGISTER.md` provenance when active.
