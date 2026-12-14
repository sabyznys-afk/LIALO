import bpy
import bmesh
import math
import os
import shutil
import random
from mathutils import Vector

# ==============================================================================
# LIALO — VIDEO 02: "SPOTLIGHT 3D CINEMATIC" ("ONE CARD. FIVE BOSSES.")
# Original Blender 5.3 3D Production Script — V2 Refined Theatrical Master
# - 100% Authentic LIALO Assets (Zero AI-generated footage)
# - 1080x1920 (9:16), 30 FPS, 540 frames (18.0s)
# - Pitch-black negative space + silky translucent overhead spotlight cones
# - Self-contained editable .blend file with packed textures & clean hierarchy
# ==============================================================================

PROD_DIR = r"D:\LIALO_PROMO_PRODUCTION\02_video02_spotlight"
BLEND_DIR = os.path.join(PROD_DIR, "blender")
TEX_DIR = os.path.join(BLEND_DIR, "textures")
RENDER_DIR = os.path.join(PROD_DIR, "renders")
PREVIEW_DIR = os.path.join(PROD_DIR, "preview_frames")
BLEND_PATH = os.path.join(BLEND_DIR, "02_lialo_spotlight_cinematic.blend")

LIALO_ASSETS = r"D:\downpour-godot\assets"
FONT_PATH = os.path.join(LIALO_ASSETS, "fonts", "LialoDisplay.ttf")

os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(RENDER_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

ASSET_SOURCES = {
    "card_front": os.path.join(LIALO_ASSETS, "cards", "CERVEN_7.png"),
    "card_back": os.path.join(LIALO_ASSETS, "table", "card_back.png"),
    "logo": os.path.join(LIALO_ASSETS, "lobby", "title_lialo.png"),
    "boss_1_body": os.path.join(LIALO_ASSETS, "characters", "25d", "antika_ramesses_body.png"),
    "boss_1_glow": os.path.join(LIALO_ASSETS, "characters", "25d", "antika_ramesses_glow.png"),
    "boss_2_body": os.path.join(LIALO_ASSETS, "characters", "25d", "rim_caesar_body.png"),
    "boss_2_glow": os.path.join(LIALO_ASSETS, "characters", "25d", "rim_caesar_glow.png"),
    "boss_3_body": os.path.join(LIALO_ASSETS, "characters", "25d", "stredovek_karel_body.png"),
    "boss_3_glow": os.path.join(LIALO_ASSETS, "characters", "25d", "stredovek_karel_glow.png"),
    "boss_4_body": os.path.join(LIALO_ASSETS, "characters", "25d", "objavy_anne_bonny_body.png"),
    "boss_4_glow": os.path.join(LIALO_ASSETS, "characters", "25d", "objavy_anne_bonny_glow.png"),
    "boss_5_body": os.path.join(LIALO_ASSETS, "characters", "25d", "prohibicia_capone_body.png"),
    "boss_5_glow": os.path.join(LIALO_ASSETS, "characters", "25d", "prohibicia_capone_glow.png"),
}

LOCAL_TEX = {}
for key, src in ASSET_SOURCES.items():
    assert os.path.exists(src), f"Missing authentic LIALO asset: {src}"
    dst = os.path.join(TEX_DIR, os.path.basename(src))
    if not os.path.exists(dst):
        shutil.copy2(src, dst)
    LOCAL_TEX[key] = dst

LOCAL_FONT = os.path.join(TEX_DIR, "LialoDisplay.ttf")
if not os.path.exists(LOCAL_FONT):
    shutil.copy2(FONT_PATH, LOCAL_FONT)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 1080
    scene.render.resolution_y = 1920
    scene.render.resolution_percentage = 100
    scene.render.fps = 30
    scene.frame_start = 1
    scene.frame_end = 540
    scene.frame_current = 1

    eevee = scene.eevee
    if hasattr(eevee, 'taa_render_samples'):
        eevee.taa_render_samples = 48
    if hasattr(eevee, 'use_raytracing'):
        eevee.use_raytracing = True
    if hasattr(eevee, 'use_shadows'):
        eevee.use_shadows = True
    if hasattr(eevee, 'shadow_pool_size'):
        try:
            eevee.shadow_pool_size = '512'
        except Exception:
            pass

    scene.view_settings.view_transform = 'AgX'
    try:
        scene.view_settings.look = 'AgX - High Contrast'
    except Exception:
        try:
            scene.view_settings.look = 'AgX - Punchy'
        except Exception:
            pass
    scene.view_settings.exposure = 0.05

    # Pure pitch-black theater void
    world = bpy.data.worlds.new("LialoVoidWorld")
    scene.world = world
    nt = world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (0.0, 0.0, 0.0, 1.0)
    bg.inputs["Strength"].default_value = 0.0
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])

    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGB'
    return scene


def get_or_create_collection(name):
    if name in bpy.data.collections:
        return bpy.data.collections[name]
    col = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    return col


def link_to_col(obj, col):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)


def load_image(path):
    img = bpy.data.images.load(path, check_existing=True)
    img.colorspace_settings.name = 'sRGB'
    return img


def make_obsidian_floor(col):
    bpy.ops.mesh.primitive_plane_add(size=50.0, location=(0.0, 1.0, 0.0))
    floor = bpy.context.active_object
    floor.name = "Stage_Obsidian_Floor"
    link_to_col(floor, col)

    mat = bpy.data.materials.new("Mat_Obsidian_Stage")
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.008, 0.007, 0.008, 1.0)
    bsdf.inputs["Metallic"].default_value = 0.14
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.72

    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 38.0
    noise.inputs["Detail"].default_value = 6.0
    noise.inputs["Roughness"].default_value = 0.65
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.35
    ramp.color_ramp.elements[0].color = (0.08, 0.08, 0.08, 1.0)
    ramp.color_ramp.elements[1].position = 0.75
    ramp.color_ramp.elements[1].color = (0.20, 0.20, 0.20, 1.0)
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.03

    nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Roughness"])
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    floor.data.materials.append(mat)
    return floor


def make_volumetric_beam(name, top_pos, bottom_pos, top_radius, bottom_radius, color_rgb, col):
    """Silky, gossamer-thin theatrical overhead volumetric cone (Ref 1 inspired):
    pure pitch-black edges, crisp top fixture glow, zero murky wash."""
    height = (Vector(top_pos) - Vector(bottom_pos)).length
    mid = (Vector(top_pos) + Vector(bottom_pos)) * 0.5

    bpy.ops.mesh.primitive_cone_add(
        vertices=72,
        radius1=bottom_radius,
        radius2=top_radius,
        depth=height,
        end_fill_type='NOTHING',
        location=mid,
    )
    cone = bpy.context.active_object
    cone.name = name
    direction = (Vector(top_pos) - Vector(bottom_pos)).normalized()
    cone.rotation_euler = direction.to_track_quat('Z', 'Y').to_euler()
    cone.visible_shadow = False
    if hasattr(cone, 'visible_diffuse'):
        cone.visible_diffuse = False
    if hasattr(cone, 'visible_glossy'):
        cone.visible_glossy = False
    link_to_col(cone, col)

    mat = bpy.data.materials.new(f"Mat_{name}")
    if hasattr(mat, 'surface_render_method'):
        mat.surface_render_method = 'BLENDED'

    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    add_sh = nt.nodes.new("ShaderNodeAddShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    emis = nt.nodes.new("ShaderNodeEmission")
    emis.inputs["Color"].default_value = (color_rgb[0], color_rgb[1], color_rgb[2], 1.0)

    # Steep edge fade (facing^4.2) so cone dissolves seamlessly into pure pitch-black void!
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.5
    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = 'SUBTRACT'
    inv.inputs[0].default_value = 1.0
    pow_edge = nt.nodes.new("ShaderNodeMath")
    pow_edge.operation = 'POWER'
    pow_edge.inputs[1].default_value = 4.2

    # Subtle vertical falloff: radiant at overhead fixture, fading softly toward stage floor
    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    v_ramp = nt.nodes.new("ShaderNodeValToRGB")
    v_ramp.color_ramp.elements[0].position = 0.0
    v_ramp.color_ramp.elements[0].color = (0.04, 0.04, 0.04, 1.0)
    e_mid = v_ramp.color_ramp.elements.new(0.45)
    e_mid.color = (0.28, 0.28, 0.28, 1.0)
    v_ramp.color_ramp.elements[2].position = 1.0
    v_ramp.color_ramp.elements[2].color = (1.0, 1.0, 1.0, 1.0)

    mul1 = nt.nodes.new("ShaderNodeMath")
    mul1.operation = 'MULTIPLY'
    mul_strength = nt.nodes.new("ShaderNodeMath")
    mul_strength.operation = 'MULTIPLY'
    mul_strength.name = "BeamIntensity"
    mul_strength.inputs[1].default_value = 0.0

    nt.links.new(lw.outputs["Facing"], inv.inputs[1])
    nt.links.new(inv.outputs["Value"], pow_edge.inputs[0])
    nt.links.new(tex_coord.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], v_ramp.inputs["Fac"])
    nt.links.new(pow_edge.outputs["Value"], mul1.inputs[0])
    nt.links.new(v_ramp.outputs["Color"], mul1.inputs[1])
    nt.links.new(mul1.outputs["Value"], mul_strength.inputs[0])
    nt.links.new(mul_strength.outputs["Value"], emis.inputs["Strength"])

    nt.links.new(transp.outputs["BSDF"], add_sh.inputs[0])
    nt.links.new(emis.outputs["Emission"], add_sh.inputs[1])
    nt.links.new(add_sh.outputs["Shader"], out.inputs["Surface"])
    cone.data.materials.append(mat)
    return cone, mul_strength.inputs[1]


def make_spotlight_rig(name, x, y, target_z, light_rgb, beam_rgb, col, height=5.8, spot_deg=20.0, top_r=0.08, bot_r=0.72, cast_shadow=True):
    light_data = bpy.data.lights.new(name=f"Light_{name}", type='SPOT')
    light_data.color = light_rgb
    light_data.energy = 0.0
    light_data.spot_size = math.radians(spot_deg)
    light_data.spot_blend = 0.55
    light_data.shadow_soft_size = 0.18
    light_data.use_shadow = cast_shadow
    light_obj = bpy.data.objects.new(name=f"Spot_{name}", object_data=light_data)
    light_obj.location = (x, y - 0.55, height)
    direction = (Vector((x, y, target_z)) - light_obj.location).normalized()
    light_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    link_to_col(light_obj, col)

    # Soft shadowless key-fill (no shadow buffer cost!)
    rim_data = bpy.data.lights.new(name=f"Fill_{name}", type='AREA')
    rim_data.color = light_rgb
    rim_data.energy = 0.0
    rim_data.size = 0.75
    rim_data.use_shadow = False
    rim_obj = bpy.data.objects.new(name=f"Fill_{name}", object_data=rim_data)
    rim_obj.location = (x, y - 1.15, target_z + 0.35)
    rim_dir = (Vector((x, y, target_z)) - rim_obj.location).normalized()
    rim_obj.rotation_euler = rim_dir.to_track_quat('-Z', 'Y').to_euler()
    link_to_col(rim_obj, col)

    cone, beam_input = make_volumetric_beam(
        f"Beam_{name}",
        top_pos=(x, y - 0.08, height),
        bottom_pos=(x, y, 0.01),
        top_radius=top_r,
        bottom_radius=bot_r,
        color_rgb=beam_rgb,
        col=col,
    )
    return {"spot": light_data, "rim": rim_data, "beam_in": beam_input, "spot_obj": light_obj, "cone": cone}


def key_spotlight(rig, frame, spot_energy, beam_val, rim_energy=0.0):
    rig["spot"].energy = spot_energy
    rig["spot"].keyframe_insert(data_path="energy", frame=frame)
    rig["beam_in"].default_value = beam_val
    rig["beam_in"].keyframe_insert(data_path="default_value", frame=frame)
    rig["rim"].energy = rim_energy
    rig["rim"].keyframe_insert(data_path="energy", frame=frame)


def make_hero_3d_card(col):
    w, h, t = 0.56, 0.84, 0.008
    mesh = bpy.data.meshes.new("LialoCard3D_Mesh")
    obj = bpy.data.objects.new("Hero_Lialo_Card_3D", mesh)
    link_to_col(obj, col)

    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= w
        v.co.y *= t
        v.co.z *= h
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.0028, segments=3, affect='EDGES')

    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        ny = f.normal.y
        if ny < -0.92:
            f.material_index = 1
            for loop in f.loops:
                loop[uv_layer].uv = ((loop.vert.co.x / w) + 0.5, (loop.vert.co.z / h) + 0.5)
        elif ny > 0.92:
            f.material_index = 2
            for loop in f.loops:
                loop[uv_layer].uv = ((-loop.vert.co.x / w) + 0.5, (loop.vert.co.z / h) + 0.5)
        else:
            f.material_index = 0
            for loop in f.loops:
                loop[uv_layer].uv = (0.5, 0.5)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True

    mat_gold = bpy.data.materials.new("Mat_Card_Gold_Edge")
    bsdf_g = mat_gold.node_tree.nodes.get("Principled BSDF")
    bsdf_g.inputs["Base Color"].default_value = (0.92, 0.70, 0.28, 1.0)
    bsdf_g.inputs["Metallic"].default_value = 0.96
    bsdf_g.inputs["Roughness"].default_value = 0.20

    def make_card_face_mat(name, img_path, rough=0.46, metal=0.08, coat=0.10, emis_str=0.14):
        mat = bpy.data.materials.new(name)
        nt = mat.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = load_image(img_path)
        tex.extension = 'CLIP'
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.06
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        if "Coat Weight" in bsdf.inputs:
            bsdf.inputs["Coat Weight"].default_value = coat
            bsdf.inputs["Coat Roughness"].default_value = 0.28
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emis_str
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        nt.links.new(tex.outputs["Color"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
        nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
        return mat

    mat_front = make_card_face_mat("Mat_Card_Cerven7", LOCAL_TEX["card_front"], rough=0.48, metal=0.06, coat=0.08, emis_str=0.16)
    mat_back = make_card_face_mat("Mat_Card_Back_Brass", LOCAL_TEX["card_back"], rough=0.34, metal=0.32, coat=0.18, emis_str=0.18)

    obj.data.materials.append(mat_gold)
    obj.data.materials.append(mat_front)
    obj.data.materials.append(mat_back)
    return obj


def make_shockwave_ring(col):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.42,
        minor_radius=0.006,
        major_segments=72,
        minor_segments=12,
        location=(0.0, 0.0, 0.012),
    )
    ring = bpy.context.active_object
    ring.name = "Stage_Gold_Shockwave_Ring"
    link_to_col(ring, col)

    mat = bpy.data.materials.new("Mat_Gold_Shockwave")
    if hasattr(mat, 'surface_render_method'):
        mat.surface_render_method = 'BLENDED'
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    add_sh = nt.nodes.new("ShaderNodeAddShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    emis = nt.nodes.new("ShaderNodeEmission")
    emis.inputs["Color"].default_value = (1.0, 0.78, 0.30, 1.0)
    emis.inputs["Strength"].default_value = 0.0
    nt.links.new(transp.outputs["BSDF"], add_sh.inputs[0])
    nt.links.new(emis.outputs["Emission"], add_sh.inputs[1])
    nt.links.new(add_sh.outputs["Shader"], out.inputs["Surface"])
    ring.data.materials.append(mat)
    return ring, emis.inputs["Strength"]


def make_boss_monolith(idx, name, body_path, glow_path, x, y, podium_h, rim_rgb, col):
    # Sleek obsidian stage podium (subtle stepped heights like Ref 1 podiums!)
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.40, depth=podium_h, location=(x, y, podium_h * 0.5))
    pod = bpy.context.active_object
    pod.name = f"Podium_{idx}_{name}"
    link_to_col(pod, col)
    mat_pod = bpy.data.materials.new(f"Mat_Podium_{idx}")
    bsdf_p = mat_pod.node_tree.nodes.get("Principled BSDF")
    bsdf_p.inputs["Base Color"].default_value = (0.015, 0.013, 0.014, 1.0)
    bsdf_p.inputs["Metallic"].default_value = 0.30
    bsdf_p.inputs["Roughness"].default_value = 0.24
    pod.data.materials.append(mat_pod)

    # Boss cutout dimensions (3:4 aspect ratio, scaled cleanly to fit 5-wide inside 9:16!)
    pw, ph = 0.96, 1.28
    cz = podium_h + ph * 0.5 - 0.03

    def create_card_plane(obj_name, y_off, mat, sx=pw, sy=ph):
        bpy.ops.mesh.primitive_plane_add(size=1.0, location=(x, y + y_off, cz))
        pl = bpy.context.active_object
        pl.name = obj_name
        pl.scale = (sx, sy, 1.0)
        pl.rotation_euler = (math.radians(90.0), 0.0, 0.0)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        pl.data.materials.append(mat)
        link_to_col(pl, col)
        return pl

    # 1. Main authentic woodcut body plane
    mat_body = bpy.data.materials.new(f"Mat_BossBody_{idx}")
    if hasattr(mat_body, 'surface_render_method'):
        mat_body.surface_render_method = 'DITHERED'
    nt = mat_body.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = load_image(body_path)
    tex.extension = 'CLIP'
    bsdf.inputs["Roughness"].default_value = 0.62
    bsdf.inputs["Metallic"].default_value = 0.05

    emis_val = nt.nodes.new("ShaderNodeValue")
    emis_val.name = "BodyRevealGlow"
    emis_val.outputs[0].default_value = 0.0

    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
    if "Emission Color" in bsdf.inputs:
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
        nt.links.new(emis_val.outputs[0], bsdf.inputs["Emission Strength"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    body_plane = create_card_plane(f"BossBody_{idx}_{name}", 0.0, mat_body)

    # 2. Forward Emissive Glow Layer (scarab / signet ring / crown / ruby / lapel rose)
    mat_glow = bpy.data.materials.new(f"Mat_BossGlow_{idx}")
    if hasattr(mat_glow, 'surface_render_method'):
        mat_glow.surface_render_method = 'BLENDED'
    ntg = mat_glow.node_tree
    ntg.nodes.clear()
    out_g = ntg.nodes.new("ShaderNodeOutputMaterial")
    add_g = ntg.nodes.new("ShaderNodeAddShader")
    tr_g = ntg.nodes.new("ShaderNodeBsdfTransparent")
    em_g = ntg.nodes.new("ShaderNodeEmission")
    tex_g = ntg.nodes.new("ShaderNodeTexImage")
    tex_g.image = load_image(glow_path)
    tex_g.extension = 'CLIP'
    glow_str = ntg.nodes.new("ShaderNodeMath")
    glow_str.operation = 'MULTIPLY'
    glow_str.inputs[1].default_value = 0.0
    ntg.links.new(tex_g.outputs["Color"], em_g.inputs["Color"])
    ntg.links.new(tex_g.outputs["Alpha"], glow_str.inputs[0])
    ntg.links.new(glow_str.outputs["Value"], em_g.inputs["Strength"])
    ntg.links.new(tr_g.outputs["BSDF"], add_g.inputs[0])
    ntg.links.new(em_g.outputs["Emission"], add_g.inputs[1])
    ntg.links.new(add_g.outputs["Shader"], out_g.inputs["Surface"])
    glow_plane = create_card_plane(f"BossGlow_{idx}_{name}", -0.018, mat_glow)
    glow_plane.visible_shadow = False

    # 3. Crisp Backlit Silhouette Rim Outline behind boss (Ref 1 glowing edge energy!)
    mat_rim = bpy.data.materials.new(f"Mat_BossRim_{idx}")
    if hasattr(mat_rim, 'surface_render_method'):
        mat_rim.surface_render_method = 'BLENDED'
    ntr = mat_rim.node_tree
    ntr.nodes.clear()
    out_r = ntr.nodes.new("ShaderNodeOutputMaterial")
    add_r = ntr.nodes.new("ShaderNodeAddShader")
    tr_r = ntr.nodes.new("ShaderNodeBsdfTransparent")
    em_r = ntr.nodes.new("ShaderNodeEmission")
    em_r.inputs["Color"].default_value = (rim_rgb[0], rim_rgb[1], rim_rgb[2], 1.0)
    tex_r = ntr.nodes.new("ShaderNodeTexImage")
    tex_r.image = load_image(body_path)
    tex_r.extension = 'CLIP'
    rim_str = ntr.nodes.new("ShaderNodeMath")
    rim_str.operation = 'MULTIPLY'
    rim_str.inputs[1].default_value = 0.0
    ntr.links.new(tex_r.outputs["Alpha"], rim_str.inputs[0])
    ntr.links.new(rim_str.outputs["Value"], em_r.inputs["Strength"])
    ntr.links.new(tr_r.outputs["BSDF"], add_r.inputs[0])
    ntr.links.new(em_r.outputs["Emission"], add_r.inputs[1])
    ntr.links.new(add_r.outputs["Shader"], out_r.inputs["Surface"])
    rim_plane = create_card_plane(f"BossSilhouetteRim_{idx}_{name}", 0.025, mat_rim, sx=pw * 1.028, sy=ph * 1.022)
    rim_plane.visible_shadow = False

    return {
        "name": name,
        "pos": (x, y, cz),
        "podium_h": podium_h,
        "body": body_plane,
        "glow": glow_plane,
        "rim": rim_plane,
        "body_glow_out": emis_val.outputs[0],
        "glow_in": glow_str.inputs[1],
        "rim_in": rim_str.inputs[1],
    }


def make_3d_text(name, body_text, loc, size, color_rgb, col, font_obj, align='CENTER'):
    bpy.ops.object.text_add(location=loc, rotation=(math.radians(90.0), 0.0, 0.0))
    txt = bpy.context.active_object
    txt.name = name
    txt.data.body = body_text
    txt.data.size = size
    txt.data.font = font_obj
    txt.data.align_x = align
    txt.data.align_y = 'CENTER'
    txt.data.extrude = 0.003
    txt.data.space_character = 1.14
    txt.visible_shadow = False
    link_to_col(txt, col)

    mat = bpy.data.materials.new(f"Mat_{name}")
    if hasattr(mat, 'surface_render_method'):
        mat.surface_render_method = 'BLENDED'
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (color_rgb[0], color_rgb[1], color_rgb[2], 1.0)
    em.inputs["Strength"].default_value = 1.85
    mix.inputs["Fac"].default_value = 0.0
    nt.links.new(tr.outputs["BSDF"], mix.inputs[1])
    nt.links.new(em.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    txt.data.materials.append(mat)
    return txt, mix.inputs["Fac"]


def make_logo_plane(col):
    img = load_image(LOCAL_TEX["logo"])
    aspect = img.size[0] / max(1, img.size[1])
    lw = 1.44  # Crisp mobile-safe framing with ~11% left/right margin
    lh = lw / aspect
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0.0, -5.8, 1.54))
    logo = bpy.context.active_object
    logo.name = "Hero_Lialo_Logo_3D"
    logo.scale = (lw, lh, 1.0)
    logo.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    logo.visible_shadow = False
    link_to_col(logo, col)

    mat = bpy.data.materials.new("Mat_Lialo_Logo_3D")
    if hasattr(mat, 'surface_render_method'):
        mat.surface_render_method = 'BLENDED'
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.extension = 'CLIP'
    bsdf.inputs["Roughness"].default_value = 0.56
    bsdf.inputs["Metallic"].default_value = 0.12
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25

    alpha_mul = nt.nodes.new("ShaderNodeMath")
    alpha_mul.operation = 'MULTIPLY'
    alpha_mul.inputs[1].default_value = 0.0

    emis_val = nt.nodes.new("ShaderNodeValue")
    emis_val.outputs[0].default_value = 0.95

    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if "Emission Color" in bsdf.inputs:
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
        nt.links.new(emis_val.outputs[0], bsdf.inputs["Emission Strength"])
    nt.links.new(tex.outputs["Alpha"], alpha_mul.inputs[0])
    nt.links.new(alpha_mul.outputs["Value"], bsdf.inputs["Alpha"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    logo.data.materials.append(mat)
    return logo, alpha_mul.inputs[1]


def make_dust_motes(col):
    random.seed(42)
    motes_mat = bpy.data.materials.new("Mat_DustMotes")
    nt = motes_mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (1.0, 0.88, 0.60, 1.0)
    em.inputs["Strength"].default_value = 2.4
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])

    mesh = bpy.data.meshes.new("DustMotes_Mesh")
    obj = bpy.data.objects.new("Atmosphere_DustMotes", mesh)
    link_to_col(obj, col)
    bm = bmesh.new()
    for _ in range(70):
        px = random.uniform(-2.6, 2.6)
        py = random.uniform(-6.8, 4.4)
        pz = random.uniform(0.20, 3.2)
        r = random.uniform(0.0025, 0.0055)
        ret = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
        for v in ret["verts"]:
            v.co += Vector((px, py, pz))
    bm.to_mesh(mesh)
    bm.free()
    obj.data.materials.append(motes_mat)
    obj.visible_shadow = False

    obj.location = (0.0, 0.0, 0.0)
    obj.keyframe_insert(data_path="location", frame=1)
    obj.location = (0.12, 0.0, 0.48)
    obj.keyframe_insert(data_path="location", frame=540)
    return obj


def set_constant_cuts(anim_targets, cut_frames):
    for obj_anim in anim_targets:
        if obj_anim.animation_data and obj_anim.animation_data.action:
            action = obj_anim.animation_data.action
            fcurves = []
            if hasattr(action, 'fcurves'):
                fcurves = list(action.fcurves)
            elif hasattr(action, 'layers'):
                for layer in action.layers:
                    for strip in layer.strips:
                        for cbag in strip.channelbags:
                            fcurves.extend(cbag.fcurves)
            for fc in fcurves:
                for kp in fc.keyframe_points:
                    if int(round(kp.co.x)) in cut_frames:
                        kp.interpolation = 'CONSTANT'


def build_scene():
    scene = reset_scene()
    col_stage = get_or_create_collection("01_Stage_And_Lights")
    col_card = get_or_create_collection("02_Hero_Card_3D")
    col_bosses = get_or_create_collection("03_Five_Bosses")
    col_cam = get_or_create_collection("04_Camera_And_Titles")

    font_obj = bpy.data.fonts.load(LOCAL_FONT)

    make_obsidian_floor(col_stage)
    make_dust_motes(col_stage)

    card = make_hero_3d_card(col_card)
    ring, ring_str = make_shockwave_ring(col_card)

    # Center Card Hero Spotlight (crisp narrow silver-gold cone through pure black!)
    spot_card = make_spotlight_rig(
        "CardHero", x=0.0, y=0.0, target_z=1.25,
        light_rgb=(1.0, 0.90, 0.72), beam_rgb=(1.0, 0.93, 0.80),
        col=col_stage, height=5.8, spot_deg=18.0, top_r=0.08, bot_r=0.72, cast_shadow=True
    )

    # Tight theatrical crescent stage so ALL 5 Bosses + 5 Cones fit cleanly inside 9:16 vertical!
    boss_specs = [
        (1, "Ramesses",  LOCAL_TEX["boss_1_body"], LOCAL_TEX["boss_1_glow"], -1.56, 3.65, 0.14, (1.00, 0.82, 0.36), (1.00, 0.90, 0.68), "I  •  RAMESSES"),
        (2, "Caesar",    LOCAL_TEX["boss_2_body"], LOCAL_TEX["boss_2_glow"], -0.78, 3.85, 0.22, (0.98, 0.36, 0.26), (1.00, 0.78, 0.72), "II  •  CAESAR"),
        (3, "CharlesIV", LOCAL_TEX["boss_3_body"], LOCAL_TEX["boss_3_glow"],  0.00, 4.00, 0.32, (1.00, 0.80, 0.32), (1.00, 0.92, 0.70), "III  •  CHARLES IV"),
        (4, "AnneBonny", LOCAL_TEX["boss_4_body"], LOCAL_TEX["boss_4_glow"],  0.78, 3.85, 0.22, (0.96, 0.38, 0.34), (0.92, 0.86, 0.94), "IV  •  ANNE BONNY"),
        (5, "AlCapone",  LOCAL_TEX["boss_5_body"], LOCAL_TEX["boss_5_glow"],  1.56, 3.65, 0.14, (1.00, 0.88, 0.72), (0.96, 0.94, 0.92), "V  •  AL CAPONE"),
    ]
    bosses, boss_spots, boss_tags = [], [], []
    for idx, bname, bbody, bglow, bx, by, pod_h, rim_col, beam_col, label in boss_specs:
        b = make_boss_monolith(idx, bname, bbody, bglow, bx, by, pod_h, rim_col, col_bosses)
        sp = make_spotlight_rig(
            f"Boss{idx}_{bname}", x=bx, y=by, target_z=b["pos"][2],
            light_rgb=rim_col, beam_rgb=beam_col, col=col_stage,
            height=6.2, spot_deg=15.0, top_r=0.06, bot_r=0.52, cast_shadow=(idx in (1, 3, 5))
        )
        t_obj, t_fac = make_3d_text(
            f"Tag_Boss{idx}", label,
            loc=(bx, by - 0.10, b["pos"][2] + 0.88), size=0.072,
            color_rgb=(0.98, 0.92, 0.78), col=col_cam, font_obj=font_obj
        )
        bosses.append(b)
        boss_spots.append(sp)
        boss_tags.append((t_obj, t_fac))

    # Dramatic Crimson Noir Rim Light for Al Capone Finale
    cap_rim_data = bpy.data.lights.new("Light_Capone_CrimsonRim", type='SPOT')
    cap_rim_data.color = (1.0, 0.14, 0.18)
    cap_rim_data.energy = 0.0
    cap_rim_data.spot_size = math.radians(32.0)
    cap_rim_data.spot_blend = 0.65
    cap_rim_data.use_shadow = False
    cap_rim_obj = bpy.data.objects.new("Spot_Capone_CrimsonRim", cap_rim_data)
    cap_rim_obj.location = (2.55, 3.10, 1.45)
    cap_rim_obj.rotation_euler = (Vector((1.56, 3.65, 0.85)) - cap_rim_obj.location).normalized().to_track_quat('-Z', 'Y').to_euler()
    link_to_col(cap_rim_obj, col_stage)

    # Finale LIALO Logo Stage (y = -5.8)
    logo_obj, logo_alpha = make_logo_plane(col_cam)
    spot_logo = make_spotlight_rig(
        "LogoFinale", x=0.0, y=-5.8, target_z=1.52,
        light_rgb=(1.0, 0.88, 0.58), beam_rgb=(1.0, 0.92, 0.74),
        col=col_stage, height=5.8, spot_deg=20.0, top_r=0.08, bot_r=0.78, cast_shadow=False
    )
    sweep_data = bpy.data.lights.new("Light_LogoSweep", type='POINT')
    sweep_data.color = (1.0, 0.86, 0.46)
    sweep_data.energy = 0.0
    sweep_data.use_shadow = False
    sweep_obj = bpy.data.objects.new("Point_LogoSweep", sweep_data)
    sweep_obj.location = (-1.4, -6.4, 1.65)
    link_to_col(sweep_obj, col_stage)

    # Crisp Mobile-Safe Minimalist Titles
    _, fac_one = make_3d_text("Title_OneCard", "ONE CARD.", (0.0, 0.0, 2.08), 0.135, (0.98, 0.93, 0.80), col_cam, font_obj)
    _, fac_five = make_3d_text("Title_FiveBosses", "FIVE BOSSES.", (0.0, 0.0, 1.68), 0.145, (1.00, 0.82, 0.38), col_cam, font_obj)
    _, fac_wide = make_3d_text("Title_FiveWide", "ONE CARD.   FIVE BOSSES.", (0.0, 3.6, 2.58), 0.245, (0.98, 0.92, 0.76), col_cam, font_obj)
    _, fac_end1 = make_3d_text("Title_EndTag", "ONE CARD.   FIVE BOSSES.", (0.0, -5.8, 1.02), 0.088, (0.98, 0.90, 0.72), col_cam, font_obj)
    _, fac_end2 = make_3d_text("Title_EndSteam", "COMING SOON TO STEAM", (0.0, -5.8, 0.80), 0.062, (0.78, 0.70, 0.56), col_cam, font_obj)

    # Cinematic Camera + Track Target
    cam_target = bpy.data.objects.new("Camera_Target", None)
    cam_target.location = (0.0, 0.0, 1.42)
    link_to_col(cam_target, col_cam)

    cam_data = bpy.data.cameras.new("Cinematic_Camera")
    cam_data.lens = 48.0
    cam_data.clip_start = 0.05
    cam_data.clip_end = 100.0
    cam_data.dof.use_dof = True
    cam_data.dof.focus_object = cam_target
    cam_data.dof.aperture_fstop = 4.0
    cam = bpy.data.objects.new("Cinematic_Camera", cam_data)
    cam.location = (0.0, -3.25, 1.48)
    track = cam.constraints.new(type='TRACK_TO')
    track.target = cam_target
    track.track_axis = 'TRACK_NEGATIVE_Z'
    track.up_axis = 'UP_Y'
    link_to_col(cam, col_cam)
    scene.camera = cam

    def key_cam(frame, pos, target, lens=48.0, fstop=4.0):
        cam.location = pos
        cam.keyframe_insert("location", frame=frame)
        cam_target.location = target
        cam_target.keyframe_insert("location", frame=frame)
        cam_data.lens = lens
        cam_data.keyframe_insert("lens", frame=frame)
        cam_data.dof.aperture_fstop = fstop
        cam_data.dof.keyframe_insert("aperture_fstop", frame=frame)

    def key_fade(inp, f_start, f_peak1, f_peak2, f_end, peak=1.0):
        for f, v in [(f_start, 0.0), (f_peak1, peak), (f_peak2, peak), (f_end, 0.0)]:
            inp.default_value = v
            inp.keyframe_insert("default_value", frame=f)

    # ==========================================================================
    # CHOREOGRAPHY (540 FRAMES = 18.0s @ 30 FPS)
    # ==========================================================================

    # --- ACT I (f 1..66, 0.00s..2.20s): SINGLE OVERHEAD SPOTLIGHT & 3D CARD TURN ---
    key_spotlight(spot_card, 1, 0.0, 0.0, 0.0)
    key_spotlight(spot_card, 3, 240.0, 0.11, 24.0)
    key_spotlight(spot_card, 66, 260.0, 0.12, 28.0)
    key_spotlight(spot_card, 118, 220.0, 0.10, 24.0)
    key_spotlight(spot_card, 123, 0.0, 0.0, 0.0)

    # Smooth 3D card turn from hammered-brass back (162°) -> edge glint -> crisp CERVEN_7 face (0°)
    card.location = (0.0, 0.0, 1.38)
    card.rotation_euler = (math.radians(4.0), math.radians(-6.0), math.radians(158.0))
    card.keyframe_insert("location", frame=1)
    card.keyframe_insert("rotation_euler", frame=1)

    card.location = (0.0, 0.0, 1.36)
    card.rotation_euler = (math.radians(2.0), math.radians(4.0), math.radians(78.0))
    card.keyframe_insert("location", frame=24)
    card.keyframe_insert("rotation_euler", frame=24)

    card.location = (0.0, 0.0, 1.34)
    card.rotation_euler = (math.radians(-3.0), math.radians(-2.0), math.radians(4.0))
    card.keyframe_insert("location", frame=46)
    card.keyframe_insert("rotation_euler", frame=46)

    card.location = (0.0, 0.0, 1.32)
    card.rotation_euler = (math.radians(-5.0), math.radians(2.0), math.radians(-4.0))
    card.keyframe_insert("location", frame=66)
    card.keyframe_insert("rotation_euler", frame=66)

    # --- ACT II (f 67..122): CARD DESCENDS + GOLDEN SHOCKWAVE RING ---
    card.location = (0.0, 0.0, 0.56)
    card.rotation_euler = (math.radians(-30.0), math.radians(12.0), math.radians(-18.0))
    card.keyframe_insert("location", frame=104)
    card.keyframe_insert("rotation_euler", frame=104)

    card.location = (0.0, 0.0, 0.54)
    card.rotation_euler = (math.radians(-34.0), math.radians(16.0), math.radians(-22.0))
    card.keyframe_insert("location", frame=122)
    card.keyframe_insert("rotation_euler", frame=122)

    # Park card strictly off-stage with CONSTANT jump so it NEVER photobombs Act III wide shot!
    card.scale = (1.0, 1.0, 1.0)
    card.keyframe_insert("scale", frame=122)
    card.location = (0.0, -30.0, 0.54)
    card.keyframe_insert("location", frame=123)
    card.keyframe_insert("location", frame=385)

    # Graceful compact lower-foreground 3D card orbiting below Al Capone (never blocking face/rose/gun!)
    card.scale = (0.52, 0.52, 0.52)
    card.location = (1.08, 2.75, 0.30)
    card.rotation_euler = (math.radians(-10.0), math.radians(-16.0), math.radians(-24.0))
    card.keyframe_insert("scale", frame=386)
    card.keyframe_insert("location", frame=386)
    card.keyframe_insert("rotation_euler", frame=386)

    card.scale = (0.52, 0.52, 0.52)
    card.location = (2.06, 2.82, 0.36)
    card.rotation_euler = (math.radians(-8.0), math.radians(14.0), math.radians(22.0))
    card.keyframe_insert("scale", frame=451)
    card.keyframe_insert("location", frame=451)
    card.keyframe_insert("rotation_euler", frame=451)

    card.location = (0.0, -30.0, 0.54)
    card.keyframe_insert("location", frame=452)
    set_constant_cuts([card], {122, 385, 451})

    # Shockwave floor ring
    ring.scale = (0.2, 0.2, 1.0)
    ring.keyframe_insert("scale", frame=95)
    ring_str.default_value = 0.0
    ring_str.keyframe_insert("default_value", frame=95)
    ring_str.default_value = 4.2
    ring_str.keyframe_insert("default_value", frame=101)
    ring.scale = (4.6, 4.6, 1.0)
    ring.keyframe_insert("scale", frame=122)
    ring_str.default_value = 0.0
    ring_str.keyframe_insert("default_value", frame=122)

    # Camera Act I & II (wider framing so overhead cone + pitch-black negative space + titles shine!)
    key_cam(1,   (0.00, -3.28, 1.48), (0.0, 0.0, 1.44), lens=46.0, fstop=4.0)
    key_cam(48,  (0.18, -2.55, 1.44), (0.0, 0.0, 1.42), lens=50.0, fstop=3.5)
    key_cam(66,  (0.24, -2.48, 1.42), (0.0, 0.0, 1.38), lens=48.0, fstop=3.5)
    key_cam(106, (-0.75, -2.65, 1.72), (0.0, 0.0, 0.85), lens=42.0, fstop=4.0)
    key_cam(122, (-0.90, -2.75, 1.78), (0.0, 0.0, 0.82), lens=40.0, fstop=4.0)

    key_fade(fac_one, 6, 14, 58, 66, 1.0)
    key_fade(fac_five, 72, 82, 116, 122, 1.0)

    # --- ACT III (f 129..362): FIVE BOSSES & FIVE OVERHEAD SPOTLIGHTS ---
    def key_boss_vis(b_dict, frame, visible):
        for o in (b_dict["body"], b_dict["glow"], b_dict["rim"]):
            o.hide_render = (not visible)
            o.hide_viewport = (not visible)
            o.keyframe_insert("hide_render", frame=frame)
            o.keyframe_insert("hide_viewport", frame=frame)

    for i in range(5):
        key_boss_vis(bosses[i], 1, False)
        key_spotlight(boss_spots[i], 1, 0.0, 0.0, 0.0)
        bosses[i]["body_glow_out"].default_value = 0.0
        bosses[i]["body_glow_out"].keyframe_insert("default_value", frame=1)
        bosses[i]["glow_in"].default_value = 0.0
        bosses[i]["glow_in"].keyframe_insert("default_value", frame=1)
        bosses[i]["rim_in"].default_value = 0.0
        bosses[i]["rim_in"].keyframe_insert("default_value", frame=1)
        boss_tags[i][1].default_value = 0.0
        boss_tags[i][1].keyframe_insert("default_value", frame=1)

    solo_windows = [
        (0, 129, 173),  # Ramesses
        (1, 174, 218),  # Caesar
        (2, 219, 263),  # Charles IV
        (3, 264, 308),  # Anne Bonny
    ]
    for idx, f0, f1 in solo_windows:
        key_boss_vis(bosses[idx], f0 - 1, False)
        key_boss_vis(bosses[idx], f0, True)
        key_boss_vis(bosses[idx], f1 + 1, False)
        bx, by, bz = bosses[idx]["pos"]
        f_glow = f0 + 1
        f_spot = f0 + 9
        key_spotlight(boss_spots[idx], f0 - 1, 0.0, 0.0, 0.0)
        bosses[idx]["glow_in"].default_value = 0.0
        bosses[idx]["glow_in"].keyframe_insert("default_value", frame=f0 - 1)
        bosses[idx]["body_glow_out"].default_value = 0.0
        bosses[idx]["body_glow_out"].keyframe_insert("default_value", frame=f_spot - 1)
        bosses[idx]["rim_in"].default_value = 0.0
        bosses[idx]["rim_in"].keyframe_insert("default_value", frame=f0 - 1)

        # Emissive accent (scarab/ring/crown/ruby) ignites in pure darkness FIRST!
        bosses[idx]["glow_in"].default_value = 3.0
        bosses[idx]["glow_in"].keyframe_insert("default_value", frame=f_glow + 4)
        bosses[idx]["rim_in"].default_value = 0.65
        bosses[idx]["rim_in"].keyframe_insert("default_value", frame=f_glow + 5)

        # Overhead spotlight SNAPS ON!
        key_spotlight(boss_spots[idx], f_spot - 1, 0.0, 0.0, 0.0)
        key_spotlight(boss_spots[idx], f_spot + 1, 260.0, 0.11, 22.0)
        bosses[idx]["body_glow_out"].default_value = 0.56
        bosses[idx]["body_glow_out"].keyframe_insert("default_value", frame=f_spot + 3)
        bosses[idx]["rim_in"].default_value = 0.90
        bosses[idx]["rim_in"].keyframe_insert("default_value", frame=f_spot + 2)

        key_spotlight(boss_spots[idx], f1, 250.0, 0.11, 20.0)
        bosses[idx]["body_glow_out"].default_value = 0.52
        bosses[idx]["body_glow_out"].keyframe_insert("default_value", frame=f1)
        bosses[idx]["glow_in"].default_value = 2.6
        bosses[idx]["glow_in"].keyframe_insert("default_value", frame=f1)

        # Turn off right after solo cut so neighbors don't bleed light into next solo boss!
        key_spotlight(boss_spots[idx], f1 + 1, 0.0, 0.0, 0.0)
        bosses[idx]["body_glow_out"].default_value = 0.0
        bosses[idx]["body_glow_out"].keyframe_insert("default_value", frame=f1 + 1)
        bosses[idx]["glow_in"].default_value = 0.0
        bosses[idx]["glow_in"].keyframe_insert("default_value", frame=f1 + 1)
        bosses[idx]["rim_in"].default_value = 0.0
        bosses[idx]["rim_in"].keyframe_insert("default_value", frame=f1 + 1)

        key_fade(boss_tags[idx][1], f_spot, f_spot + 5, f1 - 4, f1, 1.0)

        # Balanced framing showing boss + overhead narrow spotlight beam + dark negative space!
        side_off = -0.18 if idx % 2 == 0 else 0.18
        key_cam(f0, (bx + side_off, by - 2.95, bz + 0.16), (bx, by, bz + 0.16), lens=44.0, fstop=3.5)
        key_cam(f1, (bx - side_off * 0.3, by - 2.45, bz + 0.18), (bx, by, bz + 0.18), lens=48.0, fstop=3.5)

    # --- ICONIC 5-SPOTLIGHT WIDE LINEUP (f 309..362) ---
    for i in range(5):
        key_boss_vis(bosses[i], 308, False)
        key_boss_vis(bosses[i], 309, True)
        key_spotlight(boss_spots[i], 308, 0.0, 0.0, 0.0)
        bosses[i]["body_glow_out"].default_value = 0.0
        bosses[i]["body_glow_out"].keyframe_insert("default_value", frame=308)
        bosses[i]["glow_in"].default_value = 0.0
        bosses[i]["glow_in"].keyframe_insert("default_value", frame=308)
        bosses[i]["rim_in"].default_value = 0.0
        bosses[i]["rim_in"].keyframe_insert("default_value", frame=308)

        key_spotlight(boss_spots[i], 310, 260.0, 0.13, 18.0)
        key_spotlight(boss_spots[i], 361, 260.0, 0.13, 18.0)
        bosses[i]["body_glow_out"].default_value = 0.48
        bosses[i]["body_glow_out"].keyframe_insert("default_value", frame=310)
        bosses[i]["body_glow_out"].keyframe_insert("default_value", frame=361)
        bosses[i]["glow_in"].default_value = 2.8
        bosses[i]["glow_in"].keyframe_insert("default_value", frame=310)
        bosses[i]["glow_in"].keyframe_insert("default_value", frame=361)
        bosses[i]["rim_in"].default_value = 1.05
        bosses[i]["rim_in"].keyframe_insert("default_value", frame=310)
        bosses[i]["rim_in"].keyframe_insert("default_value", frame=361)

    key_fade(fac_wide, 312, 319, 355, 362, 1.0)
    # Wide symmetrical vertical shot — ALL FIVE bosses + ALL FIVE beams fit cleanly inside 9:16!
    key_cam(309, (0.0, -4.65, 1.38), (0.0, 3.80, 1.38), lens=35.0, fstop=5.6)
    key_cam(362, (0.0, -5.35, 1.44), (0.0, 3.80, 1.46), lens=34.0, fstop=5.6)

    # --- ACT IV (f 363..452): DRAMATIC FINAL BOSS REVEAL (AL CAPONE) ---
    for i in range(4):
        key_boss_vis(bosses[i], 363, False)
        key_spotlight(boss_spots[i], 363, 0.0, 0.0, 0.0)
        bosses[i]["body_glow_out"].default_value = 0.0
        bosses[i]["body_glow_out"].keyframe_insert("default_value", frame=363)
        bosses[i]["glow_in"].default_value = 0.0
        bosses[i]["glow_in"].keyframe_insert("default_value", frame=363)
        bosses[i]["rim_in"].default_value = 0.0
        bosses[i]["rim_in"].keyframe_insert("default_value", frame=363)

    cx, cy, cz = bosses[4]["pos"]
    key_spotlight(boss_spots[4], 364, 340.0, 0.14, 30.0)
    key_spotlight(boss_spots[4], 451, 380.0, 0.15, 34.0)
    key_spotlight(boss_spots[4], 453, 0.0, 0.0, 0.0)
    bosses[4]["body_glow_out"].default_value = 0.62
    bosses[4]["body_glow_out"].keyframe_insert("default_value", frame=365)
    bosses[4]["body_glow_out"].keyframe_insert("default_value", frame=451)
    bosses[4]["body_glow_out"].default_value = 0.0
    bosses[4]["body_glow_out"].keyframe_insert("default_value", frame=453)
    bosses[4]["glow_in"].default_value = 3.6
    bosses[4]["glow_in"].keyframe_insert("default_value", frame=365)
    bosses[4]["glow_in"].keyframe_insert("default_value", frame=451)
    bosses[4]["glow_in"].default_value = 0.0
    bosses[4]["glow_in"].keyframe_insert("default_value", frame=453)
    bosses[4]["rim_in"].default_value = 1.15
    bosses[4]["rim_in"].keyframe_insert("default_value", frame=365)
    bosses[4]["rim_in"].keyframe_insert("default_value", frame=451)
    bosses[4]["rim_in"].default_value = 0.0
    bosses[4]["rim_in"].keyframe_insert("default_value", frame=453)
    key_boss_vis(bosses[4], 453, False)

    cap_rim_data.energy = 0.0
    cap_rim_data.keyframe_insert("energy", frame=362)
    cap_rim_data.energy = 240.0
    cap_rim_data.keyframe_insert("energy", frame=367)
    cap_rim_data.energy = 280.0
    cap_rim_data.keyframe_insert("energy", frame=450)
    cap_rim_data.energy = 0.0
    cap_rim_data.keyframe_insert("energy", frame=453)

    key_fade(boss_tags[4][1], 368, 376, 444, 451, 1.0)
    # Dramatic unobstructed low-angle push-in on Al Capone with full headroom for tag!
    key_cam(363, (cx - 0.22, cy - 3.25, cz + 0.14), (cx, cy, cz + 0.16), lens=42.0, fstop=4.0)
    key_cam(452, (cx + 0.10, cy - 2.68, cz + 0.18), (cx, cy, cz + 0.20), lens=46.0, fstop=4.0)

    # --- ACT V (f 453..540): THEATRICAL 3D LIALO LOGO FINALE ---
    key_spotlight(spot_logo, 1, 0.0, 0.0, 0.0)
    key_spotlight(spot_logo, 457, 0.0, 0.0, 0.0)
    key_spotlight(spot_logo, 461, 240.0, 0.11, 26.0)
    key_spotlight(spot_logo, 540, 210.0, 0.10, 22.0)

    logo_alpha.default_value = 0.0
    logo_alpha.keyframe_insert("default_value", frame=457)
    logo_alpha.default_value = 1.0
    logo_alpha.keyframe_insert("default_value", frame=466)
    logo_alpha.default_value = 1.0
    logo_alpha.keyframe_insert("default_value", frame=540)

    logo_obj.location = (0.0, -5.8, 1.56)
    logo_obj.scale = (0.95, 0.95, 0.95)
    logo_obj.keyframe_insert("location", frame=458)
    logo_obj.keyframe_insert("scale", frame=458)
    logo_obj.location = (0.0, -5.8, 1.50)
    logo_obj.scale = (1.02, 1.02, 1.02)
    logo_obj.keyframe_insert("location", frame=540)
    logo_obj.keyframe_insert("scale", frame=540)

    sweep_data.energy = 0.0
    sweep_data.keyframe_insert("energy", frame=458)
    sweep_data.energy = 85.0
    sweep_data.keyframe_insert("energy", frame=468)
    sweep_data.energy = 30.0
    sweep_data.keyframe_insert("energy", frame=535)
    sweep_obj.location = (-1.4, -6.4, 1.65)
    sweep_obj.keyframe_insert("location", frame=462)
    sweep_obj.location = (1.4, -6.4, 1.48)
    sweep_obj.keyframe_insert("location", frame=528)

    key_fade(fac_end1, 470, 480, 540, 541, 1.0)
    key_fade(fac_end2, 486, 496, 540, 541, 1.0)

    # Clean generous Logo Finale framing (100% mobile safe!)
    key_cam(453, (0.0, -9.85, 1.38), (0.0, -5.80, 1.38), lens=46.0, fstop=4.5)
    key_cam(540, (0.0, -9.35, 1.38), (0.0, -5.80, 1.38), lens=48.0, fstop=4.5)

    # Hard theatrical camera cuts (CONSTANT interpolation on cut-out keyframes!)
    set_constant_cuts([cam, cam_target, cam_data], {122, 173, 218, 263, 308, 362, 452})

    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[VIDEO02_BLENDER] Saved refined editable .blend -> {BLEND_PATH}")

    # Render 4 targeted QA frames (solo Charles, 5-boss wide, Capone finale, Logo finale)
    test_frames = [240, 336, 420, 505]
    for tf in test_frames:
        scene.frame_set(tf)
        scene.render.filepath = os.path.join(PREVIEW_DIR, f"preview_v3_f{tf:04d}.png")
        bpy.ops.render.render(write_still=True)
        print(f"[VIDEO02_BLENDER] Rendered V3 diagnostic frame {tf}")


if __name__ == "__main__":
    build_scene()
