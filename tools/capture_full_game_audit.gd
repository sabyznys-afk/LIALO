extends SceneTree

const OUT_DIR := "res://screenshots/full_audit_v2"

var _catalog_script = load("res://scripts/lialo_catalog.gd")
var _deck_builder_script = load("res://scripts/ui/deck_builder_panel.gd")
var _regional_map_script = load("res://scripts/ui/regional_map_25d.gd")
var _chronicle_script = load("res://scripts/ui/chronicle_codex_panel.gd")
var _interlude_script = load("res://scripts/ui/story_interlude_modal.gd")
var _rewards_script = load("res://scripts/campaign/campaign_rewards_modal.gd")
var _snake_script = load("res://scripts/ui/snake_loading_screen.gd")
var _inspector_script = load("res://scripts/battle/battle_inspector_overlay.gd")
var _theme_script = load("res://scripts/ui/lialo_theme.gd")
var _main_ps = load("res://scenes/main.tscn")


func _init() -> void:
	create_timer(115.0).timeout.connect(func(): quit(124))
	call_deferred("_run_audit")


func _snap(file_name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for _i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + "/" + file_name)
		img.save_png(abs_path)
		print("SAVED: " + abs_path)


func _run_audit() -> void:
	root.size = Vector2i(1440, 810)

	var app = _main_ps.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var opts: Dictionary = app.get("game_options")
	opts["language"] = "cs"
	opts["alpha_welcome_seen_v02"] = true
	app.set("game_options", opts)
	if is_instance_valid(app.get("splash_intro_node")):
		app.get("splash_intro_node").call("skip_intro")

	var prof: Dictionary = _catalog_script.get_default_profile()
	var full_prof := prof.duplicate(true)
	full_prof["gold"] = 850
	full_prof["era_stage"] = {"antika": 3, "rim": 2, "stredovek": 2, "objavy": 2, "prohibicia": 2}
	full_prof["era_cleared"] = {"antika": true}
	full_prof["custom_cards"] = ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD", "SPEC_MIDAS"]
	full_prof["unlocked_power_cards"] = [
		"SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD", "SPEC_MIDAS", "SPEC_ORACLE", "SPEC_JESTER",
		"SPEC_ERA_RA", "SPEC_ERA_AQUILA", "SPEC_ERA_GOLEM", "SPEC_ERA_KRAKEN", "SPEC_ERA_TOMMY"
	]
	full_prof["unlocked_relics"] = _catalog_script.get_all_relic_ids() if _catalog_script.has_method("get_all_relic_ids") else [
		"REL_CHAMOIS", "REL_PRISM_ORB", "REL_STORMCAP", "REL_ALEMBIC", "REL_CHRONO_P",
		"REL_FANG", "REL_FUJARA", "REL_GREED", "REL_IRON_BOOT", "REL_ROYAL",
		"TRELIC_ASH_GLASS", "TRELIC_BLOOD_SEAL", "TRELIC_CENSER", "TRELIC_GOLD_SCALES"
	]
	full_prof["unlocked_swords"] = ["SWORD_IRON", "SWORD_GILDED", "SWORD_CRIMSON", "SWORD_RUNE", "SWORD_DRAGON"]

	# 1. World Map 3D framed over Egypt/Rome & Medieval/Prohibition landmarks
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await process_frame
	var eras: Array = app.get("ERAS_DATA")
	var cam_piv: Node3D = app.get("cam_pivot")
	if is_instance_valid(cam_piv) and eras.size() >= 2:
		var pos_a: Vector3 = eras[0].get("pos", Vector3.ZERO)
		var pos_b: Vector3 = eras[1].get("pos", Vector3(12, 0, 0))
		app.set("cam_target_pos", (pos_a + pos_b) * 0.5)
		cam_piv.position = (pos_a + pos_b) * 0.5
		await create_timer(0.45).timeout
		await _snap("01_world_map_egypt_rome.png")

	if is_instance_valid(cam_piv) and eras.size() >= 5:
		var pos_c: Vector3 = eras[2].get("pos", Vector3.ZERO)
		var pos_d: Vector3 = eras[4].get("pos", Vector3(0, 0, 12))
		app.set("cam_target_pos", (pos_c + pos_d) * 0.5)
		cam_piv.position = (pos_c + pos_d) * 0.5
		await create_timer(0.45).timeout
		await _snap("02_world_map_medieval_prohibicia.png")

	# 2. Collection / Almanac Tabs (Cards, Relics, Swords)
	app.set("run_profile", full_prof)
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_open_collection_modal", 0)
	await create_timer(0.35).timeout
	await _snap("03_collection_tab0_cards.png")
	app.call("_open_collection_modal", 1)
	await create_timer(0.35).timeout
	await _snap("04_collection_tab1_relics.png")
	if is_instance_valid(app.get("deck_modal")):
		app.get("deck_modal").visible = false

	# 3. Remaining 4 Era Battles (Rim, Stredovek, Objavy, Prohibicia)
	var bt = app.get("battle_3d")
	var deck0: Dictionary = app.get("PLAYER_DECKS")[0]
	bt.call("apply_options", {"language": "cs", "high_fx": true, "shadow_quality": 2, "game_pace": "fast"})
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	for ei in [[1, "05_battle_rim.png"], [2, "06_battle_stredovek.png"], [3, "07_battle_objavy.png"], [4, "08_battle_prohibicia.png"]]:
		var e_dict: Dictionary = eras[int(ei[0])]
		var lo: Dictionary = app.call("_build_roguelite_loadout_for_era", e_dict, false, 3)
		lo["profile"] = full_prof
		bt.call("start_3d_battle", e_dict, deck0, false, lo)
		await create_timer(0.90).timeout
		await _snap(str(ei[1]))

	app.queue_free()
	await process_frame

	# 4. Remaining Regional Maps (Rim, Stredovek, Prohibicia)
	for pair in [["rim", "09_region_rim.png"], ["stredovek", "10_region_stredovek.png"], ["prohibicia", "11_region_prohibicia.png"]]:
		var rm: Control = _regional_map_script.new()
		root.add_child(rm)
		rm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ep := full_prof.duplicate(true)
		ep["era_stage"] = {pair[0]: 2}
		ep["city_stars"] = {"%s_0" % pair[0]: [true, true, true], "%s_1" % pair[0]: [true, true, false]}
		rm.call("open_region", pair[0], ep, "cs")
		await _snap(pair[1])
		rm.queue_free()
		await process_frame

	# 5. Deck Builder Steps 1, 3, 5
	var db: Control = _deck_builder_script.new()
	root.add_child(db)
	db.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	db.call("setup_builder", full_prof, "cs")
	db.call("_go_to_step", 0)
	await _snap("12a_deck_step1_base.png")
	db.call("_go_to_step", 2)
	await _snap("12b_deck_step3_seal.png")
	db.call("_go_to_step", 4)
	await _snap("12c_deck_step5_save.png")
	db.queue_free()
	await process_frame

	# 6. Modals: Rewards Draft, Field Camp, Five Seals Ascension, Story Interlude, Chronicle Codex, Snake Loading, Inspector
	var rew: CanvasLayer = _rewards_script.new()
	root.add_child(rew)
	rew.call("open_draft_rewards", full_prof, "rim", 1, "cs")
	await _snap("13_modal_draft_rewards.png")
	rew.call("open_field_camp", full_prof, "rim", "cs")
	await _snap("14_modal_field_camp.png")
	rew.call("open_seals_ascension", full_prof, "cs")
	await _snap("15_modal_seals_ascension.png")
	rew.queue_free()
	await process_frame

	var st_m: Control = _interlude_script.new()
	root.add_child(st_m)
	st_m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	st_m.call("open_for_era", "antika", "cs", full_prof)
	await _snap("16_modal_story_interlude.png")
	st_m.queue_free()
	await process_frame

	var cx_wrap := PanelContainer.new()
	cx_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cx_wrap.add_theme_stylebox_override("panel", _theme_script.make_panel_style(_theme_script.BG_WALNUT_DEEP, _theme_script.BORDER_GOLD, 2, 10, 24, 24))
	root.add_child(cx_wrap)
	var cx = _chronicle_script.new()
	cx_wrap.add_child(cx)
	cx.call("populate", full_prof, "cs")
	await _snap("17_chronicle_codex_panel.png")
	cx_wrap.queue_free()
	await process_frame

	var snk: CanvasLayer = _snake_script.new()
	root.add_child(snk)
	snk.call("configure_transition", "VÝPRAVA DO KARIBIKU...", Callable(), 3.0, -80.0)
	for _i in range(18):
		await process_frame
	await _snap("18_snake_loading_screen.png")
	snk.queue_free()
	await process_frame

	var insp: CanvasLayer = _inspector_script.new()
	root.add_child(insp)
	var sample_draw := [
		{"suit": "CERVEN", "rank": "E", "edition": "KNIGHT"},
		{"suit": "ZALUD", "rank": "K", "edition": "MAGE"},
		{"suit": "ZELEN", "rank": "7", "edition": "THIEF"},
		{"suit": "GULA", "rank": "10", "edition": "MERCHANT"},
		{"power_id": "SPEC_STORM", "suit": "POWER", "rank": "⚡", "edition": "MAGE"},
	]
	var sample_disc := [
		{"suit": "CERVEN", "rank": "H", "edition": "NORMAL"},
		{"power_id": "SPEC_ERA_RA", "suit": "POWER", "rank": "★", "edition": "MAGE"},
	]
	insp.call("show_both_piles", sample_draw, sample_disc, true, "cs")
	await _snap("19_battle_pile_inspector.png")
	insp.queue_free()
	await process_frame

	print("FULL_GAME_AUDIT_CAPTURED")
	quit(0)
