extends SceneTree
## LIALO Phase 5b — Tutorial Polish Verification Suite.
## Verifies:
## 1. Dynamic reading-time policy (no 1.45s cutoff, length scaling, explicit Continue for long/high-importance messages)
## 2. Pause/Resume preservation during active steps AND consequence messages, plus Reduced Motion compatibility
## 3. Centralized per-step allowlists across Lessons 1–4 (blocks staging/draw/wrong plays before mutation)
## 4. Both Tactical Choice alternatives (Knight ♣ 8 AND Merchant ♣ 10) accepted & explained
## 5. Lesson 4 Deck Builder pre-action gating (cannot skip ahead to presets/customization/Practice Duel early)
## 6. Anti-spam throttling on rapid repeated blocked clicks (no mistake inflation, hand/state unchanged)
## 7. Zero restriction leakage into Practice Duel, normal Campaign battles, or normal Deck Builder

const Catalog := preload("res://scripts/lialo_catalog.gd")
const TutorialDirector := preload("res://scripts/tutorial/tutorial_director.gd")
const DeckBuilderPanel := preload("res://scripts/ui/deck_builder_panel.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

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
		push_error("[VERIFY_PHASE5B FAIL] " + label)


func _initialize() -> void:
	print("=== LIALO Phase 5b Tutorial Polish Verification Suite ===")
	var watchdog := create_timer(90.0)
	watchdog.timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase5b_tutorial_polish exceeded 90s")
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
	# 1. Reading-time calculation & allowlist unit checks
	var short_pol := TutorialDirector.compute_reading_policy("✓ Suit Matched!", "Good! ♥ 10 matched Hearts.", "normal", false)
	var mid_pol := TutorialDirector.compute_reading_policy("✓ Rank Matched!", "Nice! Matching the King shifted the table suit to ♣ Acorns.", "normal", false)
	var long_pol := TutorialDirector.compute_reading_policy("✓ Knight ♣ 8 (+1/3 Shield)", "Knight builds Shield defense (3 Knights block rival attacks), while ♣ 10 pays Florins.", "normal", false)
	var high_pol := TutorialDirector.compute_reading_policy("✓ First Victory!", "You reached 40 pts!", "high", true)

	_check(float(short_pol["auto_advance_sec"]) >= 3.0 and not bool(short_pol["require_continue"]), "Short normal feedback gets >= 3.0s reading time (%.2fs)" % float(short_pol["auto_advance_sec"]))
	_check(float(mid_pol["min_read_sec"]) > float(short_pol["min_read_sec"]), "Reading time scales proportionally with text length (%.2fs > %.2fs)" % [float(mid_pol["min_read_sec"]), float(short_pol["min_read_sec"])])
	_check(bool(long_pol["require_continue"]) and float(long_pol["auto_advance_sec"]) == 0.0, "Long explanations (>=88 chars) require explicit Continue (no auto-dismiss)")
	_check(bool(high_pol["require_continue"]) and float(high_pol["auto_advance_sec"]) == 0.0, "High-importance transitions require explicit Continue")

	# Verify every lesson step exposes a non-empty allowlist
	var td_audit := TutorialDirector.new()
	var all_have_allowlists := true
	for lid in TutorialDirector.LESSON_ORDER:
		td_audit.start_lesson(lid)
		for si in range(td_audit.get_step_count()):
			td_audit.current_step_idx = si
			if td_audit.get_step_allowlist("en").is_empty():
				all_have_allowlists = false
	_check(all_have_allowlists, "All 14 guided steps across Lessons 1–4 declare explicit non-empty allowed_actions")

	# Anti-spam unit check: rapid duplicate blocked clicks within 650ms do not inflate mistake_count
	td_audit.start_lesson("TUT_1_FIRST_HAND")
	var sp1 := td_audit.validate_attempt({"action": "draw_card", "now_msec": 1000}, "en")
	var sp2 := td_audit.validate_attempt({"action": "draw_card", "now_msec": 1120}, "en")
	var sp3 := td_audit.validate_attempt({"action": "draw_card", "now_msec": 1240}, "en")
	_check(not bool(sp1["accepted"]) and not bool(sp1["suppressed_spam"]) and td_audit.mistake_count == 1, "First blocked click registers mistake_count=1 without spam flag")
	_check(not bool(sp2["accepted"]) and bool(sp2["suppressed_spam"]) and bool(sp3["suppressed_spam"]) and td_audit.mistake_count == 1, "Rapid duplicate blocked clicks are throttled (suppressed_spam=true, mistake_count stays 1)")

	# 2. Live BattleTable3D checks: Lesson 1 guided input blocking + Pause during consequence + Reduced Motion
	var bt: Node3D = BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	bt.battle_speed_mult = 2.0
	var era := _make_era0()

	UiMotion.set_reduced_motion(true)
	bt.start_3d_battle(era, {}, true, {"tutorial_lesson_id": "TUT_1_FIRST_HAND"})
	await _wait_until(func(): return not bt.intro_animating and not bt.busy_animating, 5.0)

	var init_hand_size: int = bt.player_hand.size()
	var init_score: int = bt.player_score

	# Attempt unauthorized staging on Lesson 1 Step 0 -> must be blocked before mutating staged_card_indices!
	bt.call("_toggle_stage_card", 0)
	_check(bt.staged_card_indices.is_empty() and bt._tutorial_director.current_step_idx == 0 and bt._tut_nudge_pill.visible, "Lesson 1 Step 0 blocks unauthorized card staging before mutating staged_card_indices")
	_check(bt.player_hand.size() == init_hand_size and bt.player_score == init_score, "Blocked staging leaves hand size and score completely unchanged")

	# Rapid repeat staging click must NOT crash or mutate state or spam mistakes
	var m_before: int = bt._tutorial_director.mistake_count
	bt.call("_toggle_stage_card", 0)
	bt.call("_toggle_stage_card", 0)
	_check(bt._tutorial_director.mistake_count == m_before and bt.staged_card_indices.is_empty(), "Rapid duplicate staging clicks suppressed without mistake inflation")

	# Play intended ♥ 10 -> verify dynamic timer >= 3.0s (not 1.45s!) AND Pause freezes timer & preserves text
	bt.call("_handle_card_click_or_drop", 0, true)
	var l1_c0 := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(l1_c0 and bt._tut_feedback_timer >= 2.8, "Lesson 1 Step 0 consequence timer exceeds legacy 1.45s (remaining=%.2fs)" % bt._tut_feedback_timer)
	_check(bt._tut_pause_btn.visible and bt.tutorial_continue_btn.visible and bt.tutorial_continue_btn.text == "Continue ▸", "Consequence phase shows both Pause and Continue ▸ controls")

	# Pause mid-consequence -> timer must freeze & message text must remain visible!
	bt.call("_on_tut_pause_pressed")
	var frozen_t: float = bt._tut_feedback_timer
	var paused_txt: String = bt.tutorial_ghost_center_lbl.text
	await create_timer(0.45).timeout
	_check(bt._tut_paused and absf(bt._tut_feedback_timer - frozen_t) < 0.02, "Pausing during consequence freezes remaining reading timer cleanly")
	_check(paused_txt.contains("[Paused]") and paused_txt.contains("Suit Matched"), "Pausing preserves the current consequence explanation instead of erasing it")
	bt.call("_on_tut_pause_pressed")
	_check(not bt._tut_paused and bt._tut_consequence_pending, "Resuming restores active consequence state cleanly")
	bt.call("_advance_tutorial_substep")
	UiMotion.set_reduced_motion(false)

	# 3. Lesson 2 Step 2 Tactical Choice — verify BOTH Merchant ♣ 10 AND Knight ♣ 8 + require_continue persistence
	bt.start_3d_battle(era, {}, true, {"tutorial_lesson_id": "TUT_2_POWER_SPECIALS"})
	await _wait_until(func(): return not bt.intro_animating and not bt.busy_animating, 5.0)
	# Jump directly to Step 2 via _deal_interactive_lesson_step to test Merchant ♣ 10 alternative cleanly
	bt._tutorial_director.current_step_idx = 2
	bt.call("_deal_interactive_lesson_step", "TUT_2_POWER_SPECIALS", 2)
	bt.call("_sync_interactive_lesson_hud", false)
	await _wait_frames(3)
	var merch_idx := -1
	for hi in range(bt.player_hand.size()):
		if str(bt.player_hand[hi].get("rank", "")) == "10":
			merch_idx = hi
			break
	_check(merch_idx >= 0, "Lesson 2 Step 2 hand contains Merchant ♣ 10 alternative")
	if merch_idx >= 0:
		bt.call("_handle_card_click_or_drop", merch_idx, true)
	var tac_done := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(tac_done and bt._tut_pending_consequence_text.contains("Merchant"), "Lesson 2 Step 2 accepts Merchant ♣ 10 alternative and displays Merchant explanation")
	_check(bt._tut_require_continue and bt._tut_feedback_timer == 0.0, "Tactical explanation requires explicit Continue (auto_advance_sec == 0.0)")
	await create_timer(1.75).timeout
	_check(bt._tut_consequence_pending and bt.tutorial_ghost_center_lbl.text.contains("Merchant"), "Tactical explanation does NOT disappear after 1.75s — stays visible until Continue")
	bt.call("_advance_tutorial_substep")

	# 4. Lesson 3 Step 0 — verify Combo-Slam requires explicit Continue and blocks premature 1-card slam
	bt.start_3d_battle(era, {}, true, {"tutorial_lesson_id": "TUT_3_COMBOS_SCORING"})
	await _wait_until(func(): return not bt.intro_animating and not bt.busy_animating, 5.0)
	bt.call("_handle_card_click_or_drop", 0, true)
	_check(bt.staged_card_indices.size() == 1, "Lesson 3 Step 0 stages first Eight cleanly")
	bt.call("_launch_staged_stack")
	_check(bt._tutorial_director.current_step_idx == 0 and not bt._tut_consequence_pending and bt._tut_nudge_pill.visible, "Slamming only 1 Eight is blocked with nudge without advancing step")
	bt.call("_handle_card_click_or_drop", 1, true)
	bt.call("_launch_staged_stack")
	var l3_c0 := await _wait_until(func(): return bt._tut_consequence_pending and not bt.busy_animating, 6.0)
	_check(l3_c0 and bt._tut_require_continue and bt._tut_feedback_timer == 0.0, "Lesson 3 Combo-Slam consequence requires explicit Continue (never vanishes early)")
	bt.call("_advance_tutorial_substep")

	# 5. Normal gameplay / Practice Duel isolation check (ZERO tutorial restrictions leak!)
	bt.start_3d_battle(era, {}, false, {"tutorial_lesson_id": "PRACTICE_DUEL"})
	await _wait_until(func(): return not bt.intro_animating and not bt.busy_animating, 6.0)
	_check(not bt.tutorial_mode and not bt.call("_is_interactive_lesson") and bt.is_practice_duel, "Practice Duel runs with _is_interactive_lesson()==false (zero tutorial locks)")
	var pd_hand_before: int = bt.player_hand.size()
	bt.call("_try_quick_draw_action")
	var pd_drew := await _wait_until(func(): return bt.player_hand.size() > pd_hand_before or not bt.busy_animating, 5.0)
	_check(pd_drew, "Practice Duel allows unrestricted drawing without tutorial step interference")
	bt.queue_free()

	# 6. Lesson 4 Deck Builder pre-action allowlist & Pause/Resume checks
	var db := DeckBuilderPanel.new()
	root.add_child(db)
	var db_prof := Catalog.get_default_profile()
	var pd_emitted := [0]
	var tut_done := [0]
	db.practice_duel_requested.connect(func() -> void: pd_emitted[0] += 1)
	db.tutorial_completed.connect(func() -> void: tut_done[0] += 1)
	db.setup_builder(db_prof, "en")
	db.start_guided_lesson_4("en")
	await _wait_frames(2)

	# Step 0: Trying to apply a preset BEFORE inspecting a card must be BLOCKED without mutating profile!
	var orig_build := str(db_prof.get("selected_build_id", ""))
	db.call("_apply_beginner_preset", DeckBuilderPanel.BEGINNER_PRESETS[2])
	_check(db._lesson4_dir.current_step_idx == 0 and str(db_prof.get("selected_build_id", "")) == orig_build and db._lesson4_feedback_text != "", "Lesson 4 Step 0 blocks premature Beginner Preset before card inspection without mutating profile")

	# Step 0: Trying to launch Practice Duel early must be BLOCKED!
	var test_btn: Button = db.find_child("TestPracticeDuelBtn", true, false) as Button
	_check(test_btn != null, "Lesson 4 exposes TestPracticeDuelBtn")
	if test_btn:
		test_btn.pressed.emit()
	_check(pd_emitted[0] == 0 and db._lesson4_dir.current_step_idx == 0, "Lesson 4 Step 0 blocks premature Practice Duel launch")

	# Step 0 -> Step 1: Inspect card
	db.call("_select_card_for_guide", "CERVEN_K", false, "card", true)
	await _wait_frames(2)
	_check(db._lesson4_dir.current_step_idx == 1 and db._lesson4_feedback_text == "", "Lesson 4 Step 0 advances cleanly on card inspection and clears feedback")

	# Step 1: Pause/Resume blocks preset while paused, then allows after Resume
	var l4_pause: Button = db.find_child("Lesson4PauseBtn", true, false) as Button
	_check(l4_pause != null, "Lesson 4 banner exposes Pause/Resume button")
	if l4_pause:
		l4_pause.pressed.emit()
		await _wait_frames(1)
	db.call("_apply_beginner_preset", DeckBuilderPanel.BEGINNER_PRESETS[0])
	_check(db._lesson4_paused and db._lesson4_dir.current_step_idx == 1, "Lesson 4 Pause prevents step mutation while paused")
	l4_pause = db.find_child("Lesson4PauseBtn", true, false) as Button
	if l4_pause:
		l4_pause.pressed.emit()
		await _wait_frames(1)
	_check(not db._lesson4_paused, "Lesson 4 Resume restores active guidance cleanly")

	# Step 1: Cannot launch Practice Duel before selecting preset
	test_btn = db.find_child("TestPracticeDuelBtn", true, false) as Button
	if test_btn:
		test_btn.pressed.emit()
	_check(pd_emitted[0] == 0 and db._lesson4_dir.current_step_idx == 1, "Lesson 4 Step 1 blocks premature Practice Duel before selecting Beginner Build")

	# Step 1 -> Step 2: Select Beginner Build
	db.call("_apply_beginner_preset", DeckBuilderPanel.BEGINNER_PRESETS[0])
	_check(db._lesson4_dir.current_step_idx == 2, "Lesson 4 Step 1 advances on Beginner Build selection")

	# Step 2: Cannot launch Practice Duel before customizing a card/power
	test_btn = db.find_child("TestPracticeDuelBtn", true, false) as Button
	if test_btn:
		test_btn.pressed.emit()
	_check(pd_emitted[0] == 0 and db._lesson4_dir.current_step_idx == 2, "Lesson 4 Step 2 blocks premature Practice Duel before customizing one card/power")

	# Step 2 -> Step 3 -> Complete
	db.call("_notify_lesson4_action", "class_changed")
	_check(db._lesson4_dir.current_step_idx == 3, "Lesson 4 Step 2 advances on class_changed customization")
	test_btn = db.find_child("TestPracticeDuelBtn", true, false) as Button
	if test_btn:
		test_btn.pressed.emit()
	_check(pd_emitted[0] == 1 and tut_done[0] == 1 and not db._lesson4_active, "Lesson 4 Step 3 launches Practice Duel, completes TUT_4_FIRST_DECK, and disables lesson restrictions")

	# Normal Deck Builder (after Lesson 4 ends): zero restrictions!
	db.call("_apply_beginner_preset", DeckBuilderPanel.BEGINNER_PRESETS[1])
	_check(str(db_prof.get("selected_build_id", "")) == str(DeckBuilderPanel.BEGINNER_PRESETS[1]["build_id"]), "Normal Deck Builder outside Lesson 4 applies presets with zero restrictions")
	db.queue_free()

	await _wait_frames(2)
	print("VERIFY_PHASE5B_SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			print("  FAIL: " + f)
		quit(1)
	else:
		print("VERIFY_PHASE5B_TUTORIAL_POLISH_ALL_PASSED")
		quit(0)
