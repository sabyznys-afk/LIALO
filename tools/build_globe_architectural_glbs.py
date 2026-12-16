"""Pure-Python deterministic glTF 2.0 (.glb) generator for LIALO 3D Globe landmarks.

Generates 19 richly detailed, multi-material architectural 3D landmarks in
`assets/models/globe_diorama/` with deep flared foundation plinths (`y = -0.60..+0.04`)
so every castle, cathedral, pyramid, temple, and tower sits solidly grounded on
3D globe slopes without any levitation.

Zero external 3D-tool dependencies (uses only stdlib + numpy).
"""

import json
import math
import os
import struct
import numpy as np

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "models", "globe_diorama")


class MeshPart:
    """Accumulates triangulated, flat-or-smooth shaded geometry for one named mesh."""

    def __init__(self, name: str, color=(0.75, 0.72, 0.66, 1.0), rough=0.86, metal=0.02):
        self.name = name
        self.color = color
        self.rough = rough
        self.metal = metal
        self.positions = []
        self.normals = []
        self.uvs = []
        self.indices = []

    def add_tri(self, p0, p1, p2, n_override=None):
        v0 = np.asarray(p0, dtype=np.float32)
        v1 = np.asarray(p1, dtype=np.float32)
        v2 = np.asarray(p2, dtype=np.float32)
        e1 = v1 - v0
        e2 = v2 - v0
        n = np.cross(e1, e2)
        nl = float(np.linalg.norm(n))
        if nl < 1e-8:
            return
        n = (n / nl) if n_override is None else np.asarray(n_override, dtype=np.float32)
        an = np.abs(n)
        base_idx = len(self.positions)
        for v in (v0, v1, v2):
            self.positions.append(v)
            self.normals.append(n)
            if an[2] >= an[0] and an[2] >= an[1]:
                self.uvs.append((float(v[0]) * 0.65 + 0.5, float(v[1]) * 0.65 + 0.5))
            elif an[0] >= an[1] and an[0] >= an[2]:
                self.uvs.append((float(v[2]) * 0.65 + 0.5, float(v[1]) * 0.65 + 0.5))
            else:
                self.uvs.append((float(v[0]) * 0.65 + 0.5, float(v[2]) * 0.65 + 0.5))
        self.indices.extend([base_idx, base_idx + 1, base_idx + 2])

    def add_quad(self, p0, p1, p2, p3):
        # Outward CCW winding: p0 -> p1 -> p2, p0 -> p2 -> p3
        self.add_tri(p0, p1, p2)
        self.add_tri(p0, p2, p3)

    def add_box(self, cx, cy_base, cz, sx, sy, sz, yaw=0.0):
        hx, hz = sx * 0.5, sz * 0.5
        y0, y1 = cy_base, cy_base + sy
        c, s = math.cos(yaw), math.sin(yaw)

        def rot(x, y, z):
            return (cx + x * c - z * s, y, cz + x * s + z * c)

        b0 = rot(-hx, y0, -hz)
        b1 = rot(hx, y0, -hz)
        b2 = rot(hx, y0, hz)
        b3 = rot(-hx, y0, hz)
        t0 = rot(-hx, y1, -hz)
        t1 = rot(hx, y1, -hz)
        t2 = rot(hx, y1, hz)
        t3 = rot(-hx, y1, hz)

        # Front (+Z), Back (-Z), Right (+X), Left (-X), Top (+Y), Bottom (-Y)
        self.add_quad(b3, b2, t2, t3)
        self.add_quad(b1, b0, t0, t1)
        self.add_quad(b2, b1, t1, t2)
        self.add_quad(b0, b3, t3, t0)
        self.add_quad(t3, t2, t1, t0)
        self.add_quad(b0, b1, b2, b3)

    def add_tapered_box(self, cx, cy_base, cz, sx_bot, sz_bot, sx_top, sz_top, sy, yaw=0.0):
        hxb, hzb = sx_bot * 0.5, sz_bot * 0.5
        hxt, hzt = sx_top * 0.5, sz_top * 0.5
        y0, y1 = cy_base, cy_base + sy
        c, s = math.cos(yaw), math.sin(yaw)

        def rot(x, y, z):
            return (cx + x * c - z * s, y, cz + x * s + z * c)

        b0 = rot(-hxb, y0, -hzb)
        b1 = rot(hxb, y0, -hzb)
        b2 = rot(hxb, y0, hzb)
        b3 = rot(-hxb, y0, hzb)
        t0 = rot(-hxt, y1, -hzt)
        t1 = rot(hxt, y1, -hzt)
        t2 = rot(hxt, y1, hzt)
        t3 = rot(-hxt, y1, hzt)

        self.add_quad(b3, b2, t2, t3)
        self.add_quad(b1, b0, t0, t1)
        self.add_quad(b2, b1, t1, t2)
        self.add_quad(b0, b3, t3, t0)
        self.add_quad(t3, t2, t1, t0)
        self.add_quad(b0, b1, b2, b3)

    def add_prism(self, cx, cy_base, cz, r_bot, r_top, height, segs=10, yaw=0.0, sx=1.0, sz=1.0):
        b_ring = []
        t_ring = []
        for i in range(segs):
            a = yaw + i * math.tau / segs
            ca, sa = math.cos(a), math.sin(a)
            b_ring.append((cx + ca * r_bot * sx, cy_base, cz + sa * r_bot * sz))
            t_ring.append((cx + ca * r_top * sx, cy_base + height, cz + sa * r_top * sz))
        cb = (cx, cy_base, cz)
        ct = (cx, cy_base + height, cz)
        for i in range(segs):
            j = (i + 1) % segs
            self.add_quad(b_ring[j], b_ring[i], t_ring[i], t_ring[j])
            self.add_tri(ct, t_ring[j], t_ring[i])
            self.add_tri(cb, b_ring[i], b_ring[j])

    def add_cone(self, cx, cy_base, cz, r_bot, height, segs=10, yaw=0.0, sx=1.0, sz=1.0):
        b_ring = []
        for i in range(segs):
            a = yaw + i * math.tau / segs
            b_ring.append((cx + math.cos(a) * r_bot * sx, cy_base, cz + math.sin(a) * r_bot * sz))
        apex = (cx, cy_base + height, cz)
        cb = (cx, cy_base, cz)
        for i in range(segs):
            j = (i + 1) % segs
            self.add_tri(b_ring[j], b_ring[i], apex)
            self.add_tri(cb, b_ring[i], b_ring[j])

    def add_dome(self, cx, cy_base, cz, radius, height, segs=12, rings=5):
        prev_ring = None
        for r_idx in range(rings + 1):
            phi = (r_idx / rings) * (math.pi * 0.5)
            rad = radius * math.cos(phi)
            yy = cy_base + height * math.sin(phi)
            ring = []
            for i in range(segs):
                a = i * math.tau / segs
                ring.append((cx + math.cos(a) * rad, yy, cz + math.sin(a) * rad))
            if prev_ring is not None:
                for i in range(segs):
                    j = (i + 1) % segs
                    if r_idx < rings:
                        self.add_quad(prev_ring[j], prev_ring[i], ring[i], ring[j])
                    else:
                        self.add_tri(prev_ring[j], prev_ring[i], (cx, cy_base + height, cz))
            prev_ring = ring
        cb = (cx, cy_base, cz)
        for i in range(segs):
            j = (i + 1) % segs
            self.add_tri(cb, (cx + math.cos(i * math.tau / segs) * radius, cy_base, cz + math.sin(i * math.tau / segs) * radius),
                         (cx + math.cos(j * math.tau / segs) * radius, cy_base, cz + math.sin(j * math.tau / segs) * radius))

    def add_gable_roof(self, cx, cy_base, cz, width, height, length, yaw=0.0):
        hx, hz = width * 0.5, length * 0.5
        y0, y1 = cy_base, cy_base + height
        c, s = math.cos(yaw), math.sin(yaw)

        def rot(x, y, z):
            return (cx + x * c - z * s, y, cz + x * s + z * c)

        bl = rot(-hx, y0, -hz)
        br = rot(hx, y0, -hz)
        fr = rot(hx, y0, hz)
        fl = rot(-hx, y0, hz)
        rb = rot(0.0, y1, -hz)
        rf = rot(0.0, y1, hz)

        self.add_quad(fl, fr, rf, rb)  # wait: fix side slopes
        # Clear and do exact sides:
        # Left slope: bl -> fl -> rf -> rb
        # Right slope: fr -> br -> rb -> rf
        # Front gable: fl -> fr -> rf
        # Back gable: br -> bl -> rb
        self.positions = self.positions[:-6]
        self.normals = self.normals[:-6]
        self.uvs = self.uvs[:-6]
        self.indices = self.indices[:-6]

        self.add_quad(bl, fl, rf, rb)
        self.add_quad(fr, br, rb, rf)
        self.add_tri(fl, fr, rf)
        self.add_tri(br, bl, rb)
        self.add_quad(bl, br, fr, fl)

    def add_battlements(self, cx, cy_base, cz, sx, sz, tooth_h=0.055, yaw=0.0):
        c, s = math.cos(yaw), math.sin(yaw)

        def put(lx, lz, w, d, ry):
            wx = cx + lx * c - lz * s
            wz = cz + lx * s + lz * c
            self.add_box(wx, cy_base, wz, w, tooth_h, d, yaw + ry)

        nx = max(2, int(round(sx / 0.14)))
        nz = max(2, int(round(sz / 0.14)))
        tw = sx / (nx * 2.0)
        td = sz / (nz * 2.0)
        for i in range(nx):
            lx = -sx * 0.5 + (i + 0.5) * (sx / nx)
            put(lx, sz * 0.5 - 0.025, tw, 0.045, 0.0)
            put(lx, -sz * 0.5 + 0.025, tw, 0.045, 0.0)
        for j in range(nz):
            lz = -sz * 0.5 + (j + 0.5) * (sz / nz)
            put(-sx * 0.5 + 0.025, lz, 0.045, td, 0.0)
            put(sx * 0.5 - 0.025, lz, 0.045, td, 0.0)


def export_glb(filename: str, parts: list[MeshPart]):
    active_parts = [p for p in parts if len(p.indices) > 0]
    if not active_parts:
        raise RuntimeError(f"No geometry in {filename}")

    bin_chunks = bytearray()
    buffer_views = []
    accessors = []
    meshes = []
    nodes = []
    materials = []

    def append_bytes(raw: bytes) -> tuple[int, int]:
        offset = len(bin_chunks)
        bin_chunks.extend(raw)
        pad = (4 - (len(bin_chunks) % 4)) % 4
        if pad:
            bin_chunks.extend(b"\x00" * pad)
        return offset, len(raw)

    for idx, part in enumerate(active_parts):
        pos_arr = np.asarray(part.positions, dtype=np.float32)
        nrm_arr = np.asarray(part.normals, dtype=np.float32)
        uv_arr = np.asarray(part.uvs, dtype=np.float32)
        idx_arr = np.asarray(part.indices, dtype=np.uint32)

        p_off, p_len = append_bytes(pos_arr.tobytes())
        n_off, n_len = append_bytes(nrm_arr.tobytes())
        u_off, u_len = append_bytes(uv_arr.tobytes())
        i_off, i_len = append_bytes(idx_arr.tobytes())

        bv_p = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": p_off, "byteLength": p_len, "target": 34962})
        bv_n = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": n_off, "byteLength": n_len, "target": 34962})
        bv_u = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": u_off, "byteLength": u_len, "target": 34962})
        bv_i = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": i_off, "byteLength": i_len, "target": 34963})

        p_min = pos_arr.min(axis=0).tolist()
        p_max = pos_arr.max(axis=0).tolist()

        acc_p = len(accessors)
        accessors.append({"bufferView": bv_p, "componentType": 5126, "count": len(pos_arr), "type": "VEC3", "min": p_min, "max": p_max})
        acc_n = len(accessors)
        accessors.append({"bufferView": bv_n, "componentType": 5126, "count": len(nrm_arr), "type": "VEC3"})
        acc_u = len(accessors)
        accessors.append({"bufferView": bv_u, "componentType": 5126, "count": len(uv_arr), "type": "VEC2"})
        acc_i = len(accessors)
        accessors.append({"bufferView": bv_i, "componentType": 5125, "count": len(idx_arr), "type": "SCALAR"})

        materials.append({
            "name": f"mat_{part.name}",
            "pbrMetallicRoughness": {
                "baseColorFactor": list(part.color),
                "metallicFactor": part.metal,
                "roughnessFactor": part.rough,
            },
        })

        meshes.append({
            "name": part.name,
            "primitives": [{
                "attributes": {"POSITION": acc_p, "NORMAL": acc_n, "TEXCOORD_0": acc_u},
                "indices": acc_i,
                "material": idx,
            }],
        })
        nodes.append({"name": part.name, "mesh": idx})

    gltf = {
        "asset": {"version": "2.0", "generator": "LIALO-GlobeArchitect-v2"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(nodes)))}],
        "nodes": nodes,
        "meshes": meshes,
        "materials": materials,
        "bufferViews": buffer_views,
        "accessors": accessors,
        "buffers": [{"byteLength": len(bin_chunks)}],
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    jpad = (4 - (len(json_bytes) % 4)) % 4
    json_bytes += b" " * jpad

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_chunks)
    os.makedirs(OUT_DIR, exist_ok=True)
    out_path = os.path.join(OUT_DIR, filename)
    with open(out_path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total_len))
        f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
        f.write(json_bytes)
        f.write(struct.pack("<II", len(bin_chunks), 0x004E4942))
        f.write(bin_chunks)
    tris = sum(len(p.indices) // 3 for p in active_parts)
    print(f"EXPORTED {filename}: {os.path.getsize(out_path)} bytes, {tris} tris")


def make_plinth(name: str, w: float, d: float, depth: float = 0.62, is_round=False, color=(0.56, 0.52, 0.46, 1.0)) -> MeshPart:
    p = MeshPart(name, color=color, rough=0.90)
    if is_round:
        p.add_prism(0.0, -depth, 0.0, w * 0.62, w * 0.50, depth + 0.04, segs=16)
    else:
        p.add_tapered_box(0.0, -depth, 0.0, w * 1.24, d * 1.24, w, d, depth + 0.04)
    return p


# =============================================================================
# 19 ARCHITECTURAL LANDMARK BUILDERS
# =============================================================================

def build_step_pyramid():
    plinth = make_plinth("Plinth_Foundation_Limestone", 1.32, 1.22, color=(0.88, 0.78, 0.58, 1.0))
    lime = MeshPart("Limestone_StepPyramid", color=(0.92, 0.84, 0.66, 1.0), rough=0.82)
    sand = MeshPart("Sandstone_Enclosure", color=(0.76, 0.58, 0.38, 1.0), rough=0.88)
    gold = MeshPart("Gold_Finial", color=(0.92, 0.72, 0.24, 1.0), rough=0.34, metal=0.82)

    # 6-tier Saqqara step pyramid
    for i in range(6):
        s = 0.96 - i * 0.14
        lime.add_tapered_box(0.0, 0.02 + i * 0.15, 0.0, s, s * 0.88, s - 0.05, (s - 0.05) * 0.88, 0.155)
    # Buttressed enclosure wall & entrance pylon
    for sx_off in (-0.56, 0.56):
        sand.add_box(sx_off, 0.02, 0.0, 0.08, 0.16, 1.08)
    sand.add_box(0.0, 0.02, -0.52, 1.18, 0.16, 0.08)
    sand.add_tapered_box(-0.18, 0.02, 0.52, 0.22, 0.12, 0.16, 0.09, 0.26)
    sand.add_tapered_box(0.18, 0.02, 0.52, 0.22, 0.12, 0.16, 0.09, 0.26)
    lime.add_box(0.0, 0.18, 0.52, 0.20, 0.07, 0.08)
    gold.add_cone(0.0, 0.95, 0.0, 0.09, 0.12, segs=4, yaw=math.pi * 0.25)
    return [plinth, lime, sand, gold]


def build_egypt_pyramid_trio():
    plinth = make_plinth("Plinth_Foundation_Limestone", 1.56, 1.36, color=(0.86, 0.76, 0.56, 1.0))
    lime = MeshPart("Limestone_Pyramids", color=(0.94, 0.86, 0.66, 1.0), rough=0.80)
    sand = MeshPart("Sandstone_Temples", color=(0.78, 0.60, 0.40, 1.0), rough=0.88)
    gold = MeshPart("Gold_Capstones", color=(0.94, 0.74, 0.24, 1.0), rough=0.32, metal=0.84)

    # Khufu (main), Khafre, Menkaure
    for px, pz, base_w, h in [(0.0, -0.10, 0.74, 0.68), (-0.42, 0.24, 0.48, 0.46), (0.44, 0.28, 0.36, 0.34)]:
        # Stepped masonry courses + smooth upper cone
        lime.add_box(px, 0.02, pz, base_w * 1.04, 0.05, base_w * 1.04)
        lime.add_cone(px, 0.07, pz, base_w * 0.68, h, segs=4, yaw=math.pi * 0.25)
        gold.add_cone(px, 0.07 + h * 0.84, pz, base_w * 0.12, h * 0.18, segs=4, yaw=math.pi * 0.25)
    # Mortuary temple + causeway + Sphinx silhouette
    sand.add_box(0.0, 0.02, 0.34, 0.26, 0.12, 0.24)
    sand.add_box(0.0, 0.01, 0.52, 0.12, 0.05, 0.28)
    # Seated Sphinx
    lime.add_box(0.30, 0.02, 0.46, 0.14, 0.10, 0.28)
    lime.add_box(0.30, 0.10, 0.56, 0.11, 0.12, 0.11)
    lime.add_box(0.25, 0.02, 0.62, 0.04, 0.04, 0.12)
    lime.add_box(0.35, 0.02, 0.62, 0.04, 0.04, 0.12)
    # Twin obelisks
    for ox in (-0.14, 0.14):
        gold.add_tapered_box(ox, 0.02, 0.44, 0.045, 0.045, 0.025, 0.025, 0.26)
        gold.add_cone(ox, 0.28, 0.44, 0.022, 0.05, segs=4, yaw=math.pi * 0.25)
    return [plinth, lime, sand, gold]


def build_karnak_temple():
    plinth = make_plinth("Plinth_Foundation_Limestone", 1.38, 1.48, color=(0.86, 0.76, 0.56, 1.0))
    lime = MeshPart("Limestone_Karnak", color=(0.92, 0.82, 0.62, 1.0), rough=0.82)
    sand = MeshPart("Sandstone_Courtyard", color=(0.78, 0.58, 0.38, 1.0), rough=0.88)
    gold = MeshPart("Gold_Obelisks", color=(0.94, 0.74, 0.24, 1.0), rough=0.34, metal=0.82)
    water = MeshPart("Water_SacredLake", color=(0.14, 0.52, 0.62, 1.0), rough=0.26)

    # Outer walls
    sand.add_box(-0.56, 0.02, -0.04, 0.10, 0.24, 1.18)
    sand.add_box(0.56, 0.02, -0.04, 0.10, 0.24, 1.18)
    sand.add_box(0.0, 0.02, -0.60, 1.18, 0.26, 0.12)
    # Monumental front twin pylons
    lime.add_tapered_box(-0.30, 0.02, 0.52, 0.42, 0.20, 0.34, 0.13, 0.46)
    lime.add_tapered_box(0.30, 0.02, 0.52, 0.42, 0.20, 0.34, 0.13, 0.46)
    lime.add_box(0.0, 0.26, 0.52, 0.24, 0.10, 0.12)
    # Twin obelisks
    for ox in (-0.18, 0.18):
        gold.add_tapered_box(ox, 0.02, 0.64, 0.055, 0.055, 0.03, 0.03, 0.36)
        gold.add_cone(ox, 0.38, 0.64, 0.028, 0.06, segs=4, yaw=math.pi * 0.25)
    # Hypostyle hall columns + architrave beams
    for cx in (-0.30, -0.10, 0.10, 0.30):
        for cz in (-0.28, -0.06, 0.16):
            lime.add_prism(cx, 0.02, cz, 0.048, 0.042, 0.34, segs=8)
            lime.add_prism(cx, 0.35, cz, 0.058, 0.068, 0.04, segs=8)
        sand.add_box(cx, 0.39, -0.06, 0.09, 0.06, 0.58)
    # Sacred lake recess
    water.add_box(0.34, 0.02, -0.40, 0.30, 0.02, 0.24)
    return [plinth, lime, sand, gold, water]


def build_alexandria_lighthouse():
    plinth = make_plinth("Plinth_Foundation_Limestone", 1.12, 1.12, color=(0.76, 0.70, 0.60, 1.0))
    lime = MeshPart("Limestone_Pharos", color=(0.94, 0.88, 0.74, 1.0), rough=0.78)
    marble = MeshPart("Marble_Lantern", color=(0.95, 0.92, 0.86, 1.0), rough=0.66)
    gold = MeshPart("Gold_Beacon", color=(1.0, 0.78, 0.24, 1.0), rough=0.28, metal=0.85)

    # Lower battered fortress base + ramp
    lime.add_box(0.0, 0.02, 0.0, 0.88, 0.16, 0.88)
    lime.add_tapered_box(0.0, 0.18, 0.0, 0.62, 0.62, 0.48, 0.48, 0.52)
    lime.add_box(0.0, 0.70, 0.0, 0.54, 0.06, 0.54)
    # Middle octagonal tier
    lime.add_prism(0.0, 0.76, 0.0, 0.24, 0.20, 0.36, segs=8)
    marble.add_prism(0.0, 1.12, 0.0, 0.24, 0.24, 0.05, segs=8)
    # Upper cylindrical colonnaded lantern
    for i in range(6):
        a = i * math.tau / 6
        marble.add_prism(math.cos(a) * 0.14, 1.17, math.sin(a) * 0.14, 0.028, 0.025, 0.20, segs=6)
    marble.add_dome(0.0, 1.37, 0.0, 0.18, 0.13, segs=12, rings=4)
    gold.add_cone(0.0, 1.21, 0.0, 0.08, 0.15, segs=8)
    gold.add_cone(0.0, 1.50, 0.0, 0.04, 0.12, segs=8)
    return [plinth, lime, marble, gold]


def build_colosseum():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.34, 1.14, is_round=False, color=(0.68, 0.64, 0.58, 1.0))
    marble = MeshPart("Marble_Facade", color=(0.92, 0.87, 0.78, 1.0), rough=0.74)
    terra = MeshPart("Terracotta_Cavea", color=(0.74, 0.42, 0.26, 1.0), rough=0.84)
    sand = MeshPart("Sand_ArenaFloor", color=(0.92, 0.82, 0.60, 1.0), rough=0.90)

    sand.add_prism(0.0, 0.02, 0.0, 0.38, 0.38, 0.04, segs=18, sx=1.18, sz=0.94)
    # Inner stepped cavea seating rings
    terra.add_prism(0.0, 0.04, 0.0, 0.48, 0.44, 0.12, segs=18, sx=1.18, sz=0.94)
    # Outer arcade ring of piers (broken slightly on one side for iconic Colosseum silhouette)
    segs = 18
    for i in range(segs):
        a0 = i * math.tau / segs
        a1 = (i + 0.62) * math.tau / segs
        cx = math.cos((a0 + a1) * 0.5) * 0.56 * 1.16
        cz = math.sin((a0 + a1) * 0.5) * 0.56 * 0.92
        tier_h = 0.42 if i < 13 else 0.28
        marble.add_box(cx, 0.04, cz, 0.14, tier_h, 0.12, yaw=-((a0 + a1) * 0.5))
        if i < 12:
            # Upper cornice block bridging piers
            nx = math.cos(a0 + math.tau / segs * 0.5) * 0.56 * 1.16
            nz = math.sin(a0 + math.tau / segs * 0.5) * 0.56 * 0.92
            marble.add_box(nx, 0.44, nz, 0.22, 0.07, 0.13, yaw=-(a0 + math.tau / segs * 0.5))
    return [plinth, marble, terra, sand]


def build_rome_villa():
    plinth = make_plinth("Plinth_Foundation_Stone", 0.94, 0.86, depth=0.45, color=(0.68, 0.62, 0.54, 1.0))
    marble = MeshPart("Marble_VillaWalls", color=(0.94, 0.90, 0.82, 1.0), rough=0.72)
    terra = MeshPart("Terracotta_Roofs", color=(0.74, 0.34, 0.20, 1.0), rough=0.80)
    water = MeshPart("Water_AtriumPool", color=(0.16, 0.56, 0.66, 1.0), rough=0.25)

    # Compact two-story Roman hillside villa around peristyle courtyard
    marble.add_box(0.0, 0.02, -0.22, 0.72, 0.34, 0.24)
    terra.add_gable_roof(0.0, 0.36, -0.22, 0.28, 0.16, 0.76, yaw=math.pi * 0.5)
    for sx in (-0.26, 0.26):
        marble.add_box(sx, 0.02, 0.10, 0.20, 0.24, 0.44)
        terra.add_gable_roof(sx, 0.26, 0.10, 0.24, 0.13, 0.48, yaw=0.0)
    # Courtyard colonnade + impluvium pool
    for px in (-0.12, 0.0, 0.12):
        marble.add_prism(px, 0.02, -0.06, 0.022, 0.020, 0.22, segs=6)
    water.add_box(0.0, 0.02, 0.12, 0.22, 0.02, 0.22)
    return [plinth, marble, terra, water]


def build_acropolis():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.38, 1.16, color=(0.64, 0.60, 0.56, 1.0))
    marble = MeshPart("Marble_Parthenon", color=(0.95, 0.92, 0.85, 1.0), rough=0.68)
    terra = MeshPart("Terracotta_Roof", color=(0.76, 0.42, 0.26, 1.0), rough=0.82)
    gold = MeshPart("Gold_Athena", color=(0.92, 0.74, 0.24, 1.0), rough=0.34, metal=0.82)

    # Stepped stylobate
    marble.add_box(0.0, 0.02, 0.0, 1.06, 0.06, 0.76)
    marble.add_box(0.0, 0.08, 0.0, 0.96, 0.05, 0.66)
    # Inner cella
    marble.add_box(-0.04, 0.13, 0.0, 0.64, 0.26, 0.34)
    # Fluted colonnade around perimeter
    for ix in range(7):
        cx = -0.40 + ix * (0.80 / 6.0)
        marble.add_prism(cx, 0.13, -0.26, 0.028, 0.024, 0.27, segs=8)
        marble.add_prism(cx, 0.13, 0.26, 0.028, 0.024, 0.27, segs=8)
    for iz in (-0.13, 0.0, 0.13):
        marble.add_prism(-0.40, 0.13, iz, 0.028, 0.024, 0.27, segs=8)
        marble.add_prism(0.40, 0.13, iz, 0.028, 0.024, 0.27, segs=8)
    # Entablature + pedimented roof
    marble.add_box(0.0, 0.40, 0.0, 0.88, 0.06, 0.58)
    terra.add_gable_roof(0.0, 0.46, 0.0, 0.58, 0.16, 0.88, yaw=math.pi * 0.5)
    # Propylaea gateway & statue
    marble.add_box(0.48, 0.02, 0.28, 0.18, 0.18, 0.24)
    gold.add_prism(-0.34, 0.13, 0.32, 0.035, 0.025, 0.24, segs=8)
    return [plinth, marble, terra, gold]


def build_minaret_citadel():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.32, 1.24, color=(0.64, 0.58, 0.50, 1.0))
    stone = MeshPart("Stone_Citadel", color=(0.88, 0.80, 0.68, 1.0), rough=0.82)
    terra = MeshPart("Terracotta_HalfDomes", color=(0.74, 0.38, 0.24, 1.0), rough=0.82)
    slate = MeshPart("Slate_Domes", color=(0.28, 0.34, 0.42, 1.0), rough=0.68)
    gold = MeshPart("Gold_Spires", color=(0.94, 0.74, 0.24, 1.0), rough=0.32, metal=0.84)

    stone.add_box(0.0, 0.02, 0.0, 0.74, 0.34, 0.66)
    terra.add_dome(0.0, 0.36, -0.22, 0.22, 0.16, segs=12, rings=4)
    terra.add_dome(0.0, 0.36, 0.22, 0.22, 0.16, segs=12, rings=4)
    stone.add_prism(0.0, 0.36, 0.0, 0.26, 0.26, 0.10, segs=16)
    slate.add_dome(0.0, 0.46, 0.0, 0.25, 0.24, segs=16, rings=6)
    gold.add_cone(0.0, 0.70, 0.0, 0.025, 0.10, segs=6)

    for mx, mz in [(-0.46, -0.40), (0.46, -0.40), (-0.46, 0.40), (0.46, 0.40)]:
        stone.add_prism(mx, 0.02, mz, 0.075, 0.06, 0.74, segs=10)
        stone.add_prism(mx, 0.56, mz, 0.09, 0.09, 0.04, segs=10)
        slate.add_cone(mx, 0.76, mz, 0.065, 0.22, segs=10)
        gold.add_cone(mx, 0.98, mz, 0.018, 0.08, segs=6)
    return [plinth, stone, terra, slate, gold]


def build_gothic_cathedral():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.18, 1.48, color=(0.56, 0.52, 0.46, 1.0))
    stone = MeshPart("Stone_Cathedral", color=(0.82, 0.78, 0.72, 1.0), rough=0.84)
    slate = MeshPart("Slate_Spires", color=(0.22, 0.26, 0.34, 1.0), rough=0.72)
    gold = MeshPart("Gold_Rose_Cross", color=(0.94, 0.76, 0.26, 1.0), rough=0.32, metal=0.82)

    # Long nave + transept + apse
    stone.add_box(0.0, 0.02, -0.04, 0.42, 0.44, 0.92)
    slate.add_gable_roof(0.0, 0.46, -0.04, 0.44, 0.22, 0.94, yaw=0.0)
    stone.add_box(0.0, 0.02, -0.08, 0.78, 0.38, 0.28)
    slate.add_gable_roof(0.0, 0.40, -0.08, 0.30, 0.18, 0.80, yaw=math.pi * 0.5)
    # Apse
    stone.add_prism(0.0, 0.02, -0.52, 0.21, 0.21, 0.38, segs=8)
    slate.add_cone(0.0, 0.40, -0.52, 0.22, 0.20, segs=8)
    # Flying buttresses along nave
    for bz in (-0.36, -0.22, 0.10, 0.24):
        for bx in (-0.28, 0.28):
            stone.add_box(bx, 0.02, bz, 0.09, 0.36, 0.06)
    # Twin western bell towers + tall Gothic spires
    for tx in (-0.19, 0.19):
        stone.add_box(tx, 0.02, 0.44, 0.20, 0.78, 0.20)
        stone.add_battlements(tx, 0.80, 0.44, 0.21, 0.21, tooth_h=0.04)
        slate.add_cone(tx, 0.80, 0.44, 0.11, 0.46, segs=4, yaw=math.pi * 0.25)
        gold.add_cone(tx, 1.24, 0.44, 0.02, 0.10, segs=6)
    # Crossing fleche + front rose window medallion
    slate.add_cone(0.0, 0.62, -0.08, 0.07, 0.42, segs=6)
    gold.add_prism(0.0, 0.42, 0.50, 0.09, 0.09, 0.04, segs=12)
    return [plinth, stone, slate, gold]


def build_medieval_castle():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.38, 1.38, color=(0.52, 0.49, 0.45, 1.0))
    stone = MeshPart("Stone_CastleWalls", color=(0.74, 0.70, 0.65, 1.0), rough=0.86)
    terra = MeshPart("Terracotta_Roofs", color=(0.66, 0.28, 0.18, 1.0), rough=0.78)
    slate = MeshPart("Slate_KeepRoof", color=(0.24, 0.28, 0.36, 1.0), rough=0.72)
    gold = MeshPart("Gold_Banners", color=(0.92, 0.72, 0.24, 1.0), rough=0.35, metal=0.80)

    # Outer curtain walls + battlements
    stone.add_box(0.0, 0.02, -0.46, 0.94, 0.32, 0.12)
    stone.add_box(0.0, 0.02, 0.46, 0.94, 0.32, 0.12)
    stone.add_box(-0.46, 0.02, 0.0, 0.12, 0.32, 0.94)
    stone.add_box(0.46, 0.02, 0.0, 0.12, 0.32, 0.94)
    stone.add_battlements(0.0, 0.34, 0.0, 1.00, 1.00, tooth_h=0.05)

    # 4 Corner drum towers with conical terracotta roofs
    for tx, tz in [(-0.48, -0.48), (0.48, -0.48), (-0.48, 0.48), (0.48, 0.48)]:
        stone.add_prism(tx, 0.02, tz, 0.15, 0.14, 0.56, segs=12)
        stone.add_prism(tx, 0.55, tz, 0.165, 0.165, 0.06, segs=12)
        terra.add_cone(tx, 0.61, tz, 0.175, 0.26, segs=12)

    # Twin-tower barbican gatehouse (+Z)
    for gx in (-0.15, 0.15):
        stone.add_prism(gx, 0.02, 0.54, 0.095, 0.09, 0.46, segs=10)
        terra.add_cone(gx, 0.48, 0.54, 0.105, 0.18, segs=10)
    stone.add_box(0.0, 0.24, 0.52, 0.26, 0.16, 0.12)

    # Grand central Keep / Donjon + corner bartizans
    stone.add_box(0.0, 0.02, -0.04, 0.42, 0.78, 0.40)
    stone.add_box(0.0, 0.76, -0.04, 0.46, 0.08, 0.44)
    slate.add_gable_roof(0.0, 0.84, -0.04, 0.44, 0.26, 0.46)
    for bx, bz in [(-0.21, -0.24), (0.21, -0.24), (-0.21, 0.16), (0.21, 0.16)]:
        stone.add_prism(bx, 0.66, bz, 0.06, 0.06, 0.22, segs=8)
        slate.add_cone(bx, 0.88, bz, 0.075, 0.16, segs=8)
    gold.add_cone(0.0, 1.10, -0.04, 0.025, 0.14, segs=6)
    return [plinth, stone, terra, slate, gold]


def build_walled_town():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.38, 1.34, color=(0.56, 0.52, 0.46, 1.0))
    stone = MeshPart("Stone_TownWalls", color=(0.76, 0.72, 0.66, 1.0), rough=0.86)
    terra = MeshPart("Terracotta_HouseRoofs", color=(0.72, 0.34, 0.20, 1.0), rough=0.80)
    slate = MeshPart("Slate_Belfry", color=(0.24, 0.28, 0.35, 1.0), rough=0.72)

    # Octagonal town wall
    for i in range(8):
        a = i * math.tau / 8
        wx = math.cos(a) * 0.52
        wz = math.sin(a) * 0.50
        stone.add_box(wx, 0.02, wz, 0.44, 0.22, 0.08, yaw=-a + math.pi * 0.5)
        stone.add_prism(math.cos(a + math.tau / 16) * 0.54, 0.02, math.sin(a + math.tau / 16) * 0.52, 0.07, 0.065, 0.30, segs=8)
        terra.add_cone(math.cos(a + math.tau / 16) * 0.54, 0.32, math.sin(a + math.tau / 16) * 0.52, 0.08, 0.12, segs=8)

    # Varied medieval townhouses inside
    houses = [
        (-0.24, -0.18, 0.22, 0.22, 0.24, 0.1),
        (0.24, -0.18, 0.22, 0.26, 0.20, 1.4),
        (-0.26, 0.18, 0.20, 0.20, 0.22, 0.6),
        (0.25, 0.20, 0.22, 0.22, 0.22, 2.1),
        (0.0, 0.24, 0.24, 0.18, 0.18, 0.0),
    ]
    for hx, hz, hw, hh, hd, hy in houses:
        stone.add_box(hx, 0.02, hz, hw, hh, hd, yaw=hy)
        terra.add_gable_roof(hx, 0.02 + hh, hz, hw + 0.03, 0.13, hd + 0.03, yaw=hy)

    # Central Town Hall + tall Belfry spire
    stone.add_box(0.0, 0.02, -0.02, 0.24, 0.34, 0.24)
    stone.add_box(0.0, 0.36, -0.02, 0.15, 0.34, 0.15)
    slate.add_cone(0.0, 0.70, -0.02, 0.11, 0.30, segs=4, yaw=math.pi * 0.25)
    return [plinth, stone, terra, slate]


def build_watchtower_fortress():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.12, 1.12, color=(0.52, 0.49, 0.45, 1.0))
    stone = MeshPart("Stone_Keep", color=(0.74, 0.70, 0.64, 1.0), rough=0.86)
    wood = MeshPart("Wood_Hoarding", color=(0.42, 0.26, 0.16, 1.0), rough=0.84)
    slate = MeshPart("Slate_Roof", color=(0.24, 0.28, 0.35, 1.0), rough=0.72)

    stone.add_tapered_box(0.0, 0.02, 0.0, 0.56, 0.56, 0.42, 0.42, 0.24)
    stone.add_box(0.0, 0.26, 0.0, 0.40, 0.54, 0.40)
    wood.add_box(0.0, 0.78, 0.0, 0.48, 0.12, 0.48)
    slate.add_cone(0.0, 0.90, 0.0, 0.34, 0.34, segs=4, yaw=math.pi * 0.25)
    # Flanking turret + bailey wall
    stone.add_prism(0.26, 0.02, 0.24, 0.12, 0.11, 0.64, segs=10)
    slate.add_cone(0.26, 0.66, 0.24, 0.13, 0.22, segs=10)
    stone.add_box(-0.28, 0.02, 0.28, 0.40, 0.22, 0.10)
    return [plinth, stone, wood, slate]


def build_windmill_hamlet():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.18, 1.12, color=(0.56, 0.52, 0.46, 1.0))
    stone = MeshPart("Stone_MillTower", color=(0.82, 0.78, 0.70, 1.0), rough=0.86)
    terra = MeshPart("Terracotta_Cottage", color=(0.70, 0.32, 0.18, 1.0), rough=0.80)
    wood = MeshPart("Wood_Sails", color=(0.44, 0.28, 0.16, 1.0), rough=0.84)
    sail = MeshPart("Sail_Canvas", color=(0.94, 0.90, 0.80, 1.0), rough=0.86)

    # Tapered stone tower + cap
    stone.add_prism(-0.14, 0.02, 0.0, 0.24, 0.16, 0.64, segs=12)
    terra.add_dome(-0.14, 0.66, 0.0, 0.17, 0.14, segs=12, rings=4)
    # 4 Windmill sails angled diagonally
    wood.add_box(-0.14, 0.56, 0.22, 0.06, 0.06, 0.14)
    for k in range(4):
        ang = math.pi * 0.25 + k * math.pi * 0.5
        dx = math.cos(ang)
        dy = math.sin(ang)
        cx_s = -0.14 + dx * 0.26
        cy_s = 0.59 + dy * 0.26
        # Spar
        wood.add_box(cx_s, cy_s - 0.02, 0.27, 0.03, 0.48, 0.03, yaw=0.0) if abs(dx) < 0.1 else None
        # Build rotated blade quad cleanly around Z in XY plane at z=0.27
        perp_x, perp_y = -dy, dx
        p0 = (-0.14 + dx * 0.06, 0.59 + dy * 0.06, 0.27)
        p1 = (-0.14 + dx * 0.52, 0.59 + dy * 0.52, 0.27)
        p2 = (p1[0] + perp_x * 0.13, p1[1] + perp_y * 0.13, 0.28)
        p3 = (p0[0] + perp_x * 0.10, p0[1] + perp_y * 0.10, 0.28)
        sail.add_quad(p0, p1, p2, p3)
        sail.add_quad(p3, p2, p1, p0)
        wood.add_quad((p0[0] - perp_x * 0.015, p0[1] - perp_y * 0.015, 0.265),
                      (p1[0] - perp_x * 0.015, p1[1] - perp_y * 0.015, 0.265),
                      (p1[0] + perp_x * 0.015, p1[1] + perp_y * 0.015, 0.265),
                      (p0[0] + perp_x * 0.015, p0[1] + perp_y * 0.015, 0.265))
    # Miller's cottage
    stone.add_box(0.28, 0.02, 0.10, 0.34, 0.22, 0.30)
    terra.add_gable_roof(0.28, 0.24, 0.10, 0.38, 0.16, 0.34)
    return [plinth, stone, terra, wood, sail]


def build_medieval_bridge():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.48, 0.72, color=(0.54, 0.50, 0.44, 1.0))
    stone = MeshPart("Stone_Bridge", color=(0.76, 0.72, 0.66, 1.0), rough=0.86)
    terra = MeshPart("Terracotta_GateRoofs", color=(0.68, 0.30, 0.18, 1.0), rough=0.80)

    # Bridge deck + parapets + piers
    stone.add_box(0.0, 0.20, 0.0, 1.28, 0.08, 0.34)
    stone.add_box(0.0, 0.28, -0.15, 1.28, 0.07, 0.04)
    stone.add_box(0.0, 0.28, 0.15, 1.28, 0.07, 0.04)
    for px in (-0.42, 0.0, 0.42):
        stone.add_box(px, -0.10, 0.0, 0.18, 0.32, 0.42)
    # Twin fortified Gothic gate towers at ends
    for gx in (-0.54, 0.54):
        stone.add_box(gx, 0.02, 0.0, 0.22, 0.54, 0.38)
        terra.add_gable_roof(gx, 0.56, 0.0, 0.24, 0.22, 0.40)
    return [plinth, stone, terra]


def build_viking_stave():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.18, 1.18, color=(0.50, 0.48, 0.44, 1.0))
    wood = MeshPart("Wood_StaveChurch", color=(0.30, 0.20, 0.13, 1.0), rough=0.86)
    slate = MeshPart("Slate_TieredRoofs", color=(0.20, 0.24, 0.30, 1.0), rough=0.76)
    gold = MeshPart("Gold_DragonFinials", color=(0.90, 0.70, 0.24, 1.0), rough=0.38, metal=0.78)

    # 3 stacked Nordic stave tiers
    wood.add_box(0.0, 0.02, 0.0, 0.78, 0.22, 0.78)
    slate.add_gable_roof(0.0, 0.24, 0.0, 0.84, 0.22, 0.84)
    wood.add_box(0.0, 0.28, 0.0, 0.52, 0.28, 0.52)
    slate.add_gable_roof(0.0, 0.56, 0.0, 0.58, 0.26, 0.58)
    wood.add_box(0.0, 0.62, 0.0, 0.28, 0.24, 0.28)
    slate.add_cone(0.0, 0.86, 0.0, 0.20, 0.36, segs=4, yaw=math.pi * 0.25)
    # Dragon-head gable finials
    for fz in (-0.29, 0.29):
        gold.add_cone(0.0, 0.80, fz, 0.03, 0.12, segs=6)
    gold.add_cone(0.0, 1.22, 0.0, 0.022, 0.10, segs=6)
    return [plinth, wood, slate, gold]


def build_pirate_fort():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.42, 1.42, color=(0.66, 0.60, 0.50, 1.0))
    stone = MeshPart("Stone_StarBastion", color=(0.82, 0.74, 0.60, 1.0), rough=0.86)
    terra = MeshPart("Terracotta_Barracks", color=(0.72, 0.34, 0.20, 1.0), rough=0.80)
    gold = MeshPart("Gold_Cannons", color=(0.84, 0.64, 0.24, 1.0), rough=0.38, metal=0.82)

    stone.add_tapered_box(0.0, 0.02, 0.0, 0.96, 0.96, 0.84, 0.84, 0.30)
    # 4 Diamond corner bastions + sentry garitas
    for bx, bz in [(-0.48, -0.48), (0.48, -0.48), (-0.48, 0.48), (0.48, 0.48)]:
        stone.add_tapered_box(bx, 0.02, bz, 0.36, 0.36, 0.30, 0.30, 0.32, yaw=math.pi * 0.25)
        stone.add_prism(bx * 1.12, 0.32, bz * 1.12, 0.055, 0.05, 0.14, segs=8)
        terra.add_cone(bx * 1.12, 0.46, bz * 1.12, 0.06, 0.08, segs=8)
    # Inner barracks & watchtower
    stone.add_box(-0.12, 0.32, 0.0, 0.44, 0.18, 0.32)
    terra.add_gable_roof(-0.12, 0.50, 0.0, 0.34, 0.12, 0.46, yaw=math.pi * 0.5)
    stone.add_box(0.24, 0.32, -0.14, 0.18, 0.34, 0.18)
    terra.add_cone(0.24, 0.66, -0.14, 0.13, 0.14, segs=4, yaw=math.pi * 0.25)
    # Brass cannons
    for cx in (-0.20, 0.20):
        gold.add_box(cx, 0.33, 0.44, 0.04, 0.04, 0.16)
    return [plinth, stone, terra, gold]


def build_pirate_harbor():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.36, 1.24, color=(0.56, 0.52, 0.46, 1.0))
    stone = MeshPart("Stone_Quay", color=(0.76, 0.70, 0.60, 1.0), rough=0.86)
    wood = MeshPart("Wood_Piers", color=(0.44, 0.28, 0.16, 1.0), rough=0.84)
    terra = MeshPart("Terracotta_Warehouse", color=(0.70, 0.34, 0.20, 1.0), rough=0.80)
    sail = MeshPart("Sail_Sloop", color=(0.94, 0.90, 0.80, 1.0), rough=0.86)

    stone.add_box(0.0, 0.02, -0.22, 1.12, 0.16, 0.52)
    stone.add_box(-0.24, 0.18, -0.24, 0.46, 0.26, 0.32)
    terra.add_gable_roof(-0.24, 0.44, -0.24, 0.34, 0.14, 0.48, yaw=math.pi * 0.5)
    stone.add_box(0.28, 0.18, -0.28, 0.28, 0.22, 0.24)
    terra.add_gable_roof(0.28, 0.40, -0.28, 0.30, 0.12, 0.26)
    # Timber piers + moored sloop
    for px in (-0.30, 0.26):
        wood.add_box(px, 0.04, 0.22, 0.16, 0.06, 0.46)
    wood.add_tapered_box(0.0, 0.02, 0.34, 0.14, 0.34, 0.18, 0.42, 0.12)
    wood.add_prism(0.0, 0.14, 0.34, 0.02, 0.015, 0.42, segs=6)
    sail.add_quad((0.0, 0.22, 0.34), (0.0, 0.52, 0.34), (0.0, 0.48, 0.56), (0.0, 0.22, 0.52))
    sail.add_quad((0.0, 0.22, 0.52), (0.0, 0.48, 0.56), (0.0, 0.52, 0.34), (0.0, 0.22, 0.34))
    return [plinth, stone, wood, terra, sail]


def build_chicago_tower():
    plinth = make_plinth("Plinth_Foundation_Stone", 1.24, 1.24, color=(0.48, 0.46, 0.44, 1.0))
    stone = MeshPart("Stone_ArtDeco", color=(0.76, 0.74, 0.70, 1.0), rough=0.80)
    slate = MeshPart("Slate_SteppedRoof", color=(0.24, 0.28, 0.34, 1.0), rough=0.68)
    gold = MeshPart("Gold_DecoCrown", color=(0.94, 0.76, 0.28, 1.0), rough=0.30, metal=0.84)

    # Art Deco stepped skyscraper + flanking brick wings
    stone.add_box(0.0, 0.02, 0.0, 0.62, 0.42, 0.58)
    stone.add_box(0.0, 0.44, 0.0, 0.46, 0.36, 0.44)
    stone.add_box(0.0, 0.80, 0.0, 0.32, 0.30, 0.32)
    slate.add_tapered_box(0.0, 1.10, 0.0, 0.28, 0.28, 0.14, 0.14, 0.18)
    gold.add_box(0.0, 0.78, 0.0, 0.34, 0.04, 0.34)
    gold.add_cone(0.0, 1.28, 0.0, 0.05, 0.26, segs=6)
    # Flanking 1920s brick blocks
    stone.add_box(-0.42, 0.02, 0.18, 0.26, 0.34, 0.32)
    stone.add_box(0.42, 0.02, -0.14, 0.26, 0.48, 0.30)
    return [plinth, stone, slate, gold]


def build_egypt_village():
    plinth = make_plinth("Plinth_Foundation_Limestone", 1.22, 1.14, color=(0.86, 0.76, 0.56, 1.0))
    lime = MeshPart("Limestone_Houses", color=(0.90, 0.82, 0.64, 1.0), rough=0.84)
    sand = MeshPart("Sandstone_Courtyard", color=(0.76, 0.58, 0.38, 1.0), rough=0.88)

    sand.add_box(0.0, 0.02, 0.0, 0.94, 0.08, 0.84)
    lime.add_box(-0.22, 0.02, -0.16, 0.34, 0.24, 0.30)
    lime.add_box(0.24, 0.02, 0.14, 0.32, 0.20, 0.28)
    lime.add_box(-0.24, 0.02, 0.20, 0.26, 0.18, 0.24)
    # Dovecote tower + granary dome
    lime.add_tapered_box(0.24, 0.02, -0.18, 0.22, 0.22, 0.16, 0.16, 0.34)
    sand.add_dome(-0.02, 0.02, 0.02, 0.12, 0.14, segs=10, rings=4)
    return [plinth, lime, sand]


BUILDERS = {
    "globe_landmark_step_pyramid.glb": build_step_pyramid,
    "globe_landmark_egypt_pyramid_trio.glb": build_egypt_pyramid_trio,
    "globe_landmark_karnak_temple.glb": build_karnak_temple,
    "globe_landmark_alexandria_lighthouse.glb": build_alexandria_lighthouse,
    "globe_landmark_colosseum.glb": build_colosseum,
    "globe_landmark_rome_villa.glb": build_rome_villa,
    "globe_landmark_acropolis.glb": build_acropolis,
    "globe_landmark_minaret_citadel.glb": build_minaret_citadel,
    "globe_landmark_gothic_cathedral.glb": build_gothic_cathedral,
    "globe_landmark_medieval_castle.glb": build_medieval_castle,
    "globe_landmark_walled_town.glb": build_walled_town,
    "globe_landmark_watchtower_fortress.glb": build_watchtower_fortress,
    "globe_landmark_windmill_hamlet.glb": build_windmill_hamlet,
    "globe_landmark_medieval_bridge.glb": build_medieval_bridge,
    "globe_landmark_viking_stave.glb": build_viking_stave,
    "globe_landmark_pirate_fort.glb": build_pirate_fort,
    "globe_landmark_pirate_harbor.glb": build_pirate_harbor,
    "globe_landmark_chicago_tower.glb": build_chicago_tower,
    "globe_landmark_egypt_village.glb": build_egypt_village,
}


def main():
    for fname, fn in BUILDERS.items():
        parts = fn()
        export_glb(fname, parts)
    print(f"DONE: Generated {len(BUILDERS)} architectural .glb models in {OUT_DIR}")


if __name__ == "__main__":
    main()
