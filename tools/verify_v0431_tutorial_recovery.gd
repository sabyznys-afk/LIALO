extends SceneTree
## LIALO v0.4.3.1 — Comprehensive Tutorial Recovery & Learning Experience Verification Suite.
## Exercises:
## 1. TutorialAcademyModal immediate mouse_filter unblock on close_modal()
## 2. Live BattleTable3D launch of Lessons 1, 2, 3 (raised hand, unlocked camera, top contextual strip)
## 3. Adaptive error handling (mistake 1 nudge -> mistake 2 auto-hint -> mistake 3 Show Me demo)
## 4. Pause/Resume and Skip Lesson (0 gold, unearned reward blocked)
## 5. End-to-end playable completion of Lessons 1, 2, 3 (+25g each, clean Suit Modal + KO interception)
## 6. Lesson 4 Deck Builder 4-step guided flow & unearned skip-reward guard
## 7. Clean Practice Duel loadout via DownpourRoot (Theodoric seated, zero Egypt modifier, custom cards active)

const Catalog := preload("res://scripts/lialo_catalog.gd")
const TutorialDirector := preload("res://scripts/tutorial/tutorial_director.gd")
const TutorialAcademyModal := preload("res://scripts/ui/tutorial_academy_modal.gd")
const DeckBuilderPanel := preload("res://scripts/ui/deck_builder_panel.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed, label])
	else:
		_failed += 1
		_failures.append(label)
		push_error("[VERIFY_V0431 FAIL] " + label)


func _initialize() -> void:
	print("=== LIALO v0.4.3.1 Tutorial Recovery Verification Suite ===")
	var watchdog := create_timer(90.0)
	watchdog.timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_v0431_tutorial_recovery exceeded 90s")
		quit(2)
	)
	call_deferred("_run_all")


func _wait_frames(n: int = 2) -> void:
	for _i in range(n):
		await process_frame


func _wait_until(pred: Callable, max_sec: float = 8.0) -> bool:
	var elapsed := 0.0
	var dt := 0.03
	while elapsed < max_sec:
		if pred.call():
			return true
		await create_timer(dt).timeout
		elapsed += dt
	return pred.call()


func _find_suit_button(modal: Control, suit_id: String, bt: Node) -> Button:
	var lbls: Variant = bt.get("suit_modal_btn_lbls")
	if lbls is Dictionary and (lbls as Dictionary).has(suit_id):
		var cur: Node = (lbls as Dictionary)[suit_id]
		while cur != null and cur != modal:
			if cur is Button:
				return cur as Button
			cur = cur.get_parent()
	return null


func _make_era0() -> Dictionary:
	return {
		"id": "stredovek",
		"name": "Medieval Tavern",
		"name_cs": "Středověká krčma",
		"target": 90,
		"bg_top": Color(0.11, 0.07, 0.04),
		"bg_bot": Color(0.06, 0.03, 0.02),
		"table": Color(0.24, 0.14, 0.07),
		"accent": Color(0.95, 0.78, 0.34),
	}


func _run_all() -> void:
	# 1. Version & SaveStore isolation check
	_check(Catalog.ALPHA_VERSION.contains("v0.4.3.1") or Catalog.ALPHA_VERSION.contains("v0.5.0"), "Catalog.ALPHA_VERSION reflects %s" % Catalog.ALPHA_VERSION)

	# 2. TutorialAcademyModal immediate mouse_filter cleanup on close
	var prof := Catalog.get_default_profile()
	var modal := TutorialAcademyModal.new()
	root.add_child(modal)
	modal.open_academy(prof, "en", false)
	await _wait_frames(2)
	_check(modal.visible and modal._root.mouse_filter == Control.MOUSE_FILTER_STOP, "TutorialAcademyModal blocks input only while open")
	modal.close_modal()
	_check(modal._root.mouse_filter == Control.MOUSE_FILTER_IGNORE, "TutorialAcademyModal immediately clears _root.mouse_filter on close_modal()")
	modal.queue_free()

	# 3. Instantiate BattleTable3D directly for fast, deterministic gameplay tests
	var bt: Node3D = BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	bt.battle_speed_mult = 2.0

	var completions: Array = []
	bt.tutorial_lesson_completed.connect(func(lid: String, gold: int) -> void:
		completions.append({"id": lid, "gold": gold})
	)

	var era := _make_era0()

	# 4. Launch Lesson 1 — Verify unblocked hand, camera, top strip, adaptive nudges, Pause/Resume, and full playthrough
	bt.start_3d_battle(era, {}, true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
	var l1_ready := await _wait_until(func(): return not bt.intro_animating and not bt.busy_animating, 5.0)
	_check(l1_ready, "Lesson 1 finishes intro smoothly")
	_check(bt.tutorial_mode and bt.active_tutorial_lesson_id == "TUT_1_FIRST_HAND", "Lesson 1 sets tutorial_mode & active_tutorial_lesson_id")
	_check(bt.tutorial_step == 2 and not bt.call("_is_legacy_tutorial_intro_lock"), "Lesson 1 bypasses legacy tutorial_step == 0 camera/closeup lock")
	_check(not bt.call("_is_hand_tucked"), "Lesson 1 starts with hand raised and playable")
	_check(bt.tutorial_ghost_center_panel.visible and bt.tutorial_ghost_center_panel.mouse_filter == Control.MOUSE_FILTER_PASS, "Lesson 1 top contextual strip is visible and non-blocking (MOUSE_FILTER_PASS)")
	_check(absf(bt.tutorial_ghost_center_panel.offset_top - 56.0) < 2.0 and bt.tutorial_ghost_center_panel.size.x <= 480.0, "Lesson 1 contextual strip anchored cleanly at top-center (470px)")
	_check(not bt.tutorial_ghost_quill.visible and not bt.tutorial_task_pill.visible, "Lesson 1 removes heavy typewriter quill & stacked task box")
	_check(bt.quick_action_bar.visible and not bt.quick_peek_btn.visible, "Lesson 1 shows quick Play/Draw bar without VIEW TABLE distraction")

	# Wrong move escalation (1 -> nudge, 2 -> auto-hint, 3 -> Show Me)
	bt.call("_try_quick_draw_action")
	_check(bt._tutorial_director.mistake_count == 1 and bt._tut_nudge_pill.visible and not bt._tut_demo_btn.visible, "Mistake 1 shows gentle nudge pill without Show Me")
	bt.call("_handle_card_click_or_drop", 1, true)
	_check(bt._tutorial_director.mistake_count == 2 and bt._tutorial_director.hint_shown, "Mistake 2 reveals contextual Hint automatically")
	bt.call("_handle_card_click_or_drop", 2, true)
	_check(bt._tutorial_director.mistake_count == 3 and bt._tut_demo_btn.visible, "Mistake 3 reveals optional 'Show Me' button")

	# Pause / Resume toggle
	bt.call("_on_tut_pause_pressed")
	_check(bt._tut_paused and bt._tut_pause_btn.text == "Resume", "Pause button pauses lesson cleanly")
	bt.call("_on_tut_pause_pressed")
	_check(not bt._tut_paused and bt._tut_pause_btn.text == "Pause", "Resume button resumes lesson cleanly")

	# Step 0 via Show Me -> waits for turn + consequence banner, then test REAL timer auto-advance!
	bt.call("_on_tut_demo_pressed")
	var step10_ok := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(step10_ok and bt.player_score >= 10, "Lesson 1 Step 0 plays ♥ 10, triggers consequence, and scores points (%d)" % bt.player_score)
	_check(bt._tut_feedback_timer > 0.0, "Consequence starts 1.45s auto-advance feedback timer")
	var auto_adv := await _wait_until(func(): return not bt._tut_consequence_pending and bt._tutorial_director.current_step_idx == 1, 4.0)
	_check(auto_adv, "Lesson 1 auto-advances smoothly to Step 1 after brief feedback")

	# Step 1: Match Rank (♣ K)
	bt.call("_handle_card_click_or_drop", 0, true)
	var step11_ok := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(step11_ok and bt._tutorial_director.current_step_idx == 2, "Lesson 1 Step 1 plays ♣ King and triggers opponent turn")
	bt.call("_advance_tutorial_substep")

	# Step 2: Draw when blocked ([S] / Draw Deck)
	_check(bt.draw_deck_beacon.visible, "Draw Deck beacon lights up automatically on Lesson 1 Draw step")
	bt.call("_try_quick_draw_action")
	var step12_ok := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(step12_ok and bt._tutorial_director.current_step_idx == 3, "Lesson 1 Step 2 draws ♦ 10 and resolves opponent turn")
	bt.call("_advance_tutorial_substep")

	# Step 3: Finish Hand (♦ 10)
	bt.call("_handle_card_click_or_drop", 0, true)
	var step13_ok := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(step13_ok and bt._tutorial_director.current_step_idx == 4, "Lesson 1 Step 3 completes final play cleanly")
	bt.call("_advance_tutorial_substep")
	_check(completions.size() == 1 and str(completions[0]["id"]) == "TUT_1_FIRST_HAND" and int(completions[0]["gold"]) == 25, "Lesson 1 emits tutorial_lesson_completed with +25g")

	# Skip Test (must emit 0 gold and NOT count as completed)
	bt.start_3d_battle(era, {}, true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
	await _wait_until(func(): return not bt.intro_animating and not bt.busy_animating, 5.0)
	bt.call("_on_tut_skip_lesson_pressed")
	_check(completions.size() == 2 and int(completions[1]["gold"]) == 0, "Skipping Lesson emits 0g (no unearned reward)")

	# 5. Lesson 2 End-to-End (Seven -> Wild Queen Suit Choice + Explore -> Knight vs Merchant -> Power Card)
	bt.start_3d_battle(era, {}, true, {"tutorial_lesson_id": "TUT_2_POWER_SPECIALS"})
	await _wait_until(func(): return not bt.intro_animating and not bt.busy_animating, 5.0)
	_check(bt.rival_hp_heart.visible and bt.player_hp_heart.visible, "Lesson 2 shows ♥ Heart HP displays")

	# Step 0: Play ♥ 7
	bt.call("_handle_card_click_or_drop", 0, true)
	var l2_s0 := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(l2_s0 and bt._tutorial_director.current_step_idx == 1, "Lesson 2 Step 0 Seven (+2) completes cleanly")
	bt.call("_advance_tutorial_substep")

	# Step 1: Wild Queen + flexible suit choice (test wrong/exploratory 1st choice, then ZALUD)
	bt.call("_handle_card_click_or_drop", 0, true)
	await _wait_frames(3)
	_check(bt.suit_modal.visible, "Playing Wild Queen opens Suit Modal cleanly")
	var btn_cerven := _find_suit_button(bt.suit_modal, "CERVEN", bt)
	var btn_zalud := _find_suit_button(bt.suit_modal, "ZALUD", bt)
	_check(btn_cerven != null and btn_zalud != null, "Suit modal exposes CERVEN & ZALUD buttons")
	if btn_cerven:
		btn_cerven.pressed.emit()
		await _wait_frames(2)
	_check(bt.suit_modal.visible and bt._tut_nudge_pill.visible, "Suit modal gently nudges toward ♣ Acorns on 1st mismatch without closing")
	if btn_zalud:
		btn_zalud.pressed.emit()
	var l2_s1 := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(l2_s1 and bt._tutorial_director.current_step_idx == 2, "Choosing ♣ Acorns completes Wild Queen step cleanly")
	bt.call("_advance_tutorial_substep")

	# Step 2: Knight ♣ 8 tactical choice
	bt.call("_handle_card_click_or_drop", 0, true)
	var l2_s2 := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(l2_s2 and bt.player_knight_shield_charge >= 1 and bt._tut_pending_consequence_text.contains("Knight"), "Lesson 2 Step 2 Knight ♣ 8 grants Shield charge & accurate consequence copy")
	bt.call("_advance_tutorial_substep")

	# Step 3: Seer's Oracle Power Card -> pick suit -> completion
	bt.call("_handle_card_click_or_drop", 0, true)
	await _wait_frames(3)
	var btn_any := _find_suit_button(bt.suit_modal, "ZALUD", bt)
	if bt.suit_modal.visible and btn_any != null:
		btn_any.pressed.emit()
	var l2_s3 := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(l2_s3 and bt._tutorial_director.current_step_idx == 4, "Lesson 2 Step 3 Seer's Oracle resolves cleanly")
	bt.call("_advance_tutorial_substep")
	_check(completions.size() == 3 and str(completions[2]["id"]) == "TUT_2_POWER_SPECIALS" and int(completions[2]["gold"]) == 25, "Lesson 2 completes and awards +25g")

	# 6. Lesson 3 End-to-End (Eights Combo-Slam + Paired Aces KO without victory_summary_overlay hijack)
	bt.start_3d_battle(era, {}, true, {"tutorial_lesson_id": "TUT_3_COMBOS_SCORING"})
	await _wait_until(func(): return not bt.intro_animating and not bt.busy_animating, 5.0)
	_check(bt.combo_hud_grp.visible, "Lesson 3 shows Combo multiplier HUD")

	# Step 0: Stage both 8s and launch slam
	bt.call("_handle_card_click_or_drop", 0, true)
	bt.call("_handle_card_click_or_drop", 1, true)
	_check(bt.staged_card_indices.size() == 2 and bt.stack_action_bar.visible, "Lesson 3 allows staging both Eights and shows Slam button")
	bt.call("_launch_staged_stack")
	var l3_s0 := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(l3_s0 and bt._tutorial_director.current_step_idx == 1, "Lesson 3 Eights Combo-Slam finishes step cleanly")
	bt.call("_advance_tutorial_substep")

	# Step 1: Paired Aces KO (ai_hp == 2 -> 0)
	bt.call("_handle_card_click_or_drop", 0, true)
	bt.call("_handle_card_click_or_drop", 1, true)
	bt.call("_launch_staged_stack")
	var l3_s1 := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(l3_s1 and bt.ai_hp == 0 and (bt.victory_summary_overlay == null or not bt.victory_summary_overlay.visible), "Lesson 3 Paired Aces drops Rival HP to 0 without victory_summary_overlay hijacking tutorial")
	bt.call("_advance_tutorial_substep")
	_check(completions.size() == 4 and str(completions[3]["id"]) == "TUT_3_COMBOS_SCORING" and int(completions[3]["gold"]) == 25, "Lesson 3 completes and awards +25g")

	bt.queue_free()

	# 7. Lesson 4 Deck Builder 4-step guided flow & Skip unearned-reward guard
	var db := DeckBuilderPanel.new()
	root.add_child(db)
	var db_prof := Catalog.get_default_profile()
	var db_done := [0]
	db.tutorial_completed.connect(func() -> void: db_done[0] += 1)
	db.setup_builder(db_prof, "en")
	db.start_guided_lesson_4("en")
	await _wait_frames(2)
	db.call("_skip_interactive_tutorial")
	_check(db_done[0] == 0 and not TutorialDirector.is_lesson_completed(db_prof, "TUT_4_FIRST_DECK"), "Skipping Lesson 4 in Deck Builder does NOT grant completion or emit tutorial_completed")

	db.start_guided_lesson_4("en")
	db.call("_select_card_for_guide", "CERVEN_K", false, "card", true)
	_check(db._lesson4_dir.current_step_idx == 1, "Lesson 4 Step 0 advances on user card inspection")
	db.call("_apply_beginner_preset", DeckBuilderPanel.BEGINNER_PRESETS[0])
	_check(db._lesson4_dir.current_step_idx == 2, "Lesson 4 Step 1 advances on Beginner Build preset selection")
	db.call("_notify_lesson4_action", "power_equipped")
	_check(db._lesson4_dir.current_step_idx == 3, "Lesson 4 Step 2 advances on card/power customization")
	db.call("_notify_lesson4_action", "practice_duel")
	_check(db_done[0] == 1 and TutorialDirector.is_lesson_completed(db_prof, "TUT_4_FIRST_DECK"), "Lesson 4 Step 3 completes on Practice Duel launch & persists TUT_4_FIRST_DECK")
	db.queue_free()

	# 8. DownpourRoot Practice Duel clean loadout (no NILE_FLOOD_CYCLE, Theodoric seated, custom Power Card carried)
	var main_pack: PackedScene = load("res://scenes/main.tscn")
	var dr: Node = main_pack.instantiate()
	root.add_child(dr)
	await _wait_frames(3)
	dr.run_profile["custom_cards"] = ["SPEC_VAMPIRE"]
	dr.run_profile["card_editions"] = {"CERVEN_10": "MERCHANT"}
	dr.call("_launch_tutorial_lesson", "PRACTICE_DUEL", true)
	var pd_ready := await _wait_until(func(): return dr.battle_3d.visible and not dr.battle_3d.intro_animating and not dr.battle_3d.busy_animating, 8.0)
	_check(pd_ready, "Practice Duel launches cleanly from DownpourRoot")
	_check(dr.battle_3d.is_practice_duel and not dr.battle_3d.tutorial_mode, "Practice Duel marks is_practice_duel=true and tutorial_mode=false")
	_check(dr.battle_3d.active_boss_mod == "" and dr.battle_3d.target_score == 45, "Practice Duel has zero campaign boss modifier (no Nile Flood) and target_score=45")
	_check(str(dr.battle_3d.get("_opp_char_id")) == "theodoric", "Practice Duel seats Theodoric instead of Pharaoh")
	var has_custom_pw: bool = ("SPEC_VAMPIRE" in dr.battle_3d.run_custom_cards)
	_check(has_custom_pw, "Practice Duel carries player's equipped SPEC_VAMPIRE Power Card into battle")
	dr.queue_free()

	await _wait_frames(2)
	print("VERIFY_V0431_SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			print("  FAIL: " + f)
		quit(1)
	else:
		print("VERIFY_V0431_TUTORIAL_RECOVERY_ALL_PASSED")
		quit(0)
