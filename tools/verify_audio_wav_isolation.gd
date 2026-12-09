extends SceneTree
## Regression test for GameAudio._load_wav() shared-resource mutation (FIX-CAND-2 / v0.5.0 audit).
## The shared ResourceLoader-cached WAV must not be mutated; two consumers need isolated loop config.

const GameAudio := preload("res://scripts/core/game_audio.gd")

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
		push_error("TIMEOUT: verify_audio_wav_isolation exceeded 30s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== VERIFY AUDIO WAV SHARED-RESOURCE ISOLATION ===")
	# Pick any real WAV in the project; fall back to a soft pass if none ship.
	var wav_path := ""
	for cand in ["res://assets/audio/amb_tavern.wav", "res://assets/audio/sfx_card_slam.wav", "res://assets/audio/sfx_ui_click.wav"]:
		if ResourceLoader.exists(cand):
			wav_path = cand
			break
	if wav_path == "":
		print("SKIP: no WAV fixture present; nothing to isolate")
		quit(0)
		return

	var ga: Node = root.get_node_or_null("GameAudio")
	var use_autoload := ga != null
	if ga == null:
		ga = GameAudio.new()
	_check(true, "GameAudio access via %s" % ("autoload" if use_autoload else "script instance"))

	# Shared source instance from the ResourceLoader cache.
	var shared := load(wav_path) as AudioStreamWAV
	_check(shared != null, "shared WAV fixture loads")
	var shared_loop_before := shared.loop_mode

	# Two consumers with different loop requirements.
	var a_looped: AudioStream = ga.call("get_stream", wav_path, true)
	var a_oneshot: AudioStream = ga.call("get_stream", wav_path, false)
	_check(a_looped != null and a_oneshot != null, "both loop variants returned")

	if a_looped is AudioStreamWAV and a_oneshot is AudioStreamWAV:
		_check(a_looped != a_oneshot, "loop=true and loop=false return DIFFERENT instances")
		_check(a_looped.loop_mode == AudioStreamWAV.LOOP_FORWARD, "loop=true variant loops")
		_check(a_oneshot.loop_mode == AudioStreamWAV.LOOP_DISABLED, "loop=false variant does not loop")
		_check(shared.loop_mode == shared_loop_before, "shared cached WAV is NOT mutated")
	else:
		_check(a_looped is AudioStreamWAV, "loop variant is a WAV stream")

	if not use_autoload and is_instance_valid(ga):
		ga.free()
	print("=== VERIFY AUDIO WAV SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
