extends SceneTree

const RelicMesh := preload("res://scripts/relic_mesh_factory.gd")
const Toon := preload("res://scripts/toon_style.gd")

const OUT_DIR := "C:/Users/arnos/.gemini/antigravity/brain/7f5a7ecb-3428-465f-896a-bb95771f2800/scratch/renders_3d"

var _vp: SubViewport
var _cam: Camera3D
var _stage: Node3D
var _jobs: Array[Dictionary] = []
var _job_idx: int = 0
var _settle_frames: int = 0


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_setup")


func _setup() -> void:
	var root := get_root()
	_vp = SubViewport.new()
	_vp.size = Vector2i(512, 512)
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.24, 0.20)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.90, 0.72)
	key.light_energy = 1.95
	key.rotation_degrees = Vector3(-42.0, 36.0, 0.0)
	_vp.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.56, 0.68, 0.92)
	fill.light_energy = 0.85
	fill.rotation_degrees = Vector3(-18.0, -138.0, 0.0)
	_vp.add_child(fill)

	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.76, 0.36)
	rim.light_energy = 1.15
	rim.rotation_degrees = Vector3(24.0, 155.0, 0.0)
	_vp.add_child(rim)

	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.near = 0.02
	_cam.far = 40.0
	_vp.add_child(_cam)

	_stage = Node3D.new()
	_vp.add_child(_stage)

	_enqueue_jobs()
	set_pause(false)
	process_frame.connect(_on_frame)


func _enqueue_jobs() -> void:
	var trelics := [
		["TRELIC_ASH_GLASS", Color(0.92, 0.74, 0.30)],
		["TRELIC_BLOOD_SEAL", Color(0.86, 0.24, 0.24)],
		["TRELIC_CENSER", Color(0.92, 0.62, 0.24)],
		["TRELIC_GOLD_SCALES", Color(0.95, 0.78, 0.28)],
		["TRELIC_HOLLOW_MASK", Color(0.88, 0.82, 0.70)],
		["TRELIC_IRON_CHAIN", Color(0.72, 0.78, 0.86)],
		["TRELIC_PHOENIX_BOX", Color(0.96, 0.52, 0.20)],
		["TRELIC_SOUL_BELL", Color(0.68, 0.82, 0.92)],
		["TRELIC_STAR_BOW", Color(0.54, 0.74, 0.96)],
		["TRELIC_WAR_HORN", Color(0.92, 0.70, 0.28)],
	]
	for tr in trelics:
		_jobs.append({"kind": "relic", "id": tr[0], "col": tr[1], "out": "relic_%s.png" % tr[0], "yaw": 26.0, "pitch": 18.0})

	var relics_extra := [
		["REL_ROYAL", Color(0.94, 0.76, 0.26), 24.0, 22.0],
		["REL_IRON_BOOT", Color(0.66, 0.72, 0.80), 34.0, 14.0],
		["REL_SEVEN_GRIMOIRE", Color(0.62, 0.48, 0.84), 22.0, 24.0],
		["REL_OVERCHARGE", Color(0.48, 0.76, 0.94), 24.0, 14.0],
		["REL_KNUCKLE", Color(0.90, 0.84, 0.70), 28.0, 22.0],
		["REL_PHOENIX_F", Color(0.96, 0.50, 0.18), 22.0, 16.0],
		["REL_RED_SEAL", Color(0.86, 0.22, 0.20), 18.0, 28.0],
		["REL_WOODCUTTER", Color(0.82, 0.64, 0.34), 26.0, 14.0],
		["REL_GREEN_CANOPY", Color(0.32, 0.68, 0.44), 16.0, 14.0],
		["REL_MERCHANT_LEDGER", Color(0.90, 0.72, 0.28), 22.0, 24.0],
		["REL_PRSI_PURIST", Color(0.88, 0.68, 0.28), 28.0, 18.0],
	]
	for rx in relics_extra:
		_jobs.append({"kind": "relic", "id": rx[0], "col": rx[1], "out": "relic_%s.png" % rx[0], "yaw": rx[2], "pitch": rx[3]})

	var swords := [
		["SWORD_CRIMSON", Color(0.92, 0.26, 0.28)],
		["SWORD_DRAGON", Color(0.94, 0.56, 0.20)],
		["SWORD_GILDED", Color(0.96, 0.80, 0.28)],
		["SWORD_IRON", Color(0.76, 0.82, 0.88)],
		["SWORD_RUNE", Color(0.56, 0.78, 0.94)],
	]
	for sw in swords:
		_jobs.append({"kind": "sword", "id": sw[0], "col": sw[1], "out": "relic_%s.png" % sw[0]})

	# Shop props (sculpted medieval 3D curios + Blender hero props)
	_jobs.append({"kind": "glb", "path": "res://assets/models/shop_bell.glb", "out": "shop_bell.png", "yaw": 22.0, "pitch": 16.0, "tint": Color(0.92, 0.74, 0.28)})
	_jobs.append({"kind": "glb", "path": "res://assets/models/power_heroes/power_oracle_eye.glb", "out": "shop_eye.png", "yaw": 12.0, "pitch": 10.0, "tint": Color.WHITE})
	_jobs.append({"kind": "glb", "path": "res://assets/models/power_heroes/power_midas_gauntlet.glb", "out": "shop_gauntlet.png", "yaw": 28.0, "pitch": 14.0, "tint": Color.WHITE})
	_jobs.append({"kind": "glb", "path": "res://assets/models/power_heroes/power_mirror_gate.glb", "out": "shop_mirror.png", "yaw": 18.0, "pitch": 10.0, "tint": Color.WHITE})
	_jobs.append({"kind": "glb", "path": "res://assets/models/phial_ignis.glb", "out": "shop_phial.png", "yaw": 22.0, "pitch": 14.0, "tint": Color.WHITE})
	_jobs.append({"kind": "glb", "path": "res://assets/models/lobby_options/settings_desk_ledger.glb", "out": "shop_scroll.png", "yaw": 24.0, "pitch": 36.0, "tint": Color.WHITE})
	_jobs.append({"kind": "shop3d", "id": "key", "col": Color(0.92, 0.74, 0.28), "out": "shop_key.png", "yaw": 20.0, "pitch": 12.0})
	_jobs.append({"kind": "shop3d", "id": "urn", "col": Color(0.88, 0.54, 0.24), "out": "shop_urn.png", "yaw": 24.0, "pitch": 18.0})
	_jobs.append({"kind": "shop3d", "id": "whetstone", "col": Color(0.76, 0.82, 0.88), "out": "shop_whetstone.png", "yaw": 28.0, "pitch": 20.0})

	# MP Icon 3D Props
	_jobs.append({"kind": "glb", "path": "res://assets/models/ghost_skull.glb", "out": "mp_ghost.png", "yaw": 18.0, "pitch": 8.0, "tint": Color(0.78, 0.86, 0.92)})
	_jobs.append({"kind": "glb", "path": "res://assets/models/lobby_options/settings_hourglass.glb", "out": "mp_chronos.png", "yaw": 22.0, "pitch": 14.0, "tint": Color.WHITE})
	_jobs.append({"kind": "glb", "path": "res://assets/models/power_heroes/power_royal_crown.glb", "out": "mp_overdrive.png", "yaw": 20.0, "pitch": 22.0, "tint": Color.WHITE})
	_jobs.append({"kind": "glb", "path": "res://assets/models/power_heroes/power_chronos_astrolabe.glb", "out": "mp_grand_seal.png", "yaw": 16.0, "pitch": 16.0, "tint": Color.WHITE})


func _spawn_current_job() -> void:
	for ch in _stage.get_children():
		ch.queue_free()
	var j: Dictionary = _jobs[_job_idx]
	var kind: String = str(j["kind"])
	var model: Node3D = null

	if kind == "relic":
		model = RelicMesh.build_relic_3d_mesh(str(j["id"]), j["col"])
		# Strip flat coaster base & emissive halo ring so icon shows pure sculpted artifact silhouette
		var spin := model.find_child("SpinPivot", true, false) as Node3D
		if spin != null:
			spin.get_parent().remove_child(spin)
			model.queue_free()
			model = spin
			model.position = Vector3.ZERO
		# Hide flame/smoke particles if any live particle nodes inside
		for p in model.find_children("*", "GPUParticles3D", true, false):
			p.visible = false
		for cp in model.find_children("*", "CPUParticles3D", true, false):
			cp.visible = false
		model.rotation_degrees = Vector3(0.0, float(j.get("yaw", 24.0)), 0.0)
	elif kind == "sword":
		model = RelicMesh.build_sword_3d_mesh(str(j["id"]), {"trail_col": j["col"]})
		model.rotation_degrees = Vector3(4.0, 22.0, -42.0)
	elif kind == "shop3d":
		model = RelicMesh.build_medieval_shop_item_3d(str(j["id"]), j["col"])
		RelicMesh._apply_woodcut_ink_outline(model, 0.004)
		model.rotation_degrees = Vector3(0.0, float(j.get("yaw", 22.0)), 0.0)
	elif kind == "glb":
		var gpath := str(j["path"])
		model = RelicMesh._load_glb(gpath)
		if model != null:
			var plume := model.find_child("IgnitedPlume", true, false) as Node3D
			if plume != null:
				plume.visible = false
			if "power_heroes/" in gpath:
				_apply_hero_glb_handdrawn(model, gpath)
			else:
				RelicMesh._apply_woodcut_ink_outline(model, 0.005)
			model.rotation_degrees = Vector3(0.0, float(j.get("yaw", 20.0)), 0.0)

	if model == null:
		return
	_stage.add_child(model)

	# Compute exact world AABB of all visible meshes and fit camera tightly
	var bounds := _compute_aabb(model)
	var center := bounds.get_center()
	var extent := bounds.size.length()
	if extent < 0.02:
		extent = 0.25
	var zoom_f := 0.72 if kind == "sword" else 1.16
	var pitch_rad := deg_to_rad(float(j.get("pitch", 18.0)))
	var dist := (extent * 0.54) / tan(deg_to_rad(_cam.fov * 0.5)) * zoom_f
	var cam_off := Vector3(0.0, sin(pitch_rad), cos(pitch_rad)) * dist
	_cam.look_at_from_position(center + cam_off, center, Vector3.UP)


func _apply_hero_glb_handdrawn(root: Node3D, gpath: String) -> void:
	var brass_m := RelicMesh._make_handdrawn_mat(
		"res://assets/textures/relics/goblet_gold_ink.png",
		Color(1.04, 0.86, 0.42), Color(0.22, 0.13, 0.04),
		0.58, 50.0, 0.82, 28.0, 0.58, 0.0009, Vector2.ONE, 0.82,
		Color(0.06, 0.04, 0.01), "res://assets/textures/relics/relic_metal_normal.png"
	)
	var bronze_m := RelicMesh._make_handdrawn_mat(
		"res://assets/textures/relics/cracked_bronze_ink.png",
		Color(0.84, 0.66, 0.40), Color(0.14, 0.08, 0.04),
		0.68, 52.0, 0.72, 26.0, 0.54, 0.0009, Vector2.ONE, 0.84,
		Color.BLACK, "res://assets/textures/relics/relic_metal_normal.png"
	)
	var steel_m := RelicMesh._make_handdrawn_mat(
		"res://assets/textures/relics/forged_steel_ink.png",
		Color(0.70, 0.74, 0.80), Color(0.14, 0.16, 0.22),
		0.62, 50.0, 0.86, 30.0, 0.58, 0.0009, Vector2.ONE, 0.78,
		Color.BLACK, "res://assets/textures/relics/relic_metal_normal.png"
	)
	var crimson_m := RelicMesh._make_handdrawn_mat(
		"res://assets/textures/relics/blood_wine_ink.png",
		Color(0.92, 0.24, 0.24), Color(0.24, 0.04, 0.05),
		0.36, 34.0, 0.88, 32.0, 0.64, 0.0008, Vector2.ONE, 0.55,
		Color(0.28, 0.04, 0.04)
	)
	var indigo_m := RelicMesh._make_handdrawn_mat(
		"res://assets/textures/relics/rune_glyph_ink.png",
		Color(0.58, 0.72, 0.90), Color(0.12, 0.18, 0.34),
		0.40, 36.0, 0.82, 28.0, 0.60, 0.0008, Vector2.ONE, 0.52,
		Color(0.10, 0.18, 0.36)
	)
	var idx := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var nm := mi.name.to_lower()
			if "eye" in gpath:
				if "iris" in nm or "pupil" in nm or "orb" in nm or idx == 1:
					mi.material_override = indigo_m
				elif "lid" in nm or "wing" in nm or "frame" in nm or idx == 0:
					mi.material_override = brass_m
				else:
					mi.material_override = bronze_m
			elif "gauntlet" in gpath:
				mi.material_override = steel_m if (idx % 2 == 0) else brass_m
			elif "mirror" in gpath:
				if "glass" in nm or "mirror" in nm or idx == 1:
					mi.material_override = indigo_m
				else:
					mi.material_override = bronze_m
			elif "crown" in gpath:
				if "velvet" in nm or "cushion" in nm:
					mi.material_override = crimson_m
				elif "gem" in nm or "jewel" in nm:
					mi.material_override = crimson_m
				else:
					mi.material_override = brass_m
			else:
				mi.material_override = brass_m if (idx % 2 == 0) else bronze_m
			idx += 1
		for ch in cur.get_children():
			stack.append(ch)


func _compute_aabb(node: Node3D) -> AABB:
	var has_b := false
	var acc := AABB()
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.visible and mi.mesh != null:
				var lb := mi.mesh.get_aabb()
				var xf := _rel_xform(mi, _stage)
				var mb := xf * lb
				if not has_b:
					acc = mb
					has_b = true
				else:
					acc = acc.merge(mb)
		for ch in cur.get_children():
			stack.append(ch)
	return acc


func _rel_xform(n: Node3D, root_n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root_n:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _on_frame() -> void:
	if _job_idx >= _jobs.size():
		print("RENDER_GLB_ICONS_DONE:", _jobs.size())
		quit(0)
		return
	if _settle_frames == 0:
		_spawn_current_job()
		_settle_frames = 1
		return
	_settle_frames += 1
	if _settle_frames < 4:
		return
	var tex := _vp.get_texture()
	if tex != null:
		var img := tex.get_image()
		if img != null:
			var path := OUT_DIR + "/" + str(_jobs[_job_idx]["out"])
			img.save_png(path)
	_job_idx += 1
	_settle_frames = 0
