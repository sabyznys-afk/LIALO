extends SceneTree

## LIALO Final Release Validation — OpenGL 3.3 GPU Capture & Interactive Flow Verification
## Captures: centered circular icons (1600x900 & 1366x768), minimal 3D globe (Deck icon only),
## close-up Prehistoric Ukraine woodland borders on 3D globe, minimal 2D atlas, oxblood tabletop
## with active cards, ALL 5 era bosses + Theodoric single-hands audit, and fresh vs seen comic flow.

const MainScene := preload("res://scenes/main.tscn")
const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const AtlasScript := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const GlobeScript := preload("res://scripts/ui/global_world_globe_3d.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

const OUT_DIR := "res://docs/art_review/final_release_qa"

func _init() -> void:
	create_timer(115.0).timeout.connect(func():
		printerr("TIMEOUT: capture_final_release_qa exceeded 115s")
		quit(124)
	)
	call_deferred("_run")

func _snap(abs_dir: String, shot_name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var p := "%s/%s.png" % [abs_dir, shot_name]
		img.save_png(p)
		print("SAVED: %s (%dx%d)" % [p, img.get_width(), img.get_height()])
	else:
		printerr("FAIL_SNAP: %s" % shot_name)

func _set_win(sz: Vector2i) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(sz)
	await process_frame
	await process_frame

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("ERROR: requires OpenGL 3.3 GPU renderer")
		quit(1)
		return

	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)

	# --- 1 & 2: FINAL LOBBY & CIRCULAR OPTIONS ICON ---
	await _set_win(Vector2i(1600, 900))
	var main_inst := MainScene.instantiate()
	root.add_child(main_inst)
	await create_timer(0.35).timeout
	await _set_win(Vector2i(1600, 900))
	main_inst.set("splash_skipped", true)
	main_inst.call("_switch_to", 1)
	main_inst.set("lobby_intro_active", false)
	main_inst.set("lobby_intro_time", 4.0)
	var dv = main_inst.get("lobby_dark_veil")
	if is_instance_valid(dv): dv.visible = false
	var awl = main_inst.get("_alpha_welcome_layer")
	if is_instance_valid(awl): awl.visible = false
	await create_timer(0.60).timeout
	await _snap(abs_dir, "01_lobby_icons_1600x900")

	await _set_win(Vector2i(1366, 768))
	await create_timer(0.30).timeout
	await _snap(abs_dir, "02_lobby_icons_1366x768")

	# --- COMIC FRESH vs SEEN FLOW CHECK ---
	await _set_win(Vector2i(1600, 900))
	var fresh_prof: Dictionary = Catalog.get_default_profile()
	main_inst.set("run_profile", fresh_prof)
	main_inst.call("_play_story_comic_once", "COMIC_GLOBAL_OPENING", Callable(main_inst, "_enter_campaign_world_map"))
	await create_timer(0.45).timeout
	var cp = main_inst.get("comic_player")
	print("FRESH_COMIC_AUTO_STARTED=%s" % str(is_instance_valid(cp) and cp.visible))
	await _snap(abs_dir, "08_comic_fresh_autoplay")
	if is_instance_valid(cp):
		cp.call("stop_scene")
	await process_frame

	var seen_prof: Dictionary = Catalog.get_default_profile()
	Catalog.mark_comic_seen(seen_prof, "COMIC_GLOBAL_OPENING")
	main_inst.set("run_profile", seen_prof)
	var cb_ran := [false]
	main_inst.call("_play_story_comic_once", "COMIC_GLOBAL_OPENING", func(): cb_ran[0] = true)
	await create_timer(0.25).timeout
	print("SEEN_COMIC_SKIPPED_TO_CB=%s COMIC_STILL_HIDDEN=%s" % [str(cb_ran[0]), str(not (is_instance_valid(cp) and cp.visible))])

	main_inst.queue_free()
	await process_frame
	await process_frame

	# --- 3 & 4: MINIMAL 3D GLOBE (Deck icon only) & PRAVEK UKRAINE WOODLAND CLOSE-UP ---
	await _set_win(Vector2i(1600, 900))
	var prof := Catalog.get_default_profile()
	var globe := GlobeScript.new()
	root.add_child(globe)
	globe.open_atlas(prof, "en", 0)
	await create_timer(0.65).timeout
	var g_lobby = globe.get("_lobby_btn")
	var g_dossier = globe.get("_dossier_panel")
	var g_deck = globe.get("_deck_btn")
	print("GLOBE_UI: back_vis=%s dossier_vis=%s deck_vis=%s" % [
		str(is_instance_valid(g_lobby) and g_lobby.visible),
		str(is_instance_valid(g_dossier) and g_dossier.visible),
		str(is_instance_valid(g_deck) and g_deck.visible),
	])
	await _snap(abs_dir, "03_minimal_globe_1600x900")

	# Rotate/zoom globe right over Prehistoric Ukraine (lat=50.8, lon=31.0) at max player zoom
	globe.call("set_camera_orbit_immediate", 50.8, 31.0, 46.0)
	await create_timer(0.55).timeout
	await _snap(abs_dir, "04_globe_pravek_forest_closeup")

	globe.queue_free()
	await process_frame
	await process_frame

	# --- 5: MINIMAL 2D ATLAS (Deck icon only) ---
	var atlas := AtlasScript.new()
	root.add_child(atlas)
	atlas.open_atlas(prof, "en", 0)
	await create_timer(0.35).timeout
	var a_lobby = atlas.get("_lobby_btn")
	var a_dossier = atlas.get("_dossier_panel")
	var a_deck = atlas.get("_deck_btn")
	print("ATLAS_UI: back_vis=%s dossier_vis=%s deck_vis=%s" % [
		str(is_instance_valid(a_lobby) and a_lobby.visible),
		str(is_instance_valid(a_dossier) and a_dossier.visible),
		str(is_instance_valid(a_deck) and a_deck.visible),
	])
	await _snap(abs_dir, "05_minimal_atlas_1600x900")
	atlas.queue_free()
	await process_frame

	# --- 6 & 7: OXBLOOD TABLETOP + ALL ERA & BOSS SINGLE-HANDS AUDIT ---
	var bt := BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	var test_deck := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
	var era_med := {"id": "stredovek", "boss": "Sir Vitus of Kutna Hora", "border_col": Color(0.76, 0.62, 0.30), "glove_col": Color(0.35, 0.26, 0.20)}
	bt.call("start_3d_battle", era_med, test_deck, false, {
		"player_gold": 120,
		"wager_type": "GOLD",
		"campaign_difficulty": "traveler",
		"active_relics": ["REL_ROYAL"],
		"active_table_relics": ["TRELIC_EMBER"],
		"stage_data": {"stage_idx": 0, "stage_name": "Kutna Hora"},
	})
	bt.intro_animating = false
	bt.busy_animating = false
	if is_instance_valid(bt.player_hand_anchor):
		bt.player_hand_anchor.position = bt.HAND_POS_UP
	await create_timer(0.45).timeout
	await _snap(abs_dir, "06_oxblood_table_gameplay")

	bt.set_process(false)
	var hud_node := bt.get_node_or_null("HudRoot")
	if hud_node == null and "hud_root" in bt: hud_node = bt.hud_root
	if is_instance_valid(hud_node): hud_node.visible = false

	# Audit all 5 era bosses + Theodoric (hands check!)
	var audits := [
		["stredovek", false, "07_hand_stredovek"],
		["antika", true, "07b_hand_antika_boss"],
		["rim", true, "07c_hand_rim_boss"],
		["objavy", true, "07d_hand_objavy_boss"],
		["prohibicia", true, "07e_hand_prohibicia_boss"],
	]
	for a in audits:
		var eid := str(a[0])
		var is_b := bool(a[1])
		var sname := str(a[2])
		bt.active_stage_data = {"stage_idx": 9 if is_b else 0, "is_boss": is_b}
		bt.tutorial_mode = false
		bt.call("_build_opponent_silhouette_for_era", eid)
		var gl = bt.get("opp_glove_left_mesh")
		var gr = bt.get("opp_glove_right_mesh")
		var own := bool(bt.get("_opp_rig_has_own_hands"))
		print("HAND_AUDIT era=%s boss=%s ext_gloves=%s,%s has_own_hands=%s" % [eid, str(is_b), str(is_instance_valid(gl) and gl.visible), str(is_instance_valid(gr) and gr.visible), str(own)])
		if is_instance_valid(bt.cam):
			bt.cam.position = Vector3(0.0, 1.44, -0.25)
			bt.cam.look_at(Vector3(0.0, 1.26, -1.50), Vector3.UP)
			bt.cam.fov = 46.0
		await create_timer(0.15).timeout
		await _snap(abs_dir, sname)

	# Theodoric check
	bt.tutorial_mode = true
	bt.call("_build_opponent_silhouette_for_era", "stredovek")
	var tgl = bt.get("opp_glove_left_mesh")
	var tgr = bt.get("opp_glove_right_mesh")
	print("HAND_AUDIT era=theodoric ext_gloves=%s,%s has_own_hands=%s" % [str(is_instance_valid(tgl) and tgl.visible), str(is_instance_valid(tgr) and tgr.visible), str(bt.get("_opp_rig_has_own_hands"))])
	await create_timer(0.15).timeout
	await _snap(abs_dir, "07f_hand_theodoric")

	bt.queue_free()
	await process_frame
	print("CAPTURE_FINAL_RELEASE_QA_DONE")
	quit(0)
