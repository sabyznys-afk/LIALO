extends SceneTree

const DioramaScript := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const Registry := preload("res://scripts/world/campaign_asset_registry.gd")
const Rome := preload("res://scripts/world/rome_campaign_world_builder.gd")
const Egypt := preload("res://scripts/world/egypt_campaign_world_builder.gd")

var _pass_count := 0
var _fail_count := 0

func _initialize() -> void:
	create_timer(60.0).timeout.connect(func():
		print("[VERIFY_TESTER] TIMEOUT")
		quit(124)
	)
	call_deferred("_run")

func _check(cond: bool, label: String) -> void:
	if cond:
		_pass_count += 1
		print("[PASS] ", label)
	else:
		_fail_count += 1
		print("[FAIL] ", label)

func _run() -> void:
	print("=== VERIFY TESTER FEEDBACK FIXES (BUG-01..BUG-06) ===")
	var d := DioramaScript.new()
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(d)
	await process_frame

	# --- BUG-01 & BUG-03: Prehistoric Ukraine ---
	var prv_enc: Array = Atlas.get_era_encounters("pravek_ua")
	d.call("set_era", "pravek_ua", prv_enc)
	await process_frame
	var br_pos: Vector3 = d.get("_pravek_bridge_pos")
	var br_dir: Vector3 = d.get("_pravek_bridge_dir")
	var prv_roads: Array = d.get("_antika_road_polylines")
	_check(br_pos.x > -500.0, "BUG-01: Prehistoric bridge anchor resolved (%s)" % str(br_pos))

	# Verify road samples reach right up to both left & right bridge outer plank ends (+-2.16m)
	var min_left_gap := 999.0
	var min_right_gap := 999.0
	var br_fwd := Vector2(br_dir.x, br_dir.z).normalized()
	for seg_v in prv_roads:
		for rp_v in (seg_v as Array):
			var rp: Vector3 = rp_v
			var along := Vector2(rp.x - br_pos.x, rp.z - br_pos.z).dot(br_fwd)
			if along < -1.75:
				min_left_gap = minf(min_left_gap, absf(along) - 2.16)
			elif along > 1.75:
				min_right_gap = minf(min_right_gap, along - 2.16)
	_check(min_left_gap <= 0.05, "BUG-01: Left bridge road overlaps planks cleanly (gap=%.3fm)" % min_left_gap)
	_check(min_right_gap <= 0.05, "BUG-01: Right bridge road overlaps planks cleanly (gap=%.3fm)" % min_right_gap)

	# BUG-03: Verify buildings placed before trees & zero trees inside any building footprint
	var metrics: Dictionary = d.get("_last_biome_metrics")
	var bldg_clears: Array = metrics.get("building_clearances", [])
	_check(bldg_clears.size() >= 10, "BUG-03: Unique Prehistoric buildings tracked (>=10, got %d)" % bldg_clears.size())

	var tree_hits := 0
	var wind_root := d.get("_wind_root") as Node
	if is_instance_valid(wind_root):
		for ch in wind_root.get_children():
			if ch is MultiMeshInstance3D and ch.name.begins_with("TreeStatic_"):
				var mm := (ch as MultiMeshInstance3D).multimesh
				if mm == null:
					continue
				for ti in range(mm.instance_count):
					var tp := mm.get_instance_transform(ti).origin
					var t2 := Vector2(tp.x, tp.z)
					for bc_v in bldg_clears:
						var bc: Dictionary = bc_v
						var bp: Vector2 = bc["pos"]
						var rad: float = float(bc["radius"])
						if t2.distance_to(bp) < (rad + 1.50):
							tree_hits += 1
	_check(tree_hits == 0, "BUG-03: Zero tree trunks inside Prehistoric buildings (hits=%d)" % tree_hits)

	# Verify bone_totem_shelter aged-ivory material override
	var bone_found := false
	var bone_tinted := false
	var se := d.get("_static_env") as Node
	if is_instance_valid(se):
		for ch in se.get_children():
			if "bone_totem_shelter" in ch.name:
				bone_found = true
				var stk: Array[Node] = [ch]
				while not stk.is_empty():
					var cur: Node = stk.pop_back()
					if cur is MeshInstance3D and "accent_" in cur.name.to_lower():
						var ov := (cur as MeshInstance3D).get_surface_override_material(0)
						if ov is StandardMaterial3D and (ov as StandardMaterial3D).albedo_color.r < 0.70:
							bone_tinted = true
					for sub in cur.get_children():
						stk.append(sub)
	_check((not bone_found) or bone_tinted, "BUG-03: Bone totem shelter tinted warm aged-ivory (found=%s tinted=%s)" % [str(bone_found), str(bone_tinted)])

	# --- BUG-04: Ancient Egypt Camera Containment ---
	var ant_enc: Array = Atlas.get_era_encounters("antika")
	d.call("set_era", "antika", ant_enc)
	await process_frame
	var cam := d.get("_cam") as Camera3D
	var egypt_clips := 0
	for zv_v in [0.14, 0.22, 0.35, 0.52]:
		var zv: float = float(zv_v)
		var b: Rect2 = d.call("get_pan_bounds", zv)
		d.call("set_camera_zoom", zv, true)
		var corners := [
			Vector2(b.position.x - 40.0, b.position.y - 40.0),
			Vector2(b.end.x + 40.0, b.position.y - 40.0),
			Vector2(b.position.x - 40.0, b.end.y + 40.0),
			Vector2(b.end.x + 40.0, b.end.y + 40.0),
			Vector2(0.0, b.end.y + 80.0),
		]
		for cp in corners:
			d.call("set_camera_pan", cp, true)
			d.call("_apply_camera_transform")
			var pos := cam.position
			var min_h := Egypt.sample_height(pos.x, pos.z, []) + 8.0
			if pos.x < -134.1 or pos.x > 134.1 or pos.z < -84.1 or pos.z > 132.1 or pos.y < min_h:
				egypt_clips += 1
				print("  EGYPT_CLIP z=%.2f cp=%s -> pos=%s min_h=%.2f" % [zv, str(cp), str(pos), min_h])
	_check(egypt_clips == 0, "BUG-04: Egypt camera stays strictly inside all 4 cliff borders at all zooms (clips=%d)" % egypt_clips)

	# Confirm all 10 Egypt encounters remain reachable inside pan bounds
	var ant_pts: Array = d.call("_compute_world_points", "antika", ant_enc)
	var b_def: Rect2 = d.call("get_pan_bounds", 0.52)
	var unreachable := 0
	for p_v in ant_pts:
		var p: Vector3 = p_v
		if not b_def.has_point(Vector2(p.x, p.z)):
			unreachable += 1
	_check(unreachable == 0, "BUG-04: All 10 Egypt encounter pins stay reachable inside zoom=0.52 pan bounds (unreachable=%d)" % unreachable)

	# --- BUG-05 & BUG-06: Imperial Rome Roads & Landmarks ---
	var rim_enc: Array = Atlas.get_era_encounters("rim")
	d.call("set_era", "rim", rim_enc)
	await process_frame
	var rim_pts: Array = d.call("_compute_world_points", "rim", rim_enc)
	var rim_roads: Array = d.get("_antika_road_polylines")
	var pen_count := 0
	var max_pen := 0.0
	for seg_v in rim_roads:
		for rp_v in (seg_v as Array):
			var rp: Vector3 = rp_v
			var h_tri: float = Rome._sample_terrain_tri_y(rp.x, rp.z, rim_pts)
			var pen := h_tri - rp.y
			if pen > 0.0:
				pen_count += 1
				max_pen = maxf(max_pen, pen)
	_check(pen_count == 0, "BUG-05: Zero Via Appia terrain penetrations against rendered triangle mesh (count=%d max=%.3f)" % [pen_count, max_pen])

	var rse := d.get("_static_env") as Node
	var expected_blds := [
		"rome_harbor_port", "rome_insulae_market", "rome_tuscan_villa",
		"rome_colosseum_arena", "rome_aqueduct_span", "rome_castrum_fort",
		"rome_capitoline_temple", "rome_pantheon_rotunda", "rome_thermae_baths"
	]
	var found_blds := 0
	var close_blds := 0
	if is_instance_valid(rse):
		for ch in rse.get_children():
			if ch is Node3D and ch.name in expected_blds:
				found_blds += 1
				var p3 := (ch as Node3D).position
				var md := 9999.0
				for seg_v in rim_roads:
					for rp_v in (seg_v as Array):
						var rp: Vector3 = rp_v
						md = minf(md, Vector2(p3.x - rp.x, p3.z - rp.z).length())
				print("  ROME_CHECK ", ch.name, " pos=", p3, " dist_to_road=", snappedf(md, 0.01))
				if md < 4.0:
					close_blds += 1
	_check(found_blds == 9, "BUG-06: All 9 unique Roman landmarks spawned (got %d/9)" % found_blds)
	_check(close_blds == 0, "BUG-06: All 9 Roman landmarks have >= 4.0m center clearance from Via Appia (too_close=%d)" % close_blds)

	# Verify Rome uses sculpted GLB birds (not white primitive boxes)
	var wildlife: Array = d.get("_wildlife_actors")
	var white_box_birds := 0
	for wa_v in wildlife:
		if wa_v is Dictionary and str(wa_v.get("kind","")) == "bird":
			var bn := wa_v.get("node") as Node
			if is_instance_valid(bn) and bn.name.begins_with("AmbientBird_") and not ("prv_" in bn.name):
				white_box_birds += 1
	_check(white_box_birds == 0, "BUG-06: Rome uses sculpted GLB birds instead of primitive white boxes (box=%d)" % white_box_birds)

	d.queue_free()
	await process_frame

	# --- BUG-02: Opening Comic -> Globe transition never shows menu_control ---
	var main_sc := load("res://scenes/main.tscn") as PackedScene
	var mroot := main_sc.instantiate()
	get_root().add_child(mroot)
	await process_frame
	await process_frame
	mroot.set("splash_skipped", true)
	mroot.call("_switch_to", 1) # MAIN_MENU
	await process_frame
	var mc := mroot.get("menu_control") as Control
	_check(is_instance_valid(mc) and mc.visible, "BUG-02: Precondition - menu_control visible on MAIN_MENU")
	# Simulate transition from comic (both menu hiding and direct WORLD_3D switch)
	mroot.call("_enter_campaign_world_map", true)
	var saw_menu_flash := false
	for _fi in range(6):
		await process_frame
		if is_instance_valid(mc) and mc.visible:
			saw_menu_flash = true
	_check(not saw_menu_flash, "BUG-02: menu_control never flashes visible after comic->globe transition")
	_check(int(mroot.get("current_screen")) == 2, "BUG-02: Transition lands directly on ScreenState.WORLD_3D (2)")

	mroot.queue_free()
	await process_frame
	print("[SUMMARY] verify_tester_feedback_fixes: pass=%d fail=%d" % [_pass_count, _fail_count])
	quit(0 if _fail_count == 0 else 1)
