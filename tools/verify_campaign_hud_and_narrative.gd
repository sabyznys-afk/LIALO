extends SceneTree
## Headless verifier for Phases 6 & 7:
## - CampaignHudCommon (1366x768, 1920x1080, Large Text, zero Rect2 collisions, point_over_hud, signals)
## - CampaignNarrativeDirector (5 era arcs, 50 encounter whispers EN/CS, codex sync, comic chapter pilot)

const CampaignHudCommon := preload("res://scripts/ui/campaign_hud_common.gd")
const CampaignNarrativeDirector := preload("res://scripts/campaign/campaign_narrative_director.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")

var _failures: Array[String] = []
var _completed_narrative: bool = false
var _completed_hud: bool = false


func _fail(msg: String) -> void:
	_failures.append(msg)
	printerr("[FAIL] ", msg)


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("[TIMEOUT] verify_campaign_hud_and_narrative exceeded 60s")
		quit(124)
	)
	call_deferred("_run_all")


func _run_all() -> void:
	_verify_narrative_director()
	await _verify_hud_common()

	_assert_true(_completed_narrative, "_verify_narrative_director did not complete")
	_assert_true(_completed_hud, "_verify_hud_common did not complete")

	if _failures.is_empty():
		print("[PASS] verify_campaign_hud_and_narrative: ALL CHECKS PASSED")
		quit(0)
	else:
		printerr("[FAIL] verify_campaign_hud_and_narrative: %d failures" % _failures.size())
		quit(1)


func _verify_narrative_director() -> void:
	var all_beats := CampaignNarrativeDirector.get_all_era_arc_beats("en")
	_assert_true(all_beats.size() == 6, "Expected 6 arc beats (5 eras + act_vi), got %d" % all_beats.size())

	for eid in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		var b_en := CampaignNarrativeDirector.get_era_arc_beat(eid, "en")
		var b_cs := CampaignNarrativeDirector.get_era_arc_beat(eid, "cs")
		_assert_true(not String(b_en.get("ouroboros_thread", "")).is_empty(), "Missing EN arc thread for %s" % eid)
		_assert_true(not String(b_cs.get("ouroboros_thread", "")).is_empty(), "Missing CS arc thread for %s" % eid)
		_assert_true(not String(b_en.get("date", "")).is_empty(), "Missing date for %s" % eid)

	var all_enc := CampaignEncounterAtlas.get_all_encounters()
	_assert_true(all_enc.size() == 50, "Expected 50 encounters in CampaignEncounterAtlas, got %d" % all_enc.size())
	for enc in all_enc:
		var era_id := String(enc.get("era_id", ""))
		var enc_id := String(enc.get("id", ""))
		var w_en := CampaignNarrativeDirector.get_encounter_whisper(era_id, enc_id, "en")
		var w_cs := CampaignNarrativeDirector.get_encounter_whisper(era_id, enc_id, "cs")
		_assert_true(not w_en.is_empty(), "Empty EN whisper for %s" % enc_id)
		_assert_true(not w_cs.is_empty(), "Empty CS whisper for %s" % enc_id)

	var mock_prof := {
		"current_era": "rim",
		"era_cleared": {"antika": true, "rim": false},
		"unlocked_lore": ["LORE_01", "LORE_02", "LORE_03", "LORE_04"],
	}
	var sync_res := CampaignNarrativeDirector.sync_codex_discoveries(mock_prof)
	_assert_true(int(sync_res.get("seal_count", -1)) == 1, "Expected 1 discovered seal, got %s" % str(sync_res.get("seal_count")))
	_assert_true(int(sync_res.get("unlocked_lore_count", -1)) == 4, "Expected 4 unlocked lore, got %s" % str(sync_res.get("unlocked_lore_count")))
	_assert_true(sync_res.has("act_vi_ready") and not bool(sync_res.get("act_vi_ready", true)), "Expected act_vi_ready == false for 4 lore")

	var pilot_intro := CampaignNarrativeDirector.get_redesigned_chapter_pilot("antika_intro", "en")
	_assert_true(String(pilot_intro.get("linked_story_scene_id", "")) == "COMIC_ERA1_INTRO", "antika_intro should link to COMIC_ERA1_INTRO")
	var fh: Dictionary = pilot_intro.get("folio_header", {})
	_assert_true(not String(fh.get("era_badge", "")).is_empty(), "antika_intro missing folio_header.era_badge")
	_assert_true(not String(fh.get("chronicle_date", "")).is_empty(), "antika_intro missing folio_header.chronicle_date")
	_assert_true(not String(fh.get("seal_status", "")).is_empty(), "antika_intro missing folio_header.seal_status")
	_assert_true(not String(pilot_intro.get("env_tie_in", "")).is_empty(), "antika_intro missing env_tie_in")
	var pacing: Dictionary = pilot_intro.get("pacing", {})
	_assert_true(float(pacing.get("panel_cadence_sec", 0.0)) > 0.0, "antika_intro missing pacing.panel_cadence_sec")

	var pilot_trans := CampaignNarrativeDirector.get_redesigned_chapter_pilot("act_1_transition", "cs")
	_assert_true(String(pilot_trans.get("linked_story_scene_id", "")) == "COMIC_ERA1_WIN", "act_1_transition should link to COMIC_ERA1_WIN")
	_completed_narrative = true


func _verify_hud_common() -> void:
	var host := Control.new()
	host.size = Vector2(1366, 768)
	root.add_child(host)

	var hud := CampaignHudCommon.new()
	host.add_child(hud)
	_assert_true(hud.mouse_filter == Control.MOUSE_FILTER_IGNORE, "CampaignHudCommon root mouse_filter must be MOUSE_FILTER_IGNORE")

	var mock_prof := {
		"gold": 240,
		"ascension": 0,
		"difficulty": "traveler",
		"era_cleared": {"antika": false},
		"era_encounter_idx": {"antika": 1},
		"completed_encounters": {"antika": [0]},
		"completed_side_missions": [],
	}
	hud.configure_region("rim", mock_prof, "en")
	var enc0 := CampaignEncounterAtlas.get_encounter("rim", 0)
	hud.update_encounter_card(enc0, true, true, CampaignNarrativeDirector.get_encounter_whisper("rim", String(enc0.get("id", "")), "en"))
	hud.set_deck_synergy_summary("20 Cards • 1 Relic • Solar Flow")
	hud.set_zoom_percent(115)

	# Test 1366x768 normal, 1366x768 Large Text, and 1920x1080 Large Text
	for cfg in [
		{"size": Vector2(1366, 768), "large": false, "label": "1366x768_normal"},
		{"size": Vector2(1366, 768), "large": true, "label": "1366x768_large"},
		{"size": Vector2(1920, 1080), "large": true, "label": "1920x1080_large"},
	]:
		host.size = cfg["size"]
		hud.set_large_text_mode(bool(cfg["large"]))
		await process_frame
		await process_frame
		_check_no_overlaps(hud, String(cfg["label"]), false)

		# Also test with Contracts Drawer open
		hud._toggle_contracts_drawer()
		await process_frame
		_check_no_overlaps(hud, String(cfg["label"]) + "_drawer_open", true)
		hud._toggle_contracts_drawer()
		await process_frame

	# Verify point_over_hud
	host.size = Vector2(1366, 768)
	await process_frame
	var rects := hud.get_hud_rects()
	var top_rect: Rect2 = rects["top_bar"]
	var enc_rect: Rect2 = rects["encounter_card"]
	var comp_rect: Rect2 = rects["compass"]
	_assert_true(hud.point_over_hud(top_rect.get_center()), "point_over_hud should be true over top_bar")
	_assert_true(hud.point_over_hud(enc_rect.get_center()), "point_over_hud should be true over encounter_card")
	_assert_true(hud.point_over_hud(comp_rect.get_center()), "point_over_hud should be true over compass")
	_assert_true(not hud.point_over_hud(Vector2(683, 384)), "point_over_hud should be false in open map center")

	# Verify signals
	var sig_counts := {
		"back": 0, "deck": 0, "shop": 0, "codex": 0, "event": 0,
		"zoom": 0, "reset": 0, "enc": 0, "story": 0,
	}
	hud.back_to_globe_requested.connect(func() -> void: sig_counts["back"] += 1)
	hud.deck_requested.connect(func() -> void: sig_counts["deck"] += 1)
	hud.shop_requested.connect(func() -> void: sig_counts["shop"] += 1)
	hud.codex_requested.connect(func() -> void: sig_counts["codex"] += 1)
	hud.tavern_event_requested.connect(func(_e: String) -> void: sig_counts["event"] += 1)
	hud.zoom_step_requested.connect(func(_s: float) -> void: sig_counts["zoom"] += 1)
	hud.camera_reset_requested.connect(func() -> void: sig_counts["reset"] += 1)
	hud.encounter_requested.connect(func(_e: String, _i: int) -> void: sig_counts["enc"] += 1)
	hud.story_replay_requested.connect(func(_e: String, _i: int) -> void: sig_counts["story"] += 1)

	hud._back_btn.pressed.emit()
	hud._deck_btn.pressed.emit()
	hud._shop_btn.pressed.emit()
	hud._codex_btn.pressed.emit()
	hud._event_btn.pressed.emit()
	hud._zoom_in_btn.pressed.emit()
	hud._compass_btn.pressed.emit()
	hud._enter_btn.pressed.emit()
	hud._story_btn.pressed.emit()

	for k in sig_counts.keys():
		_assert_true(int(sig_counts[k]) == 1, "Signal '%s' did not emit exactly once (got %d)" % [k, int(sig_counts[k])])

	# Verify Egypt ("antika") minimalist HUD invariants (no compass, no right card, no shop/contracts/event/codex)
	hud.configure_region("antika", mock_prof, "en")
	await process_frame
	_assert_true(hud._back_btn.visible and hud._deck_btn.visible and hud._title_lbl.visible, "Egypt HUD keeps Back, Title, and Deck visible")
	_assert_true(hud._title_lbl.text == "Ancient Egypt", "Egypt HUD displays clean 'Ancient Egypt' title (got '%s')" % hud._title_lbl.text)
	_assert_true(not hud._compass_btn.visible, "Egypt HUD hides compass")
	_assert_true(not hud._encounter_card.visible, "Egypt HUD hides permanent right-side encounter card")
	for hidden_w in [hud._shop_btn, hud._contracts_btn, hud._event_btn, hud._codex_btn, hud._gp_pill, hud._synergy_pill]:
		_assert_true(not hidden_w.visible, "Egypt HUD hides extra top bar control: %s" % hidden_w.name)
	_assert_true(hud._zoom_dock.visible, "Egypt HUD keeps bottom-left zoom controls visible")
	var enc_eg := CampaignEncounterAtlas.get_encounter("antika", 0)
	hud.show_contextual_encounter(enc_eg, true, false, "Nile test")
	await process_frame
	_assert_true(hud.is_contextual_encounter_open(), "Egypt contextual encounter intro opens on demand")
	hud.hide_contextual_encounter()
	_assert_true(not hud.is_contextual_encounter_open(), "Egypt contextual encounter intro closes cleanly")

	host.queue_free()
	_completed_hud = true


func _check_no_overlaps(hud: CampaignHudCommon, tag: String, check_drawer: bool) -> void:
	var rects := hud.get_hud_rects()
	var keys := ["top_bar", "compass", "zoom_dock", "encounter_card"]
	if check_drawer:
		keys.append("contracts_drawer")
	for i in range(keys.size()):
		var ka: String = keys[i]
		var ra: Rect2 = rects[ka]
		_assert_true(ra.size.x > 10.0 and ra.size.y > 10.0, "%s: rect %s has invalid size %s" % [tag, ka, str(ra)])
		for j in range(i + 1, keys.size()):
			var kb: String = keys[j]
			var rb: Rect2 = rects[kb]
			_assert_true(not ra.intersects(rb), "%s: %s (%s) intersects %s (%s)" % [tag, ka, str(ra), kb, str(rb)])
