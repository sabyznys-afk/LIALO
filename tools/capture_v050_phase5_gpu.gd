extends SceneTree
## LIALO v0.5.0 Official Phase 5 Task 5 — Unobstructed Temporal OpenGL 3.3 Visual QA Capture Suite.
## Captures deterministic, tutorial-free sequences at 1366x768, 1920x1080, and 3440x1440.

const OUT_DIR := "res://screenshots/v050_phase5_task5_qa"

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const MpBattleTable3DScript := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_v050_phase5_gpu.gd requires --rendering-driver opengl3 (not --headless)")
		quit(2)
		return
	AudioServer.set_bus_mute(0, true)
	create_timer(105.0).timeout.connect(func():
		push_error("TIMEOUT: capture_v050_phase5_gpu.gd exceeded 105s")
		quit(124)
	)
	call_deferred("_run_captures")


func _snap(file_name: String, settle_frames: int = 10) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for _i in range(settle_frames):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + "/" + file_name)
		img.save_png(abs_path)
		print("SAVED_PHASE5_TASK5_GPU: %s (%dx%d)" % [abs_path, img.get_width(), img.get_height()])


func _suppress_tutorial_overlays(bt: Node) -> void:
	bt.tutorial_mode = false
	bt._match_unlock_tips_shown = 99
	bt._unlock_tip_queue.clear()
	for pname in ["tut_panel", "tut_nudge_panel", "_tut_hint_pill", "tutorial_overlay", "unlock_tip_panel", "intro_banner", "round_banner_label3d"]:
		var n: Variant = bt.get(pname)
		if n is Control and is_instance_valid(n):
			(n as Control).visible = false
		elif n is Node3D and is_instance_valid(n):
			(n as Node3D).visible = false


func _make_mp_state(turn_seat: int = 0) -> Dictionary:
	return {
		"match_generation": 1,
		"game_mode": MpConfig.GAME_MODE_FFA,
		"turn_seat": turn_seat,
		"active_suit": "CERVEN",
		"pending_draw_stack": 0,
		"deck_count": 22,
		"match_over": false,
		"top_card": {"suit": "CERVEN", "rank": "9", "edition": "NORMAL"},
		"seats": [
			{"seat_idx": 0, "name": "Bohemund", "hp": 120, "max_hp": 120, "shields": 3, "hand_count": 5, "deck_count": 22, "alive": true, "char_id": "CHAR_GUILLOTINE", "sword_skin": "SWORD_RUNE", "mist_cloaked": false},
			{"seat_idx": 1, "name": "Karel IV", "hp": 110, "max_hp": 120, "shields": 2, "hand_count": 4, "deck_count": 20, "alive": true, "char_id": "CHAR_MONARCH", "sword_skin": "SWORD_GOLD", "mist_cloaked": false},
			{"seat_idx": 2, "name": "Crixus", "hp": 95, "max_hp": 120, "shields": 1, "hand_count": 5, "deck_count": 19, "alive": true, "char_id": "CHAR_MISTBLADE", "sword_skin": "SWORD_SHADOW", "mist_cloaked": false},
			{"seat_idx": 3, "name": "Anne", "hp": 105, "max_hp": 120, "shields": 4, "hand_count": 3, "deck_count": 21, "alive": true, "char_id": "CHAR_JESTER", "sword_skin": "SWORD_CRIMSON", "mist_cloaked": false},
		],
	}


func _run_captures() -> void:
	LialoI18n.set_language("en")
	UiMotion.set_reduced_motion(false)
	UiMotion.set_game_pace("normal")
	var prof := Catalog.get_default_profile()
	prof["gold"] = 320
	prof["tutorial_done"] = true
	prof["seen_unlock_tips"] = [
		"unlock_first_duel", "unlock_table_relic", "unlock_boss_stage", "unlock_veto_and_bet",
		"unlock_edition_mage", "unlock_edition_knight", "unlock_edition_merchant", "unlock_edition_thief",
	]
	var deck := {"id": "CERVEN", "name": "Hearts", "back_tex": "res://assets/table/card_back.png"}

	# 1. SP Rest vs Staged Selection (1366x768)
	root.size = Vector2i(1366, 768)
	var bt := BattleTable3DScript.new()
	root.add_child(bt)
	var era_boh := {"id": "stredovek", "name": "Medieval Bohemia", "suit": "CERVEN", "target": 240}
	bt.start_3d_battle(era_boh, deck, false, {
		"stage_data": {"stage_idx": 1, "city_name": "Kutna Hora"},
		"target_score": 240,
		"profile": prof,
		"language": "en",
	})
	for _i in range(18):
		await process_frame
	bt.intro_animating = false
	bt.busy_animating = false
	bt.is_player_turn = true
	bt.cards_tucked = false
	bt.cam_view_mode = bt.CameraViewMode.CARDS
	_suppress_tutorial_overlays(bt)
	bt.active_suit_id = "CERVEN"
	if bt.player_hand.size() >= 2:
		bt.player_hand[0]["suit"] = "CERVEN"
		bt.player_hand[0]["rank"] = "8"
		bt.player_hand[1]["suit"] = "GULA"
		bt.player_hand[1]["rank"] = "8"
		bt._rebuild_all_3d_hands()
		bt._refresh_table_labels()
	await _snap("01a_sp_rest_1366x768.png", 10)

	if bt.player_hand.size() >= 2:
		bt._toggle_stage_card(0)
		bt._toggle_stage_card(1)
	_suppress_tutorial_overlays(bt)
	await _snap("01b_sp_staged_1366x768.png", 8)

	# 2. SP Attack -> Impact -> Recovery temporal sequence (1920x1080)
	root.size = Vector2i(1920, 1080)
	bt.start_3d_battle(era_boh, deck, false, {
		"stage_data": {"stage_idx": 3, "city_name": "Prague Castle", "boss_mod": "ROYAL_DECREE"},
		"target_score": 320,
		"profile": prof,
		"language": "en",
	})
	for _i in range(16):
		await process_frame
	bt.intro_animating = false
	bt.cards_tucked = false
	bt.cam_view_mode = bt.CameraViewMode.CARDS
	bt._rebuild_all_3d_hands()
	_suppress_tutorial_overlays(bt)
	bt.is_player_turn = false
	bt.opp_play_anim_t = 0.62
	await _snap("02a_sp_attack_1920x1080.png", 6)

	bt.opp_play_anim_t = 0.0
	bt.player_score = 210
	bt._trigger_boss_recoil_stagger(true)
	_suppress_tutorial_overlays(bt)
	await _snap("02b_sp_impact_1920x1080.png", 5)

	for _i in range(42):
		await process_frame
	_suppress_tutorial_overlays(bt)
	await _snap("02c_sp_recovery_1920x1080.png", 8)

	# 3. SP Impact under Reduced Motion ON (1920x1080)
	UiMotion.set_reduced_motion(true)
	bt._trigger_boss_recoil_stagger(true)
	_suppress_tutorial_overlays(bt)
	await _snap("03_sp_impact_rm_1920x1080.png", 6)
	UiMotion.set_reduced_motion(false)

	# 4. SP Victory & Defeat Outcome Hold (1920x1080)
	var dir := bt.get_presentation_director()
	var vic_evt := dir.make_event("victory", "player", bt._sp_opp_actor_id(), {"winner_ids": ["player"]}, {})
	dir.submit_event(vic_evt)
	await _snap("04a_sp_victory_1920x1080.png", 10)

	dir.advance_scene_generation()
	var def_evt := dir.make_event("defeat", bt._sp_opp_actor_id(), "player", {"winner_ids": [bt._sp_opp_actor_id()]}, {})
	dir.submit_event(def_evt)
	await _snap("04b_sp_defeat_1920x1080.png", 10)

	bt.queue_free()
	await process_frame

	# 5. MP Play Normal vs Reduced Motion (1366x768)
	root.size = Vector2i(1366, 768)
	var mp := MpBattleTable3DScript.new()
	root.add_child(mp)
	await process_frame
	mp.my_seat = 0
	mp._on_public_state(_make_mp_state(0))
	mp.my_hand = [
		{"suit": "CERVEN", "rank": "8", "pts": 8, "edition": "KNIGHT", "uid": 101},
		{"suit": "ZELEN", "rank": "8", "pts": 8, "edition": "MAGE", "uid": 102},
		{"suit": "GULA", "rank": "E", "pts": 11, "edition": "NORMAL", "uid": 103},
	]
	mp._rebuild_local_hand_ui()
	mp._refresh_target_and_actions()

	UiMotion.set_reduced_motion(false)
	mp._on_vfx_event({
		"event_id": "qa_mp_play_norm_1",
		"match_generation": 1,
		"type": "CARD_PLAY",
		"from_seat": 0,
		"to_seat": 1,
		"dmg": 28,
		"combo_label": "Double Eight Slam",
		"cards": [{"suit": "CERVEN", "rank": "8", "edition": "KNIGHT"}, {"suit": "ZELEN", "rank": "8", "edition": "MAGE"}],
	})
	await _snap("05a_mp_play_normal_1366x768.png", 6)

	UiMotion.set_reduced_motion(true)
	mp._on_vfx_event({
		"event_id": "qa_mp_play_rm_2",
		"match_generation": 1,
		"type": "CARD_PLAY",
		"from_seat": 0,
		"to_seat": 2,
		"dmg": 22,
		"combo_label": "Ace Execution",
		"cards": [{"suit": "GULA", "rank": "E", "edition": "NORMAL"}],
	})
	await _snap("05b_mp_play_rm_1366x768.png", 6)
	UiMotion.set_reduced_motion(false)

	# 6. MP Combo HUD (1920x1080) & Ultrawide 4-seat composition (3440x1440)
	root.size = Vector2i(1920, 1080)
	mp._on_vfx_event({
		"event_id": "qa_mp_combo_1080",
		"match_generation": 1,
		"type": "CARD_PLAY",
		"from_seat": 1,
		"to_seat": 0,
		"dmg": 44,
		"combo_label": "Triple Fury",
		"cards": [{"suit": "CERVEN", "rank": "8"}, {"suit": "GULA", "rank": "8"}, {"suit": "ZELEN", "rank": "8"}],
	})
	await _snap("06_mp_combo_1920x1080.png", 6)

	root.size = Vector2i(3440, 1440)
	mp.select_mp_target(3)
	await _snap("07_mp_arena_3440x1440.png", 10)

	mp.queue_free()
	await process_frame

	# 7. Campaign RegionalMap25D Normal vs Reduced Motion (1920x1080)
	root.size = Vector2i(1920, 1080)
	var rmap := RegionalMap25DScript.new()
	root.add_child(rmap)
	UiMotion.set_reduced_motion(false)
	rmap.open_region("stredovek", prof, "en")
	rmap.select_stage(2)
	await _snap("08a_campaign_normal_1920x1080.png", 10)

	UiMotion.set_reduced_motion(true)
	rmap.select_stage(3)
	await _snap("08b_campaign_rm_1920x1080.png", 10)

	rmap.close_region()
	rmap.queue_free()
	UiMotion.set_reduced_motion(false)
	UiMotion.set_game_pace("normal")

	print("PHASE5_TASK5_GPU_CAPTURES_COMPLETE")
	quit(0)
