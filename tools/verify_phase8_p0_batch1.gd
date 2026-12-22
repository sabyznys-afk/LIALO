extends SceneTree
## LIALO Phase 8 — Implementation Batch 1 (P0) Verification Suite.
## Covers:
##   - P8-01: ALL implemented Demo campaign eras (pravek_ua, antika, rim) unlocked on fresh
##            profile with zero save mutation; normal Release mode remains strictly sequential.
##   - P8-02: 24 consecutive transition cycles (Globe <-> pravek_ua/antika/rim, loading jobs),
##            resize stability (1366x768 <-> 1920x1080 <-> 2560x1080), frame delta spikes (0.5s/1.2s),
##            ALIGN->DIVE continuous camera handoff, zero rotation/pivot drift, cancel recovery,
##            and Reduced Motion parity.
##   - P8-03: Full Prehistoric Ukraine (pravek_ua) object-grounding audit over ALL EncounterLocation3D
##            stations & sub-props, UniqueBldg_* structures, PrehistoricBridgeRocks, horizon crags,
##            and MultiMeshInstance3D instances — distinguishing intentional airborne/bridge exemptions.
##            Target: floating_count == 0.

const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignRouteNetwork := preload("res://scripts/world/campaign_route_network.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const CampaignAssetRegistry := preload("res://scripts/world/campaign_asset_registry.gd")
const GlobalWorldGlobe3DScript := preload("res://scripts/ui/global_world_globe_3d.gd")
const GlobeTravelTransitionScript := preload("res://scripts/world/globe_travel_transition.gd")
const SnakeLoadingScreenScript := preload("res://scripts/ui/snake_loading_screen.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const RegionalEnvDiorama25DScript := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		push_error("  [FAIL] %s" % msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase8_p0_batch1.gd exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _world_aabb(node: Node3D) -> AABB:
	var has := false
	var out := AABB()
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.visible and mi.mesh != null:
				var a := mi.mesh.get_aabb()
				var xf := mi.global_transform
				for ix in [0, 1]:
					for iy in [0, 1]:
						for iz in [0, 1]:
							var corner := xf * (a.position + Vector3(a.size.x * float(ix), a.size.y * float(iy), a.size.z * float(iz)))
							if not has:
								out = AABB(corner, Vector3.ZERO)
								has = true
							else:
								out = out.expand(corner)
		for ch in cur.get_children():
			stack.append(ch)
	return out if has else AABB(node.global_position, Vector3.ZERO)


func _sample_footprint_min_h(diorama: Node, x: float, z: float, half_ext: Vector2) -> float:
	var h_min := float(diorama.call("_sample_terrain_h", "pravek_ua", x, z))
	if half_ext.x > 0.15 or half_ext.y > 0.15:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				h_min = minf(h_min, float(diorama.call("_sample_terrain_h", "pravek_ua", x + float(sx) * half_ext.x, z + float(sz) * half_ext.y)))
	return h_min


func _run() -> void:
	print("=== VERIFY PHASE 8 BATCH 1 (P0: P8-01, P8-02, P8-03) ===")
	await _test_p8_01_demo_unlock()
	await _test_p8_02_loading_transitions()
	await _test_p8_03_pravek_grounding()
	print("=== verify_phase8_p0_batch1.gd: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_p8_01_demo_unlock() -> void:
	print("\n--- P8-01: Demo Campaign Access & Release Preservation ---")
	var prev_ov := LialoCatalog._demo_build_override
	LialoCatalog._demo_build_override = 1
	var fresh := LialoCatalog.get_default_profile()
	var before_json := JSON.stringify(fresh)

	for eid in ["pravek_ua", "antika", "rim"]:
		_check(LialoCatalog.is_demo_era_unlocked(fresh, eid), "Demo unlocks era '%s' on fresh profile" % eid)
		_check(CampaignEncounterAtlas.is_encounter_unlocked(fresh, eid, 0), "Demo unlocks encounter 0 of '%s'" % eid)
	_check(not LialoCatalog.is_demo_era_unlocked(fresh, "stredovek"), "Demo rejects non-demo era 'stredovek'")
	_check(not LialoCatalog.is_demo_era_unlocked(fresh, "prohibicia"), "Demo rejects non-demo era 'prohibicia'")

	var net := CampaignRouteNetwork.evaluate_network(fresh, "rim")
	var dests: Dictionary = net.get("destinations", {})
	for eid in ["pravek_ua", "antika", "rim"]:
		_check(bool((dests.get(eid, {}) as Dictionary).get("unlocked", false)), "Globe network marks '%s' unlocked in Demo" % eid)
	var route_states := {}
	for rt in net.get("routes", []):
		if rt is Dictionary:
			route_states[String((rt as Dictionary).get("id", ""))] = int((rt as Dictionary).get("state", -1))
	_check(int(route_states.get("pravek_to_antika", -1)) == CampaignRouteNetwork.RouteState.UNLOCKED, "Demo route pravek_to_antika is UNLOCKED")
	_check(int(route_states.get("antika_to_rim", -1)) == CampaignRouteNetwork.RouteState.UNLOCKED, "Demo route antika_to_rim is UNLOCKED")
	_check((net.get("newly_unlocked_routes", []) as Array).is_empty(), "Demo evaluation emits ZERO newly_unlocked_routes")
	_check(JSON.stringify(fresh) == before_json, "Demo unlock checks do NOT mutate save profile JSON")

	# Normal Release mode must preserve strict sequential unlocking
	LialoCatalog._demo_build_override = 0
	_check(LialoCatalog.is_demo_era_unlocked(fresh, "pravek_ua"), "Release keeps initial demo-order era 0 unlocked")
	_check(not LialoCatalog.is_demo_era_unlocked(fresh, "antika"), "Release keeps antika locked on fresh profile (demo helper)")
	_check(not LialoCatalog.is_demo_era_unlocked(fresh, "rim"), "Release keeps rim locked on fresh profile (demo helper)")
	_check(not LialoCatalog.is_era_unlocked(fresh, "rim"), "Release keeps rim locked on is_era_unlocked")
	_check(not CampaignEncounterAtlas.is_encounter_unlocked(fresh, "rim", 0), "Release keeps rim encounter 0 locked")
	LialoCatalog._demo_build_override = prev_ov


func _test_p8_02_loading_transitions() -> void:
	print("\n--- P8-02: Loading Screen & Campaign Transition Stability ---")
	UiMotion.set_reduced_motion(false)

	# 1. SnakeLoadingScreen resize + large delta spike + repeated show/hide cycles
	var scr: SnakeLoadingScreen = SnakeLoadingScreenScript.new()
	root.add_child(scr)
	await process_frame
	var root_ctrl := scr.get("_root_ctrl") as Control
	var icon_rect := scr.get("_icon_rect") as TextureRect
	var ok_rot := true
	var ok_pivot := true
	var ok_clamp := true
	var sizes := [Vector2(1366, 768), Vector2(1920, 1080), Vector2(2560, 1080), Vector2(1366, 768)]
	for cycle in range(12):
		root_ctrl.size = sizes[cycle % sizes.size()]
		scr.begin_loading("TEST %d" % cycle, "Loading...", false, "")
		var ang0 := scr.get_orbit_angle()
		scr._process(0.5)   # simulated stall spike
		var el_after_spike := scr.get_elapsed_sec()
		if el_after_spike > 0.06:
			ok_clamp = false
		scr._process(1.2)   # second huge spike
		if scr.get_elapsed_sec() > 0.11:
			ok_clamp = false
		if absf(root_ctrl.rotation) > 0.0001 or root_ctrl.scale != Vector2.ONE or root_ctrl.position != Vector2.ZERO:
			ok_rot = false
		if is_instance_valid(icon_rect):
			if absf(icon_rect.rotation) > 0.0001:
				ok_rot = false
			if icon_rect.pivot_offset.distance_to(icon_rect.size * 0.5) > 2.0 and icon_rect.size.x > 10.0:
				ok_pivot = false
		if scr.get_orbit_angle() <= ang0:
			ok_clamp = false
		scr.cancel_loading()
	_check(ok_rot, "SnakeLoadingScreen maintains zero rotation/offset/scale drift across 12 resize cycles")
	_check(ok_pivot, "SnakeLoadingScreen icon pivot stays centered across 1366/1920/2560 resizes")
	_check(ok_clamp, "SnakeLoadingScreen clamps delta spikes (0.5s/1.2s -> <=0.05s/frame)")

	# Reduced motion parity on loading screen
	UiMotion.set_reduced_motion(true)
	scr.begin_loading("RM TEST", "Loading...", false, "")
	scr._process(0.04)
	_check(scr.get_orbit_angle() == 0.0, "SnakeLoadingScreen freezes orbit rotation under Reduced Motion")
	scr.cancel_loading()
	scr.queue_free()
	UiMotion.set_reduced_motion(false)

	# 2. GlobeTravelTransition ALIGN->DIVE continuous handoff + 24 cycles + cancel recovery
	var globe := GlobalWorldGlobe3DScript.new()
	globe.size = Vector2(1366, 768)
	root.add_child(globe)
	await process_frame
	var prof := LialoCatalog.get_default_profile()
	globe.open_atlas(prof, "en", 0)
	await process_frame

	var tt := GlobeTravelTransitionScript.new()
	tt.size = Vector2(1366, 768)
	root.add_child(tt)
	await process_frame

	tt.start_travel("rim", globe, "en", null, "")
	tt.call("_drive_globe_camera_align", 1.0)
	var pose_align_end: Dictionary = globe.get_camera_pose()
	tt.call("_drive_globe_camera_dive", 0.0)
	var pose_dive_start: Dictionary = globe.get_camera_pose()
	var pos_gap := (pose_align_end["pos"] as Vector3).distance_to(pose_dive_start["pos"] as Vector3)
	var look_gap := (pose_align_end["look_target"] as Vector3).distance_to(pose_dive_start["look_target"] as Vector3)
	_check(pos_gap < 0.001 and look_gap < 0.001, "ALIGN(1.0) -> DIVE(0.0) camera handoff is continuous (pos_gap=%.5f, look_gap=%.5f)" % [pos_gap, look_gap])

	# Cancel mid-dive and verify globe camera override clears cleanly
	tt.cancel_transition()
	_check(not bool(globe.get("_travel_cam_override")), "Cancel mid-travel clears globe _travel_cam_override")

	var spinner := tt.get("_spinner") as Control
	var wrm_local := WorldResourceManager.new()
	var cycle_eras := ["pravek_ua", "antika", "rim"]
	var transitions_ok := true
	for ci in range(24):
		var target_era: String = cycle_eras[ci % cycle_eras.size()]
		tt.size = sizes[ci % sizes.size()]
		tt.start_travel(target_era, globe, "en", wrm_local, "")
		var guard := 0
		while tt.is_active() and guard < 120:
			tt.step_transition(0.05)
			if absf(tt.rotation) > 0.0001 or tt.scale != Vector2.ONE:
				transitions_ok = false
			if is_instance_valid(spinner) and absf(spinner.rotation) > 0.0001:
				transitions_ok = false
			guard += 1
		if tt.get_state() != GlobeTravelTransitionScript.TravelState.SETTLED or bool(globe.get("_travel_cam_override")):
			transitions_ok = false
	_check(transitions_ok, "24 consecutive Globe <-> pravek_ua/antika/rim transitions settle with zero rotation/scale/override drift")

	# 3. RegionalMap25D opens with exact scale=1, rotation=0, position=0 (no zoom-pop shift)
	var rmap := RegionalMap25DScript.new()
	rmap.size = Vector2(1366, 768)
	root.add_child(rmap)
	await process_frame
	rmap.open_region("pravek_ua", prof, "en")
	await process_frame
	_check(rmap.scale == Vector2.ONE and absf(rmap.rotation) < 0.0001 and rmap.position == Vector2.ZERO and rmap.modulate.a >= 0.99,
		"RegionalMap25D opens stabilized at scale=1, rot=0, pos=0, alpha=1 (no zoom-pop shift)")
	rmap.close_region()
	rmap.queue_free()
	tt.queue_free()
	globe.queue_free()
	await process_frame


func _test_p8_03_pravek_grounding() -> void:
	print("\n--- P8-03: Full Prehistoric Ukraine (pravek_ua) Grounding Audit ---")
	var d := RegionalEnvDiorama25DScript.new()
	d.size = Vector2(1366, 768)
	root.add_child(d)
	var encs := CampaignEncounterAtlas.get_era_encounters("pravek_ua")
	# Run staged build WITHOUT static mesh merge so individual node bounds/positions are directly auditable
	var b_steps: Array = d.begin_staged_era_build("pravek_ua", encs)
	for sdict in b_steps:
		var ph := String((sdict as Dictionary).get("phase", ""))
		if "Merging" in ph or "Finalizing" in ph:
			break
		d.step_staged_era_build()
	await process_frame

	var float_tol := 0.08
	var floating_count := 0
	var grounded_checked := 0
	var exempt_count := 0

	# A. Audit ALL 5 EncounterLocation3D pads & sub-props
	var pts: Array[Vector3] = d.get_landmark_world_positions()
	var lm_root := d.get("_landmarks_root") as Node3D
	for i in range(pts.size()):
		var p := pts[i]
		var th := float(d.call("_sample_terrain_h", "pravek_ua", p.x, p.z))
		var diff := p.y - th
		grounded_checked += 1
		var eid := str(encs[i].get("id", "LM_%d" % i))
		if absf(diff) > float_tol:
			floating_count += 1
			push_error("  FLOAT LM[%d] %s pos=(%.2f,%.3f,%.2f) th=%.3f diff=%+.3f" % [i, eid, p.x, p.y, p.z, th, diff])
		else:
			print("  [AUDIT OK] %s pad pos=(%.1f,%.3f,%.1f) th=%.3f diff=%+.3f" % [eid, p.x, p.y, p.z, th, diff])
		if is_instance_valid(lm_root) and i < lm_root.get_child_count():
			var loc := lm_root.get_child(i)
			var subs: Array = loc.get_meta("grounding_subprops", [])
			for sdict_v in subs:
				if sdict_v is Dictionary:
					var sd := sdict_v as Dictionary
					var wp: Vector3 = sd["world_pos"]
					var w_min_y := float(sd["world_min_y"])
					var exp_y := float(sd["expected_min_ground_y"])
					var gdiff := w_min_y - exp_y
					grounded_checked += 1
					if gdiff > float_tol:
						floating_count += 1
						push_error("  FLOAT SUBPROP %s/%s pos=(%.2f,%.2f,%.2f) min_y=%.3f exp=%.3f diff=%+.3f" % [eid, str(sd["glb"]), wp.x, wp.y, wp.z, w_min_y, exp_y, gdiff])

	# B. Audit ALL StaticEnv & WindAnimatedEnv nodes + MultiMeshes
	var era_root := d.get("_era_root") as Node3D
	var static_env := d.get("_static_env") as Node3D
	var wind_root := d.get("_wind_root") as Node3D
	for grp in [static_env, wind_root]:
		if not is_instance_valid(grp):
			continue
		for ch in grp.get_children():
			if ch.has_meta("grounding_exempt"):
				exempt_count += 1
				continue
			if ch is MultiMeshInstance3D:
				var mmi := ch as MultiMeshInstance3D
				var mm := mmi.multimesh
				if mm == null or mm.mesh == null:
					continue
				var a := mm.mesh.get_aabb()
				var xfs: Array = mmi.get_meta("grounding_xforms", [])
				var inst_floats := 0
				var max_gap := -999.0
				for xf_v in xfs:
					if not (xf_v is Transform3D):
						continue
					var xf := xf_v as Transform3D
					var min_y := 99999.0
					var sc_vec := xf.basis.get_scale()
					var hx := maxf(0.15, a.size.x * sc_vec.x * 0.45) if "Rock_" in mmi.name else 0.12
					var hz := maxf(0.15, a.size.z * sc_vec.z * 0.45) if "Rock_" in mmi.name else 0.12
					var exp_y := _sample_footprint_min_h(d, xf.origin.x, xf.origin.z, Vector2(hx, hz))
					for ix in [0, 1]:
						for iy in [0, 1]:
							for iz in [0, 1]:
								var wc := xf * (a.position + Vector3(a.size.x * float(ix), a.size.y * float(iy), a.size.z * float(iz)))
								min_y = minf(min_y, wc.y)
					var gdiff := min_y - exp_y
					grounded_checked += 1
					if gdiff > float_tol:
						inst_floats += 1
						floating_count += 1
						max_gap = maxf(max_gap, gdiff)
				if inst_floats > 0:
					push_error("  FLOAT MM %s: %d/%d max_gap=%+.3f aabb_y=%.3f" % [mmi.name, inst_floats, xfs.size(), max_gap, a.position.y])
				else:
					print("  [AUDIT OK] MM %s count=%d local_min_y=%.3f" % [mmi.name, xfs.size(), a.position.y])
			elif ch is Node3D:
				var nd := ch as Node3D
				if nd.name == "PrehistoricRiverWaterfall":
					exempt_count += 1
					continue
				if nd.name == "PrehistoricBridgeRocks":
					for rch in nd.get_children():
						if rch is Node3D and not ("BridgeRampSill" in rch.name):
							var rnd := rch as Node3D
							var rab := _world_aabb(rnd)
							var rth := float(d.call("_sample_terrain_h", "pravek_ua", rnd.global_position.x, rnd.global_position.z))
							var rdiff := rab.position.y - rth
							grounded_checked += 1
							if rdiff > float_tol:
								floating_count += 1
								push_error("  FLOAT BRIDGE_ROCK %s pos=(%.2f,%.2f,%.2f) min_y=%.3f th=%.3f diff=%+.3f" % [rnd.name, rnd.global_position.x, rnd.global_position.y, rnd.global_position.z, rab.position.y, rth, rdiff])
					continue
				var ab := _world_aabb(nd)
				if ab.size.length() < 0.01:
					continue
				var p := nd.global_position
				var exp_min := _sample_footprint_min_h(d, p.x, p.z, Vector2(ab.size.x * 0.45, ab.size.z * 0.45))
				var gdiff := ab.position.y - exp_min
				grounded_checked += 1
				if gdiff > float_tol:
					floating_count += 1
					push_error("  FLOAT NODE %s pos=(%.2f,%.2f,%.2f) min_y=%.3f exp_min=%.3f diff=%+.3f" % [nd.name, p.x, p.y, p.z, ab.position.y, exp_min, gdiff])
				else:
					print("  [AUDIT OK] NODE %s pos=(%.1f,%.2f,%.1f) diff_min=%+.3f" % [nd.name, p.x, p.y, p.z, gdiff])

	# Count intentional airborne exemptions (clouds + weather)
	for ch in era_root.get_children():
		if "SkyCloud" in ch.name or ch.name == "RegionWeatherController":
			exempt_count += 1

	print("  [GROUNDING SUMMARY] checked=%d exempt=%d floating_count=%d" % [grounded_checked, exempt_count, floating_count])
	_check(grounded_checked >= 500, "Grounding audit inspected >=500 objects/instances (got %d)" % grounded_checked)
	_check(floating_count == 0, "Prehistoric Ukraine grounding audit achieved floating_count == 0 (got %d)" % floating_count)
	d.free()
	await process_frame
