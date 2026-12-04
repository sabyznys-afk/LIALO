extends SceneTree

const Toon := preload("res://scripts/toon_style.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")


func _init() -> void:
	create_timer(90.0).timeout.connect(func():
		push_error("TIMEOUT: benchmark_engine.gd exceeded 90s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== LIALO ENGINE BENCHMARK ===")

	# 1. Toon.mat() x 500 creation benchmark & unique material count
	var mats: Array = []
	var uniq_ids := {}
	var t0 := Time.get_ticks_usec()
	for i in range(500):
		var col := Color(0.2 + float(i % 5) * 0.15, 0.35, 0.25)
		var m := Toon.mat(col, "res://assets/table/wood.png", 0.01)
		mats.append(m)
		uniq_ids[m.get_instance_id()] = true
	var t1 := Time.get_ticks_usec()
	var toon_ms := float(t1 - t0) / 1000.0
	print("BENCH_TOON_500_MS: %.3f | UNIQUE_MATS: %d" % [toon_ms, uniq_ids.size()])
	mats.clear()

	# 2. Save/Load Profile roundtrip (10 iterations)
	var prof := Catalog.get_default_profile()
	var s0 := Time.get_ticks_usec()
	for _j in range(10):
		Catalog.save_profile(prof)
		var _loaded := Catalog.load_profile()
	var s1 := Time.get_ticks_usec()
	print("BENCH_SAVE_LOAD_10X_MS: %.3f" % (float(s1 - s0) / 1000.0))

	# 3. Cold instantiation of scenes/main.tscn & static memory delta
	var mem_before := OS.get_static_memory_usage()
	var m0 := Time.get_ticks_usec()
	var main_ps := load("res://scenes/main.tscn") as PackedScene
	var app = main_ps.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var m1 := Time.get_ticks_usec()
	var mem_after := OS.get_static_memory_usage()
	var mem_delta_mb := float(mem_after - mem_before) / (1024.0 * 1024.0)
	print("BENCH_MAIN_BOOT_MS: %.3f | STATIC_MEM_DELTA_MB: %.3f" % [float(m1 - m0) / 1000.0, mem_delta_mb])

	# 4. BattleTable3D 120-frame _process(0.016) step time
	var bt = app.get("battle_3d")
	if is_instance_valid(bt):
		var era0: Dictionary = app.get("ERAS_DATA")[0]
		var deck0: Dictionary = app.get("PLAYER_DECKS")[0]
		var loadout0: Dictionary = app.call("_build_roguelite_loadout_for_era", era0, false, 1)
		bt.call("start_3d_battle", era0, deck0, false, loadout0)
		app.call("_switch_to", app.ScreenState.MATCH_3D)
		await process_frame
		await process_frame
		var frame_us: Array[float] = []
		for _f in range(120):
			var f0 := Time.get_ticks_usec()
			bt.call("_process", 0.016)
			var f1 := Time.get_ticks_usec()
			frame_us.append(float(f1 - f0))
		frame_us.sort()
		var sum_us := 0.0
		for v in frame_us:
			sum_us += v
		var avg_ms := (sum_us / float(frame_us.size())) / 1000.0
		var p95_ms := frame_us[int(frame_us.size() * 0.95)] / 1000.0
		print("BENCH_BATTLE_PROCESS_AVG_MS: %.4f | P95_MS: %.4f" % [avg_ms, p95_ms])

		# Measure hidden _process cost when returned to MAIN_MENU
		app.call("_switch_to", app.ScreenState.MAIN_MENU)
		await process_frame
		print("BENCH_BATTLE_PROCESS_WHEN_HIDDEN: %s" % str(bt.is_processing()))

	# 5. Teardown & Orphan Node Leak check (including RegionalMap25D + PirateOceanMap3D)
	var rm := RegionalMap25D.new()
	root.add_child(rm)
	await process_frame
	rm.open_region("antika", prof, "cs")
	rm.close_region()
	rm.queue_free()

	var pm := PirateOceanMap3D.new()
	root.add_child(pm)
	await process_frame
	pm.open_region("objavy", prof, "cs")
	pm.close_region()
	pm.queue_free()

	app.queue_free()
	await process_frame
	await process_frame
	await process_frame
	print("=== ORPHAN NODES AFTER TEARDOWN ===")
	Node.print_orphan_nodes()
	print("PERFORMANCE_OBJECT_ORPHAN_COUNT: %d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	print("=== BENCHMARK DONE ===")
	quit(0)
