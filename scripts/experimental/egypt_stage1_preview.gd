class_name EgyptStage1Preview
extends Node3D

## Dedicated Stage 1 Egypt Regional Environment Prototype Preview Scene.
## Inspects multi-LOD terrain, Giza Monuments, Sphinx, Valley Temple, Harbor Quay,
## curved Feluccas, Nile hamlet, dense MultiMesh palm groves, papyrus reeds & flow water.

const ASSET_DIR := "res://assets/models/environments/egypt_stage1"
const TEX_DIR := "res://assets/textures/environments/egypt_stage1"
const TERRAIN_SHADER := preload("res://shaders/egypt_stage1_terrain.gdshader")
const WATER_SHADER := preload("res://shaders/egypt_stage1_nile_water.gdshader")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")

const CAMERA_PRESETS: Array[Dictionary] = [
	{"name": "1: High Regional Overview", "pivot": Vector3(-8.0, 1.8, -4.0), "yaw": 24.0, "pitch": 27.0, "dist": 68.0},
	{"name": "2: Nile Valley & Giza Causeway", "pivot": Vector3(-18.0, 2.2, 2.0), "yaw": 54.0, "pitch": 25.0, "dist": 38.0},
	{"name": "3: Great Pyramid & Sphinx Hero", "pivot": Vector3(-22.5, 3.6, 3.6), "yaw": 54.0, "pitch": 19.0, "dist": 25.0},
	{"name": "4: Close-Up Sahara Dunes & Strata", "pivot": Vector3(-40.0, 5.2, 34.0), "yaw": 122.0, "pitch": 22.0, "dist": 20.0},
	{"name": "5: Nile Flow Water, Quay & Felucca", "pivot": Vector3(-4.2, 0.8, -1.2), "yaw": 62.0, "pitch": 20.0, "dist": 15.5},
]

@onready var _cam: Camera3D = $Camera3D
@onready var _sun: DirectionalLight3D = $SunLight
@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _hud_layer: CanvasLayer = $HudLayer
@onready var _hud_label: Label = $HudLayer/TelemetryPanel/Margin/TelemetryLabel

var _pivot: Vector3 = Vector3(-8.0, 1.5, -2.0)
var _yaw_deg: float = 26.0
var _pitch_deg: float = 34.0
var _dist: float = 76.0
var _preset_idx: int = 0

var _dragging_orbit: bool = false
var _dragging_pan: bool = false
var _cold_load_ms: float = 0.0
var _prewarm_ms: float = 0.0
var _mat_cache: Dictionary = {}
var _tex_cache: Dictionary = {}
var _water_mat: ShaderMaterial = null
var _terrain_mat: ShaderMaterial = null
var _clouds_root: Node3D = null
var _time: float = 0.0
var _fps_accum: float = 0.0
var _fps_frames: int = 0
var _last_fps: float = 0.0


func _ready() -> void:
	_setup_sky_atmosphere()
	var t_pre0 := Time.get_ticks_usec()
	_prewarm_textures_async()
	_prewarm_ms = float(Time.get_ticks_usec() - t_pre0) / 1000.0

	var t_load0 := Time.get_ticks_usec()
	_build_environment_geometry()
	_cold_load_ms = float(Time.get_ticks_usec() - t_load0) / 1000.0

	apply_camera_preset(0)


func _tex(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name]
	var p := "%s/%s" % [TEX_DIR, name]
	var t := ResourceLoader.load(p) as Texture2D
	_tex_cache[name] = t
	return t


func _prewarm_textures_async() -> void:
	var mgr := WorldResourceManager.shared()
	var paths: Array[String] = []
	for fname in [
		"egypt_dune_sand_albedo.png", "egypt_dune_sand_normal.png",
		"egypt_nile_fertile_albedo.png", "egypt_nile_fertile_normal.png",
		"egypt_bedrock_strata_albedo.png", "egypt_bedrock_strata_normal.png",
		"egypt_wet_silt_albedo.png", "egypt_wet_silt_normal.png",
		"egypt_limestone_ashlar_albedo.png", "egypt_limestone_ashlar_normal.png",
		"egypt_mudbrick_adobe_albedo.png", "egypt_mudbrick_adobe_normal.png",
		"egypt_lapis_gold_frieze_albedo.png", "egypt_lapis_gold_frieze_normal.png",
		"egypt_palm_frond_albedo.png", "egypt_palm_frond_normal.png",
	]:
		var full_p := "%s/%s" % [TEX_DIR, fname]
		paths.append(full_p)
		_tex(fname)
	mgr.request_batch_async("egypt_stage1_preview", paths, WorldResourceManager.TIER_2_ACTIVE_REGION, "antika")


func _setup_sky_atmosphere() -> void:
	if _world_env == null:
		return
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.14, 0.34, 0.62)
	sky_mat.sky_horizon_color = Color(0.82, 0.72, 0.56)
	sky_mat.ground_bottom_color = Color(0.46, 0.36, 0.24)
	sky_mat.ground_horizon_color = Color(0.76, 0.64, 0.46)
	sky_mat.sun_angle_max = 2.5
	sky_mat.sun_curve = 0.25
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.47, 0.36)
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.94
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.68, 0.52)
	env.fog_density = 0.0032
	env.fog_sky_affect = 0.38
	_world_env.environment = env


func _load_glb(fname: String) -> Node3D:
	var path := "%s/%s" % [ASSET_DIR, fname]
	var ps := ResourceLoader.load(path) as PackedScene
	if ps == null:
		push_error("EgyptStage1Preview: failed loading " + path)
		return null
	return ps.instantiate() as Node3D


func _extract_mesh_and_mat(root: Node, target_substr: String = "") -> Dictionary:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null and (target_substr.is_empty() or target_substr in mi.name.to_lower()):
				return {"mesh": mi.mesh, "mat": mi.get_active_material(0)}
		for ch in cur.get_children():
			stack.append(ch)
	return {}


func _make_terrain_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TERRAIN_SHADER
	m.set_shader_parameter("tex_fertile", _tex("egypt_nile_fertile_albedo.png"))
	m.set_shader_parameter("norm_fertile", _tex("egypt_nile_fertile_normal.png"))
	m.set_shader_parameter("tex_dune", _tex("egypt_dune_sand_albedo.png"))
	m.set_shader_parameter("norm_dune", _tex("egypt_dune_sand_normal.png"))
	m.set_shader_parameter("tex_bedrock", _tex("egypt_bedrock_strata_albedo.png"))
	m.set_shader_parameter("norm_bedrock", _tex("egypt_bedrock_strata_normal.png"))
	m.set_shader_parameter("tex_wet", _tex("egypt_wet_silt_albedo.png"))
	m.set_shader_parameter("norm_wet", _tex("egypt_wet_silt_normal.png"))
	m.set_shader_parameter("macro_scale", 0.075)
	m.set_shader_parameter("micro_scale", 0.40)
	m.set_shader_parameter("normal_depth", 1.15)
	m.set_shader_parameter("woodcut_ink", 0.24)
	_terrain_mat = m
	return m


func _make_water_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WATER_SHADER
	_water_mat = m
	return m


func _slot_material(slot_name: String) -> Material:
	var key := slot_name.to_lower()
	if _mat_cache.has(key):
		return _mat_cache[key]

	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.normal_scale = 0.85

	if "lapis" in key:
		mat.albedo_texture = _tex("egypt_lapis_gold_frieze_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = _tex("egypt_lapis_gold_frieze_normal.png")
		mat.albedo_color = Color(0.95, 0.94, 0.90)
		mat.roughness = 0.52
		mat.metallic = 0.12
		mat.uv1_scale = Vector3(1.5, 1.5, 1.5)
	elif "limestone_smooth" in key or "smooth" in key:
		mat.albedo_texture = _tex("egypt_limestone_ashlar_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = _tex("egypt_limestone_ashlar_normal.png")
		mat.albedo_color = Color(0.92, 0.86, 0.72)
		mat.roughness = 0.72
		mat.uv1_scale = Vector3(1.4, 1.4, 1.4)
	elif "limestone" in key:
		mat.albedo_texture = _tex("egypt_limestone_ashlar_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = _tex("egypt_limestone_ashlar_normal.png")
		mat.albedo_color = Color(0.84, 0.76, 0.60)
		mat.roughness = 0.82
		mat.uv1_scale = Vector3(1.6, 1.6, 1.6)
	elif "sandstone" in key:
		mat.albedo_texture = _tex("egypt_limestone_ashlar_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = _tex("egypt_limestone_ashlar_normal.png")
		mat.albedo_color = Color(0.82, 0.66, 0.42)
		mat.roughness = 0.85
		mat.uv1_scale = Vector3(1.5, 1.5, 1.5)
	elif "mudbrick" in key:
		mat.albedo_texture = _tex("egypt_mudbrick_adobe_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = _tex("egypt_mudbrick_adobe_normal.png")
		mat.albedo_color = Color(0.88, 0.80, 0.68)
		mat.roughness = 0.90
		mat.uv1_scale = Vector3(1.8, 1.8, 1.8)
	elif "palm_frond" in key or "frond" in key:
		mat.albedo_texture = _tex("egypt_palm_frond_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = _tex("egypt_palm_frond_normal.png")
		mat.albedo_color = Color(0.94, 0.96, 0.88)
		mat.roughness = 0.78
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif "palm_trunk" in key or "trunk" in key or "wood" in key:
		mat.albedo_texture = _tex("egypt_bedrock_strata_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = _tex("egypt_bedrock_strata_normal.png")
		mat.albedo_color = Color(0.46, 0.31, 0.19)
		mat.roughness = 0.88
	elif "gold" in key:
		mat.albedo_color = Color(0.94, 0.76, 0.28)
		mat.metallic = 0.82
		mat.roughness = 0.28
	elif "bronze" in key:
		mat.albedo_color = Color(0.54, 0.36, 0.18)
		mat.metallic = 0.76
		mat.roughness = 0.38
	elif "granite" in key:
		mat.albedo_texture = _tex("egypt_bedrock_strata_albedo.png")
		mat.albedo_color = Color(0.56, 0.28, 0.22)
		mat.roughness = 0.68
	elif "ember" in key or "glow" in key:
		mat.albedo_color = Color(1.0, 0.78, 0.28)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.62, 0.16)
		mat.emission_energy_multiplier = 2.8
	elif "sail" in key:
		mat.albedo_color = Color(0.89, 0.83, 0.69)
		mat.roughness = 0.94
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif "terracotta" in key:
		mat.albedo_color = Color(0.74, 0.32, 0.18)
		mat.roughness = 0.82
	elif "dark_void" in key or "void" in key:
		mat.albedo_color = Color(0.05, 0.04, 0.03)
		mat.roughness = 0.96
	elif "date_fruit" in key:
		mat.albedo_color = Color(0.84, 0.50, 0.12)
		mat.roughness = 0.58
	elif "reed" in key or "acacia" in key:
		mat.albedo_texture = _tex("egypt_palm_frond_albedo.png")
		mat.albedo_color = Color(0.84, 0.90, 0.74) if "reed" in key else Color(0.76, 0.78, 0.54)
		mat.roughness = 0.84
	elif "cloud" in key:
		var cmat := ShaderMaterial.new()
		cmat.shader = preload("res://shaders/egypt_stage1_cloud.gdshader")
		_mat_cache[key] = cmat
		return cmat
	else:
		mat.albedo_color = Color(0.78, 0.68, 0.52)

	_mat_cache[key] = mat
	return mat


func _apply_node_materials(node: Node, custom_mat: Material = null, lod_begin: float = 0.0, lod_end: float = 0.0, shadow_on: bool = true) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow_on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if lod_end > 0.0 or lod_begin > 0.0:
			mi.visibility_range_begin = lod_begin
			mi.visibility_range_end = lod_end
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if custom_mat != null:
			mi.material_override = custom_mat
		elif mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var m := mi.get_active_material(si)
				var sname: String = m.resource_name if (m != null and not m.resource_name.is_empty()) else String(mi.name)
				mi.set_surface_override_material(si, _slot_material(sname))
	for ch in node.get_children():
		_apply_node_materials(ch, custom_mat, lod_begin, lod_end, shadow_on)


func _build_environment_geometry() -> void:
	var t_mat := _make_terrain_mat()
	var w_mat := _make_water_mat()

	# Terrain LOD0 (0..58m) + LOD1 (58..240m)
	var ter0 := _load_glb("egypt_terrain_lod0.glb")
	if ter0 != null:
		_apply_node_materials(ter0, t_mat, 0.0, 62.0, false)
		add_child(ter0)
	var ter1 := _load_glb("egypt_terrain_lod1.glb")
	if ter1 != null:
		_apply_node_materials(ter1, t_mat, 62.0, 320.0, false)
		add_child(ter1)

	# Stylized Flowing Nile Water
	var water := _load_glb("egypt_nile_water.glb")
	if water != null:
		_apply_node_materials(water, w_mat, 0.0, 0.0, false)
		add_child(water)

	# Hero Monuments LOD0 (0..64m) + LOD1 (64..260m)
	var hero0 := _load_glb("egypt_landmarks_hero_lod0.glb")
	if hero0 != null:
		_apply_node_materials(hero0, null, 0.0, 64.0, true)
		add_child(hero0)
	var hero1 := _load_glb("egypt_landmarks_hero_lod1.glb")
	if hero1 != null:
		_apply_node_materials(hero1, null, 64.0, 320.0, true)
		add_child(hero1)

	# Instanced MultiMesh scatter from terrain-baked manifest
	var mf := FileAccess.open("%s/egypt_scatter_manifest.json" % ASSET_DIR, FileAccess.READ)
	if mf == null:
		push_error("Missing egypt_scatter_manifest.json")
		return
	var parsed: Variant = JSON.parse_string(mf.get_as_text())
	mf.close()
	if not (parsed is Dictionary):
		return
	var manifest := parsed as Dictionary

	_spawn_palm_multimesh("egypt_palm_a_lod0.glb", "egypt_palm_a_lod1.glb", manifest.get("palm_a", []))
	_spawn_palm_multimesh("egypt_palm_b_lod0.glb", "egypt_palm_b_lod1.glb", manifest.get("palm_b", []))
	_spawn_simple_multimesh("egypt_reeds.glb", manifest.get("reeds", []), 0.0, 95.0, false, false)
	_spawn_simple_multimesh("egypt_acacia_scrub.glb", manifest.get("acacia_scrub", []), 0.0, 140.0, true, false)
	_build_horizon_apron()
	_spawn_clouds(manifest.get("clouds", []))


func _build_horizon_apron() -> void:
	# Distant outer desert & meandering northern Nile fade beyond -70..+70m so overview blends seamlessly into haze
	var pm := PlaneMesh.new()
	pm.size = Vector2(620.0, 620.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tex("egypt_dune_sand_albedo.png")
	mat.albedo_color = Color(0.42, 0.34, 0.24)
	mat.roughness = 0.96
	mat.uv1_scale = Vector3(28.0, 28.0, 28.0)
	var apr := MeshInstance3D.new()
	apr.name = "DistantHorizonApron"
	apr.mesh = pm
	apr.material_override = mat
	apr.position = Vector3(0.0, -0.55, 0.0)
	apr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(apr)

	# Curved meandering northern Nile delta continuation fading smoothly into the horizon haze
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 24
	var rows: Array = []
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var gz := lerpf(-68.5, -230.0, t)
		var rx := 7.6 * sin(gz * 0.046) + 2.9 * cos(gz * 0.092 - 0.55) - 1.5
		var hw := 12.2 + t * 24.0
		var fade := clampf(1.0 - smoothstep(0.15, 0.92, t), 0.0, 1.0)
		rows.append([
			Vector3(rx - hw, -0.06, gz), Vector2(0.0, t), Color(0.11, 0.40, 0.44, fade),
			Vector3(rx, -0.06, gz), Vector2(0.5, t), Color(0.04, 0.24, 0.38, fade),
			Vector3(rx + hw, -0.06, gz), Vector2(1.0, t), Color(0.11, 0.40, 0.44, fade),
		])
	for i in range(steps):
		var r0: Array = rows[i]
		var r1: Array = rows[i + 1]
		for seg in [0, 3]:
			st.set_color(r0[seg + 2]); st.set_uv(r0[seg + 1]); st.set_normal(Vector3.UP); st.add_vertex(r0[seg])
			st.set_color(r1[seg + 5]); st.set_uv(r1[seg + 4]); st.set_normal(Vector3.UP); st.add_vertex(r1[seg + 3])
			st.set_color(r0[seg + 5]); st.set_uv(r0[seg + 4]); st.set_normal(Vector3.UP); st.add_vertex(r0[seg + 3])
			st.set_color(r0[seg + 2]); st.set_uv(r0[seg + 1]); st.set_normal(Vector3.UP); st.add_vertex(r0[seg])
			st.set_color(r1[seg + 2]); st.set_uv(r1[seg + 1]); st.set_normal(Vector3.UP); st.add_vertex(r1[seg])
			st.set_color(r1[seg + 5]); st.set_uv(r1[seg + 4]); st.set_normal(Vector3.UP); st.add_vertex(r1[seg + 3])
	var rmat := StandardMaterial3D.new()
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.vertex_color_use_as_albedo = true
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.albedo_color = Color(1.0, 1.0, 1.0)
	rmat.roughness = 0.28
	var nm := MeshInstance3D.new()
	nm.name = "DistantNileDeltaRibbon"
	nm.mesh = st.commit()
	nm.material_override = rmat
	nm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nm)


func _spawn_palm_multimesh(glb_lod0: String, glb_lod1: String, items: Array) -> void:
	if items.is_empty():
		return
	var n0 := _load_glb(glb_lod0)
	var n1 := _load_glb(glb_lod1)
	if n0 == null or n1 == null:
		return

	for pair in [["trunk", "palm_trunk"], ["dates", "date_fruit"], ["frond", "palm_frond"]]:
		var sub_key: String = pair[0]
		var mat_key: String = pair[1]
		var info0 := _extract_mesh_and_mat(n0, sub_key)
		var info1 := _extract_mesh_and_mat(n1, sub_key)
		if info0.has("mesh"):
			_add_mm_layer(info0["mesh"] as Mesh, _slot_material(mat_key), items, 0.0, 56.0, sub_key == "trunk")
		if info1.has("mesh"):
			_add_mm_layer(info1["mesh"] as Mesh, _slot_material(mat_key), items, 56.0, 260.0, false)
	n0.free()
	n1.free()


func _spawn_simple_multimesh(glb_name: String, items: Array, vis_b: float, vis_e: float, cast_shd: bool, collect_all: bool) -> void:
	if items.is_empty():
		return
	var n := _load_glb(glb_name)
	if n == null:
		return
	var stack: Array[Node] = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				var m := mi.get_active_material(0)
				var sname: String = m.resource_name if (m != null and not m.resource_name.is_empty()) else String(mi.name)
				_add_mm_layer(mi.mesh, _slot_material(sname), items, vis_b, vis_e, cast_shd)
		for ch in cur.get_children():
			stack.append(ch)
	n.free()


func _add_mm_layer(mesh_res: Mesh, mat: Material, items: Array, vis_begin: float, vis_end: float, cast_shd: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh_res
	mm.instance_count = items.size()
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var p_arr: Array = it.get("pos", [0.0, 0.0, 0.0])
		var pos := Vector3(float(p_arr[0]), float(p_arr[1]), float(p_arr[2]))
		var rot_y := float(it.get("rot_y", 0.0))
		var sc_raw: Variant = it.get("scale", 1.0)
		var sc := Vector3.ONE * float(sc_raw) if not (sc_raw is Array) else Vector3(float(sc_raw[0]), float(sc_raw[1]), float(sc_raw[2]))
		var xf := Transform3D(Basis().rotated(Vector3.UP, rot_y).scaled(sc), pos)
		mm.set_instance_transform(i, xf)

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shd else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mmi.visibility_range_begin = vis_begin
		mmi.visibility_range_end = vis_end
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(mmi)


func _spawn_clouds(items: Array) -> void:
	_clouds_root = Node3D.new()
	_clouds_root.name = "HorizonCloudFraming"
	add_child(_clouds_root)
	var tpl := _load_glb("egypt_cloud_bank.glb")
	if tpl == null:
		return
	var info := _extract_mesh_and_mat(tpl)
	var mesh_res: Mesh = info.get("mesh", null) as Mesh
	tpl.free()
	if mesh_res == null:
		return
	var mat := _slot_material("cloud")
	for it in items:
		var inst := MeshInstance3D.new()
		inst.mesh = mesh_res
		inst.material_override = mat
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var p_arr: Array = it.get("pos", [0.0, 12.0, 0.0])
		var s_arr: Array = it.get("scale", [1.6, 1.0, 1.4])
		inst.position = Vector3(float(p_arr[0]), float(p_arr[1]), float(p_arr[2]))
		inst.rotation.y = float(it.get("rot_y", 0.0))
		inst.scale = Vector3(float(s_arr[0]), float(s_arr[1]), float(s_arr[2]))
		_clouds_root.add_child(inst)


func apply_camera_preset(idx: int) -> void:
	_preset_idx = posmod(idx, CAMERA_PRESETS.size())
	var p: Dictionary = CAMERA_PRESETS[_preset_idx]
	_pivot = p["pivot"] as Vector3
	_yaw_deg = float(p["yaw"])
	_pitch_deg = float(p["pitch"])
	_dist = float(p["dist"])
	_update_camera()


func set_hud_visible(vis: bool) -> void:
	if is_instance_valid(_hud_layer):
		_hud_layer.visible = vis


func _update_camera() -> void:
	if not is_instance_valid(_cam):
		return
	var yaw := deg_to_rad(_yaw_deg)
	var pitch := deg_to_rad(clampf(_pitch_deg, 6.0, 82.0))
	var dir := Vector3(
		cos(pitch) * sin(yaw),
		sin(pitch),
		cos(pitch) * cos(yaw)
	)
	_cam.position = _pivot + dir * _dist
	_cam.look_at(_pivot, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_orbit = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging_pan = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(6.5, _dist * 0.90)
			_update_camera()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(115.0, _dist * 1.11)
			_update_camera()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging_orbit:
			_yaw_deg -= mm.relative.x * 0.35
			_pitch_deg = clampf(_pitch_deg + mm.relative.y * 0.28, 6.0, 82.0)
			_update_camera()
		elif _dragging_pan:
			var yaw := deg_to_rad(_yaw_deg)
			var right := Vector3(cos(yaw), 0.0, -sin(yaw))
			var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
			var sp := _dist * 0.0022
			_pivot += (-right * mm.relative.x + fwd * mm.relative.y) * sp
			_pivot.x = clampf(_pivot.x, -56.0, 56.0)
			_pivot.z = clampf(_pivot.z, -56.0, 56.0)
			_update_camera()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		var kc := (event as InputEventKey).keycode
		if kc >= KEY_1 and kc <= KEY_5:
			apply_camera_preset(kc - KEY_1)
		elif kc == KEY_H and is_instance_valid(_hud_layer):
			_hud_layer.visible = not _hud_layer.visible


func _process(delta: float) -> void:
	_time += delta
	_fps_accum += delta
	_fps_frames += 1
	if _fps_accum >= 0.4:
		_last_fps = float(_fps_frames) / _fps_accum
		_fps_accum = 0.0
		_fps_frames = 0

	if is_instance_valid(_clouds_root):
		_clouds_root.rotation.y = sin(_time * 0.025) * 0.035

	var step := delta * 24.0
	var moved := false
	var yaw := deg_to_rad(_yaw_deg)
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	if Input.is_key_pressed(KEY_W):
		_pivot += fwd * step; moved = true
	if Input.is_key_pressed(KEY_S):
		_pivot -= fwd * step; moved = true
	if Input.is_key_pressed(KEY_A):
		_pivot -= right * step; moved = true
	if Input.is_key_pressed(KEY_D):
		_pivot += right * step; moved = true
	if moved:
		_pivot.x = clampf(_pivot.x, -56.0, 56.0)
		_pivot.z = clampf(_pivot.z, -56.0, 56.0)
		_update_camera()

	if is_instance_valid(_hud_label) and _hud_layer.visible:
		var pname := String(CAMERA_PRESETS[_preset_idx].get("name", ""))
		var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var vram := float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
		_hud_label.text = (
			"STAGE 1 PROTOTYPE: EGYPT REGIONAL ENVIRONMENT\n"
			+ "View [%s] | Cold Load: %.1f ms | Async Prewarm: %.2f ms\n" % [pname, _cold_load_ms, _prewarm_ms]
			+ "FPS: %.0f | Draw Calls: %d | VRAM: %.1f MB\n" % [_last_fps, dc, vram]
			+ "Controls: Keys [1..5] Views | LMB Orbit | RMB/WASD Pan | Wheel Zoom | [H] Hide HUD"
		)
