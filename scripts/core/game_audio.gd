extends Node
## Unified Global Audio Manager & Stream Cache for LIALO.
## Manages AudioServer buses (Master, Music, SFX, Ambience, UI), lazy cached loading,
## anti-spam SFX pooling, and smooth crossfaded BGM playback.

const POOL_SIZE := 16
const SFX_DEFAULT_COOLDOWN_MS := 35
const UI_COOLDOWN_MS := 45
const POWER_STAGE_COOLDOWN_MS := 140
const POWER_STAGE_DUCK_DB := -4.5

var _stream_cache: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _last_play_msec: Dictionary = {}
var _throttled_sfx_count: int = 0

var _bgm_decks: Array[AudioStreamPlayer] = []
var _active_deck: int = 0
var _bgm_tween: Tween = null
var _bgm_duck_tween: Tween = null
var _bgm_duck_db: float = 0.0
var _amb_player: AudioStreamPlayer = null
var _amb_tween: Tween = null

var _master_muted: bool = false
var _master_vol_pct: int = 100
var _music_vol_pct: int = 75
var _sfx_vol_pct: int = 85
var _amb_vol_pct: int = 70


## One-line-per-bus snapshot for diagnosing silent audio. Enable periodic printing with env LIALO_AUDIO_DIAG=1.
func dump_diagnostics() -> String:
	var lines: PackedStringArray = []
	lines.append("[AudioDiag] driver=%s device=%s mix_rate=%d" % [AudioServer.get_driver_name() if AudioServer.has_method("get_driver_name") else "?", AudioServer.output_device, int(AudioServer.get_mix_rate())])
	for i in range(AudioServer.bus_count):
		lines.append("[AudioDiag] bus %d %s mute=%s vol_db=%.1f peak_db=%.1f/%.1f" % [i, AudioServer.get_bus_name(i), str(AudioServer.is_bus_mute(i)), AudioServer.get_bus_volume_db(i), AudioServer.get_bus_peak_volume_left_db(i, 0), AudioServer.get_bus_peak_volume_right_db(i, 0)])
	var root := get_tree().root
	var n := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		if nd is AudioStreamPlayer and (nd as AudioStreamPlayer).playing:
			var ap := nd as AudioStreamPlayer
			n += 1
			lines.append("[AudioDiag] playing %s bus=%s vol_db=%.1f stream=%s" % [ap.name, ap.bus, ap.volume_db, ap.stream.resource_path if ap.stream != null else "null"])
		stack.append_array(nd.get_children())
	lines.append("[AudioDiag] active_players=%d" % n)
	return "\n".join(lines)


func get_throttled_count() -> int:
	return _throttled_sfx_count


func reset_throttled_count() -> void:
	_throttled_sfx_count = 0


func get_current_duck_db() -> float:
	return _bgm_duck_db


func duck_bgm(duck_db: float = -6.0, hold_sec: float = 1.6) -> void:
	if is_instance_valid(_bgm_duck_tween) and _bgm_duck_tween.is_valid():
		_bgm_duck_tween.kill()
	_bgm_duck_db = clampf(duck_db, -24.0, 0.0)
	_apply_bus_level_with_offset("Music", _music_vol_pct, _master_muted or _music_vol_pct <= 0, _bgm_duck_db)
	if is_inside_tree() and hold_sec > 0.05:
		_bgm_duck_tween = create_tween()
		_bgm_duck_tween.tween_interval(hold_sec)
		_bgm_duck_tween.tween_method(func(v: float) -> void:
			_bgm_duck_db = v
			_apply_bus_level_with_offset("Music", _music_vol_pct, _master_muted or _music_vol_pct <= 0, _bgm_duck_db),
			_bgm_duck_db, 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for _i in range(POOL_SIZE):
		var sp := AudioStreamPlayer.new()
		sp.bus = "SFX"
		add_child(sp)
		_sfx_pool.append(sp)

	for _d in range(2):
		var bp := AudioStreamPlayer.new()
		bp.bus = "Music"
		bp.volume_db = -80.0
		add_child(bp)
		_bgm_decks.append(bp)

	_amb_player = AudioStreamPlayer.new()
	_amb_player.bus = "Ambience"
	_amb_player.volume_db = -80.0
	add_child(_amb_player)

	if _is_diag_enabled():
		var dt := Timer.new()
		dt.wait_time = 2.0
		dt.autostart = true
		dt.timeout.connect(func() -> void: print(dump_diagnostics()))
		add_child(dt)

	var ev := get_node_or_null("/root/GameEvents")
	if ev != null:
		if ev.has_signal("audio_settings_changed"):
			ev.connect("audio_settings_changed", Callable(self, "apply_options"))
		if ev.has_signal("options_changed"):
			ev.connect("options_changed", Callable(self, "apply_options"))


func _exit_tree() -> void:
	stop_all()
	clear_caches()


func stop_all() -> void:
	if is_instance_valid(_bgm_tween) and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if is_instance_valid(_bgm_duck_tween) and _bgm_duck_tween.is_valid():
		_bgm_duck_tween.kill()
	_bgm_duck_db = 0.0
	_apply_bus_level_with_offset("Music", _music_vol_pct, _master_muted or _music_vol_pct <= 0, 0.0)
	if is_instance_valid(_amb_tween) and _amb_tween.is_valid():
		_amb_tween.kill()
	for sp in _sfx_pool:
		if is_instance_valid(sp):
			sp.stop()
			sp.stream = null
	for bp in _bgm_decks:
		if is_instance_valid(bp):
			bp.stop()
			bp.stream = null
	if is_instance_valid(_amb_player):
		_amb_player.stop()
		_amb_player.stream = null


func _is_diag_enabled() -> bool:
	var v := OS.get_environment("LIALO_AUDIO_DIAG")
	return v != "" and v != "0"


func _log_diag_transition(event: String, detail: String) -> void:
	if _is_diag_enabled():
		print("[AudioDiag] %s %s active_deck=%d active_bgm=%d" % [event, detail, _active_deck, get_active_bgm_player_count()])


func get_active_bgm_player_count() -> int:
	var count := 0
	for bp in _bgm_decks:
		if is_instance_valid(bp) and bp.playing:
			count += 1
	return count


func stop_bgm() -> void:
	if is_instance_valid(_bgm_tween) and _bgm_tween.is_valid():
		_bgm_tween.kill()
	for bp in _bgm_decks:
		if is_instance_valid(bp):
			bp.stop()
			bp.volume_db = -80.0
	_log_diag_transition("bgm_stop", "all_decks_stopped")


func fade_out_bgm(fade_sec: float = 0.75) -> void:
	if _bgm_decks.is_empty():
		return
	var eff_fade := clampf(fade_sec, 0.0, 0.9)
	if is_instance_valid(_bgm_tween) and _bgm_tween.is_valid():
		_bgm_tween.kill()
	for i in range(_bgm_decks.size()):
		if i != _active_deck and is_instance_valid(_bgm_decks[i]):
			_bgm_decks[i].stop()
			_bgm_decks[i].volume_db = -80.0
	var cur := _bgm_decks[_active_deck]
	if not is_instance_valid(cur) or not cur.playing:
		return
	if eff_fade <= 0.02 or not is_inside_tree():
		cur.stop()
		cur.volume_db = -80.0
		_log_diag_transition("bgm_fade_out", "immediate")
		return
	_log_diag_transition("bgm_fade_out", "fade=%.2fs stream=%s" % [eff_fade, cur.stream.resource_path if cur.stream != null else "null"])
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(cur, "volume_db", -52.0, eff_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_bgm_tween.tween_callback(func():
		if is_instance_valid(cur) and _bgm_decks[_active_deck] == cur:
			cur.stop()
			cur.volume_db = -80.0
	)


func clear_caches() -> void:
	_stream_cache.clear()
	_last_play_msec.clear()


func get_cache_count() -> int:
	return _stream_cache.size()


func resolve_bus_for_sfx(key: String) -> String:
	var k := key.to_lower()
	if k.begins_with("ui_") or k.begins_with("btn_") or k.begins_with("globe_") or k.contains("sfx_globe_") or k == "card_hover":
		return "UI"
	return "SFX"


func apply_options(opts: Dictionary) -> void:
	_master_muted = bool(opts.get("muted", false))
	_sfx_vol_pct = clampi(int(opts.get("sfx_volume", 85)), 0, 100)
	_music_vol_pct = clampi(int(opts.get("music_volume", 75)), 0, 100)
	_amb_vol_pct = clampi(int(opts.get("ambient_volume", 70)), 0, 100)
	_master_vol_pct = clampi(int(opts.get("master_volume", 100)), 0, 100)

	_apply_bus_level("Master", _master_vol_pct, _master_muted)
	_apply_bus_level_with_offset("Music", _music_vol_pct, _master_muted or _music_vol_pct <= 0, _bgm_duck_db)
	_apply_bus_level("SFX", _sfx_vol_pct, _master_muted or _sfx_vol_pct <= 0)
	_apply_bus_level("UI", _sfx_vol_pct, _master_muted or _sfx_vol_pct <= 0)
	_apply_bus_level("Ambience", _amb_vol_pct, _master_muted or _amb_vol_pct <= 0)


func set_muted(muted: bool) -> void:
	_master_muted = muted
	_apply_bus_level("Master", _master_vol_pct, _master_muted)


func _apply_bus_level(bus_name: String, pct: int, muted: bool) -> void:
	_apply_bus_level_with_offset(bus_name, pct, muted, 0.0)


func _apply_bus_level_with_offset(bus_name: String, pct: int, muted: bool, offset_db: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, muted)
	var lin := clampf(float(pct) / 100.0, 0.0001, 1.0)
	AudioServer.set_bus_volume_db(idx, (linear_to_db(lin) + offset_db) if pct > 0 else -80.0)


func get_stream(stem_or_path: String, loop: bool = false) -> AudioStream:
	if stem_or_path == "":
		return null
	var normalized := stem_or_path
	if not normalized.begins_with("res://") and not normalized.begins_with("user://") and not normalized.contains("/"):
		normalized = "res://assets/audio/" + normalized
	var stem := normalized.get_basename() if (normalized.ends_with(".mp3") or normalized.ends_with(".wav") or normalized.ends_with(".ogg")) else normalized
	var cache_key := "%s|%s" % [stem, "1" if loop else "0"]
	if _stream_cache.has(cache_key):
		return _stream_cache[cache_key] as AudioStream

	var loaded: AudioStream = null
	var mp3_path := stem + ".mp3"
	if ResourceLoader.exists(mp3_path):
		var st_mp3 := load(mp3_path)
		if st_mp3 is AudioStreamMP3:
			var dup := (st_mp3 as AudioStreamMP3).duplicate() as AudioStreamMP3
			if dup != null:
				dup.loop = loop
				loaded = dup
			else:
				(st_mp3 as AudioStreamMP3).loop = loop
				loaded = st_mp3
	elif FileAccess.file_exists(mp3_path):
		var raw := FileAccess.get_file_as_bytes(mp3_path)
		if not raw.is_empty():
			var mp3 := AudioStreamMP3.load_from_buffer(raw)
			if mp3 != null:
				mp3.loop = loop
				loaded = mp3

	if loaded == null:
		loaded = _load_wav(stem + ".wav", loop)

	if loaded != null:
		_stream_cache[cache_key] = loaded
	return loaded


func _load_wav(path: String, loop: bool) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var st := load(path)
	if st is AudioStreamWAV:
		# load() returns the shared ResourceLoader-cached instance. Mutating loop
		# settings on it would leak to every other consumer of the same WAV and let
		# two get_stream() callers (loop=true / loop=false) fight over one object.
		# Duplicate (like the MP3 path) so each cached copy is independently configured.
		var wav := (st as AudioStreamWAV).duplicate() as AudioStreamWAV
		if wav == null:
			wav = st as AudioStreamWAV
		if loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var chans := 2 if wav.stereo else 1
			if bytes_per_sample > 0 and chans > 0:
				wav.loop_end = int(wav.data.size() / (bytes_per_sample * chans))
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		return wav
	return st


func play_sfx(key_or_stem: String, vol_db: float = -5.5, pitch: float = 1.0, bus: String = "", cooldown_ms: int = -1) -> void:
	if _master_muted or _sfx_vol_pct <= 0:
		return
	var target_bus := bus if bus != "" else resolve_bus_for_sfx(key_or_stem)
	var cd := cooldown_ms if cooldown_ms >= 0 else (UI_COOLDOWN_MS if target_bus == "UI" else SFX_DEFAULT_COOLDOWN_MS)
	var now := Time.get_ticks_msec()
	if cd > 0 and _last_play_msec.has(key_or_stem):
		if now - int(_last_play_msec[key_or_stem]) < cd:
			_throttled_sfx_count += 1
			return
	_last_play_msec[key_or_stem] = now

	var path := key_or_stem if key_or_stem.begins_with("res://") else ("res://assets/audio/sfx_%s" % key_or_stem)
	var stream := get_stream(path, false)
	if stream == null:
		return
	play_stream(stream, vol_db, pitch, target_bus)


## Plays a staged Power Card SFX cue ("cast", "shift", "impact", "tail") with gentle
## per-stem cooldown, headroom clamping so stacked cues never clip, missing-stem
## fallback, and subtle BGM ducking on shift/impact peaks.
func play_power_stage_sfx(key_or_stem: String, stage: String = "impact", vol_db: float = -2.5, pitch: float = 1.0, fallback_stem: String = "") -> bool:
	if _master_muted or _sfx_vol_pct <= 0:
		return false
	var stem_key := key_or_stem.strip_edges()
	if stem_key == "":
		stem_key = fallback_stem.strip_edges()
	if stem_key == "":
		return false

	var now := Time.get_ticks_msec()
	var cd_key := "pwr_stage:" + stem_key
	if _last_play_msec.has(cd_key) and now - int(_last_play_msec[cd_key]) < POWER_STAGE_COOLDOWN_MS:
		_throttled_sfx_count += 1
		return false

	var path := stem_key if stem_key.begins_with("res://") else ("res://assets/audio/sfx_%s" % stem_key)
	var stream := get_stream(path, false)
	if stream == null and fallback_stem != "" and fallback_stem != stem_key:
		var fb_path := fallback_stem if fallback_stem.begins_with("res://") else ("res://assets/audio/sfx_%s" % fallback_stem)
		stream = get_stream(fb_path, false)
	if stream == null:
		return false

	_last_play_msec[cd_key] = now
	var safe_vol := clampf(vol_db, -24.0, -1.0)
	if stage == "impact" and _bgm_duck_db > POWER_STAGE_DUCK_DB:
		duck_bgm(POWER_STAGE_DUCK_DB, 1.1)
	elif stage == "shift" and _bgm_duck_db > -3.0:
		duck_bgm(-3.0, 0.75)
	play_stream(stream, safe_vol, pitch, "SFX")
	return true


func play_stream(stream: AudioStream, vol_db: float = -5.5, pitch: float = 1.0, bus: String = "SFX") -> void:
	if stream == null or _sfx_pool.is_empty():
		return
	var p := _sfx_pool[_sfx_idx % _sfx_pool.size()]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	if not is_instance_valid(p):
		return
	p.bus = bus
	p.stream = stream
	p.volume_db = vol_db
	p.pitch_scale = clampf(pitch, 0.4, 2.2)
	p.play()


func play_bgm_stream(stream: AudioStream, vol_db: float = -6.0, fade_sec: float = 0.45, pitch: float = 1.0, force_restart: bool = false) -> void:
	if _bgm_decks.size() < 2 or stream == null:
		return
	var eff_fade := clampf(fade_sec, 0.0, 0.9)
	var cur := _bgm_decks[_active_deck]
	if not force_restart and is_instance_valid(cur) and cur.playing and cur.stream == stream:
		cur.pitch_scale = pitch
		cur.volume_db = vol_db
		for i in range(_bgm_decks.size()):
			if i != _active_deck and is_instance_valid(_bgm_decks[i]) and _bgm_decks[i].playing:
				_bgm_decks[i].stop()
				_bgm_decks[i].volume_db = -80.0
		return

	if is_instance_valid(_bgm_tween) and _bgm_tween.is_valid():
		_bgm_tween.kill()

	var next_idx := 1 - _active_deck
	var nxt := _bgm_decks[next_idx]
	_active_deck = next_idx
	if not is_instance_valid(nxt):
		return
	if nxt.playing:
		nxt.stop()
	nxt.stream = stream
	nxt.pitch_scale = pitch
	nxt.volume_db = -42.0 if eff_fade > 0.02 else vol_db
	nxt.play(0.0)

	if eff_fade > 0.02 and is_inside_tree():
		_log_diag_transition("bgm_crossfade", "fade=%.2fs stream=%s force=%s" % [eff_fade, stream.resource_path, str(force_restart)])
		_bgm_tween = create_tween()
		_bgm_tween.set_parallel(true)
		_bgm_tween.tween_property(nxt, "volume_db", vol_db, eff_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if is_instance_valid(cur) and cur.playing:
			_bgm_tween.tween_property(cur, "volume_db", -50.0, eff_fade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			_bgm_tween.chain().tween_callback(func():
				if is_instance_valid(cur) and _bgm_decks[_active_deck] != cur:
					cur.stop()
					cur.volume_db = -80.0
			)
	elif is_instance_valid(cur) and cur.playing:
		cur.stop()
		cur.volume_db = -80.0
		_log_diag_transition("bgm_cut", "stream=%s force=%s" % [stream.resource_path, str(force_restart)])
	else:
		_log_diag_transition("bgm_start", "stream=%s force=%s" % [stream.resource_path, str(force_restart)])


func is_bgm_playing(stem_contains: String = "") -> bool:
	if _bgm_decks.is_empty():
		return false
	var cur := _bgm_decks[_active_deck]
	if not is_instance_valid(cur) or not cur.playing or cur.stream == null:
		return false
	if stem_contains.is_empty():
		return true
	var rp := str(cur.stream.resource_path)
	return stem_contains in rp or rp.is_empty()


func get_active_bgm_playback_pos() -> float:
	if _bgm_decks.is_empty():
		return 0.0
	var cur := _bgm_decks[_active_deck]
	if is_instance_valid(cur) and cur.playing:
		return cur.get_playback_position()
	return 0.0


func play_ambience_stream(stream: AudioStream, vol_db: float = -12.5, fade_sec: float = 0.4) -> void:
	if not is_instance_valid(_amb_player) or stream == null:
		return
	if _amb_player.playing and _amb_player.stream == stream:
		_amb_player.volume_db = vol_db
		return
	_amb_player.stream = stream
	_amb_player.volume_db = -40.0 if fade_sec > 0.02 else vol_db
	_amb_player.play()
	if is_instance_valid(_amb_tween) and _amb_tween.is_valid():
		_amb_tween.kill()
	if fade_sec > 0.02 and is_inside_tree():
		_amb_tween = create_tween()
		_amb_tween.tween_property(_amb_player, "volume_db", vol_db, fade_sec)
