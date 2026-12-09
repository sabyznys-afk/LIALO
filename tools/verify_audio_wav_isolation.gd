extends SceneTree
## Regression test for GameAudio._load_wav() shared-resource mutation (FIX-CAND-2 / audit).
## The shared ResourceLoader-cached WAV must not be mutated; two consumers need isolated loop config.
## Run #6 (48376291272) parse error: static get_stream() calls — now instance-based only.
## Run #7 (48384254648) runtime error: shared.is_valid() — is_valid() does not exist on
## AudioStreamWAV; validity is checked with is_instance_valid(). No fixture soft-skip.

const GameAudio := preload("res://scripts/core/game_audio.gd")
const FIXTURE := "res://assets/audio/sfx_ui_click.wav"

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
	# The fixture is a guaranteed project asset; its absence is a hard failure, never a skip.
	_check(ResourceLoader.exists(FIXTURE), "WAV fixture exists (%s)" % FIXTURE)
	if not ResourceLoader.exists(FIXTURE):
		print("=== VERIFY AUDIO WAV SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
		quit(1)
		return

	# All service access through an actual instance: the autoload when reachable
	# (SceneTree --script runs do NOT instantiate autoloads), otherwise a local instance.
	var ga: Node = root.get_node_or_null("/root/GameAudio")
	var local_instance := false
	if ga == null:
		ga = GameAudio.new()
		local_instance = true
	_check(ga != null, "GameAudio access via %s" % ("autoload" if not local_instance else "local instance"))

	# Shared source instance from the ResourceLoader cache.
	var shared := load(FIXTURE) as AudioStreamWAV
	_check(shared != null, "shared ResourceLoader-cached WAV loads")

	if shared == null:
		if local_instance:
			ga.free()
		print("=== VERIFY AUDIO WAV SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
		quit(1)
		return

	var shared_loop_before := shared.loop_mode

	# Two consumers with opposite loop requirements (instance calls only).
	var a_looped: AudioStream = ga.get_stream(FIXTURE, true)
	var a_oneshot: AudioStream = ga.get_stream(FIXTURE, false)
	_check(a_looped != null, "first configured stream returned (loop=true)")
	_check(a_oneshot != null, "second configured stream returned (loop=false)")
	_check(a_looped is AudioStreamWAV, "first configured stream is a valid AudioStreamWAV")
	_check(a_oneshot is AudioStreamWAV, "second configured stream is a valid AudioStreamWAV")

	if a_looped is AudioStreamWAV and a_oneshot is AudioStreamWAV:
		_check(a_looped != a_oneshot, "loop=true and loop=false are different instances")
		_check(a_looped.loop_mode == AudioStreamWAV.LOOP_FORWARD, "loop=true has LOOP_FORWARD")
		_check(a_oneshot.loop_mode == AudioStreamWAV.LOOP_DISABLED, "loop=false has LOOP_DISABLED")
		# Repeated requests must return the same cached configured instances.
		var a_looped2: AudioStream = ga.get_stream(FIXTURE, true)
		var a_oneshot2: AudioStream = ga.get_stream(FIXTURE, false)
		_check(a_looped2 == a_looped, "repeated loop=true request returns the cached instance")
		_check(a_oneshot2 == a_oneshot, "repeated loop=false request returns the cached instance")
		# One consumer mutating its stream must not leak into the other consumer's stream.
		a_looped.loop_mode = AudioStreamWAV.LOOP_PINGPONG
		var victim: AudioStreamWAV = ga.get_stream(FIXTURE, false)
		_check(victim == a_oneshot and victim.loop_mode == AudioStreamWAV.LOOP_DISABLED,
			"mutating one consumer's stream leaves the other consumer's config intact")

	_check(is_instance_valid(shared) and shared.loop_mode == shared_loop_before,
		"original shared WAV loop settings remain unchanged")

	if local_instance:
		ga.free()

	print("=== VERIFY AUDIO WAV SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
