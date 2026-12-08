"""LIALO local art generator: free, runs on this PC's GPU through a local ComfyUI server.

Same presets, identity specs, output folders, validation and manifest as lialo_art.py (cloud).

  python tools/art_generation/lialo_local.py generate --kind portrait --character rim_caesar --name caesar_portrait
  python tools/art_generation/lialo_local.py generate --kind comic_panel --character theodoric --prompt "..." --name x --count 3
  python tools/art_generation/lialo_local.py generate --kind prop --prompt "brass candle lantern" --name lantern
  python tools/art_generation/lialo_local.py status

Start the server first: C:\\LialoAI\\start_server.bat (listens on 127.0.0.1:8188).
References (identity spec refs + --ref) steer the image through IP-Adapter; --init uses one image as img2img start.
"""
import argparse
import json
import random
import sys
import time
import uuid
from pathlib import Path
from urllib import request, parse

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lialo_art as cloud  # noqa: E402  shared config, paths, validation

SERVER = "http://127.0.0.1:8188"
LOCAL = cloud.CONFIG["local"]
SIZES = {"1:1": (1024, 1024), "3:4": (896, 1152), "4:5": (896, 1120), "2:3": (832, 1216), "16:9": (1344, 768)}


def api(path, data=None, raw=False):
    req = request.Request(SERVER + path, data=data)
    if data is not None and not raw:
        req.add_header("Content-Type", "application/json")
    with request.urlopen(req, timeout=600) as r:
        body = r.read()
    return body if raw else json.loads(body)


def upload(path):
    boundary = uuid.uuid4().hex
    name = "lialo_%s_%s" % (cloud.sha(path), Path(path).name)
    body = (("--%s\r\nContent-Disposition: form-data; name=\"image\"; filename=\"%s\"\r\nContent-Type: image/png\r\n\r\n"
             % (boundary, name)).encode() + Path(path).read_bytes() +
            ("\r\n--%s\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--%s--\r\n" % (boundary, boundary)).encode())
    req = request.Request(SERVER + "/upload/image", data=body)
    req.add_header("Content-Type", "multipart/form-data; boundary=" + boundary)
    with request.urlopen(req, timeout=120) as r:
        return json.loads(r.read())["name"]


def workflow(prompt, negative, size, seed, refs, ref_weight, init, denoise):
    w, h = size
    g = {
        "ckpt": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": LOCAL["checkpoint"]}},
        "pos": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["ckpt", 1], "text": prompt}},
        "neg": {"class_type": "CLIPTextEncode", "inputs": {"clip": ["ckpt", 1], "text": negative}},
        "dec": {"class_type": "VAEDecode", "inputs": {"samples": ["ks", 0], "vae": ["ckpt", 2]}},
        "save": {"class_type": "SaveImage", "inputs": {"images": ["dec", 0], "filename_prefix": "lialo"}},
    }
    model = ["ckpt", 0]
    if refs:
        g["ipm"] = {"class_type": "IPAdapterModelLoader", "inputs": {"ipadapter_file": LOCAL["ipadapter"]}}
        g["cv"] = {"class_type": "CLIPVisionLoader", "inputs": {"clip_name": LOCAL["clip_vision"]}}
        for i, ref in enumerate(refs):
            g["ref%d" % i] = {"class_type": "LoadImage", "inputs": {"image": ref}}
        img = ["ref0", 0]
        for i in range(1, len(refs)):
            g["batch%d" % i] = {"class_type": "ImageBatch", "inputs": {"image1": img, "image2": ["ref%d" % i, 0]}}
            img = ["batch%d" % i, 0]
        g["ipa"] = {"class_type": "IPAdapterAdvanced", "inputs": {
            "model": model, "ipadapter": ["ipm", 0], "image": img, "clip_vision": ["cv", 0],
            "weight": ref_weight, "weight_type": "style and composition" if not init else "linear",
            "combine_embeds": "average", "start_at": 0.0, "end_at": 0.9, "embeds_scaling": "V only"}}
        model = ["ipa", 0]
    if init:
        g["init"] = {"class_type": "LoadImage", "inputs": {"image": init}}
        g["scale"] = {"class_type": "ImageScale", "inputs": {"image": ["init", 0], "upscale_method": "lanczos",
                                                             "width": w, "height": h, "crop": "center"}}
        g["enc"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["scale", 0], "vae": ["ckpt", 2]}}
        latent = ["enc", 0]
    else:
        g["lat"] = {"class_type": "EmptyLatentImage", "inputs": {"width": w, "height": h, "batch_size": 1}}
        latent = ["lat", 0]
        denoise = 1.0
    g["ks"] = {"class_type": "KSampler", "inputs": {
        "model": model, "positive": ["pos", 0], "negative": ["neg", 0], "latent_image": latent, "seed": seed,
        "steps": LOCAL["steps"], "cfg": LOCAL["cfg"], "sampler_name": LOCAL["sampler"],
        "scheduler": LOCAL["scheduler"], "denoise": denoise}}
    return g


def run(graph):
    pid = api("/prompt", json.dumps({"prompt": graph, "client_id": "lialo"}).encode())["prompt_id"]
    t0 = time.time()
    while True:
        hist = api("/history/" + pid)
        if pid in hist:
            entry = hist[pid]
            if entry.get("status", {}).get("status_str") == "error":
                raise RuntimeError(json.dumps(entry["status"])[:800])
            img = entry["outputs"]["save"]["images"][0]
            q = parse.urlencode({"filename": img["filename"], "subfolder": img["subfolder"], "type": img["type"]})
            return pid, api("/view?" + q, raw=True), time.time() - t0
        if time.time() - t0 > 900:
            raise TimeoutError(pid)
        time.sleep(1.0)


def remove_background(path):
    from rembg import remove, new_session
    from PIL import Image
    with Image.open(path) as im:
        out = remove(im.convert("RGB"), session=new_session(LOCAL["rembg_model"]), alpha_matting=False)
    out.save(path, "PNG")


def finish_size(path, min_side):
    from PIL import Image
    with Image.open(path) as im:
        w, h = im.size
        if min(w, h) < min_side:
            s = min_side / min(w, h)
            im.convert("RGBA" if im.mode == "RGBA" else "RGB").resize((round(w * s), round(h * s)), Image.LANCZOS).save(path, "PNG")


def generate(a):
    cfg = cloud.CONFIG
    if a.kind not in cfg["presets"]:
        sys.exit("unknown kind; choose: " + ", ".join(cfg["presets"]))
    preset = cfg["presets"][a.kind]
    character, refs = None, [Path(r) for r in a.ref]
    if a.character:
        character = json.loads((cloud.HERE / "characters" / (a.character + ".json")).read_text(encoding="utf-8"))
        refs = [cloud.ROOT / r for r in character.get("refs", [])] + refs
    for r in refs + ([Path(a.init)] if a.init else []):
        if not Path(r).is_file():
            sys.exit("reference not found: %s" % r)
    style = cfg["style"]
    subject = a.prompt or ""
    if character:
        subject = character.get("sd_prompt", character["identity"]) + ". " + subject
    prompt = ", ".join(x for x in [preset.get("sd_prompt", preset["prompt"]), subject, style["sd_base"]] if x)
    negative = style["sd_negative"] + (", " + preset["sd_negative"] if preset.get("sd_negative") else "")
    size = SIZES[a.aspect or preset["aspect"]]
    try:
        api("/system_stats")
    except Exception:
        sys.exit("local server not running: start C:\\LialoAI\\start_server.bat")
    up = [upload(r) for r in refs]
    init = upload(a.init) if a.init else None
    for n in range(a.count):
        seed = a.seed + n if a.seed is not None else random.randrange(2**31)
        graph = workflow(prompt, negative, size, seed, up, a.ref_weight, init, a.denoise)
        pid, data, secs = run(graph)
        out = cloud.next_path(a.kind, a.name)
        out.write_bytes(data)
        if preset.get("transparent"):
            remove_background(out)
        finish_size(out, preset.get("min_side", 768))
        check = cloud.validate(out, a.kind)
        meta = {"asset_id": out.stem, "file": str(out.relative_to(cloud.ROOT)).replace("\\", "/"), "time": cloud.now(),
                "provider": "local ComfyUI %s" % SERVER, "model": LOCAL["checkpoint"],
                "ip_adapter": LOCAL["ipadapter"] if refs else None, "kind": a.kind, "character": a.character,
                "user_prompt": a.prompt, "full_prompt": prompt, "negative_prompt": negative,
                "settings": {"seed": seed, "size": size, "steps": LOCAL["steps"], "cfg": LOCAL["cfg"],
                             "sampler": LOCAL["sampler"], "scheduler": LOCAL["scheduler"], "ref_weight": a.ref_weight,
                             "init": a.init, "denoise": a.denoise if a.init else 1.0,
                             "background_removal": LOCAL["rembg_model"] if preset.get("transparent") else None},
                "references": [{"path": str(r).replace("\\", "/"), "sha256": cloud.sha(r)} for r in refs],
                "prompt_id": pid, "seconds": round(secs, 1), "cost_usd": 0.0,
                "transparent": bool(preset.get("transparent")), "validation": check, "review": "UNREVIEWED"}
        out.with_suffix(".json").write_text(json.dumps(meta, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        with cloud.MANIFEST.open("a", encoding="utf-8") as m:
            m.write(json.dumps(meta, ensure_ascii=False) + "\n")
        print("saved %s  %dx%d %s  %.0fs  valid=%s %s" % (meta["file"], check["width"], check["height"],
                                                          check["mode"], secs, check["ok"], check["problems"]))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="cmd", required=True)
    g = s.add_parser("generate")
    g.add_argument("--kind", required=True)
    g.add_argument("--name", required=True)
    g.add_argument("--prompt", default="")
    g.add_argument("--character")
    g.add_argument("--ref", action="append", default=[])
    g.add_argument("--ref-weight", type=float, default=0.6)
    g.add_argument("--init", help="img2img start image")
    g.add_argument("--denoise", type=float, default=0.6)
    g.add_argument("--aspect", choices=list(SIZES))
    g.add_argument("--seed", type=int)
    g.add_argument("--count", type=int, default=1)
    s.add_parser("status")
    a = p.parse_args()
    if a.cmd == "status":
        print(json.dumps(api("/system_stats")["devices"][0], indent=1))
    else:
        cloud.MANIFEST.parent.mkdir(parents=True, exist_ok=True)
        generate(a)


if __name__ == "__main__":
    main()
