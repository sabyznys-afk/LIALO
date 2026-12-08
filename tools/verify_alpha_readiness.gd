extends SceneTree

const Catalog := preload("res://scripts/lialo_catalog.gd")
const SaveStore := preload("res://scripts/core/save_store.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const LialoThemeScript := preload("res://scripts/ui/lialo_theme.gd")
const AlphaDiagnosticsScript := preload("res://scripts/ui/alpha_diagnostics.gd")

var _fails: Array[String] = []
var _passed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed, msg])
	else:
		_fails.append(msg)
		push_error("FAIL: " + msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_alpha_readiness exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _backup_user_file(user_path: String) -> PackedByteArray:
	var rp := SaveStore.resolve_path(user_path)
	if FileAccess.file_exists(rp):
		return FileAccess.get_file_as_bytes(rp)
	return PackedByteArray()


func _restore_user_file(user_path: String, data: PackedByteArray) -> void:
	var rp := SaveStore.resolve_path(user_path)
	var abs_p := ProjectSettings.globalize_path(rp)
	if data.is_empty():
		if FileAccess.file_exists(rp):
			DirAccess.remove_absolute(abs_p)
	else:
		var f := FileAccess.open(rp, FileAccess.WRITE)
		if f != null:
			f.store_buffer(data)
			f.close()


func _run() -> void:
	print("=== VERIFY LIALO CLOSED BETA v0.3.0 READINESS ===")

	# 1. Verify all 29 multi-layer 2.5D character sets (theodoric + 20 opponents + 8 bespoke v0.4.2 NPCs)
	var bt := BattleTable3DScript.new()
	root.add_child(bt)
	await process_frame
	var char_ids: Array[String] = ["theodoric", "exp_barnabas", "exp_vaelen", "exp_ptolemos", "exp_unnamed_scribe", "exp_vexillus", "exp_zdislava", "exp_barnacle_bob", "exp_tommy_twohats"]
	for eid in Catalog.ERA_ORDER:
		for tier in range(4):
			char_ids.append(str(bt.call("_resolve_opponent_character_25d_id", eid, tier)))
	var all_29_ok := (char_ids.size() == 29)
	for cid in char_ids:
		for layer_fn in ["L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"]:
			var p := "res://assets/characters/25d_multi/%s/%s" % [cid, layer_fn]
			if not (ResourceLoader.exists(p) or FileAccess.file_exists(p)):
				all_29_ok = false
				push_error("Missing 25d_multi asset: " + p)
	_check(all_29_ok, "All 29 multi-layer 2.5D characters (21 core + 8 bespoke v0.4.2 NPCs) have 4 layers")
	bt.queue_free()
	await process_frame

	# 2. Verify all 27 comics in COMIC_ORDER have layered PNG art on EVERY panel (incl. 5 COMIC_CITY_*)
	var cp := ComicPlayerScript.new()
	root.add_child(cp)
	await process_frame
	var all_comics_ok := (StoryData.COMIC_ORDER.size() == 27)
	var panel_total := 0
	for cid in StoryData.COMIC_ORDER:
		var sc := StoryData.get_comic_scene(cid)
		var panels: Array = sc.get("panels", []) as Array
		if panels.is_empty():
			all_comics_ok = false
		for pi in range(panels.size()):
			panel_total += 1
			if not bool(cp.call("has_layered_art", cid, pi + 1)):
				all_comics_ok = false
				push_error("Missing layered comic PNG for %s panel %d" % [cid, pi + 1])
	_check(all_comics_ok and panel_total >= 80, "All 27 comics (%d panels, incl. 5 COMIC_CITY_*) have layered woodcut PNGs" % panel_total)
	cp.queue_free()
	await process_frame

	# 3. Verify engraved woodcut storm cloud & all 4 regional maps
	var cloud_tex := load("res://assets/map/woodcut_storm_cloud.png") as Texture2D
	_check(cloud_tex != null and cloud_tex.get_width() >= 256, "woodcut_storm_cloud.png loads cleanly")
	var maps_ok := true
	for mp in ["res://assets/maps/region_antika.png", "res://assets/maps/region_rim.png", "res://assets/maps/region_stredovek.png", "res://assets/maps/region_prohibicia.png"]:
		var mt := load(mp) as Texture2D
		if mt == null or mt.get_width() < 1200:
			maps_ok = false
	_check(maps_ok, "All 4 remastered regional cartography maps load cleanly")

	# 4. Verify LialoTheme localized card IDs & fonts
	_check(LialoThemeScript.format_card_id("CERVEN_K", "cs") == "Srdcový Král" and LialoThemeScript.format_card_id("CERVEN_K", "en") == "King of Hearts", "LialoTheme.format_card_id formats CERVEN_K cleanly in CS & EN")
	_check(LialoThemeScript.format_card_id("GULA_10", "cs") == "Kulová Desítka" and LialoThemeScript.format_card_id("ZALUD_D", "cs") == "Žaludový Spodek", "LialoTheme.format_card_id handles feminine/masculine Czech card names")

	# 5. Verify Alpha constants, default Czech language, and locked Ultra Detailed mode
	var def_opts := Catalog.get_default_options()
	_check(str(def_opts.get("language", "")) == "cs", "Default language is Czech (cs)")
	_check(int(def_opts.get("visual_mode", -1)) == 3, "Default visual_mode is Ultra Detailed (3)")
	var orig_opts := _backup_user_file(Catalog.OPTIONS_PATH)
	var ocfg := ConfigFile.new()
	ocfg.set_value("video", "visual_mode", 0)
	ocfg.save(SaveStore.resolve_path(Catalog.OPTIONS_PATH))
	var loaded_opts := Catalog.load_options()
	_check(int(loaded_opts.get("visual_mode", -1)) == 3, "Legacy visual_mode=0 migrates/locks to Ultra Detailed (3)")
	_restore_user_file(Catalog.OPTIONS_PATH, orig_opts)
	_check((Catalog.ALPHA_VERSION.find("0.4.3") >= 0 or Catalog.ALPHA_VERSION.find("0.5.0") >= 0) and Catalog.SAVE_SCHEMA_VERSION >= 2, "Release version (%s) and SAVE_SCHEMA_VERSION (%d) configured" % [Catalog.ALPHA_VERSION, Catalog.SAVE_SCHEMA_VERSION])

	# 6. Verify save .bak recovery & reset_profile cleanly (while preserving developer's real user:// saves!)
	var orig_prof := _backup_user_file(Catalog.PROFILE_PATH)
	var orig_bak := _backup_user_file(Catalog.PROFILE_BACKUP_PATH)
	var orig_rst := _backup_user_file(Catalog.PROFILE_RESET_BACKUP_PATH)
	var orig_mid := _backup_user_file("user://lialo_mid_battle.json")

	var test_prof := Catalog.get_default_profile()
	test_prof["gold"] = 777
	Catalog.save_profile(test_prof)
	test_prof["gold"] = 888
	Catalog.save_profile(test_prof) # Now .bak has 777, primary has 888
	# Corrupt primary save to test automatic .bak recovery
	var cf := FileAccess.open(SaveStore.resolve_path(Catalog.PROFILE_PATH), FileAccess.WRITE)
	cf.store_string("CORRUPT_INVALID_INI_[")
	cf.close()
	var recovered := Catalog.load_profile()
	_check(int(recovered.get("gold", 0)) == 777 and int(recovered.get("save_schema_version", 0)) >= 2, "Corrupt primary save auto-recovers from .bak cleanly")

	var reset_p := Catalog.reset_profile()
	var exp_start_gold := int(Catalog.get_default_profile().get("gold", 80))
	_check(int(reset_p.get("gold", 0)) == exp_start_gold and SaveStore.file_exists(Catalog.PROFILE_RESET_BACKUP_PATH), "reset_profile restores starter state & creates reset backup")

	_restore_user_file(Catalog.PROFILE_PATH, orig_prof)
	_restore_user_file(Catalog.PROFILE_BACKUP_PATH, orig_bak)
	_restore_user_file(Catalog.PROFILE_RESET_BACKUP_PATH, orig_rst)
	_restore_user_file("user://lialo_mid_battle.json", orig_mid)

	# 7. Verify AlphaDiagnostics works safely under headless
	var dummy_app := Node.new()
	root.add_child(dummy_app)
	var diag := AlphaDiagnosticsScript.capture_bug_report(dummy_app)
	var diag_p := str(diag.get("report_path", ""))
	_check(bool(diag.get("ok", false)) and FileAccess.file_exists(diag_p), "AlphaDiagnostics exports TXT report cleanly under headless")
	if FileAccess.file_exists(diag_p):
		DirAccess.remove_absolute(diag_p)
	dummy_app.queue_free()
	await process_frame

	# 8. Verify export_presets.cfg excludes bloat & sets version 0.5.0
	var ep_txt := FileAccess.get_file_as_string("res://export_presets.cfg")
	var ex_ok := true
	for req in ["social_output/*", "screenshots/*", "tools/*", "alpha_showcase/*", "docs/*", "html/*", ".agents/*", "assets/characters/25d/*", "assets/_generated/*", "assets/_archive/*", "art_src/*", "0.5.0", "icon.png"]:
		if ep_txt.find(req) < 0:
			ex_ok = false
			push_error("export_presets.cfg missing: " + req)
	_check(ex_ok, "export_presets.cfg excludes all unshipped heavy dirs & sets 0.5.0 + icon")

	# 9. Verify FujiraStudioIntro is isolated (own_world_3d), uses mountain_toon, and contains zero animals
	var fi_src := FileAccess.get_file_as_string("res://scripts/ui/fujira_studio_intro.gd")
	var fi_ok := ("own_world_3d = true" in fi_src) and ("mountain_toon.gdshader" in fi_src) and (not ("chamois" in fi_src.to_lower()))
	_check(fi_ok, "FujiraStudioIntro isolates World3D, uses mountain_toon.gdshader & has zero animals")

	print("=== VERIFY ALPHA READINESS: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
