extends SceneTree

## LIALO v0.5.3 OpenGL 3.3 Dual-Resolution GPU Screenshot Capture
## Captures 1366x768 & 1920x1080 real GPU renders for visual inspection:
## 1. active_duel_hud (YOUR TURN + illuminated right wall + compact action bar)
## 2. table_overhead (6-Zone Battle Table prop separation check)
## 3. vampire_pour (SPEC_VAMPIRE physical fill -> 68 deg pour stream in BattleTable3D)
## 4. battle_mist_modal (WS6-A real LIALO card art options)
## 5. settings_codex (Phase C illuminated open spread in LobbyOptions3D)
## 6. global_atlas_2d (Phase D strictly 2D connected Portolan map + compact dossier)

const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const ShowcaseScript := preload("res://scripts/battle/power_card_vfx_showcase.gd")
const OptionsScript := preload("res://scripts/lobby_options_3d.gd")
const AtlasScript := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")

const OUT_DIR := "res://reports/finalization/v053_screenshots"


func _init() -> void:
	create_timer(90.0).timeout.connect(func():
		printerr("TIMEOUT: capture_v053_playtest_gpu exceeded 90s")
		quit(124)
	)
	call_deferred("_run")


func _snap(res_tag: String, shot_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
		DirAccess.make_dir_recursive_absolute(abs_dir)
		var out_p := "%s/%s_%s.png" % [abs_dir, res_tag, shot_name]
		img.save_png(out_p)
		print("SAVED: %s (%dx%d)" % [out_p, img.get_width(), img.get_height()])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("ERROR: capture_v053_playtest_gpu requires OpenGL 3.3 GPU window (not --headless)")
		quit(1)
		return

	var resolutions := [Vector2i(1366, 768), Vector2i(1920, 1080)]
	for res in resolutions:
		DisplayServer.window_set_size(res)
		var tag := "%dx%d" % [res.x, res.y]
		await create_timer(0.15).timeout

		# --- Shots 1-4: BattleTable3D ---
		var bt := BattleTableScript.new()
		root.add_child(bt)
		bt.opts_language = "en"
		var era_d := {"id": "stredovek", "boss": "Sir Vitus of Kutna Hora", "border_col": Color(0.76, 0.62, 0.30), "glove_col": Color(0.35, 0.26, 0.20)}
		var test_deck := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
		bt.call("start_3d_battle", era_d, test_deck, false, {
			"player_gold": 120,
			"wager_type": "GOLD",
			"campaign_difficulty": "traveler",
			"active_relics": ["REL_ROYAL"],
			"active_table_relics": ["TRELIC_EMBER"],
			"stage_data": {"stage_idx": 0, "stage_name": "Kutna Hora"},
		})
		bt.intro_animating = false
		bt.busy_animating = false
		bt.cam_view_mode = bt.CameraViewMode.CARDS
		if is_instance_valid(bt.cam):
			bt.cam.position = Vector3(0.0, 1.48, 1.24)
			bt.cam.rotation_degrees = Vector3(-31.6, 0.0, 0.0)
			bt.cam.fov = 52.0
		if is_instance_valid(bt.player_hand_anchor):
			bt.player_hand_anchor.position = bt.HAND_POS_UP
		await create_timer(0.30).timeout

		# Shot 1: Active Duel HUD + YOUR TURN + bright tavern wall
		bt.call("_flash_turn_toast", "YOUR TURN", "", Color(1.0, 0.84, 0.34), 2.5, false)
		if is_instance_valid(bt.turn_banner_grp):
			bt.turn_banner_grp.visible = true
			bt.turn_banner_grp.modulate.a = 1.0
		await _snap(tag, "active_duel_hud")

		# Shot 2: Overhead Table Inspection (6 zones)
		if is_instance_valid(bt.turn_banner_grp):
			bt.turn_banner_grp.visible = false
		bt.set_camera_view_mode(bt.CameraViewMode.TABLE_ITEMS, true)
		if is_instance_valid(bt.cam):
			bt.cam.position = Vector3(0.0, 2.02, 0.36)
			bt.cam.rotation_degrees = Vector3(-78.0, 0.0, 0.0)
		await create_timer(0.25).timeout
		await _snap(tag, "table_overhead")

		# Restore battle view for Shot 3 (Vampire Pour)
		bt.set_camera_view_mode(bt.CameraViewMode.CARDS, true)
		if is_instance_valid(bt.cam):
			bt.cam.position = Vector3(0.0, 1.48, 1.24)
			bt.cam.rotation_degrees = Vector3(-31.6, 0.0, 0.0)
		var vamp := ShowcaseScript.new()
		vamp.set_playing(false)
		bt.add_child(vamp)
		var imp := bt.to_local(bt.discard_pile_root.global_position) if is_instance_valid(bt.discard_pile_root) else Vector3(0.0, 0.82, 0.0)
		var rpos := Vector3(0.0, 1.15, -0.82)
		vamp.setup_battle_fx(imp, rpos, "SPEC_VAMPIRE", false, bt.cam, null)
		vamp.set_playing(false)
		vamp.call("_apply_animation_state", vamp.get_active_duration() * 0.45)
		await _snap(tag, "vampire_pour")
		vamp.queue_free()

		# Shot 4: BATTLE MIST modal (real LIALO cards)
		bt.call("_open_mist_guess_modal", {"suit": "CERVEN", "rank": "K"})
		await create_timer(0.32).timeout
		await _snap(tag, "battle_mist_modal")

		bt.queue_free()
		await process_frame

		# --- Shot 5: Illuminated Settings Codex ---
		var LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
		var opts := OptionsScript.new()
		root.add_child(opts)
		opts.setup(LialoTheme.display_font(), LialoTheme.body_font())
		opts.open_3d()
		opts.sync_state({"language": "en", "difficulty": "NORMAL", "music_volume": 75, "ambient_volume": 50}, Catalog.get_default_profile(), false, 65, "LOBBY")
		await create_timer(0.35).timeout
		await _snap(tag, "settings_codex")
		opts.queue_free()
		await process_frame

		# --- Shot 6: Strictly 2D Connected Global Chronicle Atlas ---
		var prof := Catalog.get_default_profile()
		prof["gold"] = 1275
		prof["era_cleared"] = {"antika": true}
		prof["unlocked_eras"] = ["antika", "rim"]
		prof["campaign_progress"] = {}
		for k in range(10):
			prof["campaign_progress"]["antika_node_%d" % k] = true
		for k in range(6):
			prof["campaign_progress"]["rim_node_%d" % k] = true
		var atlas := AtlasScript.new()
		root.add_child(atlas)
		atlas.open_atlas(prof, "en", 1)
		await create_timer(0.35).timeout
		await _snap(tag, "global_atlas_2d")
		atlas.queue_free()
		await process_frame

	print("CAPTURE_V053_GPU_DONE")
	quit(0)
