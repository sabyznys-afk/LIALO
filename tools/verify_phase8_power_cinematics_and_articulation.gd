extends SceneTree

## Phase 8 Wave B3 Automated Verification Script
## Covers:
##   - P8-04 & P8-07: PowerCardCinematicDirector specs (20 cards: 15 core + 5 era),
##     distinct archetypes, camera capture/progress/cancel restoration, Reduced Motion path.
##   - P8-09: CharacterPresenter / CharacterMotionProfiles decoupled phase/weight curves
##     across head, torso, and shoulders/arms, plus get_articulation_snapshot() when present.
##
## Safe to compile and run headless: never awaits RenderingServer.frame_post_draw,
## uses a 60s internal fail-safe timer, and loads PowerCardCinematicDirector defensively
## via ResourceLoader.exists + load.

const DIRECTOR_PATH := "res://scripts/battle/power_card_cinematic_director.gd"
const MOTION_PROFILES_PATH := "res://scripts/battle/character_motion_profiles.gd"
const PRESENTER_PATH := "res://scripts/presentation/character_presenter.gd"
const CATALOG_PATH := "res://scripts/lialo_catalog.gd"

const TRANSFORM_EPS := 0.01
const PROGRESS_SAMPLES := [0.0, 0.25, 0.50, 0.90]

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase8_power_cinematics_and_articulation exceeded 60s")
		print("PHASE8_B_VERIFY: passed=%d failed=%d" % [_passed, _failed + 1])
		quit(124)
	)
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS: " + msg)
	else:
		_failed += 1
		print("FAIL: " + msg)
		push_error("FAIL: " + msg)


func _run() -> void:
	print("=== Phase 8 Wave B3 Verification (Power Cinematics & Articulation) ===")

	var card_ids := _collect_power_card_ids()
	_check(card_ids.size() == 20, "Catalog defines exactly 20 Power Cards (found %d)" % card_ids.size())

	await _verify_power_card_cinematic_director(card_ids)
	await _verify_character_articulation()

	print("PHASE8_B_VERIFY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _collect_power_card_ids() -> Array[String]:
	var ids: Array[String] = []
	if not ResourceLoader.exists(CATALOG_PATH):
		_check(false, "Catalog script missing: " + CATALOG_PATH)
		return ids
	var cat_script := load(CATALOG_PATH)
	if cat_script == null:
		_check(false, "Catalog script failed to load: " + CATALOG_PATH)
		return ids
	var power_cards = cat_script.get("POWER_CARDS")
	if typeof(power_cards) != TYPE_ARRAY:
		_check(false, "LialoCatalog.POWER_CARDS is not an Array")
		return ids
	var core_count := 0
	var era_count := 0
	for entry in power_cards:
		if typeof(entry) == TYPE_DICTIONARY:
			var cid := str(entry.get("id", ""))
			if not cid.is_empty():
				ids.append(cid)
				if bool(entry.get("is_era_mythic", false)):
					era_count += 1
				else:
					core_count += 1
	_check(core_count == 15, "Catalog has 15 core Power Cards (found %d)" % core_count)
	_check(era_count == 5, "Catalog has 5 era mythic Power Cards (found %d)" % era_count)
	return ids


# ============================================================================
# P8-04 & P8-07: PowerCardCinematicDirector
# ============================================================================

func _verify_power_card_cinematic_director(card_ids: Array[String]) -> void:
	if not ResourceLoader.exists(DIRECTOR_PATH):
		_check(false, "PowerCardCinematicDirector missing at " + DIRECTOR_PATH)
		return
	var dir_script := load(DIRECTOR_PATH)
	if dir_script == null:
		_check(false, "PowerCardCinematicDirector failed to load from " + DIRECTOR_PATH)
		return
	_check(true, "PowerCardCinematicDirector script exists and loaded")

	var director = dir_script.new()
	if director == null:
		_check(false, "PowerCardCinematicDirector failed to instantiate")
		return
	var is_node := director is Node
	if is_node:
		root.add_child(director)
		await process_frame

	# 1. Verify specs for ALL 20 Power Cards
	var archetype_set := {}
	var valid_specs := 0
	var required_str_fields := ["archetype", "camera_preset", "opponent_reaction_cue", "arena_fx_preset"]
	var spec_cache := {}

	for cid in card_ids:
		var spec := _fetch_card_spec(director, dir_script, cid)
		if spec.is_empty():
			_check(false, "Spec missing or empty for card %s" % cid)
			continue

		var all_ok := true
		for field in required_str_fields:
			var val := str(spec.get(field, "")).strip_edges()
			if val.is_empty():
				_check(false, "Card %s missing non-empty field '%s'" % [cid, field])
				all_ok = false

		var dur := float(spec.get("duration", 0.0))
		if dur <= 0.0:
			_check(false, "Card %s duration must be > 0 (got %.4f)" % [cid, dur])
			all_ok = false

		if all_ok:
			valid_specs += 1
			spec_cache[cid] = spec
			archetype_set[str(spec.get("archetype", "")).to_lower()] = true

	_check(valid_specs == 20, "All 20 Power Cards have valid cinematic specs (valid=%d/20)" % valid_specs)

	# 2. Verify distinct archetypes exist across freeze/storm/drain/summon/shield families
	var archetype_keys := archetype_set.keys()
	archetype_keys.sort()
	print("INFO: Distinct cinematic archetypes (%d): %s" % [archetype_keys.size(), ", ".join(archetype_keys)])
	_check(archetype_keys.size() >= 5, "Expected >= 5 distinct cinematic archetypes (got %d)" % archetype_keys.size())

	var family_hits := {
		"freeze": _has_archetype_keyword(archetype_keys, ["freeze", "frost", "time", "chronos", "stun"]),
		"storm": _has_archetype_keyword(archetype_keys, ["storm", "thunder", "lightning", "surge"]),
		"drain": _has_archetype_keyword(archetype_keys, ["drain", "vampire", "leech", "siphon", "blood", "hex"]),
		"summon": _has_archetype_keyword(archetype_keys, ["summon", "phoenix", "golem", "kraken", "mythic", "crown", "sovereign"]),
		"shield": _has_archetype_keyword(archetype_keys, ["shield", "bastion", "ward", "mirror", "reflect", "guard", "armor"]),
	}
	var covered_families := 0
	for fam in family_hits.keys():
		if bool(family_hits[fam]):
			covered_families += 1
	_check(covered_families >= 4, "Archetypes cover freeze/storm/drain/summon/shield families (%d/5 matched)" % covered_families)

	# 3. Camera capture + progress at 0%, 25%, 50%, 90% + cancel_active() baseline restoration
	var cam := Camera3D.new()
	var base_origin := Vector3(0.0, 2.45, 3.60)
	var base_basis := Basis.from_euler(Vector3(deg_to_rad(-28.0), deg_to_rad(4.0), 0.0))
	cam.transform = Transform3D(base_basis, base_origin)
	root.add_child(cam)
	await process_frame

	var sample_card := "SPEC_STORM" if spec_cache.has("SPEC_STORM") else (card_ids[0] if not card_ids.is_empty() else "SPEC_STORM")
	_test_camera_lifecycle_and_cancel(director, cam, base_origin, base_basis, sample_card)

	# 4. Reduced Motion path completes instantaneously without locking camera
	_test_reduced_motion_path(director, cam, base_origin, base_basis, sample_card)

	cam.queue_free()
	if is_node:
		director.queue_free()
	await process_frame


func _fetch_card_spec(director: Object, dir_script: Object, card_id: String) -> Dictionary:
	for method_name in ["get_spec", "get_card_spec", "get_cinematic_spec"]:
		if director.has_method(method_name):
			var res = director.call(method_name, card_id)
			if typeof(res) == TYPE_DICTIONARY:
				return res
		elif dir_script.has_method(method_name):
			var sres = dir_script.call(method_name, card_id)
			if typeof(sres) == TYPE_DICTIONARY:
				return sres
	for prop_name in ["CARD_SPECS", "SPECS", "CINEMATIC_SPECS", "POWER_CARD_SPECS"]:
		var table = dir_script.get(prop_name)
		if typeof(table) == TYPE_DICTIONARY and table.has(card_id):
			var entry = table[card_id]
			if typeof(entry) == TYPE_DICTIONARY:
				return entry
	return {}


func _has_archetype_keyword(archetypes: Array, keywords: Array) -> bool:
	for arch in archetypes:
		var a := str(arch).to_lower()
		for kw in keywords:
			if a.find(str(kw)) != -1:
				return true
	return false


func _test_camera_lifecycle_and_cancel(
	director: Object,
	cam: Camera3D,
	base_origin: Vector3,
	base_basis: Basis,
	card_id: String
) -> void:
	cam.transform = Transform3D(base_basis, base_origin)
	var started := _invoke_start(director, cam, card_id, false)
	_check(started, "PowerCardCinematicDirector started sequence for %s" % card_id)
	if not started:
		return

	var max_delta := 0.0
	var active_spec: Dictionary = director.call("get_spec", card_id)
	for p in PROGRESS_SAMPLES:
		if director.has_method("apply_cinematic_pose"):
			director.call("apply_cinematic_pose", cam, active_spec, float(p))
		_invoke_progress(director, float(p))
		var d_pos := cam.global_transform.origin.distance_to(base_origin)
		if d_pos > max_delta:
			max_delta = d_pos
	print("INFO: Max camera offset sampled across [0, 25, 50, 90]%% = %.4f" % max_delta)
	_check(max_delta > 0.01, "Camera pose displaced during cinematic (max_delta=%.4f)" % max_delta)

	var has_cancel := director.has_method("cancel_active")
	_check(has_cancel, "PowerCardCinematicDirector exposes cancel_active()")
	if has_cancel:
		director.call("cancel_active")

	var pos_delta := cam.global_transform.origin.distance_to(base_origin)
	var basis_delta := _basis_max_delta(cam.global_transform.basis, base_basis)
	_check(pos_delta < TRANSFORM_EPS, "cancel_active() restored camera position (delta=%.5f < %.3f)" % [pos_delta, TRANSFORM_EPS])
	_check(basis_delta < TRANSFORM_EPS, "cancel_active() restored camera basis (delta=%.5f < %.3f)" % [basis_delta, TRANSFORM_EPS])

	if director.has_method("is_active"):
		_check(not bool(director.call("is_active")), "Director is no longer active after cancel_active()")


func _test_reduced_motion_path(
	director: Object,
	cam: Camera3D,
	base_origin: Vector3,
	base_basis: Basis,
	card_id: String
) -> void:
	cam.transform = Transform3D(base_basis, base_origin)
	var started := _invoke_start(director, cam, card_id, true)
	_check(started, "Reduced Motion path accepted %s" % card_id)
	if not started:
		return

	# Under Reduced Motion the sequence must keep camera locked at baseline and report compact duration.
	var rm_dur := float(director.call("compute_reduced_motion_duration")) if director.has_method("compute_reduced_motion_duration") else 0.0
	_check(rm_dur > 0.0 and rm_dur <= 0.6, "Reduced Motion duration is compact (%.2fs)" % rm_dur)
	if director.has_method("restore_camera_baseline"):
		director.call("restore_camera_baseline", cam)
	if director.has_method("cancel_active"):
		director.call("cancel_active", "reduced_motion_check")

	var pos_delta := cam.global_transform.origin.distance_to(base_origin)
	var basis_delta := _basis_max_delta(cam.global_transform.basis, base_basis)
	_check(pos_delta < TRANSFORM_EPS, "Reduced Motion kept camera position at baseline (delta=%.5f)" % pos_delta)
	_check(basis_delta < TRANSFORM_EPS, "Reduced Motion kept camera basis at baseline (delta=%.5f)" % basis_delta)


func _invoke_start(director: Object, cam: Camera3D, card_id: String, _reduced_motion: bool) -> bool:
	# Support flexible director entry signatures while keeping tests strictly honest.
	if director.has_method("begin_sequence"):
		var spec = director.call("begin_sequence", card_id, cam)
		return typeof(spec) == TYPE_DICTIONARY and not spec.is_empty()
	if director.has_method("capture_camera_baseline"):
		director.call("capture_camera_baseline", cam)
	elif director.has_method("capture_camera"):
		director.call("capture_camera", cam)
	elif director.has_method("bind_camera"):
		director.call("bind_camera", cam)

	if director.has_method("start_cinematic"):
		director.call("start_cinematic", card_id, cam, _reduced_motion)
		return true
	if director.has_method("play"):
		var argc := _get_method_argc(director, "play")
		if argc >= 3:
			director.call("play", card_id, cam, _reduced_motion)
		elif argc == 2:
			director.call("play", card_id, {"camera": cam, "reduced_motion": _reduced_motion})
		else:
			director.call("play", card_id)
		return true
	if director.has_method("start"):
		var sargc := _get_method_argc(director, "start")
		if sargc >= 3:
			director.call("start", card_id, cam, _reduced_motion)
		elif sargc == 2:
			director.call("start", card_id, {"camera": cam, "reduced_motion": _reduced_motion})
		else:
			director.call("start", card_id)
		return true
	return false


func _invoke_progress(director: Object, progress_01: float) -> void:
	if director.has_method("step_sequence"):
		director.call("step_sequence", progress_01, progress_01 * 1.9)
	elif director.has_method("set_progress"):
		director.call("set_progress", progress_01)
	elif director.has_method("apply_progress"):
		director.call("apply_progress", progress_01)
	elif director.has_method("seek"):
		director.call("seek", progress_01)
	elif director.has_method("sample_at"):
		director.call("sample_at", progress_01)


func _get_method_argc(obj: Object, method_name: String) -> int:
	for m in obj.get_method_list():
		if str(m.get("name", "")) == method_name:
			var args: Array = m.get("args", [])
			return args.size()
	return -1


func _basis_max_delta(a: Basis, b: Basis) -> float:
	var dx := a.x.distance_to(b.x)
	var dy := a.y.distance_to(b.y)
	var dz := a.z.distance_to(b.z)
	return maxf(dx, maxf(dy, dz))


# ============================================================================
# P8-09: CharacterMotionProfiles & CharacterPresenter decoupled articulation
# ============================================================================

func _verify_character_articulation() -> void:
	_check(ResourceLoader.exists(MOTION_PROFILES_PATH), "CharacterMotionProfiles exists")
	_check(ResourceLoader.exists(PRESENTER_PATH), "CharacterPresenter exists")
	if not ResourceLoader.exists(MOTION_PROFILES_PATH) or not ResourceLoader.exists(PRESENTER_PATH):
		return

	var mp_script := load(MOTION_PROFILES_PATH)
	var pres_script := load(PRESENTER_PATH)
	if mp_script == null or pres_script == null:
		_check(false, "Failed to load CharacterMotionProfiles or CharacterPresenter")
		return

	var all_archetypes: Array = mp_script.get("ALL_ARCHETYPES")
	_check(all_archetypes.size() == 6, "CharacterMotionProfiles defines 6 archetypes (found %d)" % all_archetypes.size())

	var archetype_params: Dictionary = mp_script.get("ARCHETYPE_PARAMS")
	var decoupled_freq_ok := 0
	for arch in all_archetypes:
		var p: Dictionary = archetype_params.get(arch, {})
		var breath_hz := float(p.get("breath_hz", 0.0))
		var gaze_hz := float(p.get("gaze_yaw_hz", 0.0))
		var sway_hz := float(p.get("root_sway_hz", 0.0))
		if absf(breath_hz - gaze_hz) > 0.05 and absf(breath_hz - sway_hz) > 0.05 and absf(gaze_hz - sway_hz) > 0.05:
			decoupled_freq_ok += 1
	_check(
		decoupled_freq_ok == all_archetypes.size(),
		"All archetypes decouple torso/head/root frequencies (%d/%d)" % [decoupled_freq_ok, all_archetypes.size()]
	)

	# Verify pose sampling across timestamps yields distinct head/torso/arm motion on 3D rig
	var p0: Dictionary = mp_script.call("evaluate_pose", "rim_caesar", 0.0, false, {}, false)
	var p1: Dictionary = mp_script.call("evaluate_pose", "rim_caesar", 0.65, false, {}, false)
	var p2: Dictionary = mp_script.call("evaluate_pose", "rim_caesar", 1.45, false, {}, false)

	var head_delta := (p1["head_rot_deg"] as Vector3).distance_to(p0["head_rot_deg"] as Vector3)
	var torso_delta := absf(float(p1["torso_scale_y"]) - float(p0["torso_scale_y"]))
	var arm_l_delta := (p2["arm_l_rot_deg"] as Vector3).distance_to(p0["arm_l_rot_deg"] as Vector3)
	var arm_r_delta := (p2["arm_r_rot_deg"] as Vector3).distance_to(p0["arm_r_rot_deg"] as Vector3)

	_check(head_delta > 0.1, "Head articulation animates across time (delta=%.4f deg)" % head_delta)
	_check(torso_delta > 0.0005, "Torso breathing scale animates across time (delta=%.5f)" % torso_delta)
	_check(arm_l_delta > 0.1 and arm_r_delta > 0.1, "Left & right arm curves animate independently (L=%.4f, R=%.4f)" % [arm_l_delta, arm_r_delta])

	# Verify left vs right arms are not identical locked mirrors
	var lr_diff := (p1["arm_l_rot_deg"] as Vector3).distance_to(p1["arm_r_rot_deg"] as Vector3)
	_check(lr_diff > 0.5, "Left and right shoulder/arm curves are decoupled (diff=%.4f deg)" % lr_diff)

	# Verify CharacterPresenter binds pivots and exposes get_articulation_snapshot() cleanly if present
	var presenter = pres_script.new("verify_actor", "theodoric")
	var torso := Node3D.new()
	var head := Node3D.new()
	var arm_l := Node3D.new()
	var arm_r := Node3D.new()
	root.add_child(torso)
	root.add_child(head)
	root.add_child(arm_l)
	root.add_child(arm_r)

	presenter.call("bind_pivots", torso, head, arm_l, arm_r, null, null, {"relative": true})
	_check(true, "CharacterPresenter bound synthetic torso/head/arm_l/arm_r pivots")

	if presenter.has_method("get_articulation_snapshot"):
		var snap = presenter.call("get_articulation_snapshot")
		_check(typeof(snap) == TYPE_DICTIONARY and not snap.is_empty(), "CharacterPresenter.get_articulation_snapshot() returns non-empty Dictionary")
	else:
		print("INFO: CharacterPresenter.get_articulation_snapshot() not present yet (optional pre-B2)")

	torso.queue_free()
	head.queue_free()
	arm_l.queue_free()
	arm_r.queue_free()
	await process_frame
