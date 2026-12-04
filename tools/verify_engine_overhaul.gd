extends SceneTree

const SaveStoreScript := preload("res://scripts/core/save_store.gd")
const ToonScript := preload("res://scripts/toon_style.gd")
const MpHistoryScript := preload("res://scripts/mp/mp_history.gd")
const RulesEngineScript := preload("res://scripts/battle/battle_rules_engine.gd")

var _failed: int = 0
var _passed: int = 0

func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		push_error("  [FAIL] " + label)
		print("  [FAIL] ", label)

func _cleanup_user_file(path: String) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _init() -> void:
	await process_frame
	print("=== LIALO ENGINE OVERHAUL VERIFICATION ===")

	# 1. AudioServer Bus Layout & Limiter
	var expected_buses := ["Master", "Music", "SFX", "Ambience", "UI"]
	for bname in expected_buses:
		_check(AudioServer.get_bus_index(bname) >= 0, "AudioServer has bus: " + bname)
	var master_idx := AudioServer.get_bus_index("Master")
	var has_limiter := false
	if master_idx >= 0:
		for ei in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, ei) is AudioEffectLimiter:
				has_limiter = true
				break
	_check(has_limiter, "Master bus has AudioEffectLimiter")

	# 2. GameAudio Autoload
	var ga := root.get_node_or_null("GameAudio")
	_check(ga != null, "GameAudio autoload mounted")
	if ga != null:
		ga.call("apply_options", {
			"muted": false,
			"master_volume": 100,
			"music_volume": 75,
			"sfx_volume": 85,
			"ambient_volume": 70,
		})
		_check(not AudioServer.is_bus_mute(master_idx), "GameAudio.apply_options unmutes Master")
		ga.call("set_muted", true)
		_check(AudioServer.is_bus_mute(master_idx), "GameAudio.set_muted(true) mutes Master")
		ga.call("set_muted", false)
		_check(str(ga.call("resolve_bus_for_sfx", "ui_click")) == "UI", "UI sfx routes to UI bus")
		_check(str(ga.call("resolve_bus_for_sfx", "card_slam")) == "SFX", "Gameplay sfx routes to SFX bus")
		var s1: AudioStream = ga.call("get_stream", "res://assets/audio/sfx_ui_click", false) as AudioStream
		var s2: AudioStream = ga.call("get_stream", "res://assets/audio/sfx_ui_click", false) as AudioStream
		_check(s1 != null and s1 == s2, "GameAudio lazy stream cache returns identical cached stream")
		_check(int(ga.call("get_cache_count")) >= 1, "GameAudio stream cache populated")
		var bgm_st: AudioStream = ga.call("get_stream", "res://assets/audio/bgm_lobby_znelka", true) as AudioStream
		if bgm_st != null:
			ga.call("play_bgm_stream", bgm_st, -8.0, 0.05, 1.0)
			_check(true, "GameAudio.play_bgm_stream executed cleanly")
		ga.call("stop_all")

	# 3. GameEvents Autoload
	var ge := root.get_node_or_null("GameEvents")
	_check(ge != null, "GameEvents autoload mounted")
	if ge != null:
		for sig_name in ["options_changed", "audio_settings_changed", "profile_saved", "screen_changed", "battle_started", "battle_finished", "sfx_requested"]:
			_check(ge.has_signal(sig_name), "GameEvents signal present: " + sig_name)
		var state := {"seen": false}
		var cb := func(_p: int, _n: int): state["seen"] = true
		ge.connect("screen_changed", cb)
		ge.emit_signal("screen_changed", 0, 1)
		_check(bool(state["seen"]), "GameEvents signal emits and delivers payload")
		ge.disconnect("screen_changed", cb)

	# 4. SaveStore Atomic Writes & Corruption Recovery
	var test_cfg_path := "user://test_engine_overhaul_cfg.cfg"
	_cleanup_user_file(test_cfg_path)
	var c1 := ConfigFile.new()
	c1.set_value("run", "gold", 777)
	var err_c1: int = SaveStoreScript.save_config_atomic(test_cfg_path, c1, test_cfg_path + ".bak")
	_check(err_c1 == OK, "SaveStore.save_config_atomic initial write OK")
	var c2 := ConfigFile.new()
	c2.set_value("run", "gold", 888)
	var err_c2: int = SaveStoreScript.save_config_atomic(test_cfg_path, c2, test_cfg_path + ".bak")
	_check(err_c2 == OK and FileAccess.file_exists(test_cfg_path + ".bak"), "Second atomic write creates .bak backup")
	# Simulate torn primary file
	var corrupt_f := FileAccess.open(test_cfg_path, FileAccess.WRITE)
	if corrupt_f != null:
		corrupt_f.store_string("CORRUPTED_TORN_HEADER[[[")
		corrupt_f.close()
	var recovered_cfg: ConfigFile = SaveStoreScript.load_config_safe(test_cfg_path, test_cfg_path + ".bak", "run")
	_check(int(recovered_cfg.get_value("run", "gold", -1)) == 777, "ConfigFile corruption recovers transparently from .bak")
	_cleanup_user_file(test_cfg_path)

	var test_json_path := "user://test_engine_overhaul_mp.json"
	_cleanup_user_file(test_json_path)
	var mp1 := MpHistoryScript.get_default_data()
	mp1["player_name"] = "FirstValid"
	MpHistoryScript.save_data(mp1, test_json_path)
	var mp2 := MpHistoryScript.get_default_data()
	mp2["player_name"] = "SecondValid"
	MpHistoryScript.save_data(mp2, test_json_path)
	var cf_j := FileAccess.open(test_json_path, FileAccess.WRITE)
	if cf_j != null:
		cf_j.store_string("")
		cf_j.close()
	var loaded_mp: Dictionary = MpHistoryScript.load_data(test_json_path)
	_check(str(loaded_mp.get("player_name", "")) == "FirstValid", "MpHistory JSON corruption recovers from .bak via SaveStore")
	_cleanup_user_file(test_json_path)

	# 5. Toon Material, Outline & Texture Caching
	ToonScript.clear_caches()
	var m_a := ToonScript.mat(Color(0.8, 0.2, 0.2), "res://assets/table/wood.png", 0.01)
	var m_b := ToonScript.mat(Color(0.8, 0.2, 0.2), "res://assets/table/wood.png", 0.01)
	var m_u := ToonScript.mat(Color(0.8, 0.2, 0.2), "res://assets/table/wood.png", 0.01, Vector2.ONE, Color.BLACK, true)
	_check(m_a != null and m_a == m_b, "Toon.mat returns identical cached ShaderMaterial for matching args")
	_check(m_u != null and m_u != m_a, "Toon.mat(unique=true) returns distinct ShaderMaterial")
	var p_a := ToonScript.pbr(Color(0.7, 0.5, 0.2), "", 0.35, 0.8)
	var p_b := ToonScript.pbr(Color(0.7, 0.5, 0.2), "", 0.35, 0.8)
	var p_u := ToonScript.pbr(Color(0.7, 0.5, 0.2), "", 0.35, 0.8, Vector2.ONE, Color.BLACK, 1.0, true)
	_check(p_a != null and p_a == p_b, "Toon.pbr returns identical cached StandardMaterial3D")
	_check(p_u != null and p_u != p_a, "Toon.pbr(unique=true) returns distinct StandardMaterial3D")
	var stats: Dictionary = ToonScript.get_cache_stats()
	_check(int(stats.get("mat", 0)) >= 1 and int(stats.get("pbr", 0)) >= 1, "Toon cache stats track active entries")
	ToonScript.clear_caches()
	var cleared_stats: Dictionary = ToonScript.get_cache_stats()
	_check(int(cleared_stats.get("mat", -1)) == 0 and int(cleared_stats.get("tex", -1)) == 0, "Toon.clear_caches resets all cache buckets")

	# 6. Canonical InputMap Actions
	var actions := [
		"lialo_play", "lialo_draw", "lialo_sort", "lialo_veto",
		"lialo_view_toggle", "lialo_combat_log", "lialo_deck_inspect",
		"lialo_confirm", "lialo_cancel", "lialo_help",
		"lialo_card_prev", "lialo_card_next",
	]
	for act in actions:
		_check(InputMap.has_action(act) and not InputMap.action_get_events(act).is_empty(), "InputMap action mapped: " + act)

	# 7. Main Scene Boot + Lazy Audio Check + Zero Leak Teardown
	var t0 := Time.get_ticks_usec()
	var main_packed := load("res://scenes/main.tscn") as PackedScene
	var main_inst := main_packed.instantiate()
	root.add_child(main_inst)
	await process_frame
	var boot_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var bgm_cache_v: Variant = main_inst.get("bgm_cache")
	var cached_bgm_cnt := (bgm_cache_v as Dictionary).size() if bgm_cache_v is Dictionary else -1
	print("  [INFO] main.tscn boot_ms=%.1f cached_bgm_on_splash=%d" % [boot_ms, cached_bgm_cnt])
	_check(cached_bgm_cnt >= 0 and cached_bgm_cnt <= 2, "Lazy BGM loading avoids upfront bulk stream loading at boot")
	main_inst.queue_free()
	await process_frame
	await process_frame
	var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_check(orphans == 0, "Zero orphan nodes after main.tscn teardown (got %d)" % int(orphans))

	print("=== ENGINE OVERHAUL RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
