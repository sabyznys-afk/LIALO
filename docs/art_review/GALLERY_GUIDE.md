# LIALO Art Review Gallery Guide

## 1. Fair Comparison Standards

- **Consistent Framing:** Every version is presented on identical `512×512` (suits), `900×440` (character sheets), or `1024px`-wide (maps) frames so proportions, contrast, and silhouettes can be compared honestly.
- **Realistic Scale Verification:** Card suits are evaluated not only at `512px`, but also in `128px HUD`, `64px Card`, and `32px Corner` strips (`*_scale_strip.png`) to test gameplay readability at actual battle-table viewing distance.
- **Anti-AI & Linework Preservation:** All human-artist processing in `tools/human_art_ingest.py` uses **deterministic Pillow + NumPy filters only** (`GaussianBlur` + `MaxFilter` illumination reflectance normalization and `#120D08` ink mapping). **Zero AI redraws or hallucinated details were used.**

## 2. File Privacy & Attribution Policy

- Untouched original photos/scans stay outside Git in `assets_raw_human/` (listed in `.gitignore`).
- Public GitHub images are compressed/resized review exports (`docs/art_review/assets/`).
- Attribution uses neutral `"Human Artist (Contributor)"` metadata fields without inventing personal names or external licensing terms.

## 3. Approval Workflow

Each review page ends with an **Owner Decision** block (`KEEP CURRENT` / `APPROVE CLEANED INK` / `APPROVE COLOR WASH` / `APPROVE GILT ALT` / `REQUEST ARTIST REVISION`). After approval, a follow-up PR copies the approved candidate into `assets/` and runs Godot `--import` + multi-resolution screenshot QA.
