class_name MpDraftEngine
extends RefCounted

## Authoritative Clash-Royale-inspired Triple Draft & Mega Draft state machine for LIALO MP.
## Supports 2-4 players (1v1 PvP, 1v1 vs Bot, or 4P FFA) with deterministic seed,
## category caps, counter-pick visibility, ban phase, and timeout auto-picking.

const Config := preload("res://scripts/mp/mp_config.gd")

signal draft_updated(public_state: Dictionary)
signal draft_completed(final_deck_cfgs: Dictionary)

const TRIPLE_ROUND_SEC := 12.0
const MEGA_TURN_SEC := 15.0
const TRIPLE_TOTAL_ROUNDS := 7

var active: bool = false
var draft_mode: String = Config.DRAFT_TRIPLE
var phase: String = "IDLE" # IDLE | TRIPLE_ROUND | MEGA_CHAR | MEGA_BAN | MEGA_PICK | DONE
var round_idx: int = 0
var timer_left: float = 0.0
var rng := RandomNumberGenerator.new()

var seat_records: Array = [] # [{seat_idx, peer_id, name, is_bot, char_id, powers, items, relics, extra_aces, locked}]
var triple_offers: Dictionary = {} # seat_idx -> Array[Dictionary]

var mega_pool: Array = [] # Array[Dictionary] with {id, category, name, desc, is_mythic, col, status, owner_seat}
var mega_turn_order: Array = [] # Array[int] seat indices
var mega_turn_cursor: int = 0
var current_actor_seat: int = -1


func start_draft(mode_id: String, lobby_seats: Array, seed_val: int = 0) -> void:
	draft_mode = mode_id if mode_id in [Config.DRAFT_TRIPLE, Config.DRAFT_MEGA] else Config.DRAFT_TRIPLE
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	seat_records.clear()
	triple_offers.clear()
	mega_pool.clear()
	mega_turn_order.clear()
	mega_turn_cursor = 0
	current_actor_seat = -1
	round_idx = 0
	active = true

	for i in range(lobby_seats.size()):
		var ls: Dictionary = lobby_seats[i]
		seat_records.append({
			"seat_idx": i,
			"peer_id": int(ls.get("peer_id", 0)),
			"name": str(ls.get("name", "Player %d" % (i + 1))),
			"is_bot": bool(ls.get("is_bot", false)),
			"char_id": "",
			"powers": [],
			"items": [],
			"relics": [],
			"extra_aces": 2,
			"locked": false,
		})

	if draft_mode == Config.DRAFT_TRIPLE:
		_begin_triple_round(0)
	else:
		_build_mega_pool()
		_begin_mega_char_phase()


func tick(delta: float) -> void:
	if not active or phase in ["IDLE", "DONE"]:
		return
	timer_left = maxf(0.0, timer_left - delta)
	if timer_left <= 0.0:
		_auto_resolve_timeout()


func submit_pick(seat_idx: int, choice_id: String) -> bool:
	if not active:
		return false
	var rec := _get_rec(seat_idx)
	if rec.is_empty():
		return false

	if phase == "TRIPLE_ROUND":
		if bool(rec["locked"]):
			return false
		var offers: Array = triple_offers.get(seat_idx, [])
		var found := {}
		for o in offers:
			if str(o.get("id", "")) == choice_id:
				found = o
				break
		if found.is_empty():
			return false
		_apply_triple_choice(rec, found)
		rec["locked"] = true
		_check_triple_round_advance()
		return true

	if phase == "MEGA_CHAR":
		if bool(rec["locked"]):
			return false
		var valid_char := false
		for c in Config.CHARACTERS:
			if str(c.get("id", "")) == choice_id:
				valid_char = true
				break
		if not valid_char:
			return false
		rec["char_id"] = choice_id
		rec["locked"] = true
		_check_mega_char_advance()
		return true

	if phase == "MEGA_PICK":
		if seat_idx != current_actor_seat:
			return false
		var item_idx := _find_pool_index(choice_id)
		if item_idx == -1:
			return false
		var entry: Dictionary = mega_pool[item_idx]
		if str(entry.get("status", "OPEN")) != "OPEN":
			return false
		if not _can_seat_take_mega_entry(rec, entry):
			return false
		entry["status"] = "PICKED"
		entry["owner_seat"] = seat_idx
		_apply_mega_entry(rec, entry)
		_advance_mega_turn()
		return true

	return false


func submit_ban(seat_idx: int, card_id: String) -> bool:
	if not active or phase != "MEGA_BAN":
		return false
	if seat_idx != current_actor_seat:
		return false
	var item_idx := _find_pool_index(card_id)
	if item_idx == -1:
		return false
	var entry: Dictionary = mega_pool[item_idx]
	if str(entry.get("status", "OPEN")) != "OPEN":
		return false
	entry["status"] = "BANNED"
	entry["owner_seat"] = seat_idx
	_advance_mega_turn()
	return true


func get_public_state() -> Dictionary:
	var pub_seats: Array = []
	for r in seat_records:
		pub_seats.append({
			"seat_idx": int(r["seat_idx"]),
			"name": str(r["name"]),
			"is_bot": bool(r["is_bot"]),
			"char_id": str(r["char_id"]),
			"powers": (r["powers"] as Array).duplicate(),
			"items": (r["items"] as Array).duplicate(),
			"relics": (r["relics"] as Array).duplicate(),
			"extra_aces": int(r["extra_aces"]),
			"locked": bool(r["locked"]),
		})
	return {
		"active": active,
		"draft_mode": draft_mode,
		"phase": phase,
		"round_idx": round_idx,
		"total_rounds": TRIPLE_TOTAL_ROUNDS if draft_mode == Config.DRAFT_TRIPLE else 3,
		"timer_left": timer_left,
		"current_actor_seat": current_actor_seat,
		"seats": pub_seats,
		"mega_pool": mega_pool.duplicate(true) if draft_mode == Config.DRAFT_MEGA else [],
	}


func get_private_choices(seat_idx: int) -> Array:
	if phase == "TRIPLE_ROUND":
		return (triple_offers.get(seat_idx, []) as Array).duplicate(true)
	if phase == "MEGA_CHAR":
		var out: Array = []
		for c in Config.CHARACTERS:
			out.append({
				"id": str(c["id"]),
				"category": "CHAR",
				"name": str(c.get("name", c["id"])),
				"desc": str(c.get("passive_desc", c.get("desc", ""))),
				"col": c.get("col", Color(0.96, 0.84, 0.44)),
			})
		return out
	return []


# ---------------------------------------------------------------------------
# Triple Draft Internals
# ---------------------------------------------------------------------------

func _begin_triple_round(r_idx: int) -> void:
	round_idx = r_idx
	phase = "TRIPLE_ROUND"
	timer_left = TRIPLE_ROUND_SEC
	triple_offers.clear()

	for rec in seat_records:
		rec["locked"] = false
		var sidx := int(rec["seat_idx"])
		triple_offers[sidx] = _generate_triple_offers_for_seat(rec, r_idx)

	# Bots lock in immediately
	for rec in seat_records:
		if bool(rec["is_bot"]):
			var sidx := int(rec["seat_idx"])
			var offers: Array = triple_offers.get(sidx, [])
			if not offers.is_empty():
				var chosen: Dictionary = _pick_bot_triple_choice(rec, offers)
				_apply_triple_choice(rec, chosen)
				rec["locked"] = true

	_check_triple_round_advance()


func _generate_triple_offers_for_seat(rec: Dictionary, r_idx: int) -> Array:
	if r_idx == 0:
		var chars := Config.CHARACTERS.duplicate(true)
		_shuffle_arr(chars)
		var out_c: Array = []
		for i in range(mini(3, chars.size())):
			var c: Dictionary = chars[i]
			out_c.append({
				"id": str(c["id"]),
				"category": "CHAR",
				"name": str(c.get("name", c["id"])),
				"desc": "%s — %s" % [str(c.get("passive_name", "")), str(c.get("passive_desc", ""))],
				"col": c.get("col", Color(0.96, 0.84, 0.44)),
			})
		return out_c

	if r_idx in [1, 2, 3]:
		var owned_p: Array = rec["powers"]
		var has_mythic := false
		for op in owned_p:
			var pd := Config.Catalog.get_power_card(str(op))
			if str(pd.get("rarity", "")) == "Mythic":
				has_mythic = true
				break
		var pool := Config.get_draft_power_pool()
		var filtered: Array = []
		for p in pool:
			var pid := str(p["id"])
			if pid in owned_p:
				continue
			if has_mythic and bool(p.get("is_mythic", false)):
				continue
			filtered.append(p)
		_shuffle_arr(filtered)
		return filtered.slice(0, mini(3, filtered.size()))

	if r_idx in [4, 5]:
		var owned_i: Array = rec["items"]
		var pool_i := Config.get_draft_item_pool()
		var filtered_i: Array = []
		for it in pool_i:
			if not (str(it["id"]) in owned_i):
				filtered_i.append(it)
		_shuffle_arr(filtered_i)
		return filtered_i.slice(0, mini(3, filtered_i.size()))

	# Round 6: Bonus Modifier (2 Passive Relics + 1 Extra Aces Surge)
	var pool_r := Config.get_draft_passive_relic_pool()
	_shuffle_arr(pool_r)
	var out_m: Array = pool_r.slice(0, mini(2, pool_r.size()))
	out_m.append({
		"id": "MOD_ACE_SURGE_4",
		"category": "MOD",
		"name": "Royal Ace Surge (+4 Aces)",
		"desc": "Adds +4 extra Aces (2 Knight) into your personal deck for faster Executions.",
		"col": Color(1.0, 0.84, 0.32),
	})
	return out_m


func _apply_triple_choice(rec: Dictionary, choice: Dictionary) -> void:
	var cat := str(choice.get("category", ""))
	var cid := str(choice.get("id", ""))
	match cat:
		"CHAR":
			rec["char_id"] = cid
		"POWER":
			if not (cid in rec["powers"]):
				rec["powers"].append(cid)
		"ITEM":
			if not (cid in rec["items"]):
				rec["items"].append(cid)
		"RELIC":
			if not (cid in rec["relics"]):
				rec["relics"].append(cid)
		"MOD":
			if cid == "MOD_ACE_SURGE_4":
				rec["extra_aces"] = 5


func _pick_bot_triple_choice(rec: Dictionary, offers: Array) -> Dictionary:
	var best: Dictionary = offers[0]
	var best_sc := -999.0
	for o in offers:
		var cid := str(o.get("id", ""))
		var sc := rng.randf_range(0.0, 2.0)
		if cid in ["SPEC_MIRROR", "SPEC_CHRONOS", "SPEC_STORM", "MYS_WITCH_MIRROR", "MYS_RUNE_WHETSTONE"]:
			sc += 4.0
		if str(rec.get("char_id", "")) == "CHAR_MONARCH" and cid in ["SPEC_MIRROR", "MYS_WITCH_MIRROR"]:
			sc += 3.0
		if sc > best_sc:
			best_sc = sc
			best = o
	return best


func _check_triple_round_advance() -> void:
	for rec in seat_records:
		if not bool(rec["locked"]):
			draft_updated.emit(get_public_state())
			return
	if round_idx + 1 < TRIPLE_TOTAL_ROUNDS:
		_begin_triple_round(round_idx + 1)
	else:
		_finalize_draft()


# ---------------------------------------------------------------------------
# Mega Draft Internals
# ---------------------------------------------------------------------------

func _build_mega_pool() -> void:
	mega_pool.clear()
	var n_seats := seat_records.size()
	var want_power := 10 if n_seats <= 2 else 14
	var want_item := 5 if n_seats <= 2 else 7
	var want_relic := 3 if n_seats <= 2 else 4

	var p_pool := Config.get_draft_power_pool()
	_shuffle_arr(p_pool)
	var mythic_in_pool := 0
	for p in p_pool:
		if mega_pool.size() >= want_power:
			break
		if bool(p.get("is_mythic", false)):
			if mythic_in_pool >= 2:
				continue
			mythic_in_pool += 1
		var pe: Dictionary = p.duplicate(true)
		pe["status"] = "OPEN"
		pe["owner_seat"] = -1
		mega_pool.append(pe)

	var i_pool := Config.get_draft_item_pool()
	_shuffle_arr(i_pool)
	for i in range(mini(want_item, i_pool.size())):
		var ie: Dictionary = (i_pool[i] as Dictionary).duplicate(true)
		ie["status"] = "OPEN"
		ie["owner_seat"] = -1
		mega_pool.append(ie)

	var r_pool := Config.get_draft_passive_relic_pool()
	_shuffle_arr(r_pool)
	for i in range(mini(want_relic, r_pool.size())):
		var re: Dictionary = (r_pool[i] as Dictionary).duplicate(true)
		re["status"] = "OPEN"
		re["owner_seat"] = -1
		mega_pool.append(re)


func _begin_mega_char_phase() -> void:
	phase = "MEGA_CHAR"
	round_idx = 0
	timer_left = TRIPLE_ROUND_SEC
	current_actor_seat = -1
	for rec in seat_records:
		if bool(rec["is_bot"]):
			var ci := rng.randi() % Config.CHARACTERS.size()
			rec["char_id"] = str(Config.CHARACTERS[ci]["id"])
			rec["locked"] = true
		else:
			rec["locked"] = false
	_check_mega_char_advance()


func _check_mega_char_advance() -> void:
	for rec in seat_records:
		if not bool(rec["locked"]):
			draft_updated.emit(get_public_state())
			return
	_begin_mega_ban_phase()


func _begin_mega_ban_phase() -> void:
	phase = "MEGA_BAN"
	round_idx = 1
	mega_turn_order.clear()
	for rec in seat_records:
		mega_turn_order.append(int(rec["seat_idx"]))
	mega_turn_cursor = 0
	_set_mega_actor_from_cursor()


func _begin_mega_pick_phase() -> void:
	phase = "MEGA_PICK"
	round_idx = 2
	mega_turn_order.clear()
	var n := seat_records.size()
	# Snake draft: 5 picks per player (e.g. 1v1: P0, P1, P1, P0, P0, P1, P1, P0, P0, P1)
	var rounds := 5
	for r in range(rounds):
		if r % 2 == 0:
			for i in range(n):
				mega_turn_order.append(int(seat_records[i]["seat_idx"]))
		else:
			for i in range(n - 1, -1, -1):
				mega_turn_order.append(int(seat_records[i]["seat_idx"]))
	mega_turn_cursor = 0
	_set_mega_actor_from_cursor()


func _set_mega_actor_from_cursor() -> void:
	if mega_turn_cursor >= mega_turn_order.size():
		if phase == "MEGA_BAN":
			_begin_mega_pick_phase()
		else:
			_finalize_draft()
		return
	current_actor_seat = int(mega_turn_order[mega_turn_cursor])
	timer_left = MEGA_TURN_SEC
	var rec := _get_rec(current_actor_seat)
	if bool(rec.get("is_bot", false)):
		_perform_bot_mega_action(rec)
		return
	draft_updated.emit(get_public_state())


func _advance_mega_turn() -> void:
	mega_turn_cursor += 1
	_set_mega_actor_from_cursor()


func _can_seat_take_mega_entry(rec: Dictionary, entry: Dictionary) -> bool:
	var cat := str(entry.get("category", ""))
	match cat:
		"POWER":
			if (rec["powers"] as Array).size() >= Config.MP_MAX_POWER_CARDS:
				return false
			if bool(entry.get("is_mythic", false)):
				for pid in rec["powers"]:
					if str(Config.Catalog.get_power_card(str(pid)).get("rarity", "")) == "Mythic":
						return false
			return true
		"ITEM":
			return (rec["items"] as Array).size() < Config.MP_MAX_TABLE_RELICS
		"RELIC":
			return (rec["relics"] as Array).size() < 1
	return false


func _apply_mega_entry(rec: Dictionary, entry: Dictionary) -> void:
	var cat := str(entry.get("category", ""))
	var cid := str(entry.get("id", ""))
	match cat:
		"POWER":
			rec["powers"].append(cid)
		"ITEM":
			rec["items"].append(cid)
		"RELIC":
			rec["relics"].append(cid)


func _perform_bot_mega_action(rec: Dictionary) -> void:
	var sidx := int(rec["seat_idx"])
	if phase == "MEGA_BAN":
		var open_list: Array = []
		for e in mega_pool:
			if str(e["status"]) == "OPEN":
				open_list.append(e)
		if not open_list.is_empty():
			var ban_tgt: Dictionary = open_list[0]
			for e in open_list:
				if str(e["id"]) in ["SPEC_STORM", "SPEC_CHRONOS", "SPEC_ERA_RA", "SPEC_ERA_KRAKEN"]:
					ban_tgt = e
					break
			submit_ban(sidx, str(ban_tgt["id"]))
			return
		_advance_mega_turn()
		return

	if phase == "MEGA_PICK":
		var valid: Array = []
		for e in mega_pool:
			if str(e["status"]) == "OPEN" and _can_seat_take_mega_entry(rec, e):
				valid.append(e)
		if valid.is_empty():
			_advance_mega_turn()
			return
		# Counter-pick awareness: check if opponents drafted burst cards
		var opp_has_burst := false
		for o in seat_records:
			if int(o["seat_idx"]) != sidx:
				for pid in o["powers"]:
					if str(pid) in ["SPEC_STORM", "SPEC_CROWN", "SPEC_ERA_TOMMY", "SPEC_ERA_AQUILA"]:
						opp_has_burst = true
		var best: Dictionary = valid[0]
		var best_sc := -999.0
		for e in valid:
			var eid := str(e["id"])
			var sc := rng.randf_range(0.0, 2.0)
			if opp_has_burst and eid in ["SPEC_MIRROR", "MYS_WITCH_MIRROR", "SPEC_CHRONOS"]:
				sc += 6.0
			elif eid in ["SPEC_MIRROR", "SPEC_CHRONOS", "MYS_RUNE_WHETSTONE", "MYS_IRON_GAUNTLET"]:
				sc += 3.5
			if sc > best_sc:
				best_sc = sc
				best = e
		submit_pick(sidx, str(best["id"]))


# ---------------------------------------------------------------------------
# Timeout & Finalization
# ---------------------------------------------------------------------------

func _auto_resolve_timeout() -> void:
	if phase == "TRIPLE_ROUND":
		for rec in seat_records:
			if not bool(rec["locked"]):
				var sidx := int(rec["seat_idx"])
				var offers: Array = triple_offers.get(sidx, [])
				if not offers.is_empty():
					_apply_triple_choice(rec, offers[0])
				rec["locked"] = true
		_check_triple_round_advance()
	elif phase == "MEGA_CHAR":
		for rec in seat_records:
			if not bool(rec["locked"]):
				rec["char_id"] = str(Config.CHARACTERS[0]["id"])
				rec["locked"] = true
		_check_mega_char_advance()
	elif phase == "MEGA_BAN":
		for e in mega_pool:
			if str(e["status"]) == "OPEN":
				submit_ban(current_actor_seat, str(e["id"]))
				return
		_advance_mega_turn()
	elif phase == "MEGA_PICK":
		var rec := _get_rec(current_actor_seat)
		for e in mega_pool:
			if str(e["status"]) == "OPEN" and _can_seat_take_mega_entry(rec, e):
				submit_pick(current_actor_seat, str(e["id"]))
				return
		_advance_mega_turn()


func _finalize_draft() -> void:
	phase = "DONE"
	active = false
	var out: Dictionary = {}
	for rec in seat_records:
		var sidx := int(rec["seat_idx"])
		var char_id := str(rec.get("char_id", "CHAR_GUILLOTINE"))
		if char_id == "":
			char_id = "CHAR_GUILLOTINE"
		var ch := Config.get_character(char_id)
		var arch_id := str(ch.get("default_arch", "GUILLOTINE_ACES"))
		var raw_cfg := {
			"character_id": char_id,
			"archetype_id": arch_id,
			"extra_aces": int(rec.get("extra_aces", 2)),
			"power_cards": (rec["powers"] as Array).duplicate(),
			"table_relics": (rec["items"] as Array).duplicate(),
			"passive_relics": (rec["relics"] as Array).duplicate(),
			"rule_mode": Config.RULE_CAMPAIGN_VAULT,
		}
		out[sidx] = Config.sanitize_deck_cfg(raw_cfg, Config.RULE_CAMPAIGN_VAULT)
	draft_updated.emit(get_public_state())
	draft_completed.emit(out)


func _get_rec(seat_idx: int) -> Dictionary:
	for r in seat_records:
		if int(r["seat_idx"]) == seat_idx:
			return r
	return {}


func _find_pool_index(item_id: String) -> int:
	for i in range(mega_pool.size()):
		if str(mega_pool[i]["id"]) == item_id:
			return i
	return -1


func _shuffle_arr(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
