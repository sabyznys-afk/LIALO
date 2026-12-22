extends SceneTree
## OpenGL 3.3 RTX 4060 AFTER visual capture & timing benchmark for Phase 8 Batch A.

const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const GraphicsQuality := preload("res://scripts/core/graphics_quality.gd")
const Toon := preload("res://scripts/toon_style.gd")

const OUT_DIR := "res://docs/reports/phase8_screenshots/batch_a"


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase8_batch_a_visuals.gd")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _save(fname: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		var full := ProjectSettings.globalize_path(OUT_DIR + "/" + fname)
		img.save_png(full)
		print("  [SAVED] %s (%dx%d)" % [fname, img.get_width(), img.get_height()])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: requires GPU renderer")
		quit(0)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DisplayServer.window_set_size(Vector2i(1366, 768))
	root.size = Vector2i(1366, 768)
	await _wait_frames(3)

	var fresh_prof := LialoCatalog.get_default_profile()
	var wrm := WorldResourceManager.shared()

	print("=== PRAVEK_UA AFTER COLD & WARM TIMING ===")
	var t_sw0 := Time.get_ticks_usec()
	var sw := wrm.switch_active_region_async("pravek_ua")
	print("  WRM switch_active_region_async('pravek_ua'): %.2f ms queued=%d cached=%d pending=%d" % [
		float(Time.get_ticks_usec() - t_sw0) / 1000.0,
		int(sw.get("queued", 0)), int(sw.get("cached", 0)), int(sw.get("pending", 0))
	])
	# Let async preloader finish briefly to mirror GlobeTravelTransition ALIGN/DIVE window
	for _pw in range(45):
		var poll := wrm.poll_threaded_loads(3, 5.0)
		if int(poll.get("pending", 0)) == 0:
			break
		await process_frame

	var rmap := RegionalMap25DScript.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await _wait_frames(2)

	var diorama := rmap.get("_env_diorama") as Node
	var prv_encs := CampaignEncounterAtlas.get_era_encounters("pravek_ua")

	var t_cold_total := 0.0
	var steps_c: Array = diorama.call("begin_staged_era_build", "pravek_ua", prv_encs)
	for si in range(steps_c.size()):
		var sd: Dictionary = steps_c[si]
		var t0 := Time.get_ticks_usec()
		diorama.call("step_staged_era_build")
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		t_cold_total += ms
		print("  AFTER COLD step %d [%s]: %.2f ms" % [si, String(sd.get("phase", "")), ms])
	print("  AFTER COLD TOTAL build: %.2f ms" % t_cold_total)

	# Warm re-entry measurement
	rmap.open_region("pravek_ua", fresh_prof, "en")
	await _wait_frames(4)
	var t_cl0 := Time.get_ticks_usec()
	rmap.close_region()
	await _wait_frames(2)
	var t_cl_ms := float(Time.get_ticks_usec() - t_cl0) / 1000.0
	var t_warm0 := Time.get_ticks_usec()
	var steps_w: Array = diorama.call("begin_staged_era_build", "pravek_ua", prv_encs)
	var t_warm_ms := float(Time.get_ticks_usec() - t_warm0) / 1000.0
	print("  AFTER WARM re-entry (close=%.2fms, steps=%d): %.2f ms" % [t_cl_ms, steps_w.size(), t_warm_ms])

	# Zoom screenshots: min (0.34), default (0.42), max (0.52)
	rmap.open_region("pravek_ua", fresh_prof, "en")
	rmap.set_camera_zoom(0.34, true)
	await _wait_frames(6)
	await _save("after_pravek_min_zoom.png")

	rmap.set_camera_zoom(0.42, true)
	await _wait_frames(6)
	await _save("after_pravek_default_zoom.png")

	rmap.set_camera_zoom(0.52, true)
	await _wait_frames(6)
	await _save("after_pravek_max_zoom.png")

	# Bridge close-up & overview screenshots
	var cam := diorama.get("_cam") as Camera3D
	var br_pos: Vector3 = diorama.get("_pravek_bridge_pos")
	var br_dir: Vector3 = diorama.get("_pravek_bridge_dir")
	var side_v := Vector3(-br_dir.z, 0.0, br_dir.x)
	diorama.set_process(false)
	cam.position = br_pos + side_v * 7.8 + Vector3(0.0, 4.2, 0.0)
	cam.look_at(br_pos + Vector3(0.0, 0.35, 0.0), Vector3.UP)
	await _save("after_pravek_bridge_close.png")

	cam.position = br_pos + Vector3(2.5, 9.5, 13.5)
	cam.look_at(br_pos + Vector3(0.0, 0.35, 0.0), Vector3.UP)
	await _save("after_pravek_bridge_overview.png")
	diorama.set_process(true)

	# Print after bridge terrain heights
	print("  Bridge AFTER pos=%s dir=%s" % [str(br_pos), str(br_dir)])
	for off in [-6.0, -4.5, -3.5, -2.9, -2.4, -2.0, -1.0, 0.0, 1.0, 2.0, 2.4, 2.9, 3.5, 4.5, 6.0]:
		var sp := br_pos + br_dir * float(off)
		var th: float = diorama.call("_sample_terrain_h", "pravek_ua", sp.x, sp.z)
		print("    along=%+.1fm terrain_h=%.3f" % [float(off), th])

	# Rome AFTER roads overview & curve close-up
	rmap.open_region("rim", fresh_prof, "en")
	await _wait_frames(8)
	diorama.set_process(false)
	var rpts: Array[Vector3] = diorama.call("get_landmark_world_positions")
	if rpts.size() >= 3:
		var mid_r := (rpts[0] + rpts[1] + rpts[2]) / 3.0
		cam.position = mid_r + Vector3(4.0, 14.0, 18.0)
		cam.look_at(mid_r + Vector3(0.0, 0.4, 0.0), Vector3.UP)
		await _save("after_rome_roads_overview.png")
		cam.position = rpts[1] + Vector3(3.2, 6.2, 8.8)
		cam.look_at(rpts[1] + Vector3(0.0, 0.35, 0.0), Vector3.UP)
		await _save("after_rome_roads_closeup.png")
	diorama.set_process(true)
	print("  MEM static=%.1fMB peak=%.1fMB vram=%.1fMB" % [
		float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
		float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0),
		float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)
	])
	diorama.call("release_era_cache")
	rmap.queue_free()
	await _wait_frames(3)

	# Prehistoric Table AFTER screenshots (live gameplay camera + angled close-up) + Egypt unchanged check
	var bt: BattleTable3D = BattleTable3DScript.new()
	bt.apply_graphics_quality(GraphicsQuality.get_preset_config("high"))
	root.add_child(bt)
	await _wait_frames(5)
	var prv_enc := CampaignEncounterAtlas.get_encounter("pravek_ua", 0)
	bt.start_3d_battle(
		{"id": "pravek_ua", "name": "Prehistoric Ukraine", "boss": prv_enc.get("stage_name", "Scout")},
		{"name": "Traveler Deck", "cards": []}, false,
		{"stage_data": prv_enc, "target_score": 80, "player_gold": 100, "profile": fresh_prof}
	)
	if bt.intro_seq_tween and bt.intro_seq_tween.is_valid():
		bt.intro_seq_tween.kill()
	bt.set_camera_view_mode(bt.CameraViewMode.CARDS, false)
	bt.intro_animating = true
	bt.busy_animating = false
	if is_instance_valid(bt.intro_title_grp):
		bt.intro_title_grp.visible = false
	bt.cam.fov = 72.0
	bt.cam.position = Vector3(0.0, 1.78, 1.56)
	bt.cam.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
	await _wait_frames(18)
	await _save("after_pravek_table_gameplay.png")

	# Angled view showing rough bark framing logs, notched corners & stump legs clearly!
	bt.cam.fov = 66.0
	bt.cam.position = Vector3(2.35, 1.48, 2.15)
	bt.cam.look_at(Vector3(0.0, 0.68, 0.0), Vector3.UP)
	await _wait_frames(8)
	await _save("after_pravek_table_angle.png")

	# Confirm Egypt battle table remains unchanged
	var eg_enc := CampaignEncounterAtlas.get_encounter("antika", 0)
	bt.start_3d_battle(
		{"id": "antika", "name": "Ancient Egypt", "boss": eg_enc.get("stage_name", "Scribe")},
		{"name": "Traveler Deck", "cards": []}, false,
		{"stage_data": eg_enc, "target_score": 80, "player_gold": 100, "profile": fresh_prof}
	)
	if bt.intro_seq_tween and bt.intro_seq_tween.is_valid():
		bt.intro_seq_tween.kill()
	bt.intro_animating = true
	bt.busy_animating = false
	if is_instance_valid(bt.intro_title_grp):
		bt.intro_title_grp.visible = false
	bt.cam.fov = 72.0
	bt.cam.position = Vector3(0.0, 1.78, 1.56)
	bt.cam.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
	await _wait_frames(16)
	await _save("after_egypt_table_unchanged.png")

	bt.queue_free()
	Toon.clear_caches()
	await _wait_frames(2)
	print("=== capture_phase8_batch_a_visuals.gd COMPLETE ===")
	quit(0)
