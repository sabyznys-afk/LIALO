extends SceneTree
## Phase 3 OpenGL 3.3 GPU Visual QA Capture at BOTH 1600x900 AND 1366x768.
## Captures:
##  - Global Opening Comic (p2, p3, p4, p5, p6, p8)
##  - Redesigned SnakeLoadingScreen (LIALO branding)
##  - Prehistoric Ukraine map (header pill, waterfall, road-integrated bridge, wildlife)
##  - Ancient Egypt map (entered directly on fresh save via LIALO_DEV_UNLOCK_CAMPAIGNS=1)
##  - Imperial Rome map (<=10 intentional buildings, grounded road, no dashed overlays, teal optional stations)
##  - BattleTable3D HUD (Veto panel below YOUR TURN, open ? drawer, How to Play modal)
## Logs measured FPS & draw calls across the 3 campaign maps.

const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const LoadingScreen := preload("res://scripts/ui/snake_loading_screen.gd")
const RegionalMap := preload("res://scripts/ui/regional_map_25d.gd")
const RegionalEnvDiorama := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const BattleTable := preload("res://scripts/battle_table_3d.gd")
const EncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")

const OUT_DIR := "res://docs/art_review/phase3_polish_gpu"


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("capture_phase3_qa_gpu timed out (110s)")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int = 8) -> void:
	for _i in range(n):
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw


func _snap(abs_dir: String, fname: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _wait_frames(10)
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var p := abs_dir.path_join(fname)
		img.save_png(p)
		print("SAVED: %s (%dx%d)" % [p, img.get_width(), img.get_height()])


func _sample_perf(label: String) -> void:
	await _wait_frames(14)
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	print("PERF [%s]: fps=%.1f draw_calls=%d primitives=%d" % [label, fps, int(dc), int(prims)])


func _capture_at_res(abs_dir: String, w: int, h: int, tag: String) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(w, h))
	root.content_scale_size = Vector2i(1366, 768)
	await _wait_frames(8)

	# 1. Opening Comic (p2, p3, p4, p5, p6, p8)
	var cp := ComicPlayer.new()
	root.add_child(cp)
	await _wait_frames(3)
	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await _wait_frames(6)
	for target_idx in [1, 2, 3, 4, 5, 7]:
		while int(cp.get("_panel_idx")) < target_idx:
			cp.set("_advance_cooldown", 0.0)
			cp.advance_or_finish()
			await _wait_frames(2)
		# Give artwork-integrated comet motion a tiny tick so we see mid-glide
		if target_idx == 5:
			await _wait_frames(18)
		if target_idx == 7:
			await _wait_frames(26)
		await _snap(abs_dir, "comic_p%d_%s.png" % [target_idx + 1, tag])
	cp.stop_scene()
	cp.queue_free()
	await _wait_frames(3)

	# 2. Redesigned Loading Screen
	var ls := LoadingScreen.new()
	root.add_child(ls)
	await _wait_frames(3)
	ls.begin_loading("LIALO", "Preparing campaign world...", false, "Loading textures & terrain")
	ls.update_progress(0.62, "Preparing campaign world...", "Loading textures & terrain", false)
	await _wait_frames(6)
	await _snap(abs_dir, "loading_screen_%s.png" % tag)
	ls.cancel_loading()
	ls.queue_free()
	await _wait_frames(3)

	# 3. Campaign Maps (fresh save + LIALO_DEV_UNLOCK_CAMPAIGNS=1)
	var fresh_prof := {
		"gold": 120,
		"era_cleared": {},
		"era_encounter_idx": {},
		"seen_comics": [],
	}
	var rmap := RegionalMap.new()
	rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(rmap)
	await _wait_frames(6)

	for eid in ["pravek_ua", "antika", "rim"]:
		rmap.open_region(eid, fresh_prof, "en")
		await _wait_frames(14)
		if tag == "1600x900":
			await _sample_perf("%s_%s" % [eid, tag])
		await _snap(abs_dir, "map_%s_%s.png" % [eid, tag])
		# Extra zoomed focus on Prehistoric waterfall + bridge area at 1600x900
		if eid == "pravek_ua" and tag == "1600x900":
			var diorama := rmap.get_node_or_null("TopDownEnvDiorama25D") as RegionalEnvDiorama
			if diorama != null:
				var cam := diorama.get("_camera") as Camera3D
				if cam == null:
					cam = diorama.find_child("*", true, false) as Camera3D
				if cam == null:
					for ch in diorama.get_children(true):
						if ch is Camera3D:
							cam = ch as Camera3D
							break
				if cam != null:
					var old_pos := cam.global_position
					var old_rot := cam.global_rotation
					cam.look_at_from_position(Vector3(14.5, 11.5, 1.5), Vector3(13.5, 0.8, -14.0), Vector3.UP)
					await _snap(abs_dir, "pravek_waterfall_bridge_closeup_1600x900.png")
					cam.global_position = old_pos
					cam.global_rotation = old_rot
	rmap.queue_free()
	await _wait_frames(4)

	# 4. In-game Battle HUD (Veto Hand / Veto Game beneath YOUR TURN + ? drawer + How to Play)
	var bt := BattleTable.new()
	root.add_child(bt)
	await _wait_frames(8)
	var enc: Dictionary = EncounterAtlas.get_encounter("pravek_ua", 0)
	var era_dict := enc.duplicate(true)
	era_dict["id"] = "pravek_ua"
	era_dict["era_id"] = "pravek_ua"
	era_dict["char_25d_id"] = "prv_steppe_scout"
	era_dict["opp_char_id"] = "prv_steppe_scout"
	era_dict["lang"] = "en"
	era_dict["mode"] = "campaign"
	bt.start_3d_battle(era_dict, {}, false, {"game_mode": "campaign", "lang": "en"})
	await _wait_frames(18)
	var veto_pan := bt.get("veto_standalone_panel") as Control
	if veto_pan != null:
		veto_pan.visible = true
	await _snap(abs_dir, "battle_hud_veto_%s.png" % tag)
	if tag == "1600x900":
		bt.call("_toggle_bottom_right_drawer", true)
		await _snap(abs_dir, "battle_hud_help_drawer_1600x900.png")
		bt.call("_toggle_bottom_right_drawer", false)
		var cg_modal := bt.get("card_guide_modal") as Control
		if cg_modal != null and bt.has_method("_populate_card_guide_modal"):
			bt.call("_populate_card_guide_modal")
			cg_modal.visible = true
			await _snap(abs_dir, "battle_hud_how_to_play_1600x900.png")
			cg_modal.visible = false
	bt.queue_free()
	await _wait_frames(4)


func _run() -> void:
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	await _capture_at_res(abs_dir, 1600, 900, "1600x900")
	await _capture_at_res(abs_dir, 1366, 768, "1366x768")
	print("PHASE3_GPU_CAPTURE_DONE: %s" % abs_dir)
	quit(0)
