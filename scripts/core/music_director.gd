class_name MusicDirector
extends RefCounted

## LIALO Era-Aware Non-Repeating Music Pool Director
## Uses exclusively the 11 verified owner BGM tracks + tavern ambience in res://assets/audio/.

const AUDIO_DIR := "res://assets/audio/"

const VERIFIED_BGM_PATHS := {
	"lobby": AUDIO_DIR + "bgm_lobby_znelka.mp3",
	"victory": AUDIO_DIR + "bgm_lobby_znelka.mp3",
	"map": AUDIO_DIR + "bgm_campaign_map.mp3",
	"comic": AUDIO_DIR + "bgm_campaign_map.mp3",
	"shop": AUDIO_DIR + "bgm_battle_calm.mp3",
	"battle_calm": AUDIO_DIR + "bgm_battle_calm.mp3",
	"battle_epic": AUDIO_DIR + "bgm_battle_epic.mp3",
	"battle_climax": AUDIO_DIR + "bgm_boss_final.mp3",
	"battle_boss": AUDIO_DIR + "bgm_boss_final.mp3",
	"era_act_vi": AUDIO_DIR + "bgm_boss_final.mp3",
	"defeat": AUDIO_DIR + "bgm_defeat_gallows.mp3",
	"era_antika": AUDIO_DIR + "bgm_era1_egypt.mp3",
	"era_rim": AUDIO_DIR + "bgm_era2_rome.mp3",
	"era_stredovek": AUDIO_DIR + "bgm_era3_bohemia.mp3",
	"era_vikings": AUDIO_DIR + "bgm_battle_epic.mp3",
	"era_objavy": AUDIO_DIR + "bgm_era4_pirates.mp3",
	"era_prohibicia": AUDIO_DIR + "bgm_era5_chicago.mp3",
	"era_inca": AUDIO_DIR + "bgm_era1_egypt.mp3",
	"era_samurai": AUDIO_DIR + "bgm_battle_calm.mp3",
	"era_pacific": AUDIO_DIR + "bgm_era4_pirates.mp3",
	"era_england_industrial": AUDIO_DIR + "bgm_era3_bohemia.mp3",
	"era_japan_1945": AUDIO_DIR + "bgm_battle_calm.mp3",
	"era_usa_2027": AUDIO_DIR + "bgm_boss_final.mp3",
	"pravek_ua": AUDIO_DIR + "bgm_campaign_map.mp3",
}

const AMBIENCE_TAVERN := AUDIO_DIR + "amb_tavern.wav"

const ERA_POOL_CONFIG := {
	"pravek_ua": {
		"map_primary": "pravek_ua",
		"map_pool": ["pravek_ua", "battle_calm"],
		"duel_open": ["battle_calm", "pravek_ua"],
		"trial_open": ["battle_calm", "pravek_ua"],
		"event_open": ["pravek_ua", "battle_calm"],
		"elite_open": ["battle_epic", "pravek_ua"],
		"boss": ["battle_boss"],
	},
	"antika": {
		"map_primary": "era_antika",
		"map_pool": ["era_antika", "map"],
		"duel_open": ["era_antika", "battle_calm"],
		"trial_open": ["battle_calm", "era_antika"],
		"event_open": ["era_antika", "battle_calm"],
		"elite_open": ["battle_epic", "era_antika"],
		"boss": ["battle_boss"],
	},
	"rim": {
		"map_primary": "era_rim",
		"map_pool": ["era_rim", "map"],
		"duel_open": ["era_rim", "battle_calm"],
		"trial_open": ["battle_calm", "era_rim"],
		"event_open": ["era_rim", "battle_calm"],
		"elite_open": ["battle_epic", "era_rim"],
		"boss": ["battle_boss"],
	},
	"vikings": {
		"map_primary": "era_vikings",
		"map_pool": ["era_vikings", "map"],
		"duel_open": ["era_vikings", "battle_calm"],
		"trial_open": ["battle_calm", "era_vikings"],
		"event_open": ["era_stredovek", "battle_calm"],
		"elite_open": ["battle_epic", "era_vikings"],
		"boss": ["battle_boss"],
	},
	"stredovek": {
		"map_primary": "era_stredovek",
		"map_pool": ["era_stredovek", "map"],
		"duel_open": ["era_stredovek", "battle_calm"],
		"trial_open": ["battle_calm", "era_stredovek"],
		"event_open": ["era_stredovek", "lobby", "battle_calm"],
		"elite_open": ["battle_epic", "era_stredovek"],
		"boss": ["battle_boss"],
	},
	"objavy": {
		"map_primary": "era_objavy",
		"map_pool": ["era_objavy", "map"],
		"duel_open": ["era_objavy", "battle_calm"],
		"trial_open": ["battle_calm", "era_objavy"],
		"event_open": ["era_objavy", "battle_calm"],
		"elite_open": ["battle_epic", "era_objavy"],
		"boss": ["battle_boss"],
	},
	"prohibicia": {
		"map_primary": "era_prohibicia",
		"map_pool": ["era_prohibicia", "map"],
		"duel_open": ["era_prohibicia", "battle_calm"],
		"trial_open": ["battle_calm", "era_prohibicia"],
		"event_open": ["era_prohibicia", "battle_calm"],
		"elite_open": ["battle_epic", "era_prohibicia"],
		"boss": ["battle_boss"],
	},
	"act_vi": {
		"map_primary": "era_act_vi",
		"map_pool": ["era_act_vi"],
		"duel_open": ["era_act_vi"],
		"trial_open": ["battle_epic"],
		"event_open": ["era_act_vi"],
		"elite_open": ["era_act_vi"],
		"boss": ["battle_boss"],
	},
	"inca": {
		"map_primary": "era_inca",
		"map_pool": ["era_inca", "map"],
		"duel_open": ["era_inca", "battle_calm"],
		"trial_open": ["battle_calm", "era_inca"],
		"event_open": ["era_inca", "battle_calm"],
		"elite_open": ["battle_epic", "era_inca"],
		"boss": ["battle_boss"],
	},
	"samurai": {
		"map_primary": "era_samurai",
		"map_pool": ["era_samurai", "map"],
		"duel_open": ["era_samurai", "battle_calm"],
		"trial_open": ["battle_calm", "era_samurai"],
		"event_open": ["era_samurai", "battle_calm"],
		"elite_open": ["battle_epic", "era_samurai"],
		"boss": ["battle_boss"],
	},
	"pacific": {
		"map_primary": "era_pacific",
		"map_pool": ["era_pacific", "map"],
		"duel_open": ["era_pacific", "battle_calm"],
		"trial_open": ["battle_calm", "era_pacific"],
		"event_open": ["era_pacific", "battle_calm"],
		"elite_open": ["battle_epic", "era_pacific"],
		"boss": ["battle_boss"],
	},
	"england_industrial": {
		"map_primary": "era_england_industrial",
		"map_pool": ["era_england_industrial", "map"],
		"duel_open": ["era_england_industrial", "battle_calm"],
		"trial_open": ["battle_calm", "era_england_industrial"],
		"event_open": ["era_england_industrial", "battle_calm"],
		"elite_open": ["battle_epic", "era_england_industrial"],
		"boss": ["battle_boss"],
	},
	"japan_1945": {
		"map_primary": "era_japan_1945",
		"map_pool": ["era_japan_1945", "map"],
		"duel_open": ["era_japan_1945", "battle_calm"],
		"trial_open": ["battle_calm", "era_japan_1945"],
		"event_open": ["era_japan_1945", "battle_calm"],
		"elite_open": ["battle_epic", "era_japan_1945"],
		"boss": ["battle_boss"],
	},
	"usa_2027": {
		"map_primary": "era_usa_2027",
		"map_pool": ["era_usa_2027", "battle_epic"],
		"duel_open": ["era_usa_2027", "battle_epic"],
		"trial_open": ["battle_epic", "era_usa_2027"],
		"event_open": ["era_usa_2027", "battle_calm"],
		"elite_open": ["battle_epic", "era_usa_2027"],
		"boss": ["battle_boss"],
	},
}

var _recent_keys: Array[String] = []
var _atlas_visits: int = 0
const HISTORY_LIMIT := 2

func get_verified_bgm_map() -> Dictionary:
	return VERIFIED_BGM_PATHS.duplicate(true)

func reset_history() -> void:
	_recent_keys.clear()
	_atlas_visits = 0

func select_global_atlas_key() -> String:
	_atlas_visits += 1
	var key := "map" if (_atlas_visits % 3 != 0) else "battle_calm"
	_record_history(key)
	return key

func select_region_map_key(era_id: String, force_primary: bool = false) -> String:
	var cfg: Dictionary = ERA_POOL_CONFIG.get(era_id, {})
	if cfg.is_empty():
		return "map"
	var primary := str(cfg.get("map_primary", "map"))
	if force_primary or primary != (_recent_keys.back() if not _recent_keys.is_empty() else ""):
		_record_history(primary)
		return primary
	var pool: Array = cfg.get("map_pool", [primary])
	return _pick_non_repeating(pool, primary)

func select_battle_opening_key(era_id: String, encounter_type: String, is_boss: bool, encounter_idx: int = 0) -> String:
	if is_boss:
		_record_history("battle_boss")
		return "battle_boss"
	var cfg: Dictionary = ERA_POOL_CONFIG.get(era_id, {})
	if cfg.is_empty():
		return "battle_calm"
	var bucket := "duel_open"
	var et := encounter_type.to_upper()
	if et == "TACTICAL_TRIAL":
		bucket = "trial_open"
	elif et in ["SIDE_CONTRACT", "EVENT_PACT"]:
		bucket = "event_open"
	elif et == "ELITE":
		bucket = "elite_open"
	var pool: Array = cfg.get(bucket, [str(cfg.get("map_primary", "battle_calm"))])
	var chosen := _pick_non_repeating(pool, str(pool[encounter_idx % pool.size()]))
	return chosen

func _pick_non_repeating(pool: Array, preferred: String) -> String:
	if pool.is_empty():
		return preferred
	var last_k: String = _recent_keys.back() if not _recent_keys.is_empty() else ""
	var candidates: Array[String] = []
	for item in pool:
		var k := str(item)
		if k != last_k:
			candidates.append(k)
	if candidates.is_empty():
		_record_history(preferred)
		return preferred
	if preferred != last_k and preferred in candidates:
		_record_history(preferred)
		return preferred
	var chosen: String = candidates[0]
	_record_history(chosen)
	return chosen

func _record_history(key: String) -> void:
	if _recent_keys.is_empty() or _recent_keys.back() != key:
		_recent_keys.append(key)
	while _recent_keys.size() > HISTORY_LIMIT:
		_recent_keys.remove_at(0)

static func get_all_unique_audio_files() -> Array[String]:
	var seen := {}
	var out: Array[String] = []
	for p_val in VERIFIED_BGM_PATHS.values():
		var p := str(p_val)
		if not seen.has(p):
			seen[p] = true
			out.append(p)
	out.append(AMBIENCE_TAVERN)
	return out
