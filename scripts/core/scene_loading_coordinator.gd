class_name SceneLoadingCoordinator
extends Node

## Persistent Non-Blocking Scene Loading & Incremental Activation Coordinator.
## Owns a single preloaded SnakeLoadingScreen, drives WorldResourceManager threaded batches,
## prevents duplicate concurrent load requests, executes activation callbacks one step per frame
## within a main-thread budget, and guarantees safe recovery on timeouts, failures, or cancel.

signal job_started(job_id: String)
signal job_completed(job_id: String)
signal job_failed(job_id: String, reason: String)
signal job_cancelled(job_id: String)

enum State {
	IDLE,
	LOADING_ASYNC,
	ACTIVATING_INCREMENTAL,
	FINISHING_HOLD,
	FADING_OUT,
	ERROR_RECOVERY,
}

const MIN_PRESENT_SEC := 0.65

const SnakeLoadingScreenScript := preload("res://scripts/ui/snake_loading_screen.gd")
const WorldResourceManagerScript := preload("res://scripts/world/world_resource_manager.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")

var _loading_screen: SnakeLoadingScreen = null
var _resource_mgr: WorldResourceManager = null
var _state: int = State.IDLE
var _job_seq: int = 0
var _active_job: Dictionary = {}
var _activation_idx: int = 0
var _curtain_ready_frames: int = 0
var _finish_hold_ready_frames: int = 0
var _phase_timings_ms: Dictionary = {}
var _last_phase_start_msec: int = 0
var _render_frames_during_job: int = 0
var _max_step_stall_ms: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_screen_ready()


func set_resource_manager(mgr: WorldResourceManager) -> void:
	_resource_mgr = mgr


func get_resource_manager() -> WorldResourceManager:
	if _resource_mgr == null:
		_resource_mgr = WorldResourceManagerScript.shared()
	return _resource_mgr


func ensure_screen_ready() -> SnakeLoadingScreen:
	if is_instance_valid(_loading_screen):
		return _loading_screen
	var scr := SnakeLoadingScreenScript.new()
	scr.name = "PersistentLoadingScreen"
	add_child(scr)
	scr.prewarm()
	_loading_screen = scr
	return _loading_screen


func get_loading_screen() -> SnakeLoadingScreen:
	return ensure_screen_ready()


func get_state() -> int:
	return _state


func is_busy() -> bool:
	return _state != State.IDLE


func get_last_job_metrics() -> Dictionary:
	return {
		"render_frames_during_job": _render_frames_during_job,
		"max_step_stall_ms": _max_step_stall_ms,
		"phase_timings_ms": _phase_timings_ms.duplicate(),
	}


## Starts an asynchronous non-blocking load & incremental activation job.
## Prevents duplicate concurrent jobs; returns "" if rejected as duplicate.
func start_load_job(job: Dictionary) -> String:
	var req_key := String(job.get("dedupe_key", "")).strip_edges()
	if is_busy():
		var active_key := String(_active_job.get("dedupe_key", ""))
		if req_key != "" and req_key == active_key:
			return ""
		# Replace prior job safely only if not in duplicate key match
		cancel_active_job()

	_job_seq += 1
	var job_id := "load_job_%d" % _job_seq
	var mgr := get_resource_manager()
	var scr := ensure_screen_ready()

	var title := String(job.get("title", "LIALO"))
	var phase_loading := String(job.get("phase_loading", LialoI18n.tr_text("Preparing LIALO...", "Připravuji LIALO...", LialoI18n.get_language())))
	var detail_text := String(job.get("detail_text", ""))
	var tier := int(job.get("tier", WorldResourceManagerScript.TIER_2_ACTIVE_REGION))
	var era_id := String(job.get("era_id", ""))
	var timeout_sec := float(job.get("timeout_sec", mgr.get_load_timeout_sec()))
	var batch_id := String(job.get("batch_id", ""))
	var paths_in: Array = job.get("paths", [])
	var critical_in: Array = job.get("critical_paths", [])
	var paths: Array[String] = []
	for p in paths_in:
		paths.append(String(p))
	var critical_paths: Array[String] = []
	for cp in critical_in:
		critical_paths.append(String(cp))

	if batch_id == "" and not paths.is_empty():
		var binfo := mgr.request_batch_async("job_%s" % job_id, paths, tier, era_id, critical_paths, timeout_sec)
		batch_id = String(binfo.get("batch_id", ""))
	elif batch_id == "" and paths.is_empty():
		# Pure incremental activation job without resource batch
		batch_id = ""

	var steps_raw: Array = job.get("activation_steps", [])
	var steps: Array[Dictionary] = []
	for s_v in steps_raw:
		if s_v is Dictionary:
			steps.append(s_v as Dictionary)
		elif s_v is Callable:
			steps.append({"phase": String(job.get("phase_activating", "Finalizing scene...")), "callable": s_v})

	_active_job = {
		"job_id": job_id,
		"dedupe_key": req_key,
		"title": title,
		"phase_loading": phase_loading,
		"phase_activating": String(job.get("phase_activating", LialoI18n.tr_text("Finalizing scene...", "Dokončuji scénu...", LialoI18n.get_language()))),
		"detail_text": detail_text,
		"batch_id": batch_id,
		"paths": paths,
		"critical_paths": critical_paths,
		"tier": tier,
		"era_id": era_id,
		"timeout_sec": timeout_sec,
		"activation_steps": steps,
		"on_complete": job.get("on_complete", Callable()),
		"on_rollback": job.get("on_rollback", Callable()),
		"on_error": job.get("on_error", Callable()),
		"started_msec": Time.get_ticks_msec(),
		"indeterminate": (batch_id == "" and steps.is_empty()),
		"raw_job": job.duplicate(false),
	}
	_activation_idx = 0
	_curtain_ready_frames = 0
	_finish_hold_ready_frames = 0
	_phase_timings_ms.clear()
	_last_phase_start_msec = Time.get_ticks_msec()
	_render_frames_during_job = 0
	_max_step_stall_ms = 0.0

	var show_ui := bool(job.get("show_screen", true))
	if show_ui:
		scr.begin_loading(title, phase_loading, bool(_active_job["indeterminate"]), detail_text)

	if batch_id == "":
		_enter_activation_phase()
	else:
		_state = State.LOADING_ASYNC
	job_started.emit(job_id)
	return job_id


func cancel_active_job() -> void:
	if _state == State.IDLE:
		return
	var jid := String(_active_job.get("job_id", ""))
	var bid := String(_active_job.get("batch_id", ""))
	if bid != "":
		get_resource_manager().cancel_batch(bid)
	var rollback_cb: Variant = _active_job.get("on_rollback", Callable())
	_state = State.IDLE
	_active_job.clear()
	_activation_idx = 0
	if is_instance_valid(_loading_screen):
		_loading_screen.cancel_loading()
	if rollback_cb is Callable and (rollback_cb as Callable).is_valid():
		(rollback_cb as Callable).call()
	if jid != "":
		job_cancelled.emit(jid)


func _process(_delta: float) -> void:
	if _state == State.IDLE or _state == State.ERROR_RECOVERY or _state == State.FADING_OUT:
		return

	_render_frames_during_job += 1

	match _state:
		State.LOADING_ASYNC:
			_step_loading_async()
		State.ACTIVATING_INCREMENTAL:
			_step_incremental_activation()
		State.FINISHING_HOLD:
			_step_finishing_hold()


func _step_loading_async() -> void:
	var bid := String(_active_job.get("batch_id", ""))
	var st := get_resource_manager().get_batch_status(bid)
	var total := int(st.get("total", 0))
	var prog := float(st.get("progress", 1.0))
	var has_progress := total > 0

	if bool(st.get("critical_failed", false)):
		var failed_list: Array = st.get("critical_failed_paths", [])
		var reason := "critical_resource_failed:%s" % (", ".join(failed_list))
		_handle_failure(reason)
		return

	if bool(st.get("timed_out", false)):
		_handle_failure("load_timeout_exceeded")
		return

	var res_weight := 0.72 if not (_active_job.get("activation_steps", []) as Array).is_empty() else 1.0
	if bool(_active_job.get("raw_job", {}).get("show_screen", true)) and is_instance_valid(_loading_screen):
		_loading_screen.update_progress(
			prog * res_weight,
			String(_active_job.get("phase_loading", "")),
			String(_active_job.get("detail_text", "")),
			not has_progress
		)

	if bool(st.get("ready", false)):
		var now_ms := Time.get_ticks_msec()
		_phase_timings_ms["loading_async_ms"] = float(now_ms - _last_phase_start_msec)
		_last_phase_start_msec = now_ms
		_enter_activation_phase()


func _enter_activation_phase() -> void:
	var steps: Array = _active_job.get("activation_steps", [])
	if steps.is_empty():
		_finish_job_success()
		return
	_state = State.ACTIVATING_INCREMENTAL
	_activation_idx = 0


func _step_incremental_activation() -> void:
	var show_ui := bool(_active_job.get("raw_job", {}).get("show_screen", true))
	var is_hl := DisplayServer.get_name() == "headless"
	# Curtain-ready gate: ensure the loading overlay is fully opaque and has rendered >=2 frames
	# before invoking any heavy scene instantiation/shader work so the user sees smooth animation first.
	if show_ui and not is_hl and is_instance_valid(_loading_screen) and _loading_screen.is_active():
		if not _loading_screen.is_curtain_opaque():
			return
		if _curtain_ready_frames < 2:
			_curtain_ready_frames += 1
			return

	var steps: Array = _active_job.get("activation_steps", [])
	if _activation_idx >= steps.size():
		var now_ms := Time.get_ticks_msec()
		_phase_timings_ms["activating_ms"] = float(now_ms - _last_phase_start_msec)
		_enter_finishing_hold()
		return

	# Execute exactly ONE incremental step per frame so UI / loading screen keeps rendering smoothly.
	# If the callable explicitly returns `false`, stay on this step so multi-frame work yields cleanly.
	var step: Dictionary = steps[_activation_idx]
	var phase_lbl := String(step.get("phase", _active_job.get("phase_activating", "")))
	var cb: Variant = step.get("callable", Callable())
	var t0 := Time.get_ticks_usec()
	var step_done := true
	if cb is Callable and (cb as Callable).is_valid():
		var res: Variant = (cb as Callable).call()
		if res is bool and not bool(res):
			step_done = false
	var step_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_max_step_stall_ms = maxf(_max_step_stall_ms, step_ms)
	if step_ms > 33.0 and OS.is_debug_build():
		push_warning("[SceneLoadingCoordinator] Step stall %.1f ms (phase: %s, job: %s)" % [step_ms, phase_lbl, String(_active_job.get("job_id", ""))])

	if step_done:
		_activation_idx += 1
	var frac := (float(_activation_idx) + (0.0 if step_done else 0.45)) / float(maxi(1, steps.size()))
	frac = clampf(frac, 0.0, 0.96 if _activation_idx < steps.size() else 0.99)
	var has_batch := String(_active_job.get("batch_id", "")) != ""
	var overall := (0.72 + frac * 0.28) if has_batch else frac
	if show_ui and is_instance_valid(_loading_screen):
		_loading_screen.update_progress(overall, phase_lbl, String(_active_job.get("detail_text", "")), false)


func _enter_finishing_hold() -> void:
	var show_ui := bool(_active_job.get("raw_job", {}).get("show_screen", true))
	if not show_ui or DisplayServer.get_name() == "headless" or UiMotion.is_reduced_motion() or not is_instance_valid(_loading_screen):
		_finish_job_success()
		return
	_state = State.FINISHING_HOLD
	_finish_hold_ready_frames = 0
	var ready_lbl := LialoI18n.tr_text("Ready", "Připraveno", LialoI18n.get_language())
	_loading_screen.update_progress(1.0, ready_lbl, String(_active_job.get("detail_text", "")), false)


func _step_finishing_hold() -> void:
	_finish_hold_ready_frames += 1
	if not is_instance_valid(_loading_screen):
		_finish_job_success()
		return
	var min_hold := 0.0 if (DisplayServer.get_name() == "headless" or UiMotion.is_reduced_motion()) else float(_active_job.get("raw_job", {}).get("min_present_sec", MIN_PRESENT_SEC))
	if _finish_hold_ready_frames >= 1 and _loading_screen.get_elapsed_sec() >= min_hold:
		_finish_job_success()


func _finish_job_success() -> void:
	var jid := String(_active_job.get("job_id", ""))
	var on_complete: Variant = _active_job.get("on_complete", Callable())
	var show_ui := bool(_active_job.get("raw_job", {}).get("show_screen", true))
	_phase_timings_ms["total_job_ms"] = float(Time.get_ticks_msec() - int(_active_job.get("started_msec", Time.get_ticks_msec())))

	if show_ui and is_instance_valid(_loading_screen) and _loading_screen.is_active():
		_state = State.FADING_OUT
		# Fire on_complete right as the loading screen begins fading out so the destination scene
		# is already revealed smoothly beneath the dissolving curtain (no black gap / flash).
		if on_complete is Callable and (on_complete as Callable).is_valid():
			(on_complete as Callable).call()
		_loading_screen.finish_loading(func() -> void:
			_state = State.IDLE
			_active_job.clear()
			job_completed.emit(jid)
		)
	else:
		_state = State.IDLE
		_active_job.clear()
		if on_complete is Callable and (on_complete as Callable).is_valid():
			(on_complete as Callable).call()
		job_completed.emit(jid)


func _handle_failure(reason: String) -> void:
	_state = State.ERROR_RECOVERY
	var jid := String(_active_job.get("job_id", ""))
	var on_err: Variant = _active_job.get("on_error", Callable())
	if on_err is Callable and (on_err as Callable).is_valid():
		(on_err as Callable).call(reason)
	job_failed.emit(jid, reason)

	var show_ui := bool(_active_job.get("raw_job", {}).get("show_screen", true))
	if not show_ui or not is_instance_valid(_loading_screen):
		cancel_active_job()
		return

	var lang := LialoI18n.get_language()
	var msg := LialoI18n.tr_text(
		"Unable to finish preparing destination (%s). Retry or return safely.",
		"Nepodařilo se připravit cíl (%s). Zkuste to znovu nebo se vraťte zpět.",
		lang
	) % reason
	var saved_raw: Dictionary = (_active_job.get("raw_job", {}) as Dictionary).duplicate(false)
	var rollback_cb: Variant = _active_job.get("on_rollback", Callable())
	_loading_screen.show_error_state(
		msg,
		not saved_raw.is_empty(),
		func() -> void:
			_state = State.IDLE
			_active_job.clear()
			if not saved_raw.is_empty():
				start_load_job(saved_raw),
		func() -> void:
			_state = State.IDLE
			_active_job.clear()
			if is_instance_valid(_loading_screen):
				_loading_screen.cancel_loading()
			if rollback_cb is Callable and (rollback_cb as Callable).is_valid():
				(rollback_cb as Callable).call()
	)
