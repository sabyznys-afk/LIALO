"""v0.5.0 Phase 9: Set high-quality Lossy WebP (q=0.88) on large backdrop/comic/map PNG .import files."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent

TARGET_DIRS = [
    ROOT / "assets" / "story" / "comics",
    ROOT / "assets" / "maps",
    ROOT / "assets" / "textures",
]
TARGET_FILES = [
    ROOT / "assets" / "ui" / "mp_arena_bg.png.import",
]


def update_import(fp: Path) -> bool:
    txt = fp.read_text(encoding="utf-8")
    new_txt = re.sub(r"^compress/mode=\d+", "compress/mode=1", txt, flags=re.MULTILINE)
    new_txt = re.sub(
        r"^compress/lossy_quality=[0-9.]+",
        "compress/lossy_quality=0.88",
        new_txt,
        flags=re.MULTILINE,
    )
    if new_txt != txt:
        fp.write_text(new_txt, encoding="utf-8", newline="\n")
        return True
    return False


def main() -> None:
    files: list[Path] = []
    for d in TARGET_DIRS:
        if d.is_dir():
            files.extend(sorted(d.rglob("*.png.import")))
    for f in TARGET_FILES:
        if f.is_file():
            files.append(f)

    changed = sum(1 for f in files if update_import(f))
    print(f"Updated {changed} / {len(files)} .import files to compress/mode=1 (lossy_quality=0.88)")


if __name__ == "__main__":
    main()
