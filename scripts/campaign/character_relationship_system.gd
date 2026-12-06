class_name CharacterRelationshipSystem
extends RefCounted
## LIALO v0.4.2 — Persistent Character Relationship, Memory & Gameplay Consequence System.
## Tracks player rapport/grudges with returning expansion NPCs across duels & tavern events.

const PERSONALITY_TO_CHAR_KEY := {
	"WEALTHY_BARON": "barnabas",
	"UNINVITED_TAXMAN": "vaelen",
	"NEARSIGHTED_SCRIBE": "ptolemos",
	"BUREAUCRAT_FILIBUSTER": "vexillus",
	"ALCHEMIST_SAVANT": "zdislava",
	"SMUGGLER_RACER": "barnacle_bob",
	"CLUMSY_HIGHROLLER": "tommy_twohats",
	"UNNAMED_SCRIBE": "unnamed_scribe",
}

const DOSSIER_TO_CHAR_KEY := {
	"CHAR_BARNABAS": "barnabas",
	"CHAR_VAELEN": "vaelen",
	"CHAR_PTOLEMOS": "ptolemos",
	"CHAR_VEXILLUS": "vexillus",
	"CHAR_ZDISLAVA": "zdislava",
	"CHAR_BARNACLE_BOB": "barnacle_bob",
	"CHAR_TOMMY": "tommy_twohats",
	"CHAR_UNNAMED_SCRIBE": "unnamed_scribe",
}

static func resolve_char_key(personality_or_id: String) -> String:
	if PERSONALITY_TO_CHAR_KEY.has(personality_or_id):
		return String(PERSONALITY_TO_CHAR_KEY[personality_or_id])
	if DOSSIER_TO_CHAR_KEY.has(personality_or_id):
		return String(DOSSIER_TO_CHAR_KEY[personality_or_id])
	return personality_or_id.to_lower()

static func _ensure_store(profile: Dictionary) -> Dictionary:
	if not profile.has("npc_relations") or not (profile["npc_relations"] is Dictionary):
		profile["npc_relations"] = {}
	return profile["npc_relations"] as Dictionary

static func get_relation(profile: Dictionary, char_key: String) -> Dictionary:
	var store := _ensure_store(profile)
	var k := resolve_char_key(char_key)
	var raw: Variant = store.get(k, {})
	if not (raw is Dictionary):
		raw = {}
	var d: Dictionary = (raw as Dictionary).duplicate(true)
	if not d.has("affinity"):
		d["affinity"] = 0
	if not d.has("duels"):
		d["duels"] = 0
	if not d.has("bribes"):
		d["bribes"] = 0
	if not d.has("events"):
		d["events"] = 0
	return d

static func adjust_affinity(profile: Dictionary, char_key: String, delta: int, duel_inc: int = 0, bribe_inc: int = 0, event_inc: int = 0) -> Dictionary:
	var k := resolve_char_key(char_key)
	if k == "":
		return {}
	var store := _ensure_store(profile)
	var rec := get_relation(profile, k)
	rec["affinity"] = clampi(int(rec.get("affinity", 0)) + delta, -100, 100)
	rec["duels"] = maxi(0, int(rec.get("duels", 0)) + duel_inc)
	rec["bribes"] = maxi(0, int(rec.get("bribes", 0)) + bribe_inc)
	rec["events"] = maxi(0, int(rec.get("events", 0)) + event_inc)
	store[k] = rec
	profile["npc_relations"] = store
	return rec

static func record_duel_outcome(profile: Dictionary, personality_id: String, won: bool, bribes_used: int) -> Dictionary:
	if personality_id == "":
		return {}
	# Clean victory builds begrudging respect (+8) or grudge on hostile personalities; bribery shifts mercantile figures warmly (+6)
	var delta := 0
	if won:
		if bribes_used > 0:
			delta = 8 if personality_id in ["WEALTHY_BARON", "CLUMSY_HIGHROLLER", "UNINVITED_TAXMAN", "SMUGGLER_RACER"] else -4
		else:
			delta = -10 if personality_id in ["BUREAUCRAT_FILIBUSTER", "UNINVITED_TAXMAN"] else 6
	else:
		delta = -6
	return adjust_affinity(profile, personality_id, delta, 1, bribes_used, 0)

static func record_event_choice(profile: Dictionary, memory_key: String, rep_delta: int, gold_net: int) -> Dictionary:
	var char_key := ""
	var k_lo := memory_key.to_lower()
	for ck in ["barnabas", "vaelen", "ptolemos", "vexillus", "zdislava", "barnacle_bob", "tommy", "peddler"]:
		if ck in k_lo or ("bob_" in k_lo and ck == "barnacle_bob"):
			char_key = "tommy_twohats" if ck == "tommy" else ck
			break
	if char_key == "":
		return {}
	var delta := 12 if (rep_delta > 0 or gold_net < 0) else -10
	return adjust_affinity(profile, char_key, delta, 0, 0, 1)

static func get_relationship_tier(affinity: int, lang: String = "en") -> String:
	if affinity >= 25:
		return LialoI18n.tr_text("Trusted Patron", "Důvěrný patron", lang)
	if affinity >= 10:
		return LialoI18n.tr_text("Cordial", "Příznivý", lang)
	if affinity <= -25:
		return LialoI18n.tr_text("Sworn Grudge", "Zapřisáhlý rival", lang)
	if affinity <= -10:
		return LialoI18n.tr_text("Distrustful", "Nedůvěřivý", lang)
	return LialoI18n.tr_text("Acquainted", "Známý", lang)

static func get_combat_modifiers(profile: Dictionary, personality_id: String) -> Dictionary:
	var out := {
		"affinity": 0,
		"bribe_cost_mult": 1.0,
		"rival_shield_bonus": 0,
		"grudge_gold_bounty": 0,
		"tier_id": "neutral",
	}
	if personality_id == "":
		return out
	var rec := get_relation(profile, personality_id)
	var aff := int(rec.get("affinity", 0))
	out["affinity"] = aff
	if aff >= 20:
		out["bribe_cost_mult"] = 0.75
		out["tier_id"] = "patron"
	elif aff <= -20:
		out["rival_shield_bonus"] = 1
		out["grudge_gold_bounty"] = 18
		out["tier_id"] = "grudge"
	return out
