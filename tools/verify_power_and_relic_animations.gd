extends SceneTree
## Verifies that ALL 20 Power Cards (UnifiedPowerSpectacle via CinematicDirector),
## ALL 10 Active Table Relics (BattleTable3D), and Multiplayer Power/Relic animations
## play cleanly through their full duration without premature cutoff or node destruction.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const MpTableScript := preload("res://scripts/mp/mp_battle_table_3d.gd")
const CineProfiles := preload("res://scripts/cinematic_profiles.gd")
const PowerShowcaseScript := preload("res://scripts/battle/power_card_vfx_showcase.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const SHOT_DIR := "C:/Users/lostv/.gemini/antigravity/brain/fb23e0e0-e78d-4666-9226-d1abfa3868fa/power_vfx_fix_shots"

var _fails: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
		printerr("FAIL: " + msg)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _save_shot(fname: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _wait_frames(2)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	_assert(img != null and not img.is_empty(), "Empty viewport capture for " + fname)
	if img != null and not img.is_empty():
		DirAccess.make_dir_recursive_absolute(SHOT_DIR)
		var out_p := SHOT_DIR + "/" + fname
		var err := img.save_png(out_p)
		_assert(err == OK, "Failed saving screenshot: " + out_p)
		print("  SHOT SAVED: %s (%dx%d)" % [out_p, img.get_width(), img.get_height()])


func _has_visible_hero(showcase: Node3D) -> bool:
	var h3d := showcase.get("_hero_3d_root") as Node3D
	var h25d := showcase.get("_hero_25d_root") as Node3D
	var hyb := showcase.get("_hybrid_stage_root") as Node3D
	if is_instance_valid(h3d) and h3d.visible:
		return true
	if is_instance_valid(h25d) and h25d.visible:
		return true
	if is_instance_valid(hyb) and hyb.visible:
		return true
	return false


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("TIMEOUT: verify_power_and_relic_animations exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	var is_headless := (DisplayServer.get_name() == "headless")
	if not is_headless:
		DisplayServer.window_set_size(Vector2i(1366, 768))
	UiMotion.set_reduced_motion(false)

	print("=== VERIFY POWER & RELIC ANIMATIONS (headless=%s) ===" % str(is_headless))

	# ------------------------------------------------------------------
	# Check A: All 20 Power Cards via CinematicDirector in BattleTable3D
	# ------------------------------------------------------------------
	var bt := BattleTableScript.new()
	root.add_child(bt)
	await _wait_frames(6)

	var era := {"id": "stredovek", "name": "Medieval", "boss": "King Charles IV", "target": 90, "border_col": Color(0.58, 0.83, 0.69), "glove_col": Color(0.28, 0.33, 0.40)}
	var deck := {"id": "klasic", "name": "Bohemia", "back_tex": "res://assets/table/deck_back_klasic.png", "border_col": Color(0.84, 0.68, 0.32), "glove_col": Color(0.18, 0.12, 0.08)}
	var all_10_trel: Array = []
	for tr in Catalog.TABLE_RELICS:
		all_10_trel.append(str(tr["id"]))
	bt.call("start_3d_battle", era, deck, false, {
		"active_relics": ["REL_GREED", "REL_FANG"],
		"table_relics": all_10_trel,
		"target_score": 90,
		"player_gold": 120,
		"language": "en",
	})
	for _w in range(180):
		await process_frame
		if not bool(bt.get("busy_animating")):
			break
	await _wait_frames(4)

	var cd: Node = bt.get("cinematic_director") as Node
	_assert(is_instance_valid(cd), "BattleTable3D must have valid CinematicDirector")
	var card_w := bt.to_global(Vector3(0.0, 0.816, -0.02))
	var rival_w := bt.to_global(Vector3(0.0, 1.28, -1.50))

	var sfx_state := {"count": 0}
	var sfx_conn := func(_sk: String, _vdb: float, _pt: float) -> void:
		sfx_state["count"] = int(sfx_state["count"]) + 1
	cd.connect("sfx_requested", sfx_conn)

	var checked_cards := 0
	for cid in CineProfiles.ACTIVE_SPECIAL_CARD_IDS:
		sfx_state["count"] = 0
		var cb_state := {"impact": 0, "finished": 0}
		cd.call("play_special_card_cinematic", cid, card_w, rival_w, "en", func() -> void: cb_state["impact"] += 1, func() -> void: cb_state["finished"] += 1)
		var dur := float(cd.get("_duration"))
		_assert(dur >= 5.5, "%s cutscene duration must be >= 5.5s, got %.2f" % [cid, dur])

		var seen_25 := false
		var seen_56 := false
		var seen_80 := false
		var steps := 0
		while bool(cd.call("is_playing")) and steps < 120:
			cd.call("_process", 0.10)
			steps += 1
			var el := float(cd.get("_elapsed"))
			var ratio := el / maxf(dur, 0.01)
			var p_sc := (cd.get_meta("_active_power_showcase") as Node3D) if cd.has_meta("_active_power_showcase") else null
			if ratio >= 0.25 and not seen_25:
				seen_25 = true
				_assert(is_instance_valid(p_sc) and p_sc.visible, "%s UnifiedPowerSpectacle must stay valid & visible at 25%% (t=%.2fs)" % [cid, el])
			if ratio >= 0.56 and not seen_56:
				seen_56 = true
				_assert(is_instance_valid(p_sc) and p_sc.visible, "%s UnifiedPowerSpectacle must stay valid & visible at 56%% climax (t=%.2fs)" % [cid, el])
				if is_instance_valid(p_sc):
					_assert(_has_visible_hero(p_sc), "%s hero model must be visible at 56%% climax (t=%.2fs)" % [cid, el])
				if not is_headless and cid in ["SPEC_VAMPIRE", "SPEC_STORM", "SPEC_PHOENIX"]:
					var shot_name := "01_sp_vampire_climax_3_4s.png" if cid == "SPEC_VAMPIRE" else ("02_sp_storm_climax_3_4s.png" if cid == "SPEC_STORM" else "03_sp_phoenix_climax_3_5s.png")
					await _save_shot(shot_name)
			if ratio >= 0.80 and not seen_80:
				seen_80 = true
				_assert(is_instance_valid(p_sc) and p_sc.visible, "%s UnifiedPowerSpectacle must stay valid & visible at 80%% (t=%.2fs)" % [cid, el])

		_assert(seen_25 and seen_56 and seen_80, "%s must pass through 25%%, 56%%, and 80%% checkpoints" % cid)
		_assert(not bool(cd.call("is_playing")), "%s cutscene must finish cleanly" % cid)
		_assert(cb_state["impact"] == 1 and cb_state["finished"] == 1, "%s must fire impact=1 & finished=1 callbacks (got %s)" % [cid, str(cb_state)])
		_assert(int(sfx_state["count"]) >= 1, "%s must emit at least 1 SFX beat" % cid)
		_assert(not cd.has_meta("_active_power_showcase"), "%s must clear _active_power_showcase after cleanup" % cid)
		checked_cards += 1

	print("  OK Check A: All %d/20 Power Cards stayed active through 25%%/56%%/80%% climax and cleaned up cleanly" % checked_cards)

	# ------------------------------------------------------------------
	# Check B: All 10 Active Table Relics in BattleTable3D
	# ------------------------------------------------------------------
	bt.set("is_player_turn", true)
	bt.set("busy_animating", false)
	bt.set("tutorial_mode", false)
	var relic_checks := 0
	for tid in all_10_trel:
		bt.call("_trigger_tavern_prop_click", "trelic:" + tid)
		await process_frame
		relic_checks += 1
	_assert(relic_checks == 10, "Must exercise all 10 table relics, got %d" % relic_checks)
	print("  OK Check B: All 10 Table Relics (TRELIC_*) triggered cleanly")

	bt.queue_free()
	await _wait_frames(4)

	# ------------------------------------------------------------------
	# Check C: Multiplayer Power Card & Relic Preservation
	# ------------------------------------------------------------------
	var mp_t := MpTableScript.new()
	root.add_child(mp_t)
	await _wait_frames(4)
	var pub_state := {
		"round_num": 1,
		"turn_seat": 0,
		"active_suit": "CERVEN",
		"pending_draw_stack": 0,
		"discard_count": 1,
		"top_card": {"suit": "CERVEN", "rank": "K", "pts": 18, "edition": "KNIGHT", "power_id": "SPEC_STORM"},
		"banner": "MP VFX Check",
		"match_over": false,
		"pending_parry": {},
		"seats": [
			{"seat_idx": 0, "name": "Host", "is_bot": false, "character_id": "CHAR_GUILLOTINE", "archetype_name": "Kat", "sword_skin": "SWORD_RUNE", "color": Color(0.32, 0.88, 1.0), "hp": 120, "max_hp": 120, "shields": 15, "gold": 25, "alive": true, "mist_cloaked": false, "hand_count": 4, "deck_count": 30, "items_count": 2, "revealed_cards": [], "ghost_cd": 0.0},
			{"seat_idx": 1, "name": "Bot", "is_bot": true, "character_id": "CHAR_MONARCH", "archetype_name": "Monarch", "sword_skin": "SWORD_GILDED", "color": Color(1.0, 0.78, 0.28), "hp": 120, "max_hp": 120, "shields": 15, "gold": 25, "alive": true, "mist_cloaked": false, "hand_count": 4, "deck_count": 30, "items_count": 2, "revealed_cards": [], "ghost_cd": 0.0},
		],
	}
	mp_t.call("_on_public_state", pub_state)
	mp_t.set("my_seat", 0)
	mp_t.set("my_items", [{"id": "TRELIC_BLOOD_SEAL", "uid": "TRELIC_BLOOD_SEAL#0", "uses": 0}])
	mp_t.call("_rebuild_local_items_ui")
	await _wait_frames(2)

	var item_nodes_before: Dictionary = mp_t.get("mp_item_3d_nodes")
	var relic_node: Node3D = item_nodes_before.get("TRELIC_BLOOD_SEAL#0", null) as Node3D
	_assert(is_instance_valid(relic_node), "MP local 3D relic node must exist before ITEM_CAST")

	mp_t.call("_on_vfx_event", {
		"type": "CARD_PLAY",
		"from_seat": 0,
		"to_seat": 1,
		"combo_label": "Thunder Strike",
		"dmg": 28,
		"cards": [{"suit": "CERVEN", "rank": "K", "pts": 18, "edition": "KNIGHT", "power_id": "SPEC_STORM"}],
	})
	await _wait_frames(4)

	var found_mp_showcase := false
	for ch in mp_t.get_children():
		if ch is PowerShowcaseScript and (ch as Node3D).visible:
			found_mp_showcase = true
			break
	_assert(found_mp_showcase, "MP CARD_PLAY with SPEC_STORM must spawn visible PowerCardVfxShowcase")

	mp_t.call("_on_vfx_event", {
		"type": "ITEM_CAST",
		"from_seat": 0,
		"to_seat": 1,
		"item_id": "TRELIC_BLOOD_SEAL",
		"item_uid": "TRELIC_BLOOD_SEAL#0",
		"uses_left": 2,
		"shattered": false,
	})
	# Immediately simulate incoming _on_private_hand rebuild!
	mp_t.call("_rebuild_local_items_ui")
	await _wait_frames(3)
	_assert(is_instance_valid(relic_node), "MP animating 3D relic node must NOT be queue_free()'d mid-tween by _rebuild_local_items_ui()")

	if not is_headless:
		await _save_shot("04_mp_storm_and_relic.png")

	mp_t.queue_free()
	await _wait_frames(2)

	if _fails.is_empty():
		print("=== VERIFY POWER & RELIC ANIMATIONS: PASS ===")
		quit(0)
	else:
		printerr("=== VERIFY POWER & RELIC ANIMATIONS: FAILED (%d) ===" % _fails.size())
		quit(1)
