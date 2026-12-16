"""Generate a detailed beveled antique-gold die with engraved pips as glTF 2.0 binary (.glb).

Outputs: assets/models/power_3d/power_gambler_dice.glb
Nodes:
  - GamblerDieRoot
    - DieBody (beveled antique-gold die body)
    - Pips (engraved dark-bronze pips on all 6 faces: 1..6)
"""

import json
import math
import os
import struct
import numpy as np


def build_beveled_cube(half_size: float = 0.075, bevel: float = 0.014, subdiv: int = 10):
    """Build a beveled cube mesh with smooth normals using a subdivided 6-face grid."""
    inner = half_size - bevel
    lin = np.linspace(-half_size, half_size, subdiv + 1, dtype=np.float32)

    # 6 faces: (axis_u, axis_v, axis_n, sign_n)
    faces = [
        (0, 1, 2, 1.0),   # +Z
        (0, 1, 2, -1.0),  # -Z
        (2, 1, 0, 1.0),   # +X
        (2, 1, 0, -1.0),  # -X
        (0, 2, 1, 1.0),   # +Y
        (0, 2, 1, -1.0),  # -Y
    ]

    positions = []
    normals = []
    indices = []
    vert_offset = 0

    for ax_u, ax_v, ax_n, sign_n in faces:
        # Determine winding so outward normal matches sign_n
        grid_pts = np.zeros((subdiv + 1, subdiv + 1, 3), dtype=np.float32)
        for iu, u in enumerate(lin):
            for iv, v in enumerate(lin):
                p = np.zeros(3, dtype=np.float32)
                p[ax_u] = u
                p[ax_v] = v
                p[ax_n] = sign_n * half_size

                # Clamp to inner box to get closest core point, then push out by bevel
                core = np.clip(p, -inner, inner)
                diff = p - core
                dlen = float(np.linalg.norm(diff))
                if dlen > 1e-6:
                    n = diff / dlen
                    pos = core + n * bevel
                else:
                    n = np.zeros(3, dtype=np.float32)
                    n[ax_n] = sign_n
                    pos = p
                grid_pts[iu, iv] = pos
                positions.append(pos)
                normals.append(n)

        # Check face winding with first quad
        p00 = grid_pts[0, 0]
        p10 = grid_pts[1, 0]
        p01 = grid_pts[0, 1]
        face_n = np.cross(p10 - p00, p01 - p00)
        flip = float(face_n[ax_n] * sign_n) < 0.0

        stride = subdiv + 1
        for iu in range(subdiv):
            for iv in range(subdiv):
                i00 = vert_offset + iu * stride + iv
                i10 = vert_offset + (iu + 1) * stride + iv
                i01 = vert_offset + iu * stride + (iv + 1)
                i11 = vert_offset + (iu + 1) * stride + (iv + 1)
                if not flip:
                    indices.extend([i00, i10, i11, i00, i11, i01])
                else:
                    indices.extend([i00, i11, i10, i00, i01, i11])

        vert_offset += stride * stride

    return (
        np.array(positions, dtype=np.float32),
        np.array(normals, dtype=np.float32),
        np.array(indices, dtype=np.uint32),
    )


def build_pips_mesh(half_size: float = 0.075):
    """Build engraved/inset-rimmed pip discs on all 6 faces (opposite faces sum to 7)."""
    pip_r = half_size * 0.145
    pip_depth = half_size * 0.024
    offset_xy = half_size * 0.44
    rings = 14

    # Standard die layout: +Y=1, -Y=6, +X=2, -X=5, +Z=3, -Z=4
    pip_layouts = {
        1: [(0.0, 0.0)],
        2: [(-offset_xy, -offset_xy), (offset_xy, offset_xy)],
        3: [(-offset_xy, -offset_xy), (0.0, 0.0), (offset_xy, offset_xy)],
        4: [(-offset_xy, -offset_xy), (offset_xy, -offset_xy), (-offset_xy, offset_xy), (offset_xy, offset_xy)],
        5: [(-offset_xy, -offset_xy), (offset_xy, -offset_xy), (0.0, 0.0), (-offset_xy, offset_xy), (offset_xy, offset_xy)],
        6: [
            (-offset_xy, -offset_xy), (offset_xy, -offset_xy),
            (-offset_xy, 0.0), (offset_xy, 0.0),
            (-offset_xy, offset_xy), (offset_xy, offset_xy),
        ],
    }

    face_defs = [
        (1, np.array([1, 0, 0], np.float32), np.array([0, 0, 1], np.float32), np.array([0, 1, 0], np.float32)),
        (6, np.array([1, 0, 0], np.float32), np.array([0, 0, -1], np.float32), np.array([0, -1, 0], np.float32)),
        (2, np.array([0, 0, -1], np.float32), np.array([0, 1, 0], np.float32), np.array([1, 0, 0], np.float32)),
        (5, np.array([0, 0, 1], np.float32), np.array([0, 1, 0], np.float32), np.array([-1, 0, 0], np.float32)),
        (3, np.array([1, 0, 0], np.float32), np.array([0, 1, 0], np.float32), np.array([0, 0, 1], np.float32)),
        (4, np.array([-1, 0, 0], np.float32), np.array([0, 1, 0], np.float32), np.array([0, 0, -1], np.float32)),
    ]

    positions = []
    normals = []
    indices = []
    vert_offset = 0

    for count, u_vec, v_vec, n_vec in face_defs:
        # Ensure u x v points along +n_vec
        if float(np.dot(np.cross(u_vec, v_vec), n_vec)) < 0.0:
            u_vec = -u_vec
        for pu, pv in pip_layouts[count]:
            center = n_vec * (half_size + 0.0006) + u_vec * pu + v_vec * pv
            # Center vertex (slightly recessed for engraved look)
            positions.append(center - n_vec * (pip_depth * 0.45))
            normals.append(n_vec)
            center_idx = vert_offset
            vert_offset += 1

            # Rim vertices
            rim_start = vert_offset
            for k in range(rings):
                ang = (2.0 * math.pi * k) / rings
                ca, sa = math.cos(ang), math.sin(ang)
                radial = u_vec * ca + v_vec * sa
                positions.append(center + radial * pip_r + n_vec * (pip_depth * 0.25))
                normals.append((n_vec * 0.85 + radial * 0.15).astype(np.float32))
                vert_offset += 1

            for k in range(rings):
                k_next = (k + 1) % rings
                indices.extend([center_idx, rim_start + k, rim_start + k_next])

    return (
        np.array(positions, dtype=np.float32),
        np.array(normals, dtype=np.float32),
        np.array(indices, dtype=np.uint32),
    )


def pad4(data: bytes, pad_byte: bytes = b"\x00") -> bytes:
    rem = len(data) % 4
    if rem:
        data += pad_byte * (4 - rem)
    return data


def export_glb(out_path: str) -> None:
    die_pos, die_norm, die_idx = build_beveled_cube()
    pip_pos, pip_norm, pip_idx = build_pips_mesh()

    bin_chunks = []
    buffer_views = []
    accessors = []

    def add_chunk(arr: np.ndarray, target: int, acc_type: str, comp_type: int, with_minmax: bool = False) -> int:
        raw = pad4(arr.tobytes())
        offset = sum(len(c) for c in bin_chunks)
        bin_chunks.append(raw)
        bv_idx = len(buffer_views)
        buffer_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": len(arr.tobytes()),
            "target": target,
        })
        acc = {
            "bufferView": bv_idx,
            "componentType": comp_type,
            "count": len(arr),
            "type": acc_type,
        }
        if with_minmax:
            acc["min"] = arr.min(axis=0).tolist()
            acc["max"] = arr.max(axis=0).tolist()
        acc_idx = len(accessors)
        accessors.append(acc)
        return acc_idx

    die_pos_acc = add_chunk(die_pos, 34962, "VEC3", 5126, with_minmax=True)
    die_norm_acc = add_chunk(die_norm, 34962, "VEC3", 5126)
    die_idx_acc = add_chunk(die_idx, 34963, "SCALAR", 5125)

    pip_pos_acc = add_chunk(pip_pos, 34962, "VEC3", 5126, with_minmax=True)
    pip_norm_acc = add_chunk(pip_norm, 34962, "VEC3", 5126)
    pip_idx_acc = add_chunk(pip_idx, 34963, "SCALAR", 5125)

    bin_blob = b"".join(bin_chunks)

    gltf = {
        "asset": {"version": "2.0", "generator": "LIALO generate_gambler_dice_glb.py"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [
            {"name": "GamblerDieRoot", "children": [1, 2]},
            {"name": "DieBody", "mesh": 0},
            {"name": "Pips", "mesh": 1},
        ],
        "materials": [
            {
                "name": "AntiqueGold",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [0.95, 0.78, 0.24, 1.0],
                    "metallicFactor": 0.88,
                    "roughnessFactor": 0.24,
                },
            },
            {
                "name": "EngravedPip",
                "pbrMetallicRoughness": {
                    "baseColorFactor": [0.14, 0.08, 0.03, 1.0],
                    "metallicFactor": 0.35,
                    "roughnessFactor": 0.50,
                },
            },
        ],
        "meshes": [
            {
                "name": "DieBodyMesh",
                "primitives": [{
                    "attributes": {"POSITION": die_pos_acc, "NORMAL": die_norm_acc},
                    "indices": die_idx_acc,
                    "material": 0,
                }],
            },
            {
                "name": "PipsMesh",
                "primitives": [{
                    "attributes": {"POSITION": pip_pos_acc, "NORMAL": pip_norm_acc},
                    "indices": pip_idx_acc,
                    "material": 1,
                }],
            },
        ],
        "buffers": [{"byteLength": len(bin_blob)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }

    json_bytes = pad4(json.dumps(gltf, separators=(",", ":")).encode("utf-8"), b" ")
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_blob)

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "wb") as f:
        # GLB Header: magic, version=2, length
        f.write(struct.pack("<III", 0x46546C67, 2, total_len))
        # JSON Chunk
        f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
        f.write(json_bytes)
        # BIN Chunk
        f.write(struct.pack("<II", len(bin_blob), 0x004E4942))
        f.write(bin_blob)


if __name__ == "__main__":
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(root, "assets", "models", "power_3d", "power_gambler_dice.glb")
    export_glb(out)
    print(f"Generated {out} ({os.path.getsize(out)} bytes)")
