r"""
LIALO Character Renaissance — Alfonso "Al" Capone 3D Master Builder (Blender 5.3)

Builds assets/characters_renaissance/src/capone_renaissance.blend:
  - Iconic 1929 Chicago Prohibition Syndicate Boss
  - Watertight heavy-set square-jawed anatomical head with thick neck,
    hooded calculating eyes, asymmetrical cocked brow, crooked smirk,
    and 3 sculpted diagonal left-side scars (matching prohibicia_capone_body.png)
  - Iconic cream/ivory 1920s pinched felt fedora with dipped snap-brim &
    charcoal grosgrain ribbon + side bow
  - Broad-shouldered 1929 double-breasted charcoal pinstripe suit (clean
    vertical tailoring UVs), peaked lapels, ivory collar & pocket square,
    silk tie + gold tie bar, crimson multi-petal lapel rose + brass stickpin,
    hand-rolled Havana cigar with glowing ember & gold pinky signet ring
  - Cycles-baked AO & Tangent Normals + artist-authored PBR/Woodcut textures
  - Full Armature skinning + 7 facial Shape Keys

Run via:
  & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python D:\downpour-godot\tools\character_renaissance\build_capone.py
"""
from __future__ import annotations

import math
import pathlib
import sys

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

HERE = pathlib.Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import sculpt_core as sc
import texture_painter as tp

ROOT = pathlib.Path(r"D:\downpour-godot")
TEX_DIR = ROOT / "assets" / "characters_renaissance" / "textures" / "capone"
SRC_BLEND = ROOT / "assets" / "characters_renaissance" / "src" / "capone_renaissance.blend"

TAU = math.pi * 2.0


def _build_suit_torso(mat: bpy.types.Material) -> bpy.types.Object:
    """Broad-shouldered 1929 double-breasted suit jacket torso with smooth tailored shoulder caps."""
    def fn(u: float, v: float) -> Vector:
        ang = u * TAU  # 0 = -Y front center
        z = -0.10 + v * 0.60  # -0.10 to +0.50
        waist_t = sc.smoothstep(0.0, 0.35, v)
        chest_t = sc.smoothstep(0.28, 0.72, v)
        collar_in = sc.smoothstep(0.72, 1.0, v)

        rx = (0.245 - 0.014 * waist_t + 0.038 * chest_t) * (1.0 - 0.68 * collar_in)
        ry = (0.172 + 0.026 * math.exp(-((v - 0.60) / 0.22) ** 2)) * (1.0 - 0.62 * collar_in)

        fold = 0.004 * math.sin(ang * 8.0 + v * 1.8) * (1.0 - 0.6 * collar_in)
        placket = 0.005 * sc.smoothstep(0.28, 0.0, abs(math.atan2(math.sin(ang), math.cos(ang)) - 0.22)) * (1.0 - collar_in)

        ang_s = math.atan2(math.sin(ang), math.cos(ang))
        v_cut = sc.smoothstep(0.44, 0.0, abs(ang_s)) * sc.smoothstep(0.58, 0.96, v)
        z_out = z - 0.140 * v_cut
        ry_out = ry + fold * 0.5 - placket - 0.004 * v_cut

        x = (rx + fold) * math.sin(ang)
        y = -ry_out * math.cos(ang)
        return Vector((x, y, z_out))

    obj = sc.build_thick_draped_shell("Capone_SuitTorso", fn, n_u=64, n_v=40, thickness=0.010, mat=mat, u_closed=True)
    # Keep vertical UV direction intact inside suit UV band [0.02, 0.44] x [0.03, 0.97]
    sc.remap_uv_rect(obj, 0.02, 0.44, 0.03, 0.97)
    return obj


def _build_peaked_lapels(mat: bpy.types.Material) -> bpy.types.Object:
    """Sculpted 1929 wide peaked lapels + rolled collar wrapping neck."""
    bm = bmesh.new()
    uv_l = bm.loops.layers.uv.verify()

    for side in (-1.0, 1.0):
        # Swept ribbon strips along front chest V opening forming crisp peaked lapels
        n_steps = 16
        pts = [
            # (inner_edge, outer_edge)
            (Vector((side * 0.030, -0.172, 0.235)), Vector((side * 0.088, -0.168, 0.235))),
            (Vector((side * 0.026, -0.180, 0.305)), Vector((side * 0.118, -0.172, 0.315))),
            (Vector((side * 0.036, -0.174, 0.380)), Vector((side * 0.142, -0.155, 0.405))),  # sharp peak
            (Vector((side * 0.055, -0.145, 0.445)), Vector((side * 0.125, -0.128, 0.465))),
            (Vector((side * 0.072, -0.075, 0.488)), Vector((side * 0.105, -0.068, 0.498))),
            (Vector((side * 0.045, 0.032, 0.505)), Vector((side * 0.065, 0.055, 0.508))),
            (Vector((0.0, 0.072, 0.508)), Vector((0.0, 0.095, 0.510))),
        ]
        # Interpolate smoothly
        grid = []
        for k in range(len(pts)):
            p_in, p_out = pts[k]
            row = []
            for w_i in range(4):
                t = w_i / 3.0
                # Slight arched lapel roll
                arch = -0.008 * math.sin(t * math.pi)
                p = p_in.lerp(p_out, t) + Vector((0.0, arch, 0.0))
                row.append(bm.verts.new(p))
            grid.append(row)

        for k in range(len(grid) - 1):
            for w_i in range(3):
                if side > 0:
                    f = bm.faces.new((grid[k][w_i], grid[k][w_i + 1], grid[k + 1][w_i + 1], grid[k + 1][w_i]))
                else:
                    f = bm.faces.new((grid[k][w_i], grid[k + 1][w_i], grid[k + 1][w_i + 1], grid[k][w_i + 1]))
                u0 = 0.45 + (0.0 if side < 0 else 0.09) + (w_i / 3.0) * 0.08
                u1 = 0.45 + (0.0 if side < 0 else 0.09) + ((w_i + 1) / 3.0) * 0.08
                v0 = 0.05 + (k / (len(grid) - 1)) * 0.42
                v1 = 0.05 + ((k + 1) / (len(grid) - 1)) * 0.42
                f.loops[0][uv_l].uv = (u0, v0)
                f.loops[1][uv_l].uv = (u1, v0)
                f.loops[2][uv_l].uv = (u1, v1)
                f.loops[3][uv_l].uv = (u0, v1)

    obj = sc.finalize_bmesh_object("Capone_Lapels", bm, mat=mat, smooth=True)
    mod = obj.modifiers.new("LapelThick", "SOLIDIFY")
    mod.thickness = 0.008
    mod.offset = -1.0
    mod.use_rim = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
    return obj


def _build_suit_sleeve(name: str, points, mat: bpy.types.Material, uv_u0: float, uv_u1: float) -> bpy.types.Object:
    bm = bmesh.new()
    # Sweep with clean UV assignment so chalk pinstripes follow arm lengthwise!
    n_sides = 18
    rings = []
    prev_up = Vector((0.0, 0.0, 1.0))
    for idx, (pos, rx, rz) in enumerate(points):
        if idx == 0:
            tan = (points[1][0] - pos).normalized()
        elif idx == len(points) - 1:
            tan = (pos - points[-2][0]).normalized()
        else:
            tan = (points[idx + 1][0] - points[idx - 1][0]).normalized()
        side_v = tan.cross(prev_up)
        if side_v.length < 1e-4:
            side_v = tan.cross(Vector((1.0, 0.0, 0.0)))
        side_v.normalize()
        up_v = side_v.cross(tan).normalized()
        prev_up = up_v
        ring = []
        for s_i in range(n_sides):
            ang = (s_i / n_sides) * TAU
            ring.append(bm.verts.new(pos + side_v * (math.cos(ang) * rx) + up_v * (math.sin(ang) * rz)))
        rings.append(ring)

    uv_l = bm.loops.layers.uv.verify()
    for r_i in range(len(rings) - 1):
        v0 = 0.52 + (r_i / (len(rings) - 1)) * 0.44
        v1 = 0.52 + ((r_i + 1) / (len(rings) - 1)) * 0.44
        for s_i in range(n_sides):
            sn = (s_i + 1) % n_sides
            u0 = uv_u0 + (s_i / n_sides) * (uv_u1 - uv_u0)
            u1 = uv_u0 + ((s_i + 1) / n_sides) * (uv_u1 - uv_u0)
            f = bm.faces.new((rings[r_i][s_i], rings[r_i][sn], rings[r_i + 1][sn], rings[r_i + 1][s_i]))
            f.loops[0][uv_l].uv = (u0, v0)
            f.loops[1][uv_l].uv = (u1, v0)
            f.loops[2][uv_l].uv = (u1, v1)
            f.loops[3][uv_l].uv = (u0, v1)

    # Cap shoulder
    c0 = bm.verts.new(points[0][0])
    for s_i in range(n_sides):
        sn = (s_i + 1) % n_sides
        f = bm.faces.new((c0, rings[0][sn], rings[0][s_i]))
        for lp in f.loops:
            lp[uv_l].uv = ((uv_u0 + uv_u1) * 0.5, 0.54)

    obj = sc.finalize_bmesh_object(name, bm, mat=mat, smooth=True)
    mod = obj.modifiers.new("CuffThick", "SOLIDIFY")
    mod.thickness = 0.007
    mod.offset = -1.0
    mod.use_rim = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
    return obj


def _build_shirt_tie_pocket_rose(mat_cloth: bpy.types.Material) -> bpy.types.Object:
    """
    Builds Capone's ivory collared dress shirt + cuffs + pocket square,
    deep burgundy-oxblood silk tie + knot, and multi-petal crimson lapel rose,
    packed into Capone Cloth Atlas u > 0.68 sub-rectangles.
    """
    objs = []

    # 1. Ivory Dress Shirt Bib + Snug Collar -> UV [0.71, 0.97] x [0.69, 0.97]
    bm_s = bmesh.new()
    # Shirt chest bib set cleanly BEHIND the tie so the full tie sits prominently on top!
    sc.add_tapered_limb(bm_s, [
        (Vector((0.0, -0.132, 0.24)), 0.055, 0.012),
        (Vector((0.0, -0.136, 0.36)), 0.058, 0.014),
        (Vector((0.0, -0.106, 0.45)), 0.056, 0.022),
    ], sides=14)
    for side in (-1.0, 1.0):
        sc.add_tapered_limb(bm_s, [
            (Vector((side * 0.010, -0.078, 0.464)), 0.012, 0.008),
            (Vector((side * 0.048, -0.062, 0.478)), 0.013, 0.009),
            (Vector((side * 0.064, -0.012, 0.490)), 0.011, 0.009),
            (Vector((0.0, 0.050, 0.498)), 0.010, 0.008),
        ], sides=10)
    # 3-peak folded pocket square peeking cleanly from left breast pocket (+X)
    for px_off, pz_top, ph in ((-0.011, 0.328, 0.022), (0.0, 0.338, 0.026), (0.011, 0.330, 0.022)):
        sc.add_tapered_limb(bm_s, [
            (Vector((0.128 + px_off, -0.175, pz_top - ph)), 0.0085, 0.0032),
            (Vector((0.130 + px_off, -0.178, pz_top)), 0.0062, 0.0024),
        ], sides=8)
    shirt_obj = sc.finalize_bmesh_object("Capone_ShirtPocket", bm_s, mat=mat_cloth, smooth=True)
    sc.smart_unwrap_object(shirt_obj, margin=0.02)
    sc.remap_uv_rect(shirt_obj, 0.71, 0.97, 0.69, 0.97)
    objs.append(shirt_obj)

    # Tailored pinstripe left-breast welt pocket strip holding pocket square + center double-breasted lapel seam
    bm_welt = bmesh.new()
    sc.add_tapered_limb(bm_welt, [
        (Vector((0.106, -0.179, 0.304)), 0.0055, 0.0075),
        (Vector((0.152, -0.171, 0.308)), 0.0055, 0.0075),
    ], sides=8)
    # Double-breasted front overlap placket seam
    sc.add_tapered_limb(bm_welt, [
        (Vector((0.028, -0.178, 0.255)), 0.0042, 0.0045),
        (Vector((0.028, -0.180, 0.145)), 0.0042, 0.0045),
        (Vector((0.028, -0.176, 0.020)), 0.0042, 0.0045),
    ], sides=8)
    welt_obj = sc.finalize_bmesh_object("Capone_BreastWelt", bm_welt, mat=mat_cloth, smooth=True)
    sc.smart_unwrap_object(welt_obj, margin=0.02)
    sc.remap_uv_rect(welt_obj, 0.45, 0.64, 0.50, 0.95)
    objs.append(welt_obj)

    # 2. Silk Tie + Sculpted Windsor Knot clearly in front of Ivory Shirt Bib -> UV [0.71, 0.97] x [0.37, 0.63]
    bm_t = bmesh.new()
    sc.add_tapered_limb(bm_t, [
        (Vector((0.0, -0.105, 0.474)), 0.022, 0.015),  # crisp wide Windsor knot
        (Vector((0.0, -0.142, 0.442)), 0.015, 0.011),  # dimple taper below knot
        (Vector((0.0, -0.172, 0.365)), 0.025, 0.008),
        (Vector((0.0, -0.180, 0.275)), 0.031, 0.008),
        (Vector((0.0, -0.176, 0.228)), 0.011, 0.005),
    ], sides=12)
    tie_obj = sc.finalize_bmesh_object("Capone_SilkTie", bm_t, mat=mat_cloth, smooth=True)
    sc.smart_unwrap_object(tie_obj, margin=0.02)
    sc.remap_uv_rect(tie_obj, 0.71, 0.97, 0.37, 0.63)
    objs.append(tie_obj)

    # 3. Sculpted Multi-Petal Crimson Silk Lapel Rose prominently on left peaked lapel (+X)
    bm_r = bmesh.new()
    rose_c = Vector((0.095, -0.184, 0.384))
    # Central bud + 2 spiral rings of sculpted curved petals
    bmesh.ops.create_uvsphere(bm_r, u_segments=10, v_segments=8, radius=0.007, matrix=Matrix.Translation(rose_c))
    for ring_idx, (n_petals, rad, p_w, tilt) in enumerate(((5, 0.011, 0.009, 0.45), (7, 0.018, 0.011, 0.85))):
        for k in range(n_petals):
            ang = (k / n_petals) * TAU + ring_idx * 0.4
            p_dir = Vector((math.cos(ang), 0.0, math.sin(ang)))
            p_base = rose_c + p_dir * (rad * 0.55) + Vector((0.0, -0.004, 0.0))
            p_tip = rose_c + p_dir * (rad * 1.15) + Vector((0.0, -0.012 + tilt * 0.006, 0.0))
            sc._add_tapered_limb(bm_r, [
                (p_base, p_w * 0.55, 0.0024),
                ((p_base + p_tip) * 0.5 + Vector((0.0, -0.003, 0.0)), p_w, 0.0026),
                (p_tip, p_w * 0.72, 0.0018),
            ], sides=8)
    rose_obj = sc.finalize_bmesh_object("Capone_LapelRose", bm_r, mat=mat_cloth, smooth=True)
    sc.smart_unwrap_object(rose_obj, margin=0.02)
    sc.remap_uv_rect(rose_obj, 0.71, 0.97, 0.03, 0.31)
    objs.append(rose_obj)

    return sc.join_mesh_objects(objs, "Capone_ShirtTieRose")


def _build_fedora_and_props(
    mat_props: bpy.types.Material,
    mat_ember: bpy.types.Material,
    head_loc: Vector,
    cigar_anchor: Vector,
    wrist_l: Vector,
    wrist_r: Vector,
) -> Tuple[bpy.types.Object, bpy.types.Object, bpy.types.Object, bpy.types.Object]:
    """
    Builds Capone's iconic Cream 1920s Pinched Felt Fedora + Grosgrain Ribbon,
    Horn Suit Buttons + Gold Tie Bar/Stickpin/Cufflinks/Signet Ring,
    and Hand-Rolled Havana Cigar + Glowing Ember.
    Returns (fedora_obj, chest_props_obj, cigar_obj, ember_obj).
    """
    # 1. Cream Pinched Felt Fedora + Grosgrain Ribbon (attached to Fedora_Pivot / Head)
    fedora_tilt = Euler((math.radians(-5.0), math.radians(-6.0), math.radians(4.0)))
    fedora_center = head_loc + Vector((-0.003, 0.002, 0.130))

    def fedora_shell_fn(u: float, v: float) -> Vector:
        ang = u * TAU
        if v < 0.52:
            bt = v / 0.52
            r_x = 0.172 * (1.0 - bt) + 0.098 * bt
            r_y = 0.194 * (1.0 - bt) + 0.116 * bt
            front_dip = -0.022 * math.exp(-((math.atan2(math.sin(ang), math.cos(ang))) / 0.95) ** 2)
            back_curl = 0.018 * sc.smoothstep(-0.2, -0.95, math.cos(ang))
            z = (front_dip + back_curl) * (1.0 - bt) ** 1.15
            return Vector((r_x * math.sin(ang), -r_y * math.cos(ang), z))
        else:
            ct = (v - 0.52) / 0.48
            crown_h = 0.128
            taper = 1.0 - 0.15 * (ct ** 1.2)
            ang_s = math.atan2(math.sin(ang), math.cos(ang))
            pinch = 0.019 * (math.exp(-((abs(ang_s) - 0.50) / 0.23) ** 2)) * sc.smoothstep(0.32, 0.90, ct) * (1.0 if math.cos(ang) > 0 else 0.0)
            r_x = (0.098 * taper - pinch) * (1.0 - sc.smoothstep(0.84, 1.0, ct))
            r_y = 0.116 * taper * (1.0 - sc.smoothstep(0.84, 1.0, ct))
            crease = -0.022 * math.exp(-((math.sin(ang) * r_x) / 0.026) ** 2) * sc.smoothstep(0.74, 1.0, ct)
            z = ct * crown_h * (1.0 if ct < 0.85 else 1.0 - 0.08 * (ct - 0.85) / 0.15) + crease
            return Vector((r_x * math.sin(ang), -r_y * math.cos(ang), z))

    fedora_felt = sc.build_thick_draped_shell("Capone_FedoraFelt", fedora_shell_fn, n_u=56, n_v=32, thickness=0.0048, mat=mat_props, u_closed=True)
    sc.smart_unwrap_object(fedora_felt, margin=0.018)
    sc.remap_uv_rect(fedora_felt, 0.02, 0.63, 0.03, 0.97)

    # Charcoal grosgrain ribbon + layered side bow on viewer's left (-X)
    def ribbon_fn(u: float, v: float) -> Vector:
        ang = u * TAU
        r_x = 0.100 - 0.002 * v
        r_y = 0.118 - 0.002 * v
        return Vector((r_x * math.sin(ang), -r_y * math.cos(ang), 0.002 + v * 0.031))

    ribbon_obj = sc.build_thick_draped_shell("Capone_FedoraBand", ribbon_fn, n_u=48, n_v=6, thickness=0.0032, mat=mat_props, u_closed=True)
    bm_bow = bmesh.new()
    for b_off in (-0.018, 0.018):
        sc._add_tapered_limb(bm_bow, [
            (Vector((-0.102, 0.0, 0.017)), 0.004, 0.008),
            (Vector((-0.105, b_off, 0.017)), 0.004, 0.014),
        ], sides=8)
    bmesh.ops.create_cube(bm_bow, size=0.011, matrix=Matrix.Translation((-0.104, 0.0, 0.017)) @ Matrix.Diagonal((0.45, 0.75, 1.45, 1.0)))
    bow_obj = sc.finalize_bmesh_object("Capone_FedoraBow", bm_bow, mat=mat_props, smooth=True)
    band_full = sc.join_mesh_objects([ribbon_obj, bow_obj], "Capone_FedoraRibbon")
    sc.smart_unwrap_object(band_full, margin=0.02)
    sc.remap_uv_rect(band_full, 0.67, 0.97, 0.68, 0.97)

    fedora_full = sc.join_mesh_objects([fedora_felt, band_full], "Capone_Fedora")
    fedora_full.location = fedora_center
    fedora_full.rotation_euler = fedora_tilt
    sc.apply_all_transforms(fedora_full)

    # 2. Chest Props: 6 Carved Horn Suit Buttons (visible double-breasted upper pair + waist) + Gold Accents & Cigar Band
    bm_btn = bmesh.new()
    for bx in (-0.054, 0.060):
        for bz, by in ((0.242, -0.180), (0.172, -0.178), (0.105, -0.175)):
            bmesh.ops.create_cone(
                bm_btn, cap_ends=True, cap_tris=False, segments=14,
                radius1=0.0108, radius2=0.0094, depth=0.0055,
                matrix=Matrix.Translation((bx, by, bz)) @ Euler((math.radians(90.0), 0.0, 0.0)).to_matrix().to_4x4(),
            )
    btn_obj = sc.finalize_bmesh_object("Capone_Buttons", bm_btn, mat=mat_props, smooth=True)
    sc.smart_unwrap_object(btn_obj, margin=0.02)
    sc.remap_uv_rect(btn_obj, 0.67, 0.97, 0.68, 0.97)

    bm_gold = bmesh.new()
    # Gold lapel stickpin passing behind crimson rose
    sc._add_tapered_limb(bm_gold, [
        (Vector((0.122, -0.168, 0.405)), 0.0048, 0.0048),  # pearl/gold pin head
        (Vector((0.088, -0.172, 0.372)), 0.0018, 0.0018),
        (Vector((0.068, -0.174, 0.352)), 0.0012, 0.0012),
    ], sides=8)
    # Gold tie bar across tie (with raised center medallion clasp)
    sc._add_tapered_limb(bm_gold, [
        (Vector((-0.025, -0.181, 0.332)), 0.0028, 0.0038),
        (Vector((0.0, -0.182, 0.332)), 0.0036, 0.0044),
        (Vector((0.025, -0.181, 0.332)), 0.0028, 0.0038),
    ], sides=8)
    # Gold cufflinks at wrists
    for w_pt, sx in ((wrist_l, 1.0), (wrist_r, -1.0)):
        bmesh.ops.create_uvsphere(bm_gold, u_segments=10, v_segments=8, radius=0.0064, matrix=Matrix.Translation(w_pt + Vector((sx * 0.022, 0.015, -0.012))))
    gold_obj = sc.finalize_bmesh_object("Capone_GoldAccents", bm_gold, mat=mat_props, smooth=True)
    sc.smart_unwrap_object(gold_obj, margin=0.02)
    sc.remap_uv_rect(gold_obj, 0.67, 0.97, 0.36, 0.62)

    chest_props = sc.join_mesh_objects([btn_obj, gold_obj], "Capone_SuitProps")

    # 3. Hand-Rolled Havana Cigar with Gold Cuban Band + Glowing Ember Tip
    cigar_dir = Vector((-0.52, -0.76, 0.38)).normalized()
    bm_cig = bmesh.new()
    sc._add_tapered_limb(bm_cig, [
        (cigar_anchor - cigar_dir * 0.034, 0.0054, 0.0054),  # mouth end
        (cigar_anchor, 0.0066, 0.0066),                      # held between fingers
        (cigar_anchor + cigar_dir * 0.056, 0.0070, 0.0070),  # body
        (cigar_anchor + cigar_dir * 0.074, 0.0062, 0.0062),  # ash collar
    ], sides=14)
    cigar_body = sc.finalize_bmesh_object("Capone_HavanaCigarBody", bm_cig, mat=mat_props, smooth=True)
    sc.smart_unwrap_object(cigar_body, margin=0.02)
    sc.remap_uv_rect(cigar_body, 0.67, 0.97, 0.03, 0.31)

    bm_band = bmesh.new()
    sc._add_tapered_limb(bm_band, [
        (cigar_anchor + cigar_dir * 0.014, 0.0072, 0.0072),
        (cigar_anchor + cigar_dir * 0.026, 0.0072, 0.0072),
    ], sides=14)
    cigar_band = sc.finalize_bmesh_object("Capone_HavanaCigarBand", bm_band, mat=mat_props, smooth=True)
    sc.smart_unwrap_object(cigar_band, margin=0.02)
    sc.remap_uv_rect(cigar_band, 0.67, 0.97, 0.36, 0.62)

    cigar_obj = sc.join_mesh_objects([cigar_body, cigar_band], "Capone_HavanaCigar")

    bm_emb = bmesh.new()
    bmesh.ops.create_uvsphere(
        bm_emb,
        u_segments=12,
        v_segments=10,
        radius=0.0062,
        matrix=Matrix.Translation(cigar_anchor + cigar_dir * 0.077),
    )
    ember_obj = sc.finalize_bmesh_object("Capone_CigarEmber", bm_emb, mat=mat_ember, smooth=True)

    return fedora_full, chest_props, cigar_obj, ember_obj


def build_capone() -> pathlib.Path:
    sc.reset_scene(use_cycles=True)

    # 5 clean budget materials
    mat_skin = sc.make_pbr_material("Mat_Capone_Skin", (0.72, 0.53, 0.42), roughness=0.48)
    mat_cloth = sc.make_pbr_material("Mat_Capone_Cloth", (0.14, 0.14, 0.16), roughness=0.78)
    mat_props = sc.make_pbr_material("Mat_Capone_Props", (0.84, 0.78, 0.68), roughness=0.75)
    mat_eye = sc.make_pbr_material("Mat_Capone_Eye", (0.75, 0.70, 0.64), roughness=0.05, coat_weight=1.0, coat_roughness=0.03)
    mat_ember = sc.make_pbr_material(
        "Mat_Capone_CigarEmber",
        (0.95, 0.28, 0.04),
        roughness=0.55,
        emission_color=(1.0, 0.34, 0.05),
        emission_strength=4.0,
    )

    # 1. Loomis Clay-Sculpted Heavy-Set Head, Thick Neck, Slicked Hair & 3 Diagonal Scars
    head_loc = Vector((0.0, 0.005, 0.530))
    head_params = {
        "head_width": 0.088,
        "head_depth": 0.104,
        "jaw_width": 0.072,
        "chin_width": 0.032,
        "chin_forward": 0.017,
        "neck_radius": 0.066,
        "cheek_gaunt": 0.0,
        "cheek_jowl": 0.54,
        "brow_asym": 0.0058,
        "eye_x": 0.032,
        "eye_z": 0.090,
        "eye_squint": 0.36,
        "nose_length": 0.052,
        "nose_projection": 0.026,
        "nose_width": 0.019,
        "nose_aquiline": 0.16,
        "nose_crook": -0.0020,
        "mouth_z": 0.030,
        "mouth_width": 0.029,
        "smirk_asym": 0.55,
        "capone_scars": True,
        "sculpted_hair": True,
        "ear_size": 0.96,
    }
    head_obj, landmarks = sc.build_clay_sculpted_head("Capone_Head", head_params, mat_skin)
    head_obj.location = head_loc
    sc.apply_all_transforms(head_obj)

    # 2. Piercing Shrewd Wet-Cornea Eyes (visible cleanly between hooded eyelids)
    eye_l_pos = head_loc + landmarks["eye_l"] + Vector((0.0, 0.001, 0.0))
    eye_r_pos = head_loc + landmarks["eye_r"] + Vector((0.0, 0.001, 0.0))
    eye_l = sc.build_eye_assembly("Capone_EyeL", eye_l_pos, 0.0114, mat_eye)
    eye_r = sc.build_eye_assembly("Capone_EyeR", eye_r_pos, 0.0114, mat_eye)
    sc.apply_all_transforms(eye_l)
    sc.apply_all_transforms(eye_r)

    # 3. 1929 Double-Breasted Pinstripe Suit Torso, Peaked Lapels, Seamless Tailored Sleeves
    torso_obj = _build_suit_torso(mat_cloth)
    lapels_obj = _build_peaked_lapels(mat_cloth)
    shirt_tie_rose_obj = _build_shirt_tie_pocket_rose(mat_cloth)

    # Right Arm (-X, viewer's left): rooted cleanly inside tailored shoulder socket!
    wrist_r = Vector((-0.205, -0.225, 0.255))
    sleeve_r = _build_suit_sleeve(
        "Capone_SleeveR",
        [
            (Vector((-0.195, 0.005, 0.365)), 0.058, 0.056),
            (Vector((-0.245, -0.015, 0.305)), 0.062, 0.058),
            (Vector((-0.245, -0.115, 0.240)), 0.058, 0.056),
            (wrist_r + Vector((-0.015, 0.025, -0.010)), 0.048, 0.046),
        ],
        mat_cloth,
        0.46,
        0.56,
    )

    # Left Arm (+X, viewer's right): rooted cleanly inside tailored shoulder socket!
    wrist_l = Vector((0.235, -0.155, 0.085))
    sleeve_l = _build_suit_sleeve(
        "Capone_SleeveL",
        [
            (Vector((0.195, 0.005, 0.365)), 0.058, 0.056),
            (Vector((0.245, -0.010, 0.285)), 0.062, 0.058),
            (Vector((0.255, -0.075, 0.175)), 0.056, 0.054),
            (wrist_l + Vector((0.010, 0.025, 0.010)), 0.048, 0.046),
        ],
        mat_cloth,
        0.57,
        0.67,
    )

    # 4. Articulated Hands
    hand_r = sc.build_anatomical_hand(
        "Capone_HandR",
        side=-1.0,
        mat=mat_skin,
        curl=(0.35, 0.42, 0.88, 0.95),  # index & middle poised holding cigar!
        thumb_curl=0.58,
        hand_scale=1.06,
        gaunt=0.0,
    )
    hand_r.location = wrist_r
    hand_r.rotation_euler = Euler((math.radians(-18.0), math.radians(24.0), math.radians(42.0)))
    sc.apply_all_transforms(hand_r)
    sc.remap_uv_rect(hand_r, 0.65, 0.98, 0.04, 0.48)

    hand_l = sc.build_anatomical_hand(
        "Capone_HandL",
        side=1.0,
        mat=mat_skin,
        curl=(0.55, 0.62, 0.68, 0.74),
        thumb_curl=0.45,
        hand_scale=1.06,
        gaunt=0.0,
    )
    hand_l.location = wrist_l
    hand_l.rotation_euler = Euler((math.radians(32.0), math.radians(-14.0), math.radians(-22.0)))
    sc.apply_all_transforms(hand_l)
    sc.remap_uv_rect(hand_l, 0.65, 0.98, 0.52, 0.96)

    # 5. Fedora, Suit Buttons/Gold Accents, Havana Cigar + Ember
    cigar_anchor = wrist_r + Vector((0.036, -0.064, 0.024))
    fedora_obj, chest_props_obj, cigar_obj, ember_obj = _build_fedora_and_props(
        mat_props, mat_ember, head_loc, cigar_anchor, wrist_l, wrist_r
    )

    for o in (torso_obj, lapels_obj, shirt_tie_rose_obj, sleeve_l, sleeve_r, fedora_obj, chest_props_obj, cigar_obj, ember_obj):
        sc.apply_all_transforms(o)

    # 6. Bake AO & Tangent Normals via Cycles
    skin_objs = [head_obj, hand_l, hand_r]
    cloth_objs = [torso_obj, lapels_obj, shirt_tie_rose_obj, sleeve_l, sleeve_r]
    props_objs = [fedora_obj, chest_props_obj, cigar_obj]

    skin_bakes = sc.bake_maps_cycles(skin_objs, TEX_DIR, "capone_skin", res=1024, ao_samples=32, bake_zone_attr="ZoneMask")
    cloth_bakes = sc.bake_maps_cycles(cloth_objs, TEX_DIR, "capone_cloth", res=1024, ao_samples=32)
    props_bakes = sc.bake_maps_cycles(props_objs, TEX_DIR, "capone_props", res=1024, ao_samples=24)

    # 7. Artist-Authored PBR + Woodcut Textures
    skin_tex = tp.paint_skin_atlas(TEX_DIR, "capone", skin_bakes["ao"], skin_bakes["normal"], is_theodoric=False, size=1024, baked_zone_path=skin_bakes.get("zone"))
    cloth_tex = tp.paint_garments_atlas(TEX_DIR, "capone", cloth_bakes["ao"], cloth_bakes["normal"], is_theodoric=False, size=1024)
    props_tex = tp.paint_props_texture(TEX_DIR, "capone", props_bakes["ao"], props_bakes["normal"], is_theodoric=False, size=1024)
    eye_tex_path = tp.paint_eye_texture(TEX_DIR, "capone", iris_rgb=(0.30, 0.22, 0.16), sclera_rgb=(0.91, 0.87, 0.79), size=512)

    sc.attach_textures_to_material(mat_skin, skin_tex["albedo"], skin_tex["normal"], skin_tex["roughness"], normal_strength=0.95)
    sc.attach_textures_to_material(mat_cloth, cloth_tex["albedo"], cloth_tex["normal"], cloth_tex["roughness"], normal_strength=1.0)
    sc.attach_textures_to_material(mat_props, props_tex["albedo"], props_tex["normal"], props_tex["roughness"], normal_strength=0.90)
    sc.attach_textures_to_material(mat_eye, eye_tex_path)

    # 8. Build Armature & Bind Weights
    arm_obj = sc.create_bust_armature(
        "Capone_Armature",
        [
            ("Root", None, (0.0, 0.0, -0.05), (0.0, 0.0, 0.08)),
            ("Spine_Lower", "Root", (0.0, 0.0, 0.08), (0.0, 0.0, 0.27)),
            ("Spine_Upper", "Spine_Lower", (0.0, 0.0, 0.27), (0.0, 0.0, 0.48)),
            ("Neck", "Spine_Upper", (0.0, 0.005, 0.48), (0.0, 0.005, 0.545)),
            ("Head", "Neck", (0.0, 0.005, 0.545), (0.0, 0.005, 0.76)),
            ("Eye_L", "Head", tuple(eye_l_pos), tuple(eye_l_pos + Vector((0.0, -0.03, 0.0)))),
            ("Eye_R", "Head", tuple(eye_r_pos), tuple(eye_r_pos + Vector((0.0, -0.03, 0.0)))),
            ("Fedora_Pivot", "Head", tuple(head_loc + Vector((0.0, 0.0, 0.14))), tuple(head_loc + Vector((0.0, 0.0, 0.26)))),
            ("Shoulder_L", "Spine_Upper", (0.07, 0.0, 0.44), (0.235, 0.005, 0.435)),
            ("UpperArm_L", "Shoulder_L", (0.235, 0.005, 0.435), (0.275, -0.015, 0.285)),
            ("Forearm_L", "UpperArm_L", (0.275, -0.015, 0.285), tuple(wrist_l)),
            ("Hand_L", "Forearm_L", tuple(wrist_l), tuple(wrist_l + Vector((0.0, -0.07, -0.04)))),
            ("Shoulder_R", "Spine_Upper", (-0.07, 0.0, 0.44), (-0.235, 0.005, 0.435)),
            ("UpperArm_R", "Shoulder_R", (-0.235, 0.005, 0.435), (-0.275, -0.025, 0.305)),
            ("Forearm_R", "UpperArm_R", (-0.275, -0.025, 0.305), tuple(wrist_r)),
            ("Hand_R", "Forearm_R", tuple(wrist_r), tuple(wrist_r + Vector((0.04, -0.07, 0.02)))),
            ("Cigar_Pivot", "Hand_R", tuple(cigar_anchor), tuple(cigar_anchor + Vector((-0.03, -0.06, 0.03)))),
        ],
    )

    def head_weights(p: Vector):
        w_head = sc.smoothstep(0.44, 0.56, p.z)
        w_neck = (1.0 - w_head) * sc.smoothstep(0.36, 0.46, p.z)
        w_spine = max(0.0, 1.0 - w_head - w_neck)
        return {"Head": w_head, "Neck": w_neck, "Spine_Upper": w_spine}

    sc.bind_smooth_weights(head_obj, arm_obj, head_weights)
    sc.bind_rigid_bone(eye_l, arm_obj, "Eye_L")
    sc.bind_rigid_bone(eye_r, arm_obj, "Eye_R")
    sc.bind_rigid_bone(fedora_obj, arm_obj, "Fedora_Pivot")

    def torso_weights(p: Vector):
        w_up = sc.smoothstep(0.16, 0.36, p.z)
        w_lo = sc.smoothstep(-0.02, 0.18, p.z) * (1.0 - w_up)
        w_rt = max(0.0, 1.0 - w_up - w_lo)
        return {"Spine_Upper": w_up, "Spine_Lower": w_lo, "Root": w_rt}

    sc.bind_smooth_weights(torso_obj, arm_obj, torso_weights)
    sc.bind_rigid_bone(lapels_obj, arm_obj, "Spine_Upper")
    sc.bind_rigid_bone(shirt_tie_rose_obj, arm_obj, "Spine_Upper")
    sc.bind_rigid_bone(chest_props_obj, arm_obj, "Spine_Upper")

    sc.bind_smooth_weights(sleeve_l, arm_obj, lambda p: {
        "Shoulder_L": sc.smoothstep(0.32, 0.43, p.z),
        "UpperArm_L": sc.smoothstep(0.18, 0.32, p.z) * sc.smoothstep(0.38, 0.28, p.z),
        "Forearm_L": sc.smoothstep(0.22, 0.09, p.z),
    })
    sc.bind_smooth_weights(sleeve_r, arm_obj, lambda p: {
        "Shoulder_R": sc.smoothstep(0.32, 0.43, p.z),
        "UpperArm_R": sc.smoothstep(-0.02, -0.10, p.y) * sc.smoothstep(0.38, 0.28, p.z),
        "Forearm_R": sc.smoothstep(-0.08, -0.22, p.y),
    })

    sc.bind_rigid_bone(hand_l, arm_obj, "Hand_L")
    sc.bind_rigid_bone(hand_r, arm_obj, "Hand_R")
    sc.bind_rigid_bone(cigar_obj, arm_obj, "Cigar_Pivot")
    sc.bind_rigid_bone(ember_obj, arm_obj, "Cigar_Pivot")

    SRC_BLEND.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC_BLEND))
    print(f"Saved Al Capone master blend: {SRC_BLEND}")
    return SRC_BLEND


if __name__ == "__main__":
    build_capone()
