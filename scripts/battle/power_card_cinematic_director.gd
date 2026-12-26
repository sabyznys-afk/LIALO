class_name PowerCardCinematicDirector
extends RefCounted

## Flagship Power-Card Cinematic Pipeline & Priority Camera Lock (P8-04 / P8-07).
## Owns the complete data-driven POWER_CARD_SPECS registry for all 20 Power Cards
## (15 Core + 5 Era), exact baseline camera capture/restore (eps < 0.01),
## mechanic-driven archetype choreography, opponent reaction cues, arena-wide
## environmental takeover coordination, and deterministic skip/cancel rollback.

const BattleArenaEnv := preload("res://scripts/battle/battle_arena_environment.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const REDUCED_MOTION_DURATION: float = 0.55

const ARCHETYPE_FREEZE := "freeze_time_halt"
const ARCHETYPE_STORM_BURN := "storm_burn"
const ARCHETYPE_STEAL_DRAIN := "steal_drain"
const ARCHETYPE_MIRROR_WARD := "mirror_ward"
const ARCHETYPE_DRAW_SUMMON := "draw_summon"
const ARCHETYPE_CHAOS_GAMBIT := "chaos_gambit"
const ARCHETYPE_SOVEREIGN := "sovereign_command"

const POWER_CARD_SPECS := {
	# --- CORE 15 POWER CARDS ---
	"SPEC_CHRONOS": {
		"archetype": ARCHETYPE_FREEZE,
		"camera_mode": "pendulum_freeze",
		"camera_preset": {
			"offset": Vector3(-0.68, 0.16, 0.20),
			"look_offset": Vector3(0.0, 0.12, -0.18),
			"fov": 56.0,
			"roll_deg": 2.2,
			"shake_amp": 0.022,
		},
		"focal_target": "arena_sky",
		"opponent_reaction_cue": "stunned_freeze",
		"arena_fx_preset": "frost",
		"audio_cues": {"cast": "power_chronos_cast", "shift": "power_chronos_shift", "impact": "power_chronos_impact", "tail": "power_chronos_tail"},
		"duration": 2.05,
		"preview_duration": 6.30,
		"cancel_policy": "thaw_rollback",
	},
	"SPEC_PLAGUE": {
		"archetype": ARCHETYPE_FREEZE,
		"camera_mode": "low_prowl",
		"camera_preset": {
			"offset": Vector3(-0.56, -0.12, 0.14),
			"look_offset": Vector3(0.0, 0.10, -0.22),
			"fov": 56.5,
			"roll_deg": -3.2,
			"shake_amp": 0.028,
		},
		"focal_target": "rival",
		"opponent_reaction_cue": "stunned_freeze",
		"arena_fx_preset": "frost",
		"audio_cues": {"cast": "power_plague_cast", "shift": "power_plague_shift", "impact": "power_plague_impact", "tail": "power_plague_tail"},
		"duration": 1.92,
		"preview_duration": 6.10,
		"cancel_policy": "thaw_rollback",
	},
	"SPEC_STORM": {
		"archetype": ARCHETYPE_STORM_BURN,
		"camera_mode": "sky_plunge",
		"camera_preset": {
			"offset": Vector3(0.42, 0.44, 0.16),
			"look_offset": Vector3(0.0, 0.16, -0.22),
			"fov": 62.0,
			"roll_deg": 3.4,
			"shake_amp": 0.038,
		},
		"focal_target": "arena_sky",
		"opponent_reaction_cue": "flinch_blast",
		"arena_fx_preset": "storm",
		"audio_cues": {"cast": "power_storm_cast", "shift": "power_storm_shift", "impact": "power_storm_impact", "tail": "power_storm_tail"},
		"duration": 1.92,
		"preview_duration": 6.10,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_PHOENIX": {
		"archetype": ARCHETYPE_STORM_BURN,
		"camera_mode": "sky_plunge",
		"camera_preset": {
			"offset": Vector3(-0.34, 0.38, 0.18),
			"look_offset": Vector3(0.0, 0.22, -0.16),
			"fov": 63.0,
			"roll_deg": -2.8,
			"shake_amp": 0.034,
		},
		"focal_target": "table_center",
		"opponent_reaction_cue": "flinch_blast",
		"arena_fx_preset": "solar_burn",
		"audio_cues": {"cast": "power_phoenix_cast", "shift": "power_phoenix_shift", "impact": "power_phoenix_impact", "tail": "power_phoenix_tail"},
		"duration": 2.05,
		"preview_duration": 6.30,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_VAMPIRE": {
		"archetype": ARCHETYPE_STEAL_DRAIN,
		"camera_mode": "low_prowl",
		"camera_preset": {
			"offset": Vector3(-0.54, -0.16, 0.10),
			"look_offset": Vector3(0.0, 0.12, -0.24),
			"fov": 56.0,
			"roll_deg": -3.6,
			"shake_amp": 0.030,
		},
		"focal_target": "dual_bridge",
		"opponent_reaction_cue": "angry_drain",
		"arena_fx_preset": "crimson_siphon",
		"audio_cues": {"cast": "power_vampire_cast", "shift": "power_vampire_shift", "impact": "power_vampire_impact", "tail": "power_vampire_tail"},
		"duration": 1.92,
		"preview_duration": 6.10,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_MAGNET": {
		"archetype": ARCHETYPE_STEAL_DRAIN,
		"camera_mode": "sky_plunge",
		"camera_preset": {
			"offset": Vector3(0.46, 0.24, 0.22),
			"look_offset": Vector3(0.0, 0.08, 0.12),
			"fov": 60.0,
			"roll_deg": 2.6,
			"shake_amp": 0.026,
		},
		"focal_target": "player_hand",
		"opponent_reaction_cue": "angry_drain",
		"arena_fx_preset": "arcane_veil",
		"audio_cues": {"cast": "power_magnet_cast", "shift": "power_magnet_shift", "impact": "power_magnet_impact", "tail": "power_magnet_tail"},
		"duration": 1.75,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_HEX": {
		"archetype": ARCHETYPE_STEAL_DRAIN,
		"camera_mode": "low_prowl",
		"camera_preset": {
			"offset": Vector3(0.52, -0.14, 0.12),
			"look_offset": Vector3(0.0, 0.14, -0.26),
			"fov": 56.5,
			"roll_deg": 3.5,
			"shake_amp": 0.032,
		},
		"focal_target": "rival",
		"opponent_reaction_cue": "angry_drain",
		"arena_fx_preset": "arcane_veil",
		"audio_cues": {"cast": "power_hex_cast", "shift": "power_hex_shift", "impact": "power_hex_impact", "tail": "power_hex_tail"},
		"duration": 1.92,
		"preview_duration": 6.10,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_MIDAS": {
		"archetype": ARCHETYPE_STEAL_DRAIN,
		"camera_mode": "fortress_push",
		"camera_preset": {
			"offset": Vector3(0.26, -0.06, 0.18),
			"look_offset": Vector3(0.0, 0.10, -0.14),
			"fov": 59.0,
			"roll_deg": 1.8,
			"shake_amp": 0.028,
		},
		"focal_target": "table_center",
		"opponent_reaction_cue": "awestruck_gaze",
		"arena_fx_preset": "solar_burn",
		"audio_cues": {"cast": "power_midas_cast", "shift": "power_midas_shift", "impact": "power_midas_impact", "tail": "power_midas_tail"},
		"duration": 1.75,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_MIRROR": {
		"archetype": ARCHETYPE_MIRROR_WARD,
		"camera_mode": "dutch_whip",
		"camera_preset": {
			"offset": Vector3(0.62, 0.06, 0.14),
			"look_offset": Vector3(0.0, 0.10, -0.16),
			"fov": 60.0,
			"roll_deg": 4.8,
			"shake_amp": 0.024,
		},
		"focal_target": "dual_bridge",
		"opponent_reaction_cue": "shocked_mirror",
		"arena_fx_preset": "mirror_aura",
		"audio_cues": {"cast": "power_mirror_cast", "shift": "power_mirror_shift", "impact": "power_mirror_impact", "tail": "power_mirror_tail"},
		"duration": 2.05,
		"preview_duration": 6.30,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_SHIELD": {
		"archetype": ARCHETYPE_MIRROR_WARD,
		"camera_mode": "fortress_push",
		"camera_preset": {
			"offset": Vector3(-0.22, -0.08, 0.18),
			"look_offset": Vector3(0.0, 0.06, -0.12),
			"fov": 58.0,
			"roll_deg": -1.6,
			"shake_amp": 0.042,
		},
		"focal_target": "player_hand",
		"opponent_reaction_cue": "guarded_brace",
		"arena_fx_preset": "mirror_aura",
		"audio_cues": {"cast": "power_shield_cast", "shift": "power_shield_shift", "impact": "power_shield_impact", "tail": "power_shield_tail"},
		"duration": 1.75,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_ALCHEMIST": {
		"archetype": ARCHETYPE_DRAW_SUMMON,
		"camera_mode": "fortress_push",
		"camera_preset": {
			"offset": Vector3(0.32, 0.18, 0.16),
			"look_offset": Vector3(0.0, 0.12, -0.16),
			"fov": 59.5,
			"roll_deg": 2.2,
			"shake_amp": 0.025,
		},
		"focal_target": "table_center",
		"opponent_reaction_cue": "awestruck_gaze",
		"arena_fx_preset": "arcane_veil",
		"audio_cues": {"cast": "power_alchemist_cast", "shift": "power_alchemist_shift", "impact": "power_alchemist_impact", "tail": "power_alchemist_tail"},
		"duration": 1.75,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_ORACLE": {
		"archetype": ARCHETYPE_DRAW_SUMMON,
		"camera_mode": "pendulum_freeze",
		"camera_preset": {
			"offset": Vector3(-0.58, 0.22, 0.14),
			"look_offset": Vector3(0.0, 0.16, -0.26),
			"fov": 56.5,
			"roll_deg": -2.0,
			"shake_amp": 0.018,
		},
		"focal_target": "rival",
		"opponent_reaction_cue": "shocked_mirror",
		"arena_fx_preset": "mirror_aura",
		"audio_cues": {"cast": "power_oracle_cast", "shift": "power_oracle_shift", "impact": "power_oracle_impact", "tail": "power_oracle_tail"},
		"duration": 1.75,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_JESTER": {
		"archetype": ARCHETYPE_CHAOS_GAMBIT,
		"camera_mode": "dutch_whip",
		"camera_preset": {
			"offset": Vector3(-0.64, 0.12, 0.14),
			"look_offset": Vector3(0.0, 0.10, -0.18),
			"fov": 61.0,
			"roll_deg": -5.2,
			"shake_amp": 0.032,
		},
		"focal_target": "table_center",
		"opponent_reaction_cue": "disarmed_chaos",
		"arena_fx_preset": "arcane_veil",
		"audio_cues": {"cast": "power_jester_cast", "shift": "power_jester_shift", "impact": "power_jester_impact", "tail": "power_jester_tail"},
		"duration": 1.92,
		"preview_duration": 6.10,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_GAMBLER": {
		"archetype": ARCHETYPE_CHAOS_GAMBIT,
		"camera_mode": "dutch_whip",
		"camera_preset": {
			"offset": Vector3(0.58, 0.14, 0.18),
			"look_offset": Vector3(0.0, 0.08, -0.14),
			"fov": 60.5,
			"roll_deg": 4.4,
			"shake_amp": 0.030,
		},
		"focal_target": "table_center",
		"opponent_reaction_cue": "disarmed_chaos",
		"arena_fx_preset": "solar_burn",
		"audio_cues": {"cast": "power_gambler_cast", "shift": "power_gambler_shift", "impact": "power_gambler_impact", "tail": "power_gambler_tail"},
		"duration": 1.75,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_CROWN": {
		"archetype": ARCHETYPE_SOVEREIGN,
		"camera_mode": "fortress_push",
		"camera_preset": {
			"offset": Vector3(0.0, 0.28, 0.22),
			"look_offset": Vector3(0.0, 0.18, -0.22),
			"fov": 60.0,
			"roll_deg": 0.8,
			"shake_amp": 0.036,
		},
		"focal_target": "table_center",
		"opponent_reaction_cue": "guarded_brace",
		"arena_fx_preset": "solar_burn",
		"audio_cues": {"cast": "power_crown_cast", "shift": "power_crown_shift", "impact": "power_crown_impact", "tail": "power_crown_tail"},
		"duration": 2.05,
		"preview_duration": 6.30,
		"cancel_policy": "rollback_instant",
	},
	# --- ERA 5 MYTHIC POWER CARDS ---
	"SPEC_ERA_RA": {
		"archetype": ARCHETYPE_STORM_BURN,
		"camera_mode": "pendulum_freeze",
		"camera_preset": {
			"offset": Vector3(0.0, 0.36, 0.20),
			"look_offset": Vector3(0.0, 0.22, -0.24),
			"fov": 62.5,
			"roll_deg": 1.5,
			"shake_amp": 0.036,
		},
		"focal_target": "arena_sky",
		"opponent_reaction_cue": "flinch_blast",
		"arena_fx_preset": "solar_burn",
		"audio_cues": {"cast": "power_era_ra_cast", "shift": "power_era_ra_shift", "impact": "power_era_ra_impact", "tail": "power_era_ra_tail"},
		"duration": 1.92,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_ERA_AQUILA": {
		"archetype": ARCHETYPE_SOVEREIGN,
		"camera_mode": "fortress_push",
		"camera_preset": {
			"offset": Vector3(-0.28, 0.20, 0.22),
			"look_offset": Vector3(0.0, 0.16, -0.20),
			"fov": 60.5,
			"roll_deg": -2.2,
			"shake_amp": 0.040,
		},
		"focal_target": "table_center",
		"opponent_reaction_cue": "guarded_brace",
		"arena_fx_preset": "crimson_siphon",
		"audio_cues": {"cast": "power_era_aquila_cast", "shift": "power_era_aquila_shift", "impact": "power_era_aquila_impact", "tail": "power_era_aquila_tail"},
		"duration": 1.92,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_ERA_GOLEM": {
		"archetype": ARCHETYPE_SOVEREIGN,
		"camera_mode": "fortress_push",
		"camera_preset": {
			"offset": Vector3(0.30, -0.10, 0.20),
			"look_offset": Vector3(0.0, 0.14, -0.24),
			"fov": 58.5,
			"roll_deg": 2.4,
			"shake_amp": 0.048,
		},
		"focal_target": "rival",
		"opponent_reaction_cue": "stunned_freeze",
		"arena_fx_preset": "solar_burn",
		"audio_cues": {"cast": "power_era_golem_cast", "shift": "power_era_golem_shift", "impact": "power_era_golem_impact", "tail": "power_era_golem_tail"},
		"duration": 1.92,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_ERA_KRAKEN": {
		"archetype": ARCHETYPE_DRAW_SUMMON,
		"camera_mode": "low_prowl",
		"camera_preset": {
			"offset": Vector3(-0.60, -0.18, 0.14),
			"look_offset": Vector3(0.0, 0.12, -0.26),
			"fov": 61.5,
			"roll_deg": -3.8,
			"shake_amp": 0.040,
		},
		"focal_target": "dual_bridge",
		"opponent_reaction_cue": "flinch_blast",
		"arena_fx_preset": "storm",
		"audio_cues": {"cast": "power_era_kraken_cast", "shift": "power_era_kraken_shift", "impact": "power_era_kraken_impact", "tail": "power_era_kraken_tail"},
		"duration": 1.92,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
	"SPEC_ERA_TOMMY": {
		"archetype": ARCHETYPE_CHAOS_GAMBIT,
		"camera_mode": "pendulum_freeze",
		"camera_preset": {
			"offset": Vector3(0.54, 0.08, 0.18),
			"look_offset": Vector3(0.0, 0.12, -0.20),
			"fov": 61.0,
			"roll_deg": 4.2,
			"shake_amp": 0.042,
		},
		"focal_target": "rival",
		"opponent_reaction_cue": "disarmed_chaos",
		"arena_fx_preset": "crimson_siphon",
		"audio_cues": {"cast": "power_era_tommy_cast", "shift": "power_era_tommy_shift", "impact": "power_era_tommy_impact", "tail": "power_era_tommy_tail"},
		"duration": 1.92,
		"preview_duration": 5.90,
		"cancel_policy": "rollback_instant",
	},
}

var _active: bool = false
var _active_card_id: String = ""
var _active_spec: Dictionary = {}
var _active_cancel_reason: String = ""

var _cam_ref: WeakRef = null
var _has_baseline: bool = false
var _baseline_global_xform: Transform3D = Transform3D.IDENTITY
var _baseline_local_xform: Transform3D = Transform3D.IDENTITY
var _baseline_fov: float = 58.0
var _baseline_pos: Vector3 = Vector3(0.0, 2.02, 2.68)
var _baseline_look: Vector3 = Vector3(0.0, 1.16, -0.22)

var _reality_shift: TavernRealityShiftController = null
var _arena_shell_ref: WeakRef = null


static func has_spec(card_id: String) -> bool:
	return POWER_CARD_SPECS.has(card_id)


static func get_spec(card_id: String) -> Dictionary:
	return (POWER_CARD_SPECS.get(card_id, POWER_CARD_SPECS["SPEC_STORM"]) as Dictionary).duplicate(true)


static func get_all_card_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in POWER_CARD_SPECS.keys():
		ids.append(str(k))
	return ids


static func get_archetype(card_id: String) -> String:
	var spec := get_spec(card_id)
	return str(spec.get("archetype", ARCHETYPE_STORM_BURN))


static func compute_reduced_motion_duration() -> float:
	return REDUCED_MOTION_DURATION


func is_active() -> bool:
	return _active


func get_active_card_id() -> String:
	return _active_card_id


func get_active_archetype() -> String:
	return str(_active_spec.get("archetype", "")) if _active else ""


func get_active_cancel_reason() -> String:
	return _active_cancel_reason


func has_camera_baseline() -> bool:
	return _has_baseline


func get_baseline_position() -> Vector3:
	return _baseline_pos


func get_baseline_fov() -> float:
	return _baseline_fov


func capture_camera_baseline(cam: Camera3D, look_target: Vector3 = Vector3(0.0, 1.16, -0.22)) -> void:
	if not is_instance_valid(cam):
		return
	_cam_ref = weakref(cam)
	_baseline_local_xform = cam.transform
	if cam.is_inside_tree():
		_baseline_global_xform = cam.global_transform
		_baseline_pos = cam.global_position
	else:
		_baseline_global_xform = cam.transform
		_baseline_pos = cam.position
	_baseline_fov = cam.fov
	_baseline_look = look_target
	_has_baseline = true


func apply_cinematic_pose(cam: Camera3D, spec: Dictionary, progress_01: float) -> void:
	if not is_instance_valid(cam):
		return
	if not _has_baseline:
		capture_camera_baseline(cam)
	if UiMotion.is_reduced_motion():
		restore_camera_baseline(cam)
		return
	var u := clampf(progress_01, 0.0, 1.0)
	var preset: Dictionary = spec.get("camera_preset", {}) as Dictionary
	var off: Vector3 = preset.get("offset", Vector3.ZERO)
	var look_off: Vector3 = preset.get("look_offset", Vector3.ZERO)
	var peak_fov: float = float(preset.get("fov", _baseline_fov))
	var roll_peak: float = float(preset.get("roll_deg", 0.0))
	var shake_amp: float = float(preset.get("shake_amp", 0.025))
	var mode_c := str(spec.get("camera_mode", "default"))

	var env_in := ease(clampf(u / 0.24, 0.0, 1.0), 0.5)
	var env_out := 1.0 - ease(clampf((u - 0.78) / 0.22, 0.0, 1.0), 0.45)
	var weight := env_in * env_out
	var climax_env := sin(clampf((u - 0.48) / 0.30, 0.0, 1.0) * PI)

	var cam_off := off * weight
	var cur_look := _baseline_look + look_off * weight
	var roll_deg := roll_peak * weight
	match mode_c:
		"sky_plunge":
			cam_off.y += sin(u * PI) * 0.14 * weight
			cam_off.x += sin(u * PI * 2.0) * 0.12 * weight
		"low_prowl":
			cam_off.x = lerpf(-absf(off.x), absf(off.x), sin(u * PI * 0.65)) * weight
		"dutch_whip":
			roll_deg = lerpf(roll_peak, -roll_peak * 0.9, u) * weight
			cam_off.x = lerpf(off.x, -off.x, u) * weight
		"pendulum_freeze":
			cam_off.x = lerpf(-absf(off.x), absf(off.x), ease(u, 0.5)) * weight
			roll_deg *= cos(u * PI * 2.0)
		"fortress_push":
			cam_off.z += climax_env * 0.10
			cam_off.y -= absf(sin(u * PI * 6.0)) * 0.02 * climax_env

	if climax_env > 0.01:
		var jt := floorf(u * 48.0)
		cam_off.x += sin(jt * 19.7) * shake_amp * climax_env
		cam_off.y += cos(jt * 27.3) * shake_amp * 0.8 * climax_env

	cam.fov = clampf(lerpf(_baseline_fov, peak_fov, weight), 52.0, 68.0)
	cam.look_at_from_position(_baseline_pos + cam_off, cur_look, Vector3.UP)
	cam.rotation_degrees.z += roll_deg


func restore_camera_baseline(cam: Camera3D = null) -> bool:
	var target := cam
	if not is_instance_valid(target) and _cam_ref != null:
		target = _cam_ref.get_ref() as Camera3D
	if not is_instance_valid(target) or not _has_baseline:
		return false
	if target.is_inside_tree():
		target.global_transform = _baseline_global_xform
	else:
		target.transform = _baseline_local_xform
	target.fov = _baseline_fov
	return true


func begin_sequence(
	card_id: String,
	cam: Camera3D,
	reality_shift: TavernRealityShiftController = null,
	arena_shell: Node3D = null,
	look_target: Vector3 = Vector3(0.0, 1.16, -0.22)
) -> Dictionary:
	if _active:
		cancel_active("superseded")
	_active_card_id = card_id if has_spec(card_id) else "SPEC_STORM"
	_active_spec = get_spec(_active_card_id)
	_active_cancel_reason = ""
	_reality_shift = reality_shift
	_arena_shell_ref = weakref(arena_shell) if is_instance_valid(arena_shell) else null
	if is_instance_valid(cam):
		capture_camera_baseline(cam, look_target)
	_active = true
	return _active_spec.duplicate(true)


func step_sequence(progress_01: float, elapsed_sec: float) -> void:
	if not _active:
		return
	var u := clampf(progress_01, 0.0, 1.0)
	var takeover_in := clampf((u - 0.05) / 0.16, 0.0, 1.0)
	var takeover_out := 1.0 if u < 0.78 else clampf(1.0 - (u - 0.78) / 0.20, 0.0, 1.0)
	var intensity := takeover_in * takeover_out
	var preset_id := str(_active_spec.get("arena_fx_preset", "storm"))
	if _reality_shift != null:
		_reality_shift.apply_shift(_active_card_id, intensity, elapsed_sec)
		_reality_shift.apply_takeover_preset(preset_id, intensity * 0.65, elapsed_sec)
	if _arena_shell_ref != null:
		var shell := _arena_shell_ref.get_ref() as Node3D
		if is_instance_valid(shell):
			BattleArenaEnv.apply_arena_takeover(shell, preset_id, intensity)


func cancel_active(reason: String = "manual") -> void:
	_active_cancel_reason = reason
	restore_camera_baseline()
	if _reality_shift != null:
		_reality_shift.reset()
	if _arena_shell_ref != null:
		var shell := _arena_shell_ref.get_ref() as Node3D
		if is_instance_valid(shell):
			BattleArenaEnv.clear_arena_takeover(shell)
	_active = false
	_active_card_id = ""
	_active_spec.clear()
	_has_baseline = false
	_cam_ref = null
	_arena_shell_ref = null
	_reality_shift = null


static func compute_opponent_reaction(spec: Dictionary, progress_01: float) -> Dictionary:
	var u := clampf(progress_01, 0.0, 1.0)
	var cue := str(spec.get("opponent_reaction_cue", "flinch_blast"))
	var peak := 0.0
	if u >= 0.24 and u <= 0.78:
		peak = sin(((u - 0.24) / 0.54) * PI)
	var pos_off := Vector3.ZERO
	var rot_deg := Vector3.ZERO
	var brow_mood := "neutral"
	match cue:
		"stunned_freeze":
			pos_off = Vector3(0.0, 0.0, -0.10 * peak)
			rot_deg = Vector3(-8.0 * peak, 0.0, sin(u * 26.0) * 1.4 * peak)
			brow_mood = "stunned"
		"flinch_blast":
			pos_off = Vector3(sin(u * 54.0) * 0.03 * peak, 0.0, -0.24 * peak)
			rot_deg = Vector3(-18.0 * peak, 0.0, sin(u * 38.0) * 4.0 * peak)
			brow_mood = "shocked"
		"angry_drain":
			pos_off = Vector3(0.0, -0.02 * peak, -0.16 * peak)
			rot_deg = Vector3(-10.0 * peak, sin(u * 30.0) * 5.0 * peak, 0.0)
			brow_mood = "angry"
		"shocked_mirror":
			pos_off = Vector3(0.0, 0.03 * peak, -0.14 * peak)
			rot_deg = Vector3(-12.0 * peak, 0.0, -3.0 * peak)
			brow_mood = "shocked"
		"awestruck_gaze":
			pos_off = Vector3(0.0, 0.02 * peak, -0.06 * peak)
			rot_deg = Vector3(6.0 * peak, 0.0, 0.0)
			brow_mood = "awestruck"
		"guarded_brace":
			pos_off = Vector3(0.0, -0.03 * peak, -0.12 * peak)
			rot_deg = Vector3(-6.0 * peak, 0.0, 2.5 * peak)
			brow_mood = "guarded"
		"disarmed_chaos":
			pos_off = Vector3(sin(u * 46.0) * 0.04 * peak, 0.0, -0.15 * peak)
			rot_deg = Vector3(-11.0 * peak, sin(u * 28.0) * 8.0 * peak, cos(u * 34.0) * 4.5 * peak)
			brow_mood = "bewildered"
	return {
		"recoil": peak,
		"pos_offset": pos_off,
		"rot_deg": rot_deg,
		"brow_mood": brow_mood,
		"eye_tint_weight": clampf(peak * 1.15, 0.0, 1.0),
	}
