extends SceneTree
## LIALO v0.5.0 Official Phase 5 — Real-GPU OpenGL 3.3 Visual QA Capture Suite.
## Captures live 1366x768 and 1920x1080 frames of:
##   1. Practice Duel vs Theodoric (spectral_sage 2.5D planar registration + 3D card combo staging) at 1366x768
##   2. Act IV Pirate Corsair attack flourish (objavy_calico corsair_trickster + opp_play_anim_t) at 1920x1080
##   3. Act III Bohemia Boss hit recoil stagger (stredovek_karel imperial_sovereign + hit_flash) at 1920x1080
##   4. RegionalMap25D Bohemia Crown Road under Reduced Motion = true (steady pin rings, zero parallax drift) at 1920x1080

const OUT_DIR := "res://screenshots/v050_phase5_qa"

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_v050_phase5_gpu.gd requires --rendering-driver opengl3 (not --headless)")
		quit(2)
		return
	AudioServer.set_bus_mute(0, true)
	create_timer(90.0).timeout.connect(func():
		push_error("TIMEOUT: capture_v050_phase5_gpu.gd exceeded 90s")
		quit(124)
	)
	call_deferred("_run_captures")


func _snap(file_name: String, settle_frames: int = 12) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for _i in range(settle_frames):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + "/" + file_name)
		img.save_png(abs_path)
		print("SAVED_PHASE5_GPU: %s (%dx%d)" % [abs_path, img.get_width(), img.get_height()])


func _run_captures() -> void:
	LialoI18n.set_language("en")
	UiMotion.set_reduced_motion(false)
	var prof := Catalog.get_default_profile()
	prof["gold"] = 320
	var deck := {"id": "CERVEN", "name": "Hearts", "back_tex": "res://assets/table/card_back.png"}

	# 1. 1366x768 Base Target: Practice Duel vs Magister Theodoric + Staged Combo Cards
	root.size = Vector2i(1366, 768)
	var bt := BattleTable3DScript.new()
	root.add_child(bt)
	var era_boh := {"id": "stredovek", "name": "Medieval Bohemia", "suit": "CERVEN", "target": 180}
	bt.start_3d_battle(era_boh, deck, false, {
		"tutorial_lesson_id": "PRACTICE_DUEL",
		"target_score": 180,
		"profile": prof,
		"language": "en",
	})
	for _i in range(18):
		await process_frame
	bt.intro_animating = false
	bt.busy_animating = false
	bt.is_player_turn = true
	if bt.player_hand.size() >= 2:
		bt.player_hand[0]["rank"] = "8"
		bt.player_hand[1]["rank"] = "8"
		bt.staged_card_indices = [0, 1]
		bt._rebuild_all_3d_hands()
		if bt.player_card_nodes.size() >= 2:
			UiMotion.stage_card_3d_feedback(bt.player_card_nodes[0], true)
			UiMotion.stage_card_3d_feedback(bt.player_card_nodes[1], true)
		bt._refresh_table_labels()
	await _snap("01_phase5_battle_theodoric_staging_1366x768.png", 14)

	# 2. 1920x1080 Desktop Target: Act IV Corsair Trickster (Calico Jack) Card-Play Flourish
	root.size = Vector2i(1920, 1080)
	var era_pir := {"id": "objavy", "name": "Age of Exploration", "suit": "ZELEN", "target": 240}
	bt.start_3d_battle(era_pir, deck, false, {
		"stage_data": {"stage_idx": 0, "city_name": "Port Royal"},
		"target_score": 240,
		"profile": prof,
		"language": "en",
	})
	for _i in range(16):
		await process_frame
	bt.intro_animating = false
	bt.is_player_turn = false
	bt.opp_play_anim_t = 0.58
	await _snap("02_phase5_battle_corsair_attack_1920x1080.png", 10)

	# 3. 1920x1080 Desktop Target: Act III Imperial Sovereign Boss (King Charles IV) Hit Recoil Stagger
	bt.start_3d_battle(era_boh, deck, false, {
		"stage_data": {"stage_idx": 3, "city_name": "Prague Castle", "boss_mod": "ROYAL_DECREE"},
		"target_score": 320,
		"profile": prof,
		"language": "en",
	})
	for _i in range(16):
		await process_frame
	bt.intro_animating = false
	bt.player_score = 195
	bt._trigger_boss_recoil_stagger(true)
	await _snap("03_phase5_battle_bohemia_hit_recoil_1920x1080.png", 6)

	bt.queue_free()
	await process_frame

	# 4. 1920x1080 Campaign RegionalMap25D under Reduced Motion = true
	UiMotion.set_reduced_motion(true)
	var rmap := RegionalMap25DScript.new()
	root.add_child(rmap)
	rmap.open_region("stredovek", prof, "en")
	await _snap("04_phase5_campaign_bohemia_reduced_motion_1920x1080.png", 12)
	rmap.close_region()
	rmap.queue_free()
	UiMotion.set_reduced_motion(false)

	print("PHASE5_GPU_CAPTURES_COMPLETE")
	quit(0)
