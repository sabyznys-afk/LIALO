#!/usr/bin/env python3
"""Generate all remaining 9 Hand-Drawn ('Kreslené') 3D Tabletop Relics + Oath Blade GLB.

Follows the approved TRELIC_WAR_HORN ("Tankard Norm") pipeline:
  - 1024x1024 / 512x512 hand-inked woodcut PNG textures in assets/textures/relics/
  - Multi-part sculpted glTF 2.0 .glb meshes with analytical outward normals,
    outward winding enforcement, spatial normal welding, and baked vertex AO (COLOR_0).
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from generate_tankard_relic import MeshData, _add_paper_grain, _clamp01, export_glb

ROOT = TOOLS_DIR.parent
TEX_DIR = ROOT / "assets" / "textures" / "relics"
MODEL_DIR = ROOT / "assets" / "models" / "relics"
SWORD_DIR = ROOT / "assets" / "models" / "swords"

RNG = np.random.default_rng(7719)


# ==============================================================================
# 1. MATH & GEOMETRY HELPERS (Outward-Safe + Welded Normals + Crevice AO)
# ==============================================================================

def _norm3(v: tuple[float, float, float]) -> tuple[float, float, float]:
    ln = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if ln < 1e-9:
        return (0.0, 1.0, 0.0)
    return (v[0] / ln, v[1] / ln, v[2] / ln)


def _cross(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def _rot_mat(rx_deg: float, ry_deg: float, rz_deg: float) -> np.ndarray:
    rx, ry, rz = math.radians(rx_deg), math.radians(ry_deg), math.radians(rz_deg)
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    mx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]], dtype=np.float64)
    my = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]], dtype=np.float64)
    mz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]], dtype=np.float64)
    return my @ mx @ mz


def _xform_pt(p: tuple[float, float, float], offset: tuple[float, float, float], rmat: np.ndarray | None) -> tuple[float, float, float]:
    if rmat is not None:
        v = rmat @ np.array(p, dtype=np.float64)
        return (float(v[0]) + offset[0], float(v[1]) + offset[1], float(v[2]) + offset[2])
    return (p[0] + offset[0], p[1] + offset[1], p[2] + offset[2])


def _xform_n(n: tuple[float, float, float], rmat: np.ndarray | None) -> tuple[float, float, float]:
    if rmat is not None:
        v = rmat @ np.array(n, dtype=np.float64)
        return _norm3((float(v[0]), float(v[1]), float(v[2])))
    return _norm3(n)


def recompute_crease_safe_normals(md: MeshData, min_weld_dot: float = 0.45) -> None:
    """Compute area-weighted face normals and weld across UV seams ONLY when normals agree (never flips thin rims)."""
    n_verts = len(md.positions)
    p_arr = np.array(md.positions, dtype=np.float64)
    orig_n = np.array(md.normals, dtype=np.float64)
    face_acc = np.zeros((n_verts, 3), dtype=np.float64)

    for ti in range(0, len(md.indices), 3):
        ia, ib, ic = md.indices[ti], md.indices[ti + 1], md.indices[ti + 2]
        fn = np.cross(p_arr[ib] - p_arr[ia], p_arr[ic] - p_arr[ia])
        # Keep orientation consistent with analytical vertex normals
        n_avg = orig_n[ia] + orig_n[ib] + orig_n[ic]
        if float(np.dot(fn, n_avg)) < 0.0:
            md.indices[ti + 1], md.indices[ti + 2] = ic, ib
            fn = -fn
        face_acc[ia] += fn
        face_acc[ib] += fn
        face_acc[ic] += fn

    # Spatial weld buckets respecting crease angle (dot >= min_weld_dot)
    buckets: dict[tuple[int, int, int], list[int]] = {}
    for vi, p in enumerate(md.positions):
        key = (round(p[0] * 18000.0), round(p[1] * 18000.0), round(p[2] * 18000.0))
        buckets.setdefault(key, []).append(vi)

    out_n = face_acc.copy()
    for _key, idxs in buckets.items():
        if len(idxs) <= 1:
            continue
        for vi in idxs:
            nv = orig_n[vi]
            acc = face_acc[vi].copy()
            for vj in idxs:
                if vj != vi and float(np.dot(nv, orig_n[vj])) >= min_weld_dot:
                    acc += face_acc[vj]
            out_n[vi] = acc

    lens = np.linalg.norm(out_n, axis=1, keepdims=True)
    # Fallback to analytical normals if any tiny face had near-zero area sum
    valid = lens[:, 0] > 1e-10
    final_n = orig_n.copy()
    final_n[valid] = out_n[valid] / lens[valid]
    md.normals = [tuple(map(float, row)) for row in final_n]


def finalize_mesh(md: MeshData, smooth: bool = True, weld: bool = True) -> MeshData:
    md.enforce_outward_winding_from_normals()
    if smooth:
        if weld:
            recompute_crease_safe_normals(md, min_weld_dot=0.45)
        else:
            md.recompute_smooth_normals(weld_positions=False)
        md.enforce_outward_winding_from_normals()
    return md


def add_lathe(
    md: MeshData,
    profile: list[tuple[float, float, float]],  # (radius, y, ao)
    segs: int = 36,
    offset: tuple[float, float, float] = (0.0, 0.0, 0.0),
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
    flute_amp: float = 0.0,
    flute_freq: int = 12,
    cap_bottom: bool = True,
    cap_top: bool = True,
    uv_v_scale: float = 1.0,
    invert_normals: bool = False,
) -> None:
    rmat = _rot_mat(*rot_deg) if rot_deg != (0.0, 0.0, 0.0) else None
    n_p = len(profile)
    # Precompute 2D profile outward (or inward if invert_normals) normals in (r, y)
    prof_n: list[tuple[float, float]] = []
    for i in range(n_p):
        if i == 0:
            dr = profile[1][0] - profile[0][0]
            dy = profile[1][1] - profile[0][1]
        elif i == n_p - 1:
            dr = profile[-1][0] - profile[-2][0]
            dy = profile[-1][1] - profile[-2][1]
        else:
            dr = profile[i + 1][0] - profile[i - 1][0]
            dy = profile[i + 1][1] - profile[i - 1][1]
        ln = math.sqrt(dr * dr + dy * dy) or 1.0
        nr, ny = dy / ln, -dr / ln
        if profile[i][0] < 1e-5 and i == 0:
            nr, ny = 0.0, -1.0
        elif profile[i][0] < 1e-5 and i == n_p - 1:
            nr, ny = 0.0, 1.0
        if invert_normals:
            nr, ny = -nr, -ny
        prof_n.append((nr, ny))

    grid: list[list[int]] = []
    for pi, (rad, py, ao) in enumerate(profile):
        v_c = (pi / max(1, n_p - 1)) * uv_v_scale
        nr, ny = prof_n[pi]
        row: list[int] = []
        for si in range(segs + 1):
            ang = (si / segs) * math.tau
            flute = 1.0 + flute_amp * math.sin(ang * flute_freq) if (flute_amp != 0.0 and rad > 0.002) else 1.0
            r_eff = max(0.0, rad * flute)
            ca, sa = math.cos(ang), math.sin(ang)
            pt = _xform_pt((r_eff * ca, py, r_eff * sa), offset, rmat)
            nm = _xform_n((nr * ca, ny, nr * sa), rmat)
            row.append(md.add_vertex(pt, nm, (si / float(segs), v_c), ao))
        grid.append(row)

    for pi in range(n_p - 1):
        for si in range(segs):
            md.add_quad(grid[pi][si], grid[pi][si + 1], grid[pi + 1][si + 1], grid[pi + 1][si], flip=(not invert_normals))

    if cap_bottom and profile[0][0] > 1e-5:
        bn = (0.0, 1.0, 0.0) if invert_normals else (0.0, -1.0, 0.0)
        c0 = md.add_vertex(_xform_pt((0.0, profile[0][1], 0.0), offset, rmat), _xform_n(bn, rmat), (0.5, 0.5), profile[0][2] * 0.75)
        for si in range(segs):
            md.add_tri(c0, grid[0][si], grid[0][si + 1], flip=invert_normals)

    if cap_top and profile[-1][0] > 1e-5:
        tn = (0.0, -1.0, 0.0) if invert_normals else (0.0, 1.0, 0.0)
        c1 = md.add_vertex(_xform_pt((0.0, profile[-1][1], 0.0), offset, rmat), _xform_n(tn, rmat), (0.5, 0.5), profile[-1][2])
        for si in range(segs):
            md.add_tri(c1, grid[-1][si], grid[-1][si + 1], flip=(not invert_normals))


def add_fluid_disc(
    md: MeshData,
    center: tuple[float, float, float],
    radius: float,
    r_rings: int = 10,
    a_segs: int = 36,
    ao_center: float = 0.78,
    ao_rim: float = 0.98,
) -> None:
    """High-resolution subdivided 3D disc surface for real-time dynamic_fluid_3d.gdshader vertex waves."""
    cx, cy, cz = center
    c_idx = md.add_vertex((cx, cy, cz), (0.0, 1.0, 0.0), (0.5, 0.5), ao_center)
    rings: list[list[int]] = []
    for ri in range(1, r_rings + 1):
        rf = ri / r_rings
        rad = radius * rf
        ao = ao_center + (ao_rim - ao_center) * rf
        row: list[int] = []
        for si in range(a_segs + 1):
            ang = (si / a_segs) * math.tau
            ca, sa = math.cos(ang), math.sin(ang)
            row.append(md.add_vertex(
                (cx + ca * rad, cy, cz + sa * rad),
                (0.0, 1.0, 0.0),
                (0.5 + 0.5 * rf * ca, 0.5 + 0.5 * rf * sa),
                ao,
            ))
        rings.append(row)
    for si in range(a_segs):
        md.add_tri(c_idx, rings[0][si + 1], rings[0][si], flip=False)
    for ri in range(r_rings - 1):
        for si in range(a_segs):
            md.add_quad(rings[ri][si], rings[ri][si + 1], rings[ri + 1][si + 1], rings[ri + 1][si], flip=True)


def add_ellipsoid(
    md: MeshData,
    center: tuple[float, float, float],
    radii: tuple[float, float, float],
    u_segs: int = 24,
    v_segs: int = 16,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ao_bot: float = 0.45,
    ao_top: float = 0.98,
    mod_fn=None,
) -> None:
    rmat = _rot_mat(*rot_deg) if rot_deg != (0.0, 0.0, 0.0) else None
    rx, ry, rz = radii
    grid: list[list[int]] = []
    for vi in range(v_segs + 1):
        vf = vi / v_segs
        phi = (vf - 0.5) * math.pi  # -pi/2 .. +pi/2
        cp, sp = math.cos(phi), math.sin(phi)
        ao = ao_bot + (ao_top - ao_bot) * vf
        row: list[int] = []
        for ui in range(u_segs + 1):
            uf = ui / u_segs
            theta = uf * math.tau
            ct, st = math.cos(theta), math.sin(theta)
            lx = rx * cp * ct
            ly = ry * sp
            lz = rz * cp * st
            if mod_fn is not None:
                lx, ly, lz, ao_m = mod_fn(lx, ly, lz, uf, vf, theta, phi)
                ao_here = ao * ao_m
            else:
                ao_here = ao
            pt = _xform_pt((lx, ly, lz), center, rmat)
            nm = _xform_n((cp * ct / max(rx, 1e-4), sp / max(ry, 1e-4), cp * st / max(rz, 1e-4)), rmat)
            row.append(md.add_vertex(pt, nm, (uf, vf), ao_here))
        grid.append(row)
    for vi in range(v_segs):
        for ui in range(u_segs):
            md.add_quad(grid[vi][ui], grid[vi][ui + 1], grid[vi + 1][ui + 1], grid[vi + 1][ui], flip=False)


def add_rounded_box(
    md: MeshData,
    center: tuple[float, float, float],
    half: tuple[float, float, float],
    bevel: float = 0.0022,
    subdiv: int = 4,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ao_bot: float = 0.52,
    ao_top: float = 0.96,
    sculpt_fn=None,
) -> None:
    """Subdivided rounded/chamfered prism mapped smoothly from a cube sphere projection."""
    rmat = _rot_mat(*rot_deg) if rot_deg != (0.0, 0.0, 0.0) else None
    hx, hy, hz = max(half[0] - bevel, 1e-4), max(half[1] - bevel, 1e-4), max(half[2] - bevel, 1e-4)

    # 6 cube faces mapped into inner box + smooth bevel normal offset
    face_axes = [
        ((0, 0, 1), (1, 0, 0), (0, 1, 0)),
        ((0, 0, -1), (-1, 0, 0), (0, 1, 0)),
        ((1, 0, 0), (0, 0, -1), (0, 1, 0)),
        ((-1, 0, 0), (0, 0, 1), (0, 1, 0)),
        ((0, 1, 0), (1, 0, 0), (0, 0, -1)),
        ((0, -1, 0), (1, 0, 0), (0, 0, 1)),
    ]
    n = max(2, subdiv)
    for fn, ax_u, ax_v in face_axes:
        grid: list[list[int]] = []
        for iv in range(n + 1):
            v01 = iv / n
            sv = v01 * 2.0 - 1.0
            row: list[int] = []
            for iu in range(n + 1):
                u01 = iu / n
                su = u01 * 2.0 - 1.0
                cx = fn[0] + ax_u[0] * su + ax_v[0] * sv
                cy = fn[1] + ax_u[1] * su + ax_v[1] * sv
                cz = fn[2] + ax_u[2] * su + ax_v[2] * sv
                # Inner clamped core + smooth bevel vector
                ix = max(-1.0, min(1.0, cx)) * hx
                iy = max(-1.0, min(1.0, cy)) * hy
                iz = max(-1.0, min(1.0, cz)) * hz
                # Symmetric face-independent bevel normal offset so adjacent faces share IDENTICAL edge vertices & normals
                t_edge = 0.82
                ex = cx - max(-t_edge, min(t_edge, cx))
                ey = cy - max(-t_edge, min(t_edge, cy))
                ez = cz - max(-t_edge, min(t_edge, cz))
                dx, dy, dz = _norm3((ex, ey, ez))
                px = ix + dx * bevel
                py = iy + dy * bevel
                pz = iz + dz * bevel
                ao_here = ao_bot + (ao_top - ao_bot) * ((py / max(half[1], 1e-4)) * 0.5 + 0.5)
                if sculpt_fn is not None:
                    px, py, pz, ao_m = sculpt_fn(px, py, pz)
                    ao_here *= ao_m
                pt = _xform_pt((px, py, pz), center, rmat)
                nm = _xform_n((dx, dy, dz), rmat)
                row.append(md.add_vertex(pt, nm, (u01, 1.0 - v01), ao_here))
            grid.append(row)
        for iv in range(n):
            for iu in range(n):
                md.add_quad(grid[iv][iu], grid[iv][iu + 1], grid[iv + 1][iu + 1], grid[iv + 1][iu], flip=False)


def add_swept_3d(
    md: MeshData,
    pts: list[tuple[float, float, float]],
    radii: list[float],
    segs: int = 12,
    aspect_b: float = 1.0,
    closed_caps: bool = True,
    ao_ends: float = 0.45,
) -> None:
    """Parallel-transport 3D curve sweep (no gimbal locks on any 3D curve)."""
    rings: list[list[int]] = []
    n_pts = len(pts)
    prev_n: tuple[float, float, float] | None = None
    for pi, p in enumerate(pts):
        if pi == 0:
            tan = (pts[1][0] - p[0], pts[1][1] - p[1], pts[1][2] - p[2])
        elif pi == n_pts - 1:
            tan = (p[0] - pts[pi - 1][0], p[1] - pts[pi - 1][1], p[2] - pts[pi - 1][2])
        else:
            tan = (pts[pi + 1][0] - pts[pi - 1][0], pts[pi + 1][1] - pts[pi - 1][1], pts[pi + 1][2] - pts[pi - 1][2])
        t_dir = _norm3(tan)
        if prev_n is None:
            ref = (0.0, 1.0, 0.0) if abs(t_dir[1]) < 0.88 else (1.0, 0.0, 0.0)
            n_dir = _norm3(_cross(ref, t_dir))
        else:
            # Project previous normal perpendicular to new tangent
            dot_val = prev_n[0] * t_dir[0] + prev_n[1] * t_dir[1] + prev_n[2] * t_dir[2]
            proj = (prev_n[0] - dot_val * t_dir[0], prev_n[1] - dot_val * t_dir[1], prev_n[2] - dot_val * t_dir[2])
            n_dir = _norm3(proj)
        b_dir = _norm3(_cross(t_dir, n_dir))
        prev_n = n_dir

        r = radii[pi]
        v_c = pi / max(1, n_pts - 1)
        end_fade = min(1.0, min(pi, n_pts - 1 - pi) / 2.0)
        ao_v = ao_ends + (0.95 - ao_ends) * end_fade
        ring: list[int] = []
        for si in range(segs + 1):
            a = (si / segs) * math.tau
            ca, sa = math.cos(a), math.sin(a)
            dx = (n_dir[0] * ca + b_dir[0] * sa * aspect_b) * r
            dy = (n_dir[1] * ca + b_dir[1] * sa * aspect_b) * r
            dz = (n_dir[2] * ca + b_dir[2] * sa * aspect_b) * r
            n_out = _norm3((n_dir[0] * ca + b_dir[0] * sa, n_dir[1] * ca + b_dir[1] * sa, n_dir[2] * ca + b_dir[2] * sa))
            ring.append(md.add_vertex((p[0] + dx, p[1] + dy, p[2] + dz), n_out, (si / float(segs), v_c * 2.0), ao_v))
        rings.append(ring)

    for pi in range(n_pts - 1):
        for si in range(segs):
            md.add_quad(rings[pi][si], rings[pi][si + 1], rings[pi + 1][si + 1], rings[pi + 1][si], flip=False)

    if closed_caps:
        t0 = _norm3((pts[0][0] - pts[1][0], pts[0][1] - pts[1][1], pts[0][2] - pts[1][2]))
        t1 = _norm3((pts[-1][0] - pts[-2][0], pts[-1][1] - pts[-2][1], pts[-1][2] - pts[-2][2]))
        c0 = md.add_vertex(pts[0], t0, (0.5, 0.5), ao_ends)
        c1 = md.add_vertex(pts[-1], t1, (0.5, 0.5), ao_ends)
        for si in range(segs):
            md.add_tri(c0, rings[0][si], rings[0][si + 1], flip=False)
            md.add_tri(c1, rings[-1][si], rings[-1][si + 1], flip=True)


def add_torus(
    md: MeshData,
    center: tuple[float, float, float],
    major_r: float,
    minor_r: float,
    maj_segs: int = 24,
    min_segs: int = 10,
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
    ao_val: float = 0.85,
) -> None:
    rmat = _rot_mat(*rot_deg) if rot_deg != (0.0, 0.0, 0.0) else None
    grid: list[list[int]] = []
    for i in range(maj_segs + 1):
        u = i / maj_segs
        ang = u * math.tau
        ca, sa = math.cos(ang), math.sin(ang)
        row: list[int] = []
        for j in range(min_segs + 1):
            v = j / min_segs
            phi = v * math.tau
            cp, sp = math.cos(phi), math.sin(phi)
            rr = major_r + minor_r * cp
            lx = rr * ca
            ly = minor_r * sp
            lz = rr * sa
            pt = _xform_pt((lx, ly, lz), center, rmat)
            nm = _xform_n((cp * ca, sp, cp * sa), rmat)
            row.append(md.add_vertex(pt, nm, (u * 2.0, v), ao_val * (0.72 + 0.28 * max(0.0, sp))))
        grid.append(row)
    for i in range(maj_segs):
        for j in range(min_segs):
            md.add_quad(grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j], flip=False)


# ==============================================================================
# 2. HAND-INKED WOODCUT TEXTURES (PIL + NumPy)
# ==============================================================================

def _gen_ivory_bone_tex(path: Path) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    base = np.array([232.0, 214.0, 174.0], dtype=np.float32)
    swirl = np.sin(u * 14.0 + np.cos(v * 9.0) * 1.4) * 9.0 + np.cos(v * 22.0) * 5.0
    arr = np.clip(base[None, None, :] + swirl[..., None], 0, 255)
    # Warm sepia bevel darkening along borders
    edge = np.maximum(np.abs(u - 0.5), np.abs(v - 0.5)) * 2.0
    arr *= (1.0 - np.clip((edge - 0.72) / 0.28, 0.0, 1.0)[..., None] * 0.34)
    img = Image.fromarray(_add_paper_grain(arr, 0.025), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (56, 38, 22)
    # Hairline bone cracks & stippling
    for ci in range(18):
        px = int(RNG.integers(80, W - 80))
        py = int(RNG.integers(80, H - 80))
        pts = [(px, py)]
        for _ in range(5):
            px += int(RNG.integers(-28, 29))
            py += int(RNG.integers(-28, 29))
            pts.append((px, py))
        draw.line(pts, fill=ink, width=1)
    for d in range(-W, W, 18):
        draw.line([(d, H - 48), (d + 48, H)], fill=ink, width=1)
        draw.line([(d, 0), (d + 48, 48)], fill=ink, width=1)
    img.save(path, "PNG")


def _gen_leather_stitched_tex(path: Path, tint: tuple[float, float, float] = (108.0, 62.0, 36.0)) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array(tint, dtype=np.float32)
    fold = np.sin(u * 18.0 + np.sin(v * 11.0) * 1.8) * 14.0 + np.cos(v * 15.0) * 8.0
    arr += fold[..., None]
    arr *= (0.78 + 0.22 * np.sin(v * math.pi))[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.032), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (30, 18, 12)
    stitch = (224, 186, 120)
    # Stitched leather borders & woodcut hatch folds
    for sy in (56, H - 56):
        draw.line([(0, sy), (W, sy)], fill=ink, width=4)
        for sx in range(12, W, 28):
            draw.line([(sx, sy - 10), (sx + 14, sy - 10)], fill=stitch, width=3)
    for _ in range(380):
        px = int(RNG.integers(10, W - 10))
        py = int(RNG.integers(70, H - 70))
        draw.line([(px, py), (px + int(RNG.integers(-12, 13)), py + int(RNG.integers(8, 22)))], fill=ink, width=1)
    img.save(path, "PNG")


def _gen_slate_stone_tex(path: Path) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([76.0, 82.0, 92.0], dtype=np.float32)
    strata = np.sin(v * 24.0 + np.sin(u * 9.0) * 2.1) * 14.0 + np.cos(u * 31.0 - v * 17.0) * 7.0
    arr += strata[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.035), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (18, 20, 26)
    hi = (142, 152, 168)
    for _ in range(44):
        px, py = int(RNG.integers(0, W)), int(RNG.integers(0, H))
        pts = [(px, py)]
        for _ in range(6):
            px += int(RNG.integers(-45, 46))
            py += int(RNG.integers(-35, 36))
            pts.append((px, py))
        draw.line(pts, fill=ink, width=2)
        draw.line([(a + 2, b + 1) for a, b in pts], fill=hi, width=1)
    img.save(path, "PNG")


def _gen_rune_glow_tex(path: Path) -> None:
    W, H = 512, 512
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([72.0, 212.0, 252.0], dtype=np.float32)
    pulse = np.sin(x * 0.05) * np.cos(y * 0.05) * 28.0
    arr += pulse[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.02), mode="RGB")
    draw = ImageDraw.Draw(img)
    for r in range(20, 250, 34):
        draw.ellipse([256 - r, 256 - r, 256 + r, 256 + r], outline=(210, 248, 255), width=3)
    img.save(path, "PNG")


def _gen_fire_rune_tex(path: Path) -> None:
    """Molten orange-gold ember glow texture for flat Slate Fire Rune."""
    W, H = 512, 512
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    heat = 0.5 + 0.5 * np.sin(u * 22.0 + np.cos(v * 18.0))
    arr[..., 0] = 248.0 + heat * 7.0
    arr[..., 1] = 112.0 + heat * 96.0
    arr[..., 2] = 18.0 + (heat ** 2) * 76.0
    img = Image.fromarray(_add_paper_grain(arr, 0.025), mode="RGB")
    draw = ImageDraw.Draw(img)
    for r in range(24, 240, 32):
        draw.ellipse([256 - r, 256 - r, 256 + r, 256 + r], outline=(255, 224, 128), width=2)
    img.save(path, "PNG")


def _gen_ornate_gold_goblet_tex(path: Path) -> None:
    """Rich 24k burnished gold texture with bold engraved gothic scrollwork and woodcut crosshatching."""
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    brushed = np.sin(u * 36.0 + np.cos(v * 14.0) * 1.4) * 14.0 + np.cos(v * 24.0) * 10.0
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[..., 0] = 228.0 + brushed
    arr[..., 1] = 172.0 + brushed * 0.85
    arr[..., 2] = 52.0 + brushed * 0.35
    img = Image.fromarray(_add_paper_grain(arr, 0.022), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (48, 28, 10)
    hi = (254, 232, 138)
    for ry in (78, 118, H // 2 - 20, H // 2 + 20, H - 122, H - 82):
        draw.line([(0, ry), (W, ry)], fill=ink, width=4)
        draw.line([(0, ry + 6), (W, ry + 6)], fill=hi, width=3)
    for ax in range(0, W, 64):
        draw.arc([ax, 132, ax + 64, 340], start=180, end=360, fill=ink, width=4)
        draw.arc([ax + 4, 136, ax + 60, 336], start=180, end=360, fill=hi, width=2)
        draw.arc([ax, H - 340, ax + 64, H - 132], start=0, end=180, fill=ink, width=4)
    for sx in range(0, W, 16):
        draw.line([(sx, 360), (sx + 24, 460)], fill=(120, 76, 22), width=1)
        draw.line([(sx + 24, 360), (sx, 460)], fill=(120, 76, 22), width=1)
    img.save(path, "PNG")


def _gen_silver_filigree_tex(path: Path) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([196.0, 184.0, 158.0], dtype=np.float32)
    dimp = np.sin(u * 42.0) * np.cos(v * 36.0) * 18.0
    arr += dimp[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.024), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (36, 26, 20)
    gold = (224, 182, 86)
    for ry in (84, 112, H // 2, H - 112, H - 84):
        draw.line([(0, ry), (W, ry)], fill=ink, width=3)
        draw.line([(0, ry + 5), (W, ry + 5)], fill=gold, width=2)
    # Gothic arch engravings
    for ax in range(0, W, 64):
        draw.arc([ax, 140, ax + 64, 340], start=180, end=360, fill=ink, width=3)
        draw.arc([ax, H - 340, ax + 64, H - 140], start=0, end=180, fill=ink, width=3)
    img.save(path, "PNG")


def _gen_blood_wine_tex(path: Path) -> None:
    W, H = 512, 512
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    r = np.sqrt(((x / W) - 0.5) ** 2 + ((y / H) - 0.5) ** 2)
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[..., 0] = 164.0 - r * 110.0 + np.sin(r * 45.0) * 16.0
    arr[..., 1] = 18.0 + np.sin(r * 45.0) * 6.0
    arr[..., 2] = 26.0
    img = Image.fromarray(_add_paper_grain(arr, 0.02), mode="RGB")
    draw = ImageDraw.Draw(img)
    for rr in range(42, 230, 38):
        draw.arc([256 - rr, 256 - rr, 256 + rr, 256 + rr], start=20, end=210, fill=(240, 120, 110), width=2)
    img.save(path, "PNG")


def _gen_whetstone_granite_tex(path: Path) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([128.0, 124.0, 114.0], dtype=np.float32)
    wear = np.exp(-((v - 0.5) / 0.22) ** 2) * 32.0
    arr -= wear[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.045), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (36, 32, 28)
    for _ in range(700):
        px, py = int(RNG.integers(0, W)), int(RNG.integers(0, H))
        draw.ellipse([px, py, px + int(RNG.integers(2, 6)), py + int(RNG.integers(1, 4))], fill=ink)
    for sx in range(40, W - 40, 26):
        draw.line([(sx, 260), (sx + 48, 760)], fill=(54, 48, 42), width=1)
    img.save(path, "PNG")


def _gen_forged_steel_tex(path: Path) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    # Clean brushed carbon-steel sheen + subtle hammer grain (no wavy zebra bands)
    ridge = 1.0 - np.abs(u - 0.5) * 1.15
    brush = np.sin(v * 280.0 + u * 8.0) * 4.0 + np.sin(u * 42.0) * 5.0
    base_v = 172.0 + ridge * 34.0 + brush
    arr[..., 0] = base_v - 4.0
    arr[..., 1] = base_v + 2.0
    arr[..., 2] = base_v + 12.0
    img = Image.fromarray(_add_paper_grain(arr, 0.025), mode="RGB")
    draw = ImageDraw.Draw(img)
    draw.line([(W // 2, 0), (W // 2, H)], fill=(54, 58, 68), width=5)
    for edge_x in (64, W - 64):
        draw.line([(edge_x, 0), (edge_x, H)], fill=(230, 238, 248), width=3)
    for hy in range(28, H, 30):
        draw.line([(W // 2 - 22, hy), (W // 2 + 22, hy + 12)], fill=(76, 82, 94), width=1)
    img.save(path, "PNG")


def _gen_gold_sand_tex(path: Path) -> None:
    W, H = 512, 512
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([232.0, 186.0, 74.0], dtype=np.float32)
    ripple = np.sin(v * 42.0 + np.sin(u * 12.0)) * 18.0
    arr += ripple[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.045), mode="RGB")
    draw = ImageDraw.Draw(img)
    for _ in range(500):
        px, py = int(RNG.integers(0, W)), int(RNG.integers(0, H))
        draw.point((px, py), fill=(116, 78, 22))
        draw.point((min(W - 1, px + 1), py), fill=(252, 232, 148))
    img.save(path, "PNG")


def _gen_glass_ink_tex(path: Path) -> None:
    W, H = 512, 512
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u = x / W
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([176.0, 214.0, 224.0], dtype=np.float32)
    rib = np.sin(u * math.tau * 12.0) * 18.0
    arr += rib[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.015), mode="RGB")
    draw = ImageDraw.Draw(img)
    for rx in range(24, W, 42):
        draw.line([(rx, 0), (rx, H)], fill=(238, 250, 255), width=2)
    img.save(path, "PNG")


def _gen_florin_gold_tex(path: Path) -> None:
    W, H = 512, 512
    img = Image.new("RGB", (W, H), (226, 178, 56))
    draw = ImageDraw.Draw(img)
    ink = (54, 34, 14)
    hi = (250, 226, 134)
    draw.ellipse([18, 18, W - 18, H - 18], outline=ink, width=10)
    draw.ellipse([38, 38, W - 38, H - 38], outline=hi, width=5)
    for a_deg in range(0, 360, 12):
        a = math.radians(a_deg)
        x0, y0 = 256 + math.cos(a) * 204, 256 + math.sin(a) * 204
        x1, y1 = 256 + math.cos(a) * 224, 256 + math.sin(a) * 224
        draw.line([(x0, y0), (x1, y1)], fill=ink, width=3)
    # Central stamped crown
    pts = [(190, 290), (176, 210), (220, 245), (256, 182), (292, 245), (336, 210), (322, 290)]
    draw.polygon(pts, fill=hi, outline=ink)
    draw.line(pts + [pts[0]], fill=ink, width=6)
    Image.fromarray(_add_paper_grain(np.array(img), 0.024), mode="RGB").save(path, "PNG")


def _gen_cracked_bronze_tex(path: Path) -> None:
    """Clean weathered cast-bronze woodcut texture with subtle verdigris crown/lip & fine hatching (zero band bugs)."""
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    grain = np.sin(u * 26.0 + np.cos(v * 18.0) * 1.4) * 11.0 + np.cos((u - v) * 44.0) * 6.0
    patina = np.clip((np.sin(u * 9.0 + np.cos(v * 7.0) * 2.0) * 0.5 + 0.3) * (0.25 + 0.55 * (1.0 - np.sin(v * math.pi))), 0.0, 0.55)[..., None]
    bronze = np.array([176.0, 124.0, 60.0], dtype=np.float32) + grain[..., None]
    verd = np.array([74.0, 132.0, 110.0], dtype=np.float32)
    arr = bronze * (1.0 - patina) + verd * patina
    img = Image.fromarray(_add_paper_grain(arr, 0.022), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (30, 20, 12)
    hi = (228, 178, 96)
    # Fine diagonal woodcut cross-hatching + subtle gothic frieze borders
    for hx in range(0, W, 20):
        draw.line([(hx, 120), (hx + 36, 900)], fill=(86, 58, 28), width=1)
    for band_y in (176, 842):
        draw.line([(0, band_y), (W, band_y)], fill=ink, width=4)
        draw.line([(0, band_y + 5), (W, band_y + 5)], fill=hi, width=2)
    for ax in range(0, W, 64):
        draw.arc([ax, 184, ax + 64, 248], start=0, end=180, fill=ink, width=3)
    # Crisp jagged toll-bell fissure
    cx, cy = 440, 280
    c_pts = [(cx, cy)]
    for _step in range(10):
        cx += int(RNG.integers(-18, 22))
        cy += 58
        c_pts.append((cx, cy))
    draw.line(c_pts, fill=ink, width=6)
    draw.line([(a + 2, b) for a, b in c_pts], fill=(54, 186, 196), width=2)
    img.save(path, "PNG")


def _gen_ember_coal_tex(path: Path) -> None:
    W, H = 512, 512
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    heat = np.clip(np.sin(u * 22.0) * np.cos(v * 20.0) * 0.5 + 0.5, 0.0, 1.0)[..., None]
    charcoal = np.array([42.0, 24.0, 20.0], dtype=np.float32)
    ember = np.array([252.0, 118.0, 24.0], dtype=np.float32)
    arr = charcoal * (1.0 - heat * 0.72) + ember * (heat * 0.72)
    img = Image.fromarray(_add_paper_grain(arr, 0.03), mode="RGB")
    draw = ImageDraw.Draw(img)
    for _ in range(90):
        px, py = int(RNG.integers(20, W - 20)), int(RNG.integers(20, H - 20))
        draw.line([(px, py), (px + int(RNG.integers(-30, 31)), py + int(RNG.integers(-30, 31)))], fill=(255, 210, 96), width=2)
    img.save(path, "PNG")


def _gen_ember_plume_tex(path: Path) -> None:
    W, H = 512, 512
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    v = y / H
    # Bright yellow-orange at bottom/core -> deep crimson at tips
    bot = np.array([255.0, 208.0, 64.0], dtype=np.float32)
    top = np.array([196.0, 34.0, 22.0], dtype=np.float32)
    t = np.clip(1.0 - v, 0.0, 1.0)[..., None]
    arr = bot * (1.0 - t) + top * t
    img = Image.fromarray(_add_paper_grain(arr, 0.022), mode="RGB")
    draw = ImageDraw.Draw(img)
    for fx in range(24, W, 34):
        pts = [(fx + int(math.sin(py * 0.03 + fx) * 14.0), py) for py in range(0, H + 16, 16)]
        draw.line(pts, fill=(84, 16, 12), width=2)
    img.save(path, "PNG")


# ==============================================================================
# 3. THE 9 SCULPTED RELICS + HAND-DRAWN OATH BLADE
# ==============================================================================

def build_trelic_hollow_mask() -> list[MeshData]:
    # Loaded Bone Dice — watertight double-walled carved leather dice cup + brass rim hoop + 2 beveled ivory dice
    cup = MeshData("CupRim")
    # Outer leather wall ascending +Y
    add_lathe(cup, [
        (0.032, 0.000, 0.40), (0.0345, 0.004, 0.75), (0.0338, 0.011, 0.92), (0.0315, 0.0145, 0.98)
    ], segs=40, cap_bottom=True, cap_top=False, invert_normals=False)
    # Inner leather cavity ascending +Y (strictly inward normals -> zero transparent walls!)
    add_lathe(cup, [
        (0.025, 0.0045, 0.35), (0.0265, 0.010, 0.65), (0.0275, 0.0145, 0.90)
    ], segs=40, cap_bottom=True, cap_top=False, invert_normals=True)

    dice = MeshData("BoneDice")
    pips = MeshData("PipBowls")
    brass = MeshData("BrassBrackets")
    # Solid rolled brass lip collar sealing top edge of the leather cup + 8 brass studs
    add_torus(brass, (0.0, 0.0145, 0.0), 0.0295, 0.0022, 40, 10, ao_val=0.92)
    for si in range(8):
        ang = si * (math.tau / 8.0)
        add_ellipsoid(brass, (math.cos(ang) * 0.0342, 0.0075, math.sin(ang) * 0.0342), (0.0018, 0.0018, 0.0018), 8, 6)

    dice_specs = [
        ((-0.011, 0.022, 0.004), (10.0, 24.0, -8.0), 0.0165),
        ((0.011, 0.053, -0.004), (-16.0, -34.0, 18.0), 0.0158),
    ]
    pip_layouts = [
        # top (+Y), front (+Z), right (+X)
        ([(0, 0), (-0.48, -0.48), (0.48, 0.48), (-0.48, 0.48), (0.48, -0.48)], [(-0.42, -0.42), (0.42, 0.42)], [(-0.42, -0.42), (0, 0), (0.42, 0.42)]),
        ([(0, 0)], [(-0.44, -0.44), (0.44, -0.44), (-0.44, 0.44), (0.44, 0.44), (-0.44, 0.0), (0.44, 0.0)], [(-0.42, -0.42), (0.42, 0.42), (0, 0)]),
    ]
    for di, (d_pos, d_rot, hs) in enumerate(dice_specs):
        rmat = _rot_mat(*d_rot)
        add_rounded_box(dice, d_pos, (hs, hs, hs), bevel=0.0038, subdiv=6, rot_deg=d_rot, ao_bot=0.62, ao_top=0.98)
        # Carved pips sitting slightly recessed on faces
        top_p, fr_p, rt_p = pip_layouts[di]
        for u, v in top_p:
            lp = _xform_pt((u * hs * 0.92, hs * 0.99, v * hs * 0.92), d_pos, rmat)
            add_ellipsoid(pips, lp, (0.0032, 0.0012, 0.0032), 10, 6, rot_deg=d_rot, ao_bot=0.25, ao_top=0.65)
        for u, v in fr_p:
            lp = _xform_pt((u * hs * 0.92, v * hs * 0.92, hs * 0.99), d_pos, rmat)
            add_ellipsoid(pips, lp, (0.0030, 0.0030, 0.0012), 10, 6, rot_deg=d_rot, ao_bot=0.25, ao_top=0.65)
        for u, v in rt_p:
            lp = _xform_pt((hs * 0.99, v * hs * 0.92, u * hs * 0.92), d_pos, rmat)
            add_ellipsoid(pips, lp, (0.0012, 0.0030, 0.0030), 10, 6, rot_deg=d_rot, ao_bot=0.25, ao_top=0.65)
        # Inlaid brass corner studs on dice corners
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    cp = _xform_pt((sx * hs * 0.78, sy * hs * 0.78, sz * hs * 0.78), d_pos, rmat)
                    add_ellipsoid(brass, cp, (0.0026, 0.0026, 0.0026), 8, 6, ao_bot=0.5, ao_top=1.0)

    return [finalize_mesh(cup), finalize_mesh(dice), finalize_mesh(pips), finalize_mesh(brass)]


def build_trelic_star_bow() -> list[MeshData]:
    # Arcane Slate Rune — natural chiseled flat slate stone resting on coaster + recessed glowing FIRE rune on top face
    slate = MeshData("SlateStoneFlat")
    def sculpt_flat_stone(px: float, py: float, pz: float) -> tuple[float, float, float, float]:
        ang = math.atan2(pz, px)
        r_raw = math.hypot(px / 0.032, pz / 0.024)
        # Organic multi-faceted chiseled rock perimeter & natural slate cleavage layers
        edge_var = 0.88 + 0.12 * math.sin(ang * 3.0 + 0.6) + 0.07 * math.cos(ang * 5.0 - 0.4)
        chisel = 0.0012 * math.sin(px * 190.0 + pz * 160.0)
        slope = 1.0 - 0.12 * _clamp01((py + 0.008) / 0.016)
        ao = 0.46 + 0.54 * _clamp01((py + 0.008) / 0.016)
        if py > 0.0055 and r_raw < 0.72:
            # Slight shallow bowl concavity on carved top face
            ao *= 0.84
        return (px * edge_var * slope + chisel, py + 0.0007 * math.sin(ang * 4.0), pz * edge_var * slope + chisel * 0.5, ao)

    add_rounded_box(slate, (0.0, 0.009, 0.0), (0.032, 0.0085, 0.024), bevel=0.0028, subdiv=10, rot_deg=(0.0, 12.0, -2.5), sculpt_fn=sculpt_flat_stone)
    # Smaller companion flat slate stone wedge tucked beside main slab
    add_rounded_box(slate, (-0.021, 0.006, 0.014), (0.013, 0.0055, 0.011), bevel=0.0020, subdiv=5, rot_deg=(3.0, -28.0, 5.0), ao_bot=0.35, ao_top=0.88)

    glyphs = MeshData("FireRuneGlyph")
    rmat = _rot_mat(0.0, 12.0, -2.5)
    off = (0.0, 0.009, 0.0)
    top_y = 0.0090
    # Crisp Norse fire-sigil rune carved flush on the upper slate face + 3 glowing hairline ember fissures
    rune_strokes = [
        ([(0.0, top_y, -0.014), (0.0, top_y + 0.0005, 0.014)], [0.0021, 0.0021]),
        ([(-0.011, top_y, -0.003), (0.0, top_y + 0.0005, -0.011), (0.011, top_y, -0.002)], [0.0017, 0.0021, 0.0017]),
        ([(-0.012, top_y, 0.006), (0.0, top_y + 0.0005, -0.001), (0.012, top_y, 0.007)], [0.0016, 0.0020, 0.0016]),
        ([(-0.008, top_y, 0.012), (0.009, top_y, 0.012)], [0.0015, 0.0015]),
        # Radiating glowing ember fissures into the stone edge
        ([(-0.012, top_y - 0.0004, -0.004), (-0.021, top_y - 0.0008, -0.009)], [0.0011, 0.0006]),
        ([(0.012, top_y - 0.0004, 0.007), (0.022, top_y - 0.0008, 0.011)], [0.0011, 0.0006]),
    ]
    for pts_raw, rads in rune_strokes:
        pts_x = [_xform_pt(p, off, rmat) for p in pts_raw]
        add_swept_3d(glyphs, pts_x, rads, segs=8, aspect_b=0.55)

    return [finalize_mesh(slate), finalize_mesh(glyphs)]


def build_trelic_blood_seal() -> list[MeshData]:
    # Crimson Blood Goblet — rich ornate 24k GOLD Gothic chalice with bold gold ribs, crown rim studs, larger ruby settings & live fluid
    body = MeshData("GobletBody")
    outer_profile = [
        (0.0305, 0.000, 0.38), (0.0315, 0.0045, 0.78), (0.0230, 0.010, 0.68),
        (0.0124, 0.016, 0.52), (0.0092, 0.023, 0.80),
        # Bold ornate stem knop
        (0.0160, 0.029, 0.96), (0.0182, 0.032, 1.00), (0.0155, 0.0355, 0.94),
        (0.0092, 0.041, 0.72), (0.0108, 0.047, 0.58),
        # Deeply fluted Gothic gold cup bowl
        (0.0210, 0.054, 0.72), (0.0285, 0.064, 0.90), (0.0324, 0.076, 0.97),
        (0.0352, 0.088, 1.00), (0.0362, 0.092, 0.96),
    ]
    add_lathe(body, outer_profile, segs=44, flute_amp=0.052, flute_freq=10, cap_bottom=True, cap_top=False, uv_v_scale=1.6, invert_normals=False)
    inner_profile = [
        (0.0225, 0.064, 0.25), (0.0265, 0.074, 0.38), (0.0294, 0.085, 0.56), (0.0308, 0.092, 0.78)
    ]
    add_lathe(body, inner_profile, segs=44, cap_bottom=True, cap_top=False, invert_normals=True)
    # Bold sculpted golden crown lip, stem collar & stepped foot torus
    add_torus(body, (0.0, 0.092, 0.0), 0.0334, 0.0033, 44, 14, ao_val=0.98)
    add_torus(body, (0.0, 0.053, 0.0), 0.0196, 0.0030, 32, 12, ao_val=0.80)
    add_torus(body, (0.0, 0.032, 0.0), 0.0180, 0.0026, 28, 10, ao_val=0.92)
    add_torus(body, (0.0, 0.0045, 0.0), 0.0315, 0.0025, 40, 12, ao_val=0.86)
    # 12 embossed gold rim studs + 6 sculpted vertical gold buttress ribs along cup & foot
    for si in range(12):
        sa = si * (math.tau / 12.0)
        add_ellipsoid(body, (math.cos(sa) * 0.0366, 0.090, math.sin(sa) * 0.0366), (0.0024, 0.0026, 0.0024), 10, 8)
    for ri in range(6):
        ra = ri * (math.tau / 6.0) + 0.52
        rib_pts = [
            (math.cos(ra) * 0.0110, 0.045, math.sin(ra) * 0.0110),
            (math.cos(ra) * 0.0238, 0.055, math.sin(ra) * 0.0238),
            (math.cos(ra) * 0.0328, 0.070, math.sin(ra) * 0.0328),
            (math.cos(ra) * 0.0364, 0.088, math.sin(ra) * 0.0364),
        ]
        add_swept_3d(body, rib_pts, [0.0020, 0.0025, 0.0027, 0.0018], segs=8)

    rubies = MeshData("RubyGems")
    for gi in range(4):
        ang = gi * (math.pi * 0.5) + 0.39
        gx, gz = math.cos(ang) * 0.0342, math.sin(ang) * 0.0342
        add_ellipsoid(rubies, (gx, 0.072, gz), (0.0056, 0.0078, 0.0056), 14, 10, ao_bot=0.45, ao_top=1.0)
        add_torus(body, (gx * 0.96, 0.072, gz * 0.96), 0.0068, 0.0022, 20, 10, rot_deg=(0.0, -math.degrees(ang), 90.0), ao_val=0.48)
        for ci in (-1.0, 1.0):
            ca = ang + ci * 0.16
            claw = [
                (math.cos(ca) * 0.0308, 0.064, math.sin(ca) * 0.0308),
                (math.cos(ca) * 0.0384, 0.072, math.sin(ca) * 0.0384),
                (math.cos(ang) * 0.0366, 0.080, math.sin(ang) * 0.0366),
            ]
            add_swept_3d(body, claw, [0.0018, 0.0016, 0.0011], segs=8)

    wine = MeshData("WineDome")
    # Clean dynamic liquid surface mesh (no frozen stalactite drips — RelicLivingFx animates waves + falling droplets!)
    add_fluid_disc(wine, (0.0, 0.0885, 0.0), 0.0296, r_rings=10, a_segs=36, ao_center=0.72, ao_rim=0.98)

    wax = MeshData("WaxRibbon")
    add_ellipsoid(wax, (0.0, 0.031, 0.0138), (0.0068, 0.0068, 0.0028), 14, 8, ao_bot=0.5, ao_top=0.98)
    for side in (-1.0, 1.0):
        rib = [
            (side * 0.002, 0.028, 0.0128),
            (side * 0.009, 0.020, 0.0178),
            (side * 0.013, 0.012, 0.0212),
            (side * 0.015, 0.005, 0.0195),
        ]
        add_swept_3d(wax, rib, [0.0025, 0.0022, 0.0020, 0.0015], segs=8, aspect_b=0.35)

    return [finalize_mesh(body), finalize_mesh(rubies), finalize_mesh(wine), finalize_mesh(wax)]


def build_trelic_iron_chain() -> list[MeshData]:
    # Executioner's Whetstone & Broad Cleaver — iron-clamped walnut cradle + beveled granite whetstone + broad steel executioner's blade
    cradle = MeshData("TimberCradle")
    add_rounded_box(cradle, (0.0, 0.007, 0.0), (0.034, 0.007, 0.023), bevel=0.0020, subdiv=5, ao_bot=0.32, ao_top=0.88)
    for sx in (-0.026, 0.026):
        add_rounded_box(cradle, (sx, 0.016, 0.0), (0.006, 0.008, 0.021), bevel=0.0016, subdiv=4, ao_bot=0.42, ao_top=0.92)

    bands = MeshData("IronBands")
    for sx in (-0.026, 0.026):
        add_rounded_box(bands, (sx, 0.015, 0.0215), (0.0045, 0.009, 0.0018), bevel=0.0008, subdiv=3)
        add_rounded_box(bands, (sx, 0.015, -0.0215), (0.0045, 0.009, 0.0018), bevel=0.0008, subdiv=3)

    stone = MeshData("WhetstoneBlock")
    def whet_wear(px, py, pz):
        if py > 0.0:
            dish = 0.0034 * math.exp(-(px / 0.019) ** 2) * math.exp(-(pz / 0.011) ** 2)
            return (px, py - dish, pz, 0.56 if dish > 0.0014 else 0.94)
        return (px, py, pz, 0.50)
    add_rounded_box(stone, (0.0, 0.021, 0.0), (0.027, 0.0095, 0.0165), bevel=0.0024, subdiv=8, rot_deg=(0.0, 6.0, -3.0), sculpt_fn=whet_wear)

    strop = MeshData("LeatherStrop")
    add_rounded_box(strop, (0.004, 0.014, 0.019), (0.024, 0.0024, 0.0065), bevel=0.0009, subdiv=4, rot_deg=(0.0, -8.0, 0.0))

    blade = MeshData("ExecutionBlade")
    guard = MeshData("DaggerGuard")
    # Broad heavy executioner's headsman cleaver-dagger angled cleanly across the honed stone
    b_rot = (14.0, -16.0, 38.0)
    b_off = (-0.004, 0.056, 0.002)
    rmat = _rot_mat(*b_rot)
    def exec_cleaver_mod(px, py, pz):
        t = _clamp01((py + 0.032) / 0.064)
        # Broad squared headsman profile: flare near upper shoulder then clip tip
        w_taper = (1.0 + 0.24 * math.sin(t * math.pi)) * (1.0 if t < 0.86 else max(0.28, 1.0 - (t - 0.86) / 0.14 * 0.72))
        edge_fade = max(0.22, 1.0 - (abs(px) / 0.010) ** 1.35)
        fuller = math.exp(-(px / 0.0026) ** 2) * (1.0 - max(0.0, t - 0.65) / 0.35)
        z_scale = max(0.20, edge_fade * (1.0 - 0.48 * fuller))
        return (px * w_taper, py, pz * z_scale, 0.70 if fuller > 0.35 else 0.98)
    add_rounded_box(blade, b_off, (0.0095, 0.032, 0.0028), bevel=0.0009, subdiv=8, rot_deg=b_rot, sculpt_fn=exec_cleaver_mod)

    g_pos = _xform_pt((0.0, -0.032, 0.0), b_off, rmat)
    add_swept_3d(guard, [_xform_pt((-0.017, -0.030, 0.0), b_off, rmat), g_pos, _xform_pt((0.017, -0.030, 0.0), b_off, rmat)], [0.0022, 0.0038, 0.0022], segs=8)
    h_pts = [_xform_pt((0.0, -0.034 - i * 0.0044, 0.0), b_off, rmat) for i in range(6)]
    add_swept_3d(strop, h_pts, [0.0038, 0.0034, 0.0038, 0.0035, 0.0038, 0.0032], segs=10)
    p_pos = _xform_pt((0.0, -0.059, 0.0), b_off, rmat)
    add_ellipsoid(guard, p_pos, (0.0062, 0.0068, 0.0062), 14, 10, rot_deg=b_rot)

    return [finalize_mesh(cradle), finalize_mesh(bands), finalize_mesh(stone), finalize_mesh(strop), finalize_mesh(blade), finalize_mesh(guard)]


def build_trelic_ash_glass() -> list[MeshData]:
    # Fate Hourglass — dark antique-bronze Gothic Hourglass with 4 claw feet, slender fluted colonnettes & finial spire
    frame = MeshData("HourglassFrame")
    # Tiered Gothic octagonal pedestal base (ascending +Y)
    add_lathe(frame, [
        (0.030, 0.000, 0.42), (0.031, 0.0035, 0.84), (0.027, 0.0075, 0.94),
        (0.022, 0.0105, 0.88), (0.024, 0.0125, 0.72),
    ], segs=24, flute_amp=0.03, flute_freq=8, cap_bottom=True, cap_top=True)
    # Tiered Gothic canopy crown top plate + pointed spire finial (strictly ascending +Y, min radius >= 0.0014)
    add_lathe(frame, [
        (0.023, 0.0835, 0.72), (0.025, 0.0855, 0.88), (0.031, 0.0890, 0.96),
        (0.028, 0.0925, 0.92), (0.015, 0.0945, 0.86), (0.007, 0.0975, 0.94),
        (0.0028, 0.1045, 0.98), (0.0014, 0.1095, 1.00),
    ], segs=24, flute_amp=0.03, flute_freq=8, cap_bottom=True, cap_top=True)
    # 4 sculpted Gothic claw feet & 4 slender fluted colonnettes (clean architectural proportions)
    for pi in range(4):
        ang = pi * (math.pi * 0.5) + math.pi * 0.25
        cx, cz = math.cos(ang) * 0.0248, math.sin(ang) * 0.0248
        fx, fz = math.cos(ang) * 0.0295, math.sin(ang) * 0.0295
        add_ellipsoid(frame, (fx, 0.0030, fz), (0.0042, 0.0032, 0.0042), 10, 8, ao_bot=0.4, ao_top=0.95)
        add_lathe(frame, [
            (0.0032, 0.0115, 0.72), (0.0022, 0.0160, 0.88), (0.0020, 0.0480, 0.96),
            (0.0028, 0.0492, 1.00), (0.0020, 0.0504, 0.96), (0.0022, 0.0805, 0.88),
            (0.0032, 0.0850, 0.72),
        ], segs=12, offset=(cx, 0.0, cz), cap_bottom=True, cap_top=True)
    # Waist filigree bronze collar around glass neck
    add_torus(frame, (0.0, 0.0485, 0.0), 0.0060, 0.0018, 24, 8)
    add_torus(frame, (0.0, 0.0120, 0.0), 0.0235, 0.0016, 28, 8)
    add_torus(frame, (0.0, 0.0840, 0.0), 0.0235, 0.0016, 28, 8)

    glass = MeshData("GlassBulbs")
    # Crisp pear-curved double glass ampoules (ascending +Y profile)
    glass_bulb_prof = [
        (0.0195, 0.0125, 0.76),
        (0.0226, 0.0225, 0.94),
        (0.0194, 0.0340, 0.90),
        (0.0094, 0.0435, 0.84),
        (0.0038, 0.0485, 0.98),
        (0.0094, 0.0535, 0.84),
        (0.0194, 0.0630, 0.90),
        (0.0226, 0.0745, 0.94),
        (0.0195, 0.0840, 0.76),
    ]
    add_lathe(glass, glass_bulb_prof, segs=36, cap_bottom=False, cap_top=False, uv_v_scale=1.2)

    sand = MeshData("SandCones")
    # Lower steep golden sand cone + upper funnel concavity + unbroken falling sand filament
    add_lathe(sand, [
        (0.019, 0.013, 0.56), (0.018, 0.019, 0.82), (0.010, 0.027, 0.96), (0.0018, 0.035, 1.00)
    ], segs=24, cap_bottom=True, cap_top=True)
    add_lathe(sand, [
        (0.0016, 0.053, 0.80), (0.013, 0.063, 0.94), (0.0192, 0.069, 0.98), (0.0192, 0.073, 0.86)
    ], segs=24, cap_bottom=True, cap_top=True)
    add_swept_3d(sand, [(0.0, 0.0535, 0.0), (0.0, 0.0340, 0.0)], [0.0012, 0.0008], segs=8)

    return [finalize_mesh(frame), finalize_mesh(glass), finalize_mesh(sand)]


def build_trelic_gold_scales() -> list[MeshData]:
    # Guild Coin Purse — pleated stitched bulging leather pouch + braided drawstring cord + 14 stamped gold Florins spilling
    pouch = MeshData("LeatherPouch")
    def pouch_folds(lx, ly, lz, uf, vf, th, ph):
        # Sculpted radial gather creases toward drawstring neck
        t_top = _clamp01((ly + 0.028) / 0.056)
        crease = 0.0032 * math.sin(th * 9.0 + math.sin(vf * 5.0)) * (0.35 + 0.65 * t_top)
        neck_pinch = 1.0 - 0.58 * math.exp(-((t_top - 0.72) / 0.14) ** 2) + 0.25 * max(0.0, (t_top - 0.84) / 0.16)
        ao = 0.48 + 0.52 * _clamp01(0.5 + math.sin(th * 9.0) * 0.4)
        return (lx * neck_pinch + math.cos(th) * crease, ly, lz * neck_pinch + math.sin(th) * crease, ao)
    add_ellipsoid(pouch, (-0.010, 0.028, -0.004), (0.024, 0.030, 0.023), 36, 22, rot_deg=(0.0, 0.0, 6.0), mod_fn=pouch_folds)

    cord = MeshData("DrawstringCord")
    add_torus(cord, (-0.012, 0.044, -0.004), 0.0115, 0.0024, 24, 8, rot_deg=(0.0, 0.0, 6.0), ao_val=0.88)
    for side in (-1.0, 1.0):
        c_pts = [
            (-0.012 + side * 0.006, 0.044, 0.008),
            (-0.012 + side * 0.011, 0.036, 0.015),
            (-0.012 + side * 0.014, 0.026, 0.017),
        ]
        add_swept_3d(cord, c_pts, [0.0018, 0.0016, 0.0026], segs=8)

    coins = MeshData("GoldCoins")
    # 14 individually beveled stamped gold Florin coins stacked & spilling in foreground
    coin_spots = [
        (0.018, 0.0025, 0.010, 0, 8, -4),
        (0.019, 0.0065, 0.011, 2, -12, 6),
        (0.018, 0.0105, 0.009, -3, 18, 0),
        (0.020, 0.0145, 0.010, 4, 34, -5),
        (0.019, 0.0185, 0.008, -2, -22, 8),
        (0.030, 0.0025, -0.006, 0, 15, 3),
        (0.031, 0.0065, -0.005, 3, -18, -4),
        (0.030, 0.0105, -0.007, -4, 42, 6),
        (0.002, 0.0025, 0.024, 0, 12, 0),
        (0.004, 0.0065, 0.023, 2, -8, -4),
        (0.025, 0.0025, 0.022, 16, 20, -14),
        (-0.026, 0.0032, 0.022, 22, -28, 12),
        (-0.012, 0.056, -0.002, 58, 18, -22),
        (-0.007, 0.058, 0.003, 68, -24, 14),
    ]
    coin_prof = [(0.0095, -0.0014, 0.55), (0.0102, 0.0, 0.92), (0.0095, 0.0014, 1.00)]
    for cx, cy, cz, rx, ry, rz in coin_spots:
        add_lathe(coins, coin_prof, segs=22, offset=(cx, cy, cz), rot_deg=(rx, ry, rz), cap_bottom=True, cap_top=True)

    return [finalize_mesh(pouch), finalize_mesh(cord), finalize_mesh(coins)]


def build_trelic_soul_bell() -> list[MeshData]:
    # Graveyard Toll Bell — Full Rework: single seamless oak gallows + knee brace + iron collars + sculpted gothic bronze bell & clapper
    timber = MeshData("GallowsPost")
    # Stepped solid oak base plinth + unified vertical beam + mortised top crossbeam + diagonal brace
    add_rounded_box(timber, (-0.022, 0.005, 0.0), (0.015, 0.005, 0.015), bevel=0.0018, subdiv=4, ao_bot=0.30, ao_top=0.82)
    add_rounded_box(timber, (-0.022, 0.052, 0.0), (0.0074, 0.048, 0.0074), bevel=0.0018, subdiv=6, ao_bot=0.38, ao_top=0.90)
    add_rounded_box(timber, (0.001, 0.097, 0.0), (0.031, 0.0068, 0.0068), bevel=0.0018, subdiv=5, ao_bot=0.52, ao_top=0.96)
    add_rounded_box(timber, (-0.011, 0.082, 0.0), (0.0046, 0.016, 0.0046), bevel=0.0014, subdiv=4, rot_deg=(0.0, 0.0, -45.0), ao_bot=0.46, ao_top=0.86)

    iron = MeshData("IronBraces")
    # Forged iron post cap, base shoe collar, corner bolt rivets & 3 chain links
    add_rounded_box(iron, (-0.022, 0.097, 0.0), (0.0086, 0.0082, 0.0086), bevel=0.0014, subdiv=4)
    add_rounded_box(iron, (-0.022, 0.011, 0.0), (0.0092, 0.0050, 0.0092), bevel=0.0012, subdiv=3)
    add_rounded_box(iron, (0.028, 0.097, 0.0), (0.0045, 0.0076, 0.0076), bevel=0.0012, subdiv=3)
    for bz in (-0.0086, 0.0086):
        add_ellipsoid(iron, (-0.022, 0.097, bz), (0.0020, 0.0020, 0.0016), 8, 6)
    for ly, lrot in [(0.0915, (90.0, 0.0, 0.0)), (0.0875, (0.0, 90.0, 0.0)), (0.0835, (90.0, 0.0, 0.0))]:
        add_torus(iron, (0.012, ly, 0.0), 0.0038, 0.0013, 16, 8, rot_deg=lrot)

    bell = MeshData("BronzeBell")
    outer_bell = [
        (0.0292, 0.0290, 0.94),
        (0.0258, 0.0355, 0.96),
        (0.0205, 0.0475, 0.92),
        (0.0172, 0.0615, 0.94),
        (0.0148, 0.0735, 0.96),
        (0.0102, 0.0805, 0.90),
        (0.0012, 0.0825, 0.76),
    ]
    inner_bell = [
        (0.0246, 0.0290, 0.54),
        (0.0218, 0.0355, 0.48),
        (0.0168, 0.0475, 0.40),
        (0.0138, 0.0615, 0.34),
        (0.0114, 0.0725, 0.28),
        (0.0072, 0.0775, 0.24),
        (0.0012, 0.0790, 0.20),
    ]
    add_lathe(bell, outer_bell, segs=44, offset=(0.012, 0.0, 0.0), cap_bottom=False, cap_top=True, uv_v_scale=1.2, invert_normals=False)
    add_lathe(bell, inner_bell, segs=44, offset=(0.012, 0.0, 0.0), cap_bottom=False, cap_top=True, uv_v_scale=1.1, invert_normals=True)
    # Heavy soundbow torus, gothic inscription bands & arched bronze canon hanging crown
    add_torus(bell, (0.012, 0.0290, 0.0), 0.0269, 0.0028, 44, 12, ao_val=0.90)
    add_torus(bell, (0.012, 0.0355, 0.0), 0.0262, 0.0018, 40, 8, ao_val=0.94)
    add_torus(bell, (0.012, 0.0705, 0.0), 0.0156, 0.0017, 36, 8, ao_val=0.92)
    add_torus(bell, (0.012, 0.0630, 0.0), 0.0174, 0.0012, 36, 8, ao_val=0.88)
    for ca in (0.0, 90.0):
        add_torus(bell, (0.012, 0.0830, 0.0), 0.0048, 0.0014, 18, 8, rot_deg=(0.0, ca, 0.0))

    clapper = MeshData("SoulClapper")
    add_swept_3d(clapper, [(0.012, 0.075, 0.0), (0.012, 0.028, 0.0)], [0.0018, 0.0022], segs=10)
    add_ellipsoid(clapper, (0.012, 0.0235, 0.0), (0.0068, 0.0088, 0.0068), 16, 10, ao_bot=0.78, ao_top=1.0)
    crack_pts = [(0.012, 0.066, 0.0160), (0.015, 0.054, 0.0190), (0.010, 0.042, 0.0234), (0.013, 0.032, 0.0274)]
    add_swept_3d(clapper, crack_pts, [0.0014, 0.0021, 0.0018, 0.0012], segs=8)

    return [finalize_mesh(timber), finalize_mesh(iron), finalize_mesh(bell), finalize_mesh(clapper)]


def build_trelic_censer() -> list[MeshData]:
    # Alchemist's Ember Censer — forged iron crane tripod + 3 delicate link chains + pierced lattice brass sphere + glowing coal core
    crane = MeshData("IronCrane")
    # Tripod iron feet + curved goose-neck arm
    for fi in range(3):
        a = fi * (math.tau / 3.0) + 2.2
        f_pts = [(-0.020, 0.012, 0.0), (-0.020 + math.cos(a) * 0.016, 0.005, math.sin(a) * 0.016), (-0.020 + math.cos(a) * 0.022, 0.0015, math.sin(a) * 0.022)]
        add_swept_3d(crane, f_pts, [0.0026, 0.0022, 0.0018], segs=8)
    arm_pts = [
        (-0.020, 0.008, 0.0), (-0.022, 0.048, 0.0), (-0.020, 0.088, 0.0),
        (-0.010, 0.104, 0.0), (0.006, 0.106, 0.0), (0.014, 0.098, 0.0),
    ]
    add_swept_3d(crane, arm_pts, [0.0036, 0.0032, 0.0029, 0.0026, 0.0024, 0.0020], segs=10)
    add_torus(crane, (0.014, 0.094, 0.0), 0.0042, 0.0014, 14, 6, rot_deg=(0.0, 90.0, 0.0))

    chains = MeshData("CenserChains")
    cx, cz = 0.014, 0.0
    for ci in range(3):
        a = ci * (math.tau / 3.0)
        p_top = (cx, 0.092, cz)
        p_bot = (cx + math.cos(a) * 0.016, 0.056, cz + math.sin(a) * 0.016)
        for li in range(5):
            t = (li + 0.5) / 5.0
            lp = (p_top[0] + (p_bot[0] - p_top[0]) * t, p_top[1] + (p_bot[1] - p_top[1]) * t, p_top[2] + (p_bot[2] - p_top[2]) * t)
            add_torus(chains, lp, 0.0026, 0.0009, 12, 6, rot_deg=(0.0 if li % 2 == 0 else 90.0, math.degrees(a), 0.0))

    brass = MeshData("BrassCenser")
    # Watertight split outer bowl + inner ash cup + solid lip torus (ZERO inverted lip faces!)
    bowl_outer = [
        (0.000, 0.024, 0.45), (0.006, 0.028, 0.74), (0.017, 0.036, 0.88),
        (0.0225, 0.047, 0.98), (0.0232, 0.052, 1.00),
    ]
    bowl_inner = [
        (0.011, 0.038, 0.32), (0.017, 0.045, 0.48), (0.0200, 0.052, 0.68),
    ]
    add_lathe(brass, bowl_outer, segs=36, offset=(cx, 0.0, cz), cap_bottom=True, cap_top=False, invert_normals=False)
    add_lathe(brass, bowl_inner, segs=36, offset=(cx, 0.0, cz), cap_bottom=True, cap_top=False, invert_normals=True)
    add_torus(brass, (cx, 0.0515, cz), 0.0216, 0.0024, 36, 10, ao_val=0.92)
    # 6 arched openwork lattice cage ribs over glowing core
    for ri in range(6):
        a = ri * (math.tau / 6.0)
        rib_pts = []
        for s in range(10):
            t = s / 9.0
            phi = t * math.pi * 0.5
            r = 0.022 * math.cos(phi)
            y = 0.051 + 0.023 * math.sin(phi)
            rib_pts.append((cx + math.cos(a) * r, y, cz + math.sin(a) * r))
        add_swept_3d(brass, rib_pts, [0.0021] * 10, segs=8)
    add_ellipsoid(brass, (cx, 0.075, cz), (0.0052, 0.0064, 0.0052), 12, 8)

    coals = MeshData("EmberCoals")
    def coal_crags(lx, ly, lz, uf, vf, th, ph):
        bump = 1.0 + 0.14 * math.sin(th * 7.0) * math.cos(vf * 12.0)
        return (lx * bump, ly * bump, lz * bump, 0.75 + 0.25 * vf)
    add_ellipsoid(coals, (cx, 0.053, cz), (0.0165, 0.0145, 0.0165), 20, 14, mod_fn=coal_crags)

    return [finalize_mesh(crane), finalize_mesh(chains), finalize_mesh(brass), finalize_mesh(coals)]


def build_trelic_phoenix_box() -> list[MeshData]:
    # Phoenix Ember Reliquary — ornate Gothic Cathedral Reliquary Shrine with lancet arches, crystal panes, wing crest & ember heart
    shrine = MeshData("ReliquaryShrine")
    # Stepped beveled ebony plinth + gothic nave corners + pitched gabled roof
    add_rounded_box(shrine, (0.0, 0.0055, 0.0), (0.033, 0.0055, 0.023), bevel=0.0018, subdiv=5, ao_bot=0.30, ao_top=0.84)
    add_rounded_box(shrine, (0.0, 0.0125, 0.0), (0.028, 0.0025, 0.019), bevel=0.0012, subdiv=4, ao_bot=0.45, ao_top=0.90)
    # 4 corner nave piers & floor/ceiling frame framing hollow glowing lancet core
    for sx in (-0.022, 0.022):
        for sz in (-0.014, 0.014):
            add_rounded_box(shrine, (sx, 0.031, sz), (0.0046, 0.017, 0.0044), bevel=0.0012, subdiv=4)
    # Stepped pitched gothic cathedral roof (2 angled roof slopes meeting at crisp ridge y=0.068)
    for r_side in (-1.0, 1.0):
        add_rounded_box(shrine, (0.0, 0.055, r_side * 0.010), (0.029, 0.0032, 0.0135), bevel=0.0012, subdiv=5, rot_deg=(r_side * 38.0, 0.0, 0.0))
    # End gable tympanum walls
    for gx in (-0.025, 0.025):
        add_rounded_box(shrine, (gx, 0.049, 0.0), (0.0028, 0.012, 0.012), bevel=0.0010, subdiv=3, rot_deg=(45.0, 0.0, 0.0))

    brass = MeshData("ReliquaryBrass")
    # 4 corner gothic pinnacles with spire tips + roof ridge cresting + folded 3D Phoenix Wings + top sun-crest finial
    for sx in (-0.024, 0.024):
        for sz in (-0.016, 0.016):
            add_ellipsoid(brass, (sx, 0.003, sz), (0.0042, 0.0030, 0.0042), 10, 8)
            add_lathe(brass, [
                (0.0034, 0.013, 0.72), (0.0028, 0.044, 0.92), (0.0036, 0.048, 0.98),
                (0.0016, 0.056, 0.96), (0.0004, 0.062, 1.00)
            ], segs=8, offset=(sx, 0.0, sz), cap_bottom=True, cap_top=True)
    # Pointed lancet arches front & back + vertical mullion tracery bars
    for sz in (-0.0155, 0.0155):
        for lx in (-0.011, 0.0, 0.011):
            add_swept_3d(brass, [(lx - 0.0045, 0.016, sz), (lx - 0.0045, 0.036, sz), (lx, 0.043, sz), (lx + 0.0045, 0.036, sz), (lx + 0.0045, 0.016, sz)], [0.0012]*5, segs=6)
    # Ridge crest + Sculpted 3D Phoenix Wing Finials arching upward from roof peak
    add_rounded_box(brass, (0.0, 0.064, 0.0), (0.029, 0.0024, 0.0024), bevel=0.0008, subdiv=3)
    for w_side in (-1.0, 1.0):
        wing_pts = [(0.0, 0.065, 0.0), (w_side * 0.010, 0.072, 0.0), (w_side * 0.020, 0.082, 0.0), (w_side * 0.026, 0.089, 0.0)]
        add_swept_3d(brass, wing_pts, [0.0028, 0.0032, 0.0024, 0.0011], segs=8, aspect_b=0.45)
        wing_low = [(w_side * 0.006, 0.067, 0.0), (w_side * 0.016, 0.073, 0.0), (w_side * 0.023, 0.077, 0.0)]
        add_swept_3d(brass, wing_low, [0.0020, 0.0018, 0.0009], segs=6, aspect_b=0.45)
    add_lathe(brass, [(0.0038, 0.064, 0.8), (0.0048, 0.073, 0.96), (0.0018, 0.084, 1.0), (0.0005, 0.091, 1.0)], segs=12)

    glass = MeshData("ReliquaryGlass")
    add_rounded_box(glass, (0.0, 0.030, 0.0), (0.0195, 0.014, 0.0128), bevel=0.0008, subdiv=3)

    core = MeshData("PhoenixEmberHeart")
    # Faceted radiant ember crystal core visible inside the gothic lancet shrine
    add_lathe(core, [
        (0.0008, 0.018, 0.65), (0.0075, 0.026, 0.92), (0.0092, 0.032, 1.00),
        (0.0068, 0.038, 0.96), (0.0008, 0.044, 1.00)
    ], segs=8, cap_bottom=True, cap_top=True)

    return [finalize_mesh(shrine), finalize_mesh(brass), finalize_mesh(glass), finalize_mesh(core)]


def build_handdrawn_oathblade() -> list[MeshData]:
    # Fullered beveled steel sword + ornate engraved brass crossguard & pommel + wire-wrapped leather grip + oath gem
    blade = MeshData("BladeSteel")
    def sword_shape(px, py, pz):
        t = _clamp01((py + 0.28) / 0.64)
        # Leafed fuller edge + sharp tip over top 22%
        w = 1.0 if t < 0.78 else max(0.03, (1.0 - t) / 0.22)
        edge = max(0.18, 1.0 - (abs(px) / 0.028) ** 1.3)
        fuller = 0.0030 * math.exp(-(px / 0.006) ** 2) * (1.0 - max(0.0, t - 0.65) / 0.35)
        ao = 0.66 if fuller > 0.0012 else (0.98 if abs(px) > 0.016 else 0.90)
        return (px * w, py, pz * edge - math.copysign(fuller, pz) * 0.45, ao)
    add_rounded_box(blade, (0.0, 0.38, 0.0), (0.026, 0.32, 0.0085), bevel=0.0018, subdiv=8, sculpt_fn=sword_shape)

    guard = MeshData("BrassGuard")
    # Swept arched medieval crossguard + heavy scent-stopper pommel
    g_pts = [(-0.145, 0.068, 0.0), (-0.078, 0.054, 0.0), (0.0, 0.052, 0.0), (0.078, 0.054, 0.0), (0.145, 0.068, 0.0)]
    add_swept_3d(guard, g_pts, [0.007, 0.011, 0.016, 0.011, 0.007], segs=12, aspect_b=1.2)
    add_lathe(guard, [
        (0.000, -0.195, 0.65), (0.018, -0.182, 0.90), (0.030, -0.165, 1.00),
        (0.024, -0.148, 0.88), (0.014, -0.140, 0.55), (0.000, -0.138, 0.45)
    ], segs=24)

    grip = MeshData("LeatherGrip")
    add_lathe(grip, [
        (0.014, -0.140, 0.62), (0.017, -0.090, 0.88), (0.018, -0.040, 0.92),
        (0.016, 0.010, 0.88), (0.017, 0.048, 0.60)
    ], segs=20, flute_amp=0.03, flute_freq=8)
    for wy in (-0.115, -0.070, -0.025, 0.020):
        add_torus(guard, (0.0, wy, 0.0), 0.0178, 0.0022, 20, 8)

    gem = MeshData("OathGem")
    add_ellipsoid(gem, (0.0, 0.052, 0.014), (0.015, 0.019, 0.008), 14, 10)
    add_ellipsoid(gem, (0.0, 0.052, -0.014), (0.015, 0.019, 0.008), 14, 10)

    return [finalize_mesh(blade), finalize_mesh(guard), finalize_mesh(grip), finalize_mesh(gem)]


def _gen_engraved_normal_tex(path: Path, freq_x: float = 18.0, freq_y: float = 28.0, depth: float = 0.38) -> None:
    """Generate clean OpenGL tangent-space normal map (512x512) for carved woodcut/metal relief."""
    W, H = 512, 512
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    h = (
        np.sin(u * math.tau * freq_x + np.cos(v * math.tau * 3.0) * 0.8) * 0.45
        + np.cos(v * math.tau * freq_y) * 0.35
        + np.sin((u + v) * math.tau * 12.0) * 0.20
    )
    dh_du = np.gradient(h, axis=1) * depth * 4.5
    dh_dv = np.gradient(h, axis=0) * depth * 4.5
    nx = -dh_du
    ny = -dh_dv
    nz = np.ones_like(nx)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    arr = np.stack([(nx / ln * 0.5 + 0.5) * 255.0, (ny / ln * 0.5 + 0.5) * 255.0, (nz / ln * 0.5 + 0.5) * 255.0], axis=-1)
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB").save(path, "PNG")


def build_rel_phoenix_f() -> list[MeshData]:
    # REL_FINAL_TOLL (Executioner's Oath / Katova prisaha) — Heavy oak chopping block + forged broad executioner's sword + wax verdict
    block = MeshData("ChoppingBlock")
    add_lathe(block, [
        (0.032, 0.000, 0.42), (0.033, 0.006, 0.78), (0.030, 0.022, 0.88),
        (0.031, 0.036, 0.94), (0.029, 0.040, 0.98)
    ], segs=32, flute_amp=0.022, flute_freq=12, cap_bottom=True, cap_top=True)
    iron = MeshData("IronBands")
    for by in (0.009, 0.031):
        add_torus(iron, (0.0, by, 0.0), 0.0312, 0.0020, 32, 8)
    blade = MeshData("ExecutionBlade")
    b_rot = (-10.0, 14.0, -16.0)
    b_off = (0.001, 0.065, 0.0)
    rmat = _rot_mat(*b_rot)
    # True diamond-bevel broad headsman sword with deep central fuller and flared shoulders
    def headsman_blade_mod(px, py, pz):
        t = _clamp01((py + 0.036) / 0.072)
        w = 1.0 + 0.14 * math.sin(t * math.pi)
        edge = max(0.22, 1.0 - (abs(px) / 0.0115) ** 1.25)
        fuller = math.exp(-(px / 0.0028) ** 2) * (1.0 - max(0.0, t - 0.72) / 0.28)
        z_scale = max(0.20, edge * (1.0 - 0.48 * fuller))
        ao = 0.64 if fuller > 0.35 else (0.98 if abs(px) > 0.007 else 0.90)
        return (px * w, py, pz * z_scale, ao)
    add_rounded_box(blade, b_off, (0.0115, 0.036, 0.0032), bevel=0.0009, subdiv=8, rot_deg=b_rot, sculpt_fn=headsman_blade_mod)
    brass = MeshData("GuardBrass")
    # Swept arched crossguard + two-hand leather grip + heavy brass scent-stopper pommel
    g_pts = [_xform_pt((gx, 0.034, 0.0), b_off, rmat) for gx in (-0.024, -0.012, 0.0, 0.012, 0.024)]
    add_swept_3d(brass, g_pts, [0.0022, 0.0030, 0.0042, 0.0030, 0.0022], segs=10)
    grip = MeshData("LeatherGrip")
    add_swept_3d(grip, [_xform_pt((0.0, 0.036 + i * 0.0044, 0.0), b_off, rmat) for i in range(6)], [0.0038, 0.0034, 0.0038, 0.0035, 0.0038, 0.0032], segs=10)
    add_ellipsoid(brass, _xform_pt((0.0, 0.062, 0.0), b_off, rmat), (0.0068, 0.0080, 0.0068), 14, 10, rot_deg=b_rot)
    wax = MeshData("OathSeal")
    add_rounded_box(wax, (0.011, 0.041, 0.011), (0.015, 0.0015, 0.012), bevel=0.0006, subdiv=4, rot_deg=(0.0, -24.0, 0.0))
    add_ellipsoid(wax, (0.015, 0.043, 0.015), (0.0046, 0.0020, 0.0046), 12, 8)
    return [finalize_mesh(block), finalize_mesh(iron), finalize_mesh(blade), finalize_mesh(brass), finalize_mesh(grip), finalize_mesh(wax)]


def build_rel_knuckle() -> list[MeshData]:
    # REL_IRON_BOOT (Aegis Greaves / Kralovske holene) — Pair of riveted gothic steel shin greaves with nested knee plates
    steel = MeshData("ArmorSteel")
    brass = MeshData("ArmorBrass")
    for side in (-1.0, 1.0):
        ox = side * 0.017
        oz = -0.003 * side
        ry = side * 12.0
        # Sculpted fluted steel shin guard
        add_lathe(steel, [
            (0.0145, 0.004, 0.48), (0.0132, 0.022, 0.82), (0.0152, 0.044, 0.94),
            (0.0165, 0.062, 0.98), (0.0148, 0.070, 0.88)
        ], segs=24, offset=(ox, 0.0, oz), rot_deg=(4.0 * side, ry, -4.0 * side), flute_amp=0.045, flute_freq=8)
        # Sabaton armored steel foot forward
        add_rounded_box(steel, (ox, 0.007, oz + 0.013), (0.0115, 0.0065, 0.0155), bevel=0.0032, subdiv=5, rot_deg=(0.0, ry, 0.0))
        # Nested contoured gothic steel+brass knee-cop (poleyn) wrapping cleanly over shin top
        add_rounded_box(brass, (ox, 0.062, oz + 0.011), (0.0125, 0.0115, 0.0075), bevel=0.0038, subdiv=5, rot_deg=(-12.0, ry, 0.0))
        add_torus(brass, (ox, 0.016, oz), 0.0142, 0.0018, 22, 8, rot_deg=(0.0, ry, 0.0))
        add_torus(brass, (ox, 0.052, oz), 0.0164, 0.0018, 22, 8, rot_deg=(0.0, ry, 0.0))
        add_torus(brass, (ox, 0.069, oz), 0.0152, 0.0016, 22, 8, rot_deg=(0.0, ry, 0.0))
    return [finalize_mesh(steel), finalize_mesh(brass)]


def build_rel_chamois() -> list[MeshData]:
    # REL_SEVEN_GRIMOIRE (Grimoire of Sevens / Grimoar sedmicek) — Open iron-bound leather spellbook with curled pages & wax seal VII
    stand = MeshData("LecternWood")
    add_rounded_box(stand, (0.0, 0.007, 0.0), (0.032, 0.006, 0.022), bevel=0.0018, subdiv=4)
    add_rounded_box(stand, (0.0, 0.024, -0.008), (0.008, 0.016, 0.007), bevel=0.0016, subdiv=4)
    leather = MeshData("BookCover")
    pages = MeshData("ParchmentPages")
    brass = MeshData("BookBrass")
    for side in (-1.0, 1.0):
        rot_l = (26.0, 0.0, -side * 20.0)
        add_rounded_box(leather, (side * 0.018, 0.044, 0.0), (0.018, 0.0028, 0.026), bevel=0.0012, subdiv=4, rot_deg=rot_l)
        add_rounded_box(pages, (side * 0.017, 0.048, 0.0), (0.016, 0.0038, 0.023), bevel=0.0016, subdiv=5, rot_deg=rot_l)
        add_rounded_box(brass, (side * 0.032, 0.040, 0.022), (0.0042, 0.0040, 0.0042), bevel=0.0010, subdiv=3, rot_deg=rot_l)
        add_rounded_box(brass, (side * 0.032, 0.040, -0.022), (0.0042, 0.0040, 0.0042), bevel=0.0010, subdiv=3, rot_deg=rot_l)
    seal = MeshData("SevenWaxSeal")
    add_ellipsoid(seal, (0.016, 0.053, 0.010), (0.0058, 0.0024, 0.0058), 14, 8, rot_deg=(26.0, 0.0, -20.0))
    return [finalize_mesh(stand), finalize_mesh(leather), finalize_mesh(pages), finalize_mesh(brass), finalize_mesh(seal)]


def build_rel_fang() -> list[MeshData]:
    # REL_FANG (Phantom Fang / Stinovy tesak) — Sculpted giant curved ivory fang + spiked silver collar + crimson rune plinth
    plinth = MeshData("SlatePlinth")
    add_lathe(plinth, [
        (0.033, 0.000, 0.42), (0.034, 0.005, 0.78), (0.027, 0.012, 0.90), (0.022, 0.016, 0.96)
    ], segs=28, flute_amp=0.04, flute_freq=8, cap_bottom=True, cap_top=True)
    collar = MeshData("SilverCollar")
    add_torus(collar, (0.0, 0.020, 0.0), 0.019, 0.0038, 28, 10)
    add_torus(collar, (0.0, 0.027, 0.0), 0.016, 0.0026, 24, 8)
    for si in range(6):
        ang = si * (math.tau / 6.0)
        add_lathe(collar, [(0.0035, 0.0, 0.5), (0.0006, 0.012, 1.0)], segs=8, offset=(math.cos(ang) * 0.018, 0.022, math.sin(ang) * 0.018), rot_deg=(math.sin(ang) * 28.0, 0.0, -math.cos(ang) * 28.0))
    fang = MeshData("BoneFang")
    f_pts = [
        (0.0, 0.016, 0.0), (0.003, 0.034, 0.002), (0.008, 0.056, 0.005),
        (0.010, 0.078, 0.004), (0.004, 0.098, -0.004), (-0.006, 0.112, -0.012),
    ]
    add_swept_3d(fang, f_pts, [0.015, 0.013, 0.010, 0.007, 0.0036, 0.0007], segs=16, aspect_b=0.82)
    ruby = MeshData("BloodRuneCore")
    add_ellipsoid(ruby, (0.0, 0.022, 0.0195), (0.0052, 0.0068, 0.0035), 12, 8)
    return [finalize_mesh(plinth), finalize_mesh(collar), finalize_mesh(fang), finalize_mesh(ruby)]


# ==============================================================================
# 4. MAIN PIPELINE
# ==============================================================================

def main() -> None:
    TEX_DIR.mkdir(parents=True, exist_ok=True)
    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    SWORD_DIR.mkdir(parents=True, exist_ok=True)

    print("1/3 Generating hand-inked woodcut textures & normal maps...")
    _gen_ivory_bone_tex(TEX_DIR / "dice_ivory_ink.png")
    _gen_leather_stitched_tex(TEX_DIR / "dice_leather_ink.png", (98.0, 56.0, 34.0))
    _gen_slate_stone_tex(TEX_DIR / "rune_slate_ink.png")
    _gen_rune_glow_tex(TEX_DIR / "rune_glyph_ink.png")
    _gen_fire_rune_tex(TEX_DIR / "rune_fire_ink.png")
    _gen_silver_filigree_tex(TEX_DIR / "goblet_silver_ink.png")
    _gen_ornate_gold_goblet_tex(TEX_DIR / "goblet_gold_ink.png")
    _gen_blood_wine_tex(TEX_DIR / "blood_wine_ink.png")
    _gen_whetstone_granite_tex(TEX_DIR / "whetstone_granite_ink.png")
    _gen_forged_steel_tex(TEX_DIR / "forged_steel_ink.png")
    _gen_gold_sand_tex(TEX_DIR / "gold_sand_ink.png")
    _gen_glass_ink_tex(TEX_DIR / "hourglass_glass_ink.png")
    _gen_leather_stitched_tex(TEX_DIR / "purse_leather_ink.png", (118.0, 64.0, 32.0))
    _gen_florin_gold_tex(TEX_DIR / "florin_gold_ink.png")
    _gen_cracked_bronze_tex(TEX_DIR / "cracked_bronze_ink.png")
    _gen_leather_stitched_tex(TEX_DIR / "gallows_timber_ink.png", (86.0, 54.0, 34.0))
    _gen_leather_stitched_tex(TEX_DIR / "gallows_oak_ink.png", (86.0, 54.0, 34.0))
    _gen_ember_coal_tex(TEX_DIR / "ember_coal_ink.png")
    _gen_leather_stitched_tex(TEX_DIR / "reliquary_ebony_ink.png", (52.0, 34.0, 26.0))
    _gen_ember_plume_tex(TEX_DIR / "ember_plume_ink.png")
    _gen_engraved_normal_tex(TEX_DIR / "relic_metal_normal.png", freq_x=22.0, freq_y=18.0, depth=0.40)
    _gen_engraved_normal_tex(TEX_DIR / "relic_wood_normal.png", freq_x=28.0, freq_y=6.0, depth=0.36)
    _gen_engraved_normal_tex(TEX_DIR / "relic_stone_normal.png", freq_x=12.0, freq_y=14.0, depth=0.44)

    print("2/3 Sculpting & validating 9 TRELIC_*.glb + 4 Core REL_*.glb + handdrawn_oathblade.glb...")
    relic_builders = {
        "TRELIC_HOLLOW_MASK": build_trelic_hollow_mask,
        "TRELIC_STAR_BOW": build_trelic_star_bow,
        "TRELIC_BLOOD_SEAL": build_trelic_blood_seal,
        "TRELIC_IRON_CHAIN": build_trelic_iron_chain,
        "TRELIC_ASH_GLASS": build_trelic_ash_glass,
        "TRELIC_GOLD_SCALES": build_trelic_gold_scales,
        "TRELIC_SOUL_BELL": build_trelic_soul_bell,
        "TRELIC_CENSER": build_trelic_censer,
        "TRELIC_PHOENIX_BOX": build_trelic_phoenix_box,
        "REL_PHOENIX_F": build_rel_phoenix_f,
        "REL_KNUCKLE": build_rel_knuckle,
        "REL_CHAMOIS": build_rel_chamois,
        "REL_FANG": build_rel_fang,
    }
    for rel_id, fn in relic_builders.items():
        meshes = fn()
        out_p = MODEL_DIR / f"{rel_id}.glb"
        export_glb(meshes, out_p)
        tot_tris = sum(len(m.indices) // 3 for m in meshes)
        tot_verts = sum(len(m.positions) for m in meshes)
        print(f"  + {rel_id}.glb: {len(meshes)} meshes, {tot_verts} verts, {tot_tris} tris ({out_p.stat().st_size} bytes)")

    sword_meshes = build_handdrawn_oathblade()
    sword_p = SWORD_DIR / "handdrawn_oathblade.glb"
    export_glb(sword_meshes, sword_p)
    print(f"  + handdrawn_oathblade.glb: {len(sword_meshes)} meshes, {sum(len(m.indices)//3 for m in sword_meshes)} tris ({sword_p.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
