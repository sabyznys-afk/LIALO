extends SceneTree
## v0.5.0 Phase 5 Task 3 — character state ownership and presentation integration.
## Singleplayer checks drive real BattleTable3D entry points; multiplayer checks wire a
## real host MpAuthority into a real MpBattleTable3D. Frames are stepped by calling the
## tables' own _process with chosen deltas, so timing assertions are deterministic.

const BattleTable := preload("res://scripts/battle_table_3d.gd")
const MpTable := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpAuthority := preload("res://scripts/mp/mp_authority.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const Presenter := preload("res://scripts/presentation/character_presenter.gd")
const CS := preload("res://scripts/presentation/character_presentation_state.gd")
const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(msg)
		printerr("[VERIFY_V050_CHARACTER_STATE FAIL] " + msg)


func _initialize() -> void:
	create_timer(110.0).timeout.connect(func():
		UiMotion.set_reduced_motion(false)
		Engine.time_scale = 1.0
		printerr("TIMEOUT: verify_v050_character_state exceeded 110s")
		quit(124)
	)
	print("=== LIALO v0.5.0 Phase 5 Task 3: Character State Ownership Suite ===")
	call_deferred("_run_all")


func _run_all() -> void:
	UiMotion.set_reduced_motion(false)
	_test_transitions_and_priority()
	await _test_sp_states_and_events()
	await _test_sp_interruption_and_restoration()
	await _test_sp_repeats_and_stale_generations()
	await _test_sp_reduced_motion()
	await _test_sp_finisher_lifecycle_and_scene_exit()
	await _test_frame_rate_independence()
	await _test_mp_integration_and_authority()
	await _test_mp_reduced_motion_generation_and_exit()
	UiMotion.set_reduced_motion(false)
	Engine.time_scale = 1.0

	print("VERIFY_V050_CHARACTER_STATE_SUMMARY: %d passed, %d failed" % [_passed, _failed])
	if _failed > 0:
		for f in _failures:
			print("  FAIL: " + f)
		quit(1)
	else:
		print("ALL_V050_CHARACTER_STATE_PASS (%d checks, 0 failures)" % _passed)
		quit(0)


# --- 2, 3: transition rules and priority ------------------------------------

func _test_transitions_and_priority() -> void:
	var S := CS.State
	var m := CS.new()
	_check(m.state == S.IDLE, "2a. A new character starts IDLE")
	_check(m.request(S.THINKING) and m.state == S.THINKING, "2b. IDLE -> THINKING is valid")
	_check(m.request(S.ATTACK) and m.state == S.ATTACK, "2c. THINKING -> ATTACK is valid")
	_check(not m.set_base(S.IDLE) and m.state == S.ATTACK, "2d. A base change does not cut off a reaction")
	m.advance(CS.ATTACK_SEC)
	_check(m.state == S.IDLE, "2e. A finished reaction resumes the latest base state")
	_check(not m.request(-1) and not m.request(99) and m.state == S.IDLE, "2f. Unknown states are rejected")
	_check(not m.set_base(S.HIT), "2g. Only IDLE/THINKING can be a base state")

	# Expected acceptance of (running reaction -> requested reaction), written out explicitly.
	var expected := [
		[S.ATTACK, S.ATTACK, true], [S.ATTACK, S.HIT, true], [S.ATTACK, S.PARRY, true],
		[S.HIT, S.ATTACK, false], [S.HIT, S.HIT, true], [S.HIT, S.PARRY, true],
		[S.PARRY, S.ATTACK, false], [S.PARRY, S.HIT, true], [S.PARRY, S.PARRY, true],
	]
	for row in expected:
		var f := CS.new()
		f.request(row[0])
		var got: bool = f.request(row[1])
		_check(got == row[2], "3a. %s -> %s accepted=%s" % [CS.state_name(row[0]), CS.state_name(row[1]), row[2]])
		_check(f.state == (row[1] if row[2] else row[0]), "3b. %s -> %s leaves the right state" % [CS.state_name(row[0]), CS.state_name(row[1])])

	for terminal in [S.VICTORY, S.DEFEAT]:
		var f := CS.new()
		f.request(S.HIT)
		_check(f.request(terminal) and f.state == terminal, "3c. %s interrupts a running reaction" % CS.state_name(terminal))
		for later in [S.ATTACK, S.HIT, S.PARRY, S.VICTORY, S.DEFEAT, S.IDLE, S.THINKING]:
			f.request(later)
			f.advance(5.0)
			_check(f.state == terminal, "2h. %s stays locked against %s" % [CS.state_name(terminal), CS.state_name(later)])
		f.reset()
		_check(f.state == S.IDLE and not f.is_terminal(), "2i. reset() releases the %s lock" % CS.state_name(terminal))

	var e := CS.new()
	e.request(S.HIT)
	e.set_eliminated(true)
	_check(e.state == S.HIT, "2j. Elimination lets the killing HIT play out")
	_check(not e.request(S.ATTACK) and not e.request(S.VICTORY), "2k. An eliminated seat takes no new reaction or VICTORY")
	e.advance(1.0)
	_check(e.state == S.DEFEAT, "2l. The eliminated seat then rests in DEFEAT")
	e.set_eliminated(false)
	_check(e.state == S.IDLE, "2m. A restored seat returns to its base state")

	var ep := CS.new()
	ep.request(S.ATTACK)
	var captured: int = ep.epoch
	ep.request(S.HIT)
	_check(not ep.is_current(captured), "4a. An interrupted state's epoch is stale")


# --- Singleplayer helpers ----------------------------------------------------

func _new_sp() -> Node3D:
	var tbl: Node3D = BattleTable.new()
	root.add_child(tbl)
	await process_frame
	tbl.set_process(false)
	tbl.is_player_turn = true
	tbl.intro_animating = false
	return tbl


func _sp_presenter(tbl: Node3D) -> Presenter:
	return tbl.get_presentation_director().get_character(tbl._sp_opp_actor_id())


func _sp_state(tbl: Node3D) -> int:
	return tbl.get_presentation_director().get_character_state(tbl._sp_opp_actor_id())


func _step(tbl: Node, seconds: float, fps: float = 60.0) -> void:
	var dt := 1.0 / fps
	for _i in range(int(round(seconds * fps))):
		tbl._process(dt)


func _rig_nodes(tbl: Node3D) -> Array:
	var out: Array = []
	for n in [tbl.opp_torso_node, tbl.opp_head_node, tbl.opp_arm_left_node, tbl.opp_arm_right_node]:
		if is_instance_valid(n):
			out.append(n)
	return out


func _transforms(nodes: Array) -> Array:
	var out: Array = []
	for n in nodes:
		out.append([n.position, n.rotation_degrees, n.scale])
	return out


func _same(a: Array, b: Array, tol: float = 0.0005) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		for j in range(3):
			if (a[i][j] as Vector3).distance_to(b[i][j] as Vector3) > tol:
				return false
	return true


func _is_canonical(nodes: Array) -> bool:
	for n in nodes:
		var canon: Array = n.get_meta(Presenter.CANON_META, [])
		if canon.is_empty() or not _same(_transforms([n]), [canon]):
			return false
	return not nodes.is_empty()


func _root_at_home(tbl: Node3D) -> bool:
	var r: Node3D = tbl.opp_silhouette_root
	return r.position.distance_to(BattleTable.OPP_ROOT_HOME) < 0.001 and r.rotation_degrees.length() < 0.01


# --- 1, 10: every state through real singleplayer entry points ----------------

func _test_sp_states_and_events() -> void:
	var S := CS.State
	var tbl := await _new_sp()
	var pres := _sp_presenter(tbl)
	_check(pres != null and pres.has_rig() and not _rig_nodes(tbl).is_empty(), "1a. BattleTable3D registers the built rival rig with its director")
	if pres == null:
		tbl.queue_free()
		return

	var poses := {}
	var sample := func(label: String):
		pres.preview_pose(0.0, 2.0)
		pres.settle()
		poses[label] = _transforms(_rig_nodes(tbl) + [tbl.opp_silhouette_root])

	_step(tbl, 0.1)
	_check(_sp_state(tbl) == S.IDLE, "1b. SP IDLE on the player's turn")
	sample.call("IDLE")

	tbl.is_player_turn = false
	_step(tbl, 0.1)
	_check(_sp_state(tbl) == S.THINKING, "1c. SP THINKING on the rival's turn (no premature attack)")
	sample.call("THINKING")

	tbl.ai_hand = [{"suit": "CERVEN", "rank": "8", "pts": 8, "edition": "NORMAL", "rname": "Eight"},
		{"suit": "ZALUD", "rank": "9", "pts": 9, "edition": "NORMAL", "rname": "Nine"}]
	tbl.discard_pile = [{"suit": "CERVEN", "rank": "9", "pts": 9, "edition": "NORMAL"}]
	tbl._apply_ai_card_play_state(0)
	_check(_sp_state(tbl) == S.ATTACK, "1d. SP ATTACK when the rival actually commits a card")
	pres.fsm.advance(CS.ATTACK_SEC * 0.5)
	sample.call("ATTACK")

	tbl.ai_hp = 50
	tbl.ai_shields = 0
	tbl.tutorial_mode = false
	tbl._apply_hp_damage(false, 2, "test")
	_check(_sp_state(tbl) == S.HIT, "1e. SP HIT when the rival loses HP")
	pres.fsm.advance(0.1)
	sample.call("HIT")

	tbl.ai_shields = 10
	var hp_before: int = tbl.ai_hp
	var taken: int = tbl._apply_hp_damage(false, 3, "test")
	_check(taken == 0 and tbl.ai_hp == hp_before, "11a. Gameplay result of a shield block is unchanged")
	_check(_sp_state(tbl) == S.PARRY, "1f. SP PARRY when the rival's shield blocks the whole strike")
	pres.fsm.advance(0.2)
	sample.call("PARRY")

	tbl._show_defeat_summary_overlay(false, 0)
	_check(_sp_state(tbl) == S.VICTORY, "1g. SP rival VICTORY is immediate on the player's defeat, before the overlay delay")
	sample.call("VICTORY")

	tbl.get_presentation_director().advance_scene_generation()
	tbl._show_victory_summary_overlay(0, 0, 0.05)
	_check(_sp_state(tbl) == S.DEFEAT, "1h. SP rival DEFEAT on the player's victory")
	sample.call("DEFEAT")

	for label in ["THINKING", "ATTACK", "HIT", "PARRY", "VICTORY", "DEFEAT"]:
		_check(poses.has(label) and not _same(poses[label], poses["IDLE"], 0.002), "1i. %s is visibly different from IDLE" % label)
	_check(not _same(poses["PARRY"], poses["HIT"], 0.002), "1j. PARRY and HIT read differently")

	# Regression: an early "hit" must not shut out every later "card_play".
	tbl.get_presentation_director().advance_scene_generation()
	tbl._trigger_boss_recoil_stagger(false)
	var res: Dictionary = tbl._submit_sp_presentation_event("card_play", tbl._sp_opp_actor_id(), "player", {}, {}, "combat_action")
	_check(bool(res.get("accepted", false)), "6a. A card play after a hit is still accepted by the director")
	_check(tbl.get_presentation_director().get_active_event_ids().is_empty(), "6b. Singleplayer events do not stay open")

	tbl.queue_free()
	await process_frame


# --- 4, 5: interruption and canonical restoration ----------------------------

func _test_sp_interruption_and_restoration() -> void:
	var S := CS.State
	var tbl := await _new_sp()
	var pres := _sp_presenter(tbl)
	var opp: String = tbl._sp_opp_actor_id()

	# Attack interrupted by a hit.
	tbl.opp_play_anim_t = 1.0
	_step(tbl, 0.1)
	var attack_epoch: int = pres.fsm.epoch
	tbl._trigger_boss_recoil_stagger(true)
	_check(_sp_state(tbl) == S.HIT and tbl.opp_play_anim_t == 0.0, "4b. HIT supersedes a running ATTACK")
	_check(not pres.fsm.is_current(attack_epoch), "4c. The superseded attack epoch is invalid")
	var flash: Tween = tbl._opp_hit_flash_tween
	_check(tbl.opp_shake_time > 0.0, "4d. Hit shake is running")

	# Hit interrupted by a parry: the hit's temporary effects must stop.
	tbl.ai_shields = 10
	tbl.tutorial_mode = false
	tbl._apply_hp_damage(false, 2, "test")
	_check(_sp_state(tbl) == S.PARRY and tbl.opp_recoil_time == 0.0, "4e. PARRY supersedes a running HIT")
	_check(tbl.opp_shake_time == 0.0, "4f. The interrupted hit's shake is cancelled")
	_check(flash == null or not flash.is_valid(), "4g. The interrupted hit's flash tween is killed")

	# A second hit never stacks a second flash tween.
	tbl._trigger_boss_recoil_stagger(false)
	var first: Tween = tbl._opp_hit_flash_tween
	tbl._trigger_boss_recoil_stagger(false)
	_check(first == null or not first.is_valid(), "6c. A repeated hit replaces the previous flash tween")

	# Attack interrupted by the outcome.
	tbl.get_presentation_director().advance_scene_generation()
	tbl.opp_play_anim_t = 1.0
	_step(tbl, 0.1)
	tbl._show_victory_summary_overlay(0, 0, 0.05)
	_check(_sp_state(tbl) == S.DEFEAT and tbl.opp_play_anim_t == 0.0, "4h. The outcome supersedes a running ATTACK")
	tbl.opp_shake_time = 0.0
	tbl._trigger_boss_recoil_stagger(true)
	_check(_sp_state(tbl) == S.DEFEAT and tbl.opp_recoil_time == 0.0, "4i. A late hit cannot disturb the outcome")
	_check(tbl.opp_shake_time == 0.0, "4j. A rejected hit starts no shake")

	# Chaotic sequence, then lifecycle reset: authored transforms must come back exactly.
	tbl.get_presentation_director().advance_scene_generation()
	for i in range(12):
		match i % 4:
			0: tbl.opp_play_anim_t = 1.0
			1: tbl._trigger_boss_recoil_stagger(i % 8 == 1)
			2: tbl.get_presentation_director().submit_event(tbl.get_presentation_director().make_event("parry_deflect", opp, "player"))
			3: tbl.get_presentation_director().submit_event(tbl.get_presentation_director().make_event("interruption", "player", opp))
		_step(tbl, 0.05)
	tbl.get_presentation_director().advance_scene_generation()
	_check(_is_canonical(_rig_nodes(tbl)), "5a. Every pivot returns to its authored transform after interruptions")
	_check(_root_at_home(tbl), "5b. The rival root returns home after interruptions")

	# Reactions that simply expire settle back to the idle pose, with no drift.
	pres.preview_pose(0.0, 3.0)
	pres.settle()
	var idle_before := _transforms(_rig_nodes(tbl))
	for _i in range(10):
		tbl._trigger_boss_recoil_stagger(true)
		_step(tbl, 0.03)
	_step(tbl, 1.5)
	_check(_sp_state(tbl) == S.IDLE, "5c. Reactions expire back to IDLE")
	pres.preview_pose(0.0, 3.0)
	pres.settle()
	_check(_same(_transforms(_rig_nodes(tbl)), idle_before), "5d. Repeated hits leave no accumulated offset")

	# The cinematic director borrows the pivots; the presenter must not fight it.
	pres.claim_pivots(&"cinematic")
	var held := _transforms(_rig_nodes(tbl))
	pres.request(S.HIT, 0.8)
	pres.tick(0.2, 4.0)
	_check(_same(_transforms(_rig_nodes(tbl)), held), "4k. Claimed pivots are not written by the presenter")
	pres.release_pivots(&"cinematic")
	pres.tick(0.1, 4.0)
	_check(not _same(_transforms(_rig_nodes(tbl)), held), "4l. Released pivots are driven again")

	tbl.queue_free()
	await process_frame


# --- 6, 7: repeats and stale generations -------------------------------------

func _test_sp_repeats_and_stale_generations() -> void:
	var S := CS.State
	var tbl := await _new_sp()
	var dir: Node = tbl.get_presentation_director()
	var opp: String = tbl._sp_opp_actor_id()
	var pres := _sp_presenter(tbl)

	var evt: Dictionary = dir.make_event("hit", "player", opp)
	dir.submit_event(evt)
	_step(tbl, 0.2)
	var epoch: int = pres.fsm.epoch
	var left: float = pres.fsm.remaining
	var dup: Dictionary = dir.submit_event(evt)
	_check(not bool(dup.get("accepted", false)) and pres.fsm.epoch == epoch and is_equal_approx(pres.fsm.remaining, left), "6d. A replayed event id does not restart the reaction")

	var old_evt: Dictionary = dir.make_event("card_play", opp, "player")
	dir.advance_scene_generation()
	var stale: Dictionary = dir.submit_event(old_evt)
	_check(str(stale.get("category", "")) == "stale" and _sp_state(tbl) == S.IDLE, "7a. An event from a previous scene generation changes no character")

	tbl._trigger_boss_recoil_stagger(true)
	tbl._build_opponent_silhouette_for_era("antika")
	var rebuilt := _sp_presenter(tbl)
	_check(rebuilt != null and rebuilt != pres and rebuilt.fsm.state == S.IDLE, "7b. Rebuilding the rival replaces the presenter in IDLE")
	await process_frame
	_step(tbl, 0.2)
	_check(rebuilt.has_rig(), "7c. The new presenter drives the new rig after the old nodes are freed")

	tbl.queue_free()
	await process_frame


# --- 9: Reduced Motion during active transitions ------------------------------

func _test_sp_reduced_motion() -> void:
	var S := CS.State
	var tbl := await _new_sp()
	var pres := _sp_presenter(tbl)

	tbl.opp_play_anim_t = 1.0
	_step(tbl, 0.1)
	UiMotion.set_reduced_motion(true)
	var a := _transforms(_rig_nodes(tbl) + [tbl.opp_silhouette_root])
	_step(tbl, 0.1)
	var b := _transforms(_rig_nodes(tbl) + [tbl.opp_silhouette_root])
	_check(_sp_state(tbl) == S.ATTACK and _same(a, b), "9a. Enabling Reduced Motion mid-ATTACK holds one static pose")
	_step(tbl, 0.5)
	_check(_sp_state(tbl) == S.IDLE, "9b. The reaction still ends on time under Reduced Motion")
	var c := _transforms(_rig_nodes(tbl) + [tbl.opp_silhouette_root])
	_step(tbl, 0.5)
	_check(_same(c, _transforms(_rig_nodes(tbl) + [tbl.opp_silhouette_root])), "9c. IDLE does not oscillate under Reduced Motion")

	UiMotion.set_reduced_motion(false)
	tbl._trigger_boss_recoil_stagger(true)
	_step(tbl, 0.05)
	UiMotion.set_reduced_motion(true)
	_check(tbl.opp_shake_time == 0.0 and pres.fsm.remaining <= CS.HIT_REDUCED_SEC + 0.001, "9d. Toggling mid-HIT drops the shake and shortens the hit")
	tbl._trigger_boss_recoil_stagger(true)
	_check(tbl.opp_shake_time == 0.0 and tbl.opp_recoil_time <= CS.HIT_REDUCED_SEC + 0.001, "9e. A new hit under Reduced Motion adds no shake")
	_step(tbl, 0.6)

	# Camera cutscenes must not move under Reduced Motion.
	var cam: Camera3D = tbl.cam
	var cam_before := cam.position
	var cam_rot_before := cam.rotation_degrees
	tbl.puf_charges = 1
	tbl._activate_magic_puf_3d()
	await create_timer(0.5).timeout
	_check(cam.position.distance_to(cam_before) < 0.001 and cam.rotation_degrees.distance_to(cam_rot_before) < 0.01, "9f. The fire phial throw does not move the camera under Reduced Motion")
	tbl.set_active(false)
	tbl.set_active(true)
	tbl.set_process(false)

	cam_before = cam.position
	tbl._play_sword_execution_finisher(true)
	await create_timer(0.8).timeout
	_check(cam.position.distance_to(cam_before) < 0.001, "9g. The execution finisher does not sweep the camera under Reduced Motion")
	_check(_sp_presenter(tbl).get_root_owner() == &"" and tbl.opp_silhouette_root.visible, "9h. No collapse tween claims the rival under Reduced Motion")

	UiMotion.set_reduced_motion(false)
	tbl.queue_free()
	await process_frame


# --- 5, 8, 9: finisher ownership, interruption and scene exit -----------------

func _wait_for_claim(tbl: Node3D, limit_sec: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(limit_sec * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if _sp_presenter(tbl).get_root_owner() == &"finisher":
			return true
		await process_frame
	return false


func _test_sp_finisher_lifecycle_and_scene_exit() -> void:
	var S := CS.State
	var listeners_before := UiMotion._reduced_motion_listeners.size()
	var tbl := await _new_sp()

	tbl._play_sword_execution_finisher(true)
	tbl._show_victory_summary_overlay(0, 0, 9.0)
	var claimed: bool = await _wait_for_claim(tbl, 8.0)
	_check(claimed, "5e. The execution finisher takes explicit ownership of the rival root")
	if claimed:
		await create_timer(0.2).timeout
		var mid: Vector3 = tbl.opp_silhouette_root.position
		_step(tbl, 0.05)
		_check(tbl.opp_silhouette_root.position.distance_to(mid) < 0.0001, "5f. The presenter does not write a root the finisher owns")
		var tw: Tween = tbl._opp_finisher_tween
		tbl.opp_shake_time = 0.4
		tbl.set_active(false)
		_check(tw != null and not tw.is_valid(), "8a. Leaving mid-collapse kills the finisher tween")
		_check(_root_at_home(tbl) and is_equal_approx(tbl.opp_silhouette_root.scale.y, tbl.opp_silhouette_root.scale.x), "8b. Leaving mid-collapse restores the rival root")
		_check(_is_canonical(_rig_nodes(tbl)) and _sp_state(tbl) == S.IDLE, "8c. Leaving mid-animation restores pivots and IDLE")
		_check(tbl.opp_shake_time == 0.0 and tbl._opp_hit_flash_tween == null, "8d. Leaving mid-animation stops shake and flash")

	# Reduced Motion switched on while the collapse is running.
	tbl.set_active(true)
	tbl.set_process(false)
	tbl.opp_silhouette_root.visible = true
	tbl._play_sword_execution_finisher(true)
	tbl._show_victory_summary_overlay(0, 0, 9.0)
	claimed = await _wait_for_claim(tbl, 8.0)
	if claimed:
		await create_timer(0.2).timeout
		var collapse: Tween = tbl._opp_finisher_tween
		UiMotion.set_reduced_motion(true)
		var r: Node3D = tbl.opp_silhouette_root
		_check(_sp_presenter(tbl).get_root_owner() == &"" and (collapse == null or not collapse.is_valid()), "9i. Enabling Reduced Motion mid-collapse revokes the finisher tween")
		var settled := _transforms([r])
		_sp_presenter(tbl).settle()
		_check(_same(settled, _transforms([r])) and is_equal_approx(r.scale.y, r.scale.x) and r.position.distance_to(BattleTable.OPP_ROOT_HOME) < 0.4, "9o. The root settles on the static DEFEAT pose, not a partial collapse")
		UiMotion.set_reduced_motion(false)
	else:
		_check(false, "9i. Second finisher never claimed the root")

	# Freed while a reaction, a flash and an outcome are all live.
	tbl.get_presentation_director().advance_scene_generation()
	tbl.opp_play_anim_t = 1.0
	tbl._trigger_boss_recoil_stagger(true)
	var dir: Node = tbl.get_presentation_director()
	tbl.queue_free()
	await process_frame
	await process_frame
	_check(not is_instance_valid(dir), "8e. The director leaves with its scene")
	UiMotion.set_reduced_motion(true)
	UiMotion.set_reduced_motion(false)
	_check(UiMotion._reduced_motion_listeners.size() <= listeners_before, "8f. The scene leaves no Reduced Motion listener behind")


# --- 12: frame-rate independence ---------------------------------------------

func _test_frame_rate_independence() -> void:
	var S := CS.State
	var tbl := await _new_sp()
	var pres := _sp_presenter(tbl)

	# Through the table's real _process: the attack lasts ATTACK_SEC at any frame rate.
	var durations: Array[float] = []
	for fps in [30.0, 60.0, 144.0]:
		tbl.get_presentation_director().advance_scene_generation()
		tbl.opp_play_anim_t = 1.0
		var frames := 0
		while _sp_state(tbl) == S.ATTACK and frames < 600:
			tbl._process(1.0 / fps)
			frames += 1
		durations.append(float(frames) / fps)
	for i in range(durations.size()):
		_check(absf(durations[i] - CS.ATTACK_SEC) <= 1.0 / 30.0 + 0.001, "12a. ATTACK lasts %.2fs (got %.3fs, sample %d)" % [CS.ATTACK_SEC, durations[i], i])

	# Same wall time (0.2s), same smoothing result against a fixed target.
	tbl.get_presentation_director().advance_scene_generation()
	pres.request(S.VICTORY)
	for _i in range(6):
		pres.tick(1.0 / 30.0, 2.0)
	var at30 := _transforms(_rig_nodes(tbl) + [tbl.opp_silhouette_root])
	tbl.get_presentation_director().advance_scene_generation()
	pres.request(S.VICTORY)
	for _i in range(24):
		pres.tick(1.0 / 120.0, 2.0)
	var at120 := _transforms(_rig_nodes(tbl) + [tbl.opp_silhouette_root])
	_check(_same(at30, at120, 0.002), "12b. 0.2s of easing matches between 30 and 120 fps")
	pres.settle()
	_check(not _same(at30, _transforms(_rig_nodes(tbl) + [tbl.opp_silhouette_root]), 0.002), "12c. The sample was taken mid-ease, not at the settled pose")

	tbl.queue_free()
	await process_frame


# --- 10, 11: multiplayer through the real host authority ----------------------

func _new_mp_match(observer: int = 0) -> Dictionary:
	var auth := MpAuthority.new()
	var seats := [
		{"peer_id": 1, "name": "Host", "is_bot": false, "deck_cfg": {"char_id": "CHAR_GUILLOTINE"}},
		{"peer_id": 2, "name": "Guest", "is_bot": false, "deck_cfg": {"char_id": "CHAR_MONARCH"}},
		{"peer_id": -2, "name": "BotB", "is_bot": true, "deck_cfg": {"char_id": "CHAR_JESTER"}},
	]
	var tbl: Node3D = MpTable.new()
	root.add_child(tbl)
	await process_frame
	tbl.set_process(false)
	tbl.my_seat = observer
	var events: Array[Dictionary] = []
	auth.broadcast_vfx_event.connect(func(e: Dictionary):
		events.append(e)
		tbl._on_vfx_event(e))
	auth.broadcast_public_state.connect(tbl._on_public_state)
	auth.match_finished.connect(tbl._on_match_ended)
	auth.setup_match(seats, {"game_mode": MpConfig.GAME_MODE_FFA})
	auth._sync_all()
	# Let the long scene-build frame pass, or it would finish a knockback tween in one step.
	await create_timer(0.2).timeout
	return {"auth": auth, "tbl": tbl, "events": events, "seats": seats}


func _mp_nodes(tbl: Node3D, seat: int) -> Array:
	var sn: Dictionary = tbl.seat_nodes[seat]
	var out: Array = []
	for key in ["torso_pivot", "head_pivot", "arm_l_pivot", "arm_r_pivot"]:
		if is_instance_valid(sn.get(key)):
			out.append(sn[key])
	return out


func _mp_state(tbl: Node3D, seat: int) -> int:
	return tbl.get_presentation_director().get_character_state("seat_%d" % seat)


## Direct submissions are closed at once, exactly as both production adapters do.
func _submit(dir: Node, etype: String, actor: String, target: String, result: Dictionary = {}) -> Dictionary:
	var res: Dictionary = dir.submit_event(dir.make_event(etype, actor, target, result))
	if bool(res.get("accepted", false)):
		dir.complete_event(str(res.get("event_id", "")))
	return res


func _host_snapshot(auth: RefCounted) -> Array:
	var out: Array = [auth.turn_seat, auth.match_over]
	for s in auth.seats:
		out.append([s["hp"], s["shields"], s["alive"], s["hand"].size()])
	return out


func _test_mp_integration_and_authority() -> void:
	var S := CS.State
	var m: Dictionary = await _new_mp_match(0)
	var auth: RefCounted = m["auth"]
	var tbl: Node3D = m["tbl"]
	var dir: Node = tbl.get_presentation_director()

	_check(dir.get_character("seat_1") != null and dir.get_character("seat_1").has_rig() and not _mp_nodes(tbl, 1).is_empty(), "10a. MP seats register presenters over their real rigs")
	for n in ["CHAR_GUILLOTINE", "CHAR_MONARCH", "CHAR_JESTER", "CHAR_MISTBLADE"]:
		_check(MotionProfiles.MP_CHARACTER_ARCHETYPES.has(n.to_lower()), "10b. %s has a motion archetype" % n)

	auth.turn_seat = 1
	auth._sync_all()
	_check(_mp_state(tbl, 1) == S.THINKING and _mp_state(tbl, 2) == S.IDLE, "1k. MP THINKING follows the host's turn seat")

	# Real host play.
	auth.active_suit = "CERVEN"
	auth.discard_pile = [{"suit": "CERVEN", "rank": "9", "pts": 9, "edition": "NORMAL"}]
	auth.seats[1]["hand"] = [{"suit": "CERVEN", "rank": "10", "pts": 10, "edition": "NORMAL", "uid": 9001},
		{"suit": "ZALUD", "rank": "8", "pts": 8, "edition": "NORMAL", "uid": 9002}]
	auth.turn_seat = 1
	auth.handle_play_cards(2, 1, [0], 2, "")
	_check(not m["events"].is_empty(), "10c. The host emitted presentation events for the play")
	_check(_mp_state(tbl, 1) == S.ATTACK and _mp_state(tbl, 2) == S.HIT, "10d. Host CARD_PLAY drives attacker ATTACK and target HIT")
	var avatar2: Node3D = tbl.seat_nodes[2]["avatar"]
	await create_timer(0.05).timeout
	var base2: Vector3 = avatar2.get_meta("_mp_base_pos", avatar2.position)
	_check(avatar2.position.distance_to(base2) > 0.001, "10e. The target's knockback is running")

	# A newer state supersedes the knockback.
	_submit(dir, "parry_windup", "seat_0", "seat_2", {"hold_sec": 1.0})
	_check(_mp_state(tbl, 2) == S.PARRY and avatar2.position.distance_to(base2) < 0.0001, "4m. PARRY cancels the superseded MP knockback")
	_step(tbl, 1.2)
	var base_after: int = S.THINKING if auth.turn_seat == 2 else S.IDLE
	_check(_mp_state(tbl, 2) == base_after, "2n. The guard hold expires back to the seat's base state")

	# Real parry window -> deflect -> execution.
	auth._open_parry_window(1, 2, "EXECUTION", 999, [], true)
	_check(_mp_state(tbl, 1) == S.ATTACK and _mp_state(tbl, 2) == S.PARRY, "10f. Host PARRY_WINDUP: attacker ATTACK, defender PARRY")
	_step(tbl, 1.5)
	_check(_mp_state(tbl, 2) == S.PARRY, "10g. The guard is held for the host's parry window")
	auth._emit_vfx_event({"type": "PARRY_DEFLECT", "from_seat": 2, "to_seat": 1, "dmg": 5})
	_check(_mp_state(tbl, 2) == S.PARRY and _mp_state(tbl, 1) == S.HIT, "10h. Host PARRY_DEFLECT: defender PARRY, attacker HIT")
	_step(tbl, 1.2)
	auth.pending_parry.clear()
	auth._open_parry_window(1, 2, "EXECUTION", 999, [], true)
	auth._finalize_pending_parry_execution()
	auth._sync_all()
	_check(not bool(auth.seats[2]["alive"]), "11b. The host alone decided the execution")
	_check(_mp_state(tbl, 2) == S.HIT, "10i. The killing blow plays as HIT first")
	_step(tbl, 1.2)
	_check(_mp_state(tbl, 2) == S.DEFEAT, "1l. The eliminated seat then rests in DEFEAT")
	_check(is_equal_approx(avatar2.scale.x, MpTable.MP_ELIMINATED_SCALE), "5g. The eliminated seat shrinks through its single scale owner")

	# 11: client presentation events never change host state or client-visible results.
	var host_before := _host_snapshot(auth)
	var pub_before: String = str(tbl.public_state)
	for t in ["hit", "execution_kill", "card_play", "blood_draw", "parry_deflect"]:
		_submit(dir, t, "seat_0", "seat_1", {"dmg": 999, "intense": true})
	_check(_host_snapshot(auth) == host_before and str(tbl.public_state) == pub_before, "11c. Presentation events change neither host nor client match state")
	var forged: Dictionary = dir.make_event("hit", "seat_0", "seat_1")
	forged["authoritative_override"] = true
	_step(tbl, 2.0)
	var res: Dictionary = dir.submit_event(forged)
	_check(not bool(res.get("accepted", false)) and _mp_state(tbl, 1) != S.HIT, "11d. An event claiming authority is rejected before reaching a character")

	# Replaying a real host event does nothing.
	var replay: Dictionary = m["events"][0]
	var epoch: int = dir.get_character("seat_1").fsm.epoch
	tbl._on_vfx_event(replay)
	_check(dir.get_character("seat_1").fsm.epoch == epoch, "6e. A replayed host event does not restart any animation")

	# Shed overdrive hits every other living seat.
	var caster: Dictionary = auth.seats[1]
	caster["hand"] = []
	auth._check_shedding_refill(caster)
	_check(_mp_state(tbl, 1) == S.ATTACK, "10j. SHED_OVERDRIVE: caster ATTACK")
	_check(_mp_state(tbl, 2) == S.DEFEAT, "10k. SHED_OVERDRIVE cannot disturb an eliminated seat")

	# Real host win detection.
	auth.seats[0]["hp"] = 0
	auth.seats[0]["alive"] = false
	auth._check_match_winner()
	_check(auth.match_over, "11e. Host declared the winner")
	_check(_mp_state(tbl, 1) == S.VICTORY and _mp_state(tbl, 2) == S.DEFEAT and _mp_state(tbl, 0) == S.DEFEAT, "1m. MP outcome: winner VICTORY, others DEFEAT")
	var winner: Node3D = tbl.seat_nodes[1]["avatar"]
	tbl._play_seat_recoil(1, Vector3.ZERO, Vector3.ONE, 1.0)
	await create_timer(0.05).timeout
	var wbase: Vector3 = winner.get_meta("_mp_base_pos", winner.position)
	_check(winner.position.distance_to(wbase) < 0.0001, "4n. No knockback lands on a victorious seat")

	# Team results: every listed winner celebrates.
	var team: Dictionary = await _new_mp_match(0)
	var ttbl: Node3D = team["tbl"]
	ttbl._on_match_ended(1, {"winner_seats": [1, 2], "winner_name": "Team", "rounds": 3})
	_check(_mp_state(ttbl, 1) == S.VICTORY and _mp_state(ttbl, 2) == S.VICTORY and _mp_state(ttbl, 0) == S.DEFEAT, "10l. Team winners all enter VICTORY")

	tbl.queue_free()
	ttbl.queue_free()
	await process_frame


func _test_mp_reduced_motion_generation_and_exit() -> void:
	var S := CS.State
	var m: Dictionary = await _new_mp_match(0)
	var auth: RefCounted = m["auth"]
	var tbl: Node3D = m["tbl"]
	var dir: Node = tbl.get_presentation_director()
	var avatar: Node3D = tbl.seat_nodes[1]["avatar"]
	var avatar_pos := avatar.position

	auth._emit_vfx_event({"type": "BLOOD_DRAW", "seat": 1, "count": 2, "dmg": 8})
	await create_timer(0.05).timeout
	_check(_mp_state(tbl, 1) == S.HIT and avatar.position.distance_to(avatar_pos) > 0.001, "9j. MP hit with knockback is running")
	UiMotion.set_reduced_motion(true)
	_check(avatar.position.distance_to(avatar_pos) < 0.0001, "9k. Reduced Motion cancels MP knockback at once")
	var a := _transforms(_mp_nodes(tbl, 1))
	_step(tbl, 0.15)
	_check(_same(a, _transforms(_mp_nodes(tbl, 1))), "9l. The MP hit holds one static pose under Reduced Motion")
	_step(tbl, 0.5)
	_check(_mp_state(tbl, 1) == S.IDLE, "9m. The MP reaction still ends under Reduced Motion")
	var b := _transforms(_mp_nodes(tbl, 1))
	_step(tbl, 0.5)
	_check(_same(b, _transforms(_mp_nodes(tbl, 1))), "9n. MP idle does not oscillate under Reduced Motion")
	UiMotion.set_reduced_motion(false)

	# A new match generation restores authored transforms and ignores the old match's events.
	auth._emit_vfx_event({"type": "BLOOD_DRAW", "seat": 1, "count": 2, "dmg": 8})
	var old_event: Dictionary = m["events"][m["events"].size() - 1].duplicate(true)
	dir.set_character_conditions("seat_2", false, true)
	_step(tbl, 0.1)
	auth.setup_match(m["seats"], {"game_mode": MpConfig.GAME_MODE_FFA})
	auth._sync_all()
	_check(_mp_state(tbl, 1) != S.HIT and _mp_state(tbl, 2) != S.DEFEAT, "7d. A new match resets every seat's state")
	_check(is_equal_approx((tbl.seat_nodes[2]["avatar"] as Node3D).scale.x, 1.0), "5h. An eliminated seat's scale is restored for the new match")
	old_event["event_id"] = "mp_stale_probe"
	tbl._on_vfx_event(old_event)
	_check(_mp_state(tbl, 1) != S.HIT, "7e. A previous match's event cannot animate the new match")
	dir.advance_scene_generation()
	_check(_is_canonical(_mp_nodes(tbl, 1)), "5i. MP pivots return to authored transforms on reset")

	# Exit while knockback and states are live.
	auth.match_finished.disconnect(tbl._on_match_ended)
	_submit(dir, "hit", "seat_0", "seat_1", {"intense": true})
	tbl._play_seat_recoil(1, Vector3.ZERO, Vector3.ONE, 1.4)
	auth.broadcast_public_state.disconnect(tbl._on_public_state)
	tbl.queue_free()
	await process_frame
	await create_timer(0.5).timeout
	_check(not is_instance_valid(tbl) and not is_instance_valid(dir), "8g. MP table can exit mid-animation")
	UiMotion.set_reduced_motion(true)
	UiMotion.set_reduced_motion(false)
	_check(is_equal_approx(Engine.time_scale, 1.0), "8h. No hitstop time scale survives scene exit")
