extends SceneTree

const OUT_DIR := "res://screenshots/engine_30_qa"

var _battle_3d_script = load("res://scripts/battle_table_3d.gd")
var _deck_builder_script = load("res://scripts/ui/deck_builder_panel.gd")
var _regional_map_script = load("res://scripts/ui/regional_map_25d.gd")
var _inspector_script = load("res://scripts/battle/battle_inspector_overlay.gd")
var _rewards_script = load("res://scripts/campaign/campaign_rewards_modal.gd")
var _catalog_script = load("res://scripts/lialo_catalog.gd")


func _initialize() -> void:
	call_deferred("_run_visuals")


func _snap(file_name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for _i in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + "/" + file_name)
		img.save_png(abs_path)
		print("SAVED: " + abs_path)


func _run_visuals() -> void:
	root.size = Vector2i(1440, 810)

	# 1. Power Cards with BIG 3D Class Medallion + Bankai Seal + Infusion Rune Badge
	var env_root := Node3D.new()
	root.add_child(env_root)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.042, 0.034)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.72, 0.64)
	env.ambient_light_energy = 1.18
	we.environment = env
	env_root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 26.0, 0.0)
	sun.light_energy = 1.65
	env_root.add_child(sun)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.12, 0.95)
	cam.fov = 34.0
	env_root.add_child(cam)
	cam.look_at(Vector3(0.0, 0.02, 0.0), Vector3.UP)

	var th = _battle_3d_script.new()
	var samples := [
		{"pid": "SPEC_STORM", "inf": "INF_EMBER"},
		{"pid": "SPEC_SHIELD", "inf": "INF_WARD"},
		{"pid": "SPEC_VAMPIRE", "inf": "INF_SWIFT"},
		{"pid": "SPEC_MIDAS", "inf": "INF_GILDED"},
	]
	for i in range(samples.size()):
		var sm: Dictionary = samples[i]
		var pid := str(sm["pid"])
		var pdef: Dictionary = _catalog_script.get_power_card(pid)
		var card_d := {
			"deck_key": "CERVEN_E" if i == 0 else pid,
			"suit": "CERVEN" if i == 0 else "POWER",
			"rank": "E" if i == 0 else str(pdef.get("symbol", "★")),
			"pts": int(pdef.get("pts", 18)),
			"power_id": pid,
			"edition": str(pdef.get("edition", "MAGE")),
			"infusion": str(sm["inf"]),
		}
		var cn: Node3D = th.call("_build_3d_card_node", card_d, true, Color.GOLD, "")
		cn.position = Vector3((float(i) - 1.5) * 0.24, 0.0, 0.0)
		cn.rotation_degrees = Vector3(-4.0, (1.5 - float(i)) * 7.0, 0.0)
		env_root.add_child(cn)

	await _snap("01_power_cards_big_emblem.png")
	th.free()
	env_root.queue_free()
	await process_frame

	# 2. Deck Builder Step 2 with Prominent Top-Left Class Emblem Crests
	var db: Control = _deck_builder_script.new()
	root.add_child(db)
	var prof: Dictionary = _catalog_script.get_default_profile()
	prof["custom_cards"] = ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD"]
	prof["unlocked_power_cards"] = ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD", "SPEC_MIDAS", "SPEC_ORACLE", "SPEC_JESTER"]
	db.call("setup_builder", prof, "cs")
	db.call("_go_to_step", 1)
	await _snap("02_deck_builder_big_emblem.png")
	db.queue_free()
	await process_frame

	# 3. BattleInspectorOverlay Match Summary + MVP Card + Quick Retry
	var insp: CanvasLayer = _inspector_script.new()
	root.add_child(insp)
	insp.call("show_match_summary", false, {
		"player_score": 48, "ai_score": 60, "target_score": 60, "best_slam": 36,
		"breakdown": {"base_pts": 26, "class_pts": 10, "relic_pts": 12, "resonance_pts": 8, "infusion_pts": 10, "mvp_card": "Bouře", "mvp_pts": 36},
	}, "cs")
	await _snap("03_inspector_and_summary.png")
	insp.queue_free()
	await process_frame

	# 4. RegionalMap25D showing City Star Bounties & Enemy Intel Counter-tip
	var rm: Control = _regional_map_script.new()
	root.add_child(rm)
	prof["era_stage"] = {"antika": 1}
	prof["city_stars"] = {"antika_0": [true, true, true], "antika_1": [true, false, true]}
	rm.call("open_region", "antika", prof, "cs")
	await _snap("04_regional_map_stars_intel.png")
	rm.queue_free()
	await process_frame

	# 5. CampaignRewardsModal showing Pick 1 of 3 Victory Draft Rewards
	var rew: CanvasLayer = _rewards_script.new()
	root.add_child(rew)
	rew.call("open_draft_rewards", prof, "antika", 1, "cs")
	await _snap("05_campaign_draft_rewards.png")

	# 8. Five Seals Ascension & Endless Modal
	rew.call("open_seals_ascension", prof, "cs")
	await _snap("08_seals_ascension_modal.png")
	rew.queue_free()
	await process_frame

	# 7. Pile Inspector with Draw Deck & Discard Tabs + Infusion Badges
	var insp2: CanvasLayer = _inspector_script.new()
	root.add_child(insp2)
	insp2.call("show_both_piles", [
		{"suit": "CERVEN", "rank": "E", "pts": 20, "edition": "MAGE", "infusion": "INF_EMBER"},
		{"suit": "ZELEN", "rank": "K", "pts": 18, "edition": "KNIGHT", "infusion": "INF_WARD"},
		{"suit": "ZALUD", "rank": "8", "pts": 8, "edition": "THIEF", "infusion": "INF_SWIFT"},
		{"suit": "POWER", "short": "BOUŘE", "pts": 25, "edition": "MAGE"},
	], [
		{"suit": "GULA", "rank": "10", "pts": 10, "edition": "MERCHANT", "infusion": "INF_GILDED"},
	], true, "cs")
	await _snap("07_pile_inspector_tabs.png")
	insp2.queue_free()
	await process_frame

	# 6. Live BattleTable3D 3D HUD & Hand Layout Visual Audit
	var bt: Node3D = _battle_3d_script.new()
	root.add_child(bt)
	var era_d: Dictionary = {"id": "antika", "name": "Ancient Egypt & Greece", "name_cs": "Starověký Egypt a Řecko", "boss": "Amenhotep", "boss_col": Color(0.95, 0.72, 0.25), "col": Color(0.95, 0.72, 0.25), "target": 66}
	var deck_d: Dictionary = {"id": "GUILLOTINE_ACES", "name": "Katova poprava (Esa)", "name_cs": "Katova poprava (Esa)", "col": Color(0.32, 0.88, 1.0), "border_col": Color(0.96, 0.78, 0.28)}
	bt.call("start_3d_battle", era_d, deck_d, false, {
		"profile": prof,
		"custom_cards": ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD"],
		"active_relics": ["REL_COMBO_CROWN"],
		"table_relics": ["TRELIC_BLOOD_SEAL"],
		"card_editions": prof.get("card_editions", {}),
		"card_infusions": {"CERVEN_E": "INF_EMBER"},
		"stage_data": _catalog_script.ERA_STAGES["antika"][1],
	})
	bt.call("apply_options", {"language": "cs", "high_fx": true, "game_pace": "fast"})
	await create_timer(1.4).timeout
	bt.call("_confirm_item_review_to_cards", false)
	bt.set("pending_draw", 2)
	bt.call("_refresh_table_labels")
	await _snap("06_live_battle_hud.png")
	bt.queue_free()

	quit(0)
