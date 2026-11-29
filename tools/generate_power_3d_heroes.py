#!/usr/bin/env python3
"""Generate Clean Multi-Part True-3D Sculpted Hero GLBs + Hand-Inked Woodcut Textures
for LIALO v0.198 Flagship Power Cards (#1-5):
  - power_vampire_chalice.glb + power_gothic_bat.glb  (SPEC_VAMPIRE)
  - power_storm_spear.glb                             (SPEC_STORM)
  - power_ash_phoenix.glb                             (SPEC_PHOENIX)
  - power_mirror_gate.glb + power_mirror_shard.glb    (SPEC_MIRROR)
  - power_alchemist_crucible.glb                      (SPEC_ALCHEMIST)

STRICT LAW v0.198: ZERO baked static smoke, lightning, feathers, flames, or drips on any model!
All geometry passes validate_mesh_winding_and_uvs() and uses Tankard-norm crease-safe normals.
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
from generate_all_handdrawn_relics import (
    _rot_mat,
    _xform_n,
    _xform_pt,
    add_ellipsoid,
    add_fluid_disc,
    add_lathe,
    add_rounded_box,
    add_swept_3d,
    add_torus,
    finalize_mesh,
)

ROOT = TOOLS_DIR.parent
HERO_MODEL_DIR = ROOT / "assets" / "models" / "power_heroes"
HERO_TEX_DIR = ROOT / "assets" / "textures" / "power_heroes"
RNG = np.random.default_rng(9198)


# ==============================================================================
# 1. CLEAN HAND-INKED WOODCUT TEXTURES (ZERO BAKED STATIC VFX!)
# ==============================================================================

def _gen_clean_metal_tex(path: Path, base_rgb: tuple[float, float, float], ink_rgb: tuple[int, int, int], groove_freq: int = 18) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    hammer = np.sin(u * 34.0 + np.cos(v * 27.0) * 1.3) * np.cos(v * 32.0) * 16.0
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array(base_rgb, dtype=np.float32)
    arr += hammer[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.024), mode="RGB")
    draw = ImageDraw.Draw(img)
    for gi in range(0, H, max(32, H // groove_freq)):
        pts = [(px, gi + int(math.sin(px * 0.025 + gi) * 3.0)) for px in range(0, W + 16, 16)]
        draw.line(pts, fill=ink_rgb, width=2)
    for ri in range(16, W, 64):
        draw.line([(ri, 0), (ri, H)], fill=ink_rgb, width=1)
    img.save(path, "PNG")


def _gen_gothic_feather_tex(path: Path, base_rgb: tuple[float, float, float], tip_rgb: tuple[float, float, float]) -> None:
    """Crisp hand-drawn woodcut feather texture matching LIALO card art (central quill + ink barbs + warm flame gradient)."""
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    b = np.array(base_rgb, dtype=np.float32)
    tp = np.array(tip_rgb, dtype=np.float32)
    # Rich gradient from deep scarlet-ember core to bright gold tips with woodcut variation
    wave = np.sin(u * 26.0 + v * 14.0) * 10.0
    arr = b * (1.0 - v[..., None] * 0.82) + tp * (v[..., None] * 0.82) + wave[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.022), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (28, 14, 10)
    hi = (254, 224, 118)
    for sx in range(32, W, 64):
        draw.line([(sx, 0), (sx, H)], fill=ink, width=4)
        draw.line([(sx + 2, 0), (sx + 2, H)], fill=hi, width=1)
        for sy in range(10, H - 10, 14):
            draw.line([(sx, sy), (sx + 28, sy + 16)], fill=ink, width=2)
            draw.line([(sx, sy), (sx - 28, sy + 16)], fill=ink, width=2)
    img.save(path, "PNG")


def _gen_mirror_stone_tex(path: Path) -> None:
    W, H = 1024, 1024
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    u, v = x / W, y / H
    arr = np.zeros((H, W, 3), dtype=np.float32)
    arr[:, :] = np.array([138.0, 148.0, 166.0], dtype=np.float32)
    grain = np.sin(u * 20.0 + np.cos(v * 14.0) * 1.6) * 14.0
    arr += grain[..., None]
    img = Image.fromarray(_add_paper_grain(arr, 0.03), mode="RGB")
    draw = ImageDraw.Draw(img)
    ink = (26, 30, 40)
    for y0 in range(0, H, 96):
        draw.line([(0, y0), (W, y0)], fill=ink, width=3)
    for x0 in range(0, W, 128):
        draw.line([(x0, 0), (x0, H)], fill=ink, width=2)
    img.save(path, "PNG")


# ==============================================================================
# 2. SCULPTED TRUE-3D HERO POWER MODELS
# ==============================================================================

def add_ribbon_strip(
    md: MeshData,
    length: float,
    width_base: float,
    width_mid: float,
    segments: int = 16,
    offset: tuple[float, float, float] = (0.0, 0.0, 0.0),
    rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> None:
    """Create subdivided curved strip with clean UV.y=0 at root to UV.y=1 at tip for wind_plume_3d.gdshader."""
    rmat = _rot_mat(*rot_deg) if rot_deg != (0.0, 0.0, 0.0) else None
    grid: list[list[int]] = []
    cols = 4
    for ri in range(segments + 1):
        vf = ri / segments
        y = -vf * length
        # Taper cleanly to sharp feather tip at vf -> 1.0
        w = (width_base * (1.0 - vf) + width_mid * math.sin(vf * math.pi)) * (1.0 - vf ** 2.2)
        curve_z = math.sin(vf * math.pi) * (width_mid * 0.25)
        row: list[int] = []
        for ci in range(cols + 1):
            uf = ci / cols
            lx = (uf - 0.5) * 2.0 * w
            lz = curve_z - abs(uf - 0.5) * 0.008
            pt = _xform_pt((lx, y, lz), offset, rmat)
            nm = _xform_n((0.0, 0.15, 1.0), rmat)
            row.append(md.add_vertex(pt, nm, (uf, vf), 0.75 + 0.25 * vf))
        grid.append(row)
    for ri in range(segments):
        for ci in range(cols):
            md.add_quad(grid[ri][ci], grid[ri][ci + 1], grid[ri + 1][ci + 1], grid[ri + 1][ci], flip=False)


def build_power_vampire_chalice() -> list[MeshData]:
    # ~0.58m tall sculptural Gothic Blood Chalice + separate 3D Runic Eclipse Halo + Sloshing Fluid Surface
    chalice = MeshData("ChaliceBody")
    S = 5.6  # scale from 9.5cm relic proportion -> ~0.54m heroic centerpiece!
    outer_p = [
        (0.032 * S, 0.000 * S, 0.36), (0.033 * S, 0.005 * S, 0.74), (0.023 * S, 0.011 * S, 0.66),
        (0.012 * S, 0.018 * S, 0.50), (0.0085 * S, 0.026 * S, 0.80),
        (0.0145 * S, 0.032 * S, 0.96), (0.0165 * S, 0.035 * S, 1.00), (0.0138 * S, 0.039 * S, 0.92),
        (0.0082 * S, 0.044 * S, 0.68), (0.0102 * S, 0.052 * S, 0.54),
        (0.0225 * S, 0.059 * S, 0.70), (0.0315 * S, 0.070 * S, 0.88), (0.0365 * S, 0.083 * S, 0.96),
        (0.0400 * S, 0.095 * S, 1.00), (0.0412 * S, 0.100 * S, 0.96),
    ]
    inner_p = [
        (0.0260 * S, 0.068 * S, 0.24), (0.0310 * S, 0.079 * S, 0.38),
        (0.0345 * S, 0.090 * S, 0.56), (0.0362 * S, 0.100 * S, 0.78),
    ]
    add_lathe(chalice, outer_p, segs=48, flute_amp=0.045, flute_freq=12, cap_bottom=True, cap_top=False, uv_v_scale=1.6, invert_normals=False)
    add_lathe(chalice, inner_p, segs=48, cap_bottom=True, cap_top=False, invert_normals=True)
    add_torus(chalice, (0.0, 0.100 * S, 0.0), 0.0387 * S, 0.0032 * S, 48, 12, ao_val=0.96)
    add_torus(chalice, (0.0, 0.056 * S, 0.0), 0.0180 * S, 0.0030 * S, 32, 10, ao_val=0.78)
    add_torus(chalice, (0.0, 0.0045 * S, 0.0), 0.0332 * S, 0.0024 * S, 40, 10, ao_val=0.82)

    filigree = MeshData("GildedFiligree")
    rubies = MeshData("RubyGems")
    for gi in range(6):
        ang = gi * (math.tau / 6.0) + 0.25
        gx, gz = math.cos(ang) * 0.0390 * S, math.sin(ang) * 0.0390 * S
        add_ellipsoid(rubies, (gx, 0.080 * S, gz), (0.0056 * S, 0.0078 * S, 0.0056 * S), 14, 10, ao_bot=0.45, ao_top=1.0)
        add_torus(filigree, (gx * 0.96, 0.080 * S, gz * 0.96), 0.0072 * S, 0.0024 * S, 18, 8, rot_deg=(0.0, -math.degrees(ang), 90.0))
        # Bolder 24k Gothic buttress ribs from stem up to rim
        rib_pts = [
            (math.cos(ang) * 0.011 * S, 0.046 * S, math.sin(ang) * 0.011 * S),
            (math.cos(ang) * 0.025 * S, 0.059 * S, math.sin(ang) * 0.025 * S),
            (math.cos(ang) * 0.038 * S, 0.073 * S, math.sin(ang) * 0.038 * S),
            (math.cos(ang) * 0.043 * S, 0.097 * S, math.sin(ang) * 0.043 * S),
        ]
        add_swept_3d(filigree, rib_pts, [0.0026 * S, 0.0030 * S, 0.0032 * S, 0.0020 * S], segs=8)
    for si in range(12):
        sang = si * (math.tau / 12.0)
        add_ellipsoid(filigree, (math.cos(sang) * 0.041 * S, 0.098 * S, math.sin(sang) * 0.041 * S), (0.0032 * S, 0.0032 * S, 0.0032 * S), 10, 8)
    add_torus(filigree, (0.0, 0.035 * S, 0.0), 0.0175 * S, 0.0036 * S, 28, 8)
    add_torus(filigree, (0.0, 0.099 * S, 0.0), 0.0406 * S, 0.0026 * S, 40, 8)

    halo = MeshData("EclipseHaloRing")
    # True 3D sculpted gothic runic halo ring positioned around Z-plane behind chalice (rotates in GDScript!)
    halo_r = 0.36
    add_torus(halo, (0.0, 0.0, 0.0), halo_r, 0.016, 48, 10, rot_deg=(90.0, 0.0, 0.0))
    add_torus(halo, (0.0, 0.0, 0.0), halo_r - 0.045, 0.009, 48, 8, rot_deg=(90.0, 0.0, 0.0))
    for si in range(12):
        ang = si * (math.tau / 12.0)
        ca, sa = math.cos(ang), math.sin(ang)
        s_pts = [
            (ca * (halo_r - 0.05), sa * (halo_r - 0.05), 0.0),
            (ca * halo_r, sa * halo_r, 0.0),
            (ca * (halo_r + 0.095 if si % 2 == 0 else halo_r + 0.055), sa * (halo_r + 0.095 if si % 2 == 0 else halo_r + 0.055), 0.0),
        ]
        add_swept_3d(halo, s_pts, [0.010, 0.014, 0.002], segs=8)

    liquid = MeshData("LiquidBloodSurface")
    # High-resolution circular fluid disc at y = 0.094 * S (= 0.526m) for dynamic_fluid_3d.gdshader
    add_fluid_disc(liquid, (0.0, 0.094 * S, 0.0), 0.0352 * S, r_rings=14, a_segs=44, ao_center=0.72, ao_rim=0.98)

    return [
        finalize_mesh(chalice),
        finalize_mesh(filigree),
        finalize_mesh(rubies),
        finalize_mesh(halo),
        finalize_mesh(liquid),
    ]


def build_power_gothic_bat() -> list[MeshData]:
    # True 3D articulated Gothic Bat with hinged BatWingL / BatWingR
    body = MeshData("BatBody")
    add_ellipsoid(body, (0.0, 0.0, 0.0), (0.026, 0.022, 0.052), 14, 10)
    add_ellipsoid(body, (0.0, 0.012, 0.048), (0.020, 0.020, 0.022), 12, 8)
    for side in (-1.0, 1.0):
        add_lathe(body, [(0.007, 0.0, 0.5), (0.001, 0.026, 1.0)], segs=8, offset=(side * 0.012, 0.026, 0.046), rot_deg=(-12.0, 0.0, -side * 16.0))

    wings = []
    for label, sgn in [("BatWingL", -1.0), ("BatWingR", 1.0)]:
        wm = MeshData(label)
        # Wing arm bones + 3 membrane panels anchored cleanly at X=0 hinge
        arm_pts = [(0.0, 0.008, 0.012), (sgn * 0.075, 0.022, 0.026), (sgn * 0.145, 0.010, 0.004)]
        add_swept_3d(wm, arm_pts, [0.006, 0.005, 0.003], segs=8)
        for fi, (tip_x, tip_z) in enumerate([(0.065, -0.055), (0.115, -0.048), (0.165, -0.024)]):
            f_pts = [(sgn * 0.075, 0.020, 0.022), (sgn * tip_x, 0.006, tip_z)]
            add_swept_3d(wm, f_pts, [0.0035, 0.0012], segs=6)
        # Thin sculpted membrane plate
        add_rounded_box(wm, (sgn * 0.082, 0.006, -0.012), (0.078, 0.0022, 0.036), bevel=0.0012, subdiv=4, rot_deg=(0.0, sgn * 8.0, 0.0))
        wings.append(finalize_mesh(wm))
    return [finalize_mesh(body)] + wings


def build_power_storm_spear() -> list[MeshData]:
    # ~0.92m Pure Celestial Storm Spear (ZERO painted smoke, ZERO baked blue lightning, ZERO painted feathers!)
    shaft = MeshData("SpearShaft")
    add_lathe(shaft, [
        (0.004, -0.44, 0.65), (0.015, -0.40, 0.85), (0.016, -0.10, 0.90),
        (0.018, 0.12, 0.96), (0.021, 0.19, 1.00), (0.016, 0.21, 0.82),
    ], segs=24, flute_amp=0.03, flute_freq=8, cap_bottom=True, cap_top=True)

    guard = MeshData("RuneGuard")
    # Swept bronze-steel dragon-collar guard + etched rings + pommel cap
    g_pts = [(-0.115, 0.225, 0.0), (-0.055, 0.195, 0.0), (0.0, 0.188, 0.0), (0.055, 0.195, 0.0), (0.115, 0.225, 0.0)]
    add_swept_3d(guard, g_pts, [0.006, 0.012, 0.020, 0.012, 0.006], segs=12, aspect_b=1.2)
    add_torus(guard, (0.0, 0.190, 0.0), 0.025, 0.006, 28, 10)
    add_torus(guard, (0.0, -0.18, 0.0), 0.019, 0.004, 24, 8)
    add_torus(guard, (0.0, -0.39, 0.0), 0.020, 0.005, 24, 8)

    blade = MeshData("SpearBlade")
    def spear_head_mod(px: float, py: float, pz: float) -> tuple[float, float, float, float]:
        t = _clamp01((py - 0.19) / 0.34)
        # Ornate leafed celestial spearhead with lateral shoulders & razor tip
        width_env = math.sin(min(1.0, t * 1.15) * math.pi) * (1.25 - 0.85 * t) + (0.28 * (1.0 - t))
        edge = max(0.14, 1.0 - (abs(px) / 0.056) ** 1.15)
        ridge = 0.006 * math.exp(-(px / 0.010) ** 2) * (1.0 - t * 0.7)
        ao = 0.72 if ridge > 0.002 else 0.96
        return (px * max(0.05, width_env), py, pz * edge + math.copysign(ridge, pz) * 0.5, ao)
    add_rounded_box(blade, (0.0, 0.36, 0.0), (0.054, 0.17, 0.012), bevel=0.0022, subdiv=10, sculpt_fn=spear_head_mod)

    plume = MeshData("WindPlumeTassel")
    # Twin articulated wind-driven feather strips hanging cleanly under RuneGuard (root at y=0.184, UV.y=0->1)
    add_ribbon_strip(plume, length=0.28, width_base=0.026, width_mid=0.044, segments=18, offset=(-0.026, 0.184, 0.014), rot_deg=(4.0, 8.0, -14.0))
    add_ribbon_strip(plume, length=0.25, width_base=0.022, width_mid=0.038, segments=16, offset=(0.026, 0.184, -0.012), rot_deg=(-4.0, -10.0, 14.0))

    return [finalize_mesh(shaft), finalize_mesh(guard), finalize_mesh(blade), finalize_mesh(plume)]


def build_power_ash_phoenix() -> list[MeshData]:
    # Sculpted Organic Hand-Drawn 3D Ash Phoenix (~0.78m span) — ZERO blocky rectangular feathers!
    body = MeshData("Body")
    # Aerodynamic breast + torso taper
    torso_pts = [(0.0, -0.11, -0.02), (0.0, -0.03, 0.005), (0.0, 0.05, 0.014), (0.0, 0.11, 0.005)]
    add_swept_3d(body, torso_pts, [0.024, 0.064, 0.072, 0.048], segs=20, aspect_b=0.86)
    # S-curved neck + sculpted raptor head + hooked beak + 5 sweeping crest plumes
    neck_pts = [(0.0, 0.09, 0.004), (0.0, 0.16, 0.028), (0.0, 0.22, 0.046), (0.0, 0.265, 0.076)]
    add_swept_3d(body, neck_pts, [0.044, 0.034, 0.029, 0.025], segs=16)
    add_ellipsoid(body, (0.0, 0.270, 0.080), (0.024, 0.024, 0.032), 14, 10)
    add_swept_3d(body, [(0.0, 0.272, 0.098), (0.0, 0.264, 0.132), (0.0, 0.240, 0.146)], [0.014, 0.008, 0.002], segs=10)
    for ci in range(5):
        off_x = (ci - 2) * 0.011
        drop_y = abs(ci - 2) * 0.012
        crest_pts = [
            (off_x * 0.3, 0.284, 0.068),
            (off_x * 0.8, 0.338 - drop_y * 0.4, 0.028),
            (off_x * 1.4, 0.365 - drop_y, -0.028),
        ]
        add_swept_3d(body, crest_pts, [0.009, 0.012, 0.002], segs=8, aspect_b=0.22)

    parts: list[MeshData] = [finalize_mesh(body)]
    # Articulated inner + outer wings pivoted cleanly at local zero inside each node — carved swept airfoil feathers!
    for sgn, pfx in [(-1.0, "WingL"), (1.0, "WingR")]:
        w_in = MeshData(f"{pfx}_In")
        add_swept_3d(w_in, [(0.0, 0.0, 0.0), (sgn * 0.12, 0.045, -0.015), (sgn * 0.22, 0.062, -0.032)], [0.024, 0.019, 0.014], segs=12)
        for fi in range(7):
            u = fi / 6.0
            rx = sgn * (0.035 + u * 0.185)
            ry = 0.014 + u * 0.036
            rz = -0.018 - u * 0.014
            plen = 0.155 + math.sin(u * math.pi) * 0.042
            f_pts = [
                (rx, ry, rz),
                (rx + sgn * 0.016, ry - plen * 0.52, rz - 0.016),
                (rx + sgn * 0.036, ry - plen, rz - 0.042),
            ]
            add_swept_3d(w_in, f_pts, [0.022, 0.026, 0.004], segs=10, aspect_b=0.17)
        parts.append(finalize_mesh(w_in))

        w_out = MeshData(f"{pfx}_Out")
        add_swept_3d(w_out, [(0.0, 0.0, 0.0), (sgn * 0.14, 0.038, -0.020), (sgn * 0.26, 0.068, -0.045)], [0.015, 0.011, 0.005], segs=10)
        for fi in range(8):
            u = fi / 7.0
            rx = sgn * (0.020 + u * 0.220)
            ry = 0.008 + u * 0.052
            rz = -0.012 - u * 0.028
            plen = 0.175 - u * 0.035
            arc_x = rx + sgn * (0.045 + u * 0.075)
            p_pts = [
                (rx, ry, rz),
                (rx + sgn * 0.024, ry - plen * 0.45, rz - 0.014),
                (arc_x, ry - plen, rz - 0.038),
            ]
            add_swept_3d(w_out, p_pts, [0.018, 0.022, 0.003], segs=10, aspect_b=0.16)
        parts.append(finalize_mesh(w_out))

    tail = MeshData("TailPlumes")
    for ti in (-2.0, -1.0, 0.0, 1.0, 2.0):
        spread = ti * 0.046
        len_t = 0.36 - abs(ti) * 0.035
        t_pts = [
            (ti * 0.014, -0.09, -0.018),
            (spread * 0.75, -0.21, -0.056),
            (spread * 1.45, -0.09 - len_t, -0.105 - abs(ti) * 0.012),
        ]
        add_swept_3d(tail, t_pts, [0.016, 0.025, 0.0035], segs=12, aspect_b=0.20)
    parts.append(finalize_mesh(tail))
    return parts


def build_power_mirror_gate() -> list[MeshData]:
    # ~0.78m Architectural Gothic Double Mirror Portal with deep sculpted stone frame, gold filigree & dual glass panes
    stone = MeshData("StoneArchFrame")
    gold = MeshData("GildedFiligree")
    glass_l = MeshData("MirrorGlassL")
    glass_r = MeshData("MirrorGlassR")

    # Stepped carved octagonal dais plinth
    add_rounded_box(stone, (0.0, 0.024, 0.0), (0.34, 0.024, 0.095), bevel=0.008, subdiv=5)
    # 3 Gothic buttress columns (left, center mullion, right) + top spires
    for cx, col_w in [(-0.27, 0.038), (0.0, 0.024), (0.27, 0.038)]:
        add_rounded_box(stone, (cx, 0.31, 0.0), (col_w, 0.28, 0.044), bevel=0.008, subdiv=6)
        add_lathe(stone, [(col_w * 1.15, 0.59, 0.65), (col_w * 0.55, 0.70, 0.92), (0.003, 0.79, 1.0)], segs=12, offset=(cx, 0.0, 0.0))
        add_torus(gold, (cx, 0.59, 0.0), col_w * 1.1, 0.007, 16, 6)

    # Pointed twin gothic arch beams + top rose filigree
    for side in (-1.0, 1.0):
        ax_pts = [(side * 0.27, 0.56, 0.0), (side * 0.20, 0.68, 0.0), (side * 0.135, 0.74, 0.0), (side * 0.06, 0.68, 0.0), (0.0, 0.56, 0.0)]
        add_swept_3d(stone, ax_pts, [0.030, 0.028, 0.032, 0.028, 0.024], segs=10, aspect_b=1.35)
        add_swept_3d(gold, ax_pts, [0.016, 0.018, 0.022, 0.018, 0.016], segs=8, aspect_b=1.45)
        # Vertical glass mirror plate (solid thin slab facing +Z & -Z cleanly!)
        gx = side * 0.135
        target_g = glass_l if side < 0.0 else glass_r
        add_rounded_box(target_g, (gx, 0.35, 0.0), (0.105, 0.26, 0.010), bevel=0.003, subdiv=8)

    add_torus(gold, (0.0, 0.75, 0.0), 0.056, 0.009, 24, 8, rot_deg=(90.0, 0.0, 0.0))
    return [finalize_mesh(stone), finalize_mesh(gold), finalize_mesh(glass_l), finalize_mesh(glass_r)]


def build_power_mirror_shard() -> list[MeshData]:
    # Faceted beveled 3D crystal mirror shard + gilded filigree rim for 3D explosion bursts
    crystal = MeshData("MirrorCrystal")
    def shard_mod(px, py, pz):
        t = (py + 0.09) / 0.18
        w = max(0.08, 1.0 - abs(t - 0.35) * 1.4)
        return (px * w, py, pz * (0.4 + 0.6 * (1.0 - abs(px) / 0.045)), 0.85)
    add_rounded_box(crystal, (0.0, 0.0, 0.0), (0.042, 0.092, 0.010), bevel=0.003, subdiv=5, sculpt_fn=shard_mod)
    rim = MeshData("ShardGoldRim")
    add_rounded_box(rim, (-0.016, -0.055, 0.0), (0.016, 0.016, 0.012), bevel=0.0025, subdiv=3)
    return [finalize_mesh(crystal), finalize_mesh(rim)]


def build_power_alchemist_crucible() -> list[MeshData]:
    # ~0.64m Forged Brass & Bronze Alchemy Crucible + Condenser Coils + 2 Zodiac Astrolabe Rings + Live Liquid Surface
    bowl = MeshData("CrucibleBowl")
    S = 5.0
    b_out = [
        (0.000, 0.018 * S, 0.45), (0.026 * S, 0.022 * S, 0.75), (0.038 * S, 0.036 * S, 0.90),
        (0.042 * S, 0.054 * S, 0.98), (0.036 * S, 0.068 * S, 0.96), (0.039 * S, 0.075 * S, 1.00),
    ]
    b_in = [
        (0.025 * S, 0.042 * S, 0.32), (0.031 * S, 0.056 * S, 0.48), (0.033 * S, 0.075 * S, 0.72),
    ]
    add_lathe(bowl, b_out, segs=40, cap_bottom=True, cap_top=False, invert_normals=False)
    add_lathe(bowl, b_in, segs=40, cap_bottom=True, cap_top=False, invert_normals=True)
    add_torus(bowl, (0.0, 0.075 * S, 0.0), 0.036 * S, 0.0032 * S, 40, 10)
    for fi in range(3):
        a = fi * (math.tau / 3.0)
        leg_pts = [(math.cos(a) * 0.036 * S, 0.028 * S, math.sin(a) * 0.036 * S), (math.cos(a) * 0.048 * S, 0.0, math.sin(a) * 0.048 * S)]
        add_swept_3d(bowl, leg_pts, [0.006 * S, 0.0045 * S], segs=8)

    tubes = MeshData("CopperTubes")
    for sgn in (-1.0, 1.0):
        c_pts = [
            (sgn * 0.036 * S, 0.064 * S, 0.0),
            (sgn * 0.056 * S, 0.078 * S, 0.02),
            (sgn * 0.050 * S, 0.098 * S, 0.04),
            (sgn * 0.020 * S, 0.110 * S, 0.0),
        ]
        add_swept_3d(tubes, c_pts, [0.004 * S, 0.0035 * S, 0.0032 * S, 0.0038 * S], segs=10)

    ring_out = MeshData("AstrolabeOuter")
    add_torus(ring_out, (0.0, 0.0, 0.0), 0.32, 0.012, 48, 8)
    for ti in range(8):
        a = ti * (math.tau / 8.0)
        add_rounded_box(ring_out, (math.cos(a) * 0.32, 0.0, math.sin(a) * 0.32), (0.014, 0.014, 0.014), bevel=0.003, subdiv=3, rot_deg=(0.0, -math.degrees(a), 0.0))

    ring_in = MeshData("AstrolabeInner")
    add_torus(ring_in, (0.0, 0.0, 0.0), 0.25, 0.009, 44, 8)

    glass = MeshData("GlassRetort")
    add_ellipsoid(glass, (0.0, 0.106 * S, 0.0), (0.026 * S, 0.022 * S, 0.026 * S), 24, 16)

    liquid = MeshData("ElixirLiquidSurface")
    add_fluid_disc(liquid, (0.0, 0.069 * S, 0.0), 0.0315 * S, r_rings=12, a_segs=40, ao_center=0.72, ao_rim=0.98)

    return [
        finalize_mesh(bowl),
        finalize_mesh(tubes),
        finalize_mesh(ring_out),
        finalize_mesh(ring_in),
        finalize_mesh(glass),
        finalize_mesh(liquid),
    ]


# ==============================================================================
# 3. POWER CARDS #6-15 SCULPTED TRUE-3D HERO MODELS + 3D PROJECTILES
# ==============================================================================

def build_power_liquid_drop() -> list[MeshData]:
    # Clean tapered 3D liquid droplet for Blood, Elixir, Molten Gold & Royal Wax (replaces raw SphereMesh!)
    drop = MeshData("LiquidDrop")
    add_lathe(drop, [
        (0.003, -0.018, 0.72), (0.012, -0.012, 0.88), (0.013, -0.002, 0.96),
        (0.009, 0.010, 0.98), (0.0035, 0.022, 1.00),
    ], segs=16, cap_bottom=True, cap_top=True)
    return [finalize_mesh(drop)]


def build_power_midas_gauntlet() -> list[MeshData]:
    # Sculpted Articulated 3D Gilded Knight Gauntlet + Overflowing Molten Gold Chalice (#6 SPEC_MIDAS)
    cuff = MeshData("GauntletCuff")
    add_lathe(cuff, [
        (0.068, -0.14, 0.65), (0.058, -0.07, 0.80), (0.054, 0.00, 0.90),
        (0.066, 0.07, 0.96), (0.074, 0.10, 1.00),
    ], segs=24, flute_amp=0.04, flute_freq=10, cap_bottom=True, cap_top=True)
    add_torus(cuff, (0.0, 0.095, 0.0), 0.072, 0.009, 24, 8)
    add_torus(cuff, (0.0, -0.135, 0.0), 0.068, 0.009, 24, 8)

    palm = MeshData("GauntletPalm")
    add_rounded_box(palm, (0.0, 0.16, 0.0), (0.074, 0.088, 0.032), bevel=0.012, subdiv=6)
    for ki in range(4):
        kx = (ki - 1.5) * 0.034
        add_ellipsoid(palm, (kx, 0.238, 0.020), (0.014, 0.014, 0.014), 10, 8)

    parts = [finalize_mesh(cuff), finalize_mesh(palm)]
    finger_specs = [
        ("ThumbFinger", (-0.076, 0.145, 0.030), (-20.0, 28.0, 40.0), 0.095),
        ("IndexFinger", (-0.052, 0.242, 0.012), (24.0, 0.0, 8.0), 0.125),
        ("MiddleFinger", (-0.017, 0.246, 0.012), (26.0, 0.0, 2.0), 0.135),
        ("RingFinger", (0.018, 0.244, 0.012), (25.0, 0.0, -3.0), 0.125),
        ("PinkyFinger", (0.052, 0.236, 0.012), (22.0, 0.0, -9.0), 0.105),
    ]
    for fname, fpos, frot, flen in finger_specs:
        fm = MeshData(fname)
        # Pivot at local zero inside node so fingers curl cleanly around the card/gold!
        add_swept_3d(fm, [(0.0, 0.0, 0.0), (0.0, flen * 0.45, 0.025), (0.0, flen * 0.85, 0.068), (0.0, flen, 0.095)], [0.015, 0.014, 0.012, 0.009], segs=8, aspect_b=0.85)
        add_torus(fm, (0.0, flen * 0.45, 0.025), 0.015, 0.003, 12, 6, rot_deg=(90.0, 0.0, 0.0))
        add_torus(fm, (0.0, flen * 0.82, 0.064), 0.013, 0.003, 12, 6, rot_deg=(90.0, 0.0, 0.0))
        parts.append(finalize_mesh(fm))

    gold_fluid = MeshData("MoltenGoldSurface")
    add_fluid_disc(gold_fluid, (0.0, 0.008, 0.0), 0.165, r_rings=10, a_segs=32, ao_center=0.76, ao_rim=0.98)
    parts.append(finalize_mesh(gold_fluid))
    return parts


def build_power_gold_florin() -> list[MeshData]:
    # Stamped Sculpted 3D Royal Florin Coin (#6 SPEC_MIDAS & #13 SPEC_GAMBLER)
    coin = MeshData("GoldFlorin")
    add_lathe(coin, [
        (0.056, -0.008, 0.85), (0.060, 0.0, 0.96), (0.056, 0.008, 0.85),
    ], segs=24, cap_bottom=True, cap_top=True)
    add_torus(coin, (0.0, 0.007, 0.0), 0.048, 0.004, 24, 6)
    add_torus(coin, (0.0, -0.007, 0.0), 0.048, 0.004, 24, 6)
    add_ellipsoid(coin, (0.0, 0.008, 0.0), (0.020, 0.003, 0.020), 10, 6)
    return [finalize_mesh(coin)]


def build_power_chronos_astrolabe() -> list[MeshData]:
    # Sculpted 3D Brass Astrolabe & Reverse-Sand Timepiece (#7 SPEC_CHRONOS)
    frame = MeshData("ChronosFrame")
    add_torus(frame, (0.0, 0.0, 0.0), 0.36, 0.022, 48, 10, rot_deg=(90.0, 0.0, 0.0))
    for sgn in (-1.0, 1.0):
        add_rounded_box(frame, (0.0, sgn * 0.25, 0.0), (0.14, 0.018, 0.075), bevel=0.005, subdiv=4)
    for ci in range(4):
        a = ci * (math.tau / 4.0) + math.pi * 0.25
        px, pz = math.cos(a) * 0.11, math.sin(a) * 0.045
        add_lathe(frame, [(0.011, -0.24, 0.7), (0.016, 0.0, 0.95), (0.011, 0.24, 0.7)], segs=12, offset=(px, 0.0, pz), cap_bottom=True, cap_top=True)

    parts = [finalize_mesh(frame)]
    # 3 Concentric rotating gear rings
    for gi, (gr, gt, teeth) in enumerate([(0.30, 0.012, 16), (0.24, 0.010, 12), (0.18, 0.008, 8)]):
        gm = MeshData(f"GearRing{gi + 1}")
        add_torus(gm, (0.0, 0.0, 0.0), gr, gt, 40, 8, rot_deg=(90.0, 0.0, 0.0))
        for ti in range(teeth):
            ta = ti * (math.tau / float(teeth))
            add_rounded_box(gm, (math.cos(ta) * (gr + gt * 1.1), math.sin(ta) * (gr + gt * 1.1), 0.0), (0.012, 0.018, 0.012), bevel=0.002, subdiv=3, rot_deg=(0.0, 0.0, math.degrees(ta)))
        parts.append(finalize_mesh(gm))

    glass = MeshData("HourglassGlass")
    add_lathe(glass, [
        (0.088, -0.22, 0.7), (0.095, -0.15, 0.88), (0.048, -0.06, 0.96),
        (0.016, 0.0, 1.0), (0.048, 0.06, 0.96), (0.095, 0.15, 0.88), (0.088, 0.22, 0.7),
    ], segs=28, cap_bottom=True, cap_top=True)
    parts.append(finalize_mesh(glass))

    hr_hand = MeshData("ClockHandHr")
    add_swept_3d(hr_hand, [(0.0, 0.0, 0.025), (0.0, 0.09, 0.025), (0.0, 0.15, 0.025)], [0.010, 0.008, 0.002], segs=6, aspect_b=0.4)
    min_hand = MeshData("ClockHandMin")
    add_swept_3d(min_hand, [(0.0, 0.0, 0.032), (0.0, 0.13, 0.032), (0.0, 0.22, 0.032)], [0.008, 0.006, 0.002], segs=6, aspect_b=0.4)
    parts.extend([finalize_mesh(hr_hand), finalize_mesh(min_hand)])
    return parts


def build_power_oracle_eye() -> list[MeshData]:
    # Sculpted 3D Celestial Sunburst Eye with Hinged Metallic Eyelids (#8 SPEC_ORACLE)
    sun = MeshData("SunburstRing")
    add_torus(sun, (0.0, 0.0, 0.0), 0.29, 0.018, 44, 10, rot_deg=(90.0, 0.0, 0.0))
    add_torus(sun, (0.0, 0.0, 0.0), 0.35, 0.010, 44, 8, rot_deg=(90.0, 0.0, 0.0))
    for ri in range(16):
        ang = ri * (math.tau / 16.0)
        ca, sa = math.cos(ang), math.sin(ang)
        r_out = 0.48 if ri % 2 == 0 else 0.40
        add_swept_3d(sun, [(ca * 0.29, sa * 0.29, 0.0), (ca * r_out, sa * r_out, 0.0)], [0.018 if ri % 2 == 0 else 0.012, 0.002], segs=6, aspect_b=0.45)

    eyeball = MeshData("Eyeball")
    add_ellipsoid(eyeball, (0.0, 0.0, 0.0), (0.175, 0.175, 0.175), 24, 16)
    pupil = MeshData("CrystalPupil")
    add_ellipsoid(pupil, (0.0, 0.0, 0.155), (0.068, 0.088, 0.032), 16, 12)
    add_torus(pupil, (0.0, 0.0, 0.150), 0.086, 0.008, 24, 8, rot_deg=(90.0, 0.0, 0.0))

    lid_top = MeshData("EyelidTop")
    add_swept_3d(lid_top, [(-0.20, 0.0, 0.04), (-0.11, 0.095, 0.14), (0.0, 0.13, 0.18), (0.11, 0.095, 0.14), (0.20, 0.0, 0.04)], [0.022, 0.028, 0.030, 0.028, 0.022], segs=12, aspect_b=0.6)
    lid_bot = MeshData("EyelidBot")
    add_swept_3d(lid_bot, [(-0.20, 0.0, 0.04), (-0.11, -0.095, 0.14), (0.0, -0.13, 0.18), (0.11, -0.095, 0.14), (0.20, 0.0, 0.04)], [0.022, 0.028, 0.030, 0.028, 0.022], segs=12, aspect_b=0.6)

    return [finalize_mesh(sun), finalize_mesh(eyeball), finalize_mesh(pupil), finalize_mesh(lid_top), finalize_mesh(lid_bot)]


def build_power_jester_mask() -> list[MeshData]:
    # Sculpted 3D Venetian Jester Mask + 3-Horn Fool's Cap + Swinging Brass Bells (#9 SPEC_JESTER)
    mask = MeshData("MaskFace")
    add_ellipsoid(mask, (0.0, 0.0, 0.0), (0.16, 0.21, 0.095), 24, 16)
    add_swept_3d(mask, [(-0.11, -0.05, 0.075), (0.0, -0.10, 0.105), (0.11, -0.05, 0.075)], [0.012, 0.016, 0.012], segs=10)
    add_swept_3d(mask, [(0.0, 0.04, 0.092), (0.0, -0.02, 0.145)], [0.022, 0.010], segs=8)

    cap = MeshData("JesterCap")
    for sgn in (-1.0, 0.0, 1.0):
        hx = sgn * 0.26
        hy = 0.28 if sgn == 0.0 else 0.19
        hz = -0.04
        add_swept_3d(cap, [(sgn * 0.07, 0.16, 0.0), (hx * 0.65, 0.30, -0.01), (hx, hy, hz)], [0.044, 0.030, 0.014], segs=12)

    bells = MeshData("JesterBells")
    for sgn in (-1.0, 0.0, 1.0):
        hx = sgn * 0.26
        hy = 0.28 if sgn == 0.0 else 0.19
        add_ellipsoid(bells, (hx, hy - 0.032, -0.04), (0.032, 0.036, 0.032), 14, 10)
        add_torus(bells, (hx, hy - 0.032, -0.04), 0.032, 0.005, 16, 6)

    return [finalize_mesh(mask), finalize_mesh(cap), finalize_mesh(bells)]


def build_power_hex_grimoire() -> list[MeshData]:
    # Heavy Forged 3D Cursed Grimoire with Hinged Covers & Snapping Iron Chains (#10 SPEC_HEX)
    spine = MeshData("BookSpine")
    add_rounded_box(spine, (0.0, 0.0, -0.02), (0.038, 0.24, 0.032), bevel=0.008, subdiv=4)
    pages = MeshData("BookPages")
    add_rounded_box(pages, (0.0, 0.0, 0.02), (0.19, 0.22, 0.026), bevel=0.006, subdiv=4)

    cover_l = MeshData("CoverLeft")
    add_rounded_box(cover_l, (-0.11, 0.0, 0.0), (0.11, 0.24, 0.016), bevel=0.005, subdiv=4)
    add_torus(cover_l, (-0.11, 0.0, 0.016), 0.056, 0.007, 24, 8, rot_deg=(90.0, 0.0, 0.0))

    cover_r = MeshData("CoverRight")
    add_rounded_box(cover_r, (0.11, 0.0, 0.0), (0.11, 0.24, 0.016), bevel=0.005, subdiv=4)
    add_torus(cover_r, (0.11, 0.0, 0.016), 0.056, 0.007, 24, 8, rot_deg=(90.0, 0.0, 0.0))

    chains = MeshData("IronChains")
    for ci in (-0.10, 0.0, 0.10):
        for li in range(5):
            lx = -0.18 + li * 0.09
            add_torus(chains, (lx, ci, 0.042), 0.026, 0.007, 16, 6, rot_deg=(0.0, 90.0 if li % 2 == 0 else 0.0, 0.0))

    return [finalize_mesh(spine), finalize_mesh(pages), finalize_mesh(cover_l), finalize_mesh(cover_r), finalize_mesh(chains)]


def build_power_hex_thorn() -> list[MeshData]:
    # Sharp Sculpted Obsidian Curse Thorn Projectile (#10 SPEC_HEX)
    thorn = MeshData("HexThorn")
    add_lathe(thorn, [
        (0.016, -0.14, 0.6), (0.022, -0.06, 0.85), (0.014, 0.04, 0.95), (0.003, 0.16, 1.0),
    ], segs=12, cap_bottom=True, cap_top=True)
    return [finalize_mesh(thorn)]


def build_power_rune_magnet() -> list[MeshData]:
    # Forged Black-Steel & Copper Runic Horseshoe Magnet (#11 SPEC_MAGNET)
    body = MeshData("MagnetBody")
    u_pts = [
        (-0.18, -0.24, 0.0), (-0.18, 0.06, 0.0), (-0.13, 0.20, 0.0),
        (0.0, 0.26, 0.0), (0.13, 0.20, 0.0), (0.18, 0.06, 0.0), (0.18, -0.24, 0.0),
    ]
    add_swept_3d(body, u_pts, [0.046] * len(u_pts), segs=18, aspect_b=0.72)

    coils = MeshData("CopperCoils")
    for sgn in (-1.0, 1.0):
        for ci in range(5):
            cy = -0.10 + ci * 0.032
            add_torus(coils, (sgn * 0.18, cy, 0.0), 0.052, 0.009, 20, 8)

    pole_n = MeshData("PoleNorth")
    add_rounded_box(pole_n, (-0.18, -0.28, 0.0), (0.048, 0.052, 0.038), bevel=0.006, subdiv=4)
    pole_s = MeshData("PoleSouth")
    add_rounded_box(pole_s, (0.18, -0.28, 0.0), (0.048, 0.052, 0.038), bevel=0.006, subdiv=4)

    return [finalize_mesh(body), finalize_mesh(coils), finalize_mesh(pole_n), finalize_mesh(pole_s)]


def build_power_iron_bastion() -> list[MeshData]:
    # Twin Monumental Gothic Riveted Pavise Shields + Oak Plinth (#12 SPEC_SHIELD)
    sh_l = MeshData("ShieldLeft")
    sh_r = MeshData("ShieldRight")
    cross = MeshData("GildedCrosses")
    for sh, cx, ry in [(sh_l, -0.22, -16.0), (sh_r, 0.22, 16.0)]:
        add_rounded_box(sh, (cx, 0.34, 0.0), (0.16, 0.30, 0.022), bevel=0.007, subdiv=6, rot_deg=(0.0, ry, 0.0))
        add_rounded_box(cross, (cx, 0.36, 0.024), (0.022, 0.22, 0.008), bevel=0.002, subdiv=3, rot_deg=(0.0, ry, 0.0))
        add_rounded_box(cross, (cx, 0.42, 0.024), (0.12, 0.022, 0.008), bevel=0.002, subdiv=3, rot_deg=(0.0, ry, 0.0))
    return [finalize_mesh(sh_l), finalize_mesh(sh_r), finalize_mesh(cross)]


def build_power_gambler_dice() -> list[MeshData]:
    # Pair of Beveled Carved Bone Dice with Recessed/Inlaid Gold Pips (#13 SPEC_GAMBLER)
    parts = []
    for label, x_off in [("DieA", -0.15), ("DieB", 0.15)]:
        die = MeshData(label)
        add_rounded_box(die, (0.0, 0.0, 0.0), (0.088, 0.088, 0.088), bevel=0.016, subdiv=6)
        pips = MeshData(f"{label}Pips")
        # Gold inlay pips on +Y face (6 pips) & +Z face (5 pips)
        for px, pz in [(-0.042, -0.042), (-0.042, 0.0), (-0.042, 0.042), (0.042, -0.042), (0.042, 0.0), (0.042, 0.042)]:
            add_ellipsoid(pips, (px, 0.088, pz), (0.011, 0.004, 0.011), 10, 6)
        for px, py in [(-0.042, -0.042), (0.042, -0.042), (0.0, 0.0), (-0.042, 0.042), (0.042, 0.042)]:
            add_ellipsoid(pips, (px, py, 0.088), (0.011, 0.011, 0.004), 10, 6)
        parts.extend([finalize_mesh(die), finalize_mesh(pips)])
    return parts


def build_power_gambler_wheel() -> list[MeshData]:
    # Sculpted Brass Roulette / Fortune Wheel (#13 SPEC_GAMBLER)
    wheel = MeshData("FortuneWheel")
    add_torus(wheel, (0.0, 0.0, 0.0), 0.36, 0.022, 48, 10, rot_deg=(90.0, 0.0, 0.0))
    add_torus(wheel, (0.0, 0.0, 0.0), 0.11, 0.016, 28, 8, rot_deg=(90.0, 0.0, 0.0))
    for si in range(8):
        a = si * (math.tau / 8.0)
        add_swept_3d(wheel, [(0.0, 0.0, 0.0), (math.cos(a) * 0.35, math.sin(a) * 0.35, 0.0)], [0.012, 0.009], segs=6)
    pointer = MeshData("WheelPointer")
    add_swept_3d(pointer, [(0.0, 0.44, 0.02), (0.0, 0.35, 0.02)], [0.022, 0.003], segs=6, aspect_b=0.4)
    return [finalize_mesh(wheel), finalize_mesh(pointer)]


def build_power_frost_plague() -> list[MeshData]:
    # Sculpted 3D Plague Doctor Mask + Crystal Lenses + Frost Crown (#14 SPEC_PLAGUE)
    mask = MeshData("PlagueMask")
    add_ellipsoid(mask, (0.0, 0.04, -0.04), (0.145, 0.175, 0.135), 20, 14)
    # Sculpted curved plague beak projecting toward +Z
    beak_pts = [(0.0, 0.01, 0.06), (0.0, -0.02, 0.18), (0.0, -0.07, 0.30), (0.0, -0.14, 0.38)]
    add_swept_3d(mask, beak_pts, [0.068, 0.046, 0.026, 0.006], segs=16, aspect_b=0.88)

    lenses = MeshData("CrystalLenses")
    for sgn in (-1.0, 1.0):
        add_ellipsoid(lenses, (sgn * 0.068, 0.085, 0.085), (0.038, 0.038, 0.022), 14, 10)
        add_torus(lenses, (sgn * 0.068, 0.085, 0.088), 0.042, 0.007, 20, 8, rot_deg=(90.0, -sgn * 18.0, 0.0))

    crown = MeshData("FrostCrown")
    add_torus(crown, (0.0, 0.18, -0.02), 0.145, 0.012, 28, 8)
    for ci in range(7):
        ca = -0.9 + ci * 0.3
        sx, sz = math.sin(ca) * 0.145, math.cos(ca) * 0.145 - 0.02
        add_lathe(crown, [(0.016, 0.18, 0.7), (0.003, 0.30 + (ci % 2) * 0.06, 1.0)], segs=8, offset=(sx, 0.0, sz), cap_bottom=True, cap_top=True)

    return [finalize_mesh(mask), finalize_mesh(lenses), finalize_mesh(crown)]


def build_power_icicle_shard() -> list[MeshData]:
    # Sharp Sculpted Faceted Ice Spike (#14 SPEC_PLAGUE)
    ice = MeshData("IcicleShard")
    add_lathe(ice, [
        (0.024, -0.14, 0.6), (0.018, 0.0, 0.85), (0.003, 0.18, 1.0),
    ], segs=6, cap_bottom=True, cap_top=True)
    return [finalize_mesh(ice)]


def build_power_royal_crown() -> list[MeshData]:
    # Sculpted 3D Imperial Sovereign Crown + Crossed Scepters + Wax-Sealed Scroll (#15 SPEC_CROWN)
    band = MeshData("CrownBand")
    add_lathe(band, [
        (0.155, 0.0, 0.7), (0.165, 0.06, 0.96), (0.175, 0.11, 1.0),
    ], segs=36, flute_amp=0.04, flute_freq=12, cap_bottom=True, cap_top=False)
    add_torus(band, (0.0, 0.012, 0.0), 0.160, 0.010, 36, 8)
    add_torus(band, (0.0, 0.105, 0.0), 0.176, 0.010, 36, 8)
    # 4 imperial crossing gold arches + orb & cross finial
    for ai in range(4):
        a = ai * (math.tau / 4.0)
        ca, sa = math.cos(a), math.sin(a)
        arch_pts = [(ca * 0.165, 0.105, sa * 0.165), (ca * 0.125, 0.215, sa * 0.125), (0.0, 0.245, 0.0)]
        add_swept_3d(band, arch_pts, [0.012, 0.010, 0.012], segs=10)
    add_ellipsoid(band, (0.0, 0.268, 0.0), (0.024, 0.024, 0.024), 12, 8)
    add_rounded_box(band, (0.0, 0.312, 0.0), (0.008, 0.028, 0.008), bevel=0.002, subdiv=3)
    add_rounded_box(band, (0.0, 0.318, 0.0), (0.022, 0.007, 0.008), bevel=0.002, subdiv=3)

    velvet = MeshData("VelvetCap")
    add_ellipsoid(velvet, (0.0, 0.135, 0.0), (0.145, 0.088, 0.145), 24, 14)

    gems = MeshData("CrownGems")
    for gi in range(8):
        ga = gi * (math.tau / 8.0)
        add_ellipsoid(gems, (math.cos(ga) * 0.168, 0.060, math.sin(ga) * 0.168), (0.016, 0.022, 0.016), 10, 8)

    scepters = MeshData("Scepters")
    for sgn in (-1.0, 1.0):
        add_swept_3d(scepters, [(sgn * 0.22, -0.18, -0.05), (-sgn * 0.20, 0.28, -0.05)], [0.012, 0.014], segs=10)
        add_ellipsoid(scepters, (-sgn * 0.20, 0.29, -0.05), (0.028, 0.028, 0.028), 12, 8)

    return [finalize_mesh(band), finalize_mesh(velvet), finalize_mesh(gems), finalize_mesh(scepters)]


def main() -> None:
    HERO_MODEL_DIR.mkdir(parents=True, exist_ok=True)
    HERO_TEX_DIR.mkdir(parents=True, exist_ok=True)

    print("1/2 Generating clean no-VFX woodcut textures for ALL 15 Power Card 3D heroes...")
    _gen_clean_metal_tex(HERO_TEX_DIR / "chalice_obsidian_ink.png", (152.0, 142.0, 146.0), (26, 16, 18), 16)
    _gen_clean_metal_tex(HERO_TEX_DIR / "gilded_brass_ink.png", (214.0, 164.0, 68.0), (42, 26, 12), 20)
    _gen_clean_metal_tex(HERO_TEX_DIR / "storm_steel_ink.png", (184.0, 202.0, 224.0), (28, 36, 52), 22)
    _gen_clean_metal_tex(HERO_TEX_DIR / "dark_ash_wood_ink.png", (92.0, 62.0, 42.0), (24, 16, 10), 28)
    _gen_clean_metal_tex(HERO_TEX_DIR / "copper_alembic_ink.png", (192.0, 108.0, 64.0), (46, 22, 14), 18)
    _gen_clean_metal_tex(HERO_TEX_DIR / "bone_ivory_ink.png", (232.0, 218.0, 188.0), (48, 36, 24), 14)
    _gen_clean_metal_tex(HERO_TEX_DIR / "royal_crimson_velvet_ink.png", (142.0, 24.0, 34.0), (32, 8, 12), 16)
    _gen_clean_metal_tex(HERO_TEX_DIR / "obsidian_iron_ink.png", (76.0, 74.0, 86.0), (14, 12, 18), 22)
    _gen_clean_metal_tex(HERO_TEX_DIR / "frost_ice_crystal_ink.png", (152.0, 224.0, 238.0), (24, 52, 68), 18)
    _gen_clean_metal_tex(HERO_TEX_DIR / "jester_silk_ink.png", (164.0, 56.0, 148.0), (34, 12, 34), 20)
    _gen_gothic_feather_tex(HERO_TEX_DIR / "phoenix_gold_feather_ink.png", (166.0, 64.0, 24.0), (238.0, 178.0, 56.0))
    _gen_mirror_stone_tex(HERO_TEX_DIR / "mirror_marble_ink.png")

    print("2/2 Sculpting & exporting clean True-3D hero GLBs (15/15 cards + 3D projectiles)...")
    builders = {
        "power_vampire_chalice": build_power_vampire_chalice,
        "power_gothic_bat": build_power_gothic_bat,
        "power_storm_spear": build_power_storm_spear,
        "power_ash_phoenix": build_power_ash_phoenix,
        "power_mirror_gate": build_power_mirror_gate,
        "power_mirror_shard": build_power_mirror_shard,
        "power_alchemist_crucible": build_power_alchemist_crucible,
        "power_liquid_drop": build_power_liquid_drop,
        "power_midas_gauntlet": build_power_midas_gauntlet,
        "power_gold_florin": build_power_gold_florin,
        "power_chronos_astrolabe": build_power_chronos_astrolabe,
        "power_oracle_eye": build_power_oracle_eye,
        "power_jester_mask": build_power_jester_mask,
        "power_hex_grimoire": build_power_hex_grimoire,
        "power_hex_thorn": build_power_hex_thorn,
        "power_rune_magnet": build_power_rune_magnet,
        "power_iron_bastion": build_power_iron_bastion,
        "power_gambler_dice": build_power_gambler_dice,
        "power_gambler_wheel": build_power_gambler_wheel,
        "power_frost_plague": build_power_frost_plague,
        "power_icicle_shard": build_power_icicle_shard,
        "power_royal_crown": build_power_royal_crown,
    }
    for name, fn in builders.items():
        meshes = fn()
        out_p = HERO_MODEL_DIR / f"{name}.glb"
        export_glb(meshes, out_p)
        tris = sum(len(m.indices) // 3 for m in meshes)
        print(f"  + {name}.glb: {len(meshes)} meshes, {tris} tris ({out_p.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
