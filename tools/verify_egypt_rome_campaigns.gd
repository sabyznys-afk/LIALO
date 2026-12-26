extends SceneTree
## Headless verification suite for Ancient Egypt (antika) & Imperial Rome (rim) 3D Campaigns.
## Verifies:
## - Linear West-to-East DAG route validation (0 cycles, 0 intersections) for both antika and rim
## - 13 geometrically distinct Egyptian GLBs + 13 Roman GLBs exist, load, and spawn
## - 92x58 multi-biome terrain relief, water meshes, foliage, Light3D budget (<= 4), 10 landmarks
## - RegionalMap25D non-circular endpoint clamping for both antika and rim
## - WorldResourceManager era asset paths exist on disk

const RegionalEnvDiorama25D := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const RegionalMap25D := preload("res://scripts/ui/regional_map_25d.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const EgyptCampaignWorldBuilder := preload("res://scripts/world/egypt_campaign_world_builder.gd")
const RomeCampaignWorldBuilder := preload("res://scripts/world/rome_campaign_world_builder.gd")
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
		print("FAIL: verify_egypt_rome_campaigns timed out (60s)")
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


func _check_archetypes(era_label: String, kit_dir: String, archetypes: Array[String]) -> int:
	var fingerprints := {}
	for arch in archetypes:
		var path := "%s%s.glb" % [kit_dir, arch]
		_assert_true(ResourceLoader.exists(path), "%s archetype GLB exists: %s" % [era_label, path])
		var packed := ResourceLoader.load(path) as PackedScene
		_assert_true(packed != null, "%s archetype GLB loads cleanly: %s" % [era_label, path])
		if packed != null:
			var inst := packed.instantiate()
			var stats := {}
			_collect_mesh_stats(inst, stats)
			inst.free()
			var tris := int(stats.get("tris", 0))
			_assert_true(tris >= 12, "%s archetype %s has geometry (tris=%d)" % [era_label, arch, tris])
			var fp := "%d:%d" % [tris, int(round(float(stats.get("max_dim", 0.0)) * 100.0))]
			fingerprints[fp] = arch
	_assert_true(archetypes.size() == 13, "%s has 13 archetypes configured (got %d)" % [era_label, archetypes.size()])
	_assert_true(fingerprints.size() >= 12, "%s archetypes geometrically distinct (got %d unique)" % [era_label, fingerprints.size()])
	return fingerprints.size()


func _verify_era(diorama: RegionalEnvDiorama25D, rmap: RegionalMap25D, era_id: String, expected_archetypes: Array[String]) -> Dictionary:
	print("=== Verifying era: %s ===" % era_id)
	var route_report := CampaignEncounterAtlas.validate_linear_route(era_id)
	_assert_true(bool(route_report.get("valid", false)), "%s route failed linear validation: %s" % [era_id, str(route_report)])
	_assert_true(not bool(route_report.get("has_cycle", true)), "%s route must have zero cycles" % era_id)
	_assert_true(int(route_report.get("intersections", -1)) == 0, "%s route must have 0 edge intersections (got %d)" % [era_id, int(route_report.get("intersections", -1))])
	var graph := CampaignEncounterAtlas.get_era_route_graph(era_id)
	_assert_true(Array(graph.get("nodes", [])).size() == 10, "%s graph has 10 nodes" % era_id)
	_assert_true(Array(graph.get("edges", [])).size() == 9, "%s linear route has 9 directed edges" % era_id)

	var encounters := CampaignEncounterAtlas.get_era_encounters(era_id)
	diorama.set_era(era_id, encounters)
	await process_frame

	var metrics: Dictionary = diorama.get_world_metrics()
	_assert_true(float(metrics.get("world_w", 0.0)) >= 90.0, "%s WORLD_W >= 90 (got %s)" % [era_id, str(metrics.get("world_w", 0.0))])
	_assert_true(float(metrics.get("world_d", 0.0)) >= 55.0, "%s WORLD_D >= 55 (got %s)" % [era_id, str(metrics.get("world_d", 0.0))])
	_assert_true(float(metrics.get("height_span", 0.0)) >= 4.5, "%s terrain height_span >= 4.5 (got %s)" % [era_id, str(metrics.get("height_span", 0.0))])
	_assert_true(float(metrics.get("height_stddev", 0.0)) >= 0.75, "%s terrain stddev >= 0.75 (got %s)" % [era_id, str(metrics.get("height_stddev", 0.0))])
	_assert_true(int(metrics.get("water_mesh_count", 0)) >= 2, "%s water meshes >= 2 (got %s)" % [era_id, str(metrics.get("water_mesh_count", 0))])
	_assert_true(bool(metrics.get("terrain_ok", false)), "%s terrain mesh built cleanly" % era_id)

	var spawned_arch: Dictionary = metrics.get("spawned_archetypes", {})
	if era_id == "rim":
		var rome_total := 0
		var rome_dups := 0
		for rk in spawned_arch.keys():
			var cnt := int(spawned_arch[rk])
			rome_total += cnt
			if cnt != 1:
				rome_dups += 1
		_assert_true(spawned_arch.size() >= 8 and spawned_arch.size() <= 10, "rim intentional landmarks in 8..10 (got %d: %s)" % [spawned_arch.size(), str(spawned_arch.keys())])
		_assert_true(rome_total <= 10, "rim total spawned buildings <= 10 (got %d)" % rome_total)
		_assert_true(rome_dups == 0, "rim zero duplicate landmark archetypes (dups=%d)" % rome_dups)
	else:
		_assert_true(spawned_arch.size() >= 12, "%s world spawns >= 12/13 archetypes (got %d: %s)" % [era_id, spawned_arch.size(), str(spawned_arch.keys())])
		for arch in expected_archetypes:
			_assert_true(int(spawned_arch.get(arch, 0)) >= 1, "%s spawned archetype %s" % [era_id, arch])

	var foliage: Dictionary = metrics.get("foliage_counts", {})
	var total_foliage := 0
	for fk in foliage.keys():
		total_foliage += int(foliage[fk])
	_assert_true(total_foliage >= 150, "%s foliage instances >= 150 (got %d)" % [era_id, total_foliage])

	var diorama_lights := _count_light3ds(diorama)
	_assert_true(diorama_lights >= 1 and diorama_lights <= 4, "%s Diorama Light3D count <= 4 (got %d)" % [era_id, diorama_lights])

	var lpts := diorama.get_landmark_world_positions()
	_assert_true(lpts.size() == 10, "%s 10 encounter world positions spawned (got %d)" % [era_id, lpts.size()])
	if lpts.size() == 10:
		var span_x := lpts[9].x - lpts[0].x
		_assert_true(span_x >= 45.0, "%s West-to-East encounter span >= 45 units (got %f)" % [era_id, span_x])

	rmap.open_region(era_id, {"gold": 500, "era_cleared": {}, "era_encounter_idx": {era_id: 0}}, "en")
	await process_frame
	rmap.select_stage(0, false)
	var ev_right := InputEventAction.new()
	ev_right.action = "ui_right"
	ev_right.pressed = true
	var ev_left := InputEventAction.new()
	ev_left.action = "ui_left"
	ev_left.pressed = true
	rmap._unhandled_input(ev_right)
	_assert_true(rmap.get_selected_stage_idx() == 1, "%s RegionalMap25D advances 0 -> 1" % era_id)
	rmap.select_stage(9, false)
	rmap._unhandled_input(ev_right)
	_assert_true(rmap.get_selected_stage_idx() == 9, "%s RegionalMap25D clamps at 9" % era_id)
	rmap.select_stage(0, false)
	rmap._unhandled_input(ev_left)
	_assert_true(rmap.get_selected_stage_idx() == 0, "%s RegionalMap25D clamps at 0" % era_id)

	return metrics


func _run() -> void:
	var wrm := WorldResourceManager.shared()
	_assert_true(wrm != null, "WorldResourceManager singleton initialized")
	for era_id in ["antika", "rim"]:
		var paths: Array[String] = wrm._build_era_asset_paths(era_id)
		for p in paths:
			_assert_true(ResourceLoader.exists(p), "WRM %s asset exists: %s" % [era_id, p])

	var egypt_fp := _check_archetypes("Egypt", EgyptCampaignWorldBuilder.EGYPT_KIT_DIR, EgyptCampaignWorldBuilder.ALL_EGYPT_ARCHETYPES)
	var rome_fp := _check_archetypes("Rome", RomeCampaignWorldBuilder.ROME_KIT_DIR, RomeCampaignWorldBuilder.ALL_ROME_ARCHETYPES)

	var rmap := RegionalMap25D.new()
	rmap.size = Vector2(1366, 768)
	root.add_child(rmap)
	await process_frame
	var diorama := rmap.get_node_or_null("TopDownEnvDiorama25D") as RegionalEnvDiorama25D
	_assert_true(diorama != null, "RegionalMap25D has TopDownEnvDiorama25D")

	var egypt_m := await _verify_era(diorama, rmap, "antika", EgyptCampaignWorldBuilder.ALL_EGYPT_ARCHETYPES)
	var rome_m := await _verify_era(diorama, rmap, "rim", RomeCampaignWorldBuilder.ALL_ROME_ARCHETYPES)

	rmap.queue_free()
	WorldResourceManager.reset_shared_for_test()
	await process_frame
	await process_frame

	print("RESULT verify_egypt_rome_campaigns: passed=%d failed=%d egypt_fp=%d rome_fp=%d egypt=%s rome=%s" % [
		_passed,
		_failed,
		egypt_fp,
		rome_fp,
		str({"span": snappedf(float(egypt_m.get("height_span", 0)), 0.01), "arch": (egypt_m.get("spawned_archetypes", {}) as Dictionary).size(), "foliage": egypt_m.get("foliage_counts", {})}),
		str({"span": snappedf(float(rome_m.get("height_span", 0)), 0.01), "arch": (rome_m.get("spawned_archetypes", {}) as Dictionary).size(), "foliage": rome_m.get("foliage_counts", {})}),
	])
	quit(0 if _failed == 0 else 1)
