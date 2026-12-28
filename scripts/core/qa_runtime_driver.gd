class_name QaRuntimeDriver
extends Node

## Strictly opt-in exported-EXE runtime QA & OpenGL 3.3 screenshot driver.
## Activated ONLY when --qa-capture-dir=<path> is passed on the command line.
## Zero impact on normal player launches.

const SuitIdentityRegistry := preload("res://scripts/core/suit_identity_registry.gd")
const BuildIdentity := preload("res://scripts/core/build_identity.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const CharacterRig3D := preload("res://scripts/battle/character_rig_3d.gd")

var _root: Node
var _out_dir: String = ""
var _req_res: Vector2i = Vector2i(1600, 900)
var _results: Dictionary = {}
var _sfx_during_comic: Array[String] = []


static func get_cli_arg_value(flag_prefix: String) -> String:
	var all_args := OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	for a in all_args:
		var s := String(a)
		if s.begins_with(flag_prefix):
			return s.substr(flag_prefix.length()).strip_edges()
	return ""


static func has_cli_flag(flag: String) -> bool:
	var all_args := OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	for a in all_args:
		if String(a) == flag:
			return true
	return false


static func maybe_attach(root: Node) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var out_dir := get_cli_arg_value("--qa-capture-dir=")
	if out_dir.is_empty():
		return false
	var drv := QaRuntimeDriver.new()
	drv.name = "QaRuntimeDriver"
	drv._root = root
	drv._out_dir = out_dir
	var res_str := get_cli_arg_value("--qa-res=")
	if res_str.contains("x"):
		var parts := res_str.split("x")
		if parts.size() == 2:
			drv._req_res = Vector2i(maxi(1024, int(parts[0])), maxi(600, int(parts[1])))
	root.add_child(drv)
	return true


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var safety := get_tree().create_timer(240.0)
	safety.timeout.connect(func():
		push_error("[QA_DRIVER] Safety timeout hit at 240s!")
		_results["status"] = "TIMEOUT"
		_write_results()
		get_tree().quit(124)
	)
	call_deferred("_run_all")


func _wait_frames(count: int = 8) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _wait_sec(sec: float) -> void:
	await get_tree().create_timer(sec).timeout
	await _wait_frames(4)


func _save_shot(filename: String) -> String:
	await _wait_frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		push_error("[QA_DRIVER] Empty viewport image for %s" % filename)
		return ""
	var p := _out_dir.path_join(filename)
	img.save_png(p)
	print("[QA_DRIVER] CAPTURED %s (%dx%d)" % [p, img.get_width(), img.get_height()])
	return p


func _write_results() -> void:
	var p := _out_dir.path_join("qa_runtime_results.json")
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_results, "  "))
		f.close()
		print("[QA_DRIVER] WROTE %s" % p)


func _run_all() -> void:
	var Catalog := load("res://scripts/lialo_catalog.gd")
	var dev_on: bool = Catalog.is_dev_unlock_all_campaigns_enabled()
	var dev_src: String = Catalog.get_dev_unlock_source()

	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(_req_res)
	await _wait_sec(0.8)

	var init_prof: Dictionary = _root.get("run_profile")
	var before_cleared := JSON.stringify(init_prof.get("era_cleared", {}))
	var before_visited := JSON.stringify(init_prof.get("visited_eras", []))
	var opts: Dictionary = _root.get("game_options")

	_results = {
		"build_banner": BuildIdentity.format_banner(dev_on),
		"short_commit": BuildIdentity.get_short_commit(),
		"full_commit": BuildIdentity.get_full_commit(),
		"dirty": BuildIdentity.is_dirty(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"dev_unlock_active": dev_on,
		"dev_unlock_source": dev_src,
		"language_boot": str(opts.get("language", "unknown")),
		"resolution": "%dx%d" % [_req_res.x, _req_res.y],
		"executable": OS.get_executable_path(),
		"screenshots": [],
		"opp_audit": [],
		"errors": [],
	}

	var is_1366 := (_req_res.x <= 1400)

	# 1. Lobby branding (dismiss Quick Setup modal cleanly so true Lobby + LIALO logo + 4 suit shields are visible!)
	_root.call("_switch_to", 1) # ScreenState.MAIN_MENU
	await _wait_sec(0.5)
	if _root.has_method("_dismiss_alpha_welcome_modal"):
		_root.call("_dismiss_alpha_welcome_modal")
	var opts_mut: Dictionary = _root.get("game_options")
	opts_mut["alpha_welcome_seen_v02"] = true
	await _wait_sec(0.8)

	if has_cli_flag("--qa-batch-b-only"):
		await _run_batch_b_only(before_cleared, before_visited)
		return
	if has_cli_flag("--qa-comics-waterfall-only"):
		await _run_comics_waterfall_only(before_cleared, before_visited)
		return
	if has_cli_flag("--qa-playtest-smoke"):
		await _run_playtest_smoke()
		return

	_results["screenshots"].append(await _save_shot("lobby_branding.png"))

	# 2. Official 4 suit cards showcase (loaded directly from exported PCK)
	await _capture_suit_cards_grid()

	# 3. Deck Builder (tab 4 -> step 5 seal picker with all 16 official suit buttons expanded)
	_root.call("_open_collection_modal", 4)
	await _wait_sec(0.6)
	var db_panel = _root.get("collection_deck_builder")
	if is_instance_valid(db_panel):
		if db_panel.has_method("_go_to_step"):
			db_panel.call("_go_to_step", 4)
		db_panel.set("_editing_seal_slot", 0)
		if db_panel.has_method("_rebuild_ui"):
			db_panel.call("_rebuild_ui")
	await _wait_sec(0.5)
	_results["screenshots"].append(await _save_shot("deck_builder.png"))
	var dm = _root.get("deck_modal")
	if is_instance_valid(dm):
		dm.visible = false
	await _wait_sec(0.35)

	# 4. Shop modal (Peddler's Stall 3D) -> capture then close BOTH 3D stall and 2D modal cleanly!
	_root.call("_open_shop_modal", false)
	await _wait_sec(0.9)
	_results["screenshots"].append(await _save_shot("shop.png"))
	var psc = _root.get("peddler_stall_container")
	if is_instance_valid(psc):
		psc.visible = false
	var psv = _root.get("peddler_stall_viewport")
	if is_instance_valid(psv):
		psv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var sm = _root.get("shop_modal")
	if is_instance_valid(sm):
		sm.visible = false
	await _wait_sec(0.35)

	# 5. Global Opening Comic (all 8 panels, 0 stray SFX check, replay & exit -> Globe!)
	if not is_1366:
		await _capture_opening_comic_and_transition()
	else:
		_root.call("_enter_campaign_world_map")
		await _wait_sec(1.8)

	# Wait for Globe to be ready
	var t_wait := 0.0
	while t_wait < 12.0:
		var gl = _get_globe()
		if is_instance_valid(gl) and gl.visible:
			break
		await _wait_sec(0.4)
		t_wait += 0.4
	await _wait_sec(1.2)
	_results["screenshots"].append(await _save_shot("globe_dev_unlock.png"))

	# 6. Prehistoric Ukraine via REAL Globe pin click
	var globe := _get_globe()
	if is_instance_valid(globe):
		var p_btn := globe.find_child("AtlasEraPin_pravek_ua", true, false) as Button
		_results["globe_pravek_pin_found"] = is_instance_valid(p_btn)
		if is_instance_valid(p_btn):
			p_btn.pressed.emit()
		else:
			_root.call("_open_region_map", "pravek_ua")
	else:
		_root.call("_open_region_map", "pravek_ua")
	await _wait_sec(2.0)

	var rmap := _root.get("regional_map_25d") as Control
	var dio := _get_diorama(rmap)
	if is_instance_valid(rmap):
		var pin_cnt := 0
		var pins_arr = rmap.get("_pin_buttons")
		if pins_arr is Array:
			pin_cnt = (pins_arr as Array).size()
		_results["pravek_pin_count"] = pin_cnt

	# Overview
	_results["screenshots"].append(await _save_shot("pravek_overview.png"))

	if not is_1366 and is_instance_valid(dio):
		# Zoomed Prehistoric timber bridge + road connection
		var bpos: Vector3 = dio.get("_pravek_bridge_pos")
		if bpos.x > -500.0:
			dio.call("set_camera_zoom", 1.16, true)
			dio.call("set_camera_pan", Vector2(bpos.x * 0.92, bpos.z * 0.85), true)
			await _wait_sec(0.6)
			_results["screenshots"].append(await _save_shot("pravek_bridge.png"))
		# Northern rocky mountain ridge + Desna river gravel banks
		dio.call("set_camera_zoom", 0.95, true)
		dio.call("set_camera_pan", Vector2(1.0, -13.0), true)
		await _wait_sec(0.6)
		_results["screenshots"].append(await _save_shot("pravek_river_mountain.png"))
		# Track active winged bird GLB model
		var wildlife = dio.get("_wildlife_actors")
		var hawk_pos := Vector3(-10.0, 5.2, -2.0)
		var hawk_wings_ok := false
		if wildlife is Array:
			var bird_count := 0
			for wa in (wildlife as Array):
				if wa is Dictionary and str((wa as Dictionary).get("kind", "")) == "bird":
					bird_count += 1
					var nd = (wa as Dictionary).get("node")
					if is_instance_valid(nd) and "prv_steppe_hawk" in str(nd.name):
						hawk_pos = (nd as Node3D).position
						hawk_wings_ok = is_instance_valid((wa as Dictionary).get("wing_l")) and is_instance_valid((wa as Dictionary).get("wing_r"))
			_results["pravek_bird_count"] = bird_count
			_results["pravek_hawk_wings_animated"] = hawk_wings_ok
		dio.call("set_camera_zoom", 1.18, true)
		dio.call("set_camera_pan", Vector2(hawk_pos.x * 0.85, hawk_pos.z * 0.85), true)
		await _wait_sec(0.6)
		_results["screenshots"].append(await _save_shot("pravek_birds.png"))
		dio.call("reset_camera", true)

	# Launch Prehistoric encounters 0, 2, 4 via REAL region encounter route!
	await _audit_and_capture_battle("pravek_ua", 0, "pravek_battle_0.png", true)
	if not is_1366:
		await _audit_and_capture_battle("pravek_ua", 2, "pravek_battle_2.png", false)
		await _audit_and_capture_battle("pravek_ua", 4, "pravek_battle_4.png", false)

	# 7. Return to Globe (ScreenState.WORLD_3D == 2) -> directly open Ancient Egypt via REAL pin click
	print("[QA_DRIVER] Returning to Globe for Egypt...")
	_root.call("_switch_to", 2) # ScreenState.WORLD_3D
	await _wait_sec(1.2)
	globe = _get_globe()
	if is_instance_valid(globe):
		var e_btn := globe.find_child("AtlasEraPin_antika", true, false) as Button
		_results["globe_egypt_pin_found"] = is_instance_valid(e_btn)
		if is_instance_valid(e_btn):
			e_btn.pressed.emit()
		else:
			_root.call("_open_region_map", "antika")
	await _wait_sec(1.8)
	_results["screenshots"].append(await _save_shot("egypt_map.png"))
	await _audit_and_capture_battle("antika", 0, "egypt_opponent.png", false)

	# 8. Return to Globe (ScreenState.WORLD_3D == 2) -> directly open Imperial Rome via REAL pin click
	print("[QA_DRIVER] Returning to Globe for Rome...")
	_root.call("_switch_to", 2) # ScreenState.WORLD_3D
	await _wait_sec(1.2)
	globe = _get_globe()
	if is_instance_valid(globe):
		var r_btn := globe.find_child("AtlasEraPin_rim", true, false) as Button
		_results["globe_rome_pin_found"] = is_instance_valid(r_btn)
		if is_instance_valid(r_btn):
			r_btn.pressed.emit()
		else:
			_root.call("_open_region_map", "rim")
	await _wait_sec(1.8)
	_results["screenshots"].append(await _save_shot("rome_map.png"))

	# Roman Tiber Bridge close-up + pin projection drift verification
	rmap = _root.get("regional_map_25d") as Control
	dio = _get_diorama(rmap)
	if is_instance_valid(rmap) and is_instance_valid(dio):
		dio.call("set_camera_zoom", 0.92, true)
		dio.call("set_camera_pan", Vector2(2.0, 2.0), true)
		await _wait_sec(0.5)
		var max_drift := 0.0
		var pins_a = rmap.get("_pin_buttons")
		if pins_a is Array:
			for pi in range((pins_a as Array).size()):
				var pbtn := (pins_a as Array)[pi] as Button
				if not is_instance_valid(pbtn) or not pbtn.visible:
					continue
				var proj: Dictionary = dio.call("get_landmark_projection", pi)
				if bool(proj.get("visible", false)):
					var expected_c: Vector2 = proj["pos"]
					var actual_c: Vector2 = pbtn.position + pbtn.size * 0.5
					max_drift = maxf(max_drift, expected_c.distance_to(actual_c))
		_results["rome_pin_max_drift_px"] = snappedf(max_drift, 0.01)
		_results["screenshots"].append(await _save_shot("rome_bridge.png"))

	# Rome Centurion (enc 0) & Caesar Boss (enc 9)
	await _audit_and_capture_battle("rim", 0, "rome_centurion.png", false)
	if not is_1366:
		await _audit_and_capture_battle("rim", 9, "rome_caesar.png", false)

	# 9. Verify Save Isolation under Dev Unlock
	var after_prof: Dictionary = _root.get("run_profile")
	var after_cleared := JSON.stringify(after_prof.get("era_cleared", {}))
	var after_visited := JSON.stringify(after_prof.get("visited_eras", []))
	_results["save_isolation_ok"] = (before_cleared == after_cleared) and (before_visited == after_visited)
	_results["era_cleared_before"] = before_cleared
	_results["era_cleared_after"] = after_cleared
	_results["visited_before"] = before_visited
	_results["visited_after"] = after_visited
	_results["status"] = "PASS"
	_write_results()
	await _wait_sec(0.3)
	get_tree().quit(0)


func _run_batch_b_only(before_cleared: String, before_visited: String) -> void:
	print("[QA_DRIVER] Running --qa-batch-b-only visual capture...")
	_results["mode"] = "batch_b_only"
	_root.call("_enter_campaign_world_map")
	var t_wait := 0.0
	while t_wait < 12.0:
		var gl = _get_globe()
		if is_instance_valid(gl) and gl.visible:
			break
		await _wait_sec(0.4)
		t_wait += 0.4
	await _wait_sec(1.4)

	var globe := _get_globe()
	var pins_enabled := {}
	if is_instance_valid(globe):
		for eid in ["pravek_ua", "antika", "rim"]:
			var b := globe.find_child("AtlasEraPin_%s" % eid, true, false) as Button
			pins_enabled[eid] = is_instance_valid(b) and not b.disabled
	_results["globe_pins_enabled"] = pins_enabled
	_results["screenshots"].append(await _save_shot("demo_globe.png"))

	# 1. Prehistoric Ukraine (P8-26 settlement variation)
	if is_instance_valid(globe):
		var p_btn := globe.find_child("AtlasEraPin_pravek_ua", true, false) as Button
		if is_instance_valid(p_btn):
			p_btn.pressed.emit()
		else:
			_root.call("_open_region_map", "pravek_ua")
	else:
		_root.call("_open_region_map", "pravek_ua")
	await _wait_sec(2.5)
	var rmap := _root.get("regional_map_25d") as Control
	var dio := _get_diorama(rmap)
	if is_instance_valid(dio):
		dio.call("set_camera_zoom", 0.46, true)
		dio.call("set_camera_pan", Vector2(-32.0, 2.0), true)
		await _wait_sec(0.7)
	_results["screenshots"].append(await _save_shot("demo_pravek_map.png"))

	# 2. Ancient Egypt map (P8-28 dunes) & duel (P8-29 opponent bust)
	_root.call("_switch_to", 2)
	await _wait_sec(1.2)
	globe = _get_globe()
	if is_instance_valid(globe):
		var e_btn := globe.find_child("AtlasEraPin_antika", true, false) as Button
		if is_instance_valid(e_btn):
			e_btn.pressed.emit()
		else:
			_root.call("_open_region_map", "antika")
	else:
		_root.call("_open_region_map", "antika")
	await _wait_sec(2.5)
	_results["screenshots"].append(await _save_shot("demo_egypt_map.png"))
	await _audit_and_capture_battle("antika", 0, "demo_egypt_duel.png", false)

	# 3. Imperial Rome map (P8-32 north mountains) & buildings (P8-31)
	_root.call("_switch_to", 2)
	await _wait_sec(1.2)
	globe = _get_globe()
	if is_instance_valid(globe):
		var r_btn := globe.find_child("AtlasEraPin_rim", true, false) as Button
		if is_instance_valid(r_btn):
			r_btn.pressed.emit()
		else:
			_root.call("_open_region_map", "rim")
	else:
		_root.call("_open_region_map", "rim")
	await _wait_sec(2.5)
	rmap = _root.get("regional_map_25d") as Control
	dio = _get_diorama(rmap)
	if is_instance_valid(dio):
		dio.call("set_camera_zoom", 0.44, true)
		dio.call("set_camera_pan", Vector2(0.0, -5.0), true)
		await _wait_sec(0.7)
	_results["screenshots"].append(await _save_shot("demo_rome_map.png"))
	if is_instance_valid(dio):
		dio.call("set_camera_zoom", 0.56, true)
		dio.call("set_camera_pan", Vector2(-20.0, -1.0), true)
		await _wait_sec(0.7)
	_results["screenshots"].append(await _save_shot("demo_rome_buildings.png"))

	# Save-state isolation check
	var after_prof: Dictionary = _root.get("run_profile")
	var after_cleared := JSON.stringify(after_prof.get("era_cleared", {}))
	var after_visited := JSON.stringify(after_prof.get("visited_eras", []))
	_results["save_isolation_ok"] = (before_cleared == after_cleared) and (before_visited == after_visited)
	_results["era_cleared_before"] = before_cleared
	_results["era_cleared_after"] = after_cleared
	_results["visited_before"] = before_visited
	_results["visited_after"] = after_visited
	_results["status"] = "PASS"
	_write_results()
	await _wait_sec(0.3)
	get_tree().quit(0)


func _run_comics_waterfall_only(before_cleared: String, before_visited: String) -> void:
	print("[QA_DRIVER] Running --qa-comics-waterfall-only visual capture...")
	_results["mode"] = "comics_waterfall_only"
	_sfx_during_comic.clear()
	_root.call("start_campaign_entry_flow")
	await _wait_sec(0.9)
	var cp = _root.get("comic_player")
	if is_instance_valid(cp):
		var on_sfx := func(sk: String): _sfx_during_comic.append(sk)
		cp.sfx_requested.connect(on_sfx)
		var loops_d: Dictionary = cp.get("_cinema_fullframe_loops")
		_results["comic_loops_loaded"] = {
			"p4_frames": (loops_d[3].get("frames", []) as Array).size() if loops_d.has(3) else 0,
			"p5_frames": (loops_d[4].get("frames", []) as Array).size() if loops_d.has(4) else 0,
			"p8_frames": (loops_d[7].get("frames", []) as Array).size() if loops_d.has(7) else 0,
		}
		var p8_meta_p := "res://assets/story/comics/COMIC_GLOBAL_OPENING/anim_layers/p8_loop_meta.json"
		if FileAccess.file_exists(p8_meta_p):
			var mf := FileAccess.open(p8_meta_p, FileAccess.READ)
			var mp: Variant = JSON.parse_string(mf.get_as_text())
			mf.close()
			if mp is Dictionary:
				_results["comic_p8_fx_type"] = str((mp as Dictionary).get("fx_type", ""))
				_results["comic_p8_frames"] = ((mp as Dictionary).get("frames", []) as Array).size()
				_results["comic_p8_snow_removed"] = bool((mp as Dictionary).get("snow_removed", false))
		_results["legacy_p5_L1_exists"] = FileAccess.file_exists("res://assets/story/comics/COMIC_GLOBAL_OPENING/p5_L1_mid.png")
		_results["legacy_p5_L2_exists"] = FileAccess.file_exists("res://assets/story/comics/COMIC_GLOBAL_OPENING/p5_L2_fg.png")

		var panel_imgs: Array[Image] = []
		for pi in range(8):
			await _wait_sec(0.55)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if img != null and not img.is_empty():
				var fname := "demo_comic_p%d.png" % (pi + 1)
				img.save_png(_out_dir.path_join(fname))
				_results["screenshots"].append(_out_dir.path_join(fname))
				panel_imgs.append(img.duplicate())
				print("[QA_DRIVER] CAPTURED %s" % fname)
			if pi == 7:
				var ld_opt: Variant = cp.get("_cinema_fullframe_loops")
				if ld_opt is Dictionary and (ld_opt as Dictionary).has(7):
					var l7: Dictionary = (ld_opt as Dictionary)[7]
					var lnode := l7.get("node", null) as TextureRect
					var lframes: Array = l7.get("frames", [])
					if is_instance_valid(lnode) and lframes.size() >= 13:
						lnode.texture = lframes[0]
						await _wait_frames(5)
						_results["screenshots"].append(await _save_shot("demo_comic_p8_f00.png"))
						lnode.texture = lframes[12]
						await _wait_frames(5)
						_results["screenshots"].append(await _save_shot("demo_comic_p8_f12.png"))
			if pi < 7:
				cp.set("_advance_cooldown", 0.0)
				cp.call("advance_or_finish")

		if panel_imgs.size() == 8:
			var tw := 480
			var th := 270
			var sheet := Image.create(tw * 4, th * 2, false, Image.FORMAT_RGBA8)
			for i in range(8):
				var im := panel_imgs[i].duplicate()
				im.convert(Image.FORMAT_RGBA8)
				im.resize(tw, th, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(im, Rect2i(0, 0, tw, th), Vector2i((i % 4) * tw, (i / 4) * th))
			var sp_out := _out_dir.path_join("demo_comic_contact_sheet.png")
			sheet.save_png(sp_out)
			_results["screenshots"].append(sp_out)
			print("[QA_DRIVER] CAPTURED demo_comic_contact_sheet.png")

		cp.set("_advance_cooldown", 0.0)
		cp.call("advance_or_finish")
		await _wait_sec(0.8)
		if cp.sfx_requested.is_connected(on_sfx):
			cp.sfx_requested.disconnect(on_sfx)
	_results["comic_stray_sfx_count"] = _sfx_during_comic.size()
	_results["comic_stray_sfx"] = _sfx_during_comic.duplicate()

	# Wait for Globe then enter Prehistoric Ukraine directly
	var t_wait := 0.0
	while t_wait < 12.0:
		var gl = _get_globe()
		if is_instance_valid(gl) and gl.visible:
			break
		await _wait_sec(0.4)
		t_wait += 0.4
	await _wait_sec(1.0)
	var globe := _get_globe()
	if is_instance_valid(globe):
		var p_btn := globe.find_child("AtlasEraPin_pravek_ua", true, false) as Button
		if is_instance_valid(p_btn):
			p_btn.pressed.emit()
		else:
			_root.call("_open_region_map", "pravek_ua")
	else:
		_root.call("_open_region_map", "pravek_ua")
	await _wait_sec(3.0)

	var rmap := _root.get("regional_map_25d") as Control
	var dio := _get_diorama(rmap)
	if is_instance_valid(dio):
		dio.call("set_camera_zoom", 0.42, true)
		dio.call("set_camera_pan", Vector2(-21.5, -15.0), true)
		await _wait_sec(0.7)
		_results["screenshots"].append(await _save_shot("demo_river_wf_overview.png"))

		dio.call("set_camera_zoom", 0.52, true)
		dio.call("set_camera_pan", Vector2(-22.5, -18.5), true)
		await _wait_sec(0.7)
		_results["screenshots"].append(await _save_shot("demo_river_wf_closeup.png"))

		dio.call("set_camera_zoom", 0.34, true)
		dio.call("set_camera_pan", Vector2(-18.0, 26.0), true)
		await _wait_sec(0.7)
		_results["screenshots"].append(await _save_shot("demo_river_south_exit.png"))

		dio.call("set_camera_zoom", 0.34, true)
		dio.call("set_camera_pan", Vector2(-21.0, 2.0), true)
		await _wait_sec(0.7)
		_results["screenshots"].append(await _save_shot("demo_river_full_minzoom.png"))

		dio.call("set_camera_zoom", 0.52, true)
		dio.call("set_camera_pan", Vector2(-21.2, 2.6), true)
		await _wait_sec(0.7)
		_results["screenshots"].append(await _save_shot("demo_river_bridge_banks.png"))

		_results["wf_node_exists"] = is_instance_valid(dio.find_child("PrehistoricRiverWaterfall", true, false))
		_results["south_bluffs_exist"] = is_instance_valid(dio.find_child("PrehistoricSouthernExitBluffs", true, false))

	var after_prof: Dictionary = _root.get("run_profile")
	var after_cleared := JSON.stringify(after_prof.get("era_cleared", {}))
	var after_visited := JSON.stringify(after_prof.get("visited_eras", []))
	_results["save_isolation_ok"] = (before_cleared == after_cleared) and (before_visited == after_visited)
	_results["era_cleared_before"] = before_cleared
	_results["era_cleared_after"] = after_cleared
	_results["visited_before"] = before_visited
	_results["visited_after"] = after_visited
	_results["status"] = "PASS"
	_write_results()
	await _wait_sec(0.3)
	get_tree().quit(0)


func _get_globe() -> Control:
	var cws = _root.get("_campaign_world_system_inst")
	if is_instance_valid(cws):
		var g = cws.get("globe")
		if is_instance_valid(g):
			return g as Control
	var found := _root.find_child("GlobalWorldGlobe3D", true, false)
	return found as Control if is_instance_valid(found) else null


func _get_diorama(rmap: Control) -> Control:
	if not is_instance_valid(rmap):
		return null
	var d = rmap.get("_env_diorama")
	return d as Control if is_instance_valid(d) else null


func _capture_suit_cards_grid() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	_root.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.04, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_CENTER)
	hb.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hb.grow_vertical = Control.GROW_DIRECTION_BOTH
	hb.add_theme_constant_override("separation", 34)
	layer.add_child(hb)
	var samples := [
		["CERVEN", "CERVEN_E", "Hearts (CERVEN_E)"],
		["ZELEN", "ZELEN_K", "Leaves (ZELEN_K)"],
		["ZALUD", "ZALUD_H", "Acorns (ZALUD_H)"],
		["GULA", "GULA_7", "Bells (GULA_7)"],
	]
	for sp in samples:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 18)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		var card_tr := TextureRect.new()
		var card_p := "res://assets/cards/%s.png" % sp[1]
		if ResourceLoader.exists(card_p):
			card_tr.texture = load(card_p) as Texture2D
		card_tr.custom_minimum_size = Vector2(210, 310)
		card_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vb.add_child(card_tr)
		var em_tr := SuitIdentityRegistry.make_suit_icon_rect(sp[0], 96.0, true)
		em_tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(em_tr)
		var lbl := Label.new()
		lbl.text = str(sp[2])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56))
		vb.add_child(lbl)
		hb.add_child(vb)
	await _wait_sec(0.35)
	_results["screenshots"].append(await _save_shot("suit_cards_grid.png"))
	layer.queue_free()
	await _wait_frames(3)


func _capture_opening_comic_and_transition() -> void:
	_sfx_during_comic.clear()
	_root.call("start_campaign_entry_flow")
	await _wait_sec(0.8)
	var cp = _root.get("comic_player")
	if is_instance_valid(cp):
		var on_sfx := func(sk: String): _sfx_during_comic.append(sk)
		cp.sfx_requested.connect(on_sfx)
		var panel_imgs: Array[Image] = []
		for pi in range(8):
			await _wait_sec(0.55)
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if img != null and not img.is_empty():
				panel_imgs.append(img.duplicate())
				if pi in [1, 3, 4]:
					var fname := "comic_p%d.png" % (pi + 1)
					img.save_png(_out_dir.path_join(fname))
					_results["screenshots"].append(_out_dir.path_join(fname))
					print("[QA_DRIVER] CAPTURED %s" % fname)
			if pi < 7:
				cp.call("advance_or_finish")
		# Build 4x2 contact sheet from live rendered EXE frames
		if panel_imgs.size() == 8:
			var tw := 480
			var th := 270
			var sheet := Image.create(tw * 4, th * 2, false, Image.FORMAT_RGBA8)
			for i in range(8):
				var im := panel_imgs[i].duplicate()
				im.convert(Image.FORMAT_RGBA8)
				im.resize(tw, th, Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(im, Rect2i(0, 0, tw, th), Vector2i((i % 4) * tw, (i / 4) * th))
			var sp_out := _out_dir.path_join("comic_overview_p1_p8.png")
			sheet.save_png(sp_out)
			_results["screenshots"].append(sp_out)
			print("[QA_DRIVER] CAPTURED %s" % sp_out)
		# Finish comic -> transitions cleanly into Globe
		cp.call("advance_or_finish")
		await _wait_sec(0.5)
		if cp.sfx_requested.is_connected(on_sfx):
			cp.sfx_requested.disconnect(on_sfx)
	_results["comic_stray_sfx_count"] = _sfx_during_comic.size()
	_results["comic_stray_sfx"] = _sfx_during_comic.duplicate()


func _audit_and_capture_battle(era_id: String, enc_idx: int, filename: String, also_capture_hand: bool) -> void:
	_root.call("_on_region_encounter_requested", era_id, enc_idx)
	await _wait_sec(2.4)
	var bt = _root.get("battle_3d")
	var enc := CampaignEncounterAtlas.get_encounter(era_id, enc_idx)
	var cid := str(enc.get("char_25d_id", ""))
	var prof := CharacterRig3D.get_profile(cid)
	var expected_glb := str(prof.get("model_glb", ""))
	var loaded_glb := ""
	if is_instance_valid(bt):
		var opp_root = bt.get("opp_silhouette_root")
		if is_instance_valid(opp_root):
			for ch in (opp_root as Node).get_children():
				if ch.has_meta("resolved_model_glb"):
					loaded_glb = str(ch.get_meta("resolved_model_glb"))
					break
	var rec := {
		"era_id": era_id,
		"enc_idx": enc_idx,
		"encounter_id": str(enc.get("id", "")),
		"char_25d_id": cid,
		"expected_glb": expected_glb,
		"loaded_glb": loaded_glb,
		"fallback": (expected_glb == "" or loaded_glb != expected_glb),
	}
	_results["opp_audit"].append(rec)
	print("[QA_DRIVER] OPP_CHECK %s" % JSON.stringify(rec))
	var sp := await _save_shot(filename)
	_results["screenshots"].append(sp)
	if also_capture_hand:
		await _wait_sec(2.0)
		var hp := await _save_shot("mixed_suit_hand.png")
		_results["screenshots"].append(hp)


func _run_playtest_smoke() -> void:
	print("[QA_DRIVER] Running --qa-playtest-smoke packaged disk-write check...")
	_results["mode"] = "playtest_smoke"
	_root.call("_on_region_encounter_requested", "antika", 2)
	await _wait_sec(2.6)
	var shot_path := await _save_shot("packaged_ptolemos_playtest.png")
	_results["screenshots"].append(shot_path)

	var bt = _root.get("battle_3d")
	var pt_active := false
	var sid := ""
	var spath := ""
	var src := ""
	var bug_modal_opened := false
	if is_instance_valid(bt):
		var pt = bt.get("_playtest")
		if pt != null:
			pt_active = bool(pt.call("is_active"))
			sid = str(pt.call("get_session_id"))
			spath = str(pt.call("get_session_file_path"))
			src = str(pt.call("get_source"))
		if bt.has_method("_pt_open_bug_modal"):
			bt.call("_pt_open_bug_modal")
			await _wait_sec(0.3)
			var bm = bt.get("_playtest_bug_modal")
			if is_instance_valid(bm):
				bug_modal_opened = true
				bm.emit_signal("report_submitted", "Clean-extract packaged build smoke verification (automated)", true)
				bm.call("close_modal")
				await _wait_sec(0.4)
		if pt != null and pt_active:
			pt.call("end_session", "qa_smoke_complete")

	_results["game_version"] = str(BuildIdentity.get_manifest().get("game_version", "unknown"))
	_results["playtest_active"] = pt_active
	_results["session_id"] = sid
	_results["session_file_path"] = spath
	_results["session_source"] = src
	_results["bug_modal_opened"] = bug_modal_opened
	_results["status"] = "PASS" if (pt_active and sid != "" and src == "test" and bug_modal_opened) else "FAIL"
	_write_results()
	await _wait_sec(0.3)
	get_tree().quit(0 if _results["status"] == "PASS" else 1)
