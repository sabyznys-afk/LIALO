extends SceneTree
## Phase 4 OpenGL 3.3 GPU Visual QA Capture (1600x900).
## Captures:
##  - Opening Comic panels p2, p4, p5 (tall upright mechanical chronometer console)
##  - Expanded Prehistoric Ukraine map (100x66, 5 stations, natural rocks, earthy riverbanks, sculpted 3D birds)
##  - Imperial Rome map (complete Tiber stone bridge deck, oriented buildings, anchored pins)
##  - BattleTable3D vs Roman Centurion (rim_flavius) & vs Julius Caesar (rim_caesar) with official 4-suit cards
##  - Official Lobby Logo card preview (title_lialo.png)

const ComicPlayer := preload("res://scripts/ui/comic_cutscene_player.gd")
const RegionalMap := preload("res://scripts/ui/regional_map_25d.gd")
const BattleTable := preload("res://scripts/battle_table_3d.gd")
const EncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")

const OUT_DIR := "res://docs/art_review/phase4_qa_gpu"


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("capture_phase4_qa_gpu timed out (110s)")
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


func _run() -> void:
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	root.content_scale_size = Vector2i(1366, 768)
	await _wait_frames(8)

	# 1. Opening Comic p2, p4, p5
	var cp := ComicPlayer.new()
	root.add_child(cp)
	await _wait_frames(3)
	cp.play_scene("COMIC_GLOBAL_OPENING", "en", true, false, false)
	await _wait_frames(6)
	for target_idx in [1, 3, 4]:
		while int(cp.get("_panel_idx")) < target_idx:
			cp.set("_advance_cooldown", 0.0)
			cp.advance_or_finish()
			await _wait_frames(2)
		await _snap(abs_dir, "comic_p%d_1600x900.png" % [target_idx + 1])
	cp.stop_scene()
	cp.queue_free()
	await _wait_frames(3)

	# 2. Expanded Prehistoric Ukraine + Imperial Rome maps (fresh save)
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
	rmap.open_region("pravek_ua", fresh_prof, "en")
	await _wait_frames(12)
	var d_p := rmap.get_node_or_null("TopDownEnvDiorama25D")
	if d_p != null:
		d_p.set("_cam_pan_target", Vector2(-10.0, 2.0))
		d_p.set("_cam_pan", Vector2(-10.0, 2.0))
		d_p.set("_cam_zoom_target", 0.42)
		d_p.set("_cam_zoom", 0.42)
	await _wait_frames(12)
	await _snap(abs_dir, "map_pravek_ua_5x_1600x900.png")
	rmap.open_region("rim", fresh_prof, "en")
	await _wait_frames(12)
	var d_r := rmap.get_node_or_null("TopDownEnvDiorama25D")
	if d_r != null:
		d_r.set("_cam_pan_target", Vector2(2.0, 2.0))
		d_r.set("_cam_pan", Vector2(2.0, 2.0))
		d_r.set("_cam_zoom_target", 0.62)
		d_r.set("_cam_zoom", 0.62)
	await _wait_frames(12)
	await _snap(abs_dir, "map_rim_bridge_1600x900.png")
	rmap.queue_free()
	await _wait_frames(4)

	# 3. BattleTable3D vs Roman Centurion (rim_flavius) & vs Julius Caesar (rim_caesar)
	var bt := BattleTable.new()
	root.add_child(bt)
	await _wait_frames(8)

	var enc_c: Dictionary = EncounterAtlas.get_encounter("rim", 0)
	var era_c := enc_c.duplicate(true)
	era_c["id"] = "rim"
	era_c["era_id"] = "rim"
	era_c["char_25d_id"] = "rim_flavius"
	era_c["opp_char_id"] = "rim_flavius"
	era_c["lang"] = "en"
	era_c["mode"] = "campaign"
	bt.start_3d_battle(era_c, {}, false, {"game_mode": "campaign", "lang": "en", "stage_data": enc_c})
	await _wait_frames(18)
	await _snap(abs_dir, "battle_rim_centurion_1600x900.png")

	var enc_b: Dictionary = EncounterAtlas.get_encounter("rim", 9)
	var era_b := enc_b.duplicate(true)
	era_b["id"] = "rim"
	era_b["era_id"] = "rim"
	era_b["legacy_stage_idx"] = 3
	era_b["stage_idx"] = 3
	era_b["char_25d_id"] = "rim_caesar"
	era_b["opp_char_id"] = "rim_caesar"
	era_b["is_boss"] = true
	era_b["lang"] = "en"
	era_b["mode"] = "campaign"
	bt.start_3d_battle(era_b, {}, false, {"game_mode": "campaign", "lang": "en", "stage_data": enc_b, "stage_idx": 3})
	await _wait_frames(18)
	await _snap(abs_dir, "battle_rim_caesar_1600x900.png")

	bt.queue_free()
	await _wait_frames(4)

	print("PHASE4_GPU_CAPTURE_DONE: %s" % abs_dir)
	quit(0)
