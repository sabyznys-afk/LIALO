class_name CampaignWorldSystem
extends Control
## LIALO World Overhaul Coordinator uniting GlobalWorldGlobe3D, GlobeTravelTransition,
## WorldResourceManager, RegionalMap25D, PirateOceanMap3D, and CampaignNarrativeDirector.

const GlobalWorldGlobe3DScript := preload("res://scripts/ui/global_world_globe_3d.gd")
const GlobeTravelTransitionScript := preload("res://scripts/world/globe_travel_transition.gd")
const WorldResourceManagerScript := preload("res://scripts/world/world_resource_manager.gd")
const CampaignNarrativeDirectorScript := preload("res://scripts/campaign/campaign_narrative_director.gd")

signal era_selected(era_id: String)
signal region_entered(era_id: String)
signal travel_cancelled(era_id: String)
signal travel_failed(era_id: String, reason: String)

var globe: Control = null
var travel_transition: Control = null
var active_era_id: String = ""
var _globe_prewarmed: bool = false
var _active_peak_conn: Callable = Callable()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mount_globe(parent_ctrl: Node) -> Control:
	if is_instance_valid(globe):
		return globe
	var g: Control = GlobalWorldGlobe3DScript.new()
	g.hide()
	g.era_selected.connect(func(e_id: String) -> void:
		WorldResourceManagerScript.shared().preload_era_predictive(e_id)
		era_selected.emit(e_id)
	)
	parent_ctrl.add_child(g)
	globe = g
	return globe


func mount_travel_transition(parent_ctrl: Node) -> Control:
	if is_instance_valid(travel_transition):
		return travel_transition
	var tt: Control = GlobeTravelTransitionScript.new()
	tt.hide()
	tt.transition_cancelled.connect(func(e_id: String) -> void:
		_clear_peak_connection()
		travel_cancelled.emit(e_id)
	)
	if tt.has_signal("transition_failed"):
		tt.transition_failed.connect(func(e_id: String, reason: String) -> void:
			_clear_peak_connection()
			travel_failed.emit(e_id, reason)
		)
	parent_ctrl.add_child(tt)
	travel_transition = tt
	return travel_transition


func is_campaign_prewarmed() -> bool:
	return _globe_prewarmed


func is_traveling() -> bool:
	return is_instance_valid(travel_transition) and travel_transition.has_method("is_active") and bool(travel_transition.call("is_active"))


func prewarm_campaign(prof: Dictionary, lang: String, preferred_era_idx: int = -1) -> void:
	WorldResourceManagerScript.shared().preload_tier1_globe()
	if is_instance_valid(globe) and globe.has_method("prewarm_globe"):
		globe.call("prewarm_globe", prof, lang, preferred_era_idx)
	var target_era_id := "antika"
	if is_instance_valid(globe) and globe.has_method("get_selected_era_id"):
		target_era_id = str(globe.call("get_selected_era_id"))
	WorldResourceManagerScript.shared().preload_era_predictive(target_era_id)
	_globe_prewarmed = true


func open_globe(prof: Dictionary, lang: String, selected_era_idx: int) -> void:
	WorldResourceManagerScript.shared().preload_tier1_globe()
	if is_instance_valid(globe):
		globe.call("open_atlas", prof, lang, selected_era_idx)
		globe.process_mode = Node.PROCESS_MODE_INHERIT
	var sync_info: Dictionary = CampaignNarrativeDirectorScript.sync_codex_discoveries(prof)
	if is_instance_valid(globe) and globe.has_method("set_meta"):
		globe.set_meta("narrative_sync", sync_info)


func close_globe() -> void:
	if is_instance_valid(globe):
		if globe.has_method("close_atlas"):
			globe.call("close_atlas")
		globe.visible = false
		globe.process_mode = Node.PROCESS_MODE_DISABLED


func begin_travel_to_region(era_id: String, lang: String, on_reveal: Callable) -> void:
	if is_traveling():
		return
	active_era_id = era_id
	var mgr := WorldResourceManagerScript.shared()
	var sw := mgr.switch_active_region_async(era_id)
	var batch_id := String(sw.get("batch_id", ""))
	mgr.preload_encounter(era_id, 0)

	if not is_instance_valid(travel_transition) or DisplayServer.get_name() == "headless":
		# Drain headless batch safely before reveal callback
		if batch_id != "":
			var guard := 0
			var st := mgr.get_batch_status(batch_id)
			while int(st.get("pending", 0)) > 0 and not bool(st.get("critical_failed", false)) and not bool(st.get("timed_out", false)) and guard < 200:
				OS.delay_msec(2)
				st = mgr.get_batch_status(batch_id)
				guard += 1
			if bool(st.get("critical_failed", false)):
				travel_failed.emit(era_id, LialoI18n.tr_text("Required regional assets failed to load.", "Nepodařilo se načíst povinné soubory regionu.", lang))
				return
			if bool(st.get("timed_out", false)):
				travel_failed.emit(era_id, LialoI18n.tr_text("Regional loading timed out.", "Načítání regionu vypršelo.", lang))
				return
		on_reveal.call(era_id)
		region_entered.emit(era_id)
		return

	_clear_peak_connection()
	_active_peak_conn = func(pe_id: String) -> void:
		_clear_peak_connection()
		on_reveal.call(pe_id)
		region_entered.emit(pe_id)
	travel_transition.cloud_peak_reached.connect(_active_peak_conn)
	travel_transition.call("start_travel", era_id, globe, lang, mgr, batch_id)


func cancel_active_travel() -> void:
	_clear_peak_connection()
	if is_instance_valid(travel_transition) and travel_transition.has_method("cancel_transition"):
		travel_transition.call("cancel_transition")


func _clear_peak_connection() -> void:
	if _active_peak_conn.is_valid() and is_instance_valid(travel_transition):
		if travel_transition.cloud_peak_reached.is_connected(_active_peak_conn):
			travel_transition.cloud_peak_reached.disconnect(_active_peak_conn)
	_active_peak_conn = Callable()
