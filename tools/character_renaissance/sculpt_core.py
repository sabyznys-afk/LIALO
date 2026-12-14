"""
LIALO Character Renaissance — Clay Sculpting, Voxel Fusion & Baking Core (Blender 5.3)

Constructs organic, watertight anatomical characters by assembling sculpted 3D
clay masses, fusing seams cleanly via Voxel Remesh + Smooth + Decimate, carving
deep orbital sockets/creases/scars, locking curved upper/lower eyelids around
wet-cornea eyeballs, and baking Cycles AO + Tangent Normals + 3D Zone Masks.

Coordinate Contract (matching LIALO Godot BattleTable3D with export_yup=True):
  - Front of character faces Blender -Y (= Godot +Z, toward player camera).
  - Up is Blender +Z (= Godot +Y).
  - Character's Right is Blender -X (= Godot -X); Character's Left is Blender +X (= Godot +X).
"""
from __future__ import annotations

import math
import pathlib
from typing import Callable, Dict, List, Optional, Tuple

import bpy
import bmesh
from mathutils import Euler, Matrix, Vector

TAU = math.pi * 2.0


def clamp(x: float, lo: float, hi: float) -> float:
    return lo if x < lo else (hi if x > hi else x)


def smoothstep(e0: float, e1: float, x: float) -> float:
    if abs(e1 - e0) < 1e-9:
        return 0.0 if x < e0 else 1.0
    t = clamp((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def gauss2d(dx: float, dy: float, sx: float, sy: float) -> float:
    ux = dx / max(sx, 1e-5)
    uy = dy / max(sy, 1e-5)
    return math.exp(-0.5 * (ux * ux + uy * uy))


def reset_scene(use_cycles: bool = False) -> bpy.types.Scene:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    if use_cycles:
        enable_cycles(scene)
    else:
        scene.render.engine = "BLENDER_EEVEE"
    return scene


def enable_cycles(scene: Optional[bpy.types.Scene] = None, samples: int = 32) -> bpy.types.Scene:
    if scene is None:
        scene = bpy.context.scene
    try:
        bpy.ops.preferences.addon_enable(module="cycles")
    except Exception:
        pass
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        prefs.get_devices()
        best_type = None
        for dev_type in ("OPTIX", "CUDA"):
            for d in prefs.devices:
                if d.type == dev_type:
                    best_type = dev_type
                    break
            if best_type:
                break
        if best_type:
            prefs.compute_device_type = best_type
            for d in prefs.devices:
                d.use = (d.type == best_type)
            scene.cycles.device = "GPU"
        else:
            scene.cycles.device = "CPU"
    except Exception:
        scene.cycles.device = "CPU"
    return scene


def get_principled_bsdf(mat: bpy.types.Material) -> bpy.types.ShaderNodeBsdfPrincipled:
    for node in mat.node_tree.nodes:
        if node.type == "BSDF_PRINCIPLED":
            return node
    raise RuntimeError(f"Material {mat.name} missing Principled BSDF")


def make_pbr_material(
    name: str,
    base_color: Tuple[float, float, float] = (0.5, 0.5, 0.5),
    metallic: float = 0.0,
    roughness: float = 0.65,
    coat_weight: float = 0.0,
    coat_roughness: float = 0.06,
    emission_color: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    emission_strength: float = 0.0,
    alpha: float = 1.0,
    double_sided: bool = False,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = not double_sided
    if alpha < 0.999 and hasattr(mat, "surface_render_method"):
        mat.surface_render_method = "BLENDED"
    bsdf = get_principled_bsdf(mat)
    bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
    bsdf.inputs["Metallic"].default_value = float(metallic)
    bsdf.inputs["Roughness"].default_value = float(roughness)
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = float(coat_weight)
    if "Coat Roughness" in bsdf.inputs:
        bsdf.inputs["Coat Roughness"].default_value = float(coat_roughness)
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = float(alpha)
    if emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission_color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = float(emission_strength)
    return mat


def attach_textures_to_material(
    mat: bpy.types.Material,
    albedo_path: Optional[pathlib.Path] = None,
    normal_path: Optional[pathlib.Path] = None,
    roughness_path: Optional[pathlib.Path] = None,
    emission_path: Optional[pathlib.Path] = None,
    emission_strength: float = 1.0,
    normal_strength: float = 1.0,
) -> None:
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = get_principled_bsdf(mat)
    for n in list(nt.nodes):
        if n.type in ("TEX_IMAGE", "NORMAL_MAP"):
            nt.nodes.remove(n)

    def _load_tex(path: pathlib.Path, colorspace: str) -> bpy.types.Image:
        img = bpy.data.images.load(str(path), check_existing=True)
        img.colorspace_settings.name = colorspace
        try:
            img.pack()
        except Exception:
            pass
        return img

    if albedo_path and albedo_path.exists():
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = _load_tex(albedo_path, "sRGB")
        tex.location = (-450, 300)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if roughness_path and roughness_path.exists():
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = _load_tex(roughness_path, "Non-Color")
        tex.location = (-450, 0)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Roughness"])

    if normal_path and normal_path.exists():
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = _load_tex(normal_path, "Non-Color")
        tex.location = (-650, -300)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = float(normal_strength)
        nm.location = (-320, -300)
        nt.links.new(tex.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

    if emission_path and emission_path.exists():
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = _load_tex(emission_path, "sRGB")
        tex.location = (-450, -580)
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = float(emission_strength)


def finalize_bmesh_object(
    name: str,
    bm: bmesh.types.BMesh,
    mat: Optional[bpy.types.Material] = None,
    parent: Optional[bpy.types.Object] = None,
    loc: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    rot: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    smooth: bool = True,
    recalc_normals: bool = True,
    weld_dist: float = 1e-6,
    ensure_outward_center: Optional[Vector] = None,
) -> bpy.types.Object:
    if weld_dist > 0.0:
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=weld_dist)
    if recalc_normals:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if ensure_outward_center is not None and len(bm.faces) > 0:
        dot_sum = sum(f.normal.dot(f.calc_center_median() - ensure_outward_center) for f in bm.faces)
        if dot_sum < 0.0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
    if not bm.loops.layers.uv:
        bm.loops.layers.uv.verify()

    me = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(me)
    bm.free()

    for poly in me.polygons:
        poly.use_smooth = smooth

    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    if mat is not None:
        me.materials.append(mat)
    if parent is not None:
        obj.parent = parent
    return obj


def apply_all_transforms(obj: bpy.types.Object) -> None:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.select_set(False)


def smart_unwrap_object(obj: bpy.types.Object, angle_limit_deg: float = 55.0, margin: float = 0.014) -> None:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(
        angle_limit=math.radians(angle_limit_deg),
        island_margin=margin,
        area_weight=0.0,
        correct_aspect=True,
        scale_to_bounds=False,
    )
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


def unwrap_objects_atlas(objs: List[bpy.types.Object], margin: float = 0.015) -> None:
    if not objs:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(
        angle_limit=math.radians(52.0),
        island_margin=margin,
        area_weight=0.0,
        correct_aspect=True,
        scale_to_bounds=False,
    )
    bpy.ops.uv.pack_islands(margin=margin)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")


def remap_uv_rect(obj: bpy.types.Object, u0: float, u1: float, v0: float, v1: float) -> None:
    me = obj.data
    if not me.uv_layers:
        return
    uv_data = me.uv_layers.active.data
    du = u1 - u0
    dv = v1 - v0
    for poly in me.polygons:
        for li in poly.loop_indices:
            u, v = uv_data[li].uv
            uv_data[li].uv = (u0 + clamp(u, 0.0, 1.0) * du, v0 + clamp(v, 0.0, 1.0) * dv)


def join_mesh_objects(objs: List[bpy.types.Object], name: str) -> bpy.types.Object:
    assert objs, "Need at least one object to join"
    if len(objs) == 1:
        objs[0].name = name
        return objs[0]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    res = bpy.context.view_layer.objects.active
    res.name = name
    bpy.ops.object.select_all(action="DESELECT")
    return res


def voxel_fuse_smooth_decimate(
    obj: bpy.types.Object,
    voxel_size: float = 0.0028,
    smooth_iters: int = 5,
    target_tris: Optional[int] = None,
) -> bpy.types.Object:
    """
    Fuses overlapping organic clay masses into a single watertight manifold mesh
    via Voxel Remesh, smooths seams organically, and optionally decimates cleanly.
    """
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    rem = obj.modifiers.new("VoxelFuse", "REMESH")
    rem.mode = "VOXEL"
    rem.voxel_size = voxel_size
    rem.use_smooth_shade = True
    bpy.ops.object.modifier_apply(modifier=rem.name)

    if smooth_iters > 0:
        sm = obj.modifiers.new("ClaySmooth", "SMOOTH")
        sm.factor = 0.52
        sm.iterations = smooth_iters
        bpy.ops.object.modifier_apply(modifier=sm.name)

    if target_tris is not None:
        cur_tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        if cur_tris > target_tris:
            dec = obj.modifiers.new("RetopoDecimate", "DECIMATE")
            dec.decimate_type = "COLLAPSE"
            dec.ratio = max(0.08, float(target_tris) / float(cur_tris))
            bpy.ops.object.modifier_apply(modifier=dec.name)

    # Ensure clean normals & smooth shading
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    # Remove any loose verts
    loose_v = [v for v in bm.verts if not v.link_faces]
    if loose_v:
        bmesh.ops.delete(bm, geom=loose_v, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()

    for p in obj.data.polygons:
        p.use_smooth = True
    obj.select_set(False)
    return obj


def add_ellipsoid_mass(
    bm: bmesh.types.BMesh,
    center: Tuple[float, float, float],
    radii: Tuple[float, float, float],
    rot_deg: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    u_seg: int = 24,
    v_seg: int = 16,
) -> None:
    m_rot = Euler([math.radians(a) for a in rot_deg]).to_matrix().to_4x4()
    m_scale = Matrix.Diagonal((radii[0], radii[1], radii[2], 1.0))
    m_tr = Matrix.Translation(center)
    bmesh.ops.create_uvsphere(bm, u_segments=u_seg, v_segments=v_seg, radius=1.0, matrix=m_tr @ m_rot @ m_scale)


def add_tapered_limb(
    bm: bmesh.types.BMesh,
    points: List[Tuple[Vector, float, float]],
    sides: int = 14,
    cap_start: bool = True,
    cap_end: bool = True,
) -> None:
    rings: List[List[bmesh.types.BMVert]] = []
    n_pts = len(points)
    prev_up = Vector((0.0, 0.0, 1.0))

    for idx, (pos, rx, rz) in enumerate(points):
        if idx == 0:
            tangent = (points[1][0] - pos).normalized()
        elif idx == n_pts - 1:
            tangent = (pos - points[-2][0]).normalized()
        else:
            tangent = (points[idx + 1][0] - points[idx - 1][0]).normalized()
        if tangent.length < 1e-6:
            tangent = Vector((0.0, -1.0, 0.0))

        side_v = tangent.cross(prev_up)
        if side_v.length < 1e-4:
            side_v = tangent.cross(Vector((1.0, 0.0, 0.0)))
        side_v.normalize()
        up_v = side_v.cross(tangent).normalized()
        prev_up = up_v

        ring: List[bmesh.types.BMVert] = []
        for s_i in range(sides):
            ang = (s_i / sides) * TAU
            local_off = side_v * (math.cos(ang) * rx) + up_v * (math.sin(ang) * rz)
            ring.append(bm.verts.new(pos + local_off))
        rings.append(ring)

    for r_i in range(len(rings) - 1):
        r0 = rings[r_i]
        r1 = rings[r_i + 1]
        for s_i in range(sides):
            s_n = (s_i + 1) % sides
            bm.faces.new((r0[s_i], r0[s_n], r1[s_n], r1[s_i]))

    if cap_start and len(rings[0]) >= 3:
        c0 = bm.verts.new(points[0][0])
        for s_i in range(sides):
            s_n = (s_i + 1) % sides
            bm.faces.new((c0, rings[0][s_n], rings[0][s_i]))
    if cap_end and len(rings[-1]) >= 3:
        c1 = bm.verts.new(points[-1][0] + (points[-1][0] - points[-2][0]).normalized() * (points[-1][1] * 0.45))
        for s_i in range(sides):
            s_n = (s_i + 1) % sides
            bm.faces.new((c1, rings[-1][s_i], rings[-1][s_n]))


# Backwards-compat alias
_add_tapered_limb = add_tapered_limb


# =============================================================================
# LOOMIS CLAY-SCULPTED ANATOMICAL HEAD + EYEBALL-LOCKED EYELIDS + 3D MASKS
# =============================================================================

def build_clay_sculpted_head(
    name: str,
    params: Dict,
    mat: bpy.types.Material,
) -> Tuple[bpy.types.Object, Dict[str, Vector]]:
    """
    Constructs a sculpted human bust head & neck by assembling 3D Loomis/ZBrush
    anatomical clay masses, fusing via Voxel Remesh + Smooth, carving crisp orbital
    hollows, oral mouth crease, nostrils, nasolabial folds & scars, then adding
    curved upper/lower eyelids hugging the exact eyeball coordinates so eyes are
    100% readable, hooded, and expressive.

    Local origin is HeadPivot (upper neck / skull base). Front faces Blender -Y.
    """
    bm = bmesh.new()

    hw = float(params.get("head_width", 0.082))
    hd = float(params.get("head_depth", 0.102))
    jaw_w = float(params.get("jaw_width", 0.068))
    chin_w = float(params.get("chin_width", 0.028))
    chin_fwd = float(params.get("chin_forward", 0.016))
    neck_r = float(params.get("neck_radius", 0.058))
    cheek_gaunt = float(params.get("cheek_gaunt", 0.0))
    cheek_jowl = float(params.get("cheek_jowl", 0.0))
    brow_asym = float(params.get("brow_asym", 0.004))
    eye_x = float(params.get("eye_x", 0.031))
    eye_z = float(params.get("eye_z", 0.092))
    eye_squint = float(params.get("eye_squint", 0.25))
    nose_len = float(params.get("nose_length", 0.052))
    nose_proj = float(params.get("nose_projection", 0.026))
    nose_w = float(params.get("nose_width", 0.017))
    nose_aquiline = float(params.get("nose_aquiline", 0.2))
    nose_crook = float(params.get("nose_crook", 0.002))
    mouth_z = float(params.get("mouth_z", 0.030))
    mouth_w = float(params.get("mouth_width", 0.027))
    smirk = float(params.get("smirk_asym", 0.2))
    has_scars = bool(params.get("capone_scars", False))
    has_hair = bool(params.get("sculpted_hair", False))
    ear_scale = float(params.get("ear_size", 0.9))

    # 1. Cranium Vault + Occiput + Full Continuous Facial Mask (prevents separate cheek-ball lumps!)
    add_ellipsoid_mass(bm, (0.0, 0.016, 0.126), (hw * 0.98, hd * 1.02, 0.092), rot_deg=(-10.0, 0.0, 0.0))
    add_ellipsoid_mass(bm, (0.0, -0.026, 0.134), (hw * 0.86, hd * 0.68, 0.058), rot_deg=(6.0, 0.0, 0.0))
    # Continuous mid-face / maxilla / cheek plane mask
    add_ellipsoid_mass(bm, (0.0, -0.032, 0.068), (hw * 0.86, hd * 0.72, 0.072), rot_deg=(4.0, 0.0, 0.0))

    # 2. Subtle Zygomatic Cheekbone Planes (blended smoothly into facial mask, never separate balls!)
    for sx in (-1.0, 1.0):
        add_ellipsoid_mass(bm, (sx * hw * 0.50, -0.044, 0.070), (0.026, 0.026, 0.022), rot_deg=(8.0, sx * -10.0, sx * 18.0))
        add_ellipsoid_mass(bm, (sx * hw * 0.78, 0.002, 0.112), (0.024, 0.046, 0.044), rot_deg=(0.0, 0.0, 0.0))

    # 3. Mandible Jawline, Ramus & Chin Mass (smooth continuous lower face + submental overhang!)
    for sx in (-1.0, 1.0):
        add_tapered_limb(bm, [
            (Vector((sx * jaw_w * 0.90, 0.010, 0.066)), 0.024, 0.028),
            (Vector((sx * jaw_w * 0.84, -0.014, 0.028)), 0.022, 0.024),
            (Vector((sx * chin_w * 0.75, -0.064 - chin_fwd * 0.35, 0.010)), 0.019, 0.018),
        ], sides=12)
    add_ellipsoid_mass(bm, (0.0, -0.068 - chin_fwd * 0.85, 0.008), (chin_w * 1.05, 0.028, 0.022), rot_deg=(10.0, 0.0, 0.0))

    # Jowl / Buccal volume (soft continuous fill on cheeks)
    if cheek_jowl > 0.1:
        for sx in (-1.0, 1.0):
            add_ellipsoid_mass(bm, (sx * 0.040, -0.048, 0.036), (0.030 * cheek_jowl, 0.028, 0.032))
    else:
        for sx in (-1.0, 1.0):
            add_ellipsoid_mass(bm, (sx * 0.034, -0.046, 0.046), (0.026, 0.026, 0.030))

    # 4. Neck Column + Sternocleidomastoid Tendons + Collar Base (set cleanly back under chin!)
    add_tapered_limb(bm, [
        (Vector((0.0, 0.032, -0.130)), neck_r * 1.18, neck_r * 1.06),
        (Vector((0.0, 0.026, -0.050)), neck_r * 0.96, neck_r * 0.92),
        (Vector((0.0, 0.022, 0.032)), neck_r * 0.92, neck_r * 0.90),
    ], sides=18)
    for sx in (-1.0, 1.0):
        add_tapered_limb(bm, [
            (Vector((sx * 0.014, -0.022, -0.105)), 0.014, 0.012),
            (Vector((sx * 0.044, 0.014, 0.025)), 0.015, 0.013),
        ], sides=10)

    # 5. Supraorbital Brow Ridge & Glabella (asymmetric character expression)
    add_ellipsoid_mass(bm, (0.0, -0.074, eye_z + 0.021), (0.018, 0.018, 0.012))
    for sx in (-1.0, 1.0):
        bz = eye_z + 0.021 + sx * brow_asym
        add_tapered_limb(bm, [
            (Vector((sx * 0.010, -0.078, bz)), 0.011, 0.011),
            (Vector((sx * 0.034, -0.074, bz + 0.004)), 0.011, 0.010),
            (Vector((sx * 0.054, -0.058, bz - 0.002)), 0.010, 0.009),
        ], sides=10)

    # 6. Muzzle / Mouth Barrel + Sculpted Upper & Lower Lips
    add_ellipsoid_mass(bm, (0.0, -0.068, mouth_z), (0.034, 0.028, 0.025))
    # Upper lip bow
    add_tapered_limb(bm, [
        (Vector((-mouth_w, -0.080, mouth_z + 0.004)), 0.0055, 0.005),
        (Vector((-mouth_w * 0.35, -0.091, mouth_z + 0.007)), 0.0068, 0.0055),
        (Vector((0.0, -0.092, mouth_z + 0.006)), 0.0062, 0.0052),
        (Vector((mouth_w * 0.35, -0.091, mouth_z + 0.007)), 0.0068, 0.0055),
        (Vector((mouth_w, -0.080, mouth_z + 0.004 + smirk * 0.005)), 0.0055, 0.005),
    ], sides=10)
    # Lower lip fuller roll
    add_tapered_limb(bm, [
        (Vector((-mouth_w * 0.85, -0.081, mouth_z - 0.004)), 0.0055, 0.005),
        (Vector((0.0, -0.092, mouth_z - 0.006)), 0.0080, 0.0065),
        (Vector((mouth_w * 0.85, -0.081, mouth_z - 0.003 + smirk * 0.004)), 0.0055, 0.005),
    ], sides=10)

    # 7. Anatomical Nose (Dorsal Bridge + Aquiline Hump + Tip + Left/Right Alar Wings)
    nz_top = eye_z + 0.014
    nz_tip = eye_z - nose_len + 0.012
    n_y_base = -0.078
    add_tapered_limb(bm, [
        (Vector((0.0, n_y_base + 0.004, nz_top)), 0.008, 0.009),
        (Vector((nose_crook * 0.5, n_y_base - nose_proj * (0.48 + 0.25 * nose_aquiline), (nz_top + nz_tip) * 0.5 + 0.004)), 0.0075, 0.009),
        (Vector((nose_crook, n_y_base - nose_proj, nz_tip)), nose_w * 0.56, 0.0095),
        (Vector((nose_crook * 0.6, n_y_base - nose_proj * 0.35, nz_tip - 0.008)), 0.006, 0.006),
    ], sides=12)
    for sx in (-1.0, 1.0):
        add_ellipsoid_mass(
            bm,
            (nose_crook + sx * nose_w * 0.65, n_y_base - nose_proj * 0.52, nz_tip - 0.003),
            (0.0072, 0.0085, 0.0068),
        )

    # 8. Sculpted Ears
    if ear_scale > 0.1:
        for sx in (-1.0, 1.0):
            add_ellipsoid_mass(
                bm,
                (sx * (hw * 0.96), 0.004, eye_z - 0.014),
                (0.011 * ear_scale, 0.018 * ear_scale, 0.028 * ear_scale),
                rot_deg=(-10.0, sx * 12.0, sx * -10.0),
            )

    # 9. Capone's Slicked-Back Hair Mass at temples/sides/back
    if has_hair:
        add_ellipsoid_mass(bm, (0.0, 0.022, 0.138), (hw * 1.03, hd * 1.04, 0.088), rot_deg=(-10.0, 0.0, 0.0))
        for sx in (-1.0, 1.0):
            # Sideburns / temple taper
            add_tapered_limb(bm, [
                (Vector((sx * hw * 0.94, -0.024, eye_z + 0.020)), 0.012, 0.016),
                (Vector((sx * hw * 0.92, -0.018, eye_z - 0.022)), 0.009, 0.012),
            ], sides=10)

    raw_head = finalize_bmesh_object(name, bm, mat=mat, smooth=True, weld_dist=0.0)
    # Fuse all clay masses cleanly with Voxel Remesh + deeper Smooth so cheeks & jaw flow organically!
    voxel_fuse_smooth_decimate(raw_head, voxel_size=0.0021, smooth_iters=9, target_tris=8200)

    # 10. Sculpt sharp recessed Orbital Cavities, Oral Crease, Nasolabial Folds, Age Furrows & Scars
    me = raw_head.data
    eye_l_pos = Vector((eye_x, -0.072, eye_z + brow_asym * 0.15))
    eye_r_pos = Vector((-eye_x, -0.072, eye_z - brow_asym * 0.15))

    for v in me.vertices:
        p = v.co
        if p.y < -0.015:
            for ec in (eye_l_pos, eye_r_pos):
                dx = p.x - ec.x
                dz = p.z - ec.z
                r_orb = math.sqrt((dx / 0.0175) ** 2 + (dz / 0.0135) ** 2)
                if r_orb < 1.8:
                    orb_push = 0.021 * math.exp(-0.5 * (r_orb ** 2.2))
                    p.y += orb_push

            smirk_z = smirk * 0.004 * smoothstep(0.0, mouth_w, p.x)
            dz_m = p.z - (mouth_z + smirk_z)
            m_env = math.exp(-0.5 * (p.x / (mouth_w * 0.92)) ** 2)
            if m_env > 0.02 and abs(dz_m) < 0.014:
                slit = math.exp(-0.5 * (dz_m / 0.0021) ** 2) * m_env
                lip_up = math.exp(-0.5 * ((dz_m - 0.0050) / 0.0024) ** 2) * m_env
                lip_lo = math.exp(-0.5 * ((dz_m + 0.0052) / 0.0026) ** 2) * m_env
                p.y += 0.0085 * slit - 0.0024 * lip_up - 0.0026 * lip_lo

            # Philtrum dimple below nasal septum
            if abs(p.x) < 0.009 and (mouth_z + 0.006) < p.z < (nz_tip - 0.003):
                phil = gauss2d(p.x, p.z - (mouth_z + 0.014), 0.0036, 0.0055)
                p.y += 0.0024 * phil

            # Mentolabial cleft beneath lower lip
            if abs(p.z - (mouth_z - 0.015)) < 0.015:
                ment = gauss2d(p.x, p.z - (mouth_z - 0.015), 0.022, 0.0045)
                p.y += 0.0052 * ment

            for sx in (-1.0, 1.0):
                # Nostril pits
                nst = gauss2d(p.x - (nose_crook + sx * nose_w * 0.45), p.z - (nz_tip - 0.006), 0.0038, 0.0032)
                p.y += 0.0068 * nst

                # Swept nasolabial folds framing nose wings to outer mouth corners
                nl_t = clamp(((nz_tip - 0.001) - p.z) / max(0.020, (nz_tip - mouth_z + 0.005)), 0.0, 1.0)
                if 0.02 < nl_t < 0.98:
                    nl_x = sx * (nose_w * 0.85 + nl_t * (mouth_w * 1.18 - nose_w * 0.65))
                    nl_dist = abs(p.x - nl_x)
                    if nl_dist < 0.009:
                        nl_strength = (0.0034 if cheek_gaunt > 0.2 else (0.0026 if p.x * smirk >= 0.0 else 0.0018))
                        p.y += nl_strength * math.exp(-0.5 * (nl_dist / 0.0024) ** 2) * math.sin(nl_t * math.pi)

            # Glabella frown vertical "11" creases between brows
            if eye_z + 0.008 < p.z < eye_z + 0.030 and abs(p.x) < 0.014:
                for gx in (-0.0048, 0.0048):
                    p.y += 0.0024 * gauss2d(p.x - gx, p.z - (eye_z + 0.018), 0.0022, 0.0075)

            if cheek_gaunt > 0.2:
                for sx in (-1.0, 1.0):
                    hol = gauss2d(p.x - sx * 0.044, p.z - 0.046, 0.016, 0.016)
                    p.y += 0.0082 * cheek_gaunt * hol
                    # Subtle crow's-feet at outer corners of eyes
                    cf = gauss2d(p.x - sx * (eye_x + 0.018), p.z - (eye_z - 0.002), 0.0055, 0.0024)
                    p.y += 0.0022 * cf
                # Restrained horizontal elder brow/forehead age furrows
                for fz in (eye_z + 0.036, eye_z + 0.045):
                    fur = gauss2d(p.x, p.z - fz, 0.034, 0.0022)
                    p.y += 0.0020 * fur
            elif cheek_jowl > 0.2:
                # Carve crisper zygomatic plane contrast beneath cheekbones for Capone
                for sx in (-1.0, 1.0):
                    sub_zig = gauss2d(p.x - sx * 0.054, p.z - 0.056, 0.015, 0.011)
                    p.y += 0.0036 * sub_zig

            if has_scars and p.x < -0.015:
                for cx, cz, slen in ((-0.040, 0.056, 0.020), (-0.047, 0.050, 0.022), (-0.054, 0.045, 0.017)):
                    ang = math.radians(-42.0)
                    dx_s = p.x - cx
                    dz_s = p.z - cz
                    along = dx_s * math.cos(ang) + dz_s * math.sin(ang)
                    perp = -dx_s * math.sin(ang) + dz_s * math.cos(ang)
                    sc_t = math.exp(-0.5 * (perp / 0.0016) ** 2) * smoothstep(slen, slen * 0.45, abs(along))
                    if sc_t > 0.02:
                        p.y += 0.0032 * sc_t

    me.update()

    # 11. Build Curved Eyeball-Locked Upper & Lower Eyelid Strips + Sculpted Asymmetrical Brow Ridges
    bm_lids = bmesh.new()
    for sx, sq_bias in ((1.0, 0.0), (-1.0, eye_squint * 0.2)):
        ec = eye_l_pos if sx > 0 else eye_r_pos
        sq = clamp(eye_squint + sq_bias, 0.0, 0.70)
        up_pts = []
        lo_pts = []
        brow_pts = []
        for k in range(11):
            t = (k / 10.0) * 2.0 - 1.0
            px = ec.x + t * 0.0145
            arch = math.sqrt(max(0.0, 1.0 - t * t))
            uz = ec.z + 0.0042 * (1.0 - sq * 0.45) + 0.0044 * arch * (1.0 - sq * 0.25)
            uy = ec.y - 0.0096 * arch - 0.0024
            up_pts.append((Vector((px, uy, uz)), 0.0028, 0.0032))

            lz = ec.z - 0.0048 - 0.0030 * arch
            ly = ec.y - 0.0090 * arch - 0.0020
            lo_pts.append((Vector((px, ly, lz)), 0.0024, 0.0026))

            # Sculpted brow hair arch overhanging orbital rim (asymmetrical via brow_asym!)
            bx = ec.x + t * 0.019 * sx
            bt = (t + 1.0) * 0.5  # 0=inner glabella -> 1=outer temple
            b_arch = math.sin(bt * math.pi) * 0.0055 - bt * 0.0035
            bz = eye_z + 0.019 + sx * brow_asym + b_arch
            by = ec.y - 0.0085 * math.sqrt(max(0.15, 1.0 - 0.6 * t * t)) - 0.0032
            b_r = (0.0036 if bt < 0.72 else 0.0022) * (1.0 if bt > 0.08 else 0.85)
            brow_pts.append((Vector((bx, by, bz)), b_r * 0.95, b_r * 1.15))

        add_tapered_limb(bm_lids, up_pts, sides=8)
        add_tapered_limb(bm_lids, lo_pts, sides=8)
        add_tapered_limb(bm_lids, brow_pts, sides=8)

    lids_obj = finalize_bmesh_object(name + "_Eyelids", bm_lids, mat=mat, smooth=True)
    raw_head = join_mesh_objects([raw_head, lids_obj], name)

    # Recalculate clean non-overlapping UV atlas for Head inside [0.02, 0.62] x [0.04, 0.96]
    smart_unwrap_object(raw_head, angle_limit_deg=52.0, margin=0.015)
    remap_uv_rect(raw_head, 0.02, 0.62, 0.04, 0.96)

    # 12. Paint 3D-accurate ZoneMask Vertex Color Attribute (R=warmth/lip, G=shadow/brow/hair/stubble, B=scar)
    me = raw_head.data
    col_attr = me.color_attributes.get("ZoneMask") or me.color_attributes.new(name="ZoneMask", type="BYTE_COLOR", domain="CORNER")
    for poly in me.polygons:
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            p = me.vertices[vi].co
            warm = 0.0
            dark = 0.0
            scar = 0.0
            if p.y < 0.02:
                # Cheek + nose warmth
                warm = max(
                    gauss2d(p.x - 0.044, p.z - 0.062, 0.022, 0.020),
                    gauss2d(p.x + 0.044, p.z - 0.062, 0.022, 0.020),
                    0.75 * gauss2d(p.x, p.z - (nz_tip + 0.004), 0.015, 0.016),
                )
                # Lip tint
                lip_w = gauss2d(p.x, p.z - mouth_z, mouth_w * 0.72, 0.0075)
                warm = max(warm, lip_w * 1.2)

                # Soft eye socket shadow + sculpted dark brows + oral lip crease
                for ec in (eye_l_pos, eye_r_pos):
                    orb_d = gauss2d(p.x - ec.x, p.z - ec.z, 0.014, 0.010)
                    dark = max(dark, orb_d * 0.14)
                lip_seam = gauss2d(p.x, p.z - (mouth_z + smirk * 0.004 * smoothstep(0.0, mouth_w, p.x)), mouth_w * 0.78, 0.0026)
                dark = max(dark, lip_seam * 0.62)
                brow_d = max(
                    gauss2d(p.x - 0.032, p.z - (eye_z + 0.020 + brow_asym), 0.020, 0.0055),
                    gauss2d(p.x + 0.032, p.z - (eye_z + 0.020 - brow_asym), 0.020, 0.0055),
                )
                dark = max(dark, brow_d * 0.92)

                # Lower jaw stubble
                if p.z < mouth_z - 0.006 and p.z > -0.015:
                    stub = smoothstep(0.065, 0.020, abs(p.x)) * smoothstep(mouth_z - 0.006, mouth_z - 0.024, p.z)
                    dark = max(dark, stub * (0.45 if not has_hair else 0.28))

            # Hair on crown/temples/back for Capone (never contaminate scar channel!)
            if has_hair and (p.z > 0.145 or (p.y > 0.010 and p.z > 0.060) or (abs(p.x) > hw * 0.86 and p.z > 0.070)):
                dark = 1.0

            if has_scars and p.x < -0.015 and p.y < -0.03:
                for cx, cz, slen in ((-0.040, 0.056, 0.020), (-0.047, 0.050, 0.022), (-0.054, 0.045, 0.017)):
                    ang = math.radians(-42.0)
                    dx_s = p.x - cx
                    dz_s = p.z - cz
                    along = dx_s * math.cos(ang) + dz_s * math.sin(ang)
                    perp = -dx_s * math.sin(ang) + dz_s * math.cos(ang)
                    sc_t = math.exp(-0.5 * (perp / 0.0022) ** 2) * smoothstep(slen, slen * 0.45, abs(along))
                    scar = max(scar, sc_t)

            col_attr.data[li].color = (clamp(warm, 0.0, 1.0), clamp(dark, 0.0, 1.0), clamp(scar, 0.0, 1.0), 1.0)

    # 13. Add 7 Facial Shape Keys
    raw_head.shape_key_add(name="Basis", from_mix=False)

    def _add_sk(sk_name: str, disp_fn: Callable[[Vector], Vector]) -> None:
        sk = raw_head.shape_key_add(name=sk_name, from_mix=False)
        for idx, v in enumerate(me.vertices):
            sk.data[idx].co = v.co + disp_fn(v.co)

    def _blink_disp(ec: Vector, co: Vector) -> Vector:
        if co.y > -0.04:
            return Vector((0.0, 0.0, 0.0))
        dx = co.x - ec.x
        dz = co.z - ec.z
        up = math.exp(-0.5 * ((dx / 0.0145) ** 2 + ((dz - 0.0055) / 0.0045) ** 2))
        return Vector((0.0, -0.001, -0.0095 * up))

    _add_sk("Blink_L", lambda co: _blink_disp(eye_l_pos, co))
    _add_sk("Blink_R", lambda co: _blink_disp(eye_r_pos, co))
    _add_sk("Brow_Furrow", lambda co: Vector((0.0, -0.002, -0.0048)) * gauss2d(co.x, co.z - (eye_z + 0.022), 0.038, 0.012) if co.y < -0.04 else Vector())
    _add_sk("Brow_Raise", lambda co: Vector((0.0, -0.001, 0.0058)) * gauss2d(co.x, co.z - (eye_z + 0.024), 0.045, 0.014) if co.y < -0.04 else Vector())
    _add_sk("Smirk_Asym", lambda co: Vector((0.002, 0.001, 0.0052)) * gauss2d(co.x - mouth_w * 0.85, co.z - mouth_z, 0.015, 0.014) if co.y < -0.04 else Vector())
    _add_sk("Snarl_Hit", lambda co: Vector((0.0, -0.001, -0.0045)) * gauss2d(co.x, co.z - mouth_z, 0.026, 0.015) if co.y < -0.04 else Vector())
    _add_sk("Jaw_Open", lambda co: Vector((0.0, 0.004, -0.010)) * smoothstep(mouth_z + 0.003, mouth_z - 0.022, co.z) * smoothstep(0.065, 0.02, abs(co.x)) if co.y < 0.0 else Vector())

    landmarks = {
        "eye_l": eye_l_pos,
        "eye_r": eye_r_pos,
        "nose_tip": Vector((nose_crook, n_y_base - nose_proj, nz_tip)),
        "mouth_center": Vector((0.0, -0.088, mouth_z)),
    }
    return raw_head, landmarks


# =============================================================================
# MULTI-PART EXPRESSIVE EYE ASSEMBLY
# =============================================================================

def build_eye_assembly(
    name: str,
    center: Vector,
    radius: float,
    iris_mat: bpy.types.Material,
    parent: Optional[bpy.types.Object] = None,
) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=20, radius=radius)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        for lp in f.loops:
            co = lp.vert.co.normalized()
            u = 0.5 + co.x * 0.46
            v = 0.5 + co.z * 0.46
            if co.y > 0.0:
                u = clamp(0.5 + co.x * 0.12, 0.04, 0.96)
                v = clamp(0.5 + co.z * 0.12, 0.04, 0.96)
            lp[uv_layer].uv = (u, v)
    return finalize_bmesh_object(name, bm, mat=iris_mat, parent=parent, loc=tuple(center), smooth=True)


# =============================================================================
# ARTICULATED ANATOMICAL HAND GENERATOR
# =============================================================================

def build_anatomical_hand(
    name: str,
    side: float,
    mat: bpy.types.Material,
    curl: Tuple[float, float, float, float] = (0.55, 0.65, 0.72, 0.78),
    thumb_curl: float = 0.50,
    hand_scale: float = 1.0,
    gaunt: float = 0.0,
) -> bpy.types.Object:
    bm = bmesh.new()
    sc = hand_scale
    thin = 1.0 - 0.16 * gaunt

    palm_pts = [
        (Vector((0.0, 0.005, 0.00)) * sc, 0.028 * sc, 0.017 * sc),
        (Vector((0.0, -0.022, -0.002)) * sc, 0.036 * sc, 0.015 * sc),
        (Vector((0.0, -0.055, -0.003)) * sc, 0.041 * sc, 0.014 * sc),
        (Vector((0.0, -0.082, -0.005)) * sc, 0.039 * sc, 0.013 * sc),
    ]
    add_tapered_limb(bm, palm_pts, sides=16, cap_start=True, cap_end=True)

    finger_specs = [
        (-side * 0.027, -0.082, 0.074, 0.0088 * thin, curl[0]),
        (-side * 0.009, -0.085, 0.082, 0.0090 * thin, curl[1]),
        (side * 0.010, -0.083, 0.075, 0.0084 * thin, curl[2]),
        (side * 0.028, -0.078, 0.058, 0.0072 * thin, curl[3]),
    ]

    for fx, fy, flen, fr, fcurl in finger_specs:
        p0 = Vector((fx, fy, -0.004)) * sc
        seg_l = flen / 3.0
        a1 = fcurl * 0.72
        a2 = fcurl * 1.48
        a3 = fcurl * 2.08
        d1 = Vector((0.0, -math.cos(a1), -math.sin(a1))) * (seg_l * sc)
        d2 = Vector((0.0, -math.cos(a2), -math.sin(a2))) * (seg_l * 0.92 * sc)
        d3 = Vector((0.0, -math.cos(a3), -math.sin(a3))) * (seg_l * 0.80 * sc)
        p1 = p0 + d1
        p2 = p1 + d2
        p3 = p2 + d3
        pts = [
            (p0, fr * 1.12 * sc, fr * 1.05 * sc),
            ((p0 + p1) * 0.5, fr * 0.92 * sc, fr * 0.88 * sc),
            (p1, fr * 1.02 * sc, fr * 0.96 * sc),
            ((p1 + p2) * 0.5, fr * 0.84 * sc, fr * 0.80 * sc),
            (p2, fr * 0.88 * sc, fr * 0.84 * sc),
            (p3, fr * 0.64 * sc, fr * 0.58 * sc),
        ]
        add_tapered_limb(bm, pts, sides=10, cap_start=True, cap_end=True)

    t0 = Vector((-side * 0.033, -0.026, -0.006)) * sc
    ta1 = thumb_curl * 0.65
    ta2 = thumb_curl * 1.25
    t1 = t0 + Vector((-side * 0.35, -math.cos(ta1) * 0.7, -math.sin(ta1) * 0.6)).normalized() * (0.032 * sc)
    t2 = t1 + Vector((-side * 0.12, -math.cos(ta2) * 0.7, -math.sin(ta2) * 0.7)).normalized() * (0.028 * sc)
    t3 = t2 + Vector((side * 0.08, -math.cos(ta2 + 0.3) * 0.6, -math.sin(ta2 + 0.3) * 0.8)).normalized() * (0.022 * sc)
    tr = 0.0102 * thin * sc
    add_tapered_limb(bm, [
        (t0, tr * 1.25, tr * 1.10),
        (t1, tr * 1.05, tr * 0.98),
        (t2, tr * 0.92, tr * 0.88),
        (t3, tr * 0.72, tr * 0.66),
    ], sides=10, cap_start=True, cap_end=True)

    obj = finalize_bmesh_object(name, bm, mat=mat, smooth=True)
    smart_unwrap_object(obj, angle_limit_deg=55.0, margin=0.02)
    return obj


# =============================================================================
# THICK-WALLED TAILORED GARMENT & DRAPERY HELPERS
# =============================================================================

def build_thick_draped_shell(
    name: str,
    profile_fn: Callable[[float, float], Vector],
    n_u: int,
    n_v: int,
    thickness: float,
    mat: bpy.types.Material,
    u_closed: bool = True,
    smooth: bool = True,
) -> bpy.types.Object:
    bm = bmesh.new()
    grid: List[List[bmesh.types.BMVert]] = []
    for j in range(n_v):
        v = j / (n_v - 1)
        row: List[bmesh.types.BMVert] = []
        for i in range(n_u):
            u = i / n_u if u_closed else i / (n_u - 1)
            row.append(bm.verts.new(profile_fn(u, v)))
        grid.append(row)

    uv_layer = bm.loops.layers.uv.verify()
    u_max = n_u if u_closed else (n_u - 1)
    for j in range(n_v - 1):
        v0 = j / (n_v - 1)
        v1 = (j + 1) / (n_v - 1)
        for i in range(u_max):
            i_next = (i + 1) % n_u if u_closed else (i + 1)
            f = bm.faces.new((grid[j][i], grid[j][i_next], grid[j + 1][i_next], grid[j + 1][i]))
            u0 = i / u_max
            u1 = (i + 1) / u_max
            f.loops[0][uv_layer].uv = (u0, v0)
            f.loops[1][uv_layer].uv = (u1, v0)
            f.loops[2][uv_layer].uv = (u1, v1)
            f.loops[3][uv_layer].uv = (u0, v1)

    obj = finalize_bmesh_object(
        name,
        bm,
        mat=mat,
        smooth=smooth,
        weld_dist=1e-5,
        ensure_outward_center=Vector((0.0, 0.0, 0.20)) if u_closed else None,
    )
    if thickness > 1e-4:
        mod = obj.modifiers.new("ThickCloth", "SOLIDIFY")
        mod.thickness = thickness
        mod.offset = -1.0
        mod.use_rim = True
        mod.use_even_offset = True
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.select_set(False)
    return obj


# =============================================================================
# CYCLES BAKING PIPELINE (AO + TANGENT NORMAL + ZONE MASK)
# =============================================================================

def bake_maps_cycles(
    objs: List[bpy.types.Object],
    out_dir: pathlib.Path,
    prefix: str,
    res: int = 1024,
    ao_samples: int = 32,
    bake_zone_attr: Optional[str] = None,
) -> Dict[str, pathlib.Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    scene = enable_cycles(bpy.context.scene, samples=ao_samples)
    scene.render.bake.use_selected_to_active = False
    scene.render.bake.margin = 6
    scene.render.bake.use_clear = True

    ao_path = out_dir / f"{prefix}_baked_ao.png"
    nrm_path = out_dir / f"{prefix}_baked_normal.png"
    zone_path = out_dir / f"{prefix}_baked_zone.png"

    ao_img = bpy.data.images.new(f"{prefix}_AO", width=res, height=res, alpha=False)
    nrm_img = bpy.data.images.new(f"{prefix}_NRM", width=res, height=res, alpha=False)
    nrm_img.colorspace_settings.name = "Non-Color"

    temp_nodes: List[Tuple[bpy.types.NodeTree, bpy.types.Node]] = []
    seen_mats = set()
    for o in objs:
        for m in o.data.materials:
            if m and m.name not in seen_mats:
                seen_mats.add(m.name)
                m.use_nodes = True
                nt = m.node_tree
                tex = nt.nodes.new("ShaderNodeTexImage")
                tex.name = "__BAKE_TARGET__"
                nt.nodes.active = tex
                temp_nodes.append((nt, tex))

    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]

    for _, tex in temp_nodes:
        tex.image = ao_img
    bpy.ops.object.bake(type="AO")
    ao_img.filepath_raw = str(ao_path)
    ao_img.file_format = "PNG"
    ao_img.save()

    for _, tex in temp_nodes:
        tex.image = nrm_img
    scene.render.bake.normal_space = "TANGENT"
    bpy.ops.object.bake(type="NORMAL")
    nrm_img.filepath_raw = str(nrm_path)
    nrm_img.file_format = "PNG"
    nrm_img.save()

    res_dict = {"ao": ao_path, "normal": nrm_path}

    if bake_zone_attr:
        zone_img = bpy.data.images.new(f"{prefix}_ZONE", width=res, height=res, alpha=False)
        for _, tex in temp_nodes:
            tex.image = zone_img
        # Temporarily wire Attribute(bake_zone_attr) -> Principled Emission (Strength=1.0)
        saved_links = []
        for o in objs:
            for m in o.data.materials:
                if not m:
                    continue
                nt = m.node_tree
                bsdf = get_principled_bsdf(m)
                out_node = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
                attr_n = nt.nodes.new("ShaderNodeAttribute")
                attr_n.attribute_name = bake_zone_attr
                em_n = nt.nodes.new("ShaderNodeEmission")
                em_n.inputs["Strength"].default_value = 1.0
                nt.links.new(attr_n.outputs["Color"], em_n.inputs["Color"])
                old_link = out_node.inputs["Surface"].links[0].from_socket if out_node.inputs["Surface"].links else None
                nt.links.new(em_n.outputs["Emission"], out_node.inputs["Surface"])
                saved_links.append((nt, out_node, old_link, attr_n, em_n))
        bpy.ops.object.bake(type="EMIT")
        zone_img.filepath_raw = str(zone_path)
        zone_img.file_format = "PNG"
        zone_img.save()
        for nt, out_node, old_link, attr_n, em_n in saved_links:
            if old_link:
                nt.links.new(old_link, out_node.inputs["Surface"])
            nt.nodes.remove(attr_n)
            nt.nodes.remove(em_n)
        res_dict["zone"] = zone_path

    for nt, tex in temp_nodes:
        nt.nodes.remove(tex)
    bpy.ops.object.select_all(action="DESELECT")
    return res_dict


# =============================================================================
# ARMATURE RIGGING & SKINNING HELPERS
# =============================================================================

def create_bust_armature(
    name: str,
    bone_defs: List[Tuple[str, Optional[str], Tuple[float, float, float], Tuple[float, float, float]]],
) -> bpy.types.Object:
    arm_data = bpy.data.armatures.new(name + "_Armature")
    arm_obj = bpy.data.objects.new(name, arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    bones_map: Dict[str, bpy.types.EditBone] = {}
    for b_name, parent_name, h_xyz, t_xyz in bone_defs:
        eb = arm_data.edit_bones.new(b_name)
        eb.head = Vector(h_xyz)
        eb.tail = Vector(t_xyz)
        if parent_name and parent_name in bones_map:
            eb.parent = bones_map[parent_name]
            eb.use_connect = False
        bones_map[b_name] = eb

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def bind_rigid_bone(obj: bpy.types.Object, arm_obj: bpy.types.Object, bone_name: str) -> None:
    vg = obj.vertex_groups.get(bone_name) or obj.vertex_groups.new(name=bone_name)
    all_idx = [v.index for v in obj.data.vertices]
    if all_idx:
        vg.add(all_idx, 1.0, "REPLACE")
    obj.parent = arm_obj
    mod = obj.modifiers.get("Armature") or obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj


def bind_smooth_weights(
    obj: bpy.types.Object,
    arm_obj: bpy.types.Object,
    weight_fn: Callable[[Vector], Dict[str, float]],
) -> None:
    w_mat = obj.matrix_world
    vgs: Dict[str, bpy.types.VertexGroup] = {}
    for idx, v in enumerate(obj.data.vertices):
        w_pos = w_mat @ v.co
        w_dict = weight_fn(w_pos)
        tot = sum(max(0.0, val) for val in w_dict.values())
        if tot < 1e-6:
            continue
        for b_name, val in w_dict.items():
            if val <= 1e-4:
                continue
            if b_name not in vgs:
                vgs[b_name] = obj.vertex_groups.get(b_name) or obj.vertex_groups.new(name=b_name)
            vgs[b_name].add([idx], val / tot, "REPLACE")
    obj.parent = arm_obj
    mod = obj.modifiers.get("Armature") or obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm_obj
