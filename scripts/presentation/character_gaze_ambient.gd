class_name CharacterGazeAmbient
extends RefCounted

## LIALO Phase 7 — Contextual Gaze, Deterministic Character Individuality & Ambient Behaviour Scheduler.
## Pure RefCounted helper owned by CharacterPresenter (zero nodes, zero tweens, allocation-free stepping).

const StateEnum := preload("res://scripts/presentation/character_presentation_state.gd")
const MotionProfiles := preload("res://scripts/battle/character_motion_profiles.gd")

const GAZE_RATE: float = 6.5

## target_id -> {"yaw": float (deg), "pitch": float (deg), "eye": Vector2 (normalized offset)}
const GAZE_TARGETS := {
	"player":      {"yaw": 0.0,   "pitch": 2.0,  "eye": Vector2(0.0, 0.0)},
	"own_hand":    {"yaw": 0.0,   "pitch": 13.5, "eye": Vector2(0.0, -0.35)},
	"discard_pile":{"yaw": 2.0,   "pitch": 9.0,  "eye": Vector2(0.05, -0.22)},
	"draw_deck":   {"yaw": -15.5, "pitch": 10.5, "eye": Vector2(-0.42, -0.24)},
	"player_card": {"yaw": 4.0,   "pitch": 10.0, "eye": Vector2(0.10, -0.24)},
	"ignis_flask": {"yaw": 14.0,  "pitch": 9.5,  "eye": Vector2(0.38, -0.20)},
	"table_sweep": {"yaw": -9.0,  "pitch": 7.5,  "eye": Vector2(-0.24, -0.16)},
}

const DEFAULT_GESTURE_POOL: Array[String] = [
	"glance_player",
	"inspect_hand",
	"inspect_table",
	"weight_shift",
	"adjust_prop",
	"chin_think",
	"knuckle_roll",
]

var char_id: String = ""
var archetype: String = ""

## Deterministic per-character individuality (ensures two same-archetype rivals differ visibly).
var cadence_mult: float = 1.0
var intensity_mult: float = 1.0
var posture_yaw_bias: float = 0.0
var signature_gesture: String = "glance_player"

var current_target: String = "player"
var _override_target: String = ""
var _override_remaining: float = 0.0
var _think_switch_timer: float = 0.0
var _think_look_discard: bool = false

var gaze_yaw: float = 0.0
var gaze_pitch: float = 2.0
var eye_offset: Vector2 = Vector2.ZERO

var _rng := RandomNumberGenerator.new()
var _ambient_timer: float = 4.2
var _last_gesture: String = ""
var _gesture_weights: Dictionary = {}


func set_character(p_char_id: String, p_archetype: String = "") -> void:
	char_id = p_char_id.strip_edges().to_lower()
	archetype = p_archetype if p_archetype != "" else MotionProfiles.get_archetype(char_id)
	var h: int = abs(char_id.hash())
	_rng.seed = int(h if h != 0 else 1337)
	# Deterministic individuality knobs derived from character ID hash
	cadence_mult = 0.86 + float(h % 31) * 0.01          # 0.86 .. 1.16
	intensity_mult = 0.88 + float((h / 7) % 31) * 0.01  # 0.88 .. 1.18
	posture_yaw_bias = (float((h / 19) % 51) - 25.0) * 0.10 # -2.5 .. +2.5 deg
	_gesture_weights = MotionProfiles.get_gesture_weights(char_id)
	signature_gesture = DEFAULT_GESTURE_POOL[h % DEFAULT_GESTURE_POOL.size()]
	_last_gesture = ""
	_ambient_timer = _next_interval()
	reset_gaze()


func reset_gaze() -> void:
	current_target = "player"
	_override_target = ""
	_override_remaining = 0.0
	_think_switch_timer = 0.0
	_think_look_discard = false
	var base: Dictionary = GAZE_TARGETS["player"]
	gaze_yaw = float(base["yaw"]) + posture_yaw_bias
	gaze_pitch = float(base["pitch"])
	eye_offset = base["eye"] as Vector2


func set_gaze(target: String, hold_sec: float = 0.0) -> void:
	var key := target.strip_edges().to_lower()
	if not GAZE_TARGETS.has(key):
		return
	current_target = key
	if hold_sec > 0.0:
		_override_target = key
		_override_remaining = hold_sec
	else:
		_override_target = ""
		_override_remaining = 0.0


func get_gaze_target() -> String:
	return current_target


func step_gaze(delta: float, fsm_state: int, action_progress: float, reduced_motion: bool) -> void:
	if _override_remaining > 0.0:
		_override_remaining = maxf(0.0, _override_remaining - delta)
		if _override_remaining <= 0.0001:
			_override_target = ""

	var desired := _resolve_desired_target(delta, fsm_state, action_progress)
	current_target = desired
	var entry: Dictionary = GAZE_TARGETS.get(desired, GAZE_TARGETS["player"])
	var t_yaw := float(entry["yaw"]) + posture_yaw_bias
	var t_pitch := float(entry["pitch"])
	var t_eye: Vector2 = entry["eye"] as Vector2

	if reduced_motion:
		# Reduced Motion keeps clean instant-gentle eye alignment without wandering.
		gaze_yaw = posture_yaw_bias * 0.5
		gaze_pitch = 2.0
		eye_offset = Vector2.ZERO
		return

	var k := 1.0 - exp(-GAZE_RATE * maxf(0.0, delta))
	gaze_yaw = lerpf(gaze_yaw, t_yaw, k)
	gaze_pitch = lerpf(gaze_pitch, t_pitch, k)
	eye_offset = eye_offset.lerp(t_eye, k)


func step_ambient(delta: float, fsm_state: int, reduced_motion: bool) -> String:
	if reduced_motion or fsm_state != StateEnum.State.IDLE:
		return ""
	_ambient_timer -= maxf(0.0, delta)
	if _ambient_timer > 0.0:
		return ""
	_ambient_timer = _next_interval()
	var chosen := _pick_weighted_gesture()
	if chosen != "":
		_last_gesture = chosen
	return chosen


func pick_next_gesture_now() -> String:
	var chosen := _pick_weighted_gesture()
	if chosen != "":
		_last_gesture = chosen
	return chosen


func _resolve_desired_target(delta: float, fsm_state: int, action_progress: float) -> String:
	if _override_target != "" and _override_remaining > 0.0:
		return _override_target
	match fsm_state:
		StateEnum.State.THINKING:
			_think_switch_timer -= maxf(0.0, delta)
			if _think_switch_timer <= 0.0:
				_think_look_discard = not _think_look_discard
				_think_switch_timer = 1.05 if _think_look_discard else 1.45
			return "discard_pile" if _think_look_discard else "own_hand"
		StateEnum.State.DRAW:
			return "draw_deck" if action_progress < 0.62 else "own_hand"
		StateEnum.State.ATTACK:
			return "discard_pile" if action_progress > 0.20 else "own_hand"
		StateEnum.State.HIT, StateEnum.State.PARRY:
			return "player"
		StateEnum.State.VICTORY:
			return "player"
		StateEnum.State.DEFEAT:
			return "discard_pile"
		_:
			return "player"


func _next_interval() -> float:
	return _rng.randf_range(3.2, 6.4) * cadence_mult


func _pick_weighted_gesture() -> String:
	var total := 0.0
	var candidates: Array[String] = []
	var weights: Array[float] = []
	for g in DEFAULT_GESTURE_POOL:
		if g == _last_gesture:
			continue
		var w := float(_gesture_weights.get(g, 1.0))
		if g == signature_gesture:
			w *= 1.35
		if w <= 0.01:
			continue
		candidates.append(g)
		weights.append(w)
		total += w
	if candidates.is_empty():
		return "glance_player"
	var roll := _rng.randf() * total
	var acc := 0.0
	for i in range(candidates.size()):
		acc += weights[i]
		if roll <= acc:
			return candidates[i]
	return candidates[0]
