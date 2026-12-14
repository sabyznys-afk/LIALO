r"""
LIALO Character Renaissance — Magister Theodoric 3D Master Builder (Blender 5.3)

Builds assets/characters_renaissance/src/theodoric_renaissance.blend:
  - 14th-century Bohemian court painter bound to the Ouroboros Ledger
  - Watertight anatomical gaunt elder head with aquiline crooked nose,
    deep-set watchful eyes, asymmetrical weathered brow, and sculpted hands
  - Thick-walled pleated medieval wool robes, asymmetric shoulder mantle,
    forged brass ring clasp, overhanging pointed cowl/hood, and Gothic
    hexagonal teal-lit brass lantern + illuminator's quill
  - Cycles-baked AO & Tangent Normals + artist-authored PBR/Woodcut textures
  - Full Armature skinning + 7 facial Shape Keys

Run via:
  & "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python D:\downpour-godot\tools\character_renaissance\build_theodoric.py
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
TEX_DIR = ROOT / "assets" / "characters_renaissance" / "textures" / "theodoric"
SRC_BLEND = ROOT / "assets" / "characters_renaissance" / "src" / "theodoric_renaissance.blend"

TAU = math.pi * 2.0


def _build_medieval_robe_torso(mat: bpy.types.Material) -> bpy.types.Object:
    """Thick-walled pleated medieval scholar's robe torso with smooth tailored shoulders."""
    def fn(u: float, v: float) -> Vector:
        ang = u * TAU
        z = -0.10 + v * 0.61  # -0.10 to +0.51
        base_w = 0.245 * (1.0 - 0.10 * sc.smoothstep(0.0, 0.60, v))
        sh_expand = 0.032 * math.exp(-((v - 0.72) / 0.16) ** 2)
        collar_in = sc.smoothstep(0.76, 1.0, v)
        rx = (base_w + sh_expand) * (1.0 - 0.72 * collar_in)
        ry = (0.162 + 0.014 * math.exp(-((v - 0.60) / 0.22) ** 2)) * (1.0 - 0.64 * collar_in)

        pleat = (
            0.009 * math.sin(ang * 9.0 + v * 1.4 + 0.35)
            + 0.005 * math.cos(ang * 15.0 - v * 2.1)
        ) * (1.0 - 0.65 * collar_in) * sc.smoothstep(0.02, 0.18, v)

        y_lean = -0.020 * sc.smoothstep(0.45, 1.0, v)
        x = (rx + pleat) * math.sin(ang)
        y = -(ry + pleat * 0.7) * math.cos(ang) + y_lean
        return Vector((x, y, z))

    return sc.build_thick_draped_shell("Theodoric_RobeTorso", fn, n_u=56, n_v=32, thickness=0.009, mat=mat, u_closed=True)


def _build_shoulder_mantle(mat: bpy.types.Material) -> bpy.types.Object:
    """Layered medieval caped mantle pinned at the throat, draping cleanly outside the robe."""
    def fn(u: float, v: float) -> Vector:
        ang = u * TAU
        ang_s = math.atan2(math.sin(ang), math.cos(ang))  # 0 = front (-Y)
        front_split = sc.smoothstep(0.45, 0.0, abs(ang_s))
        collar_z = 0.520 - 0.020 * math.cos(ang) - 0.042 * front_split * sc.smoothstep(0.4, 1.0, v)
        hem_z = 0.315 + 0.020 * math.cos(ang * 2.0) - 0.036 * front_split
        z = hem_z * (1.0 - v) + collar_z * v

        rx = 0.312 * (1.0 - 0.62 * (v ** 1.35))
        ry = 0.228 * (1.0 - 0.52 * (v ** 1.35))
        fold = 0.008 * math.sin(ang * 7.0 + v * 3.2 + 0.5) * (1.0 - 0.65 * v)
        x = (rx + fold) * math.sin(ang)
        y = -(ry + fold * 0.75) * math.cos(ang) - 0.022 * sc.smoothstep(0.2, 1.0, v)
        return Vector((x, y, z))

    return sc.build_thick_draped_shell("Theodoric_Mantle", fn, n_u=60, n_v=26, thickness=0.008, mat=mat, u_closed=True)


def _build_medieval_hood(mat: bpy.types.Material, head_loc: Vector) -> bpy.types.Object:
    """
    Seamless medieval cowl constructed along the horseshoe face-opening arch (u)
    swept backward over the cranium to a pointed liripipe tail (v -> 1).
    """
    def fn(u: float, v: float) -> Vector:
        # u in [0,1]: -130 deg (bottom-right throat) -> 0 deg (top brow peak) -> +130 deg (bottom-left throat)
        arch_ang = (u - 0.5) * 2.0 * math.radians(132.0)
        # Front face-opening horseshoe centered at head_loc + (0, -0.095, 0.065)
        front_c = head_loc + Vector((0.0, -0.098, 0.072))
        rx_open = 0.098
        rz_open = 0.128
        # Classic subtle medieval peak at top-center brow (arch_ang == 0)
        brow_peak = 0.018 * math.exp(-(arch_ang / 0.35) ** 2)
        p_front = Vector((
            front_c.x + rx_open * math.sin(arch_ang),
            front_c.y - 0.014 * math.cos(arch_ang) - brow_peak * 0.6,
            front_c.z + rz_open * math.cos(arch_ang) + brow_peak * 0.5,
        ))
        # Taper lower ends neatly onto collar
        if abs(arch_ang) > math.radians(95.0):
            p_front.y += 0.022 * sc.smoothstep(math.radians(95.0), math.radians(132.0), abs(arch_ang))

        # Back spine sweeps over cranium dome -> pointed medieval tail at (0, +0.165, 0.72)
        mid_c = head_loc + Vector((0.0, 0.020, 0.095))
        p_mid = Vector((
            mid_c.x + 0.112 * math.sin(arch_ang),
            mid_c.y + 0.068 * (1.0 - 0.4 * abs(math.sin(arch_ang))) + 0.025 * math.cos(arch_ang),
            mid_c.z + 0.145 * math.cos(arch_ang) + 0.012 * math.exp(-(arch_ang / 0.5) ** 2),
        ))
        p_tail = Vector((
            0.012 * math.sin(arch_ang),
            head_loc.y + 0.165,
            head_loc.z + 0.135 - 0.065 * (1.0 - math.cos(arch_ang)) * 0.5,
        ))

        if v < 0.52:
            t = v / 0.52
            ts = t * t * (3.0 - 2.0 * t)
            pt = p_front.lerp(p_mid, ts)
            # Subtle crown arch lift in middle
            pt.z += 0.026 * math.sin(t * math.pi) * max(0.0, math.cos(arch_ang))
        else:
            t = (v - 0.52) / 0.48
            ts = t * t * (3.0 - 2.0 * t)
            pt = p_mid.lerp(p_tail, ts)

        # Richer asymmetrical cloth fold ripples along hood sides
        fold = (0.0065 * math.sin(arch_ang * 4.2 + v * 7.5 + 0.4) + 0.003 * math.cos(arch_ang * 2.1 - v * 5.0)) * math.sin(v * math.pi)
        pt.x += fold * math.sin(arch_ang)
        pt.y += fold * 0.45
        return pt

    return sc.build_thick_draped_shell("Theodoric_Hood", fn, n_u=48, n_v=28, thickness=0.009, mat=mat, u_closed=False)


def _build_hood_cuff_and_mantle_trim(mat_cloth: bpy.types.Material, head_loc: Vector) -> Tuple[bpy.types.Object, bpy.types.Object]:
    """
    1. Turned-back deep dark hood cuff lining & neck cowl separating face cleanly from capelet.
    2. Antique ochre embroidered seam trim border around mantle front split & lower hem.
    """
    # Deep shadow hood cuff framing face arch
    bm_cuff = bmesh.new()
    front_c = head_loc + Vector((0.0, -0.104, 0.072))
    cuff_pts = []
    for k in range(25):
        u = k / 24.0
        arch_ang = (u - 0.5) * 2.0 * math.radians(128.0)
        brow_peak = 0.018 * math.exp(-(arch_ang / 0.35) ** 2)
        p = Vector((
            front_c.x + 0.095 * math.sin(arch_ang),
            front_c.y - 0.013 * math.cos(arch_ang) - brow_peak * 0.55,
            front_c.z + 0.124 * math.cos(arch_ang) + brow_peak * 0.48,
        ))
        if abs(arch_ang) > math.radians(95.0):
            p.y += 0.022 * sc.smoothstep(math.radians(95.0), math.radians(128.0), abs(arch_ang))
        cuff_pts.append((p, 0.011, 0.014))
    sc.add_tapered_limb(bm_cuff, cuff_pts, sides=12, cap_start=True, cap_end=True)

    # Dark inner neck scarf/cowl collar beneath chin
    collar_pts = []
    for k in range(20):
        ang = (k / 19.0) * TAU
        collar_pts.append((Vector((0.078 * math.sin(ang), -0.072 * math.cos(ang) - 0.005, 0.478 - 0.018 * math.cos(ang))), 0.014, 0.016))
    sc.add_tapered_limb(bm_cuff, collar_pts, sides=10, cap_start=False, cap_end=False)
    lining_obj = sc.finalize_bmesh_object("Theodoric_HoodLining", bm_cuff, mat=mat_cloth, smooth=True)
    sc.smart_unwrap_object(lining_obj, margin=0.02)
    sc.remap_uv_rect(lining_obj, 0.68, 0.97, 0.37, 0.63)

    # Stitched ochre border band tracing mantle lower edge and front V-split
    bm_trim = bmesh.new()
    hem_pts = []
    for k in range(37):
        ang = (k / 36.0) * TAU
        ang_s = math.atan2(math.sin(ang), math.cos(ang))
        front_split = sc.smoothstep(0.45, 0.0, abs(ang_s))
        hem_z = 0.315 + 0.020 * math.cos(ang * 2.0) - 0.036 * front_split
        rx = 0.314
        ry = 0.230
        fold = 0.008 * math.sin(ang * 7.0 + 0.5)
        hem_pts.append((Vector(((rx + fold) * math.sin(ang), -(ry + fold * 0.75) * math.cos(ang), hem_z)), 0.008, 0.010))
    sc.add_tapered_limb(bm_trim, hem_pts, sides=10, cap_start=False, cap_end=False)
    # Center front seam embroidery spine on mantle & robe (stops cleanly beneath clasp!)
    sc.add_tapered_limb(bm_trim, [
        (Vector((0.0, -0.178, 0.395)), 0.0055, 0.004),
        (Vector((0.0, -0.224, 0.285)), 0.0055, 0.004),
        (Vector((0.0, -0.172, 0.220)), 0.0055, 0.004),
        (Vector((0.0, -0.166, 0.020)), 0.0055, 0.004),
    ], sides=8)
    trim_obj = sc.finalize_bmesh_object("Theodoric_MantleTrim", bm_trim, mat=mat_cloth, smooth=True)
    sc.smart_unwrap_object(trim_obj, margin=0.02)
    sc.remap_uv_rect(trim_obj, 0.68, 0.97, 0.69, 0.97)
    return lining_obj, trim_obj


def _build_belt_and_scroll(mat_cloth: bpy.types.Material, mat_props: bpy.types.Material) -> Tuple[bpy.types.Object, bpy.types.Object]:
    """Cinched waist leather belt with forged buckle + rolled rag-parchment scroll."""
    # Belt leather strap -> Props Leather region [0.68, 0.97] x [0.03, 0.46]
    bm_belt = bmesh.new()
    belt_pts = []
    for k in range(37):
        ang = (k / 36.0) * TAU
        belt_pts.append((Vector((0.234 * math.sin(ang), -0.166 * math.cos(ang), 0.115 - 0.015 * math.cos(ang))), 0.014, 0.016))
    sc.add_tapered_limb(bm_belt, belt_pts, sides=10, cap_start=False, cap_end=False)
    belt_obj = sc.finalize_bmesh_object("Theodoric_BeltStrap", bm_belt, mat=mat_props, smooth=True)
    sc.smart_unwrap_object(belt_obj, margin=0.02)
    sc.remap_uv_rect(belt_obj, 0.68, 0.97, 0.04, 0.45)

    # Brass belt buckle + right-hip brass inkhorn -> Props Brass region [0.04, 0.60] x [0.04, 0.94]
    bm_buck = bmesh.new()
    bmesh.ops.create_cube(
        bm_buck, size=0.036,
        matrix=Matrix.Translation((0.0, -0.178, 0.100)) @ Matrix.Diagonal((1.1, 0.35, 1.0, 1.0)),
    )
    # Suspended brass inkhorn on right belt (-X)
    sc.add_tapered_limb(bm_buck, [
        (Vector((-0.205, -0.092, 0.112)), 0.016, 0.016),
        (Vector((-0.214, -0.095, 0.055)), 0.012, 0.012),
        (Vector((-0.218, -0.096, 0.028)), 0.006, 0.006),
    ], sides=12)
    buck_obj = sc.finalize_bmesh_object("Theodoric_BeltHardware", bm_buck, mat=mat_props, smooth=True)
    sc.smart_unwrap_object(buck_obj, margin=0.02)
    sc.remap_uv_rect(buck_obj, 0.04, 0.60, 0.04, 0.94)
    belt_full = sc.join_mesh_objects([belt_obj, buck_obj], "Theodoric_BeltProps")

    # Tied rolled rag-parchment scroll tucked at belt -> Cloth Parchment region [0.68, 0.97] x [0.03, 0.31]
    bm_scr = bmesh.new()
    sc.add_tapered_limb(bm_scr, [
        (Vector((-0.145, -0.138, 0.148)), 0.017, 0.017),
        (Vector((-0.168, -0.132, 0.042)), 0.018, 0.018),
    ], sides=14)
    scroll_obj = sc.finalize_bmesh_object("Theodoric_ParchmentScroll", bm_scr, mat=mat_cloth, smooth=True)
    sc.smart_unwrap_object(scroll_obj, margin=0.02)
    sc.remap_uv_rect(scroll_obj, 0.68, 0.97, 0.04, 0.30)
    return belt_full, scroll_obj


def _build_sleeve(
    name: str,
    points: List[Tuple[Vector, float, float]],
    mat: bpy.types.Material,
) -> bpy.types.Object:
    """Builds a thick draped medieval sleeve rooted seamlessly inside the shoulder."""
    bm = bmesh.new()
    sc.add_tapered_limb(bm, points, sides=20, cap_start=True, cap_end=False)
    obj = sc.finalize_bmesh_object(name, bm, mat=mat, smooth=True)
    mod = obj.modifiers.new("SleeveThick", "SOLIDIFY")
    mod.thickness = 0.008
    mod.offset = -1.0
    mod.use_rim = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
    return obj


def _build_brass_clasp(mat: bpy.types.Material) -> bpy.types.Object:
    """Forged antique brass double-ring mantle clasp + leather tab at collar."""
    bm = bmesh.new()
    # Two forged brass rings linked by central bar
    for sx in (-0.024, 0.024):
        bmesh.ops.create_circle(bm, cap_ends=False, radius=0.016, segments=20)
        # Actually let's sweep a proper torus ring via spin or segments
        bm.clear()
        break

    def add_torus(center: Vector, maj_r: float, min_r: float, rot_eul: Euler):
        n_maj, n_min = 24, 10
        rings = []
        rot_m = rot_eul.to_matrix()
        for i in range(n_maj):
            a = (i / n_maj) * TAU
            c_dir = Vector((math.cos(a), 0.0, math.sin(a)))
            ring = []
            for j in range(n_min):
                b = (j / n_min) * TAU
                local = c_dir * (maj_r + min_r * math.cos(b)) + Vector((0.0, min_r * math.sin(b), 0.0))
                ring.append(bm.verts.new(center + rot_m @ local))
            rings.append(ring)
        for i in range(n_maj):
            inext = (i + 1) % n_maj
            for j in range(n_min):
                jnext = (j + 1) % n_min
                bm.faces.new((rings[i][j], rings[inext][j], rings[inext][jnext], rings[i][jnext]))

    add_torus(Vector((-0.026, -0.118, 0.452)), 0.015, 0.0042, Euler((math.radians(18.0), math.radians(-12.0), math.radians(-16.0))))
    add_torus(Vector((0.028, -0.118, 0.448)), 0.015, 0.0042, Euler((math.radians(18.0), math.radians(10.0), math.radians(14.0))))

    # Central horizontal forged bridge pin
    sc._add_tapered_limb(
        bm,
        [
            (Vector((-0.032, -0.123, 0.450)), 0.005, 0.004),
            (Vector((0.002, -0.128, 0.449)), 0.007, 0.006),
            (Vector((0.034, -0.123, 0.448)), 0.005, 0.004),
        ],
        sides=10,
    )
    return sc.finalize_bmesh_object("Theodoric_CloakClasp", bm, mat=mat, smooth=True)


def _build_gothic_lantern(
    cage_mat: bpy.types.Material,
    glow_mat: bpy.types.Material,
    anchor: Vector,
) -> Tuple[bpy.types.Object, bpy.types.Object]:
    """
    Constructs an ornate Hexagonal Gothic Brass & Wrought-Iron Lantern
    with top bail ring, beveled roof spire, 6 corner ribs, pointed-arch tracery,
    beveled base plinth, and luminous frosted teal glass core.
    Local origin at bail grip center (anchor).
    """
    bm = bmesh.new()
    n_sides = 6
    # Lantern body hangs below bail grip at (0,0,0):
    # bail ring centered around z = -0.018; roof top at z = -0.045; cage z = -0.105 to -0.245; base z = -0.268

    def add_hex_frustum(z0: float, r0: float, z1: float, r1: float, cap_bot: bool = True, cap_top: bool = True):
        v_bot = [bm.verts.new((r0 * math.cos(i * TAU / n_sides), r0 * math.sin(i * TAU / n_sides), z0)) for i in range(n_sides)]
        v_top = [bm.verts.new((r1 * math.cos(i * TAU / n_sides), r1 * math.sin(i * TAU / n_sides), z1)) for i in range(n_sides)]
        for i in range(n_sides):
            inext = (i + 1) % n_sides
            bm.faces.new((v_bot[i], v_bot[inext], v_top[inext], v_top[i]))
        if cap_bot:
            bm.faces.new(list(reversed(v_bot)))
        if cap_top:
            bm.faces.new(v_top)

    # Bottom stepped plinth
    add_hex_frustum(-0.276, 0.032, -0.258, 0.056)
    add_hex_frustum(-0.258, 0.058, -0.240, 0.048)
    # Upper gallery collar
    add_hex_frustum(-0.108, 0.056, -0.094, 0.064)
    # Steep gothic hexagonal roof
    add_hex_frustum(-0.094, 0.068, -0.052, 0.022)
    add_hex_frustum(-0.052, 0.024, -0.036, 0.008)

    # 6 sturdy corner ribs + diagonal gothic window tracery bars + cornice studs
    for i in range(n_sides):
        ang = i * TAU / n_sides
        ang_next = ((i + 1) % n_sides) * TAU / n_sides
        cx, cy = math.cos(ang), math.sin(ang)
        nx, ny = math.cos(ang_next), math.sin(ang_next)
        sc._add_tapered_limb(
            bm,
            [
                (Vector((cx * 0.048, cy * 0.048, -0.244)), 0.0058, 0.0058),
                (Vector((cx * 0.055, cy * 0.055, -0.175)), 0.0046, 0.0046),
                (Vector((cx * 0.058, cy * 0.058, -0.105)), 0.0058, 0.0058),
            ],
            sides=8,
        )
        # Mid-pane leaded Gothic tracery arch & horizontal cross-bar per pane
        mx, my = (cx + nx) * 0.5, (cy + ny) * 0.5
        sc._add_tapered_limb(bm, [
            (Vector((cx * 0.050, cy * 0.050, -0.210)), 0.0020, 0.0020),
            (Vector((mx * 0.054, my * 0.054, -0.145)), 0.0020, 0.0020),
            (Vector((nx * 0.050, ny * 0.050, -0.210)), 0.0020, 0.0020),
        ], sides=6)
        # Corner gallery finial sphere at upper cornice
        bmesh.ops.create_uvsphere(
            bm, u_segments=8, v_segments=6, radius=0.0068,
            matrix=Matrix.Translation((cx * 0.062, cy * 0.062, -0.095)),
        )
    # Turned acorn spire finial under bail ring
    bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.011, matrix=Matrix.Translation((0.0, 0.0, -0.036)))

    # Top suspension bail ring (hooked cleanly through Theodoric's left fingers)
    n_maj, n_min = 24, 8
    rings = []
    ring_center = Vector((0.0, 0.0, -0.014))
    for i in range(n_maj):
        a = (i / n_maj) * TAU
        c_dir = Vector((math.cos(a), 0.0, math.sin(a)))
        ring = []
        for j in range(n_min):
            b = (j / n_min) * TAU
            local = c_dir * (0.022 + 0.0042 * math.cos(b)) + Vector((0.0, 0.0042 * math.sin(b), 0.0))
            ring.append(bm.verts.new(ring_center + local))
        rings.append(ring)
    for i in range(n_maj):
        inext = (i + 1) % n_maj
        for j in range(n_min):
            jnext = (j + 1) % n_min
            bm.faces.new((rings[i][j], rings[inext][j], rings[inext][jnext], rings[i][jnext]))

    cage_obj = sc.finalize_bmesh_object("Theodoric_LanternCage", bm, mat=cage_mat, loc=tuple(anchor), smooth=False)

    # Inner glowing frosted hexagonal glass core with clean vertical UVs
    bm_g = bmesh.new()
    v_b = [bm_g.verts.new((0.042 * math.cos(i * TAU / n_sides), 0.042 * math.sin(i * TAU / n_sides), -0.238)) for i in range(n_sides)]
    v_t = [bm_g.verts.new((0.048 * math.cos(i * TAU / n_sides), 0.048 * math.sin(i * TAU / n_sides), -0.108)) for i in range(n_sides)]
    uv_l = bm_g.loops.layers.uv.verify()
    for i in range(n_sides):
        inext = (i + 1) % n_sides
        f = bm_g.faces.new((v_b[i], v_b[inext], v_t[inext], v_t[i]))
        f.loops[0][uv_l].uv = (0.05, 0.05)
        f.loops[1][uv_l].uv = (0.95, 0.05)
        f.loops[2][uv_l].uv = (0.95, 0.95)
        f.loops[3][uv_l].uv = (0.05, 0.95)
    f_b = bm_g.faces.new(list(reversed(v_b)))
    for lp in f_b.loops:
        lp[uv_l].uv = (0.5, 0.1)
    f_t = bm_g.faces.new(v_t)
    for lp in f_t.loops:
        lp[uv_l].uv = (0.5, 0.9)

    glow_obj = sc.finalize_bmesh_object("Theodoric_LanternGlow", bm_g, mat=glow_mat, loc=tuple(anchor), smooth=False)
    return cage_obj, glow_obj


def _build_quill(mat: bpy.types.Material, anchor: Vector) -> bpy.types.Object:
    """Illuminator's brass-ferruled goose-feather quill stylus held delicately in Theodoric's right hand."""
    bm_shaft = bmesh.new()
    shaft_pts = [
        (Vector((0.045, -0.028, -0.055)), 0.0014, 0.0014),  # nib tip
        (Vector((0.032, -0.020, -0.036)), 0.0042, 0.0042),  # brass ferrule
        (Vector((0.0, 0.0, 0.0)), 0.0046, 0.0046),          # grip
        (Vector((-0.052, 0.022, 0.072)), 0.0034, 0.0034),   # feather spine
        (Vector((-0.098, 0.042, 0.150)), 0.0018, 0.0018),
    ]
    sc._add_tapered_limb(bm_shaft, shaft_pts, sides=10)
    shaft_obj = sc.finalize_bmesh_object("Theodoric_QuillShaft", bm_shaft, mat=mat, smooth=True)
    sc.smart_unwrap_object(shaft_obj, margin=0.02)
    sc.remap_uv_rect(shaft_obj, 0.04, 0.60, 0.04, 0.94)

    bm_vane = bmesh.new()
    vane_pts = []
    for k in range(12):
        t = k / 11.0
        spine = Vector((-0.018 - 0.084 * t, 0.008 + 0.036 * t, 0.026 + 0.128 * t))
        width = 0.022 * math.sin(t * math.pi) ** 0.70 + 0.0025
        vane_pts.append((spine, width, 0.0024))
    sc._add_tapered_limb(bm_vane, vane_pts, sides=8)
    vane_obj = sc.finalize_bmesh_object("Theodoric_QuillVane", bm_vane, mat=mat, smooth=True)
    sc.smart_unwrap_object(vane_obj, margin=0.02)
    sc.remap_uv_rect(vane_obj, 0.68, 0.97, 0.54, 0.96)

    quill_full = sc.join_mesh_objects([shaft_obj, vane_obj], "Theodoric_Quill")
    quill_full.location = tuple(anchor)
    return quill_full


def build_theodoric() -> pathlib.Path:
    sc.reset_scene(use_cycles=True)

    # 5 clean budget materials
    mat_skin = sc.make_pbr_material("Mat_Theodoric_Skin", (0.58, 0.50, 0.42), roughness=0.56)
    mat_cloth = sc.make_pbr_material("Mat_Theodoric_Cloth", (0.16, 0.15, 0.14), roughness=0.88)
    mat_props = sc.make_pbr_material("Mat_Theodoric_Props", (0.60, 0.45, 0.22), metallic=0.72, roughness=0.38)
    mat_eye = sc.make_pbr_material("Mat_Theodoric_Eye", (0.75, 0.70, 0.62), roughness=0.06, coat_weight=1.0, coat_roughness=0.03)
    mat_glow = sc.make_pbr_material(
        "Mat_Theodoric_LanternGlow",
        (0.28, 0.85, 0.80),
        roughness=0.22,
        emission_color=(0.32, 0.94, 0.88),
        emission_strength=3.6,
    )

    # 1. Loomis Clay-Sculpted Head & Neck (local origin at HeadPivot)
    head_loc = Vector((0.0, 0.008, 0.545))
    head_params = {
        "head_width": 0.079,
        "head_depth": 0.098,
        "jaw_width": 0.060,
        "chin_width": 0.026,
        "chin_forward": 0.017,
        "neck_radius": 0.054,
        "cheek_gaunt": 0.55,
        "cheek_jowl": 0.0,
        "brow_asym": 0.0052,
        "eye_x": 0.029,
        "eye_z": 0.090,
        "eye_squint": 0.18,
        "nose_length": 0.052,
        "nose_projection": 0.025,
        "nose_width": 0.017,
        "nose_aquiline": 0.45,
        "nose_crook": 0.0028,
        "mouth_z": 0.028,
        "mouth_width": 0.024,
        "smirk_asym": 0.0,
        "capone_scars": False,
        "sculpted_hair": False,
        "ear_size": 0.55,
    }
    head_obj, landmarks = sc.build_clay_sculpted_head("Theodoric_Head", head_params, mat_skin)
    head_obj.location = head_loc
    sc.apply_all_transforms(head_obj)

    # 2. Multi-Part Wet-Cornea Eyes (visible cleanly between upper/lower eyelid arcs)
    eye_l_pos = head_loc + landmarks["eye_l"] + Vector((0.0, 0.001, 0.0))
    eye_r_pos = head_loc + landmarks["eye_r"] + Vector((0.0, 0.001, 0.0))
    eye_l = sc.build_eye_assembly("Theodoric_EyeL", eye_l_pos, 0.0114, mat_eye)
    eye_r = sc.build_eye_assembly("Theodoric_EyeR", eye_r_pos, 0.0114, mat_eye)
    eye_l.rotation_euler = (math.radians(3.0), 0.0, math.radians(-2.0))
    eye_r.rotation_euler = (math.radians(3.0), 0.0, math.radians(2.0))
    sc.apply_all_transforms(eye_l)
    sc.apply_all_transforms(eye_r)

    # 3. Torso Robes, Layered Mantle, Overhanging Medieval Hood, Hood Cuff, Mantle Trim & Sleeves
    torso_obj = _build_medieval_robe_torso(mat_cloth)
    mantle_obj = _build_shoulder_mantle(mat_cloth)
    hood_obj = _build_medieval_hood(mat_cloth, head_loc)
    lining_obj, trim_obj = _build_hood_cuff_and_mantle_trim(mat_cloth, head_loc)

    # Left Sleeve (+X, viewer's right): rooted cleanly below mantle shoulder slope, raised holding Lantern
    wrist_l = Vector((0.215, -0.215, 0.565))
    sleeve_l = _build_sleeve(
        "Theodoric_SleeveL",
        [
            (Vector((0.185, 0.005, 0.365)), 0.058, 0.056),
            (Vector((0.235, -0.025, 0.310)), 0.060, 0.058),
            (Vector((0.245, -0.105, 0.385)), 0.066, 0.062),
            (wrist_l + Vector((0.0, 0.025, -0.02)), 0.052, 0.050),
        ],
        mat_cloth,
    )

    # Right Sleeve (-X, viewer's left): rooted cleanly below mantle shoulder slope, draped holding Quill
    wrist_r = Vector((-0.035, -0.225, 0.165))
    sleeve_r = _build_sleeve(
        "Theodoric_SleeveR",
        [
            (Vector((-0.185, 0.005, 0.365)), 0.058, 0.056),
            (Vector((-0.225, -0.035, 0.280)), 0.060, 0.058),
            (Vector((-0.155, -0.140, 0.195)), 0.060, 0.056),
            (wrist_r + Vector((-0.025, 0.025, 0.008)), 0.048, 0.046),
        ],
        mat_cloth,
    )

    # 4. Sculpted Anatomical Hands (gaunt elder hands)
    hand_l = sc.build_anatomical_hand(
        "Theodoric_HandL",
        side=1.0,
        mat=mat_skin,
        curl=(0.95, 1.02, 1.05, 1.08),
        thumb_curl=0.82,
        hand_scale=1.02,
        gaunt=0.85,
    )
    # Orient left hand gripping lantern bail ring from above/behind
    hand_l.location = wrist_l
    hand_l.rotation_euler = Euler((math.radians(-42.0), math.radians(-22.0), math.radians(-16.0)))
    sc.apply_all_transforms(hand_l)
    sc.remap_uv_rect(hand_l, 0.65, 0.98, 0.52, 0.96)

    hand_r = sc.build_anatomical_hand(
        "Theodoric_HandR",
        side=-1.0,
        mat=mat_skin,
        curl=(0.68, 0.78, 0.92, 0.98),
        thumb_curl=0.72,
        hand_scale=1.0,
        gaunt=0.85,
    )
    hand_r.location = wrist_r
    hand_r.rotation_euler = Euler((math.radians(12.0), math.radians(32.0), math.radians(58.0)))
    sc.apply_all_transforms(hand_r)
    sc.remap_uv_rect(hand_r, 0.65, 0.98, 0.04, 0.48)

    # 5. Forged Clasp, Waist Belt + Parchment Scroll, Gothic Lantern + Glow Core, Illuminator's Quill
    clasp_obj = _build_brass_clasp(mat_props)
    belt_obj, scroll_obj = _build_belt_and_scroll(mat_cloth, mat_props)
    lantern_anchor = wrist_l + Vector((0.0, -0.052, -0.004))
    lantern_cage, lantern_glow = _build_gothic_lantern(mat_props, mat_glow, lantern_anchor)
    quill_anchor = wrist_r + Vector((0.045, -0.045, -0.010))
    quill_obj = _build_quill(mat_props, quill_anchor)

    for o in (torso_obj, mantle_obj, hood_obj, lining_obj, trim_obj, belt_obj, scroll_obj, sleeve_l, sleeve_r, clasp_obj, lantern_cage, lantern_glow, quill_obj):
        sc.apply_all_transforms(o)

    # 6. Pack non-overlapping UVs per material atlas & Bake AO + Tangent Normals via Cycles
    wool_objs = [torso_obj, mantle_obj, hood_obj, sleeve_l, sleeve_r]
    sc.unwrap_objects_atlas(wool_objs, margin=0.014)
    for wo in wool_objs:
        sc.remap_uv_rect(wo, 0.02, 0.62, 0.02, 0.98)
    cloth_objs = wool_objs + [lining_obj, trim_obj, scroll_obj]

    brass_props = [clasp_obj, lantern_cage]
    sc.unwrap_objects_atlas(brass_props, margin=0.016)
    for bp in brass_props:
        sc.remap_uv_rect(bp, 0.02, 0.62, 0.02, 0.98)
    props_objs = [clasp_obj, lantern_cage, quill_obj, belt_obj]
    skin_objs = [head_obj, hand_l, hand_r]

    skin_bakes = sc.bake_maps_cycles(skin_objs, TEX_DIR, "theodoric_skin", res=1024, ao_samples=32, bake_zone_attr="ZoneMask")
    cloth_bakes = sc.bake_maps_cycles(cloth_objs, TEX_DIR, "theodoric_cloth", res=1024, ao_samples=32)
    props_bakes = sc.bake_maps_cycles(props_objs, TEX_DIR, "theodoric_props", res=1024, ao_samples=24)

    # 7. Artist-Authored PBR + Woodcut Textures
    skin_tex = tp.paint_skin_atlas(TEX_DIR, "theodoric", skin_bakes["ao"], skin_bakes["normal"], is_theodoric=True, size=1024, baked_zone_path=skin_bakes.get("zone"))
    cloth_tex = tp.paint_garments_atlas(TEX_DIR, "theodoric", cloth_bakes["ao"], cloth_bakes["normal"], is_theodoric=True, size=1024)
    props_tex = tp.paint_props_texture(TEX_DIR, "theodoric", props_bakes["ao"], props_bakes["normal"], is_theodoric=True, size=1024)
    eye_tex_path = tp.paint_eye_texture(TEX_DIR, "theodoric", iris_rgb=(0.54, 0.62, 0.56), sclera_rgb=(0.88, 0.83, 0.74), size=512)
    glow_tex_path = tp.paint_lantern_glow_texture(TEX_DIR, size=512)

    sc.attach_textures_to_material(mat_skin, skin_tex["albedo"], skin_tex["normal"], skin_tex["roughness"], normal_strength=0.95)
    sc.attach_textures_to_material(mat_cloth, cloth_tex["albedo"], cloth_tex["normal"], cloth_tex["roughness"], normal_strength=1.05)
    sc.attach_textures_to_material(mat_props, props_tex["albedo"], props_tex["normal"], props_tex["roughness"], normal_strength=0.90)
    sc.attach_textures_to_material(mat_eye, eye_tex_path)
    sc.attach_textures_to_material(mat_glow, glow_tex_path, emission_path=glow_tex_path, emission_strength=3.4)

    # 8. Build Armature & Bind Weights
    arm_obj = sc.create_bust_armature(
        "Theodoric_Armature",
        [
            ("Root", None, (0.0, 0.0, -0.05), (0.0, 0.0, 0.08)),
            ("Spine_Lower", "Root", (0.0, 0.0, 0.08), (0.0, 0.0, 0.28)),
            ("Spine_Upper", "Spine_Lower", (0.0, 0.0, 0.28), (0.0, -0.01, 0.49)),
            ("Neck", "Spine_Upper", (0.0, 0.005, 0.49), (0.0, 0.008, 0.565)),
            ("Head", "Neck", (0.0, 0.008, 0.565), (0.0, 0.008, 0.78)),
            ("Eye_L", "Head", tuple(eye_l_pos), tuple(eye_l_pos + Vector((0.0, -0.03, 0.0)))),
            ("Eye_R", "Head", tuple(eye_r_pos), tuple(eye_r_pos + Vector((0.0, -0.03, 0.0)))),
            ("Hood_Top", "Head", (0.0, 0.06, 0.72), (0.0, 0.14, 0.86)),
            ("Shoulder_L", "Spine_Upper", (0.06, 0.0, 0.45), (0.215, 0.005, 0.435)),
            ("UpperArm_L", "Shoulder_L", (0.215, 0.005, 0.435), (0.265, -0.035, 0.325)),
            ("Forearm_L", "UpperArm_L", (0.265, -0.035, 0.325), tuple(wrist_l)),
            ("Hand_L", "Forearm_L", tuple(wrist_l), tuple(wrist_l + Vector((0.0, -0.08, -0.03)))),
            ("Lantern_Pivot", "Hand_L", tuple(lantern_anchor), tuple(lantern_anchor + Vector((0.0, 0.0, -0.18)))),
            ("Shoulder_R", "Spine_Upper", (-0.06, 0.0, 0.45), (-0.215, 0.005, 0.435)),
            ("UpperArm_R", "Shoulder_R", (-0.215, 0.005, 0.435), (-0.245, -0.055, 0.255)),
            ("Forearm_R", "UpperArm_R", (-0.245, -0.055, 0.255), tuple(wrist_r)),
            ("Hand_R", "Forearm_R", tuple(wrist_r), tuple(wrist_r + Vector((0.06, -0.05, 0.0)))),
            ("Quill_Pivot", "Hand_R", tuple(quill_anchor), tuple(quill_anchor + Vector((-0.05, 0.02, 0.08)))),
        ],
    )

    # Smooth skinning for Head/Neck
    def head_weights(p: Vector):
        w_head = sc.smoothstep(0.45, 0.58, p.z)
        w_neck = (1.0 - w_head) * sc.smoothstep(0.38, 0.48, p.z)
        w_spine = max(0.0, 1.0 - w_head - w_neck)
        return {"Head": w_head, "Neck": w_neck, "Spine_Upper": w_spine}

    sc.bind_smooth_weights(head_obj, arm_obj, head_weights)
    sc.bind_rigid_bone(eye_l, arm_obj, "Eye_L")
    sc.bind_rigid_bone(eye_r, arm_obj, "Eye_R")

    def torso_weights(p: Vector):
        w_up = sc.smoothstep(0.18, 0.38, p.z)
        w_lo = sc.smoothstep(-0.02, 0.20, p.z) * (1.0 - w_up)
        w_rt = max(0.0, 1.0 - w_up - w_lo)
        return {"Spine_Upper": w_up, "Spine_Lower": w_lo, "Root": w_rt}

    sc.bind_smooth_weights(torso_obj, arm_obj, torso_weights)
    sc.bind_smooth_weights(mantle_obj, arm_obj, lambda p: {
        "Spine_Upper": 0.72,
        "Shoulder_L": 0.28 * sc.smoothstep(0.08, 0.24, p.x),
        "Shoulder_R": 0.28 * sc.smoothstep(-0.08, -0.24, p.x),
        "Neck": 0.20 * sc.smoothstep(0.47, 0.53, p.z),
    })
    sc.bind_smooth_weights(hood_obj, arm_obj, lambda p: {
        "Spine_Upper": 1.0 - sc.smoothstep(0.49, 0.56, p.z),
        "Head": sc.smoothstep(0.49, 0.56, p.z) * (1.0 - 0.55 * sc.smoothstep(0.72, 0.88, p.z)),
        "Hood_Top": sc.smoothstep(0.72, 0.88, p.z) * 0.65,
    })
    sc.bind_smooth_weights(lining_obj, arm_obj, lambda p: {
        "Spine_Upper": 1.0 - sc.smoothstep(0.49, 0.56, p.z),
        "Head": sc.smoothstep(0.49, 0.56, p.z),
    })
    sc.bind_smooth_weights(trim_obj, arm_obj, lambda p: {
        "Spine_Upper": 0.72,
        "Shoulder_L": 0.28 * sc.smoothstep(0.08, 0.24, p.x),
        "Shoulder_R": 0.28 * sc.smoothstep(-0.08, -0.24, p.x),
    })
    sc.bind_rigid_bone(belt_obj, arm_obj, "Spine_Lower")
    sc.bind_rigid_bone(scroll_obj, arm_obj, "Spine_Lower")

    sc.bind_smooth_weights(sleeve_l, arm_obj, lambda p: {
        "Shoulder_L": sc.smoothstep(0.32, 0.44, p.z) * sc.smoothstep(-0.06, 0.03, p.y),
        "UpperArm_L": 0.35 + 0.45 * sc.smoothstep(-0.14, -0.02, p.y) * sc.smoothstep(0.42, 0.32, p.z),
        "Forearm_L": sc.smoothstep(-0.10, -0.22, p.y),
    })
    sc.bind_smooth_weights(sleeve_r, arm_obj, lambda p: {
        "Shoulder_R": sc.smoothstep(0.28, 0.44, p.z),
        "UpperArm_R": sc.smoothstep(-0.02, -0.14, p.y) * sc.smoothstep(-0.08, -0.22, p.x),
        "Forearm_R": sc.smoothstep(-0.18, -0.04, p.x) * sc.smoothstep(-0.12, -0.23, p.y),
    })

    sc.bind_rigid_bone(hand_l, arm_obj, "Hand_L")
    sc.bind_rigid_bone(hand_r, arm_obj, "Hand_R")
    sc.bind_rigid_bone(clasp_obj, arm_obj, "Spine_Upper")
    sc.bind_rigid_bone(lantern_cage, arm_obj, "Lantern_Pivot")
    sc.bind_rigid_bone(lantern_glow, arm_obj, "Lantern_Pivot")
    sc.bind_rigid_bone(quill_obj, arm_obj, "Quill_Pivot")

    SRC_BLEND.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC_BLEND))
    print(f"Saved Theodoric master blend: {SRC_BLEND}")
    return SRC_BLEND


if __name__ == "__main__":
    build_theodoric()
