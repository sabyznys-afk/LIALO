#!/usr/bin/env python3
"""Set heavy 3D/terrain/VFX/card PNG .import files from Lossless (mode=0) to VRAM Compressed (mode=2).

Targets 4 GB RAM + GTX 1060 VRAM budgets without touching crisp small UI icons or pixel-precise fonts.
"""

from __future__ import annotations

from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

TARGET_GLOBS = [
    "assets/maps/terrain_*.png.import",
    "assets/maps/globe_woodcut_*.png.import",
    "assets/maps/world_chronicle_map_2d.png.import",
    "assets/maps/chronicle_atlas_papyrus.png.import",
    "assets/textures/regional_env/*.png.import",
    "assets/textures/environments/**/*.png.import",
    "assets/vfx/sword_card/*.png.import",
    "assets/cards/*.png.import",
    "assets/characters/25d_multi/**/*.png.import",
]


def main() -> int:
    seen: set[Path] = set()
    updated = 0
    for pattern in TARGET_GLOBS:
        for imp_path in REPO_ROOT.glob(pattern):
            if imp_path in seen:
                continue
            seen.add(imp_path)
            txt = imp_path.read_text(encoding="utf-8")
            new_txt = txt
            if "compress/mode=0" in new_txt:
                new_txt = new_txt.replace("compress/mode=0", "compress/mode=2")
            if "_normal.png.import" in imp_path.name and "compress/normal_map=0" in new_txt:
                new_txt = new_txt.replace("compress/normal_map=0", "compress/normal_map=1")
            if new_txt != txt:
                imp_path.write_text(new_txt, encoding="utf-8")
                updated += 1
    print(f"VRAM_IMPORT_OPTIMIZED scanned={len(seen)} updated={updated}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
