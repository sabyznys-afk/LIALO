extends SceneTree
## Measures un-prewarmed cold entry, idle-prewarmed first entry, and warm second entry latency into Tutorial.

func _initialize() -> void:
	create_timer(60.0).timeout.connect(func():
		printerr("PROFILE TIMEOUT")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	var root_scene := load("res://scenes/main.tscn") as PackedScene

	# --- Run 1: Un-prewarmed Cold Baseline ---
	var app := root_scene.instantiate()
	get_root().add_child(app)
	await process_frame
	await process_frame

	var t0 := Time.get_ticks_msec()
	var t_pre0 := Time.get_ticks_msec()
	app._preload_custom_card_faces()
	var t_pre1 := Time.get_ticks_msec()

	var t_bt0 := Time.get_ticks_msec()
	var bt = app._ensure_battle_3d()
	var t_bt1 := Time.get_ticks_msec()

	var t_start0 := Time.get_ticks_msec()
	var era = app.ERAS_DATA[0]
	var deck = app.PLAYER_DECKS[app.selected_deck_idx]
	bt.start_3d_battle(era, deck, true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
	app._switch_to(app.ScreenState.MATCH_3D)
	var t_start1 := Time.get_ticks_msec()

	await process_frame
	var t_frame1 := Time.get_ticks_msec()

	# Warm 2nd entry
	var t_w0 := Time.get_ticks_msec()
	bt.start_3d_battle(era, deck, true, {"tutorial_lesson_id": "TUT_2_POWER_SPECIALS"})
	var t_w1 := Time.get_ticks_msec()
	await process_frame
	var t_w_frame := Time.get_ticks_msec()

	app.queue_free()
	await process_frame
	await process_frame

	# --- Run 2: Idle-Prewarmed First Click (after Lobby/Academy idle spread) ---
	var app2 := root_scene.instantiate()
	get_root().add_child(app2)
	await process_frame
	app2._switch_to(app2.ScreenState.MAIN_MENU)
	app2.trigger_idle_prewarm_now()
	for _i in range(4):
		app2._tick_idle_prewarm(0.1)
		await process_frame

	var t_p0 := Time.get_ticks_msec()
	app2._battle_3d_inst.start_3d_battle(app2.ERAS_DATA[0], app2.PLAYER_DECKS[app2.selected_deck_idx], true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
	app2._switch_to(app2.ScreenState.MATCH_3D)
	var t_p1 := Time.get_ticks_msec()
	await process_frame
	var t_p_frame := Time.get_ticks_msec()

	print("=== TUTORIAL ENTRY PROFILE (v0.5.1) ===")
	print("COLD_RAW preload_cards_ms=%d ensure_battle_3d_ms=%d start_3d_battle_ms=%d total_ms=%d (incl_1_frame=%d)" % [
		(t_pre1 - t_pre0), (t_bt1 - t_bt0), (t_start1 - t_start0), (t_start1 - t0), (t_frame1 - t0)
	])
	print("PREWARMED_FIRST_CLICK click_entry_ms=%d (incl_1_frame=%d) prewarm_done=%s" % [
		(t_p1 - t_p0), (t_p_frame - t_p0), str(app2._idle_prewarm_done)
	])
	print("WARM_SECOND_ENTRY start_3d_battle_ms=%d (incl_1_frame=%d)" % [
		(t_w1 - t_w0), (t_w_frame - t_w0)
	])
	app2.queue_free()
	quit(0)
