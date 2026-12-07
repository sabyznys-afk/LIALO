"""LIALO cloud art generator (fal.ai).

Usage examples (run from the repo root):
  python tools/art_generation/lialo_art.py generate --kind portrait --character rim_caesar --name caesar_portrait
  python tools/art_generation/lialo_art.py generate --kind comic_panel --character theodoric \
      --prompt "Theodoric steps out of the rain into a candlelit tavern" --name era1_tavern_door
  python tools/art_generation/lialo_art.py generate --kind prop --prompt "brass candle lantern" --name lantern
  python tools/art_generation/lialo_art.py generate ... --dry-run      # no network, no spend
  python tools/art_generation/lialo_art.py budget                       # month-to-date spend

Outputs land in assets/_generated/<kind>/<name>_v###.png (never overwrites), each with a
.json sidecar; every job is appended to assets/_generated/manifest.jsonl.
Credentials: FAL_KEY from the environment or the repo's ignored .env. Never printed.
"""
import argparse
import hashlib
import json
import os
import sys
import time
from datetime import datetime, timezone
from pathlib import Path
from urllib.request import urlopen

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT_ROOT = ROOT / "assets" / "_generated"
MANIFEST = OUT_ROOT / "manifest.jsonl"
LEDGER = HERE / "ledger.jsonl"
CONFIG = json.loads((HERE / "config.json").read_text(encoding="utf-8"))


def now():
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def load_key():
    key = os.environ.get("FAL_KEY")
    env = ROOT / ".env"
    if not key and env.is_file():
        from dotenv import dotenv_values
        key = dotenv_values(env).get("FAL_KEY")
    if not key:
        sys.exit("FAL_KEY missing: add FAL_KEY=... to %s (gitignored) or the environment." % env)
    os.environ["FAL_KEY"] = key.strip()


def month_spend():
    if not LEDGER.is_file():
        return 0.0
    month = now()[:7]
    total = 0.0
    for line in LEDGER.read_text(encoding="utf-8").splitlines():
        row = json.loads(line)
        if row["time"].startswith(month):
            total += row["usd"]
    return total


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()[:16]


def next_path(kind, name):
    folder = OUT_ROOT / kind
    folder.mkdir(parents=True, exist_ok=True)
    for i in range(1, 1000):
        p = folder / ("%s_v%03d.png" % (name, i))
        if not p.exists():
            return p
    raise RuntimeError("too many versions")


def build_prompt(kind, user_prompt, character):
    preset = CONFIG["presets"][kind]
    parts = [CONFIG["style"]["base"], preset["prompt"]]
    if character:
        parts.append("Character identity (keep exactly): " + character["identity"])
        if character.get("refs"):
            parts.append("Match the face, costume, palette and props of the reference images exactly.")
    if user_prompt:
        parts.append("Scene: " + user_prompt)
    parts.append("Avoid: " + CONFIG["style"]["negative"])
    return "\n".join(parts)


def call(endpoint, args, retries=3):
    import fal_client
    last = None
    for attempt in range(retries):
        try:
            handle = fal_client.submit(endpoint, arguments=args)
            print("  submitted %s request_id=%s" % (endpoint, handle.request_id))
            return handle.request_id, handle.get()
        except Exception as e:  # network / provider errors
            last = e
            msg = str(e)
            if any(s in msg for s in ("401", "403", "Unauthorized", "balance", "422")):
                raise
            wait = 5 * (attempt + 1)
            print("  attempt %d failed (%s); retrying in %ds" % (attempt + 1, msg[:120], wait))
            time.sleep(wait)
    raise last


def validate(path, kind):
    from PIL import Image
    spec = CONFIG["presets"][kind]
    with Image.open(path) as im:
        im.load()
        w, h = im.size
        problems = []
        if im.format != "PNG":
            problems.append("format %s != PNG" % im.format)
        if min(w, h) < spec.get("min_side", 768):
            problems.append("too small %dx%d" % (w, h))
        if spec.get("transparent"):
            if im.mode != "RGBA":
                problems.append("no alpha channel")
            else:
                a = im.getchannel("A")
                lo, hi = a.getextrema()
                clear = sum(a.histogram()[:8]) / (w * h)
                if lo > 8 or clear < 0.05:
                    problems.append("background not transparent (%.0f%% clear)" % (clear * 100))
        return {"width": w, "height": h, "mode": im.mode, "ok": not problems, "problems": problems}


def generate(a):
    if a.kind not in CONFIG["presets"]:
        sys.exit("unknown kind; choose: " + ", ".join(CONFIG["presets"]))
    preset = CONFIG["presets"][a.kind]
    character = None
    refs = [Path(r) for r in a.ref]
    if a.character:
        cfile = HERE / "characters" / (a.character + ".json")
        if not cfile.is_file():
            sys.exit("no identity spec %s" % cfile)
        character = json.loads(cfile.read_text(encoding="utf-8"))
        refs = [ROOT / r for r in character.get("refs", [])] + refs
        character["refs"] = [str(r) for r in refs]
    for r in refs:
        if not r.is_file():
            sys.exit("reference not found: %s" % r)
    prompt = build_prompt(a.kind, a.prompt, character)
    endpoint = CONFIG["models"]["edit" if refs else "text"]
    args = {"prompt": prompt, "aspect_ratio": a.aspect or preset["aspect"],
            "resolution": a.resolution or preset.get("resolution", "2K"),
            "num_images": 1, "output_format": "png"}
    if a.seed is not None:
        args["seed"] = a.seed
    cost = CONFIG["cost_usd"][endpoint] * (2 if args["resolution"] == "4K" else 1)
    if preset.get("transparent"):
        cost += CONFIG["cost_usd"][CONFIG["models"]["bg_remove"]]
    spent = month_spend()
    cap = CONFIG["monthly_cap_usd"]
    print("kind=%s endpoint=%s refs=%d est=$%.2f month=$%.2f/%.0f" % (a.kind, endpoint, len(refs), cost, spent, cap))
    if a.dry_run:
        print(json.dumps({**args, "image_urls": [str(r) for r in refs]}, indent=2))
        return
    if spent + cost > cap:
        sys.exit("monthly cap would be exceeded; raise monthly_cap_usd in config.json deliberately")
    load_key()
    import fal_client
    if refs:
        args["image_urls"] = [fal_client.upload_file(str(r)) for r in refs]
    rid, res = call(endpoint, args)
    LEDGER.open("a", encoding="utf-8").write(json.dumps({"time": now(), "endpoint": endpoint, "request_id": rid, "usd": cost}) + "\n")
    url = res["images"][0]["url"]
    steps = [{"endpoint": endpoint, "request_id": rid}]
    if preset.get("transparent"):
        bg = CONFIG["models"]["bg_remove"]
        rid2, res2 = call(bg, {"image_url": url})
        url = res2["image"]["url"]
        steps.append({"endpoint": bg, "request_id": rid2})
    out = next_path(a.kind, a.name)
    raw = urlopen(url, timeout=120).read()
    out.write_bytes(raw)
    from PIL import Image
    with Image.open(out) as im:  # normalise to PNG for Godot
        if im.format != "PNG":
            im.save(out, "PNG")
    check = validate(out, a.kind)
    meta = {"file": str(out.relative_to(ROOT)).replace("\\", "/"), "time": now(), "kind": a.kind,
            "character": a.character, "user_prompt": a.prompt, "full_prompt": prompt,
            "settings": {k: v for k, v in args.items() if k not in ("prompt", "image_urls")},
            "references": [{"path": str(r.relative_to(ROOT) if r.is_relative_to(ROOT) else r).replace("\\", "/"), "sha256": sha(r)} for r in refs],
            "steps": steps, "est_usd": cost, "validation": check, "review": "UNREVIEWED"}
    out.with_suffix(".json").write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    MANIFEST.open("a", encoding="utf-8").write(json.dumps(meta, ensure_ascii=False) + "\n")
    print("saved %s  %dx%d %s  valid=%s %s" % (meta["file"], check["width"], check["height"], check["mode"], check["ok"], check["problems"]))
    if not check["ok"]:
        sys.exit(2)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    g = sub.add_parser("generate")
    g.add_argument("--kind", required=True)
    g.add_argument("--name", required=True, help="snake_case base filename")
    g.add_argument("--prompt", default="")
    g.add_argument("--character", help="identity spec in characters/<id>.json")
    g.add_argument("--ref", action="append", default=[], help="extra reference image (repeatable)")
    g.add_argument("--aspect")
    g.add_argument("--resolution", choices=["1K", "2K", "4K"])
    g.add_argument("--seed", type=int)
    g.add_argument("--dry-run", action="store_true")
    sub.add_parser("budget")
    a = p.parse_args()
    if a.cmd == "budget":
        print("month-to-date $%.2f of $%.0f cap" % (month_spend(), CONFIG["monthly_cap_usd"]))
    else:
        generate(a)


if __name__ == "__main__":
    main()
