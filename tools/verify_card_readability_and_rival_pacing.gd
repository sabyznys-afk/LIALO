extends SceneTree

const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const MpBattleTableScript := preload("res://scripts/mp/mp_battle_table_3d.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const SHOTS_DIR := "C:/Users/lostv/.gemini/antigravity/brain/fb23e0e0-e78d-4666-9226-d1abfa3868fa/card_readability_shots"

var _passed := 0
var _failed := 0
var _fails: Array[String] = []


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed + _failed, label])
	else:
		_failed += 1
		_fails.append(label)
		printerr("FAIL [%02d]: %s" % [_passed + _failed, label])


func _init() -> void:
	create_timer(60.0).timeout.connect(func():
		printerr("TIMEOUT: verify_card_readability_and_rival_pacing exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _get_card_face_mat(card_node: Node3D) -> ShaderMaterial:
	if not is_instance_valid(card_node):
		return null
	for ch in card_node.get_children():
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if mi.material_override is ShaderMaterial:
				return mi.material_override as ShaderMaterial
	return null


func _analyze_card_region(img: Image, center_px: Vector2, label: String) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var cx := clampi(int(round(center_px.x)), 40, w - 41)
	var cy := clampi(int(round(center_px.y)), 40, h - 41)
	var lums: Array[float] = []
	var blown := 0
	var total := 0
	for y in range(cy - 48, cy + 33):
		for x in range(cx - 36, cx + 37):
			var c := img.get_pixel(x, y)
			var lum := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			lums.append(lum)
			if c.r > 0.96 and c.g > 0.96 and c.b > 0.96:
				blown += 1
			total += 1
	lums.sort()
	var sum_l := 0.0
	for v in lums:
		sum_l += v
	var mean_l := sum_l / float(maxi(1, total))
	var p10 := lums[int(floor(float(lums.size()) * 0.10))]
	var p90 := lums[int(floor(float(lums.size()) * 0.90))]
	var blown_ratio := float(blown) / float(maxi(1, total))
	var dyn_range := p90 - p10
	print("METRICS [%s]: center=(%d,%d) mean_lum=%.3f p10=%.3f p90=%.3f range=%.3f blown=%.3f" % [
		label, cx, cy, mean_l, p10, p90, dyn_range, blown_ratio
	])
	_check(mean_l >= 0.25 and mean_l <= 0.86, "%s mean luminance readable (%.3f in 0.25..0.86)" % [label, mean_l])
	_check(blown_ratio < 0.08, "%s clipped white ratio < 8%% (%.3f)" % [label, blown_ratio])
	_check(dyn_range >= 0.18, "%s ink-to-parchment contrast >= 0.18 (%.3f)" % [label, dyn_range])


func _capture_shot(file_name: String) -> Image:
	DirAccess.make_dir_recursive_absolute(SHOTS_DIR)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var out_path := SHOTS_DIR + "/" + file_name
	img.save_png(out_path)
	print("Saved GPU shot: %s" % out_path)
	return img


func _run() -> void:
	print("=== VERIFY CARD READABILITY & RIVAL PACING ===")
	UiMotion.set_reduced_motion(false)
	var is_headless := (DisplayServer.get_name() == "headless")

	# 1. SP BattleTable3D shader uniform & discard pile check
	var bt := BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	bt.opts_game_pace = "normal"
	bt.battle_speed_mult = 1.0
	var era_d := {"id": "stredovek", "boss": "Iron Knight", "border_col": Color(0.76, 0.62, 0.30), "glove_col": Color(0.35, 0.26, 0.20)}
	var test_deck := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
	bt.call("start_3d_battle", era_d, test_deck, false, {
		"player_gold": 120,
		"wager_type": "GOLD",
		"campaign_difficulty": "traveler",
		"stage_data": {"stage_idx": 0, "stage_name": "Kutna Hora"},
	})
	await process_frame
	await process_frame

	var test_cards := [
		{"suit": "CERVEN", "rank": "K", "pts": 18, "edition": "NORMAL"},
		{"suit": "ZALUD", "rank": "K", "pts": 18, "edition": "KNIGHT"},
		{"suit": "ZELEN", "rank": "E", "pts": 20, "edition": "MAGE"},
		{"suit": "GULA", "rank": "H", "pts": 16, "edition": "MERCHANT"},
		{"suit": "CERVEN", "rank": "D", "pts": 12, "edition": "THIEF"},
		{"suit": "CERVEN", "rank": "PWR", "pts": 15, "power_id": "SPEC_STORM", "edition": "MAGE"},
	]
	for tc in test_cards:
		var node: Node3D = bt.call("_add_card_mesh_to_discard_pile", tc)
		var mat := _get_card_face_mat(node)
		var tag := "%s_%s_%s" % [str(tc.get("edition", "")), str(tc.get("suit", "")), str(tc.get("rank", ""))]
		_check(mat != null, "SP discard card has ShaderMaterial (%s)" % tag)
		if mat != null:
			var on_t := float(mat.get_shader_parameter("on_table"))
			var hg := float(mat.get_shader_parameter("hover_glow"))
			_check(absf(on_t - 1.0) < 0.01 and absf(hg) < 0.01, "SP discard %s sets on_table=1.0, hover_glow=0.0" % tag)

	# 2. GPU Screenshots & Luminance Analysis (OpenGL 3.3 only)
	if not is_headless:
		for c in bt.discard_pile_root.get_children():
			if not (c is Area3D):
				c.queue_free()
		bt.discard_pile.clear()
		var c_norm := {"suit": "CERVEN", "rank": "K", "pts": 18, "edition": "NORMAL"}
		bt.discard_pile.append(c_norm)
		var norm_node: Node3D = bt.call("_add_card_mesh_to_discard_pile", c_norm)
		norm_node.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		bt.set("intro_animating", false)
		if is_instance_valid(bt.get("intro_banner")):
			(bt.get("intro_banner") as Control).visible = false
		bt.set_camera_view_mode(bt.CameraViewMode.CARDS, true)
		for _f in range(6):
			await process_frame

		var proj_pos := bt.cam.unproject_position(bt.discard_pile_root.global_position)
		var img1 := await _capture_shot("01_sp_discard_normal.png")
		_analyze_card_region(img1, proj_pos, "01_sp_discard_normal")

		# Stress test: Overdrive + 3.6 SpotLight + 6.0 OmniLight directly 0.35m above discard
		bt.overdrive_light_target = 1.55
		bt.overdrive_light_t = 1.0
		if is_instance_valid(bt.table_spot_light):
			bt.table_spot_light.light_energy = 3.6
		var stress_light := OmniLight3D.new()
		stress_light.position = bt.discard_pile_root.global_position + Vector3(0.0, 0.35, 0.0)
		stress_light.light_color = Color(1.0, 0.92, 0.80)
		stress_light.light_energy = 6.0
		stress_light.omni_range = 3.5
		bt.add_child(stress_light)
		for _f in range(5):
			await process_frame
		var img2 := await _capture_shot("02_sp_discard_overdrive_flash.png")
		_analyze_card_region(img2, proj_pos, "02_sp_discard_overdrive_flash")

		# Knight Steel card under same stress light
		norm_node.queue_free()
		var c_knight := {"suit": "ZALUD", "rank": "K", "pts": 18, "edition": "KNIGHT"}
		bt.discard_pile.append(c_knight)
		var k_node: Node3D = bt.call("_add_card_mesh_to_discard_pile", c_knight)
		k_node.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		for _f in range(5):
			await process_frame
		var img3 := await _capture_shot("03_sp_discard_knight_steel.png")
		_analyze_card_region(img3, proj_pos, "03_sp_discard_knight_steel")
		stress_light.queue_free()
		bt.overdrive_light_target = 0.0
		bt.overdrive_light_t = 0.0

	# 3. Live SP Rival Turn Pacing Check (~0.82s thinking pause + ~0.54s throw + beat)
	bt.opts_language = "en"
	bt.opts_game_pace = "normal"
	bt.battle_speed_mult = 1.0
	bt.tutorial_mode = false
	bt.intro_animating = false
	bt.busy_animating = false
	bt.active_suit_id = "CERVEN"
	bt.discard_pile = [{"suit": "CERVEN", "rank": "9", "edition": "NORMAL"}]
	bt.ai_hand = [{"suit": "CERVEN", "rank": "10", "edition": "NORMAL", "pts": 10, "rname": "Hearts 10"}]
	bt.player_hand = [
		{"suit": "CERVEN", "rank": "8", "edition": "NORMAL", "pts": 8},
		{"suit": "ZELEN", "rank": "9", "edition": "NORMAL", "pts": 9},
	]
	bt.opp_item_charges = 0
	var init_disc_sz := bt.discard_pile.size()
	var t0 := Time.get_ticks_msec()
	bt.call("_start_ai_3d_turn")

	await create_timer(0.08).timeout
	var status_at_50ms := str(bt.table_status_label3d.text) if is_instance_valid(bt.table_status_label3d) else ""
	_check(not bt.is_player_turn, "Rival turn locks is_player_turn=false at +80ms")
	_check("thinking" in status_at_50ms.to_lower(), "Status shows rival thinking cue at +80ms ('%s')" % status_at_50ms)

	await create_timer(0.57).timeout
	_check(not bt.is_player_turn, "Rival still thinking at +650ms (turn not prematurely returned)")
	_check(bt.discard_pile.size() == init_disc_sz, "Rival has not yet slammed card during thinking pause at +650ms")

	var elapsed_wait := 0.65
	while not bt.is_player_turn and elapsed_wait < 6.0:
		await create_timer(0.05).timeout
		elapsed_wait += 0.05
	var total_ms := Time.get_ticks_msec() - t0
	print("METRICS [rival_turn_elapsed]: %d ms (is_player_turn=%s, discard_sz=%d)" % [total_ms, str(bt.is_player_turn), bt.discard_pile.size()])
	_check(bt.is_player_turn, "Player turn resumes cleanly after rival turn")
	_check(total_ms >= 1400 and total_ms <= 5500, "Total rival turn duration natural (%d ms in 1400..5500 ms)" % total_ms)

	bt.queue_free()
	await process_frame

	# 4. MP MpBattleTable3D center discard check (+ GPU screenshot)
	var mp := MpBattleTableScript.new()
	root.add_child(mp)
	mp.public_state = {
		"active_suit": "CERVEN",
		"seats": [
			{"seat_idx": 0, "name": "Host", "hp": 120, "max_hp": 120, "shields": 0, "score": 0, "alive": true, "hand_count": 4, "character_id": "CHAR_GUILLOTINE", "is_bot": false},
			{"seat_idx": 1, "name": "Bot", "hp": 120, "max_hp": 120, "shields": 0, "score": 0, "alive": true, "hand_count": 4, "character_id": "CHAR_MONARCH", "is_bot": true},
		],
	}
	await process_frame
	await process_frame
	mp.call("_spawn_center_discard_mesh", {"suit": "CERVEN", "rank": "K", "edition": "NORMAL"})
	await process_frame

	var mp_card_mat: ShaderMaterial = null
	for ch in mp.discard_pile_root.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).material_override is ShaderMaterial:
			mp_card_mat = (ch as MeshInstance3D).material_override as ShaderMaterial
			break
	_check(mp_card_mat != null, "MP center discard has ShaderMaterial")
	if mp_card_mat != null:
		_check(absf(float(mp_card_mat.get_shader_parameter("on_table")) - 1.0) < 0.01, "MP center discard sets on_table=1.0")
	if is_instance_valid(mp.discard_suit_ring_mat):
		_check(mp.discard_suit_ring_mat.emission_energy_multiplier <= 1.0, "MP discard suit ring emission moderated (%.2f)" % mp.discard_suit_ring_mat.emission_energy_multiplier)

	if not is_headless and is_instance_valid(mp.cam):
		for _f in range(5):
			await process_frame
		var mp_proj := mp.cam.unproject_position(mp.discard_pile_root.global_position)
		var img4 := await _capture_shot("04_mp_discard_table.png")
		_analyze_card_region(img4, mp_proj, "04_mp_discard_table")

	mp.queue_free()
	await process_frame

	print("SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	if _failed > 0:
		printerr("FAILURES: ", _fails)
		quit(1)
	quit(0)
