extends SceneTree

const BattleTableScript = preload("res://scripts/battle_table_3d.gd")
const DownpourRootScript = preload("res://scripts/downpour_root.gd")
const Catalog = preload("res://scripts/lialo_catalog.gd")
const CharacterRig3D = preload("res://scripts/battle/character_rig_3d.gd")
const FxLib = preload("res://scripts/fx_lib.gd")

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("FAIL: " + msg)


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func():
		printerr("TIMEOUT: verify_wave_f exceeded 60s")
		quit(124)
	)
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== VERIFY WAVE F (F1 + F2 + F3) START ===")

	# F1.1: FxLib warm_up_caches & clear_static_caches + BattleTable3D in-place hand coalescing
	FxLib.warm_up_caches()
	_assert(FxLib._cached_particle_mats.size() == 4, "FxLib must cache 4 particle mats")
	_assert(FxLib._ring_mat_pool.size() >= 4, "FxLib must pre-warm ring ShaderMaterial pool")

	var bt: Node3D = BattleTableScript.new()
	bt.name = "BattleTable3D_WaveF"
	root.add_child(bt)
	await process_frame
	await process_frame

	# F1.2: Theodoric seated y_off & dim lantern
	var theo_prof: Dictionary = CharacterRig3D.get_profile("theodoric")
	_assert(float(theo_prof.get("y_off", 0.0)) < 0.0, "Theodoric y_off must be < 0.0 to sit behind table, got %s" % str(theo_prof.get("y_off")))
	var t_light: OmniLight3D = bt.get("tutorial_ghost_light")
	_assert(is_instance_valid(t_light) and t_light.light_energy <= 0.9, "tutorial_ghost_light must be <= 0.9, got %s" % str(t_light.light_energy if t_light else -1.0))

	# F1.3: LAST PLAY alignment inside ScoreBoardBg3D
	var combo_grp: Control = bt.get("combo_hud_grp")
	var score_bg_anim: ColorRect = bt.get("score_calc_bg_anim_rect")
	_assert(is_instance_valid(combo_grp) and combo_grp.position == Vector2(165.0, 52.0) and combo_grp.size == Vector2(296.0, 96.0), "combo_hud_grp must align to SCORE_LEDGER_RECT (165,52,296,96)")
	_assert(is_instance_valid(score_bg_anim) and score_bg_anim.position == Vector2(167.0, 54.0) and score_bg_anim.size == Vector2(292.0, 92.0), "score_calc_bg_anim_rect must align inside ScoreBoardBg3D")

	# F1.4: Third bottom button DRAW CARD [S] + KEY_S
	var q_bar: HBoxContainer = bt.get("quick_action_bar")
	var q_draw: Button = bt.get("quick_draw_btn")
	_assert(is_instance_valid(q_bar) and q_bar.get_child_count() == 3, "quick_action_bar must have 3 buttons, got %d" % (q_bar.get_child_count() if q_bar else -1))
	_assert(is_instance_valid(q_draw) and "[S]" in q_draw.text, "quick_draw_btn must show [S] shortcut")

	# Start tutorial battle to verify F1.1 coalescing + F3.2 Draw Deck tutorial step
	var era1 := {"id": "antika", "name": "Antiquity", "name_cs": "Antika", "boss": "Ramesses II", "target": 220, "border_col": Color(0.95, 0.78, 0.25), "glove_col": Color(0.55, 0.38, 0.22)}
	var deck1 := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
	bt.call("start_3d_battle", era1, deck1, true, {})
	await process_frame
	bt.set("intro_animating", false)
	bt.set("busy_animating", false)
	bt.set("is_player_turn", true)
	bt.set("cards_tucked", false)

	var rb_before: int = int(bt.get("_hands_rebuild_count"))
	var ip_before: int = int(bt.get("_hands_in_place_updates"))
	bt.call("_rebuild_all_3d_hands")
	bt.call("_rebuild_all_3d_hands")
	var rb_after: int = int(bt.get("_hands_rebuild_count"))
	var ip_after: int = int(bt.get("_hands_in_place_updates"))
	_assert(rb_after == rb_before and ip_after >= ip_before + 2, "Identical _rebuild_all_3d_hands() calls must coalesce in-place without mesh destruction")

	# F3.2: Tutorial step 2 substep 1 Draw Deck copy + _try_quick_draw_action
	var tut_copy: Dictionary = bt.call("_get_tutorial_ghost_copy", 2, 1)
	_assert("[S]" in str(tut_copy.get("task_en", "")) and "[S]" in str(tut_copy.get("task_cs", "")), "Tutorial step 2 substep 1 must teach [S] Draw Deck")
	bt.set("tutorial_step", 2)
	bt.set("tutorial_substep", 1)
	var hand_sz_pre: int = (bt.get("player_hand") as Array).size()
	var ev_s := InputEventKey.new()
	ev_s.keycode = KEY_S
	ev_s.pressed = true
	bt.call("_unhandled_input", ev_s)
	await process_frame
	_assert((bt.get("player_hand") as Array).size() == hand_sz_pre + 1, "KEY_S in tutorial step 2 substep 1 must draw 1 card")

	# F2.3: Radical BATTLE MIST rework
	bt.set("tutorial_mode", false)
	bt.set("busy_animating", false)
	bt.call("_open_mist_guess_modal", {"suit": "CERVEN", "rank": "D"})
	await process_frame
	var mist_title: Label = bt.get("mist_guess_title_lbl")
	var pill_w: Label = bt.get("mist_pill_win_lbl")
	var pill_l: Label = bt.get("mist_pill_lose_lbl")
	var mist_rows: Array = bt.get("mist_guess_btn_rows")
	_assert(is_instance_valid(mist_title) and mist_title.text.length() <= 16, "BATTLE MIST title must be concise")
	_assert(is_instance_valid(pill_w) and "✓ +10" in pill_w.text, "BATTLE MIST win pill missing")
	_assert(is_instance_valid(pill_l) and "+15" in pill_l.text, "BATTLE MIST lose pill missing")
	_assert(mist_rows.size() == 4, "BATTLE MIST must have 4 tarot cards")
	_assert(is_instance_valid(bt.get("mist_bg_mat")), "BATTLE MIST must attach swirling mist ShaderMaterial")
	bt.call("submit_mist_guess", 0)
	await process_frame

	# F2.1 & F2.2: Score Win -> Chalice Zoom-In + Fullscreen Animated Victory
	bt.set("tutorial_mode", false)
	bt.set("active_wager_type", "GOLD")
	bt.set("target_score", 100)
	bt.set("player_score", 120)
	bt.set("ai_score", 40)
	bt.set("ai_hp", 10)
	bt.set("player_hp", 10)
	bt.call("_check_win_or_redeal")
	_assert(str(bt.get("_last_win_cinematic_type")) == "chalice", "Score win without SWORD wager must trigger chalice win cinematic")
	_assert(is_instance_valid(bt.get("_chalice_win_stage")), "ChaliceScoreWinStage must be created on score win")
	_assert(is_instance_valid(bt.get("_victory_bg_canvas")), "Fullscreen VictoryAnimatedBg canvas must exist")

	bt.call("set_active", false)
	bt.queue_free()
	for _f in range(4):
		await process_frame

	# F3.1 & F3.3: DownpourRoot story_comic_version == 216, all pre-battle comics, map badges, & animated Bazaar
	var def_prof := Catalog.get_default_profile()
	_assert(int(def_prof.get("story_comic_version", 0)) == 216, "story_comic_version must be 216")

	var dr: Node = DownpourRootScript.new()
	root.add_child(dr)
	await process_frame
	await process_frame

	_assert(str(dr.call("_get_pre_battle_story_comic_id", "antika", 0, true)) == "COMIC_PROLOGUE_INTRO", "Tutorial comic must be COMIC_PROLOGUE_INTRO")
	_assert(str(dr.call("_get_pre_battle_story_comic_id", "antika", 0, false)) == "COMIC_ERA1_INTRO", "Era 1 st 0 must be COMIC_ERA1_INTRO")
	_assert(str(dr.call("_get_pre_battle_story_comic_id", "rim", 2, false)) == "COMIC_FLASHBACK_PRAGUE_FORGE", "Era 2 st 2 must be COMIC_FLASHBACK_PRAGUE_FORGE")
	_assert(str(dr.call("_get_pre_battle_story_comic_id", "stredovek", 2, false)) == "COMIC_FLASHBACK_RELIC_SOULS", "Era 3 st 2 must be COMIC_FLASHBACK_RELIC_SOULS")
	_assert(str(dr.call("_get_pre_battle_story_comic_id", "objavy", 2, false)) == "COMIC_FLASHBACK_DEBT_LEDGER", "Era 4 st 2 must be COMIC_FLASHBACK_DEBT_LEDGER")
	_assert((dr.get("era_story_badges") as Array).size() == 5, "All 5 map towers must have StorySealBadge3D")
	_assert(is_instance_valid(dr.get("_shop_forge_bg_canvas")), "shop_modal must have ShopForgeAnimBg canvas")
	_assert(is_instance_valid(dr.get("map_btn_deck")), "Map top panel must have Deck button")

	dr.queue_free()
	for _f in range(6):
		await process_frame
	FxLib.clear_static_caches()

	if _failures.is_empty():
		print("=== VERIFY WAVE F: ALL CHECKS PASSED ===")
		quit(0)
	else:
		print("=== VERIFY WAVE F: FAILED (%d) ===" % _failures.size())
		quit(1)
