"""Procedural LIALO prop render in Blender (free route, no AI).

  "C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe" -b -P tools/art_generation/blender/render_prop.py -- lantern <out.png>

Builds the prop from primitives, renders it with EEVEE, toon-style lighting and Freestyle
walnut-ink outlines on a transparent background (1024x1024 RGBA PNG).
"""
import math
import sys

import bpy

args = sys.argv[sys.argv.index("--") + 1:]
prop, out = args[0], args[1]

INK = (0.071, 0.051, 0.031)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def mat(name, rgb, metallic=0.0, rough=0.55, emit=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Metallic"].default_value = metallic
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = 6.0
    return m


def add(obj_op, material, **kw):
    obj_op(**kw)
    o = bpy.context.active_object
    o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    return o


def lantern():
    brass = mat("brass", (0.55, 0.38, 0.14), metallic=0.85, rough=0.38)
    dark = mat("iron", (0.10, 0.08, 0.06), metallic=0.6, rough=0.6)
    horn = mat("horn", (0.85, 0.62, 0.30), rough=0.3)
    horn.node_tree.nodes["Principled BSDF"].inputs["Transmission Weight"].default_value = 0.4
    flame = mat("flame", (1.0, 0.7, 0.3), emit=(1.0, 0.62, 0.22))
    add(bpy.ops.mesh.primitive_cylinder_add, brass, vertices=8, radius=0.62, depth=0.16, location=(0, 0, 0.08))
    add(bpy.ops.mesh.primitive_cylinder_add, horn, vertices=8, radius=0.5, depth=1.2, location=(0, 0, 0.76))
    for i in range(8):
        a = i * math.tau / 8 + math.tau / 16
        add(bpy.ops.mesh.primitive_cube_add, dark, size=1, location=(0.52 * math.cos(a), 0.52 * math.sin(a), 0.76),
            scale=(0.045, 0.045, 0.62)).rotation_euler[2] = a
    add(bpy.ops.mesh.primitive_cylinder_add, brass, vertices=8, radius=0.6, depth=0.12, location=(0, 0, 1.42))
    add(bpy.ops.mesh.primitive_cone_add, brass, vertices=8, radius1=0.6, radius2=0.12, depth=0.55, location=(0, 0, 1.75))
    add(bpy.ops.mesh.primitive_torus_add, dark, major_radius=0.22, minor_radius=0.04, location=(0, 0, 2.18),
        rotation=(math.pi / 2, 0, 0))
    add(bpy.ops.mesh.primitive_cylinder_add, mat("wax", (0.93, 0.86, 0.70)), radius=0.12, depth=0.42, location=(0, 0, 0.37))
    add(bpy.ops.mesh.primitive_uv_sphere_add, flame, radius=0.09, location=(0, 0, 0.7), scale=(1, 1, 1.9))
    light = bpy.data.lights.new("candle", "POINT"); light.energy = 60; light.color = (1.0, 0.7, 0.4)
    lo = bpy.data.objects.new("candle", light); lo.location = (0, 0, 0.72); scene.collection.objects.link(lo)
    return 1.15


centre_z = {"lantern": lantern}[prop]()

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.type = "ORTHO"; cam.data.ortho_scale = 3.0
cam.location = (3.6, -5.2, centre_z + 1.6)
scene.collection.objects.link(cam); scene.camera = cam
target = bpy.data.objects.new("t", None); target.location = (0, 0, centre_z); scene.collection.objects.link(target)
c = cam.constraints.new("TRACK_TO"); c.target = target; c.track_axis = "TRACK_NEGATIVE_Z"; c.up_axis = "UP_Y"

key = bpy.data.objects.new("key", bpy.data.lights.new("key", "SUN"))
key.data.energy = 3.5; key.data.color = (1.0, 0.86, 0.66); key.rotation_euler = (math.radians(50), 0, math.radians(35))
scene.collection.objects.link(key)
world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.25, 0.18, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.6

r = scene.render
r.engine = "BLENDER_EEVEE"
r.resolution_x = r.resolution_y = 1024
r.film_transparent = True
r.image_settings.file_format = "PNG"; r.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "Standard"
r.use_freestyle = True; r.line_thickness = 2.6
fs = scene.view_layers[0].freestyle_settings
ls = fs.linesets[0] if len(fs.linesets) else fs.linesets.new("ink")
if ls.linestyle is None:
    ls.linestyle = bpy.data.linestyles.new("ink")
ls.linestyle.color = INK
ls.select_by_visibility = True
for flag in ("select_silhouette", "select_border", "select_crease"):
    setattr(ls, flag, True)
r.filepath = out
bpy.ops.render.render(write_still=True)
print("RENDERED", out)
