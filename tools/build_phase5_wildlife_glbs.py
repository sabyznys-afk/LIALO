#!/usr/bin/env python3
"""Deterministic pure-Python glTF 2.0 binary (.glb) generator for LIALO Phase 5 wildlife.

Generates:
  - assets/models/wildlife/rim_sheep.glb         (P5-22 Roman stylized wool sheep)
  - assets/models/wildlife/antika_nile_heron.glb (P5-23 Egypt stylized Nile heron)

Coordinate convention:
  - glTF 2.0 right-handed Y-up: +X right, +Y up, +Z forward.
  - Pivot at ground feet (y = 0.0).
  - Outward-facing triangles with verified outward normals (Godot's glTF importer
    converts glTF CCW winding to Godot CW winding automatically).
  - Child node named "Head" pivoted at the neck base for procedural grazing/bobbing.

No Blender or third-party packages required (uses stdlib struct/json/math only).
"""

from __future__ import annotations

import json
import math
import os
import struct
from typing import Callable, Dict, List, Tuple

Vec3 = Tuple[float, float, float]
Mat4 = Tuple[float, ...]  # 16 floats row-major


def _v_add(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def _v_sub(a: Vec3, b: Vec3) -> Vec3:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _v_cross(a: Vec3, b: Vec3) -> Vec3:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def _v_dot(a: Vec3, b: Vec3) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _v_len(a: Vec3) -> float:
    return math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])


def _v_norm(a: Vec3) -> Vec3:
    l = _v_len(a)
    if l < 1e-8:
        return (0.0, 1.0, 0.0)
    return (a[0] / l, a[1] / l, a[2] / l)


def _rotate_xyz(p: Vec3, rx: float, ry: float, rz: float) -> Vec3:
    x, y, z = p
    if rx != 0.0:
        cx, sx = math.cos(rx), math.sin(rx)
        y, z = y * cx - z * sx, y * sx + z * cx
    if ry != 0.0:
        cy, sy = math.cos(ry), math.sin(ry)
        x, z = x * cy + z * sy, -x * sy + z * cy
    if rz != 0.0:
        cz, sz = math.cos(rz), math.sin(rz)
        x, y = x * cz - y * sz, x * sz + y * cz
    return (x, y, z)


class MeshBuilder:
    """Collects geometry per material index and guarantees outward CCW glTF winding."""

    def __init__(self) -> None:
        self.primitives: Dict[int, Dict[str, list]] = {}

    def _prim(self, mat_idx: int) -> Dict[str, list]:
        if mat_idx not in self.primitives:
            self.primitives[mat_idx] = {"pos": [], "nrm": [], "idx": []}
        return self.primitives[mat_idx]

    def _add_tri_outward(
        self,
        prim: Dict[str, list],
        i0: int,
        i1: int,
        i2: int,
    ) -> None:
        pos = prim["pos"]
        nrm = prim["nrm"]
        p0, p1, p2 = pos[i0], pos[i1], pos[i2]
        fn = _v_cross(_v_sub(p1, p0), _v_sub(p2, p0))
        avg_n = _v_add(_v_add(nrm[i0], nrm[i1]), nrm[i2])
        if _v_dot(fn, avg_n) < 0.0:
            prim["idx"].extend([i0, i2, i1])
        else:
            prim["idx"].extend([i0, i1, i2])

    def add_ellipsoid(
        self,
        mat_idx: int,
        center: Vec3,
        radii: Vec3,
        lat_segs: int = 8,
        lon_segs: int = 12,
        rot: Vec3 = (0.0, 0.0, 0.0),
        disp_fn: Callable[[float, float, float], float] | None = None,
    ) -> None:
        prim = self._prim(mat_idx)
        base = len(prim["pos"])
        rx, ry, rz = radii
        for i in range(lat_segs + 1):
            phi = math.pi * (i / lat_segs)
            sp = math.sin(phi)
            cp = math.cos(phi)
            for j in range(lon_segs + 1):
                theta = 2.0 * math.pi * (j / lon_segs)
                st = math.sin(theta)
                ct = math.cos(theta)
                ux, uy, uz = sp * ct, cp, sp * st
                scale = disp_fn(ux, uy, uz) if disp_fn is not None else 1.0
                local_p = (ux * rx * scale, uy * ry * scale, uz * rz * scale)
                local_n = _v_norm((ux / max(rx, 1e-4), uy / max(ry, 1e-4), uz / max(rz, 1e-4)))
                rp = _rotate_xyz(local_p, rot[0], rot[1], rot[2])
                rn = _v_norm(_rotate_xyz(local_n, rot[0], rot[1], rot[2]))
                prim["pos"].append(_v_add(center, rp))
                prim["nrm"].append(rn)

        stride = lon_segs + 1
        for i in range(lat_segs):
            for j in range(lon_segs):
                a = base + i * stride + j
                b = a + 1
                c = a + stride
                d = c + 1
                if i > 0:
                    self._add_tri_outward(prim, a, c, b)
                if i < lat_segs - 1:
                    self._add_tri_outward(prim, b, c, d)

    def add_lofted_tube(
        self,
        mat_idx: int,
        rings: List[Tuple[Vec3, float, float]],
        sides: int = 8,
        cap_start: bool = True,
        cap_end: bool = True,
    ) -> None:
        """Loft a closed tubular shape through a sequence of (center, rx, rz) rings.

        Each ring's local frame is constructed from the polyline tangent so curved
        necks, tapered legs, and beaks remain smooth without twisting.
        """
        prim = self._prim(mat_idx)
        n_rings = len(rings)
        if n_rings < 2:
            return
        ring_starts: List[int] = []
        tangents: List[Vec3] = []
        for idx in range(n_rings):
            if idx == 0:
                t = _v_sub(rings[1][0], rings[0][0])
            elif idx == n_rings - 1:
                t = _v_sub(rings[-1][0], rings[-2][0])
            else:
                t = _v_sub(rings[idx + 1][0], rings[idx - 1][0])
            tangents.append(_v_norm(t))

        for r_idx, (c, r_side, r_fwd) in enumerate(rings):
            tang = tangents[r_idx]
            ref = (1.0, 0.0, 0.0) if abs(tang[0]) < 0.85 else (0.0, 0.0, 1.0)
            up_v = _v_norm(_v_cross(tang, ref))
            side_v = _v_norm(_v_cross(up_v, tang))
            # Orient side_v consistently near +X when vertical
            if r_idx == 0 and abs(tang[1]) > 0.7 and side_v[0] < 0.0:
                side_v = (-side_v[0], -side_v[1], -side_v[2])
                up_v = (-up_v[0], -up_v[1], -up_v[2])
            base = len(prim["pos"])
            ring_starts.append(base)
            for s in range(sides):
                ang = 2.0 * math.pi * (s / sides)
                ca, sa = math.cos(ang), math.sin(ang)
                radial = (
                    side_v[0] * ca * r_side + up_v[0] * sa * r_fwd,
                    side_v[1] * ca * r_side + up_v[1] * sa * r_fwd,
                    side_v[2] * ca * r_side + up_v[2] * sa * r_fwd,
                )
                n_vec = _v_norm((
                    side_v[0] * ca / max(r_side, 1e-4) + up_v[0] * sa / max(r_fwd, 1e-4),
                    side_v[1] * ca / max(r_side, 1e-4) + up_v[1] * sa / max(r_fwd, 1e-4),
                    side_v[2] * ca / max(r_side, 1e-4) + up_v[2] * sa / max(r_fwd, 1e-4),
                ))
                prim["pos"].append(_v_add(c, radial))
                prim["nrm"].append(n_vec)

        for r_idx in range(n_rings - 1):
            b0 = ring_starts[r_idx]
            b1 = ring_starts[r_idx + 1]
            for s in range(sides):
                sn = (s + 1) % sides
                a = b0 + s
                b = b0 + sn
                c = b1 + s
                d = b1 + sn
                self._add_tri_outward(prim, a, b, d)
                self._add_tri_outward(prim, a, d, c)

        if cap_start:
            c0 = rings[0][0]
            tn = tangents[0]
            cap_n = (-tn[0], -tn[1], -tn[2])
            ci = len(prim["pos"])
            prim["pos"].append(c0)
            prim["nrm"].append(cap_n)
            b0 = ring_starts[0]
            for s in range(sides):
                sn = (s + 1) % sides
                i0 = len(prim["pos"])
                prim["pos"].append(prim["pos"][b0 + s])
                prim["nrm"].append(cap_n)
                i1 = len(prim["pos"])
                prim["pos"].append(prim["pos"][b0 + sn])
                prim["nrm"].append(cap_n)
                self._add_tri_outward(prim, ci, i1, i0)

        if cap_end:
            ce = rings[-1][0]
            cap_n = tangents[-1]
            ci = len(prim["pos"])
            prim["pos"].append(ce)
            prim["nrm"].append(cap_n)
            be = ring_starts[-1]
            for s in range(sides):
                sn = (s + 1) % sides
                i0 = len(prim["pos"])
                prim["pos"].append(prim["pos"][be + s])
                prim["nrm"].append(cap_n)
                i1 = len(prim["pos"])
                prim["pos"].append(prim["pos"][be + sn])
                prim["nrm"].append(cap_n)
                self._add_tri_outward(prim, ci, i0, i1)

    def triangle_count(self) -> int:
        return sum(len(p["idx"]) // 3 for p in self.primitives.values())


def _write_glb(
    out_path: str,
    root_name: str,
    materials: List[Dict[str, object]],
    parts: List[Tuple[str, Vec3, MeshBuilder]],
) -> Tuple[int, int]:
    """Pack meshes, materials, and node hierarchy into a single glTF 2.0 binary GLB."""
    bin_buf = bytearray()
    buffer_views: List[Dict[str, int]] = []
    accessors: List[Dict[str, object]] = []
    meshes: List[Dict[str, object]] = []
    nodes: List[Dict[str, object]] = []

    def _align4() -> None:
        pad = (4 - (len(bin_buf) % 4)) % 4
        if pad:
            bin_buf.extend(b"\x00" * pad)

    def _push_vec3(data: List[Vec3]) -> int:
        _align4()
        offset = len(bin_buf)
        min_v = [float("inf"), float("inf"), float("inf")]
        max_v = [float("-inf"), float("-inf"), float("-inf")]
        for x, y, z in data:
            bin_buf.extend(struct.pack("<fff", x, y, z))
            if x < min_v[0]: min_v[0] = x
            if y < min_v[1]: min_v[1] = y
            if z < min_v[2]: min_v[2] = z
            if x > max_v[0]: max_v[0] = x
            if y > max_v[1]: max_v[1] = y
            if z > max_v[2]: max_v[2] = z
        length = len(bin_buf) - offset
        bv_idx = len(buffer_views)
        buffer_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": length,
            "target": 34962,  # ARRAY_BUFFER
        })
        acc_idx = len(accessors)
        accessors.append({
            "bufferView": bv_idx,
            "componentType": 5126,  # FLOAT
            "count": len(data),
            "type": "VEC3",
            "min": [round(min_v[0], 6), round(min_v[1], 6), round(min_v[2], 6)],
            "max": [round(max_v[0], 6), round(max_v[1], 6), round(max_v[2], 6)],
        })
        return acc_idx

    def _push_indices(indices: List[int]) -> int:
        _align4()
        offset = len(bin_buf)
        for idx in indices:
            bin_buf.extend(struct.pack("<H", idx))
        length = len(bin_buf) - offset
        bv_idx = len(buffer_views)
        buffer_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": length,
            "target": 34963,  # ELEMENT_ARRAY_BUFFER
        })
        acc_idx = len(accessors)
        accessors.append({
            "bufferView": bv_idx,
            "componentType": 5123,  # UNSIGNED_SHORT
            "count": len(indices),
            "type": "SCALAR",
            "min": [min(indices)],
            "max": [max(indices)],
        })
        return acc_idx

    child_node_indices: List[int] = []
    total_tris = 0
    for part_name, translation, mb in parts:
        gltf_prims = []
        for mat_idx in sorted(mb.primitives.keys()):
            pdata = mb.primitives[mat_idx]
            if not pdata["idx"]:
                continue
            pos_acc = _push_vec3(pdata["pos"])
            nrm_acc = _push_vec3(pdata["nrm"])
            idx_acc = _push_indices(pdata["idx"])
            gltf_prims.append({
                "attributes": {
                    "POSITION": pos_acc,
                    "NORMAL": nrm_acc,
                },
                "indices": idx_acc,
                "material": mat_idx,
            })
            total_tris += len(pdata["idx"]) // 3
        mesh_idx = len(meshes)
        meshes.append({"name": part_name + "Mesh", "primitives": gltf_prims})
        node_idx = len(nodes)
        nodes.append({
            "name": part_name,
            "mesh": mesh_idx,
            "translation": [translation[0], translation[1], translation[2]],
        })
        child_node_indices.append(node_idx)

    root_idx = len(nodes)
    nodes.append({
        "name": root_name,
        "children": child_node_indices,
    })

    gltf = {
        "asset": {
            "version": "2.0",
            "generator": "LIALO Phase 5 pure-Python wildlife GLB builder",
        },
        "scene": 0,
        "scenes": [{"name": root_name + "Scene", "nodes": [root_idx]}],
        "nodes": nodes,
        "materials": materials,
        "meshes": meshes,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(bin_buf)}],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    j_pad = (4 - (len(json_bytes) % 4)) % 4
    if j_pad:
        json_bytes += b" " * j_pad

    _align4()
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total_len))
        f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
        f.write(json_bytes)
        f.write(struct.pack("<II", len(bin_buf), 0x004E4942))
        f.write(bin_buf)

    return total_len, total_tris


def _wool_bump(ux: float, uy: float, uz: float) -> float:
    return (
        1.0
        + 0.055 * math.sin(ux * 7.5 + uz * 4.2) * math.cos(uy * 6.8)
        + 0.032 * math.cos(uz * 9.3 - ux * 5.1)
    )


def build_rim_sheep(out_path: str) -> Tuple[int, int]:
    """Build stylized low-poly Roman sheep (pivot at feet y=0, forward +Z)."""
    materials = [
        {
            "name": "MatWoolCream",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.91, 0.87, 0.78, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.94,
            },
        },
        {
            "name": "MatFaceTaupe",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.34, 0.28, 0.23, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.90,
            },
        },
        {
            "name": "MatHoovesDark",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.19, 0.16, 0.13, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.88,
            },
        },
        {
            "name": "MatEyeDark",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.06, 0.05, 0.05, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.35,
            },
        },
    ]

    body = MeshBuilder()
    # Rounded fluffy wool body, rump puff, shoulder puff, belly puff, and stubby tail
    body.add_ellipsoid(0, (0.0, 0.38, -0.02), (0.20, 0.19, 0.30), lat_segs=10, lon_segs=14, disp_fn=_wool_bump)
    body.add_ellipsoid(0, (0.0, 0.39, -0.20), (0.185, 0.18, 0.165), lat_segs=8, lon_segs=12, disp_fn=_wool_bump)
    body.add_ellipsoid(0, (0.0, 0.40, 0.14), (0.175, 0.165, 0.145), lat_segs=8, lon_segs=12, disp_fn=_wool_bump)
    body.add_ellipsoid(0, (0.0, 0.33, -0.02), (0.165, 0.125, 0.23), lat_segs=7, lon_segs=10, disp_fn=_wool_bump)
    # Stubby drooping wool tail
    body.add_ellipsoid(0, (0.0, 0.36, -0.35), (0.055, 0.072, 0.058), lat_segs=6, lon_segs=8, rot=(-0.38, 0.0, 0.0))

    # 4 tapered dark legs grounded exactly at y = 0.0
    leg_positions = [
        (-0.105, 0.155),
        (0.105, 0.155),
        (-0.105, -0.175),
        (0.105, -0.175),
    ]
    for lx, lz in leg_positions:
        # Upper woolly cuff
        body.add_ellipsoid(0, (lx, 0.25, lz), (0.052, 0.062, 0.056), lat_segs=5, lon_segs=8)
        # Tapered dark leg shaft
        body.add_lofted_tube(
            2,
            [
                ((lx, 0.00, lz), 0.032, 0.035),
                ((lx, 0.045, lz), 0.025, 0.027),
                ((lx, 0.15, lz), 0.029, 0.031),
                ((lx, 0.25, lz), 0.039, 0.042),
            ],
            sides=8,
            cap_start=True,
            cap_end=True,
        )

    # Head child node pivoted at neck base (0.0, 0.40, 0.21) for grazing pitch
    head = MeshBuilder()
    # Short woollen neck bridge
    head.add_lofted_tube(
        0,
        [
            ((0.0, -0.02, -0.03), 0.11, 0.105),
            ((0.0, 0.07, 0.03), 0.088, 0.085),
            ((0.0, 0.13, 0.065), 0.076, 0.076),
        ],
        sides=10,
        cap_start=True,
        cap_end=True,
    )
    # Sculpted rounded face + tapered snout
    head.add_ellipsoid(1, (0.0, 0.125, 0.115), (0.076, 0.072, 0.105), lat_segs=8, lon_segs=10, rot=(0.30, 0.0, 0.0))
    head.add_ellipsoid(1, (0.0, 0.095, 0.185), (0.048, 0.046, 0.062), lat_segs=6, lon_segs=8, rot=(0.24, 0.0, 0.0))
    # Fluffy wool crown puff on forehead
    head.add_ellipsoid(0, (0.0, 0.185, 0.078), (0.078, 0.056, 0.078), lat_segs=7, lon_segs=10, disp_fn=_wool_bump)
    # Drooping ears angled gently outward and downward
    head.add_ellipsoid(1, (-0.092, 0.122, 0.068), (0.054, 0.024, 0.030), lat_segs=6, lon_segs=8, rot=(0.15, 0.22, -0.62))
    head.add_ellipsoid(1, (0.092, 0.122, 0.068), (0.054, 0.024, 0.030), lat_segs=6, lon_segs=8, rot=(0.15, -0.22, 0.62))
    # Subtle dark eyes
    head.add_ellipsoid(3, (-0.056, 0.138, 0.138), (0.013, 0.013, 0.013), lat_segs=5, lon_segs=6)
    head.add_ellipsoid(3, (0.056, 0.138, 0.138), (0.013, 0.013, 0.013), lat_segs=5, lon_segs=6)

    return _write_glb(
        out_path,
        "RimSheep",
        materials,
        [
            ("Body", (0.0, 0.0, 0.0), body),
            ("Head", (0.0, 0.40, 0.21), head),
        ],
    )


def build_antika_nile_heron(out_path: str) -> Tuple[int, int]:
    """Build stylized low-poly Egypt Nile heron (pivot at feet y=0, forward +Z)."""
    materials = [
        {
            "name": "MatHeronIvory",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.92, 0.89, 0.81, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.86,
            },
        },
        {
            "name": "MatHeronSlate",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.40, 0.46, 0.53, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.88,
            },
        },
        {
            "name": "MatHeronBeakLeg",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.76, 0.56, 0.26, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.80,
            },
        },
        {
            "name": "MatEyeDark",
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.06, 0.05, 0.05, 1.0],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.35,
            },
        },
    ]

    body = MeshBuilder()
    # Slender teardrop torso angled gently upward toward chest (+Z)
    body.add_ellipsoid(0, (0.0, 0.47, 0.0), (0.092, 0.112, 0.215), lat_segs=10, lon_segs=12, rot=(-0.28, 0.0, 0.0))
    # Breast plumage puff
    body.add_ellipsoid(0, (0.0, 0.51, 0.12), (0.072, 0.084, 0.082), lat_segs=7, lon_segs=10)
    # Folded slate-blue wings hugging left and right flanks
    body.add_ellipsoid(1, (-0.072, 0.49, -0.025), (0.042, 0.095, 0.215), lat_segs=8, lon_segs=10, rot=(-0.24, 0.08, 0.12))
    body.add_ellipsoid(1, (0.072, 0.49, -0.025), (0.042, 0.095, 0.215), lat_segs=8, lon_segs=10, rot=(-0.24, -0.08, -0.12))
    # Tapered slate tail feathers
    body.add_ellipsoid(1, (0.0, 0.39, -0.22), (0.052, 0.028, 0.115), lat_segs=6, lon_segs=8, rot=(-0.38, 0.0, 0.0))

    # 2 long slender wading legs with slight backward knee bend, feet flat at y = 0.0
    for lx in (-0.044, 0.044):
        body.add_lofted_tube(
            2,
            [
                ((lx, 0.00, 0.020), 0.018, 0.028),
                ((lx, 0.012, 0.005), 0.011, 0.013),
                ((lx, 0.195, -0.022), 0.013, 0.015),  # intertarsal knee
                ((lx, 0.34, 0.005), 0.017, 0.019),
                ((lx, 0.40, 0.012), 0.024, 0.026),
            ],
            sides=7,
            cap_start=True,
            cap_end=True,
        )
        # Small feathered thigh cuff
        body.add_ellipsoid(0, (lx, 0.385, 0.012), (0.032, 0.046, 0.034), lat_segs=5, lon_segs=7)

    # Head child node pivoted at neck base (0.0, 0.53, 0.12) for gentle scanning/dipping
    head = MeshBuilder()
    # Graceful S-curved slender ivory neck
    head.add_lofted_tube(
        0,
        [
            ((0.0, 0.00, 0.00), 0.052, 0.054),
            ((0.0, 0.09, 0.055), 0.038, 0.040),
            ((0.0, 0.21, 0.035), 0.032, 0.034),
            ((0.0, 0.31, -0.010), 0.029, 0.031),
            ((0.0, 0.39, 0.018), 0.030, 0.033),
            ((0.0, 0.44, 0.055), 0.035, 0.040),
        ],
        sides=9,
        cap_start=True,
        cap_end=True,
    )
    # Rounded head + slate nape crest plume sweeping back
    head.add_ellipsoid(0, (0.0, 0.455, 0.072), (0.044, 0.044, 0.062), lat_segs=7, lon_segs=9)
    head.add_lofted_tube(
        1,
        [
            ((0.0, 0.470, 0.030), 0.024, 0.018),
            ((0.0, 0.468, -0.035), 0.014, 0.010),
            ((0.0, 0.455, -0.095), 0.005, 0.004),
        ],
        sides=6,
        cap_start=True,
        cap_end=True,
    )
    # Long pointed ochre-amber heron beak (+Z)
    head.add_lofted_tube(
        2,
        [
            ((0.0, 0.448, 0.115), 0.022, 0.020),
            ((0.0, 0.442, 0.205), 0.012, 0.011),
            ((0.0, 0.436, 0.285), 0.003, 0.003),
        ],
        sides=7,
        cap_start=True,
        cap_end=True,
    )
    # Subtle dark eyes
    head.add_ellipsoid(3, (-0.033, 0.466, 0.094), (0.009, 0.009, 0.009), lat_segs=5, lon_segs=6)
    head.add_ellipsoid(3, (0.033, 0.466, 0.094), (0.009, 0.009, 0.009), lat_segs=5, lon_segs=6)

    return _write_glb(
        out_path,
        "AntikaNileHeron",
        materials,
        [
            ("Body", (0.0, 0.0, 0.0), body),
            ("Head", (0.0, 0.53, 0.12), head),
        ],
    )


def main() -> None:
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(repo_root, "assets", "models", "wildlife")
    sheep_path = os.path.join(out_dir, "rim_sheep.glb")
    heron_path = os.path.join(out_dir, "antika_nile_heron.glb")

    s_bytes, s_tris = build_rim_sheep(sheep_path)
    h_bytes, h_tris = build_antika_nile_heron(heron_path)
    print(f"Generated {sheep_path}: {s_bytes} bytes, {s_tris} tris")
    print(f"Generated {heron_path}: {h_bytes} bytes, {h_tris} tris")


if __name__ == "__main__":
    main()
