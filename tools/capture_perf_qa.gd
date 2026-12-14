extends SceneTree
## OpenGL 3.3 Visual QA Capture Script for LIALO Performance Implementation.
## Captures WorldMap3D, Battle_Idle, PeddlerShop, and MP_Arena_4P screenshots
## under real OpenGL 3.3 with an isolated LIALO_TEST_PROFILE_DIR.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const MpNetworkScript := preload("res://scripts/mp/mp_network.gd")
const MpTableScript := preload("res://scripts/mp/mp_battle_table_3d.gd")

const OUT_DIR := "res://reports/performance_implementation/screenshots"


func _init() -> void:
	create_timer(90.0).timeout.connect(func():
		push_error("TIMEOUT: capture_perf_qa.gd exceeded 90s")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(cnt: int) -> void:
	for _i in range(cnt):
		await RenderingServer.frame_post_draw


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var out_path := abs_dir.path_join(filename)
	var err := img.save_png(out_path)
	print("QA_SHOT [%s]: err=%d size=%dx%d path=%s" % [filename, err, img.get_width(), img.get_height(), out_path])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_perf_qa.gd requires --rendering-driver opengl3 (not --headless)")
		quit(2)
		return

	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1366, 768))
	await process_frame
	await process_frame

	var main_ps := load("res://scenes/main.tscn") as PackedScene
	var app := main_ps.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame

	var opts: Dictionary = app.get("game_options")
	opts["alpha_welcome_seen_v02"] = true
	opts["language"] = "cs"
	app.set("game_options", opts)
	if is_instance_valid(app.get("splash_intro_node")):
		app.get("splash_intro_node").call("skip_intro")
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_refresh_options_ui", true)
	await _wait_frames(6)

	var prof: Dictionary = Catalog.get_default_profile()
	prof["gold"] = 300
	prof["tutorial_done"] = true
	prof["era_stage"] = {"antika": 3, "rim": 3, "stredovek": 3, "objavy": 3, "prohibicia": 3}
	app.set("run_profile", prof)

	# 1. WorldMap3D
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await _wait_frames(12)
	await _save_shot("world_map_3d.png")

	# 2. Battle_Idle
	var era0: Dictionary = app.get("ERAS_DATA")[0]
	var deck0: Dictionary = app.get("PLAYER_DECKS")[0]
	var loadout0: Dictionary = app.call("_build_roguelite_loadout_for_era", era0, false, 1)
	loadout0["profile"] = prof.duplicate(true)
	var bt = app.get("battle_3d")
	bt.call("apply_options", {"language": "cs", "high_fx": true, "shadow_quality": 2, "game_pace": "fast", "turn_timer_sec": 0})
	bt.call("start_3d_battle", era0, deck0, false, loadout0)
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	await _wait_frames(15)
	await _save_shot("battle_idle.png")

	# 3. PeddlerShop
	app.call("_open_shop_modal", false)
	await _wait_frames(12)
	await _save_shot("peddler_shop.png")
	app.call("_close_peddler_stall")
	await process_frame

	app.queue_free()
	await process_frame
	await process_frame

	# 4. MP_Arena_4P
	var mp_net := MpNetworkScript.new()
	root.add_child(mp_net)
	mp_net.call("host_room", 24795, "AuditHost", {})
	mp_net.call("add_test_bot")
	mp_net.call("add_test_bot")
	mp_net.call("add_test_bot")
	mp_net.call("start_match")
	var mp_table := MpTableScript.new()
	mp_table.call("configure", mp_net, true, 0)
	root.add_child(mp_table)
	await _wait_frames(12)
	await _save_shot("mp_arena_4p.png")

	mp_net.call("leave_room", false)
	mp_table.queue_free()
	mp_net.queue_free()
	await process_frame
	print("CAPTURE_PERF_QA_DONE")
	quit(0)
