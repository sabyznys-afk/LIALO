extends SceneTree
## OpenGL 3.3 RTX 4060 visual capture script for Phase 8 Batch B (before/after).
## Usage: godot --path . -s res://tools/capture_phase8_batch_b_visuals.gd -- --mode=before|after

const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const RegionalMap25DScript := preload("res://scripts/ui/regional_map_25d.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const Toon := preload("res://scripts/toon_style.gd")

const OUT_DIR := "res://docs/reports/phase8_screenshots/batch_b"

var _mode := "before"
var _only_groups: Array[String] = []


func _init() -> void:
	create_timer(115.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase8_batch_b_visuals.gd")
		quit(124)
	)
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--mode="):
			_mode = s.substr(7).strip_edges()
		elif s.begins_with("--groups="):
			for g in s.substr(9).split(","):
				var gs := g.strip_edges()
				if gs != "":
					_only_groups.append(gs)
	call_deferred("_run")


func _want(group: String) -> bool:
	return _only_groups.is_empty() or (group in _only_groups)


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _save(stem: String) -> void:
	await _wait_frames(4)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and not img.is_empty():
		var fname := "%s_%s.png" % [_mode, stem]
		var full := ProjectSettings.globalize_path(OUT_DIR + "/" + fname)
		img.save_png(full)
		print("  [SAVED] %s (%dx%d)" % [fname, img.get_width(), img.get_height()])


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SKIP: requires GPU renderer")
		quit(0)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DisplayServer.window_set_size(Vector2i(1366, 768))
	root.size = Vector2i(1366, 768)
	await _wait_frames(3)
	print("=== CAPTURE PHASE 8 BATCH B (mode=%s, groups=%s) ===" % [_mode, str(_only_groups)])

	var prof := LialoCatalog.get_default_profile()

	# --- 1. Prehistoric Ukraine (P8-26) ---
	if _want("pravek"):
		var rmap := RegionalMap25DScript.new()
		rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(rmap)
		await _wait_frames(2)
		var diorama := rmap.get("_env_diorama") as Node
		rmap.open_region("pravek_ua", prof, "en")
		var prv_encs := CampaignEncounterAtlas.get_era_encounters("pravek_ua")
		diorama.call("begin_staged_era_build", "pravek_ua", prv_encs)
		while diorama.call("step_staged_era_build"):
			pass
		rmap.set_camera_zoom(0.42, true)
		await _wait_frames(6)
		await _save("pravek_settlement_overview")

		var cam := diorama.get("_cam") as Camera3D
		diorama.set_process(false)
		cam.position = Vector3(-27.0, 9.2, 16.5)
		cam.look_at(Vector3(-32.0, 0.8, 2.5), Vector3.UP)
		await _save("pravek_settlement_close")

		diorama.call("release_era_cache")
		rmap.queue_free()
		await _wait_frames(2)

	# --- 2. Ancient Egypt Dunes (P8-28) ---
	if _want("egypt"):
		var rmap := RegionalMap25DScript.new()
		rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(rmap)
		await _wait_frames(2)
		var diorama := rmap.get("_env_diorama") as Node
		var egy_encs := CampaignEncounterAtlas.get_era_encounters("antika")
		rmap.open_region("antika", prof, "en")
		diorama.call("begin_staged_era_build", "antika", egy_encs)
		while diorama.call("step_staged_era_build"):
			pass
		rmap.set_camera_zoom(0.42, true)
		await _wait_frames(6)
		await _save("egypt_dunes_overview")

		var cam := diorama.get("_cam") as Camera3D
		diorama.set_process(false)
		cam.position = Vector3(-56.0, 26.0, 46.0)
		cam.look_at(Vector3(-76.0, 1.8, -14.0), Vector3.UP)
		await _save("egypt_dunes_west")

		diorama.call("release_era_cache")
		rmap.queue_free()
		await _wait_frames(2)

	# --- 3. Egypt vs Prehistoric Opponents & Live Egypt Battle (P8-29) ---
	if _want("char"):
		await _capture_side_by_side_chars()
		var bt: BattleTable3D = BattleTable3DScript.new()
		root.add_child(bt)
		await _wait_frames(3)
		var enc := CampaignEncounterAtlas.get_encounter("antika", 0)
		bt.start_3d_battle(
			{"id": "antika", "name": "Ancient Egypt", "boss": enc.get("stage_name", "Rival")},
			{"name": "Traveler Deck", "cards": []},
			false,
			{"stage_data": enc, "target_score": 80, "player_gold": 100, "profile": prof}
		)
		await _wait_frames(12)
		await _save("egypt_battle_arena_opp")
		bt.queue_free()
		Toon.clear_caches()
		await _wait_frames(3)

	# --- 4. Imperial Rome Buildings & Northern Mountains (P8-31, P8-32) ---
	if _want("rome"):
		var rmap := RegionalMap25DScript.new()
		rmap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(rmap)
		await _wait_frames(2)
		var diorama := rmap.get("_env_diorama") as Node
		var rim_encs := CampaignEncounterAtlas.get_era_encounters("rim")
		rmap.open_region("rim", prof, "en")
		diorama.call("begin_staged_era_build", "rim", rim_encs)
		while diorama.call("step_staged_era_build"):
			pass
		rmap.set_camera_zoom(0.46, true)
		await _wait_frames(6)
		var cam := diorama.get("_cam") as Camera3D
		diorama.set_process(false)

		# Northern mountains + overview
		cam.position = Vector3(2.0, 26.0, 44.0)
		cam.look_at(Vector3(0.0, 5.5, -24.0), Vector3.UP)
		await _save("rome_north_mountains")

		# Bosporus Harbor & Insulae Market close-up
		cam.position = Vector3(-28.0, 11.5, 19.5)
		cam.look_at(Vector3(-31.0, 1.0, 3.0), Vector3.UP)
		await _save("rome_harbor_insulae")

		# Pantheon & Tuscan Villa close-up
		cam.position = Vector3(-18.0, 11.0, 16.5)
		cam.look_at(Vector3(-18.2, 1.2, -0.2), Vector3.UP)
		await _save("rome_pantheon_villa")

		# Aqueduct & Thermae close-up
		cam.position = Vector3(14.0, 12.5, 18.0)
		cam.look_at(Vector3(12.8, 1.2, -1.8), Vector3.UP)
		await _save("rome_thermae_aqueduct")

		diorama.call("release_era_cache")
		rmap.queue_free()
		await _wait_frames(2)

	print("=== CAPTURE PHASE 8 BATCH B DONE ===")
	quit(0)


func _capture_side_by_side_chars() -> void:
	var stage := Node3D.new()
	stage.name = "CharCompareStage"
	root.add_child(stage)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.09, 0.075)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.68, 0.56)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.90, 0.76)
	key.light_energy = 1.65
	key.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
	stage.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.68, 0.78, 0.92)
	fill.light_energy = 0.55
	fill.rotation_degrees = Vector3(-18.0, -145.0, 0.0)
	stage.add_child(fill)

	var egy_ps := load("res://assets/models/opponents/opp_antika.glb") as PackedScene
	var prv_ps := load("res://assets/models/opponents/prv_steppe_scout.glb") as PackedScene
	if egy_ps != null:
		var e_n := egy_ps.instantiate() as Node3D
		e_n.position = Vector3(-0.62, 0.0, 0.0)
		stage.add_child(e_n)
	if prv_ps != null:
		var p_n := prv_ps.instantiate() as Node3D
		p_n.position = Vector3(0.62, 0.0, 0.0)
		stage.add_child(p_n)

	var cam := Camera3D.new()
	cam.fov = 34.0
	stage.add_child(cam)
	cam.position = Vector3(0.0, 0.56, 2.35)
	cam.look_at(Vector3(0.0, 0.48, 0.0), Vector3.UP)
	cam.current = true

	await _save("egypt_vs_pravek_opponents")
	stage.queue_free()
	await _wait_frames(3)
