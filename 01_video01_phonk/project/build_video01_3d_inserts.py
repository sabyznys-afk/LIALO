import bpy
import bmesh
import math
import os
import shutil
import random
from mathutils import Vector

# ==============================================================================
# LIALO — VIDEO 01: BLENDER 5.3 3D HERO INSERTS
# 1) Frames 1..60 (2.0s): Dramatic 3D CERVEN_7 Card Slam onto dark walnut table (Opening Hook)
# 2) Frames 61..155 (3.17s): Premium 3D LIALO Logo Reveal + Steam CTA (Finale)
# - 1080x1920, 30 FPS, 100% Authentic LIALO Assets
# ==============================================================================

PROD_DIR = r"D:\LIALO_PROMO_PRODUCTION\01_video01_phonk"
BLEND_DIR = os.path.join(PROD_DIR, "project")
TEX_DIR = os.path.join(BLEND_DIR, "textures")
RENDER_DIR = os.path.join(PROD_DIR, "footage", "blender_3d_inserts")
BLEND_PATH = os.path.join(BLEND_DIR, "01_lialo_phonk_3d_inserts.blend")

LIALO_ASSETS = r"D:\downpour-godot\assets"
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(os.path.join(RENDER_DIR, "hook_card"), exist_ok=True)
os.makedirs(os.path.join(RENDER_DIR, "logo_outro"), exist_ok=True)

SRCS = {
    "card_front": os.path.join(LIALO_ASSETS, "cards", "CERVEN_7.png"),
    "card_back": os.path.join(LIALO_ASSETS, "table", "card_back.png"),
    "wood": os.path.join(LIALO_ASSETS, "table", "wood.png"),
    "logo": os.path.join(LIALO_ASSETS, "lobby", "title_lialo.png"),
    "font": os.path.join(LIALO_ASSETS, "fonts", "LialoDisplay.ttf"),
}
LOCAL = {}
for k, s in SRCS.items():
    assert os.path.exists(s), f"Missing authentic asset: {s}"
    d = os.path.join(TEX_DIR, os.path.basename(s))
    if not os.path.exists(d):
        shutil.copy2(s, d)
    LOCAL[k] = d


def load_img(path):
    img = bpy.data.images.load(path, check_existing=True)
    img.colorspace_settings.name = 'sRGB'
    return img


def set_constant_cuts(targets, frames):
    for obj in targets:
        if obj.animation_data and obj.animation_data.action:
            act = obj.animation_data.action
            fcs = []
            if hasattr(act, 'fcurves'):
                fcs = list(act.fcurves)
            elif hasattr(act, 'layers'):
                for ly in act.layers:
                    for st in ly.strips:
                        for cb in st.channelbags:
                            fcs.extend(cb.fcurves)
            for fc in fcs:
                for kp in fc.keyframe_points:
                    if int(round(kp.co.x)) in frames:
                        kp.interpolation = 'CONSTANT'


def build_and_render(render_all=True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 1080
    scene.render.resolution_y = 1920
    scene.render.resolution_percentage = 100
    scene.render.fps = 30
    scene.frame_start = 1
    scene.frame_end = 155
    if hasattr(scene.eevee, 'taa_render_samples'):
        scene.eevee.taa_render_samples = 32
    if hasattr(scene.eevee, 'use_raytracing'):
        scene.eevee.use_raytracing = True
    scene.view_settings.view_transform = 'AgX'
    try:
        scene.view_settings.look = 'AgX - High Contrast'
    except Exception:
        pass
    scene.view_settings.exposure = 0.08
    scene.render.image_settings.file_format = 'PNG'

    world = bpy.data.worlds.new("PhonkWorld")
    scene.world = world
    nt = world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (0.004, 0.002, 0.002, 1.0)
    bg.inputs["Strength"].default_value = 0.3
    nt.links.new(bg.outputs["Background"], nt.nodes.new("ShaderNodeOutputWorld").inputs["Surface"])

    # --- STAGE 1 (y = 0): DARK WALNUT TAVERN TABLE + CERVEN_7 CARD SLAM ---
    bpy.ops.mesh.primitive_plane_add(size=8.0, location=(0.0, 0.0, 0.0))
    tbl = bpy.context.active_object
    tbl.name = "Walnut_Tavern_Table"
    mat_w = bpy.data.materials.new("Mat_Walnut")
    ntw = mat_w.node_tree
    ntw.nodes.clear()
    out_w = ntw.nodes.new("ShaderNodeOutputMaterial")
    bsdf_w = ntw.nodes.new("ShaderNodeBsdfPrincipled")
    tex_w = ntw.nodes.new("ShaderNodeTexImage")
    tex_w.image = load_img(LOCAL["wood"])
    tc = ntw.nodes.new("ShaderNodeTexCoord")
    mp = ntw.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (3.5, 3.5, 1.0)
    hue = ntw.nodes.new("ShaderNodeHueSaturation")
    hue.inputs["Value"].default_value = 0.24  # Rich dark candlelit walnut
    bump_w = ntw.nodes.new("ShaderNodeBump")
    bump_w.inputs["Strength"].default_value = 0.14
    bsdf_w.inputs["Roughness"].default_value = 0.38
    ntw.links.new(tc.outputs["UV"], mp.inputs["Vector"])
    ntw.links.new(mp.outputs["Vector"], tex_w.inputs["Vector"])
    ntw.links.new(tex_w.outputs["Color"], hue.inputs["Color"])
    ntw.links.new(hue.outputs["Color"], bsdf_w.inputs["Base Color"])
    ntw.links.new(tex_w.outputs["Color"], bump_w.inputs["Height"])
    ntw.links.new(bump_w.outputs["Normal"], bsdf_w.inputs["Normal"])
    ntw.links.new(bsdf_w.outputs["BSDF"], out_w.inputs["Surface"])
    tbl.data.materials.append(mat_w)

    # Physical 3D Beveled Card (CERVEN_7)
    w, h, t = 0.56, 0.84, 0.008
    mesh = bpy.data.meshes.new("HookCard3D")
    card = bpy.data.objects.new("Hook_Cerven7_3D", mesh)
    bpy.context.scene.collection.objects.link(card)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= w
        v.co.y *= h
        v.co.z *= t
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.0025, segments=3, affect='EDGES')
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        if f.normal.z > 0.9:
            f.material_index = 1
            for lp in f.loops:
                lp[uv].uv = ((lp.vert.co.x / w) + 0.5, (lp.vert.co.y / h) + 0.5)
        elif f.normal.z < -0.9:
            f.material_index = 2
            for lp in f.loops:
                lp[uv].uv = ((-lp.vert.co.x / w) + 0.5, (lp.vert.co.y / h) + 0.5)
        else:
            f.material_index = 0
            for lp in f.loops:
                lp[uv].uv = (0.5, 0.5)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True

    mat_g = bpy.data.materials.new("Mat_HookGold")
    bg_p = mat_g.node_tree.nodes.get("Principled BSDF")
    bg_p.inputs["Base Color"].default_value = (0.92, 0.70, 0.25, 1.0)
    bg_p.inputs["Metallic"].default_value = 0.95
    bg_p.inputs["Roughness"].default_value = 0.20

    def card_mat(name, path):
        m = bpy.data.materials.new(name)
        ntm = m.node_tree
        ntm.nodes.clear()
        om = ntm.nodes.new("ShaderNodeOutputMaterial")
        bp = ntm.nodes.new("ShaderNodeBsdfPrincipled")
        tx = ntm.nodes.new("ShaderNodeTexImage")
        tx.image = load_img(path)
        tx.extension = 'CLIP'
        bp.inputs["Roughness"].default_value = 0.44
        if "Emission Strength" in bp.inputs:
            bp.inputs["Emission Strength"].default_value = 0.14
            ntm.links.new(tx.outputs["Color"], bp.inputs["Emission Color"])
        ntm.links.new(tx.outputs["Color"], bp.inputs["Base Color"])
        ntm.links.new(bp.outputs["BSDF"], om.inputs["Surface"])
        return m

    card.data.materials.append(mat_g)
    card.data.materials.append(card_mat("Mat_HookFront", LOCAL["card_front"]))
    card.data.materials.append(card_mat("Mat_HookBack", LOCAL["card_back"]))

    # Dramatic Candlelit Overhead Spot + Crimson Rim for Hook Card
    sp1 = bpy.data.lights.new("HookSpot", type='SPOT')
    sp1.color = (1.0, 0.84, 0.56)
    sp1.energy = 260.0
    sp1.spot_size = math.radians(32.0)
    sp1.spot_blend = 0.65
    sp1_o = bpy.data.objects.new("HookSpot", sp1)
    sp1_o.location = (0.25, -0.55, 2.45)
    sp1_o.rotation_euler = (Vector((0, 0, 0)) - sp1_o.location).normalized().to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(sp1_o)

    rim1 = bpy.data.lights.new("HookRim", type='POINT')
    rim1.color = (1.0, 0.28, 0.18)
    rim1.energy = 35.0
    rim1.use_shadow = False
    rim1_o = bpy.data.objects.new("HookRim", rim1)
    rim1_o.location = (-0.85, 0.75, 0.55)
    bpy.context.scene.collection.objects.link(rim1_o)

    # Card Slam Animation (f 1..60): drops from mid-air, slams hard at f=10, bounces subtly, then lifts menacingly
    card.location = (0.08, -0.14, 0.78)
    card.rotation_euler = (math.radians(22.0), math.radians(-18.0), math.radians(-16.0))
    card.keyframe_insert("location", frame=1)
    card.keyframe_insert("rotation_euler", frame=1)

    card.location = (0.0, 0.0, 0.008)
    card.rotation_euler = (math.radians(0.0), math.radians(0.0), math.radians(-3.5))
    card.keyframe_insert("location", frame=10)
    card.keyframe_insert("rotation_euler", frame=10)

    card.location = (0.0, 0.0, 0.032)
    card.rotation_euler = (math.radians(2.5), math.radians(-1.5), math.radians(-2.8))
    card.keyframe_insert("location", frame=13)
    card.keyframe_insert("rotation_euler", frame=13)

    card.location = (0.0, 0.0, 0.008)
    card.rotation_euler = (math.radians(0.0), math.radians(0.0), math.radians(-2.5))
    card.keyframe_insert("location", frame=17)
    card.keyframe_insert("rotation_euler", frame=17)

    # Dramatic tension hover lift right before the 1.9s Phonk Beat Drop!
    card.location = (0.0, 0.0, 0.010)
    card.rotation_euler = (math.radians(0.0), math.radians(0.0), math.radians(-2.5))
    card.keyframe_insert("location", frame=42)
    card.keyframe_insert("rotation_euler", frame=42)

    card.location = (0.0, 0.0, 0.22)
    card.rotation_euler = (math.radians(18.0), math.radians(6.0), math.radians(4.0))
    card.keyframe_insert("location", frame=60)
    card.keyframe_insert("rotation_euler", frame=60)

    # --- STAGE 2 (y = -10): PREMIUM 3D LIALO LOGO FINALE (f 61..155) ---
    logo_img = load_img(LOCAL["logo"])
    lw = 1.38
    lh = lw / (logo_img.size[0] / max(1, logo_img.size[1]))
    bpy.ops.mesh.primitive_plane_add(size=1.0, location=(0.0, -10.0, 1.56))
    logo = bpy.context.active_object
    logo.name = "Outro_Lialo_Logo_3D"
    logo.scale = (lw, lh, 1.0)
    logo.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    logo.visible_shadow = False

    mat_l = bpy.data.materials.new("Mat_OutroLogo")
    if hasattr(mat_l, 'surface_render_method'):
        mat_l.surface_render_method = 'BLENDED'
    ntl = mat_l.node_tree
    ntl.nodes.clear()
    ol = ntl.nodes.new("ShaderNodeOutputMaterial")
    bl = ntl.nodes.new("ShaderNodeBsdfPrincipled")
    txl = ntl.nodes.new("ShaderNodeTexImage")
    txl.image = logo_img
    txl.extension = 'CLIP'
    bl.inputs["Metallic"].default_value = 0.10
    bl.inputs["Roughness"].default_value = 0.58
    if "Specular IOR Level" in bl.inputs:
        bl.inputs["Specular IOR Level"].default_value = 0.18
    if "Emission Strength" in bl.inputs:
        bl.inputs["Emission Strength"].default_value = 1.02
        ntl.links.new(txl.outputs["Color"], bl.inputs["Emission Color"])
    ntl.links.new(txl.outputs["Color"], bl.inputs["Base Color"])
    ntl.links.new(txl.outputs["Alpha"], bl.inputs["Alpha"])
    ntl.links.new(bl.outputs["BSDF"], ol.inputs["Surface"])
    logo.data.materials.append(mat_l)

    # Logo Slam-In Scale Animation
    logo.scale = (1.55, 1.55, 1.55)
    logo.location = (0.0, -9.2, 1.58)
    logo.keyframe_insert("scale", frame=61)
    logo.keyframe_insert("location", frame=61)

    logo.scale = (0.98, 0.98, 0.98)
    logo.location = (0.0, -10.0, 1.56)
    logo.keyframe_insert("scale", frame=69)
    logo.keyframe_insert("location", frame=69)

    logo.scale = (1.03, 1.03, 1.03)
    logo.location = (0.0, -10.0, 1.54)
    logo.keyframe_insert("scale", frame=155)
    logo.keyframe_insert("location", frame=155)

    # Hide Stage 1 table/card/lights cleanly during Outro (f >= 61) so Logo sits in pure pitch-black!
    for st1_obj in (tbl, card, sp1_o, rim1_o):
        st1_obj.hide_render = False
        st1_obj.hide_viewport = False
        st1_obj.keyframe_insert("hide_render", frame=1)
        st1_obj.keyframe_insert("hide_viewport", frame=1)
        st1_obj.hide_render = True
        st1_obj.hide_viewport = True
        st1_obj.keyframe_insert("hide_render", frame=61)
        st1_obj.keyframe_insert("hide_viewport", frame=61)

    # Logo Gold Sweep Light (subtle warm metallic glint — zero white glare blowout!)
    sw = bpy.data.lights.new("LogoSweep", type='POINT')
    sw.color = (1.0, 0.84, 0.44)
    sw.energy = 32.0
    sw.use_shadow = False
    sw_o = bpy.data.objects.new("LogoSweep", sw)
    bpy.context.scene.collection.objects.link(sw_o)
    sw_o.location = (-1.6, -11.4, 1.85)
    sw_o.keyframe_insert("location", frame=64)
    sw_o.location = (1.6, -11.4, 1.55)
    sw_o.keyframe_insert("location", frame=138)

    # Golden Floating Embers behind Outro Logo
    random.seed(7)
    mat_emb = bpy.data.materials.new("Mat_Embers")
    nte = mat_emb.node_tree
    nte.nodes.clear()
    ee = nte.nodes.new("ShaderNodeEmission")
    ee.inputs["Color"].default_value = (1.0, 0.62, 0.16, 1.0)
    ee.inputs["Strength"].default_value = 5.0
    nte.links.new(ee.outputs["Emission"], nte.nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    em_mesh = bpy.data.meshes.new("Embers")
    em_obj = bpy.data.objects.new("Outro_Embers", em_mesh)
    bpy.context.scene.collection.objects.link(em_obj)
    bme = bmesh.new()
    for _ in range(55):
        px = random.uniform(-1.3, 1.3)
        py = random.uniform(-9.9, -9.2)
        pz = random.uniform(0.3, 2.5)
        r = random.uniform(0.004, 0.011)
        ret = bmesh.ops.create_icosphere(bme, subdivisions=1, radius=r)
        for v in ret["verts"]:
            v.co += Vector((px, py, pz))
    bme.to_mesh(em_mesh)
    bme.free()
    em_obj.data.materials.append(mat_emb)
    em_obj.location = (0.0, 0.0, -0.35)
    em_obj.keyframe_insert("location", frame=61)
    em_obj.location = (0.12, 0.0, 0.65)
    em_obj.keyframe_insert("location", frame=155)

    # Outro 3D Text using LialoDisplay.ttf
    font_obj = bpy.data.fonts.load(LOCAL["font"])
    def add_outro_txt(name, text_str, z_pos, sz, col_rgb, f_in):
        bpy.ops.object.text_add(location=(0.0, -10.0, z_pos), rotation=(math.radians(90.0), 0.0, 0.0))
        to = bpy.context.active_object
        to.name = name
        to.data.body = text_str
        to.data.size = sz
        to.data.font = font_obj
        to.data.align_x = 'CENTER'
        to.data.align_y = 'CENTER'
        to.data.space_character = 1.12
        to.visible_shadow = False
        mt = bpy.data.materials.new(f"Mat_{name}")
        if hasattr(mt, 'surface_render_method'):
            mt.surface_render_method = 'BLENDED'
        ntt = mt.node_tree
        ntt.nodes.clear()
        ot = ntt.nodes.new("ShaderNodeOutputMaterial")
        mx = ntt.nodes.new("ShaderNodeMixShader")
        tr = ntt.nodes.new("ShaderNodeBsdfTransparent")
        em = ntt.nodes.new("ShaderNodeEmission")
        em.inputs["Color"].default_value = (col_rgb[0], col_rgb[1], col_rgb[2], 1.0)
        em.inputs["Strength"].default_value = 2.0
        mx.inputs["Fac"].default_value = 0.0
        ntt.links.new(tr.outputs["BSDF"], mx.inputs[1])
        ntt.links.new(em.outputs["Emission"], mx.inputs[2])
        ntt.links.new(mx.outputs["Shader"], ot.inputs["Surface"])
        to.data.materials.append(mt)
        mx.inputs["Fac"].default_value = 0.0
        mx.inputs["Fac"].keyframe_insert("default_value", frame=f_in - 1)
        mx.inputs["Fac"].default_value = 1.0
        mx.inputs["Fac"].keyframe_insert("default_value", frame=f_in + 8)
        return to

    add_outro_txt("Outro_Sub", "PRŠÍ ROGUELIKE DECKBUILDER", 1.06, 0.068, (0.98, 0.88, 0.66), 72)
    add_outro_txt("Outro_CTA", "WISHLIST ON STEAM  •  COMING SOON", 0.84, 0.056, (1.00, 0.78, 0.30), 82)

    # Camera Rig
    tgt = bpy.data.objects.new("CamTarget", None)
    bpy.context.scene.collection.objects.link(tgt)
    cd = bpy.data.cameras.new("CamData")
    cd.lens = 45.0
    cam = bpy.data.objects.new("Cam", cd)
    bpy.context.scene.collection.objects.link(cam)
    tr = cam.constraints.new(type='TRACK_TO')
    tr.target = tgt
    tr.track_axis = 'TRACK_NEGATIVE_Z'
    tr.up_axis = 'UP_Y'
    scene.camera = cam

    def kcam(f, pos, tpos, lens=45.0):
        cam.location = pos
        cam.keyframe_insert("location", frame=f)
        tgt.location = tpos
        tgt.keyframe_insert("location", frame=f)
        cd.lens = lens
        cd.keyframe_insert("lens", frame=f)

    # Hook Camera (f 1..60): overhead punch-in + micro impact recoil at f=10!
    kcam(1,  (0.0, -0.68, 1.65), (0.0, 0.0, 0.02), 42.0)
    kcam(10, (0.0, -0.58, 1.48), (0.0, 0.0, 0.02), 44.0)
    kcam(12, (0.03, -0.55, 1.42), (0.0, 0.0, 0.02), 46.0)  # Micro impact recoil
    kcam(24, (0.0, -0.52, 1.38), (0.0, 0.0, 0.02), 46.0)
    kcam(44, (-0.06, -0.46, 1.25), (0.0, 0.0, 0.04), 50.0)
    kcam(60, (0.0, -0.44, 1.05), (0.0, 0.0, 0.22), 58.0)

    # Outro Camera (f 61..155): clean push-in on 3D LIALO logo
    kcam(61,  (0.0, -14.1, 1.38), (0.0, -10.0, 1.38), 46.0)
    kcam(155, (0.0, -13.4, 1.38), (0.0, -10.0, 1.38), 49.0)
    set_constant_cuts([cam, tgt, cd], {60})

    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print(f"[VIDEO01_BLENDER] Saved editable .blend -> {BLEND_PATH}")

    if render_all:
        # Hook frames already rendered cleanly if present; always re-render logo_outro cleanly!
        hook_existing = [f for f in os.listdir(os.path.join(RENDER_DIR, "hook_card")) if f.endswith(".png")]
        if len(hook_existing) < 60:
            for f in range(1, 61):
                scene.frame_set(f)
                scene.render.filepath = os.path.join(RENDER_DIR, "hook_card", f"frame_{f:04d}.png")
                bpy.ops.render.render(write_still=True)
            print("[VIDEO01_BLENDER] Rendered 60 hook_card frames (1080x1920)")
        else:
            print("[VIDEO01_BLENDER] Reusing 60 verified hook_card frames (1080x1920)")
        for f in range(61, 156):
            scene.frame_set(f)
            scene.render.filepath = os.path.join(RENDER_DIR, "logo_outro", f"frame_{f-60:04d}.png")
            bpy.ops.render.render(write_still=True)
        print("[VIDEO01_BLENDER] Rendered 95 clean logo_outro frames (1080x1920)")


if __name__ == "__main__":
    build_and_render(render_all=True)
