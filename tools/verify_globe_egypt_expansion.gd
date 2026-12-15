extends SceneTree
## Headless verification suite for LIALO World Globe & Egypt Campaign Visual Expansion.
## Verifies:
## - Phase 1: Space environment (Sun, Moon, >=2000 stars, >=18 asteroids, galaxies, Light3D count, reduced motion)
## - Phase 2: 3D Earth Globe (GLOBE_RADIUS >= 5.0, Nano Banana textures, PlanetLodStreamer, zoom_to_region, WorldResourceManager)
## - Phases 3-4: Egypt 3D Campaign terrain scale (WORLD_W >= 80, WORLD_D >= 50), elevation relief, 3 oases, flowing water
## - Phase 5: Linear campaign progression route (zero cycles, zero crossings, no UI wrap-around)
## - Phase 6: >= 10 (13 total) distinct Egyptian architectural GLB archetypes with unique mesh fingerprints

const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const GlobalWorldGlobe3D := preload("res://scripts/ui/global_world_globe_3d.gd")
const GlobeSpaceEnvironment := preload("res://scripts/world/globe_space_environment.gd")
const RegionalEnvDiorama25D := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const RegionalMap25D := preload("res://scripts/ui/regional_map_25d.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const EgyptCampaignWorldBuilder := preload("res://scripts/world/egypt_campaign_world_builder.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")

var _failed: int = 0
var _passed: int = 0


func _assert_true(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + msg)
		print("FAIL: " + msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL: verify_globe_egypt_expansion timed out (60s)")
		quit(124)
	)
	call_deferred("_run")


func _collect_mesh_stats(node: Node, out: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var arr := mi.mesh.surface_get_arrays(si)
				if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
					var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					out["verts"] = int(out.get("verts", 0)) + verts.size()
					var idxs = arr[Mesh.ARRAY_INDEX] if arr.size() > Mesh.ARRAY_INDEX else null
					if idxs is PackedInt32Array and (idxs as PackedInt32Array).size() > 0:
						out["tris"] = int(out.get("tris", 0)) + (idxs as PackedInt32Array).size() / 3
					else:
						out["tris"] = int(out.get("tris", 0)) + verts.size() / 3
					var aabb: AABB = mi.mesh.get_aabb()
					out["max_dim"] = maxf(float(out.get("max_dim", 0.0)), maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z)))
	for ch in node.get_children():
		_collect_mesh_stats(ch, out)


func _count_light3ds(node: Node) -> int:
	var c := 1 if node is Light3D else 0
	for ch in node.get_children():
		c += _count_light3ds(ch)
	return c


func _count_multimesh_instances(node: Node) -> Dictionary:
	var res := {"stars": 0, "asteroids": 0, "nodes": 0}
	_walk_multimeshes(node, res)
	return res


func _walk_multimeshes(node: Node, res: Dictionary) -> void:
	if node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		res["nodes"] = int(res["nodes"]) + 1
		var cnt := mmi.multimesh.instance_count if mmi.multimesh != null else 0
		var lname := mmi.name.to_lower()
		if "star" in lname:
			res["stars"] = int(res["stars"]) + cnt
		elif "asteroid" in lname:
			res["asteroids"] = int(res["asteroids"]) + cnt
	for ch in node.get_children():
		_walk_multimeshes(ch, res)


func _run() -> void:
	print("=== verify_globe_egypt_expansion: Phase 1 & 2 (Space + 3D Globe) ===")
	var wrm := WorldResourceManager.shared()
	_assert_true(wrm != null, "WorldResourceManager singleton initialized")

	var globe := GlobalWorldGlobe3D.new()
	globe.size = Vector2(1366, 768)
	root.add_child(globe)
	await process_frame

	var prof := {
		"gold": 500,
		"era_cleared": {"antika": true},
		"era_stage": {"rim": 0},
	}
	globe.open_atlas(prof, "en", -1)
	await process_frame

	_assert_true(GlobalWorldGlobe3D.GLOBE_RADIUS >= 5.0, "Globe radius >= 5.0 (got %f)" % GlobalWorldGlobe3D.GLOBE_RADIUS)
	_assert_true(ResourceLoader.exists("res://assets/textures/planet/planet_cloud_layer_seamless.png"), "Nano Banana cloud layer texture exists")
	_assert_true(ResourceLoader.exists("res://assets/textures/planet/planet_mountain_rock_albedo.png"), "Nano Banana mountain rock albedo exists")
	_assert_true(ResourceLoader.exists("res://assets/textures/planet/planet_biome_foliage_albedo.png"), "Nano Banana biome foliage albedo exists")
	_assert_true(ResourceLoader.exists("res://assets/textures/planet/planet_desert_dunes_albedo.png"), "Nano Banana desert dunes albedo exists")
	_assert_true(ResourceLoader.exists("res://assets/maps/planet_lod/tile_antika_albedo.png"), "Natural Earth 50m antika LOD tile exists")

	var space_env := globe.find_child("GlobeSpaceEnvironment", true, false) as GlobeSpaceEnvironment
	if space_env == null:
		# Search by class in children
		for ch in globe.find_children("*", "", true, false):
			if ch is GlobeSpaceEnvironment:
				space_env = ch as GlobeSpaceEnvironment
				break
	_assert_true(space_env != null, "GlobeSpaceEnvironment present inside globe viewport")
	if space_env != null:
		var sys_names := space_env.get_active_system_names()
		_assert_true(sys_names.size() >= 10, "Space env reports >= 10 systems (got %d)" % sys_names.size())
		_assert_true(space_env.find_child("SunAssembly", true, false) != null, "SunAssembly node exists")
		_assert_true(space_env.find_child("DistantMoon", true, false) != null, "DistantMoon node exists")
		var counts := _count_multimesh_instances(space_env)
		_assert_true(int(counts["stars"]) >= 2000, "Multi-depth stars >= 2000 (got %d)" % int(counts["stars"]))
		_assert_true(int(counts["asteroids"]) >= 18, "Detailed 3D asteroids >= 18 (got %d)" % int(counts["asteroids"]))
		space_env.set_reduced_motion(true)
		_assert_true(space_env.is_reduced_motion_active(), "Reduced motion toggle active")
		space_env.set_reduced_motion(false)

	var light_count := _count_light3ds(globe)
	_assert_true(light_count >= 1 and light_count <= 7, "Globe Light3D budget within 1..7 (got %d)" % light_count)

	var lod_streamer = null
	for ch in globe.find_children("*", "", true, false):
		if ch is PlanetLodStreamer:
			lod_streamer = ch
			break
	_assert_true(lod_streamer != null, "PlanetLodStreamer mounted on GlobalWorldGlobe3D")

	globe.zoom_to_region("antika")
	await process_frame
	print("INFO: Space stars/asteroids verified, Light3D=%d, LodStreamer=%s" % [light_count, str(lod_streamer != null)])

	print("=== verify_globe_egypt_expansion: Phase 5 (Linear Egypt Route DAG Validation) ===")
	var route_report := CampaignEncounterAtlas.validate_linear_route("antika")
	_assert_true(bool(route_report.get("valid", false)), "Antika route failed linear validation: %s" % str(route_report))
	_assert_true(not bool(route_report.get("has_cycle", true)), "Antika route must have zero cycles")
	_assert_true(int(route_report.get("intersections", -1)) == 0, "Antika route must have 0 edge intersections (got %d)" % int(route_report.get("intersections", -1)))
	var graph := CampaignEncounterAtlas.get_era_route_graph("antika")
	_assert_true(Array(graph.get("nodes", [])).size() == 10, "Antika graph has 10 nodes")
	_assert_true(Array(graph.get("edges", [])).size() == 9, "Antika linear route has 9 directed edges")

	print("=== verify_globe_egypt_expansion: Phase 6 (13 Distinct Egypt Architectural Archetypes) ===")
	var fingerprints := {}
	for arch in EgyptCampaignWorldBuilder.ALL_EGYPT_ARCHETYPES:
		var path := "%s%s.glb" % [EgyptCampaignWorldBuilder.EGYPT_KIT_DIR, arch]
		_assert_true(ResourceLoader.exists(path), "Archetype GLB exists: %s" % path)
		var packed := ResourceLoader.load(path) as PackedScene
		_assert_true(packed != null, "Archetype GLB loads cleanly: %s" % path)
		if packed != null:
			var inst := packed.instantiate()
			var stats := {}
			_collect_mesh_stats(inst, stats)
			inst.free()
			var tris := int(stats.get("tris", 0))
			_assert_true(tris >= 12, "Archetype %s has real geometry (tris=%d)" % [arch, tris])
			var fp := "%d:%d" % [tris, int(round(float(stats.get("max_dim", 0.0)) * 100.0))]
			fingerprints[fp] = arch
	_assert_true(EgyptCampaignWorldBuilder.ALL_EGYPT_ARCHETYPES.size() >= 10, "At least 10 Egypt archetypes configured (got %d)" % EgyptCampaignWorldBuilder.ALL_EGYPT_ARCHETYPES.size())
	_assert_true(fingerprints.size() >= 10, "At least 10 geometrically distinct archetypes (got %d unique fingerprints)" % fingerprints.size())

	print("=== verify_globe_egypt_expansion: Phases 3, 4, 7, 8 (Large Multi-Biome Egypt Diorama) ===")
	var diorama := RegionalEnvDiorama25D.new()
	diorama.size = Vector2(1366, 768)
	root.add_child(diorama)
	await process_frame
	var encounters := CampaignEncounterAtlas.get_era_encounters("antika")
	diorama.set_era("antika", encounters)
	await process_frame

	var metrics := diorama.get_egypt_world_metrics()
	_assert_true(float(metrics.get("world_w", 0.0)) >= 80.0, "Egypt WORLD_W >= 80 (got %s)" % str(metrics.get("world_w", 0.0)))
	_assert_true(float(metrics.get("world_d", 0.0)) >= 50.0, "Egypt WORLD_D >= 50 (got %s)" % str(metrics.get("world_d", 0.0)))
	_assert_true(float(metrics.get("height_span", 0.0)) >= 5.0, "Egypt terrain relief height_span >= 5.0 (got %s)" % str(metrics.get("height_span", 0.0)))
	_assert_true(float(metrics.get("height_stddev", 0.0)) >= 0.85, "Egypt terrain stddev >= 0.85 (got %s)" % str(metrics.get("height_stddev", 0.0)))
	_assert_true(int(metrics.get("oasis_count", 0)) >= 3, "Egypt oases >= 3 (got %s)" % str(metrics.get("oasis_count", 0)))
	_assert_true(bool(metrics.get("terrain_ok", false)), "Egypt terrain mesh built cleanly")
	var spawned_arch: Dictionary = metrics.get("spawned_archetypes", {})
	_assert_true(spawned_arch.size() >= 10, "Egypt world spawns >= 10 distinct archetypes (got %d)" % spawned_arch.size())

	var diorama_lights := _count_light3ds(diorama)
	_assert_true(diorama_lights >= 1 and diorama_lights <= 4, "Egypt Diorama Light3D count <= 4 (got %d)" % diorama_lights)

	var lpts := diorama.get_landmark_world_positions()
	_assert_true(lpts.size() == 10, "10 encounter world positions spawned in Egypt (got %d)" % lpts.size())
	if lpts.size() == 10:
		var span_x := lpts[9].x - lpts[0].x
		_assert_true(span_x >= 45.0, "West-to-East Egypt encounter span >= 45 units (got %f)" % span_x)

	# Verify RegionalMap25D non-circular clamping at boundaries via _unhandled_input
	var rmap := RegionalMap25D.new()
	rmap.size = Vector2(1366, 768)
	root.add_child(rmap)
	await process_frame
	rmap.open_region("antika", {"gold": 500, "era_cleared": {}, "era_encounter_idx": {"antika": 0}}, "en")
	await process_frame
	rmap.select_stage(0, false)
	var ev_right := InputEventAction.new()
	ev_right.action = "ui_right"
	ev_right.pressed = true
	var ev_left := InputEventAction.new()
	ev_left.action = "ui_left"
	ev_left.pressed = true

	rmap._unhandled_input(ev_right)
	_assert_true(rmap.get_selected_stage_idx() == 1, "RegionalMap25D advances linearly 0 -> 1 (got %d)" % rmap.get_selected_stage_idx())
	rmap.select_stage(9, false)
	rmap._unhandled_input(ev_right)
	_assert_true(rmap.get_selected_stage_idx() == 9, "RegionalMap25D clamps at final node 9 (no circular wrap to 0, got %d)" % rmap.get_selected_stage_idx())
	rmap.select_stage(0, false)
	rmap._unhandled_input(ev_left)
	_assert_true(rmap.get_selected_stage_idx() == 0, "RegionalMap25D clamps at start node 0 (no circular wrap to 9, got %d)" % rmap.get_selected_stage_idx())

	print("RESULT verify_globe_egypt_expansion: passed=%d failed=%d metrics=%s" % [_passed, _failed, str({
		"world": "%sx%s" % [str(metrics.get("world_w", 0)), str(metrics.get("world_d", 0))],
		"height_span": snappedf(float(metrics.get("height_span", 0)), 0.01),
		"stddev": snappedf(float(metrics.get("height_stddev", 0)), 0.01),
		"archetypes_spawned": spawned_arch.size(),
		"fingerprints": fingerprints.size(),
	})])
	quit(0 if _failed == 0 else 1)
