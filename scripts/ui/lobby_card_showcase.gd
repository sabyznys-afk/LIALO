class_name LobbyCardShowcase
extends RefCounted
## Cohesive Lobby showcase card entrance & idle choreography helper (P5-32).
## Stateless timing/curve math extracted safely from DownpourRoot with zero
## circular preloads and strict Reduced Motion support.

const ENTRANCE_DELAY_SEC := 0.12
const ENTRANCE_DURATION_SEC := 0.48
const STAGGER_STEP_SEC := 0.045
const START_SCALE := 0.94
const START_Y_OFFSET := 14.0


static func compute_entrance_state(
	elapsed_sec: float,
	card_index: int = 0,
	reduced_motion: bool = false
) -> Dictionary:
	if reduced_motion:
		return {
			"alpha": 1.0,
			"scale": 1.0,
			"y_offset": 0.0,
			"settled": true,
		}
	var start_t := ENTRANCE_DELAY_SEC + float(maxi(card_index, 0)) * STAGGER_STEP_SEC
	var raw := clampf((elapsed_sec - start_t) / ENTRANCE_DURATION_SEC, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - raw, 3.0)
	return {
		"alpha": eased,
		"scale": lerpf(START_SCALE, 1.0, eased),
		"y_offset": lerpf(START_Y_OFFSET, 0.0, eased),
		"settled": raw >= 1.0,
	}


static func compute_idle_bob(time_sec: float, card_index: int = 0, amp_px: float = 3.5, reduced_motion: bool = false) -> Dictionary:
	if reduced_motion:
		return {"y_offset": 0.0, "rot_rad": 0.0}
	var ph := float(card_index) * 1.15
	return {
		"y_offset": sin(time_sec * 1.35 + ph) * amp_px,
		"rot_rad": sin(time_sec * 0.85 + ph * 0.7) * 0.012,
	}
