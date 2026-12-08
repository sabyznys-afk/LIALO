"""Krita round-trip for LIALO layered art, using OpenRaster (.ora), which Krita opens and saves natively.

  python tools/art_generation/krita/ora_tool.py rig <character_id>          # 25d_multi rig -> art_src/krita/<id>.ora
  python tools/art_generation/krita/ora_tool.py comic <SCENE> <panel_no>    # comic panel layers -> art_src/krita/<SCENE>_p<n>.ora
  python tools/art_generation/krita/ora_tool.py new <rig|comic|prop> <name> # blank canvas at LIALO size
  python tools/art_generation/krita/ora_tool.py export <file.ora> [--name x]
      # layers -> assets/_generated/krita/<name>_v###/<layer>.png (+ manifest); never touches production files

Edit in Krita, keep the layer names, save as .ora (File > Save As > OpenRaster).
"""
import argparse
import io
import json
import sys
import zipfile
from datetime import datetime, timezone
from pathlib import Path
from xml.etree import ElementTree as ET

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
WORK = ROOT / "art_src" / "krita"
OUT = ROOT / "assets" / "_generated" / "krita"
MANIFEST = ROOT / "assets" / "_generated" / "manifest.jsonl"
SIZES = {"rig": (768, 1024), "comic": (1024, 1280), "prop": (1024, 1024)}
# top -> bottom, as Krita shows them; hidden layers are kept but not shown
RIG_LAYERS = [("L3_prop", True), ("L2_head", True), ("L1_torso", True), ("glow", False)]
COMIC_LAYERS = [("emissive", False), ("L3_fg", True), ("L2_fx", False), ("L1_mid", True), ("L0_bg", True)]
PARCHMENT = (227, 209, 176, 255)


def write_ora(path, size, layers, ref_bg=True):
    """layers: list of (name, PIL RGBA image, visible), top first."""
    path.parent.mkdir(parents=True, exist_ok=True)
    if path.exists():
        sys.exit("exists, not overwriting: %s" % path)
    w, h = size
    stack = ET.Element("image", w=str(w), h=str(h), version="0.0.5")
    root = ET.SubElement(stack, "stack")
    if ref_bg:
        layers = layers + [("_paper_preview_not_exported", Image.new("RGBA", size, PARCHMENT), True)]
    comp = Image.new("RGBA", size, (0, 0, 0, 0))
    with zipfile.ZipFile(path, "w") as z:
        z.writestr("mimetype", "image/openraster", compress_type=zipfile.ZIP_STORED)
        for i, (name, im, vis) in enumerate(layers):
            src = "data/%02d_%s.png" % (i, name)
            buf = io.BytesIO()
            im.convert("RGBA").save(buf, "PNG")
            z.writestr(src, buf.getvalue(), compress_type=zipfile.ZIP_DEFLATED)
            ET.SubElement(root, "layer", name=name, src=src, x="0", y="0", opacity="1.0",
                          visibility="visible" if vis else "hidden")
        for name, im, vis in reversed(layers):
            if vis:
                comp.alpha_composite(im.convert("RGBA"))
        buf = io.BytesIO(); comp.save(buf, "PNG")
        z.writestr("mergedimage.png", buf.getvalue())
        thumb = comp.copy(); thumb.thumbnail((256, 256))
        buf = io.BytesIO(); thumb.save(buf, "PNG")
        z.writestr("Thumbnails/thumbnail.png", buf.getvalue())
        z.writestr("stack.xml", ET.tostring(stack, xml_declaration=True, encoding="UTF-8"))
    print("wrote", path)


def load_layers(folder, names, prefix=""):
    out = []
    for name, vis in names:
        f = folder / (prefix + name + ".png")
        if f.is_file():
            out.append((name, Image.open(f).convert("RGBA"), vis))
    if not out:
        sys.exit("no layers found in %s" % folder)
    return out


def export(ora, name):
    with zipfile.ZipFile(ora) as z:
        stack = ET.fromstring(z.read("stack.xml"))
        w, h = int(stack.get("w")), int(stack.get("h"))
        for i in range(1, 1000):
            dest = OUT / ("%s_v%03d" % (name, i))
            if not dest.exists():
                break
        dest.mkdir(parents=True)
        files = []
        for layer in stack.iter("layer"):
            lname = layer.get("name")
            if lname.startswith("_"):
                continue
            im = Image.open(io.BytesIO(z.read(layer.get("src")))).convert("RGBA")
            full = Image.new("RGBA", (w, h), (0, 0, 0, 0))  # Krita crops layers; restore canvas size
            full.paste(im, (int(float(layer.get("x", 0))), int(float(layer.get("y", 0)))))
            f = dest / (lname + ".png")
            full.save(f, "PNG")
            files.append({"layer": lname, "file": str(f.relative_to(ROOT)).replace("\\", "/"), "size": [w, h]})
    meta = {"time": datetime.now(timezone.utc).isoformat(timespec="seconds"), "kind": "krita_export",
            "source": str(Path(ora).resolve()), "file": str(dest.relative_to(ROOT)).replace("\\", "/"),
            "layers": files, "review": "UNREVIEWED"}
    (dest / "export.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")
    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    with MANIFEST.open("a", encoding="utf-8") as m:
        m.write(json.dumps(meta) + "\n")
    print("exported %d layers %dx%d -> %s" % (len(files), w, h, meta["file"]))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="cmd", required=True)
    s.add_parser("rig").add_argument("id")
    c = s.add_parser("comic"); c.add_argument("scene"); c.add_argument("panel", type=int)
    n = s.add_parser("new"); n.add_argument("kind", choices=SIZES); n.add_argument("name")
    e = s.add_parser("export"); e.add_argument("ora"); e.add_argument("--name")
    a = p.parse_args()
    if a.cmd == "rig":
        src = ROOT / "assets" / "characters" / "25d_multi" / a.id
        write_ora(WORK / (a.id + ".ora"), SIZES["rig"], load_layers(src, RIG_LAYERS))
    elif a.cmd == "comic":
        src = ROOT / "assets" / "story" / "comics" / a.scene
        write_ora(WORK / ("%s_p%d.ora" % (a.scene, a.panel)), SIZES["comic"],
                  load_layers(src, COMIC_LAYERS, "p%d_" % a.panel))
    elif a.cmd == "new":
        names = {"rig": RIG_LAYERS, "comic": COMIC_LAYERS, "prop": [("prop", True)]}[a.kind]
        size = SIZES[a.kind]
        write_ora(WORK / (a.name + ".ora"), size, [(nm, Image.new("RGBA", size, (0, 0, 0, 0)), v) for nm, v in names])
    else:
        export(a.ora, a.name or Path(a.ora).stem)


if __name__ == "__main__":
    main()
