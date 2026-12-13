class_name RegionalEnvDiorama25D
extends SubViewportContainer
## Lightweight Top-Down 2.5D Environmental Diorama Layer for Regional Maps.
## Renders an era-distinctive 3D historical landscape beneath the 2D cartographic overlay
## while staying strictly within OpenGL 3.3 limits (<= 2 lights, static MeshBatchHelper batching).

const MeshBatchHelper := preload("res://scripts/core/mesh_batch_helper.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

var _viewport: SubViewport
var _world_root: Node3D
var _env: Environment
var _world_env: WorldEnvironment
var _sun: DirectionalLight3D
var _cam: Camera3D
var _current_era_id: String = ""
var _era_root: Node3D
var _anim_nodes: Array[Node3D] = []
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color(1.0, 0.96, 0.88, 0.34)
	_build_viewport()


func _build_viewport() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.physics_object_picking = false
	add_child(_viewport)

	_world_root = Node3D.new()
	_viewport.add_child(_world_root)

	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.10, 0.08, 0.06, 0.0)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.95, 0.85, 0.70)
	_env.ambient_light_energy = 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_world_env = WorldEnvironment.new()
	_world_env.environment = _env
	_world_root.add_child(_world_env)

	# Keep total active lights strictly <= 2 (OpenGL 3.3 single-pass headroom)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	_sun.light_energy = 1.25
	_sun.shadow_enabled = false
	_world_root.add_child(_sun)

	_cam = Camera3D.new()
	_cam.position = Vector3(0.0, 15.5, 11.5)
	_cam.fov = 38.0
	_world_root.add_child(_cam)
	_cam.look_at(Vector3(0.0, 0.2, 0.0), Vector3.UP)


func set_era(era_id: String) -> void:
	if era_id == _current_era_id and is_instance_valid(_era_root):
		return
	_current_era_id = era_id
	_anim_nodes.clear()
	if is_instance_valid(_era_root):
		_era_root.queue_free()
	_era_root = Node3D.new()
	_era_root.name = "EraDiorama_%s" % era_id
	_world_root.add_child(_era_root)

	match era_id:
		"antika":
			_build_antika_egypt()
		"rim":
			_build_rim_empire()
		"stredovek":
			_build_stredovek_bohemia()
		"prohibicia":
			_build_prohibicia_noir()
		_:
			_build_antika_egypt()

	# Batch static landmarks & props per material (preserving Anim* nodes) to keep draw calls < 60
	MeshBatchHelper.merge_pivoted_meshes(_era_root, ["AnimRiver", "AnimDust", "AnimRain"], false)


func _build_antika_egypt() -> void:
	# Ancient Egypt & Greece Lead Prototype: Sand dunes perimeter, Nile ribbon, 3 Giza Pyramids, Obelisks, Karnak pillars, Oasis palms
	_sun.light_color = Color(1.0, 0.88, 0.62)
	_sun.light_energy = 1.35
	_env.ambient_light_color = Color(0.96, 0.82, 0.56)

	var sand_mat := Toon.mat(Color(0.84, 0.70, 0.44), "", 0.0)
	var stone_mat := Toon.mat(Color(0.76, 0.60, 0.36), "", 0.0)
	var gold_cap := Toon.pbr(Color(0.94, 0.78, 0.30), "", 0.28, 0.75)
	var nile_mat := StandardMaterial3D.new()
	nile_mat.albedo_color = Color(0.16, 0.44, 0.52, 0.88)
	nile_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nile_mat.roughness = 0.22
	var palm_trunk := Toon.mat(Color(0.42, 0.28, 0.16), "", 0.0)
	var palm_leaf := Toon.mat(Color(0.24, 0.46, 0.22), "", 0.0)

	# Shimmering Nile river ribbon across east desert edge
	var nile := MeshInstance3D.new()
	nile.name = "AnimRiver"
	var nm := BoxMesh.new(); nm.size = Vector3(1.15, 0.06, 17.5)
	nile.mesh = nm; nile.material_override = nile_mat
	nile.position = Vector3(1.9, 0.03, 0.0)
	nile.rotation_degrees.y = -8.0
	_era_root.add_child(nile)
	_anim_nodes.append(nile)

	# Three Stepped Giza Pyramids with gilded apex caps on western plateau
	for p_cfg in [
		[Vector3(-4.2, 0.0, -3.2), 2.1, 1.85],
		[Vector3(-2.3, 0.0, -4.1), 1.55, 1.38],
		[Vector3(-5.6, 0.0, -1.9), 1.15, 1.05],
	]:
		var pos: Vector3 = p_cfg[0]
		var w: float = p_cfg[1]
		var h: float = p_cfg[2]
		var pyr := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.05; cm.bottom_radius = w; cm.height = h; cm.radial_segments = 4
		pyr.mesh = cm; pyr.material_override = sand_mat
		pyr.position = pos + Vector3(0.0, h * 0.5, 0.0); pyr.rotation_degrees.y = 45.0
		_era_root.add_child(pyr)
		var cap := MeshInstance3D.new()
		var gm := CylinderMesh.new(); gm.top_radius = 0.0; gm.bottom_radius = w * 0.20; gm.height = h * 0.22; gm.radial_segments = 4
		cap.mesh = gm; cap.material_override = gold_cap
		cap.position = pos + Vector3(0.0, h * 0.92, 0.0); cap.rotation_degrees.y = 45.0
		_era_root.add_child(cap)

	# Karnak Colonnade + Luxor Obelisks near lower-right flank
	for ox in [4.2, 5.1]:
		var ob := MeshInstance3D.new()
		var om := CylinderMesh.new(); om.top_radius = 0.10; om.bottom_radius = 0.22; om.height = 1.85; om.radial_segments = 4
		ob.mesh = om; ob.material_override = stone_mat
		ob.position = Vector3(ox, 0.92, 2.4); ob.rotation_degrees.y = 45.0
		_era_root.add_child(ob)
	for cx in range(4):
		var col := MeshInstance3D.new()
		var clm := CylinderMesh.new(); clm.top_radius = 0.16; clm.bottom_radius = 0.18; clm.height = 1.05; clm.radial_segments = 8
		col.mesh = clm; col.material_override = stone_mat
		col.position = Vector3(3.1 + float(cx) * 0.72, 0.52, 0.6)
		_era_root.add_child(col)

	# Oasis palm clusters
	for op in [Vector3(-6.2, 0.0, 1.8), Vector3(-5.6, 0.0, 2.2), Vector3(0.7, 0.0, 3.8)]:
		var tr := MeshInstance3D.new()
		var tm := CylinderMesh.new(); tm.top_radius = 0.06; tm.bottom_radius = 0.10; tm.height = 0.85; tm.radial_segments = 6
		tr.mesh = tm; tr.material_override = palm_trunk; tr.position = op + Vector3(0.0, 0.42, 0.0)
		_era_root.add_child(tr)
		var cr := MeshInstance3D.new()
		var crm := SphereMesh.new(); crm.radius = 0.36; crm.height = 0.24
		cr.mesh = crm; cr.material_override = palm_leaf; cr.position = op + Vector3(0.0, 0.90, 0.0)
		_era_root.add_child(cr)


func _build_rim_empire() -> void:
	_sun.light_color = Color(1.0, 0.86, 0.66)
	_env.ambient_light_color = Color(0.92, 0.80, 0.64)
	var marble := Toon.mat(Color(0.86, 0.82, 0.74), "", 0.0)
	var terracotta := Toon.mat(Color(0.72, 0.32, 0.22), "", 0.0)
	var cypress := Toon.mat(Color(0.20, 0.36, 0.20), "", 0.0)

	# Colosseum Amphitheater Ring
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 1.05; tm.outer_radius = 1.65; tm.rings = 24; tm.ring_segments = 8
	ring.mesh = tm; ring.material_override = marble; ring.position = Vector3(0.2, 0.45, -0.4); ring.scale.y = 1.6
	_era_root.add_child(ring)

	# Roman Aqueduct Arches across northern flank
	for ai in range(6):
		var pier := MeshInstance3D.new()
		var pm := BoxMesh.new(); pm.size = Vector3(0.32, 1.15, 0.36)
		pier.mesh = pm; pier.material_override = marble
		pier.position = Vector3(-5.8 + float(ai) * 0.95, 0.58, -3.8)
		_era_root.add_child(pier)
	var top_span := MeshInstance3D.new()
	var sm := BoxMesh.new(); sm.size = Vector3(5.4, 0.22, 0.42)
	top_span.mesh = sm; top_span.material_override = terracotta
	top_span.position = Vector3(-3.4, 1.20, -3.8)
	_era_root.add_child(top_span)

	# Mediterranean Cypress spires
	for cpos in [Vector3(-4.8, 0.0, 2.2), Vector3(-4.1, 0.0, 2.6), Vector3(4.8, 0.0, -2.0), Vector3(5.3, 0.0, 1.9)]:
		var cy := MeshInstance3D.new()
		var cym := CylinderMesh.new(); cym.top_radius = 0.05; cym.bottom_radius = 0.24; cym.height = 1.35; cym.radial_segments = 7
		cy.mesh = cym; cy.material_override = cypress; cy.position = cpos + Vector3(0.0, 0.67, 0.0)
		_era_root.add_child(cy)


func _build_stredovek_bohemia() -> void:
	_sun.light_color = Color(0.98, 0.90, 0.72)
	_env.ambient_light_color = Color(0.84, 0.80, 0.68)
	var stone := Toon.mat(Color(0.62, 0.56, 0.48), "", 0.0)
	var roof := Toon.mat(Color(0.66, 0.22, 0.16), "", 0.0)
	var pine := Toon.mat(Color(0.18, 0.34, 0.20), "", 0.0)
	var river := StandardMaterial3D.new()
	river.albedo_color = Color(0.20, 0.38, 0.46, 0.82)
	river.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var vltava := MeshInstance3D.new()
	vltava.name = "AnimRiver"
	var rm := BoxMesh.new(); rm.size = Vector3(1.0, 0.05, 16.0)
	vltava.mesh = rm; vltava.material_override = river; vltava.position = Vector3(2.8, 0.03, 0.0); vltava.rotation_degrees.y = 14.0
	_era_root.add_child(vltava)
	_anim_nodes.append(vltava)

	# Royal Bohemian Keep + Karlštejn Towers
	for kpos in [Vector3(3.8, 0.0, -3.2), Vector3(-4.6, 0.0, -1.0)]:
		var keep := MeshInstance3D.new()
		var km := BoxMesh.new(); km.size = Vector3(1.1, 1.25, 0.95)
		keep.mesh = km; keep.material_override = stone; keep.position = kpos + Vector3(0.0, 0.62, 0.0)
		_era_root.add_child(keep)
		var rf := MeshInstance3D.new()
		var rfm := CylinderMesh.new(); rfm.top_radius = 0.04; rfm.bottom_radius = 0.76; rfm.height = 0.72; rfm.radial_segments = 4
		rf.mesh = rfm; rf.material_override = roof; rf.position = kpos + Vector3(0.0, 1.60, 0.0); rf.rotation_degrees.y = 45.0
		_era_root.add_child(rf)

	# Clustered Bohemian pine woodland via MultiMesh
	var tree_spots := [
		Vector3(-5.8, 0.0, 2.2), Vector3(-5.1, 0.0, 2.8), Vector3(-4.3, 0.0, 2.4),
		Vector3(-1.8, 0.0, -4.4), Vector3(-0.9, 0.0, -4.1), Vector3(5.6, 0.0, 1.4), Vector3(6.1, 0.0, 2.1),
	]
	var mm_inst := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cone := CylinderMesh.new(); cone.top_radius = 0.04; cone.bottom_radius = 0.34; cone.height = 1.05; cone.radial_segments = 6
	cone.surface_set_material(0, pine)
	mm.mesh = cone
	mm.instance_count = tree_spots.size()
	for idx in range(tree_spots.size()):
		var t := Transform3D(Basis(), tree_spots[idx] + Vector3(0.0, 0.52, 0.0))
		mm.set_instance_transform(idx, t)
	mm_inst.multimesh = mm
	mm_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_era_root.add_child(mm_inst)


func _build_prohibicia_noir() -> void:
	_sun.light_color = Color(0.58, 0.68, 0.92)
	_sun.light_energy = 0.92
	_env.ambient_light_color = Color(0.24, 0.28, 0.38)
	var deco := Toon.mat(Color(0.18, 0.19, 0.24), "", 0.0)
	var neon := StandardMaterial3D.new()
	neon.albedo_color = Color(1.0, 0.80, 0.32)
	neon.emission_enabled = true
	neon.emission = Color(1.0, 0.72, 0.24)
	neon.emission_energy_multiplier = 1.5

	for b_cfg in [
		[Vector3(-5.4, 0.0, -2.8), 1.1, 2.4, 1.1],
		[Vector3(-4.0, 0.0, -3.4), 0.95, 3.1, 0.95],
		[Vector3(4.8, 0.0, -2.5), 1.15, 2.6, 1.05],
		[Vector3(5.6, 0.0, 2.2), 1.05, 1.85, 1.25],
	]:
		var bp: Vector3 = b_cfg[0]
		var bm := BoxMesh.new(); bm.size = Vector3(float(b_cfg[1]), float(b_cfg[2]), float(b_cfg[3]))
		var b := MeshInstance3D.new(); b.mesh = bm; b.material_override = deco
		b.position = bp + Vector3(0.0, float(b_cfg[2]) * 0.5, 0.0)
		_era_root.add_child(b)
		var win := MeshInstance3D.new()
		var wm := BoxMesh.new(); wm.size = Vector3(float(b_cfg[1]) * 0.65, 0.14, float(b_cfg[3]) * 1.04)
		win.mesh = wm; win.material_override = neon
		win.position = bp + Vector3(0.0, float(b_cfg[2]) * 0.68, 0.0)
		_era_root.add_child(win)


func _process(delta: float) -> void:
	if not visible or UiMotion.is_reduced_motion():
		return
	_time += delta
	for n in _anim_nodes:
		if is_instance_valid(n):
			n.position.y = 0.03 + sin(_time * 1.6) * 0.015
