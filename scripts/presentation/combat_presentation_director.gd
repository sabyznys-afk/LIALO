class_name CombatPresentationDirector
extends Node

## Scene-local Presentation Coordinator for LIALO Official v0.5.0 Phase 5 Task 2.
## Accepts validated semantic combat events, deduplicates by event_id, rejects stale
## scene generations, arbitrates visual priority, manages cancellation groups and
## explicit tween/node/target ownership, and integrates with UiMotion Reduced Motion.
## Phase 5 Task 3: also the registry of CharacterPresenter instances. Accepted events are
## routed to their state machines here, so both modes share one set of reaction rules.
## Event records arbitrate event-owned effects; each character's own state machine
## arbitrates its animation, because only it knows how long a reaction lasts.
## Never owns combat rules, scoring, damage, turn progression, or network authority.

const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const CharacterPresenter := preload("res://scripts/presentation/character_presenter.gd")
const CharacterState := preload("res://scripts/presentation/character_presentation_state.gd")

const PRIORITY_IDLE: int = 1
const PRIORITY_ANTICIPATION: int = 2
const PRIORITY_ATTACK: int = 3
const PRIORITY_INTERRUPT: int = 4
const PRIORITY_OUTCOME: int = 5

const FORBIDDEN_FIELDS: Array[String] = [
	"tween_progress",
	"client_transform",
	"frame_pose",
	"authoritative_override",
]

const EVENT_TYPE_PRIORITIES: Dictionary = {
	# Priority 5 — Terminal outcome (persists until scene reset / generation advance)
	"victory": PRIORITY_OUTCOME,
	"defeat": PRIORITY_OUTCOME,
	"match_ended": PRIORITY_OUTCOME,
	# Priority 4 — Hit / Parry / Interruption
	"hit": PRIORITY_INTERRUPT,
	"draw_penalty": PRIORITY_INTERRUPT,
	"parry_windup": PRIORITY_INTERRUPT,
	"parry_deflect": PRIORITY_INTERRUPT,
	"execution_kill": PRIORITY_INTERRUPT,
	"raid_phase_shift": PRIORITY_INTERRUPT,
	"chronos_save": PRIORITY_INTERRUPT,
	"blood_draw": PRIORITY_INTERRUPT,
	"interruption": PRIORITY_INTERRUPT,
	# Priority 3 — Attack / Confirmed Combat Action
	"card_play": PRIORITY_ATTACK,
	"special_card": PRIORITY_ATTACK,
	"king_action": PRIORITY_ATTACK,
	"ignis_action": PRIORITY_ATTACK,
	"change_suit": PRIORITY_ATTACK,
	"combo_slam": PRIORITY_ATTACK,
	"bankai_awakening": PRIORITY_ATTACK,
	"item_cast": PRIORITY_ATTACK,
	"shed_overdrive": PRIORITY_ATTACK,
	"card_draw": PRIORITY_ATTACK,
	"ghost_act": PRIORITY_ATTACK,
	"passive_trigger": PRIORITY_ATTACK,
	"chaos_event": PRIORITY_ATTACK,
	"crown_usurped": PRIORITY_ATTACK,
	"secret_objective_done": PRIORITY_ATTACK,
	"round_transition": PRIORITY_ATTACK,
	"turn_timeout": PRIORITY_ATTACK,
	# Priority 2 — Thinking / Anticipation / Card Staging
	"stage_card": PRIORITY_ANTICIPATION,
	"unstage_card": PRIORITY_ANTICIPATION,
	"launch_stack": PRIORITY_ANTICIPATION,
	"target_select": PRIORITY_ANTICIPATION,
	"thinking": PRIORITY_ANTICIPATION,
	"opponent_thinking": PRIORITY_ANTICIPATION,
	"anticipation": PRIORITY_ANTICIPATION,
	# Priority 1 — Idle Personality / Ambient Cue
	"idle_personality": PRIORITY_IDLE,
	"ambient_cue": PRIORITY_IDLE,
}

const DEFAULT_CANCELLATION_GROUPS: Dictionary = {
	"victory": "terminal_outcome",
	"defeat": "terminal_outcome",
	"match_ended": "terminal_outcome",
	"hit": "combat_action",
	"draw_penalty": "combat_action",
	"parry_windup": "combat_action",
	"parry_deflect": "combat_action",
	"execution_kill": "combat_action",
	"raid_phase_shift": "combat_action",
	"chronos_save": "combat_action",
	"blood_draw": "combat_action",
	"interruption": "combat_action",
	"card_play": "combat_action",
	"special_card": "combat_action",
	"king_action": "combat_action",
	"ignis_action": "combat_action",
	"change_suit": "combat_status",
	"combo_slam": "combat_action",
	"bankai_awakening": "combat_action",
	"item_cast": "combat_action",
	"shed_overdrive": "combat_action",
	"card_draw": "combat_draw",
	"ghost_act": "combat_action",
	"passive_trigger": "combat_status",
	"chaos_event": "combat_status",
	"crown_usurped": "combat_status",
	"secret_objective_done": "combat_status",
	"round_transition": "round_flow",
	"turn_timeout": "combat_status",
	"stage_card": "hand_stage",
	"unstage_card": "hand_stage",
	"launch_stack": "hand_stage",
	"target_select": "target_select",
	"thinking": "combat_action",
	"opponent_thinking": "combat_action",
	"anticipation": "combat_action",
	"idle_personality": "idle_layer",
	"ambient_cue": "idle_layer",
}

signal presentation_event_accepted(evt: Dictionary)
signal presentation_event_rejected(evt: Dictionary, reason: String)
signal presentation_event_cancelled(event_id: String, reason: String)
signal presentation_event_completed(event_id: String)
signal ambient_cue_triggered(evt: Dictionary)

var _scene_label: String = "combat"
var _scene_generation: int = 1
var _local_seq: int = 0
var _seen_event_ids: Dictionary = {}
var _active_by_group: Dictionary = {} # group_key -> event_id
var _active_events: Dictionary = {} # event_id -> ownership record
var _handlers: Dictionary = {} # event_type -> Callable
var _fallback_handler: Callable = Callable()
var _terminal_outcome_active: bool = false
var _terminal_event_id: String = ""
var _rm_listener: Callable = Callable()
var _characters: Dictionary = {} # actor_id -> CharacterPresenter

var _metrics: Dictionary = {
	"accepted": 0,
	"rejected_invalid": 0,
	"rejected_duplicate": 0,
	"rejected_stale": 0,
	"rejected_priority": 0,
	"rejected_terminal": 0,
	"cancelled": 0,
	"completed": 0,
}


func _ready() -> void:
	_rm_listener = Callable(self, "_on_reduced_motion_changed")
	UiMotion.register_reduced_motion_listener(_rm_listener)


func _exit_tree() -> void:
	if _rm_listener.is_valid():
		UiMotion.unregister_reduced_motion_listener(_rm_listener)
	cancel_all("scene_exit")
	clear_characters()
	_handlers.clear()
	_fallback_handler = Callable()
	_seen_event_ids.clear()


func configure(scene_label: String = "combat", initial_generation: int = 1) -> void:
	_scene_label = scene_label.strip_edges() if scene_label.strip_edges() != "" else "combat"
	_scene_generation = maxi(1, initial_generation)
	_local_seq = 0
	_seen_event_ids.clear()
	_terminal_outcome_active = false
	_terminal_event_id = ""
	cancel_all("reconfigured")
	reset_characters()


func get_scene_generation() -> int:
	return _scene_generation


func advance_scene_generation(new_generation: int = -1) -> int:
	var target_gen := new_generation if new_generation > _scene_generation else (_scene_generation + 1)
	cancel_all("generation_advanced")
	reset_characters()
	_scene_generation = target_gen
	_local_seq = 0
	_seen_event_ids.clear()
	_terminal_outcome_active = false
	_terminal_event_id = ""
	return _scene_generation


func next_event_id(prefix: String = "evt") -> String:
	_local_seq += 1
	var clean_p := prefix.strip_edges() if prefix.strip_edges() != "" else "evt"
	return "%s_%s_g%d_%d" % [_scene_label, clean_p, _scene_generation, _local_seq]


func make_event(
	event_type: String,
	actor_id: String,
	target_id: String,
	resolved_result: Dictionary = {},
	visual_metadata: Dictionary = {},
	event_id: String = "",
	scene_gen: int = -1,
	cancellation_group: String = ""
) -> Dictionary:
	var gen := _scene_generation if scene_gen < 0 else scene_gen
	var eid := event_id if event_id != "" else next_event_id(event_type)
	var grp := cancellation_group if cancellation_group != "" else get_default_group(event_type)
	return {
		"event_id": eid,
		"event_type": event_type,
		"scene_generation": gen,
		"actor_id": actor_id,
		"target_id": target_id,
		"resolved_result": resolved_result.duplicate(true),
		"visual_metadata": visual_metadata.duplicate(true),
		"priority": get_default_priority(event_type),
		"cancellation_group": grp,
	}


static func get_default_priority(event_type: String) -> int:
	return int(EVENT_TYPE_PRIORITIES.get(event_type, PRIORITY_ATTACK))


static func get_default_group(event_type: String) -> String:
	return str(DEFAULT_CANCELLATION_GROUPS.get(event_type, "combat_action"))


static func validate_event(evt: Dictionary, expected_generation: int = -1) -> Dictionary:
	if evt.is_empty():
		return {"ok": false, "reason": "empty_event", "category": "invalid"}

	for forbidden in FORBIDDEN_FIELDS:
		if evt.has(forbidden):
			return {"ok": false, "reason": "forbidden_field:%s" % forbidden, "category": "invalid"}

	var eid_raw: Variant = evt.get("event_id", null)
	if not (eid_raw is String) or str(eid_raw).strip_edges() == "":
		return {"ok": false, "reason": "missing_event_id", "category": "invalid"}

	var etype_raw: Variant = evt.get("event_type", null)
	if not (etype_raw is String) or not EVENT_TYPE_PRIORITIES.has(str(etype_raw)):
		return {"ok": false, "reason": "unknown_event_type:%s" % str(etype_raw), "category": "invalid"}

	var gen_raw: Variant = evt.get("scene_generation", null)
	if not (gen_raw is int) or int(gen_raw) < 1:
		return {"ok": false, "reason": "invalid_scene_generation", "category": "invalid"}

	if not (evt.get("actor_id", null) is String) or not (evt.get("target_id", null) is String):
		return {"ok": false, "reason": "invalid_actor_or_target", "category": "invalid"}

	if not (evt.get("resolved_result", null) is Dictionary):
		return {"ok": false, "reason": "missing_resolved_result", "category": "invalid"}

	if not (evt.get("visual_metadata", null) is Dictionary):
		return {"ok": false, "reason": "missing_visual_metadata", "category": "invalid"}

	var ev_gen := int(gen_raw)
	if expected_generation >= 1 and ev_gen != expected_generation:
		return {"ok": false, "reason": "stale_generation:%d!=%d" % [ev_gen, expected_generation], "category": "stale"}

	return {"ok": true, "reason": "ok", "category": "ok"}


func register_handler(event_type: String, handler: Callable) -> void:
	if event_type.strip_edges() == "" or not handler.is_valid():
		return
	_handlers[event_type] = handler


func set_fallback_handler(handler: Callable) -> void:
	_fallback_handler = handler


func submit_event(evt: Dictionary) -> Dictionary:
	var val := validate_event(evt, _scene_generation)
	if not bool(val.get("ok", false)):
		var cat := str(val.get("category", "invalid"))
		var reason := str(val.get("reason", "invalid"))
		if cat == "stale":
			_metrics["rejected_stale"] += 1
		else:
			_metrics["rejected_invalid"] += 1
			push_warning("[CombatPresentationDirector] Rejected invalid event: %s" % reason)
		presentation_event_rejected.emit(evt, reason)
		return {"accepted": false, "reason": reason, "category": cat}

	var eid := str(evt["event_id"])
	if _seen_event_ids.has(eid):
		_metrics["rejected_duplicate"] += 1
		presentation_event_rejected.emit(evt, "duplicate_event_id")
		return {"accepted": false, "reason": "duplicate_event_id", "category": "duplicate"}

	var etype := str(evt["event_type"])
	var prio := clampi(int(evt.get("priority", get_default_priority(etype))), PRIORITY_IDLE, PRIORITY_OUTCOME)
	var grp := str(evt.get("cancellation_group", get_default_group(etype)))
	if grp.strip_edges() == "":
		grp = get_default_group(etype)

	# Priority 5 terminal outcomes cannot be overwritten by lower-priority events.
	if _terminal_outcome_active and prio < PRIORITY_OUTCOME:
		_metrics["rejected_terminal"] += 1
		presentation_event_rejected.emit(evt, "terminal_outcome_active")
		return {"accepted": false, "reason": "terminal_outcome_active", "category": "terminal"}

	# Arbitrate within cancellation group (and across all lower-priority groups for Priority 5).
	if prio >= PRIORITY_OUTCOME:
		for g_key in _active_by_group.keys():
			var act_id := str(_active_by_group[g_key])
			var act_rec: Dictionary = _active_events.get(act_id, {})
			if int(act_rec.get("priority", PRIORITY_IDLE)) < PRIORITY_OUTCOME:
				_cancel_event_record(act_id, "preempted_by_outcome:%s" % eid)
	elif _active_by_group.has(grp):
		var cur_id := str(_active_by_group[grp])
		var cur_rec: Dictionary = _active_events.get(cur_id, {})
		var cur_prio := int(cur_rec.get("priority", PRIORITY_IDLE))
		if prio < cur_prio:
			_metrics["rejected_priority"] += 1
			presentation_event_rejected.emit(evt, "lower_priority_than_active:%d<%d" % [prio, cur_prio])
			return {"accepted": false, "reason": "lower_priority_than_active", "category": "priority"}
		_cancel_event_record(cur_id, "preempted_by:%s" % eid)

	_seen_event_ids[eid] = true
	var record := {
		"event_id": eid,
		"event_type": etype,
		"priority": prio,
		"group": grp,
		"tweens": [],
		"nodes": [],
		"targets": [],
		"cancel_callbacks": [],
		"reduced_motion": UiMotion.is_reduced_motion(),
	}
	_active_events[eid] = record
	_active_by_group[grp] = eid
	if prio >= PRIORITY_OUTCOME:
		_terminal_outcome_active = true
		_terminal_event_id = eid

	_metrics["accepted"] += 1
	presentation_event_accepted.emit(evt)

	# Only validated, current-generation, first-seen events reach the characters.
	var character_states := _route_to_characters(etype, evt)

	# Dispatch locally and non-blockingly; gameplay never awaits presentation completion.
	var handler: Callable = _handlers.get(etype, _fallback_handler)
	if handler.is_valid():
		handler.call(evt, eid)

	return {
		"accepted": true,
		"event_id": eid,
		"priority": prio,
		"group": grp,
		"reduced_motion": UiMotion.is_reduced_motion(),
		"character_states": character_states,
	}


# --- Character registry ------------------------------------------------------

func register_character(actor_id: String, presenter: CharacterPresenter) -> void:
	if actor_id == "" or presenter == null:
		return
	if _characters.get(actor_id) != presenter:
		unregister_character(actor_id)
	_characters[actor_id] = presenter


func unregister_character(actor_id: String) -> void:
	var old: CharacterPresenter = _characters.get(actor_id)
	if old == null:
		return
	_characters.erase(actor_id)
	old.on_state_changed = Callable()
	old.reset()


func clear_characters() -> void:
	for actor_id in _characters.keys():
		unregister_character(str(actor_id))


func reset_characters() -> void:
	for actor_id in _characters:
		(_characters[actor_id] as CharacterPresenter).reset()


func get_character(actor_id: String) -> CharacterPresenter:
	return _characters.get(actor_id)


## -1 when no character is registered under actor_id.
func get_character_state(actor_id: String) -> int:
	var presenter: CharacterPresenter = _characters.get(actor_id)
	return presenter.fsm.state if presenter != null else -1


## Level-triggered facts the scene derives from authoritative state (whose turn, who is out).
func set_character_conditions(actor_id: String, thinking: bool, eliminated: bool = false) -> void:
	var presenter: CharacterPresenter = _characters.get(actor_id)
	if presenter != null:
		presenter.set_conditions(thinking, eliminated)


## Called from the owning scene's existing _process; the director has no loop of its own.
func tick_characters(delta: float, t: float) -> void:
	for actor_id in _characters.keys():
		var presenter: CharacterPresenter = _characters.get(actor_id)
		if presenter != null:
			presenter.tick(delta, t)


## Returns {actor_id: new_state} for every character whose request was accepted.
func _route_to_characters(etype: String, evt: Dictionary) -> Dictionary:
	var out := {}
	if _characters.is_empty():
		if etype == "ambient_cue":
			ambient_cue_triggered.emit(evt)
		return out
	var actor := str(evt.get("actor_id", ""))
	var target := str(evt.get("target_id", ""))
	var result: Dictionary = evt.get("resolved_result", {})
	var meta: Dictionary = evt.get("visual_metadata", {})
	var rank := str(result.get("rank", "")).to_upper()
	var count := int(result.get("count", 1))
	match etype:
		"victory", "defeat", "match_ended":
			# actor_id is always the winning side; winner_ids widens it for teams.
			var winners: Array = result.get("winner_ids", [actor])
			for id in _characters:
				var next := CharacterState.State.VICTORY if winners.has(id) else CharacterState.State.DEFEAT
				_request_character(str(id), next, out)
		"card_play", "special_card", "combo_slam", "king_action", "ignis_action", "execution_kill", "bankai_awakening", "item_cast", "shed_overdrive", "ghost_act":
			var av := "normal"
			if etype == "king_action" or rank == "K" or bool(result.get("is_king", false)):
				av = "king"
			elif etype == "ignis_action" or str(result.get("item", "")).to_upper() == "IGNIS":
				av = "ignis"
			elif etype == "combo_slam" or count >= 2:
				av = "combo"
			elif etype == "special_card":
				av = "special"
			elif rank == "H" or bool(result.get("is_queen", false)):
				av = "queen"
			elif rank == "7" or bool(result.get("is_seven", false)):
				av = "seven"
			_request_character_ctx(actor, CharacterState.State.ATTACK, out, -1.0, {"action_variant": av, "gaze": "discard_pile"})

			var hit_ids: Array = result.get("hit_ids", [])
			if etype == "execution_kill" or bool(result.get("target_hit", false)) or (etype == "ignis_action" and target != actor):
				hit_ids = [target]
			for id in hit_ids:
				var h_id := str(id)
				if h_id != actor:
					var h_ctx := {"gaze": "ignis_flask"} if etype == "ignis_action" else {}
					_request_character_ctx(h_id, CharacterState.State.HIT, out, _hit_hold(result), h_ctx)
			# Non-hit contextual reaction when another character (e.g., player) plays against this target
			if target != "" and target != actor and not hit_ids.has(target):
				if av == "king":
					_request_character_ctx(target, CharacterState.State.REACT, out, 0.72, {"reaction_kind": "king_awe", "gaze": "discard_pile"})
				elif av == "combo":
					_request_character_ctx(target, CharacterState.State.REACT, out, 0.64, {"reaction_kind": "combo_shock", "gaze": "discard_pile"})
				elif rank == "7" or av == "seven":
					_request_character_ctx(target, CharacterState.State.REACT, out, 0.66, {"reaction_kind": "penalty_shock", "gaze": "discard_pile"})
				elif rank == "H" or av == "queen":
					_request_character_ctx(target, CharacterState.State.REACT, out, 0.62, {"reaction_kind": "suit_change", "gaze": "own_hand"})
				else:
					_request_character_ctx(target, CharacterState.State.REACT, out, 0.50, {"reaction_kind": "acknowledge", "gaze": "player_card"})
		"change_suit":
			if _characters.has(actor):
				_request_character_ctx(actor, CharacterState.State.ATTACK, out, -1.0, {"action_variant": "queen", "gaze": "discard_pile"})
			if target != "" and target != actor:
				_request_character_ctx(target, CharacterState.State.REACT, out, 0.62, {"reaction_kind": "suit_change", "gaze": "own_hand"})
		"card_draw":
			var is_pen := bool(result.get("penalty", false))
			if is_pen:
				_request_character_ctx(actor, CharacterState.State.HIT, out, CharacterState.HIT_INTENSE_SEC if count >= 4 else CharacterState.HIT_SEC, {"gaze": "draw_deck", "gaze_hold": 0.9})
			else:
				_request_character_ctx(actor, CharacterState.State.DRAW, out, -1.0, {"gaze": "draw_deck", "gaze_hold": 0.55})
		"draw_penalty":
			var d_target := target if target != "" else actor
			var is_big := (count >= 4) or bool(result.get("intense", false))
			_request_character_ctx(d_target, CharacterState.State.HIT, out, CharacterState.HIT_INTENSE_SEC if is_big else CharacterState.HIT_SEC, {"gaze": "draw_deck", "gaze_hold": 0.9})
		"hit", "blood_draw":
			_request_character_ctx(target, CharacterState.State.HIT, out, _hit_hold(result), {"gaze": "player"})
		"parry_windup":
			_request_character(actor, CharacterState.State.ATTACK, out)
			_request_character(target, CharacterState.State.PARRY, out, float(result.get("hold_sec", -1.0)))
		"parry_deflect":
			_request_character(actor, CharacterState.State.PARRY, out)
			_request_character(target, CharacterState.State.HIT, out, CharacterState.HIT_INTENSE_SEC)
		"chronos_save":
			_request_character(target, CharacterState.State.PARRY, out)
		"thinking", "opponent_thinking":
			_request_character_ctx(actor, CharacterState.State.THINKING, out, -1.0, {"gaze": "own_hand", "gaze_hold": 0.7})
		"idle_personality":
			var gk := str(result.get("gesture", meta.get("gesture", "")))
			_request_character_ctx(actor, CharacterState.State.GESTURE, out, CharacterState.GESTURE_SEC, {"gesture_kind": gk})
		"ambient_cue":
			ambient_cue_triggered.emit(evt)
			var g_target := str(meta.get("gaze", ""))
			if g_target != "":
				var who := target if _characters.has(target) else actor
				var pres: CharacterPresenter = _characters.get(who)
				if pres != null:
					pres.set_gaze_target(g_target, float(meta.get("gaze_hold", 0.9)))
		"interruption":
			var presenter: CharacterPresenter = _characters.get(target)
			if presenter != null:
				presenter.cancel_reaction()
	return out


func _request_character(actor_id: String, next_state: int, out: Dictionary, hold_sec: float = -1.0) -> void:
	_request_character_ctx(actor_id, next_state, out, hold_sec, {})


func _request_character_ctx(actor_id: String, next_state: int, out: Dictionary, hold_sec: float, ctx: Dictionary) -> void:
	var presenter: CharacterPresenter = _characters.get(actor_id)
	if presenter != null and presenter.request_with_context(next_state, hold_sec, ctx):
		out[actor_id] = next_state


static func _hit_hold(result: Dictionary) -> float:
	return CharacterState.HIT_INTENSE_SEC if bool(result.get("intense", false)) else CharacterState.HIT_SEC


# --- Event ownership ---------------------------------------------------------

func track_tween(event_id: String, tw: Tween) -> void:
	if tw == null or not _active_events.has(event_id):
		return
	(_active_events[event_id]["tweens"] as Array).append(tw)


func track_node(event_id: String, node: Node) -> void:
	if node == null or not _active_events.has(event_id):
		return
	(_active_events[event_id]["nodes"] as Array).append(node)


func track_canonical_target(event_id: String, target: Object, canonical_state: Dictionary = {}) -> void:
	if target == null or not is_instance_valid(target) or not _active_events.has(event_id):
		return
	var snap := canonical_state.duplicate()
	if snap.is_empty():
		if target is Node3D:
			var n3 := target as Node3D
			snap["position"] = n3.position
			snap["rotation_degrees"] = n3.rotation_degrees
			snap["scale"] = n3.scale
		elif target is Control:
			var c := target as Control
			snap["position"] = c.position
			snap["rotation"] = c.rotation
			snap["scale"] = c.scale
	(_active_events[event_id]["targets"] as Array).append({
		"node": target,
		"state": snap,
	})


func track_cancel_callback(event_id: String, cb: Callable) -> void:
	if not cb.is_valid() or not _active_events.has(event_id):
		return
	(_active_events[event_id]["cancel_callbacks"] as Array).append(cb)


func complete_event(event_id: String) -> void:
	if not _active_events.has(event_id):
		return
	var rec: Dictionary = _active_events[event_id]
	var grp := str(rec.get("group", ""))
	if _active_by_group.get(grp, "") == event_id:
		_active_by_group.erase(grp)
	_active_events.erase(event_id)
	_metrics["completed"] += 1
	presentation_event_completed.emit(event_id)


func cancel_group(group_key: String, reason: String = "cancelled") -> void:
	if not _active_by_group.has(group_key):
		return
	var eid := str(_active_by_group[group_key])
	_cancel_event_record(eid, reason)


func cancel_all(reason: String = "cancel_all") -> void:
	var ids := _active_events.keys()
	for eid_raw in ids:
		_cancel_event_record(str(eid_raw), reason)
	_active_events.clear()
	_active_by_group.clear()


func _cancel_event_record(event_id: String, reason: String) -> void:
	if not _active_events.has(event_id):
		return
	var rec: Dictionary = _active_events[event_id]
	var grp := str(rec.get("group", ""))
	if _active_by_group.get(grp, "") == event_id:
		_active_by_group.erase(grp)
	_active_events.erase(event_id)
	_settle_record_visuals(rec)
	_metrics["cancelled"] += 1
	presentation_event_cancelled.emit(event_id, reason)


func _settle_record_visuals(rec: Dictionary) -> void:
	for tw_raw in rec.get("tweens", []):
		var tw := tw_raw as Tween
		if tw != null and tw.is_valid():
			tw.kill()
	for cb_raw in rec.get("cancel_callbacks", []):
		var cb := cb_raw as Callable
		if cb.is_valid():
			cb.call()
	for t_raw in rec.get("targets", []):
		var t_entry := t_raw as Dictionary
		var target: Variant = t_entry.get("node")
		var st: Dictionary = t_entry.get("state", {})
		if target != null and is_instance_valid(target):
			if target is Node3D:
				var n3 := target as Node3D
				if st.has("position"):
					n3.position = st["position"] as Vector3
				if st.has("rotation_degrees"):
					n3.rotation_degrees = st["rotation_degrees"] as Vector3
				if st.has("scale"):
					n3.scale = st["scale"] as Vector3
			elif target is Control:
				var c := target as Control
				if st.has("position"):
					c.position = st["position"] as Vector2
				if st.has("rotation"):
					c.rotation = float(st["rotation"])
				if st.has("scale"):
					c.scale = st["scale"] as Vector2
	for n_raw in rec.get("nodes", []):
		var n := n_raw as Node
		if n != null and is_instance_valid(n):
			n.queue_free()


func _on_reduced_motion_changed(enabled: bool) -> void:
	for actor_id in _characters:
		(_characters[actor_id] as CharacterPresenter).on_reduced_motion_changed(enabled)
	if not enabled:
		return
	# Settle in-flight tweens/targets immediately when Reduced Motion is enabled mid-event,
	# without clearing _terminal_outcome_active persistence.
	var ids := _active_events.keys()
	for eid_raw in ids:
		var eid := str(eid_raw)
		var rec: Dictionary = _active_events[eid]
		_settle_record_visuals(rec)
		rec["tweens"] = []
		rec["nodes"] = []
		rec["cancel_callbacks"] = []
		rec["reduced_motion"] = true


func get_metrics() -> Dictionary:
	return _metrics.duplicate()


func get_active_event_ids() -> Array[String]:
	var out: Array[String] = []
	for k in _active_events.keys():
		out.append(str(k))
	return out


func has_seen_event(event_id: String) -> bool:
	return _seen_event_ids.has(event_id)


func is_terminal_outcome_active() -> bool:
	return _terminal_outcome_active


func get_terminal_event_id() -> String:
	return _terminal_event_id
