extends SceneTree
## Phase 4.1 End-to-End Acceptance Test (OpenGL 3.3 Compatibility + Headless Safe).
## Exercises REAL player-facing paths on res://scenes/main.tscn (downpour_root.gd):
##   1. Prehistoric Ukraine routing via _on_region_encounter_requested("pravek_ua", 0..4)
##   2. Unknown era_id guard (never falls back to Ancient Egypt index 0)
##   3. Direct dev-unlock navigation Globe -> Prehistory -> Globe -> Egypt -> Egypt battle -> Globe -> Rome
##      with strict fresh-save isolation (visited_eras & era_cleared remain unmutated!)
##   4. Official 4 card suit emblems & LialoIcons routing + Lobby / DeckBuilder / Shop / Sculpt / Hand captures
##   5. Opening comic audio check (0 sfx_requested across all 8 slides + replay + exit, BGM active)

const Catalog := preload("res://scripts/lialo_catalog.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const Rig3D := preload("res://scripts/battle/character_rig_3d.gd")
const SuitReg := preload("res://scripts/core/suit_identity_registry.gd")
const Icons := preload("res://scripts/ui/lialo_icons.gd")
const BuildId := preload("res://scripts/core/build_identity.gd")
const MainScene := preload("res://scenes/main.tscn")

const SHOT_DIR := "res://docs/reports/phase4_1_screenshots"

var _pass := 0
var _fail := 0
var _is_gpu := false
var _capture_shots := false
var _sfx_emitted: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
		print("PASS: ", msg)
	else:
		_fail += 1
		push_error("FAIL: " + msg)


func _init() -> void:
	create_timer(100.0).timeout.connect(func():
		push_error("FAIL: verify_phase4_1_acceptance timed out")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _capture(filename: String) -> void:
	if not _is_gpu or not _capture_shots:
		return
	await _wait_frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var abs_dir := ProjectSettings.globalize_path(SHOT_DIR)
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var out_p := abs_dir.path_join(filename)
		var err := img.save_png(out_p)
		if err == OK:
			print("CAPTURED: ", filename, " (", img.get_width(), "x", img.get_height(), ")")
		else:
			push_error("FAIL: Could not save screenshot " + out_p)


func _force_encounter_sync(main_node: Node, era_id: String, enc_idx: int) -> Dictionary:
	# Invoke the EXACT real player routing callback from RegionalMap25D
	main_node.call("_on_region_encounter_requested", era_id, enc_idx)
	# Wait for transition & battle start to finish (skipping story comic overlay in test)
	for _tick in range(180):
		await process_frame
		if is_instance_valid(main_node.get("comic_player")) and main_node.comic_player.visible:
			main_node.comic_player.call("skip_scene")
		var bt = main_node.get("_battle_3d_inst")
		if is_instance_valid(bt) and bt.visible:
			var sd: Dictionary = bt.get("active_stage_data")
			if str(sd.get("era_id", "")) == era_id and int(sd.get("encounter_idx", -1)) == enc_idx:
				break
	await _wait_frames(8)
	var bt2 = main_node.get("_battle_3d_inst")
	if not is_instance_valid(bt2):
		return {}
	var sd2: Dictionary = bt2.get("active_stage_data")
	var e_id_actual := str(sd2.get("era_id", ""))
	var enc_id_actual := str(sd2.get("id", ""))
	var tier: int = bt2.call("_get_opponent_visual_tier")
	var npc_p := str(bt2.get("active_npc_personality"))
	var resolved_char: String = bt2.call("_resolve_opponent_character_25d_id", e_id_actual, tier, npc_p)
	var prof := Rig3D.get_profile(resolved_char)
	return {
		"era_id": e_id_actual,
		"enc_id": enc_id_actual,
		"char_25d_id": resolved_char,
		"model_glb": str(prof.get("model_glb", "")),
	}


func _run() -> void:
	_is_gpu = (DisplayServer.get_name() != "headless")
	_capture_shots = _is_gpu and ("--capture" in OS.get_cmdline_user_args() or "--capture" in OS.get_cmdline_args())
	var dev_on := Catalog.is_dev_unlock_all_campaigns_enabled()
	print("=== verify_phase4_1_acceptance (gpu=%s capture=%s dev_unlock=%s source=%s) ===" % [
		str(_is_gpu), str(_capture_shots), str(dev_on), Catalog.get_dev_unlock_source()
	])
	print(BuildId.format_banner(dev_on))

	# 0. Verify LialoIcons routes all 4 suits directly to official SuitIdentityRegistry textures
	var icon_map := {
		"heart": "CERVEN",
		"leaves": "ZELEN",
		"acorn": "ZALUD",
		"bell": "GULA",
	}
	for ik in icon_map.keys():
		var sid: String = icon_map[ik]
		var ic_tex := Icons.get_icon(ik)
		var reg_tex := SuitReg.get_emblem_tex(sid, false)
		var parch_tex := Icons.get_suit_texture(sid, true)
		_check(ic_tex != null and ic_tex == reg_tex, "LialoIcons.get_icon('%s') routes to official SuitIdentityRegistry('%s')" % [ik, sid])
		_check(parch_tex != null and parch_tex == reg_tex, "LialoIcons.get_suit_texture('%s', true) routes to official emblem" % sid)

	# Mount REAL main scene
	var main_node := MainScene.instantiate()
	root.add_child(main_node)
	await _wait_frames(10)

	# Jump cleanly past splash to Lobby and let fade-in animation finish
	main_node.call("_switch_to", 1) # ScreenState.MAIN_MENU
	if _is_gpu:
		await create_timer(1.6).timeout
	await _wait_frames(12)
	await _capture("p41_lobby_branding.png")

	# 1. Verify ERAS_DATA includes pravek_ua and unknown era does NOT fall back to index 0
	var prv_idx: int = main_node.call("_find_era_data_idx", "pravek_ua")
	_check(prv_idx == 5, "ERAS_DATA contains pravek_ua at index 5 (preserving legacy 0..4)")
	var bad_idx: int = main_node.call("_find_era_data_idx", "nonexistent_era_xyz")
	_check(bad_idx == -1, "_find_era_data_idx returns -1 for unknown era_id (no silent Egypt fallback)")
	main_node.call("_on_region_encounter_requested", "nonexistent_era_xyz", 0)
	await _wait_frames(4)
	_check(str(main_node.get("active_region_era_id")) != "antika" or main_node.get("_battle_3d_inst") == null, "Unknown era_id request does not silently launch Egypt")

	# 2. Fresh-save Globe & Dev Unlock flow verification
	var fresh_prof: Dictionary = main_node.get("run_profile")
	var initial_cleared_str := str((fresh_prof.get("era_cleared", {}) as Dictionary).duplicate(true))
	var initial_visited_str := str((fresh_prof.get("visited_eras", []) as Array).duplicate(true))
	print("INITIAL PROFILE | era_cleared=", initial_cleared_str, " visited_eras=", initial_visited_str)

	main_node.call("_switch_to", 2) # ScreenState.WORLD_3D (Globe)
	await _wait_frames(16)
	var cws = main_node.get("_campaign_world_system_inst")
	_check(is_instance_valid(cws) and is_instance_valid(cws.globe), "GlobalWorldGlobe3D mounted via CampaignWorldSystem")
	var g: Control = cws.globe
	await _capture("p41_globe_dev_unlock.png" if dev_on else "p41_globe_normal.png")

	var globe_cls = g.get_script()
	var prv_unl: bool = globe_cls.call("_is_era_unlocked_for_globe", fresh_prof, "pravek_ua")
	var egy_unl: bool = globe_cls.call("_is_era_unlocked_for_globe", fresh_prof, "antika")
	var rom_unl: bool = globe_cls.call("_is_era_unlocked_for_globe", fresh_prof, "rim")

	if not dev_on:
		_check(prv_unl == true, "[DEV OFF] Globe unlocks Prehistoric Ukraine on fresh save")
		_check(egy_unl == false, "[DEV OFF] Globe locks Ancient Egypt on fresh save")
		_check(rom_unl == false, "[DEV OFF] Globe locks Imperial Rome on fresh save")
		main_node.queue_free()
		print("PHASE4_1_ACCEPTANCE (DEV OFF): passed=%d failed=%d" % [_pass, _fail])
		quit(0 if _fail == 0 else 1)
		return

	# --- DEV ON FULL PLAYER FLOW ---
	_check(prv_unl and egy_unl and rom_unl, "[DEV ON] Globe unlocks Prehistory, Egypt, and Rome on fresh save")
	_check(not g.call("is_unlock_animation_playing"), "[DEV ON] Globe skips blocking cloud-parting unlock animations")

	# Click AtlasEraPin_pravek_ua -> Prehistoric map
	var pin_prv := g.get_node_or_null("AtlasEraPin_pravek_ua") as Button
	_check(pin_prv != null, "AtlasEraPin_pravek_ua exists on Globe")
	if pin_prv != null:
		pin_prv.emit_signal("pressed")
		var t0_prv := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0_prv < 10000:
			await process_frame
			if str(main_node.get("active_region_era_id")) == "pravek_ua" and not cws.call("is_traveling"):
				break
		await _wait_frames(18)
	_check(str(main_node.get("active_region_era_id")) == "pravek_ua", "[DEV ON] Clicking Prehistory pin opens pravek_ua map")

	# Return to Globe -> Click AtlasEraPin_antika DIRECTLY (zero Prehistory completion!)
	main_node.call("_switch_to", 2)
	await _wait_frames(12)
	var pin_egy := g.get_node_or_null("AtlasEraPin_antika") as Button
	_check(pin_egy != null, "AtlasEraPin_antika exists on Globe")
	if pin_egy != null:
		pin_egy.emit_signal("pressed")
		var t0_egy := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0_egy < 12000:
			await process_frame
			if str(main_node.get("active_region_era_id")) == "antika" and not cws.call("is_traveling"):
				break
		await _wait_frames(24)
	_check(str(main_node.get("active_region_era_id")) == "antika", "[DEV ON] Clicking Egypt pin directly opens antika map on fresh save")
	await _capture("p41_egypt_map_direct.png")

	# Enter Egypt encounter 0 directly!
	var egy_res := await _force_encounter_sync(main_node, "antika", 0)
	_check(str(egy_res.get("era_id", "")) == "antika" and str(egy_res.get("enc_id", "")) == "ANT_01_ABU_SIMBEL", "Egypt encounter 0 launches ANT_01_ABU_SIMBEL (got %s / %s)" % [egy_res.get("era_id"), egy_res.get("enc_id")])
	_check(str(egy_res.get("char_25d_id", "")) == "antika_khaemwaset", "Egypt encounter 0 loads antika_khaemwaset (got %s)" % egy_res.get("char_25d_id"))

	# Return to Globe -> Click AtlasEraPin_rim DIRECTLY
	main_node.call("_switch_to", 2)
	await _wait_frames(12)
	var pin_rim := g.get_node_or_null("AtlasEraPin_rim") as Button
	_check(pin_rim != null, "AtlasEraPin_rim exists on Globe")
	if pin_rim != null:
		pin_rim.emit_signal("pressed")
		var t0_rim := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0_rim < 12000:
			await process_frame
			if str(main_node.get("active_region_era_id")) == "rim" and not cws.call("is_traveling"):
				break
		await _wait_frames(24)
	_check(str(main_node.get("active_region_era_id")) == "rim", "[DEV ON] Clicking Rome pin directly opens rim map on fresh save")
	await _capture("p41_rome_map_direct.png")

	# Save isolation check: fresh profile MUST NOT have mutated era_cleared or visited_eras!
	var after_cleared_str := str((main_node.get("run_profile").get("era_cleared", {}) as Dictionary))
	var after_visited_str := str((main_node.get("run_profile").get("visited_eras", []) as Array))
	_check(after_cleared_str == initial_cleared_str, "[SAVE ISOLATION] era_cleared unmutated (%s == %s)" % [after_cleared_str, initial_cleared_str])
	_check(after_visited_str == initial_visited_str, "[SAVE ISOLATION] visited_eras unmutated (%s == %s)" % [after_visited_str, initial_visited_str])

	# 3. ALL 5 Prehistoric Ukraine encounters via REAL _on_region_encounter_requested("pravek_ua", 0..4)!
	var expected_prv := [
		{"idx": 0, "id": "PRV_01_STEPPE_THRESHOLD", "char": "prv_steppe_scout", "glb": "res://assets/models/opponents/prv_steppe_scout.glb"},
		{"idx": 1, "id": "PRV_02_RIVER_CROSSING", "char": "prv_steppe_scout", "glb": "res://assets/models/opponents/prv_steppe_scout.glb"},
		{"idx": 2, "id": "PRV_03_IVORY_TRIAL", "char": "prv_young_spear_bearer", "glb": "res://assets/models/opponents/prv_young_spear_bearer.glb"},
		{"idx": 3, "id": "PRV_04_FOREST_EDGE", "char": "prv_young_spear_bearer", "glb": "res://assets/models/opponents/prv_young_spear_bearer.glb"},
		{"idx": 4, "id": "PRV_05_ELDER_BOSS", "char": "prv_elder_bone_carver", "glb": "res://assets/models/opponents/prv_elder_bone_carver.glb"},
	]
	for spec in expected_prv:
		var idx: int = int(spec["idx"])
		var r := await _force_encounter_sync(main_node, "pravek_ua", idx)
		var ok_era := str(r.get("era_id", "")) == "pravek_ua"
		var ok_id := str(r.get("enc_id", "")) == str(spec["id"])
		var ok_ch := str(r.get("char_25d_id", "")) == str(spec["char"])
		var ok_glb := str(r.get("model_glb", "")) == str(spec["glb"])
		var no_egy := not ("antika" in str(r) or "khaemwaset" in str(r) or "amenhotep" in str(r) or "ramesses" in str(r))
		_check(ok_era and ok_id and ok_ch and ok_glb and no_egy, "REAL route pravek_ua[%d] -> %s | %s | %s" % [idx, r.get("enc_id"), r.get("char_25d_id"), str(r.get("model_glb")).get_file()])
		if _capture_shots and idx in [0, 2, 4]:
			await _capture("p41_prv_%02d_%s.png" % [idx + 1, str(spec["char"])])

	# 4. Capture UI screens for Official 4 Suit Symbols (DeckBuilder, Shop, 4-suit card showcase)
	main_node.call("_switch_to", 1)
	await _wait_frames(8)
	main_node.call("_open_collection_modal", 4) # Tab 4 = Deck Builder & Grand Seal
	await _wait_frames(14)
	var dbp = main_node.get("collection_deck_builder")
	if is_instance_valid(dbp) and dbp.has_method("_go_to_step"):
		dbp.call("_go_to_step", 4) # Step 5: Seal & Done (contains suit picker)
		dbp.set("_editing_seal_slot", 0)
		dbp.call("_rebuild_ui")
		await _wait_frames(12)
	await _capture("p41_deck_builder_suits.png")
	if is_instance_valid(main_node.get("collection_close_btn")):
		main_node.collection_close_btn.emit_signal("pressed")
	if is_instance_valid(main_node.get("deck_modal")):
		main_node.deck_modal.visible = false
	if is_instance_valid(main_node.get("arsenal_forge_bg")):
		main_node.arsenal_forge_bg.visible = false
	await _wait_frames(8)

	# Shop
	main_node.call("_open_shop_modal", false)
	await _wait_frames(12)
	await _capture("p41_shop_suits.png")
	if is_instance_valid(main_node.get("shop_modal")):
		main_node.shop_modal.visible = false
	await _wait_frames(4)

	# Official 4-suit card & emblem showcase overlay (renders exact assets/cards + SuitIdentityRegistry)
	if _capture_shots:
		var cl := CanvasLayer.new()
		cl.layer = 120
		var ov := ColorRect.new()
		ov.color = Color(0.08, 0.06, 0.04, 1.0)
		ov.set_anchors_preset(Control.PRESET_FULL_RECT)
		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_CENTER)
		hb.grow_horizontal = Control.GROW_DIRECTION_BOTH
		hb.grow_vertical = Control.GROW_DIRECTION_BOTH
		hb.add_theme_constant_override("separation", 34)
		for pair in [["CERVEN", "E"], ["ZELEN", "K"], ["ZALUD", "H"], ["GULA", "7"]]:
			var vb := VBoxContainer.new()
			vb.alignment = BoxContainer.ALIGNMENT_CENTER
			vb.add_theme_constant_override("separation", 12)
			var card_tr := TextureRect.new()
			card_tr.texture = load("res://assets/cards/%s_%s.png" % [pair[0], pair[1]]) as Texture2D
			card_tr.custom_minimum_size = Vector2(210, 315)
			card_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			card_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			vb.add_child(card_tr)
			var emb_tr := SuitReg.make_suit_icon_rect(pair[0], 72.0, true)
			emb_tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			vb.add_child(emb_tr)
			var lbl := Label.new()
			lbl.text = "%s (%s_%s)" % [SuitReg.get_display_name(pair[0], "en"), pair[0], pair[1]]
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 16)
			lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.62))
			vb.add_child(lbl)
			hb.add_child(vb)
		ov.add_child(hb)
		cl.add_child(ov)
		main_node.add_child(cl)
		await _capture("p41_suit_cards_grid.png")
		cl.queue_free()

	# 5. Opening Comic Audio Runtime Audit (zero sfx_requested across all 8 slides + replay + exit)
	var cp = main_node.call("_ensure_comic_player")
	_sfx_emitted.clear()
	var sfx_cb := func(sk: String) -> void:
		_sfx_emitted.append(sk)
	cp.sfx_requested.connect(sfx_cb)
	cp.call("play_scene", "COMIC_GLOBAL_OPENING", "en", true, true, false)
	await _wait_frames(8)
	var bgm_p: AudioStreamPlayer = main_node.get("bgm_player")
	_check(bgm_p != null and bgm_p.bus == "Music", "BGM player routes to 'Music' bus (got %s)" % (bgm_p.bus if bgm_p != null else "null"))
	var panel_cnt := int(cp.get("_panel_nodes").size())
	_check(panel_cnt == 8, "Opening comic loads 8 panels (got %d)" % panel_cnt)
	for pi in range(panel_cnt - 1):
		cp.call("advance_or_finish")
		await _wait_frames(4)
	# Replay once from slide 1
	cp.call("play_scene", "COMIC_GLOBAL_OPENING", "en", true, true, false)
	await _wait_frames(6)
	cp.call("stop_scene")
	await _wait_frames(4)
	cp.sfx_requested.disconnect(sfx_cb)
	_check(_sfx_emitted.is_empty(), "Opening comic emits 0 stray SFX across all 8 slides + replay + exit (got %s)" % str(_sfx_emitted))

	main_node.queue_free()
	await _wait_frames(2)
	print("PHASE4_1_ACCEPTANCE (DEV ON): passed=%d failed=%d" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
