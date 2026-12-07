extends SceneTree
## v0.5.0 Phase 5 Task 3 — real-GPU (OpenGL 3.3) captures of character state transitions
## at 1366x768 and 1920x1080, singleplayer and multiplayer. Each line printed with a frame
## records the character state at the moment of capture.
## Run: godot --rendering-driver opengl3 --path . -s res://tools/capture_v050_character_state_gpu.gd

const OUT_DIR := "res://screenshots/v050_phase5_task3"
const SIZES := [Vector2i(1366, 768), Vector2i(1920, 1080)]

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const BattleTable := preload("res://scripts/battle_table_3d.gd")
const MpTable := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpAuthority := preload("res://scripts/mp/mp_authority.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const CS := preload("res://scripts/presentation/character_presentation_state.gd")
const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")

var _size_tag: String = ""


func _init() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_v050_character_state_gpu.gd requires --rendering-driver opengl3 (not --headless)")
		quit(2)
		return
	AudioServer.set_bus_mute(0, true)
	create_timer(800.0).timeout.connect(func():
		push_error("TIMEOUT: capture_v050_character_state_gpu.gd exceeded 800s")
		quit(124)
	)
	call_deferred("_run")


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _snap(name: String, note: String = "") -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for hidden_owner in root.get_children():
		if hidden_owner.get_node_or_null("ReviewCam") != null and not name.begins_with("sp00"):
			_hide_hud(hidden_owner)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img == null:
		push_error("No frame for " + name)
		return
	var file := "%s_%s.png" % [name, _size_tag]
	img.save_png(ProjectSettings.globalize_path(OUT_DIR + "/" + file))
	print("CAPTURE %s %dx%d | %s" % [file, img.get_width(), img.get_height(), note])


func _run() -> void:
	LialoI18n.set_language("en")
	print("RENDERER: %s / %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	for size in SIZES:
		_size_tag = "%dx%d" % [size.x, size.y]
		var only_size := OS.get_environment("LIALO_CAPTURE_SIZE")
		if only_size != "" and only_size != _size_tag:
			continue
		root.size = size
		UiMotion.set_reduced_motion(false)
		if OS.get_environment("LIALO_CAPTURE_ONLY") != "mp_closeup":
			await _capture_singleplayer()
			await _capture_archetypes()
			await _capture_multiplayer()
		await _capture_multiplayer_closeup()
	UiMotion.set_reduced_motion(false)
	print("TASK3_GPU_CAPTURES_COMPLETE")
	quit(0)


# --- Singleplayer --------------------------------------------------------------

func _start_sp(bt: Node3D) -> void:
	var prof := Catalog.get_default_profile()
	var deck := {"id": "CERVEN", "name": "Hearts", "back_tex": "res://assets/table/card_back.png"}
	var era := {"id": "stredovek", "name": "Medieval Bohemia", "suit": "CERVEN", "target": 320}
	bt.start_3d_battle(era, deck, false, {
		"stage_data": {"stage_idx": 3, "city_name": "Prague Castle", "boss_mod": "ROYAL_DECREE"},
		"target_score": 320, "profile": prof, "language": "en",
	})
	await _wait(2.5)
	bt.intro_animating = false
	bt.busy_animating = false
	bt.is_player_turn = true
	await _wait(1.0)


## The gameplay camera shows little of the rival, so pose review uses its own camera with
## the HUD hidden. The game camera and its behaviour are left alone.
func _use_review_camera(bt: Node3D) -> void:
	var review := bt.get_node_or_null("ReviewCam") as Camera3D
	if review == null:
		review = Camera3D.new()
		review.name = "ReviewCam"
		bt.add_child(review)
		review.look_at_from_position(bt.to_global(Vector3(0.0, 1.62, 0.25)), bt.to_global(Vector3(0.0, 1.36, -1.52)))
		review.fov = 52.0
	review.make_current()
	_hide_hud(bt)


func _hide_hud(node: Node) -> void:
	for child in node.find_children("*", "CanvasLayer", true, false):
		(child as CanvasLayer).visible = false
	if is_instance_valid(node.get("hud_root")):
		(node.get("hud_root") as CanvasItem).visible = false


func _sp_note(bt: Node3D) -> String:
	var s: int = bt.get_presentation_director().get_character_state(bt._sp_opp_actor_id())
	var r: Node3D = bt.opp_silhouette_root
	return "state=%s root_pos=%s root_rot=%s root_scale=%s" % [CS.state_name(s), r.position.snappedf(0.001), r.rotation_degrees.snappedf(0.1), r.scale.snappedf(0.001)]


func _capture_singleplayer() -> void:
	var bt: Node3D = BattleTable.new()
	root.add_child(bt)
	await _start_sp(bt)
	var dir: Node = bt.get_presentation_director()
	await _snap("sp00_gameplay_view", _sp_note(bt))
	_use_review_camera(bt)
	await _wait(0.3)
	await _snap("sp01_idle", _sp_note(bt))

	bt.opp_play_anim_t = 1.0
	await _wait(0.22)
	await _snap("sp02_attack", _sp_note(bt))

	bt.opp_play_anim_t = 1.0
	await _wait(0.12)
	bt._trigger_boss_recoil_stagger(true)
	await _wait(0.16)
	await _snap("sp03_attack_interrupted_by_hit", _sp_note(bt))

	bt.ai_shields = 20
	bt._apply_hp_damage(false, 3, "QA")
	await _wait(0.28)
	await _snap("sp04_hit_interrupted_by_parry", _sp_note(bt))
	await _wait(0.8)

	for i in range(14):
		match i % 3:
			0: bt.opp_play_anim_t = 1.0
			1: bt._trigger_boss_recoil_stagger(i % 2 == 0)
			2: dir.submit_event(dir.make_event("interruption", "player", bt._sp_opp_actor_id()))
		await _wait(0.05)
	await _wait(1.6)
	await _snap("sp05_settled_after_rapid_changes", _sp_note(bt))

	UiMotion.set_reduced_motion(true)
	await _wait(0.3)
	await _snap("sp06_reduced_motion_idle", _sp_note(bt))
	bt._trigger_boss_recoil_stagger(true)
	await _wait(0.15)
	await _snap("sp07_reduced_motion_hit", _sp_note(bt))
	await _wait(0.6)
	UiMotion.set_reduced_motion(false)
	await _wait(0.4)

	# Attack interrupted by the rival's own victory (player defeated).
	bt.opp_play_anim_t = 1.0
	await _wait(0.1)
	bt._show_defeat_summary_overlay(false, 0)
	await _wait(0.9)
	await _snap("sp08_attack_to_rival_victory", _sp_note(bt))

	# Attack interrupted by the rival's defeat, with the execution collapse.
	await _start_sp(bt)
	_use_review_camera(bt)
	bt.opp_play_anim_t = 1.0
	await _wait(0.1)
	bt._play_sword_execution_finisher(true)
	bt._show_victory_summary_overlay(0, 0, 12.0)
	await _wait(0.5)
	await _snap("sp09_attack_to_rival_defeat_before_impact", _sp_note(bt))
	var waited := 0.0
	while bt._opp_presenter().get_root_owner() != &"finisher" and waited < 8.0:
		await _wait(0.05)
		waited += 0.05
	await _wait(0.4)
	await _snap("sp10_finisher_collapse_owns_root", _sp_note(bt) + " root_owner=%s" % bt._opp_presenter().get_root_owner())

	# Leave the scene mid-collapse, come back: nothing partial may survive.
	bt.set_active(false)
	var left_note := _sp_note(bt)
	bt.set_active(true)
	bt.victory_summary_overlay.visible = false
	bt.opp_silhouette_root.visible = true
	bt.finisher_anim_active = false
	await _start_sp(bt)
	_use_review_camera(bt)
	await _wait(0.3)
	await _snap("sp11_after_exit_mid_collapse", "at_exit: %s | after_reentry: %s" % [left_note, _sp_note(bt)])
	bt.queue_free()
	await _wait(0.3)


## One opponent per motion archetype, each in every reaction (Phase 5 blueprint QA).
func _capture_archetypes() -> void:
	var picks := [
		["spectral_sage", "stredovek", 0, true],
		["scholar_mystic", "antika", 0, false],
		["imperial_sovereign", "rim", 3, false],
		["martial_vanguard", "stredovek", 0, false],
		["corsair_trickster", "objavy", 0, false],
		["syndicate_fixer", "prohibicia", 0, false],
	]
	var bt: Node3D = BattleTable.new()
	root.add_child(bt)
	var prof := Catalog.get_default_profile()
	var deck := {"id": "CERVEN", "name": "Hearts", "back_tex": "res://assets/table/card_back.png"}
	for pick in picks:
		var loadout := {"stage_data": {"stage_idx": pick[2]}, "target_score": 240, "profile": prof, "language": "en"}
		if pick[3]:
			loadout = {"tutorial_lesson_id": "PRACTICE_DUEL", "target_score": 240, "profile": prof, "language": "en"}
		bt.start_3d_battle({"id": pick[1], "name": pick[1], "suit": "CERVEN", "target": 240}, deck, false, loadout)
		await _wait(2.5)
		bt.intro_animating = false
		bt.busy_animating = false
		bt.is_player_turn = true
		_use_review_camera(bt)
		await _wait(0.8)
		var pres: RefCounted = bt._opp_presenter()
		var tag: String = "arch_%s" % pick[0]
		await _snap(tag + "_1idle", "char=%s archetype=%s" % [bt._opp_char_id, MotionProfiles.get_archetype(bt._opp_char_id)])
		for row in [["_2attack", CS.State.ATTACK, 0.22], ["_3hit", CS.State.HIT, 0.14], ["_4parry", CS.State.PARRY, 0.3], ["_5defeat", CS.State.DEFEAT, 0.7]]:
			bt.get_presentation_director().advance_scene_generation()
			pres.request(row[1], 0.82 if row[1] == CS.State.HIT else -1.0)
			await _wait(row[2])
			await _snap(tag + row[0], _sp_note(bt))
	bt.queue_free()
	await _wait(0.3)


# --- Multiplayer ----------------------------------------------------------------

func _mp_note(tbl: Node3D) -> String:
	var parts: Array[String] = []
	for si in range(4):
		parts.append("seat%d=%s" % [si, CS.state_name(tbl.get_presentation_director().get_character_state("seat_%d" % si))])
	return " ".join(parts)


## Banners and the automatic top-down camera would hide the characters under review.
func _clear_view(tbl: Node3D) -> void:
	tbl._top_down_auto_timer = 0.0
	if is_instance_valid(tbl.calligraphic_banner_grp):
		tbl.calligraphic_banner_grp.visible = false
	if is_instance_valid(tbl.round_transition_ribbon):
		tbl.round_transition_ribbon.visible = false


func _capture_multiplayer() -> void:
	var tbl: Node3D = MpTable.new()
	root.add_child(tbl)
	await _wait(0.3)
	tbl.my_seat = 0
	var auth := MpAuthority.new()
	auth.broadcast_vfx_event.connect(tbl._on_vfx_event)
	auth.broadcast_public_state.connect(tbl._on_public_state)
	auth.match_finished.connect(tbl._on_match_ended)
	auth.setup_match([
		{"peer_id": 1, "name": "Host", "is_bot": false, "deck_cfg": {"char_id": "CHAR_GUILLOTINE"}},
		{"peer_id": 2, "name": "Monarch", "is_bot": false, "deck_cfg": {"char_id": "CHAR_MONARCH"}},
		{"peer_id": 3, "name": "Jester", "is_bot": false, "deck_cfg": {"char_id": "CHAR_JESTER"}},
		{"peer_id": 4, "name": "Mist", "is_bot": false, "deck_cfg": {"char_id": "CHAR_MISTBLADE"}},
	], {"game_mode": MpConfig.GAME_MODE_FFA})
	auth.turn_seat = 2
	auth._sync_all()
	await _wait(1.8)
	_clear_view(tbl)
	await _wait(0.3)
	await _snap("mp01_idle_and_thinking", _mp_note(tbl))

	auth._emit_vfx_event({"type": "CARD_PLAY", "from_seat": 2, "to_seat": 1, "cards": [{"rank": "10", "suit": "CERVEN"}], "dmg": 10, "combo_label": "Slam"})
	_clear_view(tbl)
	await _wait(0.16)
	_clear_view(tbl)
	await _snap("mp02_attack_and_hit", _mp_note(tbl))
	await _wait(1.0)

	auth._emit_vfx_event({"type": "CARD_PLAY", "from_seat": 2, "to_seat": 3, "cards": [{"rank": "E", "suit": "CERVEN"}], "dmg": 20, "combo_label": "Slam"})
	await _wait(0.08)
	auth._open_parry_window(2, 3, "EXECUTION", 999, [], true)
	_clear_view(tbl)
	await _wait(0.5)
	_clear_view(tbl)
	await _snap("mp03_hit_interrupted_by_parry", _mp_note(tbl))

	auth._finalize_pending_parry_execution()
	auth._sync_all()
	_clear_view(tbl)
	await _wait(1.6)
	_clear_view(tbl)
	await _snap("mp04_eliminated_seat_defeat", _mp_note(tbl))

	UiMotion.set_reduced_motion(true)
	auth._emit_vfx_event({"type": "BLOOD_DRAW", "seat": 1, "count": 2, "dmg": 8})
	_clear_view(tbl)
	await _wait(0.15)
	await _snap("mp05_reduced_motion_hit", _mp_note(tbl))
	await _wait(0.6)
	UiMotion.set_reduced_motion(false)
	await _wait(0.6)

	for si in [0, 1, 3]:
		auth.seats[si]["alive"] = false
		auth.seats[si]["hp"] = 0
	auth._check_match_winner()
	await _wait(1.4)
	_clear_view(tbl)
	if is_instance_valid(tbl.victory_panel):
		tbl.victory_panel.visible = false
	await _wait(0.2)
	await _snap("mp06_outcome_poses", _mp_note(tbl) + " (result panel hidden for review)")

	tbl.queue_free()
	await _wait(0.3)


## Close view of one far seat with HUD, nameplates and VFX out of the way, to check that
## every state keeps the assembled rig intact.
func _capture_multiplayer_closeup() -> void:
	var tbl: Node3D = MpTable.new()
	root.add_child(tbl)
	await _wait(0.3)
	tbl.my_seat = 0
	var auth := MpAuthority.new()
	auth.broadcast_public_state.connect(tbl._on_public_state)
	auth.setup_match([
		{"peer_id": 1, "name": "Host", "is_bot": false, "deck_cfg": {"char_id": "CHAR_GUILLOTINE"}},
		{"peer_id": 2, "name": "Monarch", "is_bot": false, "deck_cfg": {"char_id": "CHAR_MONARCH"}},
	], {"game_mode": MpConfig.GAME_MODE_FFA})
	auth.turn_seat = 0
	auth._sync_all()
	await _wait(1.5)
	var seat_root: Node3D = tbl.seat_nodes[1]["root"]
	var focus := seat_root.global_position + Vector3(0.0, 0.34, 0.0)
	var toward_table := Vector3(-seat_root.global_position.x, 0.0, -seat_root.global_position.z).normalized()
	var side := toward_table.cross(Vector3.UP)
	var review := Camera3D.new()
	tbl.add_child(review)
	review.fov = 46.0
	review.look_at_from_position(focus + toward_table * 1.05 + side * 0.55 + Vector3(0.0, 0.22, 0.0), focus)
	review.make_current()
	_hide_hud(tbl)
	var dir: Node = tbl.get_presentation_director()
	var pres: RefCounted = dir.get_character("seat_1")
	for row in [["1idle", -1, 0.4], ["2attack", CS.State.ATTACK, 0.22], ["3hit", CS.State.HIT, 0.2], ["4parry", CS.State.PARRY, 0.4], ["5victory", CS.State.VICTORY, 0.8], ["6defeat", CS.State.DEFEAT, 0.8]]:
		dir.advance_scene_generation()
		if row[1] >= 0:
			pres.request(row[1], 0.82 if row[1] == CS.State.HIT else -1.0)
		await _wait(row[2])
		_hide_hud(tbl)
		await _snap("mpclose_" + row[0], "state=%s" % CS.state_name(pres.fsm.state))
	tbl.queue_free()
	await _wait(0.3)
