class_name FujiraVideoIntro
extends Control

## Universal Fujira Studios intro played as a pre-rendered video (Ogg Theora/Vorbis, 1280x720, 30 fps).
## Drop-in replacement for FujiraStudioIntro: same public API (start_intro / stop_intro / skip_intro /
## set_audio_paused / set_audio_volume_db, `skippable`, `_time`, signal intro_finished).
## The stream is loaded in _ready() so start_intro() only has to call play() (no load hitch).

signal intro_finished()
signal sfx_requested(sfx_key: String)

const VIDEO_PATH := "res://assets/video/fujira_studios_intro.ogv"
const VIDEO_LENGTH := 8.17
const SAFETY_TIMEOUT := 9.5  # fallback if the `finished` signal never arrives
const SKIP_AFTER := 0.35

var skippable: bool = true
var play_internal_audio: bool = true
var loop_preview: bool = false

var _time: float = 0.0
var _active: bool = false
var _finished: bool = false
var _is_headless: bool = false

var _backdrop: ColorRect = null
var _aspect: AspectRatioContainer = null
var _player: VideoStreamPlayer = null
var _diag_enabled: bool = false
var _diag_printed: bool = false
var _diag_frames: int = 0
var _diag_hitches: int = 0
var _diag_max_delta_ms: float = 0.0
var _diag_sum_delta_ms: float = 0.0


func _ready() -> void:
	_is_headless = DisplayServer.get_name() == "headless"
	_diag_enabled = OS.get_environment("LIALO_VIDEO_DIAG") != ""
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_scene()


func _build_scene() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color.BLACK
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	if _is_headless:
		return  # no video decoding in headless runs; timing is handled in _process

	_aspect = AspectRatioContainer.new()
	_aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_aspect.ratio = 16.0 / 9.0
	_aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	_aspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aspect)

	_player = VideoStreamPlayer.new()
	_player.expand = true
	_player.loop = false
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(VIDEO_PATH):
		_player.stream = load(VIDEO_PATH) as VideoStream
	_player.finished.connect(_on_video_finished)
	_aspect.add_child(_player)


func _gui_input(event: InputEvent) -> void:
	if not skippable or not _active or _finished or _time < SKIP_AFTER:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		skip_intro()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not skippable or not _active or _finished or _time < SKIP_AFTER:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
			skip_intro()
			get_viewport().set_input_as_handled()


func start_intro(with_audio: bool = true, loop_mode: bool = false) -> void:
	_time = 0.0
	_active = true
	_finished = false
	_diag_printed = false
	_diag_frames = 0
	_diag_hitches = 0
	_diag_max_delta_ms = 0.0
	_diag_sum_delta_ms = 0.0
	loop_preview = loop_mode
	visible = true
	if is_instance_valid(_player) and _player.stream != null:
		_player.loop = loop_mode
		_player.volume_db = _player.volume_db if (with_audio and play_internal_audio) else -80.0
		_player.paused = false
		_player.play()
	else:
		sfx_requested.emit("splash_fujara")


func _print_video_diag() -> void:
	if _diag_enabled and not _diag_printed and _diag_frames > 0:
		_diag_printed = true
		var avg_ms := _diag_sum_delta_ms / float(_diag_frames)
		print("[VideoDiag] frames=%d avg_ms=%.2f max_ms=%.2f hitches(>50ms)=%d elapsed=%.2fs" % [_diag_frames, avg_ms, _diag_max_delta_ms, _diag_hitches, _time])


func stop_intro() -> void:
	_print_video_diag()
	_active = false
	if is_instance_valid(_player):
		_player.stop()


func skip_intro() -> void:
	if _finished:
		return
	_finished = true
	stop_intro()
	intro_finished.emit()


func set_audio_paused(paused: bool) -> void:
	if is_instance_valid(_player) and _active:
		_player.paused = paused


func set_audio_volume_db(vol_db: float) -> void:
	if is_instance_valid(_player):
		_player.volume_db = vol_db


func _on_video_finished() -> void:
	if loop_preview or _finished or not _active:
		return
	_print_video_diag()
	_finished = true
	_active = false
	intro_finished.emit()


func _process(delta: float) -> void:
	if not _active or _finished:
		return
	if is_instance_valid(_player) and _player.paused:
		return
	if _diag_enabled:
		var d_ms := delta * 1000.0
		_diag_frames += 1
		_diag_sum_delta_ms += d_ms
		_diag_max_delta_ms = maxf(_diag_max_delta_ms, d_ms)
		if d_ms > 50.0:
			_diag_hitches += 1
	_time += minf(delta, 0.1)
	var limit := VIDEO_LENGTH if _is_headless else SAFETY_TIMEOUT
	if _time >= limit and not loop_preview:
		skip_intro()
