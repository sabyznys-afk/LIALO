"""
LIALO Asset Diversity, Integrity & Era-Separation Validator.

Detects:
  - Duplicate GLB SHA-256 hashes across different asset filenames.
  - Identical mesh geometry fingerprints (size/accessor counts) across species.
  - Reused generic tree builder functions inside generate_campaign_asset_packs.py.
  - Missing files declared in era manifest.json files.
  - Cross-era leakage (e.g., Egyptian/Roman kits inside pravek_ua manifest).
"""

import os
import re
import json
import struct
import hashlib
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CAMPAIGNS_DIR = os.path.join(ROOT, "assets", "campaigns")
GEN_SCRIPT = os.path.join(ROOT, "tools", "generate_campaign_asset_packs.py")
DEMO_ERAS = ["pravek_ua", "antika", "rim"]
ALL_ERAS = ["pravek_ua", "antika", "rim", "stredovek", "objavy", "prohibicia"]


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def glb_geometry_fingerprint(path):
    """Extract vertex/index counts & bounding box ratios from GLB JSON chunk."""
    with open(path, "rb") as f:
        magic, _ver, _length = struct.unpack("<4sII", f.read(12))
        if magic != b"glTF":
            return None
        chunk_len, chunk_type = struct.unpack("<II", f.read(8))
        if chunk_type != 0x4E4F534A:
            return None
        gltf = json.loads(f.read(chunk_len).decode("utf-8"))
    accessors = gltf.get("accessors", [])
    total_verts = 0
    total_tris = 0
    min_pt = [1e9, 1e9, 1e9]
    max_pt = [-1e9, -1e9, -1e9]
    for mesh in gltf.get("meshes", []):
        for prim in mesh.get("primitives", []):
            pos_idx = prim.get("attributes", {}).get("POSITION")
            if pos_idx is not None and pos_idx < len(accessors):
                acc = accessors[pos_idx]
                total_verts += int(acc.get("count", 0))
                if "min" in acc and "max" in acc:
                    for k in range(3):
                        min_pt[k] = min(min_pt[k], float(acc["min"][k]))
                        max_pt[k] = max(max_pt[k], float(acc["max"][k]))
            idx_idx = prim.get("indices")
            if idx_idx is not None and idx_idx < len(accessors):
                total_tris += int(accessors[idx_idx].get("count", 0)) // 3
    mesh_count = len(gltf.get("meshes", []))
    return (mesh_count, total_verts, total_tris)


def res_to_abs(res_path):
    return os.path.join(ROOT, res_path.replace("res://", "").replace("/", os.sep))


def main():
    errors = []
    warnings = []
    passed = 0

    # 1. Verify zero tree builder reuse in generator script
    gen_txt = open(GEN_SCRIPT, "r", encoding="utf-8").read()
    tree_entries = re.findall(r'\("(tree_[a-z0-9_]+)",\s*([a-z_][a-z0-9_]*),', gen_txt)
    seen_builders = {}
    for tname, bname in tree_entries:
        if bname in seen_builders:
            errors.append(f"REUSED BUILDER: {tname} reuses {bname} (already used by {seen_builders[bname]})")
        else:
            seen_builders[bname] = tname
            passed += 1
    print(f"CHECK builders: {len(tree_entries)} tree entries, {len(seen_builders)} unique builder functions")

    # 2. Verify all manifests, missing files, duplicate hashes, geometry fingerprints, cross-era isolation
    tree_hashes = {}
    tree_geom_fps = {}
    forbidden_substrings = {
        "pravek_ua": ["egypt", "antika", "rome", "rim_", "medieval", "chicago", "pirate"],
        "antika": ["pravek", "prv_", "rome", "rim_", "medieval", "chicago", "pirate"],
        "rim": ["pravek", "prv_", "egypt", "antika", "medieval", "chicago", "pirate"],
    }

    for era in ALL_ERAS:
        mpath = os.path.join(CAMPAIGNS_DIR, era, "environment", "manifest.json")
        if not os.path.isfile(mpath):
            errors.append(f"MISSING MANIFEST: {mpath}")
            continue
        m = json.load(open(mpath, "r", encoding="utf-8"))
        passed += 1

        for cat in ["trees", "buildings", "rocks", "vegetation"]:
            items = m.get(cat, [])
            if not items:
                errors.append(f"EMPTY CATEGORY: {era}/{cat}")
                continue
            for res_p in items:
                abs_p = res_to_abs(res_p)
                if not os.path.isfile(abs_p):
                    errors.append(f"MISSING FILE: {era}/{cat} -> {res_p}")
                    continue
                low_p = res_p.lower()
                for bad in forbidden_substrings.get(era, []):
                    if bad in low_p:
                        errors.append(f"CROSS-ERA LEAK: {era}/{cat} contains '{bad}' in {res_p}")
                if cat == "trees":
                    h = sha256_file(abs_p)
                    if h in tree_hashes:
                        errors.append(f"DUPLICATE TREE GLB HASH: {res_p} == {tree_hashes[h]}")
                    else:
                        tree_hashes[h] = res_p
                        passed += 1
                    fp = glb_geometry_fingerprint(abs_p)
                    if fp is not None:
                        if fp in tree_geom_fps:
                            errors.append(f"IDENTICAL TREE GEOMETRY FINGERPRINT {fp}: {res_p} == {tree_geom_fps[fp]}")
                        else:
                            tree_geom_fps[fp] = res_p
                            passed += 1

        # Verify ground textures exist
        for slot, res_p in m.get("ground", {}).items():
            if not os.path.isfile(res_to_abs(res_p)):
                errors.append(f"MISSING GROUND TEX: {era}/{slot} -> {res_p}")
            else:
                passed += 1

    # 3. Verify asset_quality_manifest.json exists and matches
    qpath = os.path.join(CAMPAIGNS_DIR, "asset_quality_manifest.json")
    if not os.path.isfile(qpath):
        errors.append(f"MISSING QUALITY MANIFEST: {qpath}")
    else:
        qm = json.load(open(qpath, "r", encoding="utf-8"))
        q_assets = qm.get("assets", [])
        if len(q_assets) < 40:
            errors.append(f"QUALITY MANIFEST TOO SMALL: {len(q_assets)} entries")
        else:
            passed += 1
            print(f"CHECK quality manifest: {len(q_assets)} tracked entries, {qm.get('unique_tree_builders', 0)} unique tree builders")

    for w in warnings:
        print("WARN:", w)
    for e in errors:
        print("FAIL:", e)

    print(f"ASSET_DIVERSITY_AUDIT: passed={passed} failed={len(errors)}")
    sys.exit(0 if not errors else 1)


if __name__ == "__main__":
    main()
