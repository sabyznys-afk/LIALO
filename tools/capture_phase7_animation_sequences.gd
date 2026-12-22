extends SceneTree

## Phase 7 — Live OpenGL 3.3 (1920x1080) Multi-Frame Animation Sequence Capture.
## Captures real runtime animation sequences for Prehistoric, Egypt, and Rome opponents
## including idle progression, thinking, physical card draw, physical card play, King slam,
## penalty/Ignis/suit reactions, swaying banners/hides, and victory/defeat poses.

const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GraphicsQuality := preload("res://scripts/core/graphics_quality.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const StateEnum := preload("res://scripts/presentation/character_presentation_state.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const Toon := preload("res://scripts/toon_style.gd")

const OUT_DIR := "res://docs/reports/phase7_screenshots"


func _init() -> void:
	create_timer(115.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase7_animation_sequences.gd")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _save(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png(ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, fname]))
		print("SAVED %s (%dx%d)" % [fname, img.get_width(), img.get_height()])


func _frame_battle(bt: BattleTable3D, pos: Vector3, rot_deg: Vector3, fov: float = 68.0) -> void:
	if bt.intro_seq_tween and bt.intro_seq_tween.is_valid():
		bt.intro_seq_tween.kill()
	bt.set_camera_view_mode(bt.CameraViewMode.CARDS, false)
	bt.intro_animating = true
	bt.busy_animating = false
	if is_instance_valid(bt.intro_title_grp):
		bt.intro_title_grp.visible = false
	if is_instance_valid(bt.player_hand_anchor):
		bt.player_hand_anchor.position = bt.HAND_POS_TUCKED
	bt.cards_tucked = true
	bt.cam.fov = fov
	bt.cam.position = pos
	bt.cam.rotation_degrees = rot_deg


func _run() -> void:
	UiMotion.set_reduced_motion(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait_frames(4)

	var bt: BattleTable3D = BattleTable3DScript.new()
	bt.apply_graphics_quality(GraphicsQuality.get_preset_config("high"))
	root.add_child(bt)
	await _wait_frames(6)

	var deck := {"name": "Traveler Deck", "cards": []}
	var prof := LialoCatalog.get_default_profile()

	# =========================================================================
	# 1. PREHISTORIC UKRAINE (prv_steppe_scout — rigid_bust + swaying hides)
	# =========================================================================
	var prv_enc := CampaignEncounterAtlas.get_encounter("pravek_ua", 0)
	bt.start_3d_battle({"id": "pravek_ua", "name": "Prehistoric Ukraine", "boss": prv_enc.get("stage_name", "Scout")}, deck, false, {"stage_data": prv_enc, "target_score": 80, "player_gold": 100, "profile": prof})
	_frame_battle(bt, Vector3(0.0, 1.66, 1.38), Vector3(-18.0, 0.0, 0.0), 70.0)
	await _wait_frames(18)
	await _save("p7_pravek_idle_t0.png")

	# Ambient gesture + gaze toward draw deck
	bt._submit_sp_presentation_event("idle_personality", bt._sp_opp_actor_id(), bt._sp_opp_actor_id(), {"gesture": "inspect_table"}, {}, "idle_layer")
	await _wait_frames(22)
	await _save("p7_pravek_idle_t1.png")

	# Thinking pose (looking down at cards)
	bt.is_player_turn = false
	bt._submit_sp_presentation_event("opponent_thinking", bt._sp_opp_actor_id(), "player", {}, {}, "combat_action")
	await _wait_frames(22)
	await _save("p7_pravek_think.png")

	# Physical card draw sequence (real choreographer!)
	var draw_done := [false]
	bt._submit_sp_presentation_event("card_draw", bt._sp_opp_actor_id(), bt._sp_opp_actor_id(), {"count": 1, "penalty": false}, {}, "combat_draw")
	bt._opp_choreo.play_opponent_draw({
		"table": bt, "drawn_cards": [{"suit": "CERVEN", "rank": "8", "rname": "8", "pts": 8, "edition": "NORMAL"}],
		"hand_mesh": bt.opp_glove_right_mesh, "hands_anchor": bt.opp_hands_anchor,
		"deck_root": bt.draw_deck_root, "presenter": bt._opp_presenter(),
		"is_penalty": false, "reduced_motion": false, "rig_has_own_hands": bt._opp_rig_has_own_hands,
		"pace_fn": func(s: float) -> float: return s,
		"build_card_fn": Callable(bt, "_build_3d_card_node"),
		"sfx_fn": Callable(), "draw_col": Color(0.96, 0.42, 0.34),
	}, func() -> void: draw_done[0] = true)
	await _wait_frames(14) # Mid-reach toward deck!
	await _save("p7_pravek_draw_reach.png")
	await _wait_frames(24) # Mid-carry card back to hand!
	await _save("p7_pravek_draw_carry.png")
	bt._opp_choreo.cancel()

	# Physical card play sequence (real choreographer + King high slam!)
	var king_c := {"suit": "CERVEN", "rank": "K", "rname": "King", "pts": 12, "edition": "NORMAL"}
	bt._submit_sp_presentation_event("king_action", bt._sp_opp_actor_id(), "player", {"rank": "K", "is_king": true}, {}, "combat_action")
	bt._opp_choreo.play_opponent_card({
		"table": bt, "card_dict": king_c, "play_idx": 1, "opp_card_nodes": bt.opp_card_nodes,
		"hand_mesh": bt.opp_glove_right_mesh, "hands_anchor": bt.opp_hands_anchor,
		"discard_pos": bt.discard_pile_root.global_position + Vector3(0.0, 0.04, 0.0),
		"presenter": bt._opp_presenter(), "is_king": true, "is_combo": false,
		"suit_col": Color(1.0, 0.80, 0.24), "reduced_motion": false,
		"rig_has_own_hands": bt._opp_rig_has_own_hands,
		"pace_fn": func(s: float) -> float: return s,
		"build_card_fn": Callable(bt, "_build_3d_card_node"), "sfx_fn": Callable(),
	}, Callable())
	await _wait_frames(12) # Reaching into hand fan
	await _save("p7_pravek_play_grasp.png")
	await _wait_frames(18) # Sweeping King card in golden arc over table!
	await _save("p7_pravek_king_slam.png")
	bt._opp_choreo.cancel()

	# Reactions: Seven penalty shock & Ignis recoil
	bt._submit_sp_presentation_event("special_card", "player", bt._sp_opp_actor_id(), {"rank": "7", "is_seven": true}, {}, "combat_action")
	await _wait_frames(16)
	await _save("p7_pravek_react_penalty.png")

	bt._submit_sp_presentation_event("ignis_action", "player", bt._sp_opp_actor_id(), {"item": "IGNIS", "intense": true}, {}, "combat_action")
	bt._flash_opp_hit(0.95)
	await _wait_frames(12)
	await _save("p7_pravek_react_ignis.png")

	# =========================================================================
	# 2. ANCIENT EGYPT (antika_khaemwaset — multi-part pivot rig + brows + banners!)
	# =========================================================================
	var eg_enc := CampaignEncounterAtlas.get_encounter("antika", 0)
	bt.start_3d_battle({"id": "antika", "name": "Ancient Egypt", "boss": eg_enc.get("stage_name", "Scribe")}, deck, false, {"stage_data": eg_enc, "target_score": 80, "player_gold": 100, "profile": prof})
	_frame_battle(bt, Vector3(0.0, 1.66, 1.38), Vector3(-18.0, 0.0, 0.0), 70.0)
	await _wait_frames(14)
	await _save("p7_egypt_idle_gaze.png")

	bt.is_player_turn = false
	bt._submit_sp_presentation_event("opponent_thinking", bt._sp_opp_actor_id(), "player", {}, {}, "combat_action")
	await _wait_frames(22)
	await _save("p7_egypt_think_brows.png")

	bt._submit_sp_presentation_event("change_suit", "player", bt._sp_opp_actor_id(), {"chosen_suit": "ZELEN"}, {}, "combat_status")
	await _wait_frames(16)
	await _save("p7_egypt_react_suit.png")

	bt._submit_sp_presentation_event("card_play", bt._sp_opp_actor_id(), "player", {"rank": "8"}, {}, "combat_action")
	bt._opp_choreo.play_opponent_card({
		"table": bt, "card_dict": {"suit": "ZELEN", "rank": "8", "rname": "8", "pts": 8, "edition": "NORMAL"}, "play_idx": 2, "opp_card_nodes": bt.opp_card_nodes,
		"hand_mesh": bt.opp_glove_right_mesh, "hands_anchor": bt.opp_hands_anchor,
		"discard_pos": bt.discard_pile_root.global_position + Vector3(0.0, 0.04, 0.0),
		"presenter": bt._opp_presenter(), "is_king": false, "is_combo": false,
		"suit_col": Color(0.24, 0.78, 0.42), "reduced_motion": false,
		"rig_has_own_hands": bt._opp_rig_has_own_hands,
		"pace_fn": func(s: float) -> float: return s,
		"build_card_fn": Callable(bt, "_build_3d_card_node"), "sfx_fn": Callable(),
	}, Callable())
	await _wait_frames(24)
	await _save("p7_egypt_play_sweep.png")
	bt._opp_choreo.cancel()

	# =========================================================================
	# 3. IMPERIAL ROME (rim_flavius — Imperial Sovereign + waving vexillum!)
	# =========================================================================
	var rm_enc := CampaignEncounterAtlas.get_encounter("rim", 0)
	bt.start_3d_battle({"id": "rim", "name": "Imperial Rome", "boss": rm_enc.get("stage_name", "Centurion")}, deck, false, {"stage_data": rm_enc, "target_score": 80, "player_gold": 100, "profile": prof})
	_frame_battle(bt, Vector3(0.0, 1.66, 1.38), Vector3(-18.0, 0.0, 0.0), 70.0)
	bt._submit_sp_presentation_event("king_action", bt._sp_opp_actor_id(), "player", {"rank": "K", "is_king": true}, {}, "combat_action")
	bt._opp_choreo.play_opponent_card({
		"table": bt, "card_dict": {"suit": "GULE", "rank": "K", "rname": "King", "pts": 12, "edition": "NORMAL"}, "play_idx": 1, "opp_card_nodes": bt.opp_card_nodes,
		"hand_mesh": bt.opp_glove_right_mesh, "hands_anchor": bt.opp_hands_anchor,
		"discard_pos": bt.discard_pile_root.global_position + Vector3(0.0, 0.04, 0.0),
		"presenter": bt._opp_presenter(), "is_king": true, "is_combo": false,
		"suit_col": Color(1.0, 0.80, 0.24), "reduced_motion": false,
		"rig_has_own_hands": bt._opp_rig_has_own_hands,
		"pace_fn": func(s: float) -> float: return s,
		"build_card_fn": Callable(bt, "_build_3d_card_node"), "sfx_fn": Callable(),
	}, Callable())
	await _wait_frames(22)
	await _save("p7_rome_play_king.png")
	bt._opp_choreo.cancel()

	bt._submit_sp_presentation_event("victory", "player", bt._sp_opp_actor_id(), {"player_score": 80}, {}, "terminal_outcome")
	await _wait_frames(22)
	await _save("p7_rome_defeat_pose.png")

	bt.queue_free()
	Toon.clear_caches()
	await _wait_frames(2)
	print("DONE capture_phase7_animation_sequences.gd")
	quit(0)
