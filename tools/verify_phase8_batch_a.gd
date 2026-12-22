extends SceneTree
## Headless verification suite for Phase 8 Batch A:
##   P8-23: Prehistoric Ukraine preload list, warm region cache & freed-object safety
##   P8-24: Prehistoric Ukraine strategic camera zoom-in cap (<= half old 0.42 span)
##   P8-25: Prehistoric bridge approach grading & flush road-to-deck alignment
##   P8-27: Primitive rough-logs & tree-trunks Prehistoric duel table swap
##   P8-30: Continuous mitered Roman Via Appia spline roads & basalt cobble texture

const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const CampaignCameraConfig := preload("res://scripts/world/campaign_camera_config.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const RomeCampaignWorldBuilder := preload("res://scripts/world/rome_campaign_world_builder.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const Toon := preload("res://scripts/toon_style.gd")

var _fails := 0
var _passes := 0


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase8_batch_a.gd")
		quit(124)
	)
	call_deferred("_run")


func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passes += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_fails += 1
		push_error("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _run() -> void:
	print("=== verify_phase8_batch_a.gd ===")
	var prof := LialoCatalog.get_default_profile()

	# --- P8-24: Prehistoric Ukraine camera zoom-in cap ---
	var prv_cfg := CampaignCameraConfig.get_era_config("pravek_ua")
	var min_z := float(prv_cfg["min_zoom"])
	var def_z := float(prv_cfg["default_zoom"])
	var max_z := float(prv_cfg["max_zoom"])
	var span := max_z - min_z
	_check("P8-24 max_zoom <= 0.55", max_z <= 0.55, "max_zoom=%.3f" % max_z)
	_check("P8-24 zoom span <= 0.21 (<= half old 0.42)", span <= 0.21, "span=%.3f (%.2f..%.2f)" % [span, min_z, max_z])
	_check("P8-24 default_zoom within range", def_z >= min_z and def_z <= max_z, "default=%.3f" % def_z)
	_check("P8-24 clamp_zoom rejects 0.78", CampaignCameraConfig.clamp_zoom("pravek_ua", 0.78) == max_z, "clamped=%.3f" % CampaignCameraConfig.clamp_zoom("pravek_ua", 0.78))

	# --- P8-23: WorldResourceManager pravek_ua preload paths ---
	var wrm := WorldResourceManager.shared()
	var prv_paths := wrm._build_era_asset_paths("pravek_ua")
	var has_bridge := "res://assets/campaigns/pravek_ua/environment/buildings/prv_river_timber_bridge.glb" in prv_paths
	var has_shader := "res://shaders/campaign_terrain_3d.gdshader" in prv_paths
	_check("P8-23 pravek_ua preload list populated", prv_paths.size() >= 25, "count=%d" % prv_paths.size())
	_check("P8-23 preload includes bridge & terrain shader", has_bridge and has_shader)

	# --- P8-23 & P8-25: RegionalMap25D warm cache + Prehistoric bridge seam ---
	var rmap := RegionalMap25DScript.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await process_frame
	var diorama := rmap.get("_env_diorama") as Node
	var prv_encs := CampaignEncounterAtlas.get_era_encounters("pravek_ua")

	var t_cold0 := Time.get_ticks_usec()
	var steps_cold: Array = diorama.call("begin_staged_era_build", "pravek_ua", prv_encs)
	for si in range(steps_cold.size()):
		var t_s0 := Time.get_ticks_usec()
		diorama.call("step_staged_era_build")
		print("    cold step %d [%s]: %.1f ms" % [si, String((steps_cold[si] as Dictionary).get("phase", "")), float(Time.get_ticks_usec() - t_s0) / 1000.0])
	var cold_ms := float(Time.get_ticks_usec() - t_cold0) / 1000.0
	_check("P8-23 pravek_ua sliced into >= 6 steps", steps_cold.size() >= 6, "steps=%d cold_ms=%.1f" % [steps_cold.size(), cold_ms])

	# Verify warm cache across close_region() + re-entry
	rmap.close_region()
	await process_frame
	var t_warm0 := Time.get_ticks_usec()
	var steps_warm: Array = diorama.call("begin_staged_era_build", "pravek_ua", prv_encs)
	var warm_ms := float(Time.get_ticks_usec() - t_warm0) / 1000.0
	_check("P8-23 warm re-entry reuses cached diorama", steps_warm.is_empty() and warm_ms < 50.0, "steps=%d warm_ms=%.2f" % [steps_warm.size(), warm_ms])

	# Check P8-25 bridge approach terrain heights flush on BOTH banks
	var br_pos: Vector3 = diorama.get("_pravek_bridge_pos")
	var br_dir: Vector3 = diorama.get("_pravek_bridge_dir")
	var deck_y: float = float(diorama.get("_pravek_bridge_deck_y"))
	_check("P8-25 bridge anchor computed before terrain", br_pos.x > -500.0, "pos=%s dir=%s deck_y=%.3f" % [str(br_pos), str(br_dir), deck_y])
	var west_p := br_pos - br_dir * 2.4
	var east_p := br_pos + br_dir * 2.4
	var hw: float = float(diorama.call("_sample_terrain_h", "pravek_ua", west_p.x, west_p.z))
	var he: float = float(diorama.call("_sample_terrain_h", "pravek_ua", east_p.x, east_p.z))
	_check("P8-25 west approach flush with deck", absf(hw - deck_y) <= 0.12, "terrain=%.3f deck=%.3f diff=%.3f" % [hw, deck_y, absf(hw - deck_y)])
	_check("P8-25 east approach flush with deck", absf(he - deck_y) <= 0.12, "terrain=%.3f deck=%.3f diff=%.3f" % [he, deck_y, absf(he - deck_y)])

	# Ensure center river channel under bridge stays sunken below water
	var hc: float = float(diorama.call("_sample_terrain_h", "pravek_ua", br_pos.x, br_pos.z))
	_check("P8-25 river bed sunken beneath bridge", hc < 0.05, "center_h=%.3f" % hc)

	# --- P8-30: Continuous mitered Roman Via Appia roads & basalt cobble texture ---
	var rim_paths := wrm._build_era_asset_paths("rim")
	_check("P8-30 rim preload includes cobble textures", "res://assets/textures/regional_env/rome_via_appia_cobble_albedo.png" in rim_paths and "res://assets/textures/regional_env/rome_via_appia_cobble_normal.png" in rim_paths)
	var rome_encs := CampaignEncounterAtlas.get_era_encounters("rim")
	var t_rim: Array = diorama.call("begin_staged_era_build", "rim", rome_encs)
	_check("P8-30 rim build steps generated", not t_rim.is_empty())
	while diorama.call("step_staged_era_build"):
		pass
	var era_root: Node = diorama.get("_era_root")
	var road_mi := era_root.get_node_or_null("RomeViaAppiaRoad") as MeshInstance3D
	_check("P8-30 RomeViaAppiaRoad exists", road_mi != null and road_mi.mesh != null)
	if road_mi != null and road_mi.mesh != null:
		var r_aabb := road_mi.mesh.get_aabb()
		var r_mat := road_mi.material_override as StandardMaterial3D
		var r_has_tex := (r_mat != null and r_mat.albedo_texture != null)
		var r_tex_path := r_mat.albedo_texture.resource_path if r_has_tex else ""
		var cobble_ok := r_has_tex and (("rome_via_appia_cobble" in r_tex_path) or (r_mat.albedo_texture is ImageTexture and r_mat.albedo_texture.get_width() == 1024))
		var has_nan := is_nan(r_aabb.position.x) or is_nan(r_aabb.size.x) or is_nan(r_aabb.size.y)
		var arr := road_mi.mesh.surface_get_arrays(0)
		var vcnt: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if not arr.is_empty() else 0
		_check("P8-30 road mesh valid & high-res continuous", (not has_nan) and vcnt >= 1500, "verts=%d aabb_size=%s" % [vcnt, str(r_aabb.size)])
		_check("P8-30 basalt cobble texture bound", cobble_ok, "tex=%s size=%s" % [r_tex_path, str(r_mat.albedo_texture.get_size()) if r_has_tex else "null"])

	diorama.call("release_era_cache")
	rmap.queue_free()
	await process_frame

	# --- P8-27: Primitive rough-logs & tree-trunks Prehistoric duel table ---
	var bt: BattleTable3D = BattleTable3DScript.new()
	root.add_child(bt)
	await process_frame
	await process_frame
	var prv_tbl := bt.get("_pravek_log_table_root") as Node3D
	var oak_tbl := bt.get("_battle_table_glb") as Node3D
	var felt_m := bt.get("_table_felt_mesh") as MeshInstance3D
	bt.apply_era_table_theme("pravek_ua")
	_check("P8-27 pravek_ua shows PrehistoricLogTable", is_instance_valid(prv_tbl) and prv_tbl.visible)
	_check("P8-27 pravek_ua hides BattleTableGLB & felt", is_instance_valid(oak_tbl) and (not oak_tbl.visible) and is_instance_valid(felt_m) and (not felt_m.visible))
	bt.apply_era_table_theme("antika")
	_check("P8-27 antika restores BattleTableGLB & hides logs", oak_tbl.visible and felt_m.visible and (not prv_tbl.visible))
	bt.apply_era_table_theme("rim")
	_check("P8-27 rim restores BattleTableGLB & hides logs", oak_tbl.visible and felt_m.visible and (not prv_tbl.visible))

	bt.queue_free()
	Toon.clear_caches()
	await process_frame

	print("=== RESULT: %d PASS, %d FAIL ===" % [_passes, _fails])
	quit(0 if _fails == 0 else 1)
