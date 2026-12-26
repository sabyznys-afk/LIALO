class_name CharacterPresenter
extends RefCounted

## v0.5.0 Phase 5 Task 3 — the single writer of one character's persistent transforms.
##
## Ownership layers:
##   pivots  Torso/Head/ArmL/ArmR/Eye nodes   this class (CinematicDirector may claim them)
##   root    the character's placement node    this class (a finisher tween may claim it)
##   scale   elimination shrink                this class
##   other   combat knockback on a parent node, particles, shaders, camera: not touched here
##
## Every write is "canonical transform + state offset", never accumulative, so any
## interruption can be undone with restore_canonical(). Owned and ticked by the scene
## through CombatPresentationDirector; it has no _process of its own and creates no tweens.

const State := preload("res://scripts/presentation/character_presentation_state.gd")
const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")
const GazeAmbient := preload("res://scripts/presentation/character_gaze_ambient.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const CANON_META := &"_presentation_canonical"

const HEAD_RATE: float = 8.0
const PROP_RATE: float = 10.0
const ROOT_POS_RATE: float = 7.5
const ROOT_ROT_RATE: float = 8.5
## Poses held while Reduced Motion is on: one static frame per state, no sliding.
const RM_ATTACK_T: float = 0.5

var actor_id: String = ""
var char_id: String = ""
var fsm := State.new()
var nervous: bool = false
## Called as (presenter, previous_state, new_state) after a visible state change.
var on_state_changed: Callable = Callable()

var _torso: Node3D = null
var _neck: Node3D = null
var _head: Node3D = null
var _shoulder_l: Node3D = null
var _shoulder_r: Node3D = null
var _arm_l: Node3D = null
var _arm_r: Node3D = null
var _eye_l: Node3D = null
var _eye_r: Node3D = null
var _brow_l: Node3D = null
var _brow_r: Node3D = null
var _canon_torso: Array = []
var _canon_neck: Array = []
var _canon_head: Array = []
var _canon_shoulder_l: Array = []
var _canon_shoulder_r: Array = []
var _canon_arm_l: Array = []
var _canon_arm_r: Array = []
var _canon_eye_l: Array = []
var _canon_eye_r: Array = []
var _canon_brow_l: Array = []
var _canon_brow_r: Array = []
var _last_torso_rot := Vector3.ZERO
var _last_head_rot := Vector3.ZERO
var _last_shoulder_l_rot := Vector3.ZERO
var _last_shoulder_r_rot := Vector3.ZERO
var _last_arm_l_rot := Vector3.ZERO
var _last_arm_r_rot := Vector3.ZERO
var _anim_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _anim_clip_map: Dictionary = {}
var _anim_active_clip: String = ""
var _gaze_ambient := GazeAmbient.new()
var _traits: Dictionary = {}

var _root: Node3D = null
var _root_home_pos := Vector3.ZERO
var _root_home_rot := Vector3.ZERO
var _root_home_scale := Vector3.ONE
var _root_idle_offset := Vector3.ZERO

var _scale_node: Node3D = null
var _scale_home := Vector3.ONE
var _eliminated_scale: float = 1.0

var _root_claim: StringName = &""
var _root_revoke: Callable = Callable()
var _root_revoke_on_rm: bool = false
var _pivot_claim: StringName = &""

var _is_25d: bool = false
var _holds_lantern: bool = false
var _ghost_hand: bool = false
## Relative rigs add (pose - neutral pose) to their authored transforms.
var _relative: bool = false
var _arm_weight: float = 1.0

var _archetype: String = ""
var _params: Dictionary = {}
var _phase: float = 0.0
var _pose: Dictionary = {}
var _neutral: Dictionary = {}
var _last_t: float = 0.0
var _seen_epoch: int = 0
var _seen_state: int = State.State.IDLE


func _init(p_actor_id: String = "", p_char_id: String = "theodoric") -> void:
	actor_id = p_actor_id
	set_character(p_char_id)


func set_character(p_char_id: String) -> void:
	char_id = p_char_id
	_archetype = MotionProfiles.get_archetype(char_id)
	_params = MotionProfiles.get_profile(char_id)
	_phase = MotionProfiles.get_phase_offset(char_id)
	_traits = MotionProfiles.get_archetype_traits(char_id)
	_gaze_ambient.set_character(char_id, _archetype)


## options: relative (bool), arm_weight (float), brow_l (Node3D), brow_r (Node3D),
##          neck (Node3D), shoulder_l (Node3D), shoulder_r (Node3D)
func bind_pivots(torso: Node3D, head: Node3D, arm_l: Node3D, arm_r: Node3D, eye_l: Node3D = null, eye_r: Node3D = null, options: Dictionary = {}) -> void:
	_torso = torso
	_head = head
	_arm_l = arm_l
	_arm_r = arm_r
	_eye_l = eye_l
	_eye_r = eye_r
	_neck = options.get("neck", null) as Node3D
	_shoulder_l = options.get("shoulder_l", null) as Node3D
	_shoulder_r = options.get("shoulder_r", null) as Node3D
	if is_instance_valid(torso):
		if _neck == null:
			_neck = _find_optional_pivot(torso, ["NeckPivot", "Neck"])
		if _shoulder_l == null:
			_shoulder_l = _find_optional_pivot(torso, ["ShoulderLPivot", "ShoulderL"])
		if _shoulder_r == null:
			_shoulder_r = _find_optional_pivot(torso, ["ShoulderRPivot", "ShoulderR"])
	_brow_l = options.get("brow_l", null) as Node3D
	_brow_r = options.get("brow_r", null) as Node3D
	if _brow_l == null and is_instance_valid(head):
		_brow_l = head.find_child("SculptedBrow_L", true, false) as Node3D
	if _brow_r == null and is_instance_valid(head):
		_brow_r = head.find_child("SculptedBrow_R", true, false) as Node3D
	_canon_torso = _capture(torso)
	_canon_neck = _capture(_neck)
	_canon_head = _capture(head)
	_canon_shoulder_l = _capture(_shoulder_l)
	_canon_shoulder_r = _capture(_shoulder_r)
	_canon_arm_l = _capture(arm_l)
	_canon_arm_r = _capture(arm_r)
	_canon_eye_l = _capture(eye_l)
	_canon_eye_r = _capture(eye_r)
	_canon_brow_l = _capture(_brow_l)
	_canon_brow_r = _capture(_brow_r)
	_is_25d = (is_instance_valid(torso) and torso.get_node_or_null("CharacterWoodcut25D") != null) \
		or (is_instance_valid(arm_r) and arm_r.get_node_or_null("PropLayer25D") != null)
	_holds_lantern = is_instance_valid(arm_r) and arm_r.has_meta("holds_lantern")
	_ghost_hand = not _is_25d and is_instance_valid(arm_l) and arm_l.get_node_or_null("GhostHandLGLB") != null
	_relative = bool(options.get("relative", false))
	_arm_weight = float(options.get("arm_weight", 1.0))
	MotionProfiles.evaluate_pose_into(_neutral, _archetype, _params, _phase, 0.0, _is_25d,
		false, false, 0.0, 0.0, "", _holds_lantern, 0.0, true)


## Optional skeletal AnimationPlayer binding (zero requirement — falls back gracefully to pivots).
func bind_anim_player(anim_player: AnimationPlayer, skeleton: Skeleton3D = null) -> void:
	_anim_player = anim_player
	_skeleton = skeleton
	_anim_clip_map.clear()
	_anim_active_clip = ""
	if is_instance_valid(_anim_player):
		for an in _anim_player.get_animation_list():
			var low := str(an).to_lower()
			_anim_clip_map[low] = str(an)
		_sync_skeletal_clip(true)


func get_rig_mode() -> String:
	if is_instance_valid(_anim_player) and not _anim_clip_map.is_empty():
		return "skeletal"
	if _is_25d:
		return "25d"
	if (not is_instance_valid(_head)) or (_head.get_child_count() == 0):
		return "rigid_bust"
	return "multipivot"


func set_gaze_target(target: String, hold_sec: float = 0.0) -> void:
	_gaze_ambient.set_gaze(target, hold_sec)


func get_gaze_target() -> String:
	return _gaze_ambient.get_gaze_target()


func get_gaze_ambient() -> GazeAmbient:
	return _gaze_ambient


func step_ambient_scheduler(delta: float) -> String:
	return _gaze_ambient.step_ambient(delta, fsm.state, UiMotion.is_reduced_motion())


func trigger_ambient_gesture(gesture_kind: String = "") -> bool:
	if UiMotion.is_reduced_motion():
		return false
	var gk := gesture_kind.strip_edges().to_lower()
	if gk == "":
		gk = _gaze_ambient.pick_next_gesture_now()
	return request_with_context(State.State.GESTURE, State.GESTURE_SEC, {"gesture_kind": gk})


## idle_offset is the resting displacement from home that the live scene applies.
func bind_root(root: Node3D, idle_offset: Vector3 = Vector3.ZERO) -> void:
	_root = root
	_root_idle_offset = idle_offset
	if is_instance_valid(root):
		_root_home_pos = root.position
		_root_home_rot = root.rotation_degrees
		_root_home_scale = root.scale


func set_root_home(pos: Vector3, rot_deg: Vector3, scale: Vector3) -> void:
	_root_home_pos = pos
	_root_home_rot = rot_deg
	_root_home_scale = scale
	_write_root_home()


func bind_elimination_scale(node: Node3D, eliminated_scale: float) -> void:
	_scale_node = node
	_eliminated_scale = eliminated_scale
	var canon := _capture(node)
	if not canon.is_empty():
		_scale_home = canon[2]


func has_rig() -> bool:
	return is_instance_valid(_torso) or is_instance_valid(_head) or is_instance_valid(_root)


# --- Ownership claims -------------------------------------------------------

## Hands the root to a temporary effect. on_revoke must stop that effect; it runs when
## the presenter takes the root back (scene reset, or Reduced Motion if requested).
func claim_root(owner: StringName, on_revoke: Callable = Callable(), revoke_on_reduced_motion: bool = false) -> void:
	_root_claim = owner
	_root_revoke = on_revoke
	_root_revoke_on_rm = revoke_on_reduced_motion


func release_root(owner: StringName) -> void:
	if _root_claim == owner:
		_root_claim = &""
		_root_revoke = Callable()


func claim_pivots(owner: StringName) -> void:
	_pivot_claim = owner


func release_pivots(owner: StringName) -> void:
	if _pivot_claim == owner:
		_pivot_claim = &""


func get_root_owner() -> StringName:
	return _root_claim


func get_pivot_owner() -> StringName:
	return _pivot_claim


# --- State ------------------------------------------------------------------

func request(next_state: int, hold_sec: float = -1.0) -> bool:
	return request_with_context(next_state, hold_sec, {})


func request_with_context(next_state: int, hold_sec: float = -1.0, context: Dictionary = {}) -> bool:
	var hold := hold_sec
	if UiMotion.is_reduced_motion() and next_state == State.State.HIT:
		hold = State.HIT_REDUCED_SEC
	var ok: bool = fsm.request_with_context(next_state, hold, context)
	if ok:
		if context.has("gaze"):
			_gaze_ambient.set_gaze(str(context["gaze"]), float(context.get("gaze_hold", 0.9)))
		elif next_state == State.State.DRAW:
			_gaze_ambient.set_gaze("draw_deck", 0.55)
		elif next_state == State.State.ATTACK:
			_gaze_ambient.set_gaze("discard_pile", 0.50)
		_sync_skeletal_clip(false)
	_notify_if_changed()
	return ok


func set_conditions(thinking: bool, eliminated: bool) -> void:
	fsm.set_eliminated(eliminated)
	fsm.set_base(State.State.THINKING if thinking else State.State.IDLE)
	_apply_elimination_scale()
	_notify_if_changed()


func cancel_reaction() -> void:
	fsm.cancel_reaction()
	_notify_if_changed()


## Full lifecycle reset: IDLE, no claims, authored transforms.
func reset() -> void:
	_revoke_root()
	_pivot_claim = &""
	nervous = false
	fsm.reset()
	_gaze_ambient.reset_gaze()
	_anim_active_clip = ""
	restore_canonical()
	_notify_if_changed()


func on_reduced_motion_changed(enabled: bool) -> void:
	if not enabled:
		return # Next tick eases away from the current stable pose.
	if _root_revoke_on_rm:
		_revoke_root()
		_write_root_home()
	if fsm.state == State.State.HIT:
		fsm.limit_remaining(State.HIT_REDUCED_SEC)
	_apply(0.0, true)


# --- Per frame --------------------------------------------------------------

## Advances state time and writes the pose. `t` is the ambient animation clock.
func tick(delta: float, t: float) -> void:
	fsm.advance(delta)
	_gaze_ambient.step_gaze(delta, fsm.state, fsm.progress_01(), UiMotion.is_reduced_motion())
	_sync_skeletal_clip(false)
	_notify_if_changed()
	_last_t = t
	_apply(delta, false)


## Eases toward the current state's pose at ambient time `t` without advancing the state.
func preview_pose(delta: float, t: float) -> void:
	_last_t = t
	_apply(delta, false)


## Writes the current state's pose without easing (used for stable settling).
func settle() -> void:
	_apply(0.0, true)


func get_shader_sway_mult() -> float:
	return float(_pose.get("shader_sway_mult", 1.0))


func get_pose() -> Dictionary:
	return _pose


## Returns current upper-body articulation vectors (degrees) for automated verification
## across multipivot and rigid_bust rigs.
func get_articulation_snapshot() -> Dictionary:
	return {
		"torso_rot": _torso.rotation_degrees if is_instance_valid(_torso) else _last_torso_rot,
		"head_rot": _head.rotation_degrees if is_instance_valid(_head) else _last_head_rot,
		"shoulder_l_rot": _shoulder_l.rotation_degrees if is_instance_valid(_shoulder_l) else _last_shoulder_l_rot,
		"shoulder_r_rot": _shoulder_r.rotation_degrees if is_instance_valid(_shoulder_r) else _last_shoulder_r_rot,
		"arm_l_rot": _arm_l.rotation_degrees if is_instance_valid(_arm_l) else _last_arm_l_rot,
		"arm_r_rot": _arm_r.rotation_degrees if is_instance_valid(_arm_r) else _last_arm_r_rot,
	}


func restore_canonical() -> void:
	_restore(_torso, _canon_torso)
	_restore(_neck, _canon_neck)
	_restore(_head, _canon_head)
	_restore(_shoulder_l, _canon_shoulder_l)
	_restore(_shoulder_r, _canon_shoulder_r)
	_restore(_arm_l, _canon_arm_l)
	_restore(_arm_r, _canon_arm_r)
	_restore(_eye_l, _canon_eye_l)
	_restore(_eye_r, _canon_eye_r)
	_restore(_brow_l, _canon_brow_l)
	_restore(_brow_r, _canon_brow_r)
	_last_torso_rot = Vector3.ZERO
	_last_head_rot = Vector3.ZERO
	_last_shoulder_l_rot = Vector3.ZERO
	_last_shoulder_r_rot = Vector3.ZERO
	_last_arm_l_rot = Vector3.ZERO
	_last_arm_r_rot = Vector3.ZERO
	_write_root_home()
	if is_instance_valid(_scale_node):
		_scale_node.scale = _scale_home


# --- Internals --------------------------------------------------------------

func _apply(delta: float, snap: bool) -> void:
	var rm := UiMotion.is_reduced_motion()
	var s: int = fsm.state
	var play_t: float = fsm.attack_t()
	var recoil_t: float = fsm.recoil_t()
	var guard_t: float = fsm.guard_t()
	if rm:
		play_t = RM_ATTACK_T if s == State.State.ATTACK else 0.0
		recoil_t = State.HIT_REDUCED_SEC if s == State.State.HIT else 0.0
		guard_t = 1.0 if s == State.State.PARRY else 0.0
	var outcome := ""
	if s == State.State.VICTORY:
		outcome = "rival_victory"
	elif s == State.State.DEFEAT:
		outcome = "rival_defeat"
	MotionProfiles.evaluate_pose_into(_pose, _archetype, _params, _phase, _last_t, _is_25d,
		nervous and outcome == "", s == State.State.THINKING, play_t, recoil_t, outcome,
		_holds_lantern, guard_t, rm)

	var instant := snap or rm
	var k_head := 1.0 if instant else _ease_weight(HEAD_RATE, delta)
	var k_prop := 1.0 if instant else _ease_weight(PROP_RATE, delta)
	if _pivot_claim == &"":
		_apply_pivots(k_head, k_prop)
	if _root_claim == &"" and is_instance_valid(_root):
		_apply_root(delta, instant)
	_apply_elimination_scale()


func _apply_pivots(k_head: float, k_prop: float) -> void:
	var rigid_bust := (not is_instance_valid(_head)) or (_head.get_child_count() == 0)
	var torso_sy: float = _pose["torso_scale_y"]
	var rm := UiMotion.is_reduced_motion()
	var s: int = fsm.state
	var prog: float = fsm.progress_01()
	var env := sin(prog * PI) if prog > 0.0 else 0.0
	var play_t: float = fsm.attack_t()
	var recoil_t: float = fsm.recoil_t()
	var intensity := _gaze_ambient.intensity_mult
	var g_yaw: float = _gaze_ambient.gaze_yaw
	var g_pitch: float = _gaze_ambient.gaze_pitch
	var sh_amp: float = float(_traits.get("shoulder_shift_amp", 1.0))
	var chin_w: float = float(_traits.get("think_hand_to_chin", 0.6))
	var k_amp: float = float(_traits.get("king_flourish_amp", 1.15))
	var shock_amp: float = float(_traits.get("shock_recoil_amp", 0.9))
	var brow_amp: float = float(_traits.get("brow_expressiveness", 1.0))

	# Layered additive offsets for DRAW, ATTACK variants, REACT kinds, and ambient GESTUREs
	var ly_head_rot := Vector3.ZERO
	var ly_torso_pos := Vector3.ZERO
	var ly_torso_rot := Vector3.ZERO
	var ly_arm_l := Vector3.ZERO
	var ly_arm_r := Vector3.ZERO
	var ly_arm_r_pos := Vector3.ZERO
	var brow_lift: float = 0.0 # + = raised/surprised, - = furrowed/stern
	var brow_tilt: float = 0.0 # + = angry V inward, - = sad/worried

	if not rm:
		if s == State.State.THINKING:
			ly_torso_pos.z += 0.045 * sh_amp
			ly_torso_rot.x += 3.6
			ly_head_rot += Vector3(4.2, g_yaw * 0.5, sin(_last_t * 0.62 + _phase) * 2.8)
			ly_arm_l += Vector3(-16.0 * chin_w, 12.0 * chin_w, -6.0 * chin_w)
			brow_lift = -0.30 * brow_amp
			brow_tilt = 0.35 * brow_amp
		elif s == State.State.DRAW:
			# Reach left-forward toward draw deck (0..0.46), pull to chest (0.46..0.78), inspect card (0.78..1.0)
			var reach := sin(clampf(prog / 0.72, 0.0, 1.0) * PI)
			var inspect := sin(clampf((prog - 0.68) / 0.32, 0.0, 1.0) * PI)
			ly_torso_rot += Vector3(reach * 6.5, reach * -12.0 + inspect * 3.0, reach * -3.5)
			ly_torso_pos += Vector3(-reach * 0.04, 0.0, reach * 0.09)
			ly_head_rot += Vector3(reach * 4.0 + inspect * 7.5, -reach * 14.0, inspect * 3.0)
			ly_arm_r += Vector3(-reach * 34.0, reach * -18.0, reach * 10.0)
			ly_arm_r_pos += Vector3(-reach * 0.14, reach * 0.06, reach * 0.22)
		elif s == State.State.ATTACK:
			var av := fsm.action_variant
			if av == "king":
				var wind := sin(clampf(prog / 0.42, 0.0, 1.0) * PI)
				var slam := sin(clampf((prog - 0.30) / 0.55, 0.0, 1.0) * PI)
				ly_torso_pos += Vector3(0.0, wind * 0.035, -wind * 0.04 + slam * 0.14)
				ly_torso_rot += Vector3(-wind * 7.0 + slam * 11.5 * k_amp, slam * 8.5, 0.0)
				ly_head_rot += Vector3(-wind * 6.5 + slam * 7.0, 0.0, 0.0)
				ly_arm_r += Vector3(-wind * 42.0 + slam * 26.0, 0.0, wind * 14.0)
				ly_arm_r_pos += Vector3(0.0, wind * 0.12 - slam * 0.04, slam * 0.24)
				brow_tilt = 0.75 * brow_amp
				brow_lift = -0.25 * brow_amp
			elif av == "combo":
				var pulse2 := absf(sin(prog * TAU))
				ly_torso_pos.z += pulse2 * 0.10
				ly_torso_rot += Vector3(pulse2 * 8.5, sin(prog * TAU) * 7.0, 0.0)
				ly_arm_l += Vector3(-pulse2 * 22.0, 0.0, 0.0)
				ly_arm_r += Vector3(-pulse2 * 26.0, 0.0, 0.0)
				brow_tilt = 0.65 * brow_amp
			elif av == "ignis":
				ly_torso_pos += Vector3(0.0, env * 0.03, env * 0.11)
				ly_torso_rot += Vector3(env * 9.0, -env * 10.0, env * 4.0)
				ly_arm_r += Vector3(-env * 46.0, -env * 12.0, env * 12.0)
				brow_tilt = 0.85 * brow_amp
			else:
				ly_torso_pos.z += env * 0.06
				ly_torso_rot.x += env * 5.0
				ly_arm_r += Vector3(-env * 16.0, 0.0, 0.0)
		elif s == State.State.REACT:
			match fsm.reaction_kind:
				"suit_change":
					ly_head_rot += Vector3(env * 5.5, env * -6.0, env * 5.5)
					ly_arm_l += Vector3(-env * 10.0, 0.0, 0.0)
					brow_lift = 0.65 * env * brow_amp
				"penalty_shock":
					ly_torso_pos.z -= env * 0.075 * shock_amp
					ly_torso_rot += Vector3(-env * 8.5 * shock_amp, 0.0, sin(prog * TAU * 1.5) * 3.8 * env)
					ly_head_rot += Vector3(-env * 10.5 * shock_amp, 0.0, -env * 5.0)
					ly_arm_l += Vector3(-env * 18.0, 0.0, -env * 8.0)
					ly_arm_r += Vector3(-env * 18.0, 0.0, env * 8.0)
					brow_lift = 0.90 * env * brow_amp
					brow_tilt = -0.35 * env * brow_amp
				"king_awe":
					ly_torso_pos.z -= env * 0.065 * shock_amp
					ly_torso_rot.x -= env * 7.5 * shock_amp
					ly_head_rot += Vector3(-env * 9.0, 0.0, env * 3.5)
					brow_lift = 1.0 * env * brow_amp
				"combo_shock":
					ly_torso_pos.z -= env * 0.08 * shock_amp
					ly_torso_rot += Vector3(-env * 9.0 * shock_amp, 0.0, sin(prog * TAU * 2.0) * 3.5 * env)
					brow_lift = 0.70 * env * brow_amp
					brow_tilt = 0.45 * env * brow_amp
				"ignis_burn":
					ly_torso_pos.z -= env * 0.11 * shock_amp
					ly_torso_rot += Vector3(-env * 12.0 * shock_amp, sin(prog * TAU * 2.5) * 6.0 * env, 0.0)
					brow_tilt = 0.90 * env * brow_amp
				_: # acknowledge
					ly_head_rot += Vector3(env * 7.0, 0.0, env * 2.0)
					brow_lift = 0.20 * env * brow_amp
		elif s == State.State.GESTURE:
			match fsm.gesture_kind:
				"inspect_hand":
					ly_head_rot += Vector3(env * 9.5, sin(prog * PI * 2.0) * 5.0, env * 3.5)
					ly_torso_rot.x += env * 2.5
					brow_lift = -0.18 * env * brow_amp
				"inspect_table":
					ly_head_rot += Vector3(env * 7.0, sin(prog * TAU) * 10.5, 0.0)
					ly_torso_rot.y += sin(prog * TAU) * 3.5
				"weight_shift":
					var ws := sin(prog * PI) * (1.0 if fmod(_phase, 2.0) < 1.0 else -1.0)
					ly_torso_pos.x += ws * 0.048 * sh_amp
					ly_torso_rot.z += ws * 4.2 * sh_amp
				"adjust_prop":
					ly_arm_r += Vector3(-env * 14.0, env * 6.0, env * 9.0)
					ly_head_rot += Vector3(env * 3.0, -env * 4.0, env * 2.5)
				"chin_think":
					ly_arm_l += Vector3(-env * 24.0 * chin_w, env * 14.0 * chin_w, -env * 6.0)
					ly_head_rot += Vector3(env * 6.5, env * 4.0, -env * 4.5)
					brow_lift = -0.28 * env * brow_amp
					brow_tilt = 0.30 * env * brow_amp
				"knuckle_roll":
					ly_arm_l += Vector3(-env * 12.0, 0.0, sin(prog * TAU * 2.0) * 6.0 * env)
					ly_arm_r += Vector3(-env * 12.0, 0.0, -sin(prog * TAU * 2.0) * 6.0 * env)
					ly_torso_rot.x += env * 3.5
					brow_tilt = 0.35 * env * brow_amp
				_: # glance_player
					ly_head_rot += Vector3(-env * 2.5, sin(prog * PI) * 4.0, env * 2.8)
					brow_lift = 0.25 * env * brow_amp
		elif s == State.State.HIT:
			brow_tilt = -0.45 * brow_amp
			brow_lift = 0.65 * brow_amp
		elif s == State.State.VICTORY:
			brow_lift = 0.45 * brow_amp
		elif s == State.State.DEFEAT:
			brow_tilt = -0.65 * brow_amp
			brow_lift = -0.25 * brow_amp

	var pose_torso_rot: Vector3 = _pose.get("torso_rot_deg", Vector3.ZERO)
	var pose_torso_pos: Vector3 = _pose.get("torso_pos_off", Vector3.ZERO)
	var pose_neck_rot: Vector3 = _pose.get("neck_rot_deg", Vector3.ZERO)
	var pose_sh_l_rot: Vector3 = _pose.get("shoulder_l_rot_deg", Vector3.ZERO)
	var pose_sh_r_rot: Vector3 = _pose.get("shoulder_r_rot_deg", Vector3.ZERO)
	var has_neck := is_instance_valid(_neck) and not _canon_neck.is_empty()
	var has_sh_l := is_instance_valid(_shoulder_l) and not _canon_shoulder_l.is_empty()
	var has_sh_r := is_instance_valid(_shoulder_r) and not _canon_shoulder_r.is_empty()

	_last_torso_rot = pose_torso_rot if not rm else Vector3.ZERO
	_last_shoulder_l_rot = pose_sh_l_rot if not rm else Vector3.ZERO
	_last_shoulder_r_rot = pose_sh_r_rot if not rm else Vector3.ZERO

	if is_instance_valid(_torso) and not _canon_torso.is_empty():
		var sc: Vector3 = _canon_torso[2]
		if rigid_bust and not rm:
			var breath_delta := (torso_sy - 1.0) * 1.95 * intensity
			_torso.scale = Vector3(sc.x * (1.0 - breath_delta * 0.14), sc.y * (1.0 + breath_delta), sc.z * (1.0 + breath_delta * 0.14))
		else:
			_torso.scale = Vector3(sc.x, sc.y * torso_sy, sc.z)
		var pos: Vector3 = _canon_torso[0]
		var rot: Vector3 = _canon_torso[1]
		if _relative or rigid_bust:
			var lean: float = _pose["root_lean_z_off"]
			var pitch: float = _pose["root_pitch_off"]
			var sway: float = _pose["root_sway_z"]
			var extra_pos := Vector3(0.0, 0.0, lean * 0.5) + ly_torso_pos + (pose_torso_pos * intensity if not rm else Vector3.ZERO)
			var extra_rot := Vector3(pitch * 0.45, 0.0, sway * 0.5) + ly_torso_rot + (pose_torso_rot * intensity if not rm else Vector3.ZERO)
			if rigid_bust and not rm:
				# Multi-axis asymmetric micro-choreography replacing single-axis vertical sine rocking:
				# breathing chest lift vs asynchronous shoulder twist differential vs decoupled gaze tracking
				var h_rot: Vector3 = _pose["head_rot_deg"]
				var sh_twist := (pose_sh_r_rot.z - pose_sh_l_rot.z) * 0.45
				var idle_yaw := clampf((h_rot.y * 0.52 + g_yaw * 0.68 + pose_neck_rot.y * 0.55) * intensity + sh_twist, -18.0, 18.0)
				var idle_pitch := clampf((h_rot.x * 0.34 + g_pitch * 0.52 + pose_neck_rot.x * 0.40) * intensity, -10.0, 14.0)
				var idle_roll := clampf((pose_torso_rot.z * 0.72 + (pose_sh_l_rot.x - pose_sh_r_rot.x) * 0.28) * sh_amp * intensity, -8.5, 8.5)
				var wt_x := pose_torso_pos.x * 1.45 * sh_amp * intensity
				var rise_y := pose_torso_pos.y * 1.15 * intensity
				extra_pos += Vector3(wt_x, rise_y, 0.0)
				extra_rot += Vector3(idle_pitch, idle_yaw, idle_roll)
				if not has_neck and ((not is_instance_valid(_head)) or (_head.get_child_count() == 0)):
					extra_rot += ly_head_rot * 0.55
				if s == State.State.ATTACK and fsm.action_variant == "normal":
					var atk_lunge := sin(clampf(play_t * 2.2, 0.0, 1.0) * PI)
					extra_pos.z += atk_lunge * 0.12
					extra_rot.x += atk_lunge * 9.5
					extra_rot.y += atk_lunge * 7.5
				elif s == State.State.HIT:
					var rec_w := clampf(recoil_t * 2.1, 0.0, 1.0) * shock_amp
					extra_pos.z -= rec_w * 0.11
					extra_rot.x -= rec_w * 9.0
					extra_rot.z += sin(_last_t * 28.0) * rec_w * 4.8
			_torso.position = _torso.position.lerp(pos + extra_pos, k_head)
			_torso.rotation_degrees = _torso.rotation_degrees.lerp(rot + extra_rot, k_head)
		elif not _is_25d:
			# Multipivot GLB rig: independent breathing chest lift + subtle asynchronous twist/roll
			var mp_pos := ly_torso_pos + (pose_torso_pos * intensity if not rm else Vector3.ZERO)
			var mp_rot := ly_torso_rot + (pose_torso_rot * 0.65 * intensity if not rm else Vector3.ZERO)
			_torso.position = _torso.position.lerp(pos + mp_pos, k_head)
			_torso.rotation_degrees = _torso.rotation_degrees.lerp(rot + mp_rot, k_head)
		_last_torso_rot = _torso.rotation_degrees

	if has_neck:
		var neck_target: Vector3 = _canon_neck[1]
		if not rm and not _is_25d:
			neck_target += (pose_neck_rot + ly_head_rot * 0.35) * intensity
		_neck.rotation_degrees = _neck.rotation_degrees.lerp(neck_target, k_head)

	if is_instance_valid(_head) and not _canon_head.is_empty():
		var head_rot: Vector3 = _pose["head_rot_deg"]
		if not rm and not _is_25d:
			var neck_share := Vector3.ZERO if has_neck else pose_neck_rot * 0.55
			head_rot += (Vector3(g_pitch * 0.55, g_yaw * 0.85, 0.0) + neck_share) * intensity + ly_head_rot * (0.65 if has_neck else 1.0)
		elif not rm and _is_25d:
			head_rot.z = clampf(head_rot.z + ly_head_rot.z * 0.5, -9.0, 9.0)
		if _relative:
			head_rot = (_canon_head[1] as Vector3) + head_rot - (_neutral["head_rot_deg"] as Vector3)
		_head.rotation_degrees = _head.rotation_degrees.lerp(head_rot, k_head)
		_head.position = _head.position.lerp((_canon_head[0] as Vector3) + (_pose["head_pos_off"] as Vector3), k_head)
		_last_head_rot = _head.rotation_degrees
	else:
		_last_head_rot = ((_pose["head_rot_deg"] as Vector3) + pose_neck_rot * 0.5) if not rm else Vector3.ZERO

	if has_sh_l:
		var shl_target: Vector3 = _canon_shoulder_l[1]
		if not rm and not _is_25d:
			shl_target += (pose_sh_l_rot + Vector3(ly_arm_l.x * 0.25, 0.0, ly_arm_l.z * 0.30)) * intensity
		_shoulder_l.rotation_degrees = _shoulder_l.rotation_degrees.lerp(shl_target, k_head)
		_last_shoulder_l_rot = _shoulder_l.rotation_degrees
	if has_sh_r:
		var shr_target: Vector3 = _canon_shoulder_r[1]
		if not rm and not _is_25d:
			shr_target += (pose_sh_r_rot + Vector3(ly_arm_r.x * 0.25, 0.0, ly_arm_r.z * 0.30)) * intensity
		_shoulder_r.rotation_degrees = _shoulder_r.rotation_degrees.lerp(shr_target, k_prop)
		_last_shoulder_r_rot = _shoulder_r.rotation_degrees

	if is_instance_valid(_arm_l) and not _canon_arm_l.is_empty():
		var rot_l: Vector3 = _pose["arm_l_rot_deg"]
		if _ghost_hand:
			rot_l.x -= 6.0
		if not rm and not _is_25d:
			var sh_l_carry := Vector3.ZERO if has_sh_l else pose_sh_l_rot * 0.55
			rot_l += (ly_arm_l + sh_l_carry) * intensity
		if _relative:
			rot_l = (_canon_arm_l[1] as Vector3) + (rot_l - (_neutral["arm_l_rot_deg"] as Vector3)) * _arm_weight
		_arm_l.rotation_degrees = _arm_l.rotation_degrees.lerp(rot_l, k_head)
		_last_arm_l_rot = _arm_l.rotation_degrees
	else:
		_last_arm_l_rot = (_pose["arm_l_rot_deg"] as Vector3) if not rm else Vector3.ZERO

	if is_instance_valid(_arm_r) and not _canon_arm_r.is_empty():
		var rot_r: Vector3 = _pose["arm_r_rot_deg"]
		var off_r: Vector3 = _pose["arm_r_pos_off"]
		if not rm and not _is_25d:
			var sh_r_carry := Vector3.ZERO if has_sh_r else pose_sh_r_rot * 0.55
			rot_r += (ly_arm_r + sh_r_carry) * intensity
			off_r += ly_arm_r_pos * intensity
		if _relative:
			rot_r = (_canon_arm_r[1] as Vector3) + (rot_r - (_neutral["arm_r_rot_deg"] as Vector3)) * _arm_weight
			off_r *= _arm_weight
		_arm_r.rotation_degrees = _arm_r.rotation_degrees.lerp(rot_r, k_prop)
		_arm_r.position = _arm_r.position.lerp((_canon_arm_r[0] as Vector3) + off_r, k_prop)
		_last_arm_r_rot = _arm_r.rotation_degrees
	else:
		_last_arm_r_rot = (_pose["arm_r_rot_deg"] as Vector3) if not rm else Vector3.ZERO

	var eye_sy: float = _pose["eye_scale_y"]
	var eye_off: Vector2 = _gaze_ambient.eye_offset
	if is_instance_valid(_eye_l) and not _canon_eye_l.is_empty():
		_eye_l.scale.y = (_canon_eye_l[2] as Vector3).y * eye_sy
		if not rm and not _is_25d:
			var ep_l: Vector3 = _canon_eye_l[0]
			_eye_l.position = _eye_l.position.lerp(ep_l + Vector3(eye_off.x * 0.008, eye_off.y * 0.005, 0.0), k_head)
	if is_instance_valid(_eye_r) and not _canon_eye_r.is_empty():
		_eye_r.scale.y = (_canon_eye_r[2] as Vector3).y * eye_sy
		if not rm and not _is_25d:
			var ep_r: Vector3 = _canon_eye_r[0]
			_eye_r.position = _eye_r.position.lerp(ep_r + Vector3(eye_off.x * 0.008, eye_off.y * 0.005, 0.0), k_head)

	# Expressive sculpted brows on multi-part GLB rigs (zero crash when absent)
	if is_instance_valid(_brow_l) and not _canon_brow_l.is_empty():
		var bp_l: Vector3 = _canon_brow_l[0]
		var br_l: Vector3 = _canon_brow_l[1]
		_brow_l.position = _brow_l.position.lerp(bp_l + Vector3(0.0, brow_lift * 0.012, 0.0), k_head)
		_brow_l.rotation_degrees = _brow_l.rotation_degrees.lerp(br_l + Vector3(0.0, 0.0, -brow_tilt * 10.0), k_head)
	if is_instance_valid(_brow_r) and not _canon_brow_r.is_empty():
		var bp_r: Vector3 = _canon_brow_r[0]
		var br_r: Vector3 = _canon_brow_r[1]
		_brow_r.position = _brow_r.position.lerp(bp_r + Vector3(0.0, brow_lift * 0.012, 0.0), k_head)
		_brow_r.rotation_degrees = _brow_r.rotation_degrees.lerp(br_r + Vector3(0.0, 0.0, brow_tilt * 10.0), k_head)


func _resolve_skeletal_clip(logical_name: String) -> String:
	var key := logical_name.to_lower()
	if _anim_clip_map.has(key):
		return str(_anim_clip_map[key])
	for k in _anim_clip_map.keys():
		if key in str(k):
			return str(_anim_clip_map[k])
	return ""


func _sync_skeletal_clip(snap: bool) -> void:
	if not is_instance_valid(_anim_player) or _anim_clip_map.is_empty():
		return
	var desired := "idle"
	match fsm.state:
		State.State.THINKING: desired = "thinking"
		State.State.DRAW: desired = "draw"
		State.State.ATTACK: desired = "attack_dramatic"
		State.State.HIT, State.State.PARRY: desired = "hit_reaction"
		State.State.REACT: desired = "hit_reaction" if fsm.reaction_kind in ["penalty_shock", "ignis_burn", "combo_shock"] else "thinking"
		State.State.VICTORY: desired = "victory"
		State.State.DEFEAT: desired = "defeat"
		_: desired = "idle"
	var clip := _resolve_skeletal_clip(desired)
	if clip == "":
		clip = _resolve_skeletal_clip("attack") if desired == "attack_dramatic" else _resolve_skeletal_clip("idle")
	if clip == "" or (clip == _anim_active_clip and not snap and _anim_player.is_playing()):
		return
	_anim_active_clip = clip
	var rm := UiMotion.is_reduced_motion()
	_anim_player.play(clip, 0.0 if (snap or rm) else 0.20)
	if rm:
		var anim := _anim_player.get_animation(clip)
		if anim:
			_anim_player.seek(0.0 if desired == "idle" else minf(anim.length * 0.45, 0.60), true)
			_anim_player.speed_scale = 0.0
	else:
		_anim_player.speed_scale = 1.0


func _apply_root(delta: float, instant: bool) -> void:
	var lean: float = _pose["root_lean_z_off"]
	var pitch: float = _pose["root_pitch_off"]
	var sway: float = _pose["root_sway_z"]
	var target := _root_home_pos + _root_idle_offset + Vector3(0.0, -0.01 if nervous else 0.0, lean)
	var k_pos := 1.0 if instant else _ease_weight(ROOT_POS_RATE, delta)
	var k_rot := 1.0 if instant else _ease_weight(ROOT_ROT_RATE, delta)
	_root.position = _root.position.lerp(target, k_pos)
	var rot := _root.rotation_degrees
	rot.x = lerpf(rot.x, _root_home_rot.x + pitch, k_rot)
	rot.y = _root_home_rot.y
	rot.z = _root_home_rot.z + sway
	_root.rotation_degrees = rot


func _apply_elimination_scale() -> void:
	if is_instance_valid(_scale_node):
		_scale_node.scale = _scale_home * (_eliminated_scale if fsm.eliminated else 1.0)


func _write_root_home() -> void:
	if _root_claim != &"" or not is_instance_valid(_root):
		return
	_root.position = _root_home_pos
	_root.rotation_degrees = _root_home_rot
	_root.scale = _root_home_scale


func _revoke_root() -> void:
	if _root_claim == &"":
		return
	var cb := _root_revoke
	_root_claim = &""
	_root_revoke = Callable()
	_root_revoke_on_rm = false
	if cb.is_valid():
		cb.call()


func _notify_if_changed() -> void:
	if fsm.epoch == _seen_epoch:
		return
	var previous := _seen_state
	_seen_epoch = fsm.epoch
	_seen_state = fsm.state
	if on_state_changed.is_valid():
		on_state_changed.call(self, previous, fsm.state)


## Exponential smoothing weight: the same curve whatever the frame rate.
static func _ease_weight(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * maxf(0.0, delta))


## Authored transform, remembered on the node so a later re-bind cannot capture a mid-animation pose.
static func _capture(node: Node3D) -> Array:
	if not is_instance_valid(node):
		return []
	if not node.has_meta(CANON_META):
		node.set_meta(CANON_META, [node.position, node.rotation_degrees, node.scale])
	return node.get_meta(CANON_META)


static func _find_optional_pivot(root: Node3D, names: Array[String]) -> Node3D:
	if not is_instance_valid(root):
		return null
	for nm in names:
		var found := root.find_child(nm, true, false) as Node3D
		if is_instance_valid(found):
			return found
	return null


static func _restore(node: Node3D, canon: Array) -> void:
	if is_instance_valid(node) and not canon.is_empty():
		node.position = canon[0]
		node.rotation_degrees = canon[1]
		node.scale = canon[2]
