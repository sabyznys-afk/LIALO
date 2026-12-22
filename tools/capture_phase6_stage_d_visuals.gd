extends SceneTree

## Phase 6 Stage D+E Live OpenGL 3.3 (1920x1080) visual capture.
## Saves PNGs to D:\downpour-godot\docs\reports\phase6_screenshots\

const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GraphicsQuality := preload("res://scripts/core/graphics_quality.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const Toon := preload("res://scripts/toon_style.gd")

const OUT_DIR := "res://docs/reports/phase6_screenshots"


func _init() -> void:
	create_timer(110.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: capture_phase6_stage_d_visuals.gd")
		quit(124)
	)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _save(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		var full := ProjectSettings.globalize_path("%s/%s" % [OUT_DIR, fname])
		img.save_png(full)
		print("SAVED %s (%dx%d)" % [fname, img.get_width(), img.get_height()])


func _settle_eye_level(bt: BattleTable3D, pos: Vector3, rot_deg: Vector3, fov: float = 68.0) -> void:
	if bt.intro_seq_tween and bt.intro_seq_tween.is_valid():
		bt.intro_seq_tween.kill()
	bt.set_camera_view_mode(bt.CameraViewMode.CARDS, false)
	bt.intro_animating = true
	bt.busy_animating = false
	if is_instance_valid(bt.intro_title_grp):
		bt.intro_title_grp.visible = false
	if is_instance_valid(bt.player_hand_anchor):
		bt.player_hand_anchor.position = bt.HAND_POS_TUCKED
	bt.cards_tucked = true
	bt.cam.fov = fov
	bt.cam.position = pos
	bt.cam.rotation_degrees = rot_deg


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	await _wait_frames(4)

	var bt: BattleTable3D = BattleTable3DScript.new()
	bt.apply_graphics_quality(GraphicsQuality.get_preset_config("high"))
	root.add_child(bt)
	await _wait_frames(6)

	var deck := {"name": "Traveler Deck", "cards": []}
	var prof := LialoCatalog.get_default_profile()

	# 1. Prehistoric Ukraine: timber/hide table + campfire flames/smoke + green odor wisps + tent background
	var prv_enc := CampaignEncounterAtlas.get_encounter("pravek_ua", 0)
	bt.start_3d_battle({"id": "pravek_ua", "name": "Prehistoric Ukraine", "boss": prv_enc.get("stage_name", "Scout")}, deck, false, {"stage_data": prv_enc, "target_score": 80, "player_gold": 100, "profile": prof})
	_settle_eye_level(bt, Vector3(0.0, 1.78, 1.56), Vector3(-22.0, 0.0, 0.0), 72.0)
	await _wait_frames(32)
	await _save("d_battle_pravek_table_campfire.png")

	# Two distinct idle animation timestamps on the Prehistoric opponent (eye-level bust + wisps + campfire)
	_settle_eye_level(bt, Vector3(0.0, 1.50, 1.02), Vector3(-11.0, 0.0, 0.0), 62.0)
	var pres := bt._opp_presenter()
	var st_enum := preload("res://scripts/presentation/character_presentation_state.gd").State
	var t_sim := 0.2
	for _i in range(8):
		t_sim += 0.06
		pres.tick(0.06, t_sim)
	await _wait_frames(10)
	await _save("d_opp_pravek_idle_a.png")
	for _i in range(38):
		t_sim += 0.09
		pres.tick(0.09, t_sim)
	await _wait_frames(14)
	await _save("d_opp_pravek_idle_b.png")

	# Card-play lunge + visible reaching hand pose
	pres.request(st_enum.ATTACK, 0.5)
	for _i in range(5):
		t_sim += 0.05
		pres.tick(0.05, t_sim)
	if is_instance_valid(bt.opp_glove_right_mesh):
		bt.opp_glove_right_mesh.visible = true
		bt.opp_glove_right_mesh.position = Vector3(0.08, 0.14, 0.42)
		bt.opp_glove_right_mesh.rotation_degrees = Vector3(12.0, -168.0, 10.0)
	await _wait_frames(6)
	await _save("d_opp_pravek_cardplay.png")

	# King-card slam high reach pose (golden throw arc showcase)
	pres.request(st_enum.ATTACK, 0.65)
	for _i in range(6):
		t_sim += 0.04
		pres.tick(0.04, t_sim)
	if is_instance_valid(bt.opp_glove_right_mesh):
		bt.opp_glove_right_mesh.visible = true
		bt.opp_glove_right_mesh.position = Vector3(0.02, 0.28, 0.52)
		bt.opp_glove_right_mesh.rotation_degrees = Vector3(-18.0, -172.0, 4.0)
	_settle_eye_level(bt, Vector3(0.18, 1.56, 1.24), Vector3(-16.0, 7.0, 0.0), 66.0)
	await _wait_frames(8)
	await _save("d_opp_pravek_king_slam.png")
	if is_instance_valid(bt.opp_glove_right_mesh):
		bt.opp_glove_right_mesh.visible = false
		bt.opp_glove_right_mesh.position = Vector3(0.27, -0.04, -0.02)

	# 2. Ancient Egypt battle table + sandstone temple background
	var eg_enc := CampaignEncounterAtlas.get_encounter("antika", 0)
	bt.start_3d_battle({"id": "antika", "name": "Ancient Egypt", "boss": eg_enc.get("stage_name", "Scribe")}, deck, false, {"stage_data": eg_enc, "target_score": 80, "player_gold": 100, "profile": prof})
	_settle_eye_level(bt, Vector3(0.0, 1.78, 1.56), Vector3(-22.0, 0.0, 0.0), 72.0)
	await _wait_frames(24)
	await _save("d_battle_egypt_table.png")

	# 3. Imperial Rome battle table + Praetorium atrium background
	var rm_enc := CampaignEncounterAtlas.get_encounter("rim", 0)
	bt.start_3d_battle({"id": "rim", "name": "Imperial Rome", "boss": rm_enc.get("stage_name", "Centurion")}, deck, false, {"stage_data": rm_enc, "target_score": 80, "player_gold": 100, "profile": prof})
	_settle_eye_level(bt, Vector3(0.0, 1.78, 1.56), Vector3(-22.0, 0.0, 0.0), 72.0)
	await _wait_frames(24)
	await _save("d_battle_rome_table.png")

	bt.queue_free()
	Toon.clear_caches()
	await _wait_frames(2)
	print("DONE capture_phase6_stage_d_visuals.gd")
	quit(0)
