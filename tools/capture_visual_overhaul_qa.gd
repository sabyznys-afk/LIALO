extends SceneTree

const OUT_DIR := "res://screenshots/overhaul_qa"

var _catalog_script = load("res://scripts/lialo_catalog.gd")
var _battle_3d_script = load("res://scripts/battle_table_3d.gd")
var _deck_builder_script = load("res://scripts/ui/deck_builder_panel.gd")
var _regional_map_script = load("res://scripts/ui/regional_map_25d.gd")
var _pirate_ocean_script = load("res://scripts/ui/pirate_ocean_map_3d.gd")
var _comic_script = load("res://scripts/ui/comic_cutscene_player.gd")
var _mp_lobby_script = load("res://scripts/mp/mp_lobby_overlay.gd")
var _mp_table_script = load("res://scripts/mp/mp_battle_table_3d.gd")
var _mp_network_script = load("res://scripts/mp/mp_network.gd")
var _main_ps = load("res://scenes/main.tscn")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
const StoryData := preload("res://scripts/campaign/campaign_story_data.gd")


func _init() -> void:
	create_timer(115.0).timeout.connect(func(): quit(124))
	call_deferred("_run_visuals")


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


func _run_visuals() -> void:
	root.size = Vector2i(1440, 810)

	# 1. Fujira Intro + 2. Lobby + 3. World Map 3D + 7. Egypt Battle + 10. Peddler Shop + 11. Options 3D
	var app = _main_ps.instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	var opts: Dictionary = app.get("game_options")
	opts["language"] = "cs"
	opts["alpha_welcome_seen_v02"] = true
	opts["turn_timer_sec"] = 0
	app.set("game_options", opts)

	if is_instance_valid(app.get("splash_intro_node")):
		var sp = app.get("splash_intro_node")
		sp.set("_warmup_frames", 0)
		sp.set("_time", 2.0)
		sp.call("_update_visuals")
		await create_timer(0.25).timeout
		await _snap("01_fujira_intro.png")
		sp.call("skip_intro")

	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_refresh_options_ui", true)
	await create_timer(0.45).timeout
	await _snap("02_lobby.png")

	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await create_timer(0.55).timeout
	await _snap("03_world_map_3d.png")

	var prof: Dictionary = _catalog_script.get_default_profile()
	var full_prof := prof.duplicate(true)
	full_prof["gold"] = 200
	full_prof["tutorial_done"] = true
	full_prof["era_hints_seen"] = {"antika": true}
	full_prof["custom_cards"] = ["SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD", "SPEC_MIDAS"]
	full_prof["unlocked_power_cards"] = [
		"SPEC_STORM", "SPEC_VAMPIRE", "SPEC_SHIELD", "SPEC_MIDAS", "SPEC_ORACLE", "SPEC_JESTER",
		"SPEC_ERA_RA", "SPEC_ERA_AQUILA", "SPEC_ERA_GOLEM", "SPEC_ERA_KRAKEN", "SPEC_ERA_TOMMY"
	]
	full_prof["unlocked_relics"] = _catalog_script.get_all_relic_ids() if _catalog_script.has_method("get_all_relic_ids") else [
		"REL_CHAMOIS", "REL_PRISM_ORB", "REL_STORMCAP", "REL_ALEMBIC", "REL_CHRONO_P",
		"REL_FANG", "REL_FUJARA", "REL_GREED", "REL_IRON_BOOT", "REL_ROYAL",
		"TRELIC_DRUM", "TRELIC_HOURGLASS", "TRELIC_CROWN", "TRELIC_LANTERN"
	]
	full_prof["unlocked_swords"] = ["SWORD_IRON", "SWORD_BRASS", "SWORD_FLINT", "SWORD_VENGEANCE", "SWORD_EXECUTIONER"]

	# 7. Egypt Battle (upgraded shelf apothecary bottles, antika deck plinth, heart_2d_player/boss, walnut HUD)
	var era0: Dictionary = app.get("ERAS_DATA")[0]
	var deck0: Dictionary = app.get("PLAYER_DECKS")[0]
	var loadout0: Dictionary = app.call("_build_roguelite_loadout_for_era", era0, false, 1)
	loadout0["profile"] = full_prof
	var bt = app.get("battle_3d")
	bt.call("apply_options", {"language": "cs", "high_fx": true, "shadow_quality": 2, "game_pace": "fast", "turn_timer_sec": 0})
	bt.call("start_3d_battle", era0, deck0, false, loadout0)
	app.call("_switch_to", app.ScreenState.MATCH_3D)
	await create_timer(0.95).timeout
	await _snap("07_battle_egypt_hud_props.png")

	# 10. Peddler Shop Stall 3D outside active battle so Battle HUD/tutorial does not overlap
	app.call("_switch_to", app.ScreenState.WORLD_3D)
	await process_frame
	app.set("run_profile", full_prof)
	app.call("_open_shop_modal", false)
	await create_timer(0.55).timeout
	await _snap("10_peddler_shop_icons.png")
	if is_instance_valid(app.get("peddler_stall_container")):
		app.get("peddler_stall_container").visible = false

	# 11. 3D Options Codex
	app.call("_switch_to", app.ScreenState.MAIN_MENU)
	app.call("_open_options_modal")
	await create_timer(0.50).timeout
	await _snap("11_options_3d.png")

	app.queue_free()
	await process_frame

	# 4 & 5. Regional Maps (Antika + Objavy Caribbean with new region_objavy.png)
	for pair in [["antika", "04_region_antika.png"], ["objavy", "05_region_objavy_caribbean.png"]]:
		var rm: Control = _regional_map_script.new()
		root.add_child(rm)
		rm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ep := prof.duplicate(true)
		ep["era_stage"] = {pair[0]: 1}
		ep["city_stars"] = {"%s_0" % pair[0]: [true, true, false]}
		rm.call("open_region", pair[0], ep, "cs")
		await _snap(pair[1])
		rm.queue_free()
		await process_frame

	# 6. Pirate Ocean 3D (dusk lighting, oak-cask lantern buoys, walnut/brass HUD)
	var po: Control = _pirate_ocean_script.new()
	root.add_child(po)
	po.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pop := prof.duplicate(true)
	pop["era_stage"] = {"objavy": 1}
	po.call("open_region", "objavy", pop, "cs")
	await create_timer(0.45).timeout
	await _snap("06_pirate_ocean_3d.png")
	po.queue_free()
	await process_frame

	# 8. All 5 new Mythic Era cards + 4 Power cards (zero badge overlap & softened halos)
	var env_root := Node3D.new()
	root.add_child(env_root)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.032)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.84, 0.78, 0.68)
	env.ambient_light_energy = 1.2
	we.environment = env
	env_root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, 22.0, 0.0)
	sun.light_energy = 1.65
	env_root.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.02, 1.38)
	cam.fov = 38.0
	env_root.add_child(cam)
	cam.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	var bt_card = _battle_3d_script.new()
	var top_row := ["SPEC_ERA_RA", "SPEC_ERA_AQUILA", "SPEC_ERA_GOLEM", "SPEC_ERA_KRAKEN", "SPEC_ERA_TOMMY"]
	for i in range(top_row.size()):
		var pid: String = top_row[i]
		var pdef: Dictionary = _catalog_script.get_power_card(pid)
		var card_d := {
			"deck_key": pid, "suit": "POWER", "rank": str(pdef.get("symbol", "★")),
			"pts": int(pdef.get("pts", 20)), "power_id": pid,
			"edition": str(pdef.get("edition", "MAGE")),
		}
		var cn: Node3D = bt_card.call("_build_3d_card_node", card_d, true, Color.GOLD, "")
		cn.position = Vector3((float(i) - 2.0) * 0.25, 0.19, 0.0)
		cn.rotation_degrees = Vector3(-4.0, (2.0 - float(i)) * 4.0, 0.0)
		env_root.add_child(cn)
	var bot_row := ["SPEC_STORM", "SPEC_SHIELD", "SPEC_VAMPIRE", "SPEC_MIDAS"]
	for i in range(bot_row.size()):
		var pid: String = bot_row[i]
		var pdef: Dictionary = _catalog_script.get_power_card(pid)
		var card_d := {
			"deck_key": pid, "suit": "POWER", "rank": str(pdef.get("symbol", "★")),
			"pts": int(pdef.get("pts", 18)), "power_id": pid,
			"edition": str(pdef.get("edition", "MAGE")),
		}
		var cn: Node3D = bt_card.call("_build_3d_card_node", card_d, true, Color.GOLD, "")
		cn.position = Vector3((float(i) - 1.5) * 0.26, -0.19, 0.0)
		cn.rotation_degrees = Vector3(3.0, (1.5 - float(i)) * 5.0, 0.0)
		env_root.add_child(cn)
	await _snap("08_power_and_mythic_era_cards.png")
	bt_card.free()
	env_root.queue_free()
	await process_frame

	# 9. Deck Builder Step 2 & Step 4 (Swords & Relics)
	var db: Control = _deck_builder_script.new()
	root.add_child(db)
	db.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	db.call("setup_builder", full_prof, "cs")
	db.call("_go_to_step", 1)
	await _snap("09a_deck_builder_step2_power.png")
	db.call("_go_to_step", 3)
	await _snap("09b_deck_builder_step4_relics.png")
	db.queue_free()
	await process_frame

	# 12. Comic Cutscene
	var cp: Control = _comic_script.new()
	root.add_child(cp)
	cp.call("play_scene", "COMIC_CITY_ALEXANDRIA", "cs", false, false, false)
	await create_timer(0.45).timeout
	await _snap("12_comic_cutscene.png")
	cp.queue_free()
	await process_frame

	# 13a. MP Lobby & 13b. MP Battle Arena
	var ml: Control = _mp_lobby_script.new()
	ml.call("configure", null)
	root.add_child(ml)
	await create_timer(0.40).timeout
	await _snap("13a_mp_lobby.png")
	ml.queue_free()
	await process_frame

	# 13b. Populated 4-Player MP Battle Arena (Host + 3 AI Bots)
	var mp_net = _mp_network_script.new()
	root.add_child(mp_net)
	mp_net.call("host_room", 24788, "Theodorik", {})
	mp_net.call("add_test_bot")
	mp_net.call("add_test_bot")
	mp_net.call("add_test_bot")
	mp_net.call("start_match")
	var mt: Node = _mp_table_script.new()
	mt.call("configure", mp_net, true, 0)
	root.add_child(mt)
	await create_timer(0.65).timeout
	await _snap("13b_mp_arena.png")
	mp_net.call("leave_room", false)
	mt.queue_free()
	mp_net.queue_free()
	await process_frame

	# 14. 10-Language Localization Showcase (Live LialoI18n + SIL OFL Fallbacks)
	var i18n_sheet := PanelContainer.new()
	i18n_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	i18n_sheet.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.065, 0.048, 0.036, 1.0), LialoTheme.BORDER_GOLD, 3, 0, 22, 18))
	root.add_child(i18n_sheet)

	var sheet_vb := VBoxContainer.new()
	sheet_vb.add_theme_constant_override("separation", 14)
	i18n_sheet.add_child(sheet_vb)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "LIALO v0.3.0 — 10 World Languages (2,103 Keys × 10 Locales • Live SIL OFL Serif & CJK/Cyrillic Fallbacks)"
	hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr_lbl.add_theme_font_override("font", LialoTheme.display_font())
	hdr_lbl.add_theme_font_size_override("font_size", 21)
	hdr_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	sheet_vb.add_child(hdr_lbl)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sheet_vb.add_child(grid)

	var prologue := StoryData.get_comic_scene("COMIC_PROLOGUE_INTRO")
	var p0: Dictionary = prologue.get("panels", [{}])[0]
	var locale_meta := [
		["cs", "Čeština (Default)"],
		["en", "English"],
		["zh_CN", "简体中文"],
		["es", "Español"],
		["de", "Deutsch"],
		["fr", "Français"],
		["pt_BR", "Português (BR)"],
		["ru", "Русский"],
		["ja", "日本語"],
		["ko", "한국어"],
	]
	for entry in locale_meta:
		var lcode: String = entry[0]
		var lname: String = entry[1]
		LialoI18n.set_language(lcode)
		LialoTheme.refresh_font_fallbacks(lcode)
		var src_d := LialoTheme.display_font() as FontFile
		var tile_d := src_d.duplicate() as FontFile
		tile_d.fallbacks = src_d.fallbacks.duplicate()
		var src_b := LialoTheme.body_font() as FontFile
		var tile_b := src_b.duplicate() as FontFile
		tile_b.fallbacks = src_b.fallbacks.duplicate()

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", LialoTheme.make_panel_style(Color(0.92, 0.87, 0.77, 1.0), LialoTheme.BORDER_BRONZE, 2, 10, 12, 10))
		grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var badge := Label.new()
		badge.text = "%s  •  %s" % [lcode.to_upper(), lname]
		badge.add_theme_font_override("font", tile_d)
		badge.add_theme_font_size_override("font_size", 15)
		badge.add_theme_color_override("font_color", Color(0.48, 0.14, 0.08))
		cvb.add_child(badge)

		var card_lbl := Label.new()
		card_lbl.text = "%s  (%s)" % [LialoTheme.format_card_id("CERVEN_K", lcode), LialoI18n.tr_plural("ui.plural.cards", 3, {}, lcode)]
		card_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_lbl.add_theme_font_override("font", tile_d)
		card_lbl.add_theme_font_size_override("font_size", 14)
		card_lbl.add_theme_color_override("font_color", Color(0.14, 0.09, 0.05))
		cvb.add_child(card_lbl)

		var host_lbl := Label.new()
		host_lbl.text = LialoI18n.tr_key("ui.mp_lobby.card_host_title", {}, "HOST PRIVATE TABLE")
		host_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		host_lbl.add_theme_font_override("font", tile_b)
		host_lbl.add_theme_font_size_override("font_size", 13)
		host_lbl.add_theme_color_override("font_color", Color(0.28, 0.20, 0.12))
		cvb.add_child(host_lbl)

		var story_lbl := Label.new()
		story_lbl.text = "“%s”" % LialoI18n.tr_field(p0, "caption_en", "caption_cs", lcode)
		story_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		story_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		story_lbl.add_theme_font_override("font", tile_b)
		story_lbl.add_theme_font_size_override("font_size", 12)
		story_lbl.add_theme_color_override("font_color", Color(0.20, 0.14, 0.09))
		cvb.add_child(story_lbl)

	await _snap("14_i18n_10_languages.png")
	LialoI18n.set_language("cs")
	LialoTheme.refresh_font_fallbacks("cs")
	i18n_sheet.queue_free()
	await process_frame

	print("OVERHAUL_QA_ALL_CAPTURED")
	quit(0)
