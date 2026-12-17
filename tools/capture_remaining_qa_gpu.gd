extends SceneTree

## LIALO Final Remaining Work — Dual-Resolution (1600x900 & 1366x768) OpenGL 3.3 GPU QA Capture
## Captures all 10 required scenes: abstract lobby, 3D characters, tavern overview,
## table-center close-up, active duel HUD, campaign selection, and opening comic.

const MainScene := preload("res://scenes/main.tscn")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const AtlasScript := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

const OUT_DIR := "res://docs/art_review/remaining_qa_gpu"

func _init() -> void:
	create_timer(115.0).timeout.connect(func():
		printerr("TIMEOUT: capture_remaining_qa_gpu exceeded 115s")
		quit(124)
	)
	call_deferred("_run")

func _snap(abs_dir: String, shot_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var p := "%s/%s.png" % [abs_dir, shot_name]
		img.save_png(p)
		print("SAVED: %s (%dx%d)" % [p, img.get_width(), img.get_height()])
	else:
		printerr("FAIL_SNAP: %s" % shot_name)

func _set_win(sz: Vector2i) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(sz)
	await process_frame
	await process_frame

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("ERROR: requires OpenGL 3.3 GPU renderer")
		quit(1)
		return

	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	# --- 1 & 2: ABSTRACT LOBBY (1600x900 + 1366x768) ---
	await _set_win(Vector2i(1600, 900))
	var main_inst := MainScene.instantiate()
	root.add_child(main_inst)
	await create_timer(0.35).timeout
	await _set_win(Vector2i(1600, 900))
	main_inst.set("splash_skipped", true)
	main_inst.call("_switch_to", 1) # MAIN_MENU
	main_inst.set("lobby_intro_active", false)
	main_inst.set("lobby_intro_time", 4.0)
	var dv = main_inst.get("lobby_dark_veil")
	if is_instance_valid(dv): dv.visible = false
	var awl = main_inst.get("_alpha_welcome_layer")
	if is_instance_valid(awl): awl.visible = false
	await create_timer(0.75).timeout
	await _snap(abs_dir, "01_abstract_lobby_1600x900")

	await _set_win(Vector2i(1366, 768))
	await create_timer(0.35).timeout
	await _snap(abs_dir, "02_abstract_lobby_1366x768")

	main_inst.queue_free()
	await process_frame
	await process_frame

	# --- 3..8: TAVERN, 3D CHARACTERS, TABLE CENTER, ACTIVE DUEL HUD (1600x900) ---
	await _set_win(Vector2i(1600, 900))
	var bt := BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	var test_deck := {
		"name": "Traveler's Deck",
		"use_iron": false,
		"glove_col": Color(0.45, 0.30, 0.18),
		"border_col": Color(0.85, 0.68, 0.26),
	}
	var era_med := {"id": "stredovek", "boss": "Sir Vitus of Kutna Hora", "border_col": Color(0.76, 0.62, 0.30), "glove_col": Color(0.35, 0.26, 0.20)}
	bt.call("start_3d_battle", era_med, test_deck, false, {
		"player_gold": 120,
		"wager_type": "GOLD",
		"campaign_difficulty": "traveler",
		"active_relics": ["REL_ROYAL"],
		"active_table_relics": ["TRELIC_EMBER"],
		"stage_data": {"stage_idx": 0, "stage_name": "Kutna Hora"},
	})
	bt.intro_animating = false
	bt.busy_animating = false
	bt.hud_score_revealed = true
	bt.player_score = 42
	bt.display_player_score = 42.0
	bt.target_score = 90
	bt.player_shields = 1
	bt.player_knight_shield_charge = 2
	bt.player_hp = 8
	bt.player_max_hp = 10
	bt.ai_hp = 6
	bt.ai_max_hp = 10
	bt.ai_shields = 1
	if is_instance_valid(bt.player_hp_heart):
		bt.player_hp_heart.call("set_hp_with_status", 8, 10, 1, "", false, 2)
	if is_instance_valid(bt.rival_hp_heart):
		bt.rival_hp_heart.call("set_hp_with_status", 6, 10, 1, "", false, 0)
	if is_instance_valid(bt.player_score_lbl):
		bt.player_score_lbl.visible = true
		bt.player_score_lbl.text = "SCORE: 42 / 90 (47%)"
	if is_instance_valid(bt.score_goal_bar_ctrl):
		bt.score_goal_bar_ctrl.queue_redraw()
	if is_instance_valid(bt.player_hand_anchor):
		bt.player_hand_anchor.position = bt.HAND_POS_UP
	await create_timer(0.45).timeout

	# Shot 8: Active Duel HUD + True 3D Medieval opponent + table center
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 1.48, 1.24)
		bt.cam.rotation_degrees = Vector3(-31.6, 0.0, 0.0)
		bt.cam.fov = 52.0
	await _snap(abs_dir, "08_active_duel_hud_1600x900")

	# Pause battle_table_3d _process for precise inspection camera angles
	bt.set_process(false)
	var hud_node := bt.get_node_or_null("HudRoot")
	if hud_node == null and "hud_root" in bt: hud_node = bt.hud_root
	if is_instance_valid(hud_node): hud_node.visible = false

	# Check whether opponent is true 3D GLB vs 2.5D PNG
	var opp_children: Array[String] = []
	if is_instance_valid(bt.opp_silhouette_root):
		for ch in bt.opp_silhouette_root.get_children():
			opp_children.append(str(ch.name))
	print("OPP_STRED_CHILDREN=%s" % [", ".join(opp_children)])

	# Shot 3: Tavern overview
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 2.30, 3.35)
		bt.cam.look_at(Vector3(0.0, 1.40, -2.2), Vector3.UP)
		bt.cam.fov = 60.0
	await _snap(abs_dir, "03_tavern_overview_1600x900")

	# Shot 4: 3D Medieval opponent close-up
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.24, 1.62, -0.35)
		bt.cam.look_at(Vector3(0.0, 1.48, -1.50), Vector3.UP)
		bt.cam.fov = 44.0
	await _snap(abs_dir, "04_char_3d_stredovek_closeup")

	# Shot 7: Table Center Precision Close-Up (overhead angled)
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.0, 2.02, 0.92)
		bt.cam.look_at(Vector3(0.0, 0.815, 0.08), Vector3.UP)
		bt.cam.fov = 48.0
	await _snap(abs_dir, "07_table_center_closeup")

	# Swap to Egypt Boss (Ramesses II) true 3D rig
	bt.active_stage_data = {"stage_idx": 9, "is_boss": true}
	bt.call("_build_opponent_silhouette_for_era", "antika")
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(0.28, 1.56, -0.50)
		bt.cam.look_at(Vector3(0.0, 1.42, -1.50), Vector3.UP)
		bt.cam.fov = 44.0
	await create_timer(0.18).timeout
	await _snap(abs_dir, "05_char_3d_antika_boss_closeup")

	# Swap to Rome Boss (Caesar) true 3D rig
	bt.call("_build_opponent_silhouette_for_era", "rim")
	if is_instance_valid(bt.cam):
		bt.cam.position = Vector3(-0.28, 1.56, -0.50)
		bt.cam.look_at(Vector3(0.0, 1.42, -1.50), Vector3.UP)
		bt.cam.fov = 44.0
	await create_timer(0.18).timeout
	await _snap(abs_dir, "06_char_3d_rim_boss_closeup")

	bt.queue_free()
	await process_frame
	await process_frame

	# --- 9: CAMPAIGN SELECTION (1600x900) ---
	var prof := Catalog.get_default_profile()
	prof["gold"] = 120
	var atlas := AtlasScript.new()
	root.add_child(atlas)
	atlas.open_atlas(prof, "en", 0)
	await create_timer(0.35).timeout
	await _snap(abs_dir, "09_campaign_selection_1600x900")
	atlas.queue_free()
	await process_frame

	# --- 10: GLOBAL OPENING COMIC (1600x900) ---
	var cp := ComicPlayerScript.new()
	root.add_child(cp)
	cp.play_scene("COMIC_GLOBAL_OPENING", "en")
	await create_timer(0.60).timeout
	await _snap(abs_dir, "10_opening_comic_1600x900")
	cp.stop_scene()
	cp.queue_free()
	await process_frame

	print("CAPTURE_REMAINING_QA_DONE")
	quit(0)
