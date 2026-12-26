class_name BattleTutorialBridge
extends RefCounted
## Pure tutorial callout/hint routing helper extracted from BattleTable3D (P5-32).
## Zero circular dependency on BattleTable3D; operates on explicit target maps.

const TARGET_ALIASES := {
	"veto_standalone_panel": "card_guide_btn",
	"veto_hand_btn": "card_guide_btn",
	"log_toggle_btn": "card_guide_btn",
}


static func resolve_canonical_target_key(raw_key: String) -> String:
	return str(TARGET_ALIASES.get(raw_key, raw_key))


static func resolve_target_control(raw_key: String, target_map: Dictionary) -> Control:
	var canonical := resolve_canonical_target_key(raw_key)
	var candidate: Variant = target_map.get(canonical, target_map.get(raw_key, null))
	if candidate is Control and is_instance_valid(candidate):
		return candidate as Control
	return null


static func compute_mistake_feedback_tier(mistake_count: int) -> String:
	if mistake_count <= 0:
		return "none"
	if mistake_count == 1:
		return "nudge"
	if mistake_count == 2:
		return "hint"
	return "show_me"
