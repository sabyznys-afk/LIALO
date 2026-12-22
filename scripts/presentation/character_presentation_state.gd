class_name CharacterPresentationState
extends RefCounted

## v0.5.0 Phase 5 Task 3 — per-character presentation state machine.
## Pure data: no nodes, no tweens, no signals, no gameplay authority. Time only moves
## through advance(delta), so behaviour is identical at any frame rate.
##
## Layers, lowest to highest:
##   base      IDLE / THINKING    level condition, resumed when a reaction ends
##   ambient   GESTURE            timed, priority 1 (preempted by any >= 2)
##   action    ATTACK / DRAW      timed, priority 3
##   reaction  REACT              timed, priority 3 (newest wins; contextual ack/shock/awe)
##   reaction  HIT / PARRY        timed, priority 4 (newest wins)
##   terminal  VICTORY / DEFEAT   priority 5, locked until reset()
## `eliminated` is a level condition (multiplayer seat out of the match): the running
## HIT is allowed to finish, then the character rests in DEFEAT and ignores reactions.

enum State { IDLE, THINKING, ATTACK, HIT, PARRY, VICTORY, DEFEAT, DRAW, REACT, GESTURE }

const PRIORITIES: Array[int] = [1, 2, 3, 4, 4, 5, 5, 3, 3, 1]

const ATTACK_SEC: float = 1.0 / 2.2
const ATTACK_KING_SEC: float = 0.72
const ATTACK_COMBO_SEC: float = 0.62
const ATTACK_IGNIS_SEC: float = 0.78
const DRAW_SEC: float = 0.78
const REACT_SEC: float = 0.62
const GESTURE_SEC: float = 1.35
const HIT_SEC: float = 0.48
const HIT_INTENSE_SEC: float = 0.82
const HIT_REDUCED_SEC: float = 0.36
const PARRY_SEC: float = 0.60

var state: int = State.IDLE
var base_state: int = State.IDLE
var duration: float = 0.0
var remaining: float = 0.0
var eliminated: bool = false
var action_variant: String = "normal"
var reaction_kind: String = ""
var gesture_kind: String = ""
## Bumped on every state entry and reset. Deferred callbacks capture it and check
## is_current() so a superseded animation can never act on the newer one.
var epoch: int = 0

var _outcome_locked: bool = false


static func default_hold(next_state: int) -> float:
	match next_state:
		State.ATTACK:
			return ATTACK_SEC
		State.DRAW:
			return DRAW_SEC
		State.REACT:
			return REACT_SEC
		State.GESTURE:
			return GESTURE_SEC
		State.HIT:
			return HIT_SEC
		State.PARRY:
			return PARRY_SEC
	return 0.0


static func state_name(s: int) -> String:
	return State.keys()[s] if s >= 0 and s < State.size() else "UNKNOWN"


func is_terminal() -> bool:
	return _outcome_locked or eliminated


func is_current(captured_epoch: int) -> bool:
	return captured_epoch == epoch


## Explicit transition request. Returns false when the rules reject it.
func request(next_state: int, hold_sec: float = -1.0) -> bool:
	return request_with_context(next_state, hold_sec, {})


## Context-aware transition request carrying variant/reaction/gesture metadata.
func request_with_context(next_state: int, hold_sec: float = -1.0, context: Dictionary = {}) -> bool:
	if next_state < 0 or next_state >= State.size():
		return false
	if next_state == State.IDLE or next_state == State.THINKING:
		return set_base(next_state)
	if next_state == State.VICTORY or next_state == State.DEFEAT:
		if _outcome_locked or (eliminated and next_state == State.VICTORY):
			return false
		_outcome_locked = true
		action_variant = "normal"
		reaction_kind = ""
		gesture_kind = ""
		_enter(next_state, 0.0)
		return true
	if is_terminal():
		return false
	if PRIORITIES[next_state] < PRIORITIES[state]:
		return false
	# Ambient gestures never interrupt thinking, reactions, or actions.
	if next_state == State.GESTURE and state != State.IDLE and state != State.GESTURE:
		return false
	var eff_hold := hold_sec if hold_sec > 0.0 else default_hold(next_state)
	if next_state == State.ATTACK:
		var av := str(context.get("action_variant", "normal")).strip_edges().to_lower()
		action_variant = av if av != "" else "normal"
		if hold_sec <= 0.0:
			match action_variant:
				"king": eff_hold = ATTACK_KING_SEC
				"combo": eff_hold = ATTACK_COMBO_SEC
				"ignis": eff_hold = ATTACK_IGNIS_SEC
		reaction_kind = ""
		gesture_kind = ""
	elif next_state == State.REACT:
		reaction_kind = str(context.get("reaction_kind", "acknowledge")).strip_edges().to_lower()
		if reaction_kind == "":
			reaction_kind = "acknowledge"
		action_variant = "normal"
		gesture_kind = ""
	elif next_state == State.GESTURE:
		gesture_kind = str(context.get("gesture_kind", "glance_player")).strip_edges().to_lower()
		if gesture_kind == "":
			gesture_kind = "glance_player"
		action_variant = "normal"
		reaction_kind = ""
	else:
		action_variant = str(context.get("action_variant", "normal"))
		reaction_kind = str(context.get("reaction_kind", ""))
		gesture_kind = ""
	_enter(next_state, eff_hold)
	return true


## Records the resting state. Never interrupts a reaction or a terminal state.
## Returns true only when the visible state is the requested base afterwards.
func set_base(next_base: int) -> bool:
	if next_base != State.IDLE and next_base != State.THINKING:
		return false
	base_state = next_base
	# Allow THINKING to preempt a low-priority ambient GESTURE immediately.
	if next_base == State.THINKING and state == State.GESTURE and not is_terminal():
		gesture_kind = ""
		_enter(next_base, 0.0)
		return true
	if is_terminal() or (state != State.IDLE and state != State.THINKING):
		return false
	if state != next_base:
		_enter(next_base, 0.0)
	return true


func set_eliminated(value: bool) -> void:
	if value == eliminated:
		return
	eliminated = value
	if _outcome_locked:
		return
	if value:
		if state != State.HIT:
			_enter(State.DEFEAT, 0.0)
	else:
		_enter(base_state, 0.0)


func advance(delta: float) -> void:
	if remaining <= 0.0 or delta <= 0.0:
		return
	remaining = maxf(0.0, remaining - delta)
	if remaining <= 0.00001:
		_settle()


## Ends the running ATTACK / HIT / PARRY early. Terminal states are untouched.
func cancel_reaction() -> void:
	if remaining > 0.0:
		_settle()


## Shortens the running reaction (used when Reduced Motion is switched on mid-state).
func limit_remaining(max_sec: float) -> void:
	if remaining > max_sec:
		remaining = max_sec
		duration = max_sec


func reset() -> void:
	eliminated = false
	_outcome_locked = false
	action_variant = "normal"
	reaction_kind = ""
	gesture_kind = ""
	base_state = State.IDLE
	_enter(State.IDLE, 0.0)


## 0 → 1 normalized elapsed progress over the active timed state (0 when untimed).
func progress_01() -> float:
	if duration <= 0.0:
		return 0.0
	return clampf(1.0 - (remaining / duration), 0.0, 1.0)


## 1 → 0 over the attack, matching CharacterMotionProfiles "play_anim_t".
func attack_t() -> float:
	return remaining / duration if state == State.ATTACK and duration > 0.0 else 0.0


## Seconds of hit reaction left, matching CharacterMotionProfiles "recoil_t".
func recoil_t() -> float:
	return remaining if state == State.HIT else 0.0


## 0..1 guard envelope: quick raise, hold, quick release.
func guard_t() -> float:
	if state != State.PARRY or duration <= 0.0:
		return 0.0
	return clampf(minf((duration - remaining) / 0.12, remaining / 0.18), 0.0, 1.0)


func _settle() -> void:
	action_variant = "normal"
	reaction_kind = ""
	gesture_kind = ""
	_enter(State.DEFEAT if eliminated else base_state, 0.0)


func _enter(next_state: int, hold_sec: float) -> void:
	state = next_state
	duration = hold_sec
	remaining = hold_sec
	epoch += 1
