"""Headless Blender 5.3 builder for LIALO Stage 1: Regional Egypt 3D Prototype.

Produces:
  - Editable source file: assets/source/environments/egypt_stage1/egypt_stage1_prototype.blend
  - Multi-LOD GLBs in assets/models/environments/egypt_stage1/:
      egypt_terrain_lod0.glb (200x200 sculpted valley, Giza shelf, asymmetric dunes, mesas)
      egypt_terrain_lod1.glb (88x88 terrain LOD)
      egypt_nile_water.glb   (flow-UV aligned river & delta shoal mesh with depth/shore vertex color)
      egypt_landmarks_hero_lod0.glb (Great Pyramid + Queen's Pyramid + Sphinx + Valley Temple
                                     + Causeway + Quay + 2 Felucca boats + 4 Nile hamlet structures)
      egypt_landmarks_hero_lod1.glb (decimated silhouette/medium LOD for overview distance)
      egypt_palm_a_lod0.glb, egypt_palm_a_lod1.glb
      egypt_palm_b_lod0.glb, egypt_palm_b_lod1.glb
      egypt_reeds.glb, egypt_acacia_scrub.glb, egypt_cloud_bank.glb
  - Terrain-seated foliage/cloud scatter manifest:
      assets/models/environments/egypt_stage1/egypt_scatter_manifest.json

Coordinate convention:
  Canonical simulation coordinates are Godot world space (gx, gy, gz) with Y up.
  Blender geometry is placed at (gx, -gz, gy) so glTF Y-up export maps back to
  exact (gx, gy, gz) in Godot with zero axis drift.

Run:
  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" --background --python tools/blender_build_egypt_stage1_prototype.py
"""

import json
import math
import os
import random
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

SCRIPT_DIR = Path(__file__).resolve().parent
REPO_ROOT = SCRIPT_DIR.parent
SRC_BLEND = REPO_ROOT / "assets" / "source" / "environments" / "egypt_stage1" / "egypt_stage1_prototype.blend"
OUT_DIR = REPO_ROOT / "assets" / "models" / "environments" / "egypt_stage1"

HALF_SIZE = 70.0  # 140 x 140 m sculpted region

MAT_DEFS = {
    "mat_terrain": ((0.76, 0.62, 0.40, 1.0), 0.88, 0.0),
    "mat_water": ((0.10, 0.40, 0.44, 1.0), 0.14, 0.06),
    "mat_limestone": ((0.83, 0.72, 0.51, 1.0), 0.80, 0.02),
    "mat_limestone_smooth": ((0.90, 0.82, 0.66, 1.0), 0.68, 0.02),
    "mat_sandstone": ((0.74, 0.57, 0.35, 1.0), 0.86, 0.0),
    "mat_mudbrick": ((0.58, 0.42, 0.27, 1.0), 0.90, 0.0),
    "mat_lapis_gold": ((0.10, 0.45, 0.49, 1.0), 0.48, 0.14),
    "mat_granite_red": ((0.46, 0.24, 0.19, 1.0), 0.66, 0.04),
    "mat_gold": ((0.88, 0.68, 0.24, 1.0), 0.30, 0.84),
    "mat_bronze": ((0.44, 0.30, 0.15, 1.0), 0.40, 0.76),
    "mat_wood": ((0.30, 0.19, 0.11, 1.0), 0.82, 0.02),
    "mat_sail": ((0.92, 0.86, 0.74, 1.0), 0.86, 0.0),
    "mat_terracotta": ((0.68, 0.29, 0.16, 1.0), 0.80, 0.0),
    "mat_dark_void": ((0.06, 0.045, 0.035, 1.0), 0.95, 0.0),
    "mat_ember_glow": ((1.0, 0.72, 0.24, 1.0), 0.28, 0.0),
    "mat_palm_trunk": ((0.33, 0.23, 0.14, 1.0), 0.88, 0.0),
    "mat_palm_frond": ((0.22, 0.42, 0.17, 1.0), 0.76, 0.0),
    "mat_date_fruit": ((0.78, 0.46, 0.12, 1.0), 0.60, 0.0),
    "mat_reed": ((0.26, 0.44, 0.18, 1.0), 0.82, 0.0),
    "mat_acacia": ((0.29, 0.38, 0.18, 1.0), 0.86, 0.0),
    "mat_cloud": ((0.95, 0.90, 0.82, 1.0), 0.96, 0.0),
}


def g2b(gx: float, gy: float, gz: float) -> Vector:
    """Godot (X, Y-up, Z) -> Blender (X, Y-depth, Z-up)."""
    return Vector((gx, -gz, gy))


def smoothstep(e0: float, e1: float, x: float) -> float:
    if abs(e1 - e0) < 1e-6:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def mixf(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def nile_center_x(z: float) -> float:
    """Sweeping S-curve of the Nile from Upper Egypt (Z=+70) north to Delta (Z=-70)."""
    return 7.6 * math.sin(z * 0.046) + 2.9 * math.cos(z * 0.092 - 0.55) - 1.5


def nile_half_width(z: float) -> float:
    """Widens northward into fertile braided Delta channel."""
    delta_widen = smoothstep(-14.0, -56.0, z) * 6.2
    meander_sw = 0.8 * math.sin(z * 0.08 + 1.1)
    return 6.4 + delta_widen + meander_sw


def _delta_island_bump(x: float, z: float) -> float:
    """Mid-channel Elephantine/Delta fertile sandbar island around Z=-36."""
    cx = nile_center_x(z) - 0.4
    dx = (x - cx) / 3.1
    dz = (z + 36.0) / 9.5
    d2 = dx * dx + dz * dz
    if d2 >= 1.2:
        return 0.0
    return (1.0 - smoothstep(0.15, 1.05, math.sqrt(d2))) * 2.85


def eval_egypt_terrain(gx: float, gz: float) -> tuple[float, tuple[float, float, float, float]]:
    """Returns (height_y, (fertile_r, dune_g, bedrock_b, wet_a)) in Godot coordinates."""
    rx = nile_center_x(gz)
    rw = nile_half_width(gz)
    dx_r = gx - rx
    rdist = abs(dx_r)

    # Side wadi tributary cutting in from the east around Z=+22
    wadi_z = 22.0 + 3.0 * math.sin(gx * 0.14)
    wadi_mask = (1.0 - smoothstep(1.5, 6.5, abs(gz - wadi_z))) * smoothstep(rx + rw * 0.8, rx + rw + 14.0, gx)

    # 1. River channel carve (Y = -2.25 in thalweg -> +0.25 at silt bank)
    river_profile = smoothstep(rw * 0.35, rw * 1.18, rdist)
    channel_h = mixf(-2.25, 0.52, river_profile)
    # Submerged golden sandbar near east bank south of quay
    bar_d2 = ((gx - (rx + rw * 0.55)) / 2.2) ** 2 + ((gz - 14.0) / 5.5) ** 2
    if bar_d2 < 1.0:
        channel_h += (1.0 - bar_d2) * 1.35
    # Central north delta island
    isl = _delta_island_bump(gx, gz)
    if isl > 0.0 and rdist < rw * 0.9:
        channel_h += isl

    # 2. Alluvial Nile floodplain (rich green belt extending 8..16m beyond waterline)
    flood_span = 11.5 + 3.2 * math.sin(gz * 0.07 + 0.6) + smoothstep(-18.0, -56.0, gz) * 6.5
    # Asymmetric terrace: wider green cultivation west of temple, lush east bank groves
    in_flood = 1.0 - smoothstep(rw * 0.95, rw + flood_span, rdist)
    flood_terrace = 0.58 + 0.55 * smoothstep(rw * 1.02, rw + flood_span * 0.65, rdist) + 0.14 * math.sin(gx * 0.32 + gz * 0.24)
    flood_terrace -= wadi_mask * 0.35

    # 3. Giza Limestone Escarpment Plateau (west bank, Z in [-19..+18], X in [-48..-21])
    plat_x = 1.0 - smoothstep(13.5, 21.0, abs(gx - (-34.5)))
    plat_z = 1.0 - smoothstep(13.5, 21.0, abs(gz - (-2.0)))
    plateau_mask = plat_x * plat_z
    # Ceremonial Sphinx terrace & causeway ramp leading cleanly down to harbor valley temple (-9.6, 2.2)
    causeway_d = math.hypot((gx + 16.5) / 9.8, (gz - 2.6) / 5.4)
    causeway_mask = 1.0 - smoothstep(0.65, 1.25, causeway_d)
    ramp_t = smoothstep(-9.0, -24.5, gx)

    # 4. Asymmetric Wind-Carved Sahara Dunes (western erg & eastern high desert)
    # C1-smooth sharp slip-face crest formula using sqrt(s*s + eps) so crests stay crisp without triangle zigzags
    warp = 2.6 * math.sin(gx * 0.055 + gz * 0.042) + 1.3 * math.cos(gz * 0.095 - gx * 0.03)
    s1 = math.sin((gx * 0.085 + gz * 0.048) + warp * 0.45)
    s2 = math.sin((gx * 0.052 - gz * 0.078) + warp * 0.32)
    ridge1 = clamp01(1.0 - math.sqrt(s1 * s1 + 0.018) / 1.009)
    ridge2 = clamp01(1.0 - math.sqrt(s2 * s2 + 0.018) / 1.009)
    dune_shape = (ridge1 ** 1.45) * 0.62 + (ridge2 ** 1.55) * 0.38
    desert_dist = smoothstep(rw + flood_span * 0.78, rw + flood_span + 11.0, rdist)
    # Keep western dunes sweeping dramatically up to Y=8.8 away from Giza plateau
    dune_h = 1.4 + dune_shape * 6.4 * (1.0 - plateau_mask * 0.92) * (1.0 - causeway_mask * 0.85)
    dune_h -= wadi_mask * 2.4

    # 5. Eastern Nubian Sandstone Escarpment Cliffs & Southern Horizon Rim
    east_cliff_t = smoothstep(23.5, 42.0, dx_r)
    east_noise = 0.5 + 0.5 * math.sin(gz * 0.08 + gx * 0.05) + 0.3 * math.cos(gz * 0.19 - gx * 0.11)
    raw_cliff = east_cliff_t * (5.2 + east_noise * 8.4)
    # Terraced horizontal cliff steps characteristic of Mokattam/Nubian limestone plateaus
    stepped_cliff = math.floor(raw_cliff / 2.2) * 2.2 + smoothstep(0.25, 0.85, (raw_cliff % 2.2) / 2.2) * 2.2
    cliff_h = mixf(raw_cliff, stepped_cliff, 0.62) * (1.0 - wadi_mask * 0.55)

    # Perimeter framing ridges on far west/south corners (not blocking northern Nile mouth!)
    west_rim = smoothstep(-46.0, -68.0, gx) * (4.5 + 3.2 * dune_shape)
    south_rim = smoothstep(46.0, 68.0, gz) * (4.0 + 3.5 * abs(math.sin(gx * 0.07)))

    # Blend all landforms cleanly
    y = mixf(flood_terrace, dune_h, desert_dist)
    y = mixf(channel_h, y, smoothstep(rw * 0.88, rw * 1.15, rdist))
    if isl > 0.0 and rdist < rw * 0.92:
        # Keep delta island above water smoothly
        y = max(y, channel_h)
    y = max(y, y * (1.0 - east_cliff_t * 0.4) + cliff_h)
    y += west_rim + south_rim

    # Flatten Giza limestone plateau cleanly at Y = 4.15 & smooth causeway grade
    giza_y = 4.15
    y = mixf(y, giza_y, plateau_mask * 0.95)
    causeway_target_y = mixf(1.05, 4.15, ramp_t)
    y = mixf(y, causeway_target_y, causeway_mask * 0.72 * (1.0 - plateau_mask))

    # Gentle riverside hamlet terrace clearing around (-11.5, -17.5)
    hamlet_m = 1.0 - smoothstep(4.5, 9.0, math.hypot(gx - (nile_center_x(-17.5) - 10.5), gz + 17.5))
    y = mixf(y, 1.15, hamlet_m * 0.78)

    # Biome weights baked cleanly per vertex (RGBA)
    wet_a = 1.0 - smoothstep(-0.35, 0.75, y)
    if rdist < rw * 1.1:
        wet_a = max(wet_a, 1.0 - smoothstep(rw * 0.75, rw * 1.18, rdist))

    fertile_r = clamp01(in_flood * smoothstep(-0.05, 0.45, y) * (1.0 - desert_dist * 0.88) * (1.0 - plateau_mask * 0.95))
    if isl > 0.45:
        fertile_r = max(fertile_r, smoothstep(0.1, 0.65, y) * 0.9)

    bedrock_b = clamp01(
        east_cliff_t * 1.15
        + plateau_mask * 0.88
        + wadi_mask * 0.42
        + smoothstep(8.2, 13.5, y) * 0.65
    )
    dune_g = clamp01(desert_dist * (1.0 - bedrock_b * 0.65) + (1.0 - fertile_r) * 0.35)
    return float(y), (float(fertile_r), float(dune_g), float(bedrock_b), float(wet_a))


def clamp01(v: float) -> float:
    return 0.0 if v < 0.0 else (1.0 if v > 1.0 else v)


def ensure_materials() -> dict:
    mats = {}
    for name, (col, rough, metal) in MAT_DEFS.items():
        mat = bpy.data.materials.get(name) or bpy.data.materials.new(name=name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = col
            bsdf.inputs["Roughness"].default_value = rough
            bsdf.inputs["Metallic"].default_value = metal
            if name in ("mat_terrain", "mat_water"):
                vc = mat.node_tree.nodes.new("ShaderNodeVertexColor")
                vc.layer_name = "Col"
                mat.node_tree.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
            if name == "mat_ember_glow" and "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.68, 0.22, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 3.2
        mats[name] = mat
    return mats


def new_collection(name: str, parent=None):
    col = bpy.data.collections.new(name)
    if parent is None:
        bpy.context.scene.collection.children.link(col)
    else:
        parent.children.link(col)
    return col


def finish_bm_object(
    name: str,
    bm: bmesh.types.BMesh,
    mat,
    collection,
    uv_scale: float = 0.25,
    planar_uv: bool = True,
    smooth_faces: bool = True,
    recalc_normals: bool = True,
    parent=None,
) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name + "_Mesh")
    if recalc_normals and len(bm.faces) > 0:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()

    if planar_uv and len(mesh.uv_layers) == 0:
        uv_layer = mesh.uv_layers.new(name="UVMap")
        for poly in mesh.polygons:
            n = poly.normal
            ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
            for li in poly.loop_indices:
                v = mesh.vertices[mesh.loops[li].vertex_index].co
                if az >= ax and az >= ay:
                    uv_layer.data[li].uv = (v.x * uv_scale + 0.5, v.y * uv_scale + 0.5)
                elif ax >= ay and ax >= az:
                    uv_layer.data[li].uv = (v.y * uv_scale + 0.5, v.z * uv_scale + 0.5)
                else:
                    uv_layer.data[li].uv = (v.x * uv_scale + 0.5, v.z * uv_scale + 0.5)

    for poly in mesh.polygons:
        poly.use_smooth = smooth_faces

    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj.data.materials.append(mat)
    if parent is not None:
        obj.parent = parent
    return obj


# ==============================================================================
# 1. SCULPTED TERRAIN (LOD0 & LOD1) + COLOR BIOMES
# ==============================================================================

def build_terrain_mesh(name: str, grid_n: int, mats: dict, col_target) -> bpy.types.Object:
    bm = bmesh.new()
    vcols = bm.loops.layers.color.new("Col")
    uv_lay = bm.loops.layers.uv.new("UVMap")

    verts = []
    cols_cache = []
    for rz in range(grid_n + 1):
        vz = rz / float(grid_n)
        gz = mixf(-HALF_SIZE, HALF_SIZE, vz)
        row_v = []
        row_c = []
        for cx in range(grid_n + 1):
            ux = cx / float(grid_n)
            gx = mixf(-HALF_SIZE, HALF_SIZE, ux)
            gy, rgba = eval_egypt_terrain(gx, gz)
            row_v.append(bm.verts.new(g2b(gx, gy, gz)))
            row_c.append(rgba)
        verts.append(row_v)
        cols_cache.append(row_c)

    for rz in range(grid_n):
        v0 = rz / float(grid_n)
        v1 = (rz + 1) / float(grid_n)
        for cx in range(grid_n):
            u0 = cx / float(grid_n)
            u1 = (cx + 1) / float(grid_n)
            f = bm.faces.new([verts[rz][cx], verts[rz + 1][cx], verts[rz + 1][cx + 1], verts[rz][cx + 1]])
            uvs = [(u0 * 14.0, v0 * 14.0), (u0 * 14.0, v1 * 14.0), (u1 * 14.0, v1 * 14.0), (u1 * 14.0, v0 * 14.0)]
            c_pts = [cols_cache[rz][cx], cols_cache[rz + 1][cx], cols_cache[rz + 1][cx + 1], cols_cache[rz][cx + 1]]
            for li, loop in enumerate(f.loops):
                loop[uv_lay].uv = uvs[li]
                loop[vcols] = c_pts[li]

    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    return finish_bm_object(name, bm, mats["mat_terrain"], col_target, planar_uv=False, smooth_faces=True, recalc_normals=False)


# ==============================================================================
# 2. FLOW-ALIGNED NILE WATER MESH
# ==============================================================================

def build_nile_water_mesh(mats: dict, col_target) -> bpy.types.Object:
    bm = bmesh.new()
    vcols = bm.loops.layers.color.new("Col")
    uv_lay = bm.loops.layers.uv.new("UVMap")

    n_len = 160
    n_wid = 28
    grid_v = []
    grid_c = []
    grid_uv = []

    for iz in range(n_len + 1):
        vz = iz / float(n_len)
        gz = mixf(-HALF_SIZE, HALF_SIZE, vz)
        rx = nile_center_x(gz)
        rw = nile_half_width(gz) * 1.18  # overlap gently into riverbanks so zero shore seam gaps!
        row_v, row_c, row_uv = [], [], []
        for ix in range(n_wid + 1):
            ux = ix / float(n_wid)
            gx = mixf(rx - rw, rx + rw, ux)
            th_y, _ = eval_egypt_terrain(gx, gz)
            depth = clamp01(-th_y / 2.25)
            # 0.0 in deep channel (th_y <= -0.68), rising to 1.0 strictly along shallow banks (th_y >= +0.08)
            shore = smoothstep(-0.68, 0.08, th_y)
            shoal = clamp01(1.0 - abs(th_y + 0.32) / 0.32) * 0.65 if th_y < 0.08 else 0.0
            row_v.append(bm.verts.new(g2b(gx, 0.0, gz)))
            row_c.append((depth, shore, shoal, 1.0))
            # V runs strictly south -> north downstream!
            row_uv.append((ux * 2.0, (HALF_SIZE - gz) * 0.06))
        grid_v.append(row_v)
        grid_c.append(row_c)
        grid_uv.append(row_uv)

    for iz in range(n_len):
        for ix in range(n_wid):
            f = bm.faces.new([grid_v[iz][ix], grid_v[iz + 1][ix], grid_v[iz + 1][ix + 1], grid_v[iz][ix + 1]])
            pts_c = [grid_c[iz][ix], grid_c[iz + 1][ix], grid_c[iz + 1][ix + 1], grid_c[iz][ix + 1]]
            pts_uv = [grid_uv[iz][ix], grid_uv[iz + 1][ix], grid_uv[iz + 1][ix + 1], grid_uv[iz][ix + 1]]
            for li, loop in enumerate(f.loops):
                loop[vcols] = pts_c[li]
                loop[uv_lay].uv = pts_uv[li]

    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    return finish_bm_object("EgyptNileWater", bm, mats["mat_water"], col_target, planar_uv=False, smooth_faces=True, recalc_normals=False)


# ==============================================================================
# 3. PRIMITIVE BMESH ARCHITECTURAL HELPERS (IN GODOT-MAPPED COORDINATES)
# ==============================================================================

def _gbox(bm, gx: float, gy: float, gz: float, sx: float, sy: float, sz: float, rot_y: float = 0.0):
    b_pos = g2b(gx, gy, gz)
    mat = Matrix.Translation(b_pos) @ Matrix.Rotation(rot_y, 4, "Z") @ Matrix.Diagonal((sx, sz, sy, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def _gtaper(bm, gx: float, gy: float, gz: float, r_bot: float, r_top: float, height: float, segs: int = 8, rot_y: float = 0.0, sx: float = 1.0, sz: float = 1.0):
    bv, tv = [], []
    for i in range(segs):
        a = rot_y + (i * math.tau / float(segs))
        ca, sa = math.cos(a), math.sin(a)
        bv.append(bm.verts.new(g2b(gx + ca * r_bot * sx, gy, gz + sa * r_bot * sz)))
        tv.append(bm.verts.new(g2b(gx + ca * r_top * sx, gy + height, gz + sa * r_top * sz)))
    bm.faces.new(bv)
    bm.faces.new(list(reversed(tv)))
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new([bv[i], tv[i], tv[j], bv[j]])


def _gdome(bm, gx: float, gy: float, gz: float, rx: float, ry: float, rz: float, u_segs: int = 14, v_segs: int = 6):
    rings = []
    for iv in range(v_segs):
        phi = (iv / float(v_segs)) * (math.pi * 0.5)
        rm = math.cos(phi)
        h = gy + math.sin(phi) * ry
        ring = []
        for iu in range(u_segs):
            th = iu * math.tau / float(u_segs)
            ring.append(bm.verts.new(g2b(gx + math.cos(th) * rx * rm, h, gz + math.sin(th) * rz * rm)))
        rings.append(ring)
    apex = bm.verts.new(g2b(gx, gy + ry, gz))
    bm.faces.new(rings[0])
    for iv in range(len(rings) - 1):
        r0, r1 = rings[iv], rings[iv + 1]
        for iu in range(u_segs):
            ju = (iu + 1) % u_segs
            bm.faces.new([r0[iu], r1[iu], r1[ju], r0[ju]])
    top = rings[-1]
    for iu in range(u_segs):
        ju = (iu + 1) % u_segs
        bm.faces.new([top[iu], apex, top[ju]])


def _gpapyrus_col(bm, gx: float, gy: float, gz: float, r: float, h: float, segs: int = 12):
    _gbox(bm, gx, gy + 0.08, gz, r * 2.6, 0.16, r * 2.6)
    _gtaper(bm, gx, gy + 0.16, gz, r * 1.15, r * 0.88, h - 0.42, segs=segs)
    top_y = gy + h - 0.26
    _gtaper(bm, gx, top_y, gz, r * 0.90, r * 1.48, 0.20, segs=segs)
    _gbox(bm, gx, top_y + 0.24, gz, r * 2.5, 0.10, r * 2.5)


def _gegypt_pylon(bm_s, bm_f, gx: float, gy: float, gz: float, width_z: float, depth_x: float, height: float):
    # Battered trapezoidal Egyptian temple pylon with flared cavetto crown + frieze band
    _gtaper(bm_s, gx, gy, gz, 0.707, 0.54, height * 0.88, segs=4, rot_y=math.pi * 0.25, sx=depth_x, sz=width_z)
    _gtaper(bm_s, gx, gy + height * 0.90, gz, 0.54, 0.65, height * 0.12, segs=4, rot_y=math.pi * 0.25, sx=depth_x, sz=width_z)
    if bm_f is not None:
        _gtaper(bm_f, gx, gy + height * 0.85, gz, 0.58, 0.58, height * 0.06, segs=4, rot_y=math.pi * 0.25, sx=depth_x, sz=width_z)


def _gtube_godot(bm, pts_g: list[tuple[float, float, float]], radii: list[float], segs: int = 8):
    rings = []
    pts_b = [g2b(p[0], p[1], p[2]) for p in pts_g]
    for i, (p, rad) in enumerate(zip(pts_b, radii)):
        t = (pts_b[i + 1] - p).normalized() if i < len(pts_b) - 1 else (p - pts_b[i - 1]).normalized()
        up = Vector((0, 0, 1)) if abs(t.z) < 0.92 else Vector((1, 0, 0))
        u = t.cross(up).normalized()
        v = t.cross(u).normalized()
        ring = []
        for si in range(segs):
            a = si * math.tau / float(segs)
            ring.append(bm.verts.new(p + (u * math.cos(a) + v * math.sin(a)) * rad))
        rings.append(ring)
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for si in range(segs):
            sj = (si + 1) % segs
            bm.faces.new([r0[si], r0[sj], r1[sj], r1[si]])


# ==============================================================================
# 4. HERO EGYPT MONUMENTS, CAUSEWAY, HARBOR QUAY, FELUCCAS & RIVER HAMLET
# ==============================================================================

def build_hero_composition(mats: dict, col_target, lod1: bool = False) -> bpy.types.Object:
    root = bpy.data.objects.new("EgyptHeroLandmarksLOD1" if lod1 else "EgyptHeroLandmarksLOD0", None)
    col_target.objects.link(root)

    bm_lim = bmesh.new()
    bm_lim_sm = bmesh.new()
    bm_snd = bmesh.new()
    bm_mud = bmesh.new()
    bm_lap = bmesh.new()
    bm_grn = bmesh.new()
    bm_gld = bmesh.new()
    bm_brz = bmesh.new()
    bm_wd = bmesh.new()
    bm_sl = bmesh.new()
    bm_ter = bmesh.new()
    bm_drk = bmesh.new()
    bm_glow = bmesh.new()

    # ------------------------------------------------------------------
    # A. GREAT PYRAMID OF KHUFU (-34.5, 1.5) & QUEEN'S PYRAMID (-41.5, -13.0)
    # ------------------------------------------------------------------
    gx, gz = -34.5, 1.5
    gy, _ = eval_egypt_terrain(gx, gz)
    # Stepped Giza bedrock temenos plinth anchored deep (-2.4m) into plateau so corners never float
    _gbox(bm_snd, gx, gy - 0.85, gz, 22.0, 3.1, 22.0)
    _gbox(bm_lim_sm, gx, gy + 0.72, gz, 20.6, 0.28, 20.6)
    courses = 8 if lod1 else 16
    base_half = 9.4
    pyr_h = 12.6
    for ci in range(courses):
        t0 = ci / float(courses)
        r_b = (base_half * 1.4142) * (1.0 - t0 * 0.85)
        r_t = (base_half * 1.4142) * (1.0 - (ci + 1.0) / float(courses) * 0.85)
        ch = (pyr_h * 0.82) / float(courses)
        cz = gy + 0.85 + ci * ch
        target_bm = bm_lim if ci < int(courses * 0.74) else bm_lim_sm
        _gtaper(target_bm, gx, cz, gz, r_b, r_t, ch * 1.02, segs=4, rot_y=math.pi * 0.25)
    # Gleaming Electrum Pyramidion Capstone
    _gtaper(bm_gld, gx, gy + 0.85 + pyr_h * 0.82, gz, (base_half * 1.4142) * 0.15, 0.08, pyr_h * 0.18, segs=4, rot_y=math.pi * 0.25)
    # East-facing Mortuary Temple Annex & Dark Portal at Pyramid base
    _gbox(bm_lim_sm, gx + 10.2, gy + 1.4, gz, 2.8, 1.4, 4.4)
    _gbox(bm_lap, gx + 10.4, gy + 2.15, gz, 3.0, 0.24, 4.6)
    _gbox(bm_drk, gx + 11.4, gy + 1.25, gz, 0.6, 1.1, 1.3)

    # Secondary Queen's Pyramid
    qx, qz = -41.5, -13.0
    qy, _ = eval_egypt_terrain(qx, qz)
    _gbox(bm_snd, qx, qy - 0.75, qz, 11.4, 2.5, 11.4)
    q_steps = 5 if lod1 else 9
    for ci in range(q_steps):
        t0 = ci / float(q_steps)
        r_b = 6.6 * (1.0 - t0 * 0.82)
        r_t = 6.6 * (1.0 - (ci + 1.0) / float(q_steps) * 0.82)
        ch = 5.4 / float(q_steps)
        _gtaper(bm_lim if ci < q_steps - 2 else bm_lim_sm, qx, qy + 0.45 + ci * ch, qz, r_b, r_t, ch * 1.02, segs=4, rot_y=math.pi * 0.25)
    _gtaper(bm_gld, qx, qy + 5.85, qz, 1.18, 0.05, 1.35, segs=4, rot_y=math.pi * 0.25)

    # ------------------------------------------------------------------
    # B. GREAT SPHINX (-17.6, 5.2) FACING EAST (+X) ON CLEAR TERRACE COURT
    # ------------------------------------------------------------------
    sx, sz = -17.6, 5.2
    sy, _ = eval_egypt_terrain(sx, sz)
    _gbox(bm_lim, sx + 0.4, sy - 0.75, sz, 8.4, 2.4, 4.4)  # Deeply seated limestone sphinx terrace plinth
    # Reclining carved-limestone leonine flank, haunches & shoulder rib mass
    _gtaper(bm_lim, sx - 0.55, sy + 0.45, sz, 1.35, 1.02, 1.48, segs=14, sx=1.92, sz=0.82)
    _gtaper(bm_lim, sx - 1.95, sy + 0.45, sz - 0.68, 0.76, 0.54, 1.24, segs=10, sx=1.22, sz=0.72)
    _gtaper(bm_lim, sx - 1.95, sy + 0.45, sz + 0.68, 0.76, 0.54, 1.24, segs=10, sx=1.22, sz=0.72)
    # Swept lion tail wrapping cleanly onto south-west haunch
    _gtube_godot(bm_lim_sm, [(sx - 2.65, sy + 0.72, sz), (sx - 2.95, sy + 0.62, sz + 0.75), (sx - 2.15, sy + 0.62, sz + 1.15)], [0.14, 0.12, 0.09], segs=6)
    # Outstretched limestone forelimbs & paws facing East (+X)
    for paw_z in (sz - 0.76, sz + 0.76):
        _gbox(bm_lim, sx + 1.95, sy + 0.68, paw_z, 2.55, 0.48, 0.60)
        _gbox(bm_lim_sm, sx + 3.22, sy + 0.64, paw_z, 0.42, 0.38, 0.68)
    # Red granite Dream Stele erected between paws
    _gbox(bm_grn, sx + 2.15, sy + 1.05, sz, 0.28, 1.18, 0.78)
    _gbox(bm_gld, sx + 2.15, sy + 1.54, sz, 0.30, 0.14, 0.74)
    # Carved chest & shoulders supporting flared Lapis-Gold Nemes crown & smooth Pharaonic face
    _gtaper(bm_lim, sx + 0.86, sy + 1.35, sz, 1.04, 0.80, 1.15, segs=14, sx=0.92, sz=0.88)
    # Swept Nemes headdress hood + bilateral chest lappets
    _gtaper(bm_lap, sx + 0.82, sy + 2.24, sz, 1.12, 0.78, 1.32, segs=6, rot_y=0.0, sx=0.78, sz=1.22)
    _gbox(bm_lap, sx + 1.24, sy + 2.02, sz - 0.68, 0.34, 1.08, 0.34)
    _gbox(bm_lap, sx + 1.24, sy + 2.02, sz + 0.68, 0.34, 1.08, 0.34)
    # Sculpted sandstone-limestone face, brow ridge, nose bridge & royal beard
    _gtaper(bm_lim_sm, sx + 1.18, sy + 2.32, sz, 0.62, 0.52, 1.06, segs=12, sx=0.92, sz=0.84)
    _gbox(bm_lim_sm, sx + 1.72, sy + 2.94, sz, 0.24, 0.24, 0.16)  # Carved nose bridge
    _gbox(bm_gld, sx + 1.56, sy + 3.30, sz, 0.26, 0.11, 0.84)    # Gold diadem headband
    _gbox(bm_gld, sx + 1.66, sy + 2.26, sz, 0.22, 0.54, 0.20)    # Ceremonial beard
    _gtaper(bm_gld, sx + 1.68, sy + 3.40, sz, 0.11, 0.03, 0.34, segs=6)  # Royal Uraeus crest

    # ------------------------------------------------------------------
    # C. CEREMONIAL CAUSEWAY, VALLEY TEMPLE (-9.5, 2.2) & HARBOR QUAY (-5.8, 1.2)
    # ------------------------------------------------------------------
    # Stepped inclined causeway slabs matching terrain slope from Pyramid chapel/Sphinx east toward Valley Temple
    for c_i in range(11):
        cx = mixf(-22.2, -10.8, c_i / 10.0)
        cz = mixf(1.8, 2.2, c_i / 10.0)
        cy, _ = eval_egypt_terrain(cx, cz)
        _gbox(bm_lim_sm, cx, cy - 0.12, cz, 1.25, 0.55, 2.05)
        _gbox(bm_lim, cx, cy + 0.24, cz - 0.95, 1.15, 0.35, 0.24)
        _gbox(bm_lim, cx, cy + 0.24, cz + 0.95, 1.15, 0.35, 0.24)

    tx, tz = -9.6, 2.2
    ty, _ = eval_egypt_terrain(tx, tz)
    _gbox(bm_snd, tx, ty - 0.75, tz, 6.4, 2.3, 7.8)
    _gbox(bm_lim_sm, tx, ty + 0.45, tz, 5.8, 0.25, 7.2)
    # Twin Karnak-style Cavetto Pylons facing Nile (+X)
    _gegypt_pylon(bm_snd, bm_lap, tx + 2.0, ty + 0.55, tz - 2.05, 2.45, 1.35, 3.45)
    _gegypt_pylon(bm_snd, bm_lap, tx + 2.0, ty + 0.55, tz + 2.05, 2.45, 1.35, 3.45)
    _gbox(bm_snd, tx + 2.0, ty + 2.55, tz, 1.15, 0.70, 1.85)
    _gbox(bm_lap, tx + 2.0, ty + 3.00, tz, 1.25, 0.24, 2.05)
    _gbox(bm_drk, tx + 2.0, ty + 1.40, tz, 1.18, 1.75, 1.15)
    _gbox(bm_brz, tx + 2.35, ty + 1.35, tz, 0.18, 1.62, 0.96)

    # Cedar/Bronze Flagstaffs & Banners + Twin Gold-Capped Obelisks before the Pylon
    for fz in (tz - 2.75, tz - 1.35, tz + 1.35, tz + 2.75):
        _gtaper(bm_brz, tx + 2.68, ty + 0.55, fz, 0.06, 0.035, 4.15, segs=6)
        _gbox(bm_ter, tx + 2.86, ty + 4.05, fz, 0.38, 0.78, 0.08)
    for oz in (tz - 1.28, tz + 1.28):
        _gbox(bm_grn, tx + 3.45, ty + 0.70, oz, 0.74, 0.45, 0.74)
        _gtaper(bm_grn, tx + 3.45, ty + 0.92, oz, 0.26, 0.15, 2.65, segs=4, rot_y=math.pi * 0.25)
        _gtaper(bm_gld, tx + 3.45, ty + 3.57, oz, 0.155, 0.015, 0.42, segs=4, rot_y=math.pi * 0.25)

    # 8-Column Papyrus-Bud Hypostyle Court & Roof Architraves
    c_segs = 8 if lod1 else 12
    for px in (tx - 1.8, tx - 0.1):
        for pz in (tz - 2.2, tz - 0.9, tz + 0.9, tz + 2.2):
            _gpapyrus_col(bm_lim_sm, px, ty + 0.55, pz, 0.24, 2.35, segs=c_segs)
    _gbox(bm_lim, tx - 0.95, ty + 2.98, tz - 1.55, 2.4, 0.32, 1.85)
    _gbox(bm_lim, tx - 0.95, ty + 2.98, tz + 1.55, 2.4, 0.32, 1.85)

    # Stepped Limestone Harbor Quay descending into the Nile at X = -5.6, Z = 1.6
    qx_n, qz_n = -5.5, 1.6
    _gbox(bm_lim, qx_n, -0.35, qz_n, 3.6, 1.55, 4.4)
    for st_i in range(4):
        _gbox(bm_lim_sm, qx_n + 1.55 + st_i * 0.38, 0.25 - st_i * 0.24, qz_n, 0.44, 0.48, 3.4)
    # Bronze harbor braziers glowing warmly at sunset on quay corners
    for bz_q in (qz_n - 1.85, qz_n + 1.85):
        _gtaper(bm_brz, qx_n + 1.3, 0.42, bz_q, 0.24, 0.32, 0.72, segs=8)
        _gdome(bm_glow, qx_n + 1.3, 1.14, bz_q, 0.24, 0.22, 0.24, u_segs=8, v_segs=4)

    # ------------------------------------------------------------------
    # D. TWO CURVED NILE FELUCCA SAILBOATS (MOORED & MID-CHANNEL)
    # ------------------------------------------------------------------
    feluccas = [
        (-1.8, 0.12, -2.4, -0.25),   # Moored just offshore from harbor quay
        (0.6, 0.12, -19.5, 0.18),    # Sailing northward along deep current
    ]
    for fx, fy, fz, fyaw in feluccas:
        ca, sa = math.cos(fyaw), math.sin(fyaw)
        def _floc(lx: float, ly: float, lz: float) -> tuple[float, float, float]:
            return (fx + lx * ca - lz * sa, fy + ly, fz + lx * sa + lz * ca)

        # Curved crescent hull ribs
        hull_pts = [_floc(0.0, 0.32, -2.45), _floc(0.0, 0.04, -1.2), _floc(0.0, -0.02, 0.0), _floc(0.0, 0.08, 1.25), _floc(0.0, 0.52, 2.55)]
        _gtube_godot(bm_wd, hull_pts, [0.10, 0.58, 0.78, 0.54, 0.08], segs=8)
        # Mast & sweeping triangular lateen yardarm
        _gtube_godot(bm_wd, [_floc(0.0, 0.15, -0.1), _floc(0.0, 3.55, -0.2)], [0.08, 0.05], segs=6)
        _gtube_godot(bm_wd, [_floc(-0.08, 1.25, 1.65), _floc(-0.08, 4.10, -1.75)], [0.055, 0.035], segs=6)
        # Sculpted billowing triangular sail (4-triangle curved membrane)
        v_tack = bm_sl.verts.new(g2b(*_floc(0.08, 1.22, 1.55)))
        v_peak = bm_sl.verts.new(g2b(*_floc(0.08, 4.02, -1.65)))
        v_clew = bm_sl.verts.new(g2b(*_floc(0.24, 1.08, -1.25)))
        v_belly = bm_sl.verts.new(g2b(*_floc(0.46, 2.25, -0.15)))
        bm_sl.faces.new([v_tack, v_belly, v_peak])
        bm_sl.faces.new([v_tack, v_clew, v_belly])
        bm_sl.faces.new([v_belly, v_clew, v_peak])

    # ------------------------------------------------------------------
    # E. VARIED NILE-BANK MUDBRICK SETTLEMENT HAMLET (Z = -13..-23)
    # ------------------------------------------------------------------
    base_rx = nile_center_x(-17.5)
    # 1. Scribe's Two-Story Mudbrick Villa
    hx, hz = base_rx - 10.6, -15.5
    hy, _ = eval_egypt_terrain(hx, hz)
    _gbox(bm_mud, hx, hy + 0.55, hz, 3.2, 2.2, 2.8)
    _gbox(bm_mud, hx - 0.35, hy + 2.05, hz - 0.15, 2.1, 1.25, 2.1)
    _gbox(bm_mud, hx, hy + 1.65, hz, 3.4, 0.22, 3.0)
    _gbox(bm_drk, hx + 1.56, hy + 0.72, hz, 0.18, 0.96, 0.64)
    for b_off in (-1.0, 0.0, 1.0):
        _gbox(bm_wd, hx, hy + 1.48, hz + b_off, 3.65, 0.14, 0.14)
    # 2. Twin Domed Mudbrick Granaries
    for g_idx, (dx_g, dz_g) in enumerate([(-13.8, -18.8), (-11.6, -20.2)]):
        ggx = base_rx + dx_g
        ggy, _ = eval_egypt_terrain(ggx, dz_g)
        _gtaper(bm_mud, ggx, ggy - 0.35, dz_g, 1.05, 0.88, 1.65, segs=12)
        _gdome(bm_mud, ggx, ggy + 1.30, dz_g, 0.89, 0.72, 0.89, u_segs=12, v_segs=5)
    # 3. Shaded Market Pergola & Terracotta Amphora Dock
    mx, mz = base_rx - 8.4, -19.2
    my, _ = eval_egypt_terrain(mx, mz)
    _gbox(bm_snd, mx, my + 0.0, mz, 3.4, 0.65, 2.8)
    for px_m in (mx - 1.2, mx + 1.2):
        for pz_m in (mz - 1.0, mz + 1.0):
            _gbox(bm_wd, px_m, my + 0.95, pz_m, 0.16, 1.35, 0.16)
    _gbox(bm_lap, mx, my + 1.65, mz, 2.85, 0.10, 2.45)
    _gbox(bm_ter, mx - 0.6, my + 1.68, mz, 0.95, 0.12, 2.48)
    for jx, jz in ((mx + 0.9, mz - 0.4), (mx + 1.2, mz + 0.35), (mx + 0.5, mz + 0.7)):
        _gtaper(bm_ter, jx, my + 0.32, jz, 0.18, 0.12, 0.48, segs=8)

    # Convert every non-empty material group into named child meshes of root
    parts = [
        ("HeroLimestone", bm_lim, mats["mat_limestone"]),
        ("HeroLimestoneSmooth", bm_lim_sm, mats["mat_limestone_smooth"]),
        ("HeroSandstone", bm_snd, mats["mat_sandstone"]),
        ("HeroMudbrick", bm_mud, mats["mat_mudbrick"]),
        ("HeroLapisGold", bm_lap, mats["mat_lapis_gold"]),
        ("HeroGraniteRed", bm_grn, mats["mat_granite_red"]),
        ("HeroGold", bm_gld, mats["mat_gold"]),
        ("HeroBronze", bm_brz, mats["mat_bronze"]),
        ("HeroWood", bm_wd, mats["mat_wood"]),
        ("HeroSail", bm_sl, mats["mat_sail"]),
        ("HeroTerracotta", bm_ter, mats["mat_terracotta"]),
        ("HeroDarkVoid", bm_drk, mats["mat_dark_void"]),
        ("HeroEmberGlow", bm_glow, mats["mat_ember_glow"]),
    ]
    for pname, bm, pmat in parts:
        if len(bm.faces) > 0:
            finish_bm_object(pname, bm, pmat, col_target, uv_scale=0.35, planar_uv=True, smooth_faces=True, recalc_normals=(pname != "HeroSail"), parent=root)
        else:
            bm.free()
    return root


# ==============================================================================
# 5. MULTI-LOD DATE PALMS, SHORE REEDS, ACACIA SCRUB & HORIZON CLOUDS
# ==============================================================================

def build_palm_asset(variant: str, bend_x: float, height: float, mats: dict, col_target, lod1: bool = False) -> bpy.types.Object:
    tag = "LOD1" if lod1 else "LOD0"
    root = bpy.data.objects.new(f"Palm_{variant}_{tag}", None)
    col_target.objects.link(root)

    bm_t = bmesh.new()
    segs_t = 6 if lod1 else 9
    pts = [
        (0.0, -0.35, 0.0),
        (bend_x * 0.15, height * 0.25, bend_x * 0.05),
        (bend_x * 0.50, height * 0.54, bend_x * 0.10),
        (bend_x * 0.85, height * 0.80, bend_x * 0.08),
        (bend_x, height, bend_x * 0.04),
    ]
    rads = [0.24, 0.19, 0.15, 0.125, 0.10]
    _gtube_godot(bm_t, pts, rads, segs=segs_t)
    # Leaf-scar collar rings on trunk (LOD0 only for silhouette detail)
    if not lod1:
        for t in (0.18, 0.36, 0.54, 0.72, 0.88):
            _gtaper(bm_t, bend_x * (t ** 1.4), height * t, bend_x * 0.08 * t, 0.22 - t * 0.08, 0.17 - t * 0.06, 0.14, segs=8)
    finish_bm_object("PalmTrunk", bm_t, mats["mat_palm_trunk"], col_target, uv_scale=0.6, parent=root)

    bm_d = bmesh.new()
    crown = Vector((bend_x, height, bend_x * 0.04))
    if not lod1:
        for di in range(3):
            a = di * (math.tau / 3.0) + 0.4
            _gdome(bm_d, crown.x + math.cos(a) * 0.22, crown.y - 0.34, crown.z + math.sin(a) * 0.22, 0.14, 0.24, 0.14, u_segs=6, v_segs=3)
    if len(bm_d.faces) > 0:
        finish_bm_object("PalmDates", bm_d, mats["mat_date_fruit"], col_target, uv_scale=1.0, parent=root)
    else:
        bm_d.free()

    bm_f = bmesh.new()
    uv_lay = bm_f.loops.layers.uv.new("UVMap")
    n_fronds = 8 if lod1 else 14
    n_arc = 4 if lod1 else 7
    for fi in range(n_fronds):
        layer = fi % 2
        ang = (fi / float(n_fronds)) * math.tau + (0.28 if layer else 0.0)
        tilt = 0.28 if layer == 0 else 0.78
        flen = (2.15 if layer == 0 else 1.72) * (0.9 + 0.18 * math.sin(fi * 2.1))
        dx, dz = math.cos(ang), math.sin(ang)
        sx, sz = -dz, dx
        prev_l, prev_m, prev_r = None, None, None
        for si in range(n_arc + 1):
            t = si / float(n_arc)
            r_d = t * flen
            y_off = tilt * t - 0.88 * (t ** 1.85)
            w = 0.32 * math.sin(max(0.08, t) * math.pi)
            mid_g = (crown.x + dx * r_d, crown.y + y_off, crown.z + dz * r_d)
            droop_edge = -0.09 * (1.0 - t * 0.4)
            vl = bm_f.verts.new(g2b(mid_g[0] + sx * w, mid_g[1] + droop_edge, mid_g[2] + sz * w))
            vm = bm_f.verts.new(g2b(mid_g[0], mid_g[1] + 0.03, mid_g[2]))
            vr = bm_f.verts.new(g2b(mid_g[0] - sx * w, mid_g[1] + droop_edge, mid_g[2] - sz * w))
            if prev_l is not None:
                f1 = bm_f.faces.new([prev_l, prev_m, vm, vl])
                f2 = bm_f.faces.new([prev_m, prev_r, vr, vm])
                t_prev = (si - 1) / float(n_arc)
                for f_quad, u0, u1 in ((f1, 0.0, 0.5), (f2, 0.5, 1.0)):
                    uvs = [(u0, t_prev), (u1, t_prev), (u1, t), (u0, t)]
                    for li, loop in enumerate(f_quad.loops):
                        loop[uv_lay].uv = uvs[li]
            prev_l, prev_m, prev_r = vl, vm, vr
    finish_bm_object("PalmFronds", bm_f, mats["mat_palm_frond"], col_target, planar_uv=False, recalc_normals=False, parent=root)
    return root


def build_reeds_asset(mats: dict, col_target) -> bpy.types.Object:
    bm = bmesh.new()
    rng = random.Random(301)
    for si in range(14):
        ox = rng.uniform(-0.42, 0.42)
        oz = rng.uniform(-0.42, 0.42)
        h = rng.uniform(0.95, 1.85)
        lean_x = ox * rng.uniform(0.35, 0.75)
        lean_z = oz * rng.uniform(0.35, 0.75)
        _gtube_godot(bm, [(ox, -0.15, oz), (ox + lean_x * 0.5, h * 0.55, oz + lean_z * 0.5), (ox + lean_x, h, oz + lean_z)], [0.032, 0.022, 0.008], segs=4)
        # Umber papyrus tassel fan at tip
        _gtaper(bm, ox + lean_x, h - 0.08, oz + lean_z, 0.03, 0.14, 0.18, segs=5)
    return finish_bm_object("EgyptReeds", bm, mats["mat_reed"], col_target, uv_scale=0.9)


def build_acacia_scrub_asset(mats: dict, col_target) -> bpy.types.Object:
    root = bpy.data.objects.new("EgyptAcaciaScrub", None)
    col_target.objects.link(root)

    bm_w = bmesh.new()
    _gtube_godot(bm_w, [(0.0, -0.20, 0.0), (0.08, 0.45, -0.05), (0.18, 0.92, 0.06)], [0.11, 0.075, 0.04], segs=6)
    _gtube_godot(bm_w, [(0.08, 0.45, -0.05), (-0.42, 0.88, 0.25)], [0.055, 0.025], segs=5)
    finish_bm_object("AcaciaBranch", bm_w, mats["mat_palm_trunk"], col_target, uv_scale=0.6, parent=root)

    bm_c = bmesh.new()
    for (cx, cy, cz, rx, ry, rz) in [
        (0.18, 0.98, 0.04, 0.68, 0.22, 0.58),
        (-0.36, 0.86, 0.22, 0.52, 0.18, 0.46),
        (0.48, 0.82, -0.26, 0.46, 0.18, 0.42),
    ]:
        _gdome(bm_c, cx, cy, cz, rx, ry, rz, u_segs=9, v_segs=3)
    finish_bm_object("AcaciaCanopy", bm_c, mats["mat_acacia"], col_target, uv_scale=0.5, parent=root)

    bm_r = bmesh.new()
    for bx, bz, rs in ((-0.46, -0.30, 0.34), (0.44, -0.18, 0.28), (0.10, 0.38, 0.24)):
        _gtaper(bm_r, bx, -0.16, bz, rs * 1.15, rs * 0.68, 0.38, segs=7)
    finish_bm_object("AcaciaRock", bm_r, mats["mat_sandstone"], col_target, uv_scale=0.45, parent=root)
    return root


def build_cloud_bank_asset(mats: dict, col_target) -> bpy.types.Object:
    bm = bmesh.new()
    lobes = [
        (0.0, 0.0, 0.0, 4.4, 1.35, 2.8),
        (-3.2, -0.2, 0.6, 3.0, 1.05, 2.2),
        (3.4, -0.15, -0.5, 3.2, 1.12, 2.3),
        (0.4, 0.35, 1.2, 2.8, 1.15, 2.1),
    ]
    rng = random.Random(707)
    for cx, cy, cz, rx, ry, rz in lobes:
        res = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
        for v in res["verts"]:
            j = 1.0 + rng.uniform(-0.12, 0.12)
            v.co = g2b(v.co.x * rx * j + cx, max(-0.4, v.co.y * ry * j + cy), v.co.z * rz * j + cz)
    return finish_bm_object("EgyptCloudBank", bm, mats["mat_cloud"], col_target, uv_scale=0.1, smooth_faces=True)


# ==============================================================================
# 6. EXPORT & TERRAIN-SEATED SCATTER MANIFEST
# ==============================================================================

def export_objects_glb(objs: list[bpy.types.Object], filename: str) -> dict:
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        for ch in o.children_recursive:
            ch.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    out_path = OUT_DIR / filename
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_vertex_color="MATERIAL",
        export_all_vertex_colors=False,
    )
    tris = 0
    mats_set = set()
    uv_ok = True
    for o in objs:
        check_list = [o] + list(o.children_recursive)
        for co in check_list:
            if co.type == "MESH" and co.data is not None:
                mesh = co.data
                if len(mesh.uv_layers) == 0:
                    uv_ok = False
                for p in mesh.polygons:
                    tris += max(1, len(p.vertices) - 2)
                for m in mesh.materials:
                    if m is not None:
                        mats_set.add(m.name)
    sz_kb = out_path.stat().st_size // 1024
    print(f"EXPORTED: {filename:32s} | tris={tris:7d} | mats={len(mats_set):2d} | uvs={uv_ok} | {sz_kb:5d} KB")
    return {"file": filename, "tris": tris, "materials": sorted(mats_set), "uvs_ok": uv_ok, "size_kb": sz_kb}


def generate_scatter_manifest() -> dict:
    rng = random.Random(2027)
    palm_a, palm_b, reeds, scrubs, clouds = [], [], [], [], []

    # Exclusion zones around monuments/buildings so trees never poke inside stone temples
    exclusions = [(-34.5, 1.5, 13.8), (-41.5, -13.0, 7.8), (-17.6, 5.2, 6.0), (-9.6, 2.2, 5.8), (-15.0, 2.0, 2.6)]
    h_rx = nile_center_x(-17.5)
    exclusions.append((h_rx - 10.6, -15.5, 4.2))
    exclusions.append((h_rx - 8.4, -19.2, 3.4))

    def _clear(x: float, z: float) -> bool:
        for ex, ez, er in exclusions:
            if math.hypot(x - ex, z - ez) < er:
                return False
        return True

    # A. Lush Date Palm Groves along the Nile fertile floodplain & Delta Island (~230 trees)
    for _ in range(5500):
        if len(palm_a) + len(palm_b) >= 230:
            break
        gx = rng.uniform(-58.0, 58.0)
        gz = rng.uniform(-62.0, 62.0)
        if not _clear(gx, gz):
            continue
        gy, rgba = eval_egypt_terrain(gx, gz)
        fertile_w = rgba[0]
        if gy < 0.16 or gy > 2.6 or fertile_w < 0.30:
            continue
        # Cluster density bias around fertile oases/groves
        grove_n = 0.5 + 0.5 * math.sin(gx * 0.22 + gz * 0.18)
        if rng.random() > 0.42 + grove_n * 0.52:
            continue
        entry = {
            "pos": [round(gx, 3), round(gy - 0.08, 3), round(gz, 3)],
            "rot_y": round(rng.uniform(0.0, math.tau), 3),
            "scale": round(rng.uniform(0.76, 1.32), 3),
        }
        if (len(palm_a) + len(palm_b)) % 2 == 0:
            palm_a.append(entry)
        else:
            palm_b.append(entry)

    # B. Dense Shoreline Nile Papyrus & Reeds (~420 clumps)
    for _ in range(2800):
        if len(reeds) >= 420:
            break
        gz = rng.uniform(-64.0, 64.0)
        rx = nile_center_x(gz)
        rw = nile_half_width(gz)
        side = -1.0 if rng.random() < 0.5 else 1.0
        gx = rx + side * rw * rng.uniform(0.72, 1.08)
        if not _clear(gx, gz):
            continue
        gy, _ = eval_egypt_terrain(gx, gz)
        if gy < -0.32 or gy > 0.42:
            continue
        reeds.append({
            "pos": [round(gx, 3), round(gy - 0.04, 3), round(gz, 3)],
            "rot_y": round(rng.uniform(0.0, math.tau), 3),
            "scale": round(rng.uniform(0.75, 1.35), 3),
        })

    # C. Desert Acacia Scrub & Rock Clusters strictly in eastern/rocky wadi margin (gx > 8.0 or gz < -22.0), keeping SW dunes clean!
    for _ in range(2400):
        if len(scrubs) >= 95:
            break
        gx = rng.uniform(-58.0, 58.0)
        gz = rng.uniform(-58.0, 58.0)
        if gx <= 8.0 and gz >= -22.0:
            continue
        if not _clear(gx, gz):
            continue
        gy, rgba = eval_egypt_terrain(gx, gz)
        if gy < 0.85 or gy > 2.85 or rgba[0] > 0.35 or rgba[2] > 0.65:
            continue
        scrubs.append({
            "pos": [round(gx, 3), round(gy - 0.06, 3), round(gz, 3)],
            "rot_y": round(rng.uniform(0.0, math.tau), 3),
            "scale": round(rng.uniform(0.62, 1.15), 3),
        })

    # D. Perimeter Soft Cloud Framing Banks (~18 banks framing playable borders)
    for i in range(18):
        ang = (i / 18.0) * math.tau + rng.uniform(-0.1, 0.1)
        rad = rng.uniform(62.0, 74.0)
        cx = math.cos(ang) * rad
        cz = math.sin(ang) * rad
        clouds.append({
            "pos": [round(cx, 2), round(rng.uniform(10.5, 16.5), 2), round(cz, 2)],
            "rot_y": round(-ang + math.pi * 0.5, 3),
            "scale": [round(rng.uniform(1.4, 2.3), 2), round(rng.uniform(0.85, 1.25), 2), round(rng.uniform(1.2, 1.8), 2)],
        })

    manifest = {
        "half_size": HALF_SIZE,
        "palm_a": palm_a,
        "palm_b": palm_b,
        "reeds": reeds,
        "acacia_scrub": scrubs,
        "clouds": clouds,
    }
    with open(OUT_DIR / "egypt_scatter_manifest.json", "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)
    print(f"SCATTER_MANIFEST: palm_a={len(palm_a)}, palm_b={len(palm_b)}, reeds={len(reeds)}, scrub={len(scrubs)}, clouds={len(clouds)}")
    return manifest


def main() -> int:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = ensure_materials()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    SRC_BLEND.parent.mkdir(parents=True, exist_ok=True)

    col_ter = new_collection("Terrain_and_Water")
    col_hero = new_collection("Hero_Monuments_and_Settlement")
    col_veg = new_collection("Vegetation_and_Framing")

    ter_lod0 = build_terrain_mesh("EgyptTerrainLOD0", 192, mats, col_ter)
    ter_lod1 = build_terrain_mesh("EgyptTerrainLOD1", 84, mats, col_ter)
    water = build_nile_water_mesh(mats, col_ter)

    hero_lod0 = build_hero_composition(mats, col_hero, lod1=False)
    hero_lod1 = build_hero_composition(mats, col_hero, lod1=True)

    palm_a0 = build_palm_asset("A", 0.72, 4.35, mats, col_veg, lod1=False)
    palm_a1 = build_palm_asset("A", 0.72, 4.35, mats, col_veg, lod1=True)
    palm_b0 = build_palm_asset("B", -0.58, 3.70, mats, col_veg, lod1=False)
    palm_b1 = build_palm_asset("B", -0.58, 3.70, mats, col_veg, lod1=True)
    reeds = build_reeds_asset(mats, col_veg)
    scrub = build_acacia_scrub_asset(mats, col_veg)
    clouds = build_cloud_bank_asset(mats, col_veg)

    # Save complete organized editable .blend master source cleanly
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC_BLEND))
    print(f"SAVED_BLEND: {SRC_BLEND} ({SRC_BLEND.stat().st_size // 1024} KB)")

    # Export clean individual multi-LOD GLBs
    report = [
        export_objects_glb([ter_lod0], "egypt_terrain_lod0.glb"),
        export_objects_glb([ter_lod1], "egypt_terrain_lod1.glb"),
        export_objects_glb([water], "egypt_nile_water.glb"),
        export_objects_glb([hero_lod0], "egypt_landmarks_hero_lod0.glb"),
        export_objects_glb([hero_lod1], "egypt_landmarks_hero_lod1.glb"),
        export_objects_glb([palm_a0], "egypt_palm_a_lod0.glb"),
        export_objects_glb([palm_a1], "egypt_palm_a_lod1.glb"),
        export_objects_glb([palm_b0], "egypt_palm_b_lod0.glb"),
        export_objects_glb([palm_b1], "egypt_palm_b_lod1.glb"),
        export_objects_glb([reeds], "egypt_reeds.glb"),
        export_objects_glb([scrub], "egypt_acacia_scrub.glb"),
        export_objects_glb([clouds], "egypt_cloud_bank.glb"),
    ]
    manifest = generate_scatter_manifest()
    with open(OUT_DIR / "egypt_asset_audit.json", "w", encoding="utf-8") as f:
        json.dump({"assets": report, "scatter_counts": {k: len(v) for k, v in manifest.items() if isinstance(v, list)}}, f, indent=2)

    print("DONE: Built Stage 1 Egypt .blend + 12 GLBs + scatter manifest.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
