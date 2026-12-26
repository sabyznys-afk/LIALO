class_name CampaignEventDirector
extends RefCounted
## LIALO v0.4.2 — Automatic Contextual Tavern Event & Relationship Queue Director.
## Evaluates non-intrusive narrative triggers after victories, contract clears,
## faction reputation shifts, and wealth thresholds without interrupting live duels.

const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const CampaignExpansionData := preload("res://scripts/campaign/campaign_expansion_data.gd")

static func find_any_event(event_id: String) -> Dictionary:
	return CampaignExpansionData.get_event(event_id)

static func _queue_event(profile: Dictionary, event_id: String) -> bool:
	if event_id == "" or find_any_event(event_id).is_empty():
		return false
	var seen: Array = profile.get("campaign_events_seen", []) if profile.get("campaign_events_seen", []) is Array else []
	if event_id in seen:
		return false
	if not profile.has("pending_contextual_events") or not (profile["pending_contextual_events"] is Array):
		profile["pending_contextual_events"] = []
	var queue: Array = profile["pending_contextual_events"]
	if event_id in queue:
		return false
	queue.append(event_id)
	profile["pending_contextual_events"] = queue
	return true

static func _queue_event_for_era(profile: Dictionary, event_id: String, current_era_id: String) -> bool:
	var ev := find_any_event(event_id)
	if ev.is_empty():
		return false
	if current_era_id != "" and String(ev.get("era_id", "")) != current_era_id:
		return false
	return _queue_event(profile, event_id)

static func consume_pending_event(profile: Dictionary, event_id: String) -> void:
	if not profile.has("pending_contextual_events") or not (profile["pending_contextual_events"] is Array):
		return
	var queue: Array = profile["pending_contextual_events"]
	queue.erase(event_id)
	profile["pending_contextual_events"] = queue

static func peek_next_pending_event(profile: Dictionary, era_filter: String = "") -> Dictionary:
	var queue: Array = profile.get("pending_contextual_events", []) if profile.get("pending_contextual_events", []) is Array else []
	var seen: Array = profile.get("campaign_events_seen", []) if profile.get("campaign_events_seen", []) is Array else []
	if era_filter != "":
		for eid_v in queue:
			var eid := String(eid_v)
			if eid in seen:
				continue
			var ev := find_any_event(eid)
			if not ev.is_empty() and String(ev.get("era_id", "")) == era_filter:
				return ev
		return {}
	for eid_v in queue:
		var eid := String(eid_v)
		if eid in seen:
			continue
		var ev := find_any_event(eid)
		if not ev.is_empty():
			return ev
	return {}

static func evaluate_post_duel_triggers(profile: Dictionary, details: Dictionary, won: bool) -> Array[String]:
	var queued: Array[String] = []
	var e_id := String(details.get("era_id", ""))
	var st_idx := int(details.get("stage_idx", 0))
	var cid := String(details.get("contract_id", ""))

	# 1. Location / Milestone Victory Triggers (non-intrusive queue upon clearing Stage 0 or Stage 2)
	if won and cid == "":
		match "%s:%d" % [e_id, st_idx]:
			"antika:0":
				if _queue_event_for_era(profile, "EVT_ANTIKA_SPECTACLES", e_id): queued.append("EVT_ANTIKA_SPECTACLES")
			"antika:2":
				if _queue_event_for_era(profile, "EVT_ANTIKA_VAELEN", e_id): queued.append("EVT_ANTIKA_VAELEN")
			"rim:0":
				if _queue_event_for_era(profile, "EVT_RIM_ZONING", e_id): queued.append("EVT_RIM_ZONING")
			"rim:2":
				if _queue_event_for_era(profile, "EVT_RIM_SPIRKO_APRON", e_id): queued.append("EVT_RIM_SPIRKO_APRON")
			"stredovek:1":
				if _queue_event_for_era(profile, "EVT_STREDOVEK_SWAN_BARGE", e_id): queued.append("EVT_STREDOVEK_SWAN_BARGE")
			"stredovek:2":
				if _queue_event_for_era(profile, "EVT_STREDOVEK_THEODORIC_SKETCH", e_id): queued.append("EVT_STREDOVEK_THEODORIC_SKETCH")
			"objavy:0":
				if _queue_event_for_era(profile, "EVT_OBJAVY_SEAGULL_COURT", e_id): queued.append("EVT_OBJAVY_SEAGULL_COURT")
			"objavy:2":
				if _queue_event_for_era(profile, "EVT_OBJAVY_PEDDLER_INVOICE", e_id): queued.append("EVT_OBJAVY_PEDDLER_INVOICE")
			"prohibicia:0":
				if _queue_event_for_era(profile, "EVT_PROHIBICIA_SOUP_DEED", e_id): queued.append("EVT_PROHIBICIA_SOUP_DEED")
			"prohibicia:2":
				if _queue_event_for_era(profile, "EVT_PROHIBICIA_VAELEN_FINAL", e_id): queued.append("EVT_PROHIBICIA_VAELEN_FINAL")

	# 2. Side Contract Echo Triggers
	if won and cid != "":
		match cid:
			"SIDE_ANTIKA_PTOLEMOS":
				if _queue_event_for_era(profile, "EVT_ANTIKA_SPECTACLES", e_id): queued.append("EVT_ANTIKA_SPECTACLES")
			"SIDE_STREDOVEK_BARNABAS":
				if _queue_event_for_era(profile, "EVT_STREDOVEK_SWAN_BARGE", e_id): queued.append("EVT_STREDOVEK_SWAN_BARGE")
			"SIDE_STREDOVEK_ZDISLAVA", "SIDE_STREDOVEK_KARLSTEJN_HONOR":
				if _queue_event_for_era(profile, "EVT_STREDOVEK_BRUSH", e_id): queued.append("EVT_STREDOVEK_BRUSH")
			"SIDE_OBJAVY_BOB", "SIDE_OBJAVY_POWDER_FUSE_WAGER":
				if _queue_event_for_era(profile, "EVT_OBJAVY_SEAGULL_COURT", e_id): queued.append("EVT_OBJAVY_SEAGULL_COURT")
			"SIDE_PROHIBICIA_TOMMY":
				if _queue_event_for_era(profile, "EVT_PROHIBICIA_SOUP_DEED", e_id): queued.append("EVT_PROHIBICIA_SOUP_DEED")

	# 3. Faction Reputation Threshold Triggers (strictly scoped to each event's own era)
	if e_id == "rim" and LoreCodexData.get_faction_rep(profile, "FAC_IRON_CURIA") <= -25:
		if _queue_event_for_era(profile, "EVT_REP_CURIA_SUBPOENA", e_id): queued.append("EVT_REP_CURIA_SUBPOENA")
	if e_id == "objavy" and LoreCodexData.get_faction_rep(profile, "FAC_TEMPEST_BRETHREN") >= 25:
		if _queue_event_for_era(profile, "EVT_REP_BRETHREN_SHANTY", e_id): queued.append("EVT_REP_BRETHREN_SHANTY")

	# 4. Wealth Audit Trigger (strictly scoped to its own era: stredovek)
	if int(profile.get("gold", 0)) >= 180 and e_id == "stredovek":
		if _queue_event_for_era(profile, "EVT_VAELEN_MARGIN_CALL", e_id): queued.append("EVT_VAELEN_MARGIN_CALL")

	return queued
