extends SceneTree

## Verifies that Master, Music, SFX, Ambience, and UI buses remain independent
## in GameAudio and DownpourRoot (setting SFX=0 must NOT silence Music/Ambience,
## and setting Music=0 must NOT silence SFX/UI).

var _passed := 0
var _fails: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed, msg])
	else:
		_fails.append(msg)
		push_error("FAIL: " + msg)


func _init() -> void:
	create_timer(30.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_audio_bus_independence exceeded 30s")
		quit(124)
	)
	call_deferred("_run")


func _bus_muted(bus_name: String) -> bool:
	var idx := AudioServer.get_bus_index(bus_name)
	return AudioServer.is_bus_mute(idx) if idx >= 0 else true


func _bus_db(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	return AudioServer.get_bus_volume_db(idx) if idx >= 0 else -80.0


func _run() -> void:
	print("=== VERIFY AUDIO BUS INDEPENDENCE ===")
	var ga := root.get_node_or_null("GameAudio")
	_check(ga != null, "GameAudio autoload present")

	var main_scene: PackedScene = load("res://scenes/main.tscn")
	var dr: Node = main_scene.instantiate() if main_scene != null else null
	_check(dr != null, "Main scene instantiates cleanly")
	if dr == null:
		quit(1)
		return
	root.add_child(dr)
	await process_frame

	# Ensure focus is simulated true for bus verification
	dr.set("window_focused", true)
	dr.set("audio_muted", false)
	var opts: Dictionary = dr.get("game_options")

	# Case 1: SFX = 0, Music = 80, Ambience = 70 -> Master/Music/Ambience MUST stay unmuted
	dr.set("audio_volume_pct", 0)
	opts["sfx_volume"] = 0
	opts["music_volume"] = 80
	opts["ambient_volume"] = 70
	opts["master_volume"] = 100
	dr.call("_apply_audio_state")
	_check(not _bus_muted("Master"), "SFX=0 does NOT mute Master bus")
	_check(not _bus_muted("Music"), "SFX=0 does NOT mute Music bus")
	_check(not _bus_muted("Ambience"), "SFX=0 does NOT mute Ambience bus")
	_check(_bus_muted("SFX") and _bus_muted("UI"), "SFX=0 mutes SFX and UI buses")
	_check(_bus_db("Music") > -10.0, "Music bus volume stays audible (%.1f dB) when SFX=0" % _bus_db("Music"))

	# Case 2: Music = 0, SFX = 85 -> Master/SFX/UI MUST stay unmuted
	dr.set("audio_volume_pct", 85)
	opts["sfx_volume"] = 85
	opts["music_volume"] = 0
	dr.call("_apply_audio_state")
	_check(not _bus_muted("Master"), "Music=0 does NOT mute Master bus")
	_check(_bus_muted("Music"), "Music=0 mutes Music bus")
	_check(not _bus_muted("SFX") and not _bus_muted("UI"), "Music=0 leaves SFX and UI buses unmuted")
	_check(_bus_db("SFX") > -10.0, "SFX bus volume stays audible (%.1f dB) when Music=0" % _bus_db("SFX"))

	# Case 3: Master Mute = true -> all buses muted
	dr.set("audio_muted", true)
	opts["music_volume"] = 80
	dr.call("_apply_audio_state")
	_check(_bus_muted("Master") and _bus_muted("Music") and _bus_muted("SFX"), "Global mute mutes Master, Music, and SFX")

	dr.queue_free()
	await process_frame
	print("=== VERIFY AUDIO BUS INDEPENDENCE SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
