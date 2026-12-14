extends SceneTree
## Headless verifier for Campaign Visual Quality Overhaul:
##   1. Massive planet scale & orbit scroll calibration (~5 scrolls Europe -> Asia)
##   2. 10 Space ambient animation systems + Reduced Motion gating
##   3. 4K Natural Earth 50m albedo + RGBA SDF coastline mask dimensions
##   4. Multi-material surface & mesh integrity on rebuilt Egypt & Rome GLB kits

const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")
const GlobeSpaceEnvironment := preload("res://scripts/world/globe_space_environment.gd")

var _failed: int = 0


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)
		_failed += 1


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL: verify_campaign_visual_overhaul timed out (60s)")
		quit(124)
	)
	call_deferred("_run")


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for ch in node.get_children():
		_collect_meshes(ch, out)


func _run() -> void:
	print("=== 1. Massive Planet Scale & Orbit Scroll Calibration ===")
	_assert_true(GlobalWorldGlobe3D.GLOBE_RADIUS >= 5.0, "Expected massive GLOBE_RADIUS >= 5.0, got %.2f" % GlobalWorldGlobe3D.GLOBE_RADIUS)
	var globe := GlobalWorldGlobe3D.new()
	globe.size = Vector2(1366, 768)
	root.add_child(globe)
	await process_frame

	globe.open_atlas({"gold": 500, "era_cleared": {"antika": true, "rim": true}, "era_stage": {"stredovek": 0}}, "en", -1)
	await process_frame
	_assert_true(globe.get_globe_radius() >= 5.0, "globe.get_globe_radius() < 5.0")

	var space_env: Node = globe.get_space_environment()
	_assert_true(space_env != null, "Missing GlobeSpaceEnvironment node on GlobalWorldGlobe3D")
	_assert_true(GlobeSpaceEnvironment.AMBIENT_SYSTEM_NAMES.size() == 10, "Expected 10 space ambient systems, got %d" % GlobeSpaceEnvironment.AMBIENT_SYSTEM_NAMES.size())
	if space_env != null and space_env.has_method("get_active_system_names"):
		var sys_names: PackedStringArray = space_env.get_active_system_names()
		_assert_true(sys_names.size() == 10, "Active system names count %d != 10" % sys_names.size())

	# Europe focus -> 5 deliberate orbit scroll increments toward Asia (~80 deg shift)
	globe.set("_cam_yaw", deg_to_rad(14.0))
	globe.set("_cam_yaw_target", deg_to_rad(14.0))
	var lon0 := globe.get_camera_lon_deg()
	globe.orbit_scroll_step(5.0)
	var delta_lon := globe.get_camera_lon_deg() - lon0
	_assert_true(delta_lon >= 70.0 and delta_lon <= 95.0, "5 scroll steps Europe->Asia delta_lon=%.1f deg outside [70..95]" % delta_lon)

	# Reduced motion gate on meteor shower trigger
	if space_env != null and space_env.has_method("set_reduced_motion"):
		space_env.call("set_reduced_motion", true)
		_assert_true(bool(space_env.call("is_reduced_motion_active")), "Space environment reduced motion setter failed")
		space_env.call("set_reduced_motion", false)

	globe.close_atlas()
	globe.queue_free()

	print("=== 2. 4K Cartography & RGBA SDF Mask Dimensions ===")
	for pair in [
		["res://assets/maps/globe_woodcut_albedo.png", 4096, 2048],
		["res://assets/maps/globe_woodcut_mask.png", 4096, 2048],
		["res://assets/maps/globe_woodcut_normal.png", 4096, 2048],
	]:
		var p: String = pair[0]
		var tex := ResourceLoader.load(p) as Texture2D
		_assert_true(tex != null, "Failed to load %s" % p)
		if tex != null:
			_assert_true(tex.get_width() == int(pair[1]) and tex.get_height() == int(pair[2]),
				"%s dimensions %dx%d != %dx%d" % [p, tex.get_width(), tex.get_height(), int(pair[1]), int(pair[2])])

	print("=== 3. Multi-Material Rebuilt Egypt & Rome Kit Integrity ===")
	var required_mats_by_kit := {
		"res://assets/models/env_kits/env_egypt_pyramid.glb": 4,
		"res://assets/models/env_kits/env_egypt_temple.glb": 5,
		"res://assets/models/env_kits/env_egypt_lighthouse.glb": 5,
		"res://assets/models/env_kits/env_egypt_village.glb": 4,
		"res://assets/models/env_kits/env_rome_colosseum.glb": 6,
		"res://assets/models/env_kits/env_rome_temple.glb": 5,
		"res://assets/models/env_kits/env_rome_aqueduct.glb": 4,
		"res://assets/models/env_kits/env_rome_villa.glb": 5,
	}
	for kit_path in required_mats_by_kit.keys():
		var packed := ResourceLoader.load(kit_path) as PackedScene
		_assert_true(packed != null, "Missing GLB kit: %s" % kit_path)
		if packed != null:
			var inst := packed.instantiate()
			var meshes: Array[MeshInstance3D] = []
			_collect_meshes(inst, meshes)
			var unique_mats := {}
			for mi in meshes:
				if mi.mesh != null:
					for si in range(mi.mesh.get_surface_count()):
						var sm := mi.get_active_material(si)
						var mkey: String = sm.resource_name if (sm != null and not sm.resource_name.is_empty()) else String(mi.name)
						unique_mats[mkey] = true
			var min_mats := int(required_mats_by_kit[kit_path])
			_assert_true(unique_mats.size() >= min_mats, "%s has %d material slots < %d" % [kit_path, unique_mats.size(), min_mats])
			inst.free()

	if _failed == 0:
		print("PASS: verify_campaign_visual_overhaul (all assertions passed)")
		quit(0)
	else:
		print("FAIL: verify_campaign_visual_overhaul (%d failures)" % _failed)
		quit(1)
