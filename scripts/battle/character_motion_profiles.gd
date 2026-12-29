class_name CharacterMotionProfiles
extends RefCounted
## LIALO v0.5.0 Phase 5 — Reusable Archetype Idle Personality & Combat Reaction Evaluator.
## Maps all 29 characters (Theodoric, 20 era opponents/bosses, 8 expansion NPCs) to 6 distinct
## historical/dramatic movement archetypes with 2.5D planar registration safety and Reduced Motion parity.

const ARCHETYPE_SPECTRAL_SAGE := "spectral_sage"
const ARCHETYPE_SCHOLAR_MYSTIC := "scholar_mystic"
const ARCHETYPE_IMPERIAL_SOVEREIGN := "imperial_sovereign"
const ARCHETYPE_MARTIAL_VANGUARD := "martial_vanguard"
const ARCHETYPE_CORSAIR_TRICKSTER := "corsair_trickster"
const ARCHETYPE_SYNDICATE_FIXER := "syndicate_fixer"

const ALL_ARCHETYPES := [
	ARCHETYPE_SPECTRAL_SAGE,
	ARCHETYPE_SCHOLAR_MYSTIC,
	ARCHETYPE_IMPERIAL_SOVEREIGN,
	ARCHETYPE_MARTIAL_VANGUARD,
	ARCHETYPE_CORSAIR_TRICKSTER,
	ARCHETYPE_SYNDICATE_FIXER,
]

## Authoritative mapping of all 29 LIALO character IDs to their personality archetype.
const CHARACTER_ARCHETYPES := {
	# Core mentor & Act VI eternal scribe
	"theodoric": ARCHETYPE_SPECTRAL_SAGE,
	"exp_unnamed_scribe": ARCHETYPE_SPECTRAL_SAGE,

	# Era 0: Prehistoric Ukraine
	"prv_steppe_scout": ARCHETYPE_MARTIAL_VANGUARD,
	"prv_young_spear_bearer": ARCHETYPE_CORSAIR_TRICKSTER,
	"prv_elder_bone_carver": ARCHETYPE_SCHOLAR_MYSTIC,

	# Era I: Ancient Egypt
	"antika_khaemwaset": ARCHETYPE_SCHOLAR_MYSTIC,
	"antika_amenhotep": ARCHETYPE_SCHOLAR_MYSTIC,
	"antika_hypatia": ARCHETYPE_SCHOLAR_MYSTIC,
	"antika_ramesses": ARCHETYPE_IMPERIAL_SOVEREIGN,
	"exp_ptolemos": ARCHETYPE_SCHOLAR_MYSTIC,

	# Era II: Roman Empire
	"rim_flavius": ARCHETYPE_IMPERIAL_SOVEREIGN,
	"rim_crixus": ARCHETYPE_MARTIAL_VANGUARD,
	"rim_cassius": ARCHETYPE_IMPERIAL_SOVEREIGN,
	"rim_caesar": ARCHETYPE_IMPERIAL_SOVEREIGN,
	"exp_vexillus": ARCHETYPE_IMPERIAL_SOVEREIGN,

	# Era: Vikings (North Sea & Fjords)
	"vikings_bjorn": ARCHETYPE_MARTIAL_VANGUARD,
	"vikings_skald_erik": ARCHETYPE_CORSAIR_TRICKSTER,
	"vikings_ulf_berserker": ARCHETYPE_MARTIAL_VANGUARD,
	"vikings_astrid_jarl": ARCHETYPE_IMPERIAL_SOVEREIGN,

	# Era III: Medieval Bohemia
	"stredovek_bohus": ARCHETYPE_MARTIAL_VANGUARD,
	"stredovek_enrico": ARCHETYPE_SCHOLAR_MYSTIC,
	"stredovek_jindrich": ARCHETYPE_MARTIAL_VANGUARD,
	"stredovek_karel": ARCHETYPE_IMPERIAL_SOVEREIGN,
	"exp_zdislava": ARCHETYPE_SCHOLAR_MYSTIC,
	"exp_vaelen": ARCHETYPE_SCHOLAR_MYSTIC,
	"exp_barnabas": ARCHETYPE_CORSAIR_TRICKSTER,

	# Era IV: Age of Exploration / Piracy
	"objavy_calico": ARCHETYPE_CORSAIR_TRICKSTER,
	"objavy_bartholomew": ARCHETYPE_CORSAIR_TRICKSTER,
	"objavy_norrington": ARCHETYPE_IMPERIAL_SOVEREIGN,
	"objavy_anne_bonny": ARCHETYPE_CORSAIR_TRICKSTER,
	"exp_barnacle_bob": ARCHETYPE_CORSAIR_TRICKSTER,

	# Era V: 1929 Chicago Prohibition
	"prohibicia_nitti": ARCHETYPE_SYNDICATE_FIXER,
	"prohibicia_guzik": ARCHETYPE_SYNDICATE_FIXER,
	"prohibicia_warden": ARCHETYPE_MARTIAL_VANGUARD,
	"prohibicia_capone": ARCHETYPE_SYNDICATE_FIXER,
	"exp_tommy_twohats": ARCHETYPE_SYNDICATE_FIXER,

	# Upcoming Chapter 1 Campaign Champions
	"inca_yupanqui": ARCHETYPE_IMPERIAL_SOVEREIGN,
	"samurai_kageyama": ARCHETYPE_MARTIAL_VANGUARD,
	"pacific_tama": ARCHETYPE_CORSAIR_TRICKSTER,
	"england_engineer": ARCHETYPE_SCHOLAR_MYSTIC,
	"japan_1945_keeper": ARCHETYPE_SPECTRAL_SAGE,
	"usa_2027_horologist": ARCHETYPE_SCHOLAR_MYSTIC,
}

## Multiplayer champions (separate table: the 29-entry cast above stays authoritative).
const MP_CHARACTER_ARCHETYPES := {
	"char_guillotine": ARCHETYPE_MARTIAL_VANGUARD,
	"char_monarch": ARCHETYPE_IMPERIAL_SOVEREIGN,
	"char_jester": ARCHETYPE_CORSAIR_TRICKSTER,
	"char_mistblade": ARCHETYPE_SCHOLAR_MYSTIC,
}

const ARCHETYPE_PARAMS := {
	ARCHETYPE_SPECTRAL_SAGE: {
		"breath_hz": 1.06,
		"breath_amp": 0.011,
		"nervous_hz_mult": 1.45,
		"base_head_pitch": 4.6,
		"gaze_yaw_amp": 6.2,
		"gaze_yaw_hz": 0.62,
		"head_roll_amp": 2.8,
		"neck_yaw_amp": 3.6,
		"neck_pitch_amp": 2.4,
		"neck_hz": 0.44,
		"neck_phase": 0.7,
		"shoulder_l_hz": 0.56,
		"shoulder_r_hz": 0.49,
		"shoulder_phase_l": 1.1,
		"shoulder_phase_r": 2.9,
		"shoulder_roll_amp": 3.2,
		"arm_l_hz": 0.72,
		"arm_r_hz": 0.64,
		"arm_phase_l": 0.4,
		"arm_phase_r": 2.1,
		"arm_gesture_amp": 1.42,
		"torso_twist_amp": 3.1,
		"torso_twist_hz": 0.31,
		"torso_phase": 0.2,
		"root_sway_amp": 0.48,
		"root_sway_hz": 0.52,
		"blink_period": 5.1,
		"double_blink": false,
		"quirk_period": 6.8,
		"quirk_head_roll": 3.2,
		"quirk_prop_lift": 0.014,
		"quirk_prop_roll": -3.5,
		"think_pitch": 5.5,
		"think_roll": 2.4,
		"attack_pitch_3d": -28.0,
		"attack_prop_z_25d": 0.065,
		"attack_prop_roll_25d": -6.5,
		"hit_pitch": -16.5,
		"hit_roll": -4.0,
		"victory_pitch": -6.0,
		"victory_lift": 0.025,
		"defeat_pitch": 13.0,
		"shader_sway_mult": 1.12,
	},
	ARCHETYPE_SCHOLAR_MYSTIC: {
		"breath_hz": 1.22,
		"breath_amp": 0.009,
		"nervous_hz_mult": 1.65,
		"base_head_pitch": 3.8,
		"gaze_yaw_amp": 6.8,
		"gaze_yaw_hz": 0.78,
		"head_roll_amp": 3.0,
		"neck_yaw_amp": 4.2,
		"neck_pitch_amp": 2.8,
		"neck_hz": 0.52,
		"neck_phase": 1.4,
		"shoulder_l_hz": 0.64,
		"shoulder_r_hz": 0.55,
		"shoulder_phase_l": 0.8,
		"shoulder_phase_r": 3.6,
		"shoulder_roll_amp": 2.5,
		"arm_l_hz": 0.79,
		"arm_r_hz": 0.68,
		"arm_phase_l": 1.7,
		"arm_phase_r": 4.2,
		"arm_gesture_amp": 1.20,
		"torso_twist_amp": 2.4,
		"torso_twist_hz": 0.37,
		"torso_phase": 1.9,
		"root_sway_amp": 0.44,
		"root_sway_hz": 0.64,
		"blink_period": 4.3,
		"double_blink": true,
		"quirk_period": 6.2,
		"quirk_head_roll": 4.8,
		"quirk_prop_lift": 0.016,
		"quirk_prop_roll": 4.2,
		"think_pitch": 6.8,
		"think_roll": -3.6,
		"attack_pitch_3d": -30.0,
		"attack_prop_z_25d": 0.072,
		"attack_prop_roll_25d": -7.5,
		"hit_pitch": -18.0,
		"hit_roll": 5.2,
		"victory_pitch": -5.0,
		"victory_lift": 0.018,
		"defeat_pitch": 14.5,
		"shader_sway_mult": 0.95,
	},
	ARCHETYPE_IMPERIAL_SOVEREIGN: {
		"breath_hz": 1.08,
		"breath_amp": 0.0085,
		"nervous_hz_mult": 1.50,
		"base_head_pitch": -2.2,
		"gaze_yaw_amp": 3.6,
		"gaze_yaw_hz": 0.54,
		"head_roll_amp": 0.9,
		"neck_yaw_amp": 1.8,
		"neck_pitch_amp": 1.2,
		"neck_hz": 0.33,
		"neck_phase": 2.2,
		"shoulder_l_hz": 0.43,
		"shoulder_r_hz": 0.39,
		"shoulder_phase_l": 0.5,
		"shoulder_phase_r": 2.4,
		"shoulder_roll_amp": 1.6,
		"arm_l_hz": 0.51,
		"arm_r_hz": 0.46,
		"arm_phase_l": 2.8,
		"arm_phase_r": 0.9,
		"arm_gesture_amp": 0.85,
		"torso_twist_amp": 1.7,
		"torso_twist_hz": 0.27,
		"torso_phase": 0.6,
		"root_sway_amp": 0.32,
		"root_sway_hz": 0.44,
		"blink_period": 5.4,
		"double_blink": false,
		"quirk_period": 7.4,
		"quirk_head_roll": -2.0,
		"quirk_prop_lift": 0.012,
		"quirk_prop_roll": -3.2,
		"think_pitch": -3.8,
		"think_roll": 1.5,
		"attack_pitch_3d": -36.0,
		"attack_prop_z_25d": 0.082,
		"attack_prop_roll_25d": -9.0,
		"hit_pitch": -14.0,
		"hit_roll": -3.0,
		"victory_pitch": -9.5,
		"victory_lift": 0.026,
		"defeat_pitch": 11.5,
		"shader_sway_mult": 0.82,
	},
	ARCHETYPE_MARTIAL_VANGUARD: {
		"breath_hz": 1.48,
		"breath_amp": 0.0125,
		"nervous_hz_mult": 1.60,
		"base_head_pitch": 5.2,
		"gaze_yaw_amp": 4.4,
		"gaze_yaw_hz": 0.88,
		"head_roll_amp": 1.3,
		"neck_yaw_amp": 2.6,
		"neck_pitch_amp": 1.9,
		"neck_hz": 0.61,
		"neck_phase": 0.9,
		"shoulder_l_hz": 0.78,
		"shoulder_r_hz": 0.69,
		"shoulder_phase_l": 1.9,
		"shoulder_phase_r": 4.5,
		"shoulder_roll_amp": 3.4,
		"arm_l_hz": 0.91,
		"arm_r_hz": 0.83,
		"arm_phase_l": 0.6,
		"arm_phase_r": 3.1,
		"arm_gesture_amp": 1.35,
		"torso_twist_amp": 3.0,
		"torso_twist_hz": 0.44,
		"torso_phase": 1.2,
		"root_sway_amp": 0.58,
		"root_sway_hz": 0.82,
		"blink_period": 3.7,
		"double_blink": false,
		"quirk_period": 4.9,
		"quirk_head_roll": 2.4,
		"quirk_prop_lift": 0.018,
		"quirk_prop_roll": 5.4,
		"think_pitch": 7.2,
		"think_roll": 1.8,
		"attack_pitch_3d": -42.0,
		"attack_prop_z_25d": 0.095,
		"attack_prop_roll_25d": -11.5,
		"hit_pitch": -12.5,
		"hit_roll": 3.8,
		"victory_pitch": -7.5,
		"victory_lift": 0.024,
		"defeat_pitch": 15.0,
		"shader_sway_mult": 1.05,
	},
	ARCHETYPE_CORSAIR_TRICKSTER: {
		"breath_hz": 1.40,
		"breath_amp": 0.013,
		"nervous_hz_mult": 1.72,
		"base_head_pitch": 2.4,
		"gaze_yaw_amp": 6.4,
		"gaze_yaw_hz": 0.95,
		"head_roll_amp": 3.2,
		"neck_yaw_amp": 3.8,
		"neck_pitch_amp": 2.2,
		"neck_hz": 0.71,
		"neck_phase": 2.6,
		"shoulder_l_hz": 0.86,
		"shoulder_r_hz": 0.74,
		"shoulder_phase_l": 0.3,
		"shoulder_phase_r": 2.8,
		"shoulder_roll_amp": 3.8,
		"arm_l_hz": 1.04,
		"arm_r_hz": 0.89,
		"arm_phase_l": 2.2,
		"arm_phase_r": 4.8,
		"arm_gesture_amp": 1.45,
		"torso_twist_amp": 3.6,
		"torso_twist_hz": 0.49,
		"torso_phase": 2.5,
		"root_sway_amp": 0.72,
		"root_sway_hz": 0.83,
		"blink_period": 3.5,
		"double_blink": true,
		"quirk_period": 5.1,
		"quirk_head_roll": -5.6,
		"quirk_prop_lift": 0.022,
		"quirk_prop_roll": 7.5,
		"think_pitch": 3.4,
		"think_roll": 4.8,
		"attack_pitch_3d": -38.0,
		"attack_prop_z_25d": 0.088,
		"attack_prop_roll_25d": 10.5,
		"hit_pitch": -20.5,
		"hit_roll": -7.0,
		"victory_pitch": -8.0,
		"victory_lift": 0.030,
		"defeat_pitch": 16.0,
		"shader_sway_mult": 1.24,
	},
	ARCHETYPE_SYNDICATE_FIXER: {
		"breath_hz": 1.16,
		"breath_amp": 0.009,
		"nervous_hz_mult": 1.58,
		"base_head_pitch": 3.2,
		"gaze_yaw_amp": 5.6,
		"gaze_yaw_hz": 0.68,
		"head_roll_amp": 1.5,
		"neck_yaw_amp": 2.8,
		"neck_pitch_amp": 1.5,
		"neck_hz": 0.46,
		"neck_phase": 1.8,
		"shoulder_l_hz": 0.57,
		"shoulder_r_hz": 0.49,
		"shoulder_phase_l": 2.1,
		"shoulder_phase_r": 4.9,
		"shoulder_roll_amp": 2.4,
		"arm_l_hz": 0.69,
		"arm_r_hz": 0.58,
		"arm_phase_l": 1.3,
		"arm_phase_r": 3.7,
		"arm_gesture_amp": 1.10,
		"torso_twist_amp": 2.2,
		"torso_twist_hz": 0.34,
		"torso_phase": 3.0,
		"root_sway_amp": 0.38,
		"root_sway_hz": 0.62,
		"blink_period": 4.6,
		"double_blink": true,
		"quirk_period": 5.7,
		"quirk_head_roll": -3.4,
		"quirk_prop_lift": 0.013,
		"quirk_prop_roll": -4.6,
		"think_pitch": 4.8,
		"think_roll": -2.6,
		"attack_pitch_3d": -32.0,
		"attack_prop_z_25d": 0.078,
		"attack_prop_roll_25d": -8.2,
		"hit_pitch": -15.5,
		"hit_roll": 4.4,
		"victory_pitch": -6.5,
		"victory_lift": 0.020,
		"defeat_pitch": 13.5,
		"shader_sway_mult": 0.88,
	},
}


static func get_archetype(char_id: String) -> String:
	var key := char_id.strip_edges().to_lower()
	if CHARACTER_ARCHETYPES.has(key):
		return str(CHARACTER_ARCHETYPES[key])
	if MP_CHARACTER_ARCHETYPES.has(key):
		return str(MP_CHARACTER_ARCHETYPES[key])
	if key.begins_with("antika_"):
		return ARCHETYPE_SCHOLAR_MYSTIC
	if key.begins_with("rim_"):
		return ARCHETYPE_IMPERIAL_SOVEREIGN
	if key.begins_with("stredovek_"):
		return ARCHETYPE_MARTIAL_VANGUARD
	if key.begins_with("objavy_"):
		return ARCHETYPE_CORSAIR_TRICKSTER
	if key.begins_with("prohibicia_"):
		return ARCHETYPE_SYNDICATE_FIXER
	return ARCHETYPE_SPECTRAL_SAGE


static func get_profile(char_id: String) -> Dictionary:
	var arch := get_archetype(char_id)
	return ARCHETYPE_PARAMS.get(arch, ARCHETYPE_PARAMS[ARCHETYPE_SPECTRAL_SAGE])


static func get_phase_offset(char_id: String) -> float:
	var h: int = abs(char_id.to_lower().hash())
	return float(h % 628) * 0.01


## Per-archetype ambient gesture weights (consumed by CharacterGazeAmbient; no consecutive repeats).
const ARCHETYPE_GESTURE_WEIGHTS := {
	ARCHETYPE_SPECTRAL_SAGE: {
		"glance_player": 1.6, "inspect_hand": 1.2, "inspect_table": 1.4,
		"weight_shift": 0.8, "adjust_prop": 1.3, "chin_think": 1.1, "knuckle_roll": 0.2,
	},
	ARCHETYPE_SCHOLAR_MYSTIC: {
		"glance_player": 1.0, "inspect_hand": 1.9, "inspect_table": 1.5,
		"weight_shift": 0.7, "adjust_prop": 1.4, "chin_think": 1.8, "knuckle_roll": 0.3,
	},
	ARCHETYPE_IMPERIAL_SOVEREIGN: {
		"glance_player": 1.8, "inspect_hand": 1.0, "inspect_table": 1.2,
		"weight_shift": 0.6, "adjust_prop": 1.0, "chin_think": 0.9, "knuckle_roll": 0.3,
	},
	ARCHETYPE_MARTIAL_VANGUARD: {
		"glance_player": 1.4, "inspect_hand": 0.9, "inspect_table": 1.0,
		"weight_shift": 1.9, "adjust_prop": 1.2, "chin_think": 0.5, "knuckle_roll": 1.6,
	},
	ARCHETYPE_CORSAIR_TRICKSTER: {
		"glance_player": 1.6, "inspect_hand": 1.3, "inspect_table": 1.4,
		"weight_shift": 1.6, "adjust_prop": 1.3, "chin_think": 0.7, "knuckle_roll": 1.5,
	},
	ARCHETYPE_SYNDICATE_FIXER: {
		"glance_player": 1.7, "inspect_hand": 1.2, "inspect_table": 1.3,
		"weight_shift": 0.9, "adjust_prop": 1.7, "chin_think": 1.3, "knuckle_roll": 0.9,
	},
}

## Expressive personality traits layered by CharacterPresenter (distinct feel per archetype).
const ARCHETYPE_TRAITS := {
	ARCHETYPE_SPECTRAL_SAGE: {
		"think_hand_to_chin": 0.55, "king_flourish_amp": 1.15, "shock_recoil_amp": 0.78,
		"brow_expressiveness": 0.75, "shoulder_shift_amp": 0.68,
	},
	ARCHETYPE_SCHOLAR_MYSTIC: {
		"think_hand_to_chin": 1.00, "king_flourish_amp": 1.05, "shock_recoil_amp": 0.95,
		"brow_expressiveness": 1.12, "shoulder_shift_amp": 0.80,
	},
	ARCHETYPE_IMPERIAL_SOVEREIGN: {
		"think_hand_to_chin": 0.40, "king_flourish_amp": 1.35, "shock_recoil_amp": 0.62,
		"brow_expressiveness": 0.90, "shoulder_shift_amp": 0.58,
	},
	ARCHETYPE_MARTIAL_VANGUARD: {
		"think_hand_to_chin": 0.25, "king_flourish_amp": 1.25, "shock_recoil_amp": 0.90,
		"brow_expressiveness": 1.05, "shoulder_shift_amp": 1.22,
	},
	ARCHETYPE_CORSAIR_TRICKSTER: {
		"think_hand_to_chin": 0.65, "king_flourish_amp": 1.28, "shock_recoil_amp": 1.18,
		"brow_expressiveness": 1.20, "shoulder_shift_amp": 1.28,
	},
	ARCHETYPE_SYNDICATE_FIXER: {
		"think_hand_to_chin": 0.72, "king_flourish_amp": 1.10, "shock_recoil_amp": 0.70,
		"brow_expressiveness": 0.85, "shoulder_shift_amp": 0.72,
	},
}


static func get_gesture_weights(char_id: String) -> Dictionary:
	var arch := get_archetype(char_id)
	return ARCHETYPE_GESTURE_WEIGHTS.get(arch, ARCHETYPE_GESTURE_WEIGHTS[ARCHETYPE_SPECTRAL_SAGE])


static func get_archetype_traits(char_id: String) -> Dictionary:
	var arch := get_archetype(char_id)
	return ARCHETYPE_TRAITS.get(arch, ARCHETYPE_TRAITS[ARCHETYPE_SPECTRAL_SAGE])


## Evaluates deterministic frame-independent target transforms for both 2.5D multi-layer cutouts
## and True-3D sculpted rigs across idle, nervous, thinking, attack, hit, parry, victory and defeat.
static func evaluate_pose(
	char_id: String,
	t: float,
	is_25d: bool,
	state: Dictionary = {},
	reduced_motion: bool = false
) -> Dictionary:
	var out := {}
	evaluate_pose_into(
		out,
		get_archetype(char_id),
		get_profile(char_id),
		get_phase_offset(char_id),
		t,
		is_25d,
		bool(state.get("is_nervous", false)),
		bool(state.get("is_thinking", false)),
		float(state.get("play_anim_t", 0.0)),
		float(state.get("recoil_t", 0.0)),
		str(state.get("outcome", "")),
		bool(state.get("holds_lantern", false)),
		float(state.get("parry_t", 0.0)),
		reduced_motion
	)
	return out


## Allocation-free form for per-frame callers: fills a reused dictionary from values the
## caller resolved once (archetype, params, phase). `outcome`: "", "rival_victory", "rival_defeat".
static func evaluate_pose_into(
	out: Dictionary,
	arch: String,
	p: Dictionary,
	ph: float,
	t: float,
	is_25d: bool,
	is_nervous: bool,
	is_thinking: bool,
	play_anim_t: float,
	recoil_time: float,
	outcome: String,
	holds_lantern: bool,
	parry_t: float,
	reduced_motion: bool
) -> void:
	var tp := t + ph
	var play_t := clampf(play_anim_t, 0.0, 1.0)
	var recoil_t := clampf(recoil_time, 0.0, 1.2)

	var osc_scale := 0.0 if reduced_motion else 1.0
	var react_scale := 0.28 if reduced_motion else 1.0

	var b_hz := float(p["breath_hz"]) * (float(p["nervous_hz_mult"]) if is_nervous else 1.0)
	var b_amp := float(p["breath_amp"]) * (1.35 if is_nervous else 1.0) * osc_scale
	var breath_wave := sin(tp * b_hz * TAU * 0.5)

	# Periodic signature archetype quirk pulse (smooth bell window ~1.1s inside quirk_period)
	var q_period := maxf(2.5, float(p["quirk_period"]))
	var q_phase := fmod(maxf(0.0, tp), q_period)
	var quirk_env := 0.0
	if not reduced_motion and recoil_t <= 0.05 and play_t <= 0.05 and parry_t <= 0.05 and outcome == "":
		if q_phase < 1.1:
			quirk_env = sin((q_phase / 1.1) * PI)

	# Attack & Hit impulses
	var attack_arc := sin(play_t * PI) * react_scale
	var hit_u := clampf(recoil_t / 0.82, 0.0, 1.0) * react_scale
	var hit_tremor := (sin(tp * 36.0) * 3.8 * hit_u) if not reduced_motion else 0.0
	# Parry guard: weapon/prop raised across the body, chin tucked, weight back
	var guard := clampf(parry_t, 0.0, 1.0) * react_scale

	# Outcome poses (rival triumph vs rival defeat)
	var outcome_pitch := 0.0
	var outcome_lift := 0.0
	var outcome_roll := 0.0
	if outcome == "rival_victory":
		outcome_pitch = float(p["victory_pitch"]) * (0.45 if reduced_motion else 1.0)
		outcome_lift = float(p["victory_lift"]) * (0.35 if reduced_motion else 1.0)
	elif outcome == "rival_defeat":
		outcome_pitch = float(p["defeat_pitch"]) * (0.45 if reduced_motion else 1.0)
		outcome_lift = -0.022 * (0.35 if reduced_motion else 1.0)
		outcome_roll = 3.5 * (0.35 if reduced_motion else 1.0)

	# Thinking anticipation (when rival is contemplating next card)
	var think_pitch := (float(p["think_pitch"]) * (0.35 if reduced_motion else 1.0)) if (is_thinking and outcome == "") else 0.0
	var think_roll := (float(p["think_roll"]) * (0.35 if reduced_motion else 1.0)) if (is_thinking and outcome == "") else 0.0

	var torso_sy := 1.0 + breath_wave * b_amp + attack_arc * 0.018 * (0.0 if reduced_motion else 1.0)

	# Blinking curve (supports natural single & double blinks; closes eyes partially on hit/defeat)
	var blink_per := maxf(2.2, float(p["blink_period"]))
	var b_ph := fmod(maxf(0.0, tp), blink_per)
	var eye_sy := 1.0
	if not reduced_motion:
		if b_ph > blink_per - 0.16:
			var u1 := (b_ph - (blink_per - 0.16)) / 0.16
			eye_sy = maxf(0.12, absf(1.0 - u1 * 2.0))
		elif bool(p["double_blink"]) and (is_thinking or is_nervous) and b_ph > blink_per - 0.42 and b_ph < blink_per - 0.24:
			var u2 := (b_ph - (blink_per - 0.42)) / 0.18
			eye_sy = maxf(0.16, absf(1.0 - u2 * 2.0))
	if hit_u > 0.12:
		eye_sy = minf(eye_sy, 0.34)
	elif outcome == "rival_defeat":
		eye_sy = minf(eye_sy, 0.28)

	var head_rot := Vector3.ZERO
	var head_pos_off := Vector3.ZERO
	var neck_rot := Vector3.ZERO
	var shoulder_l_rot := Vector3.ZERO
	var shoulder_r_rot := Vector3.ZERO
	var torso_rot := Vector3.ZERO
	var torso_pos_off := Vector3.ZERO
	var arm_l_rot := Vector3.ZERO
	var arm_r_rot := Vector3.ZERO
	var arm_r_pos_off := Vector3.ZERO

	# Archetype-specific decoupled frequencies & phase offsets (non-collinear ratios)
	var neck_hz := float(p.get("neck_hz", 0.45)) * (1.25 if is_nervous else 1.0)
	var neck_ph := float(p.get("neck_phase", 0.8))
	var sh_l_hz := float(p.get("shoulder_l_hz", 0.55)) * (1.30 if is_nervous else 1.0)
	var sh_r_hz := float(p.get("shoulder_r_hz", 0.48)) * (1.28 if is_nervous else 1.0)
	var sh_ph_l := float(p.get("shoulder_phase_l", 1.1))
	var sh_ph_r := float(p.get("shoulder_phase_r", 3.2))
	var sh_amp := float(p.get("shoulder_roll_amp", 2.2)) * (1.35 if is_nervous else 1.0)
	var arm_l_hz := float(p.get("arm_l_hz", 0.67)) * (1.25 if is_nervous else 1.0)
	var arm_r_hz := float(p.get("arm_r_hz", 0.59)) * (1.25 if is_nervous else 1.0)
	var arm_ph_l := float(p.get("arm_phase_l", 0.4))
	var arm_ph_r := float(p.get("arm_phase_r", 2.1))
	var arm_g_amp := float(p.get("arm_gesture_amp", 1.0))
	var tw_amp := float(p.get("torso_twist_amp", 2.2)) * (1.25 if is_nervous else 1.0)
	var tw_hz := float(p.get("torso_twist_hz", 0.33))
	var tw_ph := float(p.get("torso_phase", 0.5))

	if is_25d:
		# 2.5D Multi-Layer Puppet: keep HeadLayer25D and PropLayer25D strictly planar-registered
		# (zero X/Y twist that warps flat cutout quads out of alignment with L1_torso!)
		var head_roll_25d := (
			sin(tp * float(p["gaze_yaw_hz"])) * float(p["head_roll_amp"]) * osc_scale
			+ quirk_env * float(p["quirk_head_roll"])
			+ think_roll * 0.65
			+ hit_u * float(p["hit_roll"])
			+ outcome_roll
			- guard * 3.0
		)
		head_rot = Vector3(
			clampf((think_pitch * 0.18 + hit_u * float(p["hit_pitch"]) * 0.20 + outcome_pitch * 0.22), -5.0, 5.0),
			0.0,
			clampf(head_roll_25d, -8.5, 8.5)
		)
		head_pos_off = Vector3(
			sin(tp * float(p["gaze_yaw_hz"])) * 0.006 * osc_scale,
			breath_wave * 0.005 * osc_scale + outcome_lift * 0.45,
			(0.010 if is_thinking else 0.0) * react_scale
		)

		var prop_roll_25d := (
			cos(tp * b_hz * 1.15) * 1.6 * osc_scale
			+ quirk_env * float(p["quirk_prop_roll"])
			+ attack_arc * float(p["attack_prop_roll_25d"])
			+ hit_u * float(p["hit_roll"]) * 0.7
			+ guard * 10.0
		)
		arm_r_rot = Vector3(0.0, 0.0, clampf(prop_roll_25d, -14.0, 14.0))
		arm_r_pos_off = Vector3(
			attack_arc * -0.018 - guard * 0.030,
			quirk_env * float(p["quirk_prop_lift"]) + attack_arc * 0.020 + outcome_lift * 0.5 + guard * 0.045,
			attack_arc * float(p["attack_prop_z_25d"]) + guard * 0.030
		)
		arm_l_rot = Vector3(0.0, 0.0, sin(tp * b_hz) * -1.4 * osc_scale)
		# Minimal planar-safe torso/shoulder metadata for 2.5D snapshot consumers
		torso_pos_off = Vector3(0.0, breath_wave * 0.004 * osc_scale, 0.0)
	else:
		# True-3D Sculpted GLB Rig: fully decoupled chest, neck, head, L/R shoulders & L/R arms.
		# Layer primary + non-harmonic secondary waves so motion never locks into metronomic sine rocking.
		var chest_breath_pitch := (breath_wave * 1.45 + sin(tp * tw_hz * 0.618 + tw_ph) * 0.65) * osc_scale
		var chest_twist_yaw := (sin(tp * tw_hz + tw_ph) * tw_amp + cos(tp * tw_hz * 1.414 + tw_ph * 0.7) * (tw_amp * 0.35)) * osc_scale
		var chest_counter_roll := (sin(tp * sh_l_hz * 0.52 + sh_ph_r) * (tw_amp * 0.42)) * osc_scale
		torso_rot = Vector3(
			chest_breath_pitch + think_pitch * 0.30 + hit_u * float(p["hit_pitch"]) * 0.28 + outcome_pitch * 0.35 - guard * 2.5,
			chest_twist_yaw + attack_arc * 4.5,
			chest_counter_roll + hit_u * float(p["hit_roll"]) * 0.22 + outcome_roll * 0.25
		)
		torso_pos_off = Vector3(
			sin(tp * tw_hz * 0.85 + sh_ph_l) * 0.012 * osc_scale,
			maxf(-0.006, breath_wave * 0.014) * osc_scale + outcome_lift * 0.35,
			0.0
		)

		# Decoupled neck articulation (leads/lags head gaze with distinct frequency)
		var neck_yaw_amp := float(p.get("neck_yaw_amp", 2.4))
		var neck_pitch_amp := float(p.get("neck_pitch_amp", 1.6))
		neck_rot = Vector3(
			(sin(tp * neck_hz + neck_ph) * neck_pitch_amp - chest_breath_pitch * 0.35) * osc_scale + think_pitch * 0.32 + hit_u * float(p["hit_pitch"]) * 0.30,
			(sin(tp * neck_hz * 1.13 + neck_ph * 1.4) * neck_yaw_amp + cos(tp * float(p["gaze_yaw_hz"]) * 0.618 + neck_ph) * (neck_yaw_amp * 0.4)) * osc_scale,
			(sin(tp * neck_hz * 0.77 + neck_ph + 1.1) * float(p["head_roll_amp"]) * 0.55) * osc_scale + think_roll * 0.30
		)

		# Decoupled head gaze tracking (distinct harmonic from neck & torso)
		var target_rx := (
			float(p["base_head_pitch"])
			+ (sin(tp * (neck_hz * 1.73) + neck_ph + 0.9) * 1.9 + cos(tp * 0.37 + ph * 1.3) * 0.9) * osc_scale
			+ think_pitch * 0.72
			+ (3.5 if is_nervous else 0.0) * react_scale
			+ hit_u * float(p["hit_pitch"]) * 0.74
			+ outcome_pitch * 0.75
			+ guard * 7.0
		)
		var target_ry := (
			sin(tp * float(p["gaze_yaw_hz"]) + neck_ph * 0.3) * float(p["gaze_yaw_amp"])
			+ sin(tp * float(p["gaze_yaw_hz"]) * 0.41 + ph * 1.7) * (float(p["gaze_yaw_amp"]) * 0.32)
		) * osc_scale
		var target_rz := (
			(sin(tp * (neck_hz * 1.29) + sh_ph_r * 0.5) * float(p["head_roll_amp"]) + cos(tp * 0.29 + ph) * 0.7) * osc_scale
			+ quirk_env * float(p["quirk_head_roll"])
			+ think_roll * 0.72
			+ hit_u * float(p["hit_roll"]) * 0.75
			+ outcome_roll * 0.75
		)
		head_rot = Vector3(target_rx, target_ry, target_rz)

		# Asynchronous Left & Right shoulder roll/settle (never collinear)
		var sh_l_roll := (sin(tp * sh_l_hz + sh_ph_l) * sh_amp + cos(tp * sh_l_hz * 1.618 + sh_ph_l * 0.4) * (sh_amp * 0.35)) * osc_scale
		var sh_r_roll := (sin(tp * sh_r_hz + sh_ph_r) * sh_amp + sin(tp * sh_r_hz * 1.414 + sh_ph_r * 0.6) * (sh_amp * 0.35)) * osc_scale
		var sh_l_pitch := (cos(tp * sh_l_hz * 0.83 + sh_ph_l + 0.5) * (sh_amp * 0.75) - breath_wave * 0.9) * osc_scale
		var sh_r_pitch := (cos(tp * sh_r_hz * 0.91 + sh_ph_r + 1.2) * (sh_amp * 0.75) - breath_wave * 0.9) * osc_scale
		shoulder_l_rot = Vector3(
			sh_l_pitch + (2.5 if is_thinking else 0.0) * react_scale - guard * 5.0 + hit_u * 4.5,
			sin(tp * sh_l_hz * 0.61 + sh_ph_r) * (sh_amp * 0.45) * osc_scale,
			-absf(sh_l_roll) * 0.55 + sh_l_roll * 0.45 - guard * 4.0
		)
		shoulder_r_rot = Vector3(
			sh_r_pitch - attack_arc * 6.5 - guard * 6.0 + hit_u * 5.0,
			-sin(tp * sh_r_hz * 0.67 + sh_ph_l) * (sh_amp * 0.45) * osc_scale,
			absf(sh_r_roll) * 0.55 - sh_r_roll * 0.45 + attack_arc * 4.5 + guard * 5.0
		)

		# Independent arm/hand gesture phases per archetype
		var arm_l_wave := (sin(tp * arm_l_hz + arm_ph_l) * 3.2 + sin(tp * arm_l_hz * 1.53 + arm_ph_l * 1.7) * 1.4) * arm_g_amp * osc_scale
		var arm_r_wave := (cos(tp * arm_r_hz + arm_ph_r) * 3.0 + sin(tp * arm_r_hz * 1.37 + arm_ph_r * 0.9) * 1.3) * arm_g_amp * osc_scale
		arm_l_rot = Vector3(
			10.0 + arm_l_wave + (6.0 if is_thinking else 0.0) * react_scale - guard * 18.0,
			8.0 + sin(tp * arm_l_hz * 0.72 + arm_ph_r) * 2.8 * arm_g_amp * osc_scale,
			-5.0 + cos(tp * arm_l_hz * 0.88 + arm_ph_l) * 2.2 * arm_g_amp * osc_scale - quirk_env * 4.0
		)
		if holds_lantern:
			arm_r_rot = Vector3(
				arm_r_wave * 0.75 - attack_arc * 14.0 + outcome_pitch * 0.4,
				sin(tp * arm_r_hz * 0.81 + arm_ph_r) * 3.6 * arm_g_amp * osc_scale,
				2.5 + cos(tp * arm_r_hz * 0.63 + arm_ph_l) * 2.0 * osc_scale + quirk_env * 3.0
			)
		else:
			arm_r_rot = Vector3(
				15.0 + attack_arc * float(p["attack_pitch_3d"]) + arm_r_wave,
				-10.0 + sin(tp * arm_r_hz * 0.74 + arm_ph_r) * 3.2 * arm_g_amp * osc_scale,
				8.0 + cos(tp * arm_r_hz * 0.92 + arm_ph_l) * 2.4 * arm_g_amp * osc_scale + quirk_env * float(p["quirk_prop_roll"])
			)
			arm_r_pos_off = Vector3(0.0, quirk_env * float(p["quirk_prop_lift"]) + outcome_lift, attack_arc * 0.17)
		arm_r_rot += Vector3(-24.0, -8.0, 16.0) * guard
		arm_r_pos_off.y += guard * 0.05

	# Root silhouette sway & lean offsets for BattleTable3D (subtle grounding; upper body carries articulation)
	var root_sway_amp := float(p["root_sway_amp"]) * (1.35 if is_nervous else 1.0) * osc_scale
	var root_sway_hz := float(p["root_sway_hz"]) * (1.40 if is_nervous else 1.0)
	var root_sway_z := (sin(tp * root_sway_hz + tw_ph) * root_sway_amp + cos(tp * root_sway_hz * 0.618 + ph) * (root_sway_amp * 0.35)) + hit_tremor
	var root_lean_z_off := (
		(0.10 if is_nervous else 0.0)
		+ (0.04 if is_thinking else 0.0)
		+ attack_arc * 0.06
		- hit_u * 0.17
		- guard * 0.05
	) * (0.35 if reduced_motion else 1.0)
	var root_pitch_off := (
		(6.5 if is_nervous else 0.0)
		+ (2.4 if is_thinking else 0.0)
		+ attack_arc * 4.2
		- hit_u * 15.0
		- guard * 4.2
		+ outcome_pitch * 0.45
	) * (0.35 if reduced_motion else 1.0)

	out["archetype"] = arch
	out["is_25d"] = is_25d
	out["torso_scale_y"] = torso_sy
	out["torso_rot_deg"] = torso_rot
	out["torso_pos_off"] = torso_pos_off
	out["neck_rot_deg"] = neck_rot
	out["head_rot_deg"] = head_rot
	out["head_pos_off"] = head_pos_off
	out["shoulder_l_rot_deg"] = shoulder_l_rot
	out["shoulder_r_rot_deg"] = shoulder_r_rot
	out["arm_l_rot_deg"] = arm_l_rot
	out["arm_r_rot_deg"] = arm_r_rot
	out["arm_r_pos_off"] = arm_r_pos_off
	out["eye_scale_y"] = eye_sy
	out["quirk_active"] = quirk_env > 0.15
	out["root_sway_z"] = root_sway_z
	out["root_lean_z_off"] = root_lean_z_off
	out["root_pitch_off"] = root_pitch_off
	out["shader_sway_mult"] = 0.0 if reduced_motion else float(p["shader_sway_mult"])
