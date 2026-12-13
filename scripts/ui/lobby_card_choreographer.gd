class_name LobbyCardChoreographer
extends RefCounted

## E5.1: 108 Unique Minecraft-Splash-Style Lobby Card Choreographies across 26 Visual Engines.
## Runs in Main Menu backdrop via DownpourRoot and cycles randomly on every menu return,
## timer tick, or manual splash-pill click.

const Catalog := preload("res://scripts/lialo_catalog.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")

const PHASE_DUR: float = 12.0

const ENGINES: Array[String] = [
	"solitaire",
	"riffle",
	"astrolabe",
	"dealer_fan",
	"gale_wave",
	"jump_duel",
	"double_helix",
	"clockwork_gears",
	"cathedral_rose",
	"maelstrom_funnel",
	"domino_wave",
	"pharaoh_pyramid",
	"meteor_rain",
	"pendulum_cradle",
	"ouroboros_infinity",
	"mirror_portal",
	"tavern_river",
	"solar_orrery",
	"kaleidoscope",
	"waterfall_rain",
	"boomerang_volley",
	"constellation",
	"power_parade",
	"era_tableau",
	"juggling_fountain",
	"card_fireworks",
]

const ENGINE_DEFS: Array[Dictionary] = [
	{"engine": "solitaire", "base_en": "Solitaire Trail", "base_cs": "Kaskáda Solitairu"},
	{"engine": "riffle", "base_en": "Master's Riffle", "base_cs": "Mistrovský Mostík"},
	{"engine": "astrolabe", "base_en": "Astrolabe Ring", "base_cs": "Kruh Astrolábu"},
	{"engine": "dealer_fan", "base_en": "Croupier Deal", "base_cs": "Krupiérův Vějíř"},
	{"engine": "gale_wave", "base_en": "Tavern Gale Wave", "base_cs": "Vichřice v Krčmě"},
	{"engine": "jump_duel", "base_en": "Blade & Arcane Clash", "base_cs": "Souboj Karet"},
	{"engine": "double_helix", "base_en": "Twin DNA Helix", "base_cs": "Dvojitá Šroubovice"},
	{"engine": "clockwork_gears", "base_en": "Prague Clockwork", "base_cs": "Orloj Ozubení"},
	{"engine": "cathedral_rose", "base_en": "Cathedral Rose", "base_cs": "Katedrální Rozeta"},
	{"engine": "maelstrom_funnel", "base_en": "Storm Maelstrom", "base_cs": "Bouřný Vír"},
	{"engine": "domino_wave", "base_en": "Table Domino Wave", "base_cs": "Stolní Domino"},
	{"engine": "pharaoh_pyramid", "base_en": "Sunken Pyramid", "base_cs": "Písečná Pyramida"},
	{"engine": "meteor_rain", "base_en": "Comet Deal Shower", "base_cs": "Kometární Déšť"},
	{"engine": "pendulum_cradle", "base_en": "Alchemist Pendulum", "base_cs": "Alchymistické Kyvadlo"},
	{"engine": "ouroboros_infinity", "base_en": "Ouroboros Loop", "base_cs": "Smyčka Úroboru"},
	{"engine": "mirror_portal", "base_en": "Mirror Shatter Gate", "base_cs": "Zrcadlový Portál"},
	{"engine": "tavern_river", "base_en": "Amber Table River", "base_cs": "Řeka Krčmy"},
	{"engine": "solar_orrery", "base_en": "Celestial Orrery", "base_cs": "Nebeský Glóbus"},
	{"engine": "kaleidoscope", "base_en": "Mandala Kaleidoscope", "base_cs": "Mandala Zrcadel"},
	{"engine": "waterfall_rain", "base_en": "Cascade Waterfall", "base_cs": "Karetní Vodopád"},
	{"engine": "boomerang_volley", "base_en": "Corsair Boomerang", "base_cs": "Salva Bumerangů"},
	{"engine": "constellation", "base_en": "Oracle Constellation", "base_cs": "Souhvězdí Věštce"},
	{"engine": "power_parade", "base_en": "Relic Power Parade", "base_cs": "Přehlídka Moci"},
	{"engine": "era_tableau", "base_en": "Five Seals Tableau", "base_cs": "Tablo Pěti Pečetí"},
	{"engine": "juggling_fountain", "base_en": "Jester's Fountain", "base_cs": "Šaškova Fontána"},
	{"engine": "card_fireworks", "base_en": "Imperial Fireworks", "base_cs": "Císařský Ohňostroj"},
]

const THEME_MODS: Array[Dictionary] = [
	{"id": "dawn", "deck": "mixed", "en": "Dawn", "cs": "Úsvitu", "col": Color(0.98, 0.80, 0.34), "spd": 1.0, "mir": false},
	{"id": "crimson", "deck": "crimson", "en": "Blood Moon", "cs": "Krvavého Měsíce", "col": Color(0.96, 0.24, 0.26), "spd": 1.12, "mir": true},
	{"id": "storm", "deck": "storm", "en": "Tempest", "cs": "Hromobití", "col": Color(0.36, 0.88, 1.0), "spd": 1.24, "mir": false},
	{"id": "gold", "deck": "gold", "en": "Gilded Midas", "cs": "Zlatého Doteku", "col": Color(1.0, 0.86, 0.24), "spd": 0.94, "mir": true},
	{"id": "power", "deck": "power", "en": "Grand Seal", "cs": "Velké Pečeti", "col": Color(0.76, 0.52, 1.0), "spd": 1.06, "mir": false},
	{"id": "royals", "deck": "royals", "en": "Royal Court", "cs": "Královského Dvora", "col": Color(0.94, 0.62, 0.26), "spd": 0.88, "mir": true},
	{"id": "shadow", "deck": "shadow", "en": "Syndicate", "cs": "Syndikátu", "col": Color(0.42, 0.94, 0.68), "spd": 1.18, "mir": false},
	{"id": "frost", "deck": "frost", "en": "Winter Blight", "cs": "Mrazivé Bouře", "col": Color(0.58, 0.92, 1.0), "spd": 0.92, "mir": true},
]

const DUEL_VARIANTS: Array[Dictionary] = [
	{"id": "knight_halberd", "en": "King vs Halberdier", "cs": "Král vs Halapartník", "l_suit": 0, "l_rk": "K", "l_ov": "CERVEN_K", "r_suit": 2, "r_rk": "H", "r_ov": "ZALUD_H", "l_sh": "king", "r_sh": "halberdier", "c_l": Color(0.95, 0.24, 0.22), "c_r": Color(0.92, 0.68, 0.22), "sl": Color(1.0, 0.88, 0.42)},
	{"id": "jester_phoenix", "en": "Jester vs Ash Phoenix", "cs": "Šašek vs Fénix", "l_suit": 3, "l_rk": "SPEC_JESTER", "l_ov": "SPEC_JESTER", "r_suit": 0, "r_rk": "SPEC_PHOENIX", "r_ov": "SPEC_PHOENIX", "l_sh": "jester", "r_sh": "phoenix", "c_l": Color(0.32, 0.88, 1.0), "c_r": Color(1.0, 0.45, 0.14), "sl": Color(1.0, 0.62, 0.26)},
	{"id": "king_jester", "en": "Sovereign vs Fool's Gambit", "cs": "Král vs Šaškův Gambit", "l_suit": 0, "l_rk": "K", "l_ov": "CERVEN_K", "r_suit": 3, "r_rk": "SPEC_JESTER", "r_ov": "SPEC_JESTER", "l_sh": "king", "r_sh": "jester", "c_l": Color(1.0, 0.82, 0.28), "c_r": Color(0.45, 0.92, 1.0), "sl": Color(1.0, 0.84, 0.36)},
	{"id": "halberd_phoenix", "en": "Vanguard vs Inferno", "cs": "Předvoj vs Inferno", "l_suit": 2, "l_rk": "H", "l_ov": "ZALUD_H", "r_suit": 0, "r_rk": "SPEC_PHOENIX", "r_ov": "SPEC_PHOENIX", "l_sh": "halberdier", "r_sh": "phoenix", "c_l": Color(0.76, 0.90, 0.42), "c_r": Color(1.0, 0.42, 0.18), "sl": Color(1.0, 0.68, 0.24)},
	{"id": "king_phoenix", "en": "Crown vs Solar Firebird", "cs": "Koruna vs Ohnivý Fénix", "l_suit": 0, "l_rk": "K", "l_ov": "CERVEN_K", "r_suit": 0, "r_rk": "SPEC_PHOENIX", "r_ov": "SPEC_PHOENIX", "l_sh": "king", "r_sh": "phoenix", "c_l": Color(0.98, 0.78, 0.28), "c_r": Color(1.0, 0.36, 0.16), "sl": Color(1.0, 0.56, 0.20)},
]

static var _cached_catalog: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _bag: Array[int] = []
var _bag_pos: int = 0
var current_idx: int = 0
var current_choreo: Dictionary = {}
var phase_time: float = 0.0

# Dynamic physics pools reused across frames
var _solitaire_cards: Array[Dictionary] = []
var _solitaire_accum: float = 0.0
var _riffle_cards: Array[Dictionary] = []
var _riffle_accum: float = 0.0
var _meteors: Array[Dictionary] = []
var _fireworks: Array[Dictionary] = []


func _init() -> void:
	_rng.randomize()
	var cat: Array[Dictionary] = get_catalog()
	if not cat.is_empty():
		pick_random_next()


static func get_catalog() -> Array[Dictionary]:
	if not _cached_catalog.is_empty():
		return _cached_catalog
	var out: Array[Dictionary] = []
	var idx: int = 0
	for ei in range(ENGINE_DEFS.size()):
		var ed: Dictionary = ENGINE_DEFS[ei]
		var eng: String = str(ed["engine"])
		var b_en: String = str(ed["base_en"])
		var b_cs: String = str(ed["base_cs"])
		if eng == "jump_duel":
			for di in range(DUEL_VARIANTS.size()):
				var dv: Dictionary = DUEL_VARIANTS[di]
				out.append({
					"num": idx + 1,
					"id": "choreo_%03d_%s_%s" % [idx + 1, eng, str(dv["id"])],
					"engine": eng,
					"name_en": "%s: %s" % [b_en, str(dv["en"])],
					"name_cs": "%s: %s" % [b_cs, str(dv["cs"])],
					"deck_mode": "power" if di > 0 else "mixed",
					"accent": dv["sl"],
					"speed": 1.0 + float(di % 2) * 0.10,
					"mirror": (di % 2 == 1),
					"count": 10,
					"duel_idx": di,
					"variant": di,
				})
				idx += 1
			continue
		var v_count: int = 5 if ei < 4 else 4
		for vi in range(v_count):
			var tm: Dictionary = THEME_MODS[(ei * 3 + vi) % THEME_MODS.size()]
			out.append({
				"num": idx + 1,
				"id": "choreo_%03d_%s_%s" % [idx + 1, eng, str(tm["id"])],
				"engine": eng,
				"name_en": "%s of %s" % [b_en, str(tm["en"])],
				"name_cs": "%s %s" % [b_cs, str(tm["cs"])],
				"deck_mode": str(tm["deck"]),
				"accent": tm["col"],
				"speed": float(tm["spd"]),
				"mirror": bool(tm["mir"]),
				"count": 16 + (vi * 4),
				"duel_idx": 0,
				"variant": vi,
			})
			idx += 1
	_cached_catalog = out
	return _cached_catalog


func _refill_bag(avoid_idx: int) -> void:
	var cat: Array[Dictionary] = get_catalog()
	_bag.clear()
	for i in range(cat.size()):
		_bag.append(i)
	for i in range(_bag.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = _bag[i]
		_bag[i] = _bag[j]
		_bag[j] = tmp
	if _bag.size() > 1 and _bag[0] == avoid_idx:
		var swap_tmp: int = _bag[0]
		_bag[0] = _bag[1]
		_bag[1] = swap_tmp
	_bag_pos = 0


func pick_random_next() -> Dictionary:
	var cat: Array[Dictionary] = get_catalog()
	if cat.is_empty():
		return {}
	if _bag.is_empty() or _bag_pos >= _bag.size():
		_refill_bag(current_idx)
	current_idx = _bag[_bag_pos]
	_bag_pos += 1
	current_choreo = cat[current_idx]
	phase_time = 0.0
	_solitaire_cards.clear()
	_solitaire_accum = 0.25
	_riffle_cards.clear()
	_riffle_accum = 0.18
	_meteors.clear()
	_fireworks.clear()
	return current_choreo


func get_splash_badge_text(lang: String) -> String:
	var total: int = get_catalog().size()
	if current_choreo.is_empty():
		return "#1/%d" % total
	var num: int = int(current_choreo.get("num", 1))
	var nm: String = LialoI18n.tr_field(current_choreo, "name_en", "name_cs", lang)
	return "#%d/%d • %s" % [num, total, nm]


func advance(delta: float, vp: Vector2, host: Node) -> bool:
	if UiMotion.is_reduced_motion():
		phase_time = PHASE_DUR * 0.5
		if not _solitaire_cards.is_empty():
			_solitaire_cards.clear()
		if not _riffle_cards.is_empty():
			_riffle_cards.clear()
		if not _meteors.is_empty():
			_meteors.clear()
		if not _fireworks.is_empty():
			_fireworks.clear()
		return false
	phase_time += delta
	var changed: bool = false
	if phase_time >= PHASE_DUR:
		pick_random_next()
		changed = true
	var eng: String = str(current_choreo.get("engine", "astrolabe"))
	var spd: float = float(current_choreo.get("speed", 1.0))
	var deck_mode: String = str(current_choreo.get("deck_mode", "mixed"))
	var mir: bool = bool(current_choreo.get("mirror", false))

	if eng == "solitaire":
		_step_solitaire(delta * spd, vp, host, deck_mode, mir)
	elif eng == "riffle":
		_step_riffle(delta * spd, vp, host, deck_mode)
	elif eng == "meteor_rain":
		_step_meteors(delta * spd, vp, host, deck_mode, mir)
	elif eng == "card_fireworks":
		_step_fireworks(delta * spd, vp, host, deck_mode)
	return changed


func _pick_suit_and_rank(deck_mode: String, seed_i: int, host: Node) -> Dictionary:
	var suits: Array = host.get("LOBBY_SUITS") if host != null and host.get("LOBBY_SUITS") != null else [
		{"id": "CERVEN", "sym": "♥", "col": Color(0.86, 0.20, 0.24)},
		{"id": "ZELEN", "sym": "♠", "col": Color(0.16, 0.56, 0.38)},
		{"id": "ZALUD", "sym": "♣", "col": Color(0.56, 0.40, 0.18)},
		{"id": "GULA", "sym": "♦", "col": Color(0.90, 0.50, 0.18)},
	]
	var ranks: Array = host.get("LOBBY_RANKS") if host != null and host.get("LOBBY_RANKS") != null else ["7", "8", "9", "10", "D", "H", "K", "E"]
	var pc_list: Array = Catalog.POWER_CARDS
	var s_obj: Dictionary = suits[absi(seed_i) % suits.size()] as Dictionary
	var rk: String = str(ranks[absi(seed_i * 3) % ranks.size()])

	match deck_mode:
		"power":
			if not pc_list.is_empty():
				var pc: Dictionary = pc_list[absi(seed_i) % pc_list.size()] as Dictionary
				rk = str(pc.get("id", "SPEC_VAMPIRE"))
		"crimson":
			s_obj = suits[0] as Dictionary
			if seed_i % 4 == 0:
				rk = "SPEC_VAMPIRE"
			elif seed_i % 4 == 1:
				rk = "SPEC_PHOENIX"
		"storm":
			s_obj = suits[1] as Dictionary
			if seed_i % 3 == 0:
				rk = "SPEC_STORM"
			elif seed_i % 3 == 1:
				rk = "SPEC_MAGNET"
		"gold":
			s_obj = suits[3] as Dictionary
			if seed_i % 3 == 0:
				rk = "SPEC_MIDAS"
			elif seed_i % 3 == 1:
				rk = "SPEC_CROWN"
		"shadow":
			s_obj = suits[2] as Dictionary
			if seed_i % 3 == 0:
				rk = "SPEC_HEX"
			elif seed_i % 3 == 1:
				rk = "SPEC_JESTER"
		"frost":
			s_obj = suits[1] as Dictionary
			if seed_i % 3 == 0:
				rk = "SPEC_PLAGUE"
			elif seed_i % 3 == 1:
				rk = "SPEC_MIRROR"
		"royals":
			var royals: Array[String] = ["D", "H", "K", "E"]
			rk = royals[absi(seed_i) % royals.size()]
		_:
			if seed_i % 5 == 0 and not pc_list.is_empty():
				var pc2: Dictionary = pc_list[absi(int(seed_i / 5)) % pc_list.size()] as Dictionary
				rk = str(pc2.get("id", "7"))
	return {"suit": s_obj, "rank": rk}


func _step_solitaire(dt: float, vp: Vector2, host: Node, deck_mode: String, mir: bool) -> void:
	_solitaire_accum += dt
	if _solitaire_accum >= 0.21 and phase_time < 6.0:
		_solitaire_accum = 0.0
		var side: float = (-1.0 if (_rng.randi() % 2 == 0) else 1.0) * (-1.0 if mir else 1.0)
		var origin := Vector2(vp.x * (0.12 if side < 0.0 else 0.88), vp.y * _rng.randf_range(0.16, 0.34))
		var pick: Dictionary = _pick_suit_and_rank(deck_mode, _rng.randi_range(0, 60), host)
		_solitaire_cards.append({
			"pos": origin,
			"vel": Vector2(side * -_rng.randf_range(190.0, 340.0), _rng.randf_range(-240.0, -70.0)),
			"rot": _rng.randf_range(-0.35, 0.35),
			"vrot": _rng.randf_range(-2.2, 2.2),
			"flip": _rng.randf_range(0.0, TAU),
			"suit": pick["suit"],
			"rank": pick["rank"],
			"age": 0.0,
			"trail": [],
			"bounces": 0,
		})
	var floor_y: float = vp.y * 0.89
	for c: Dictionary in _solitaire_cards:
		c["age"] = float(c["age"]) + dt
		var tr: Array = c["trail"]
		tr.append({"pos": c["pos"], "rot": float(c["rot"]), "flip_cos": cos(float(c["flip"]))})
		if tr.size() > 11:
			tr.pop_front()
		var v: Vector2 = c["vel"]
		v.y += 690.0 * dt
		var np: Vector2 = (c["pos"] as Vector2) + v * dt
		if np.y >= floor_y and v.y > 0.0 and int(c["bounces"]) < 4:
			np.y = floor_y
			v.y = -absf(v.y) * 0.78
			v.x *= 0.96
			c["bounces"] = int(c["bounces"]) + 1
		c["vel"] = v
		c["pos"] = np
		c["rot"] = float(c["rot"]) + float(c["vrot"]) * dt
		c["flip"] = float(c["flip"]) + dt * 3.4
	for i in range(_solitaire_cards.size() - 1, -1, -1):
		var p: Vector2 = _solitaire_cards[i]["pos"]
		if p.y > vp.y + 180.0 or p.x < -190.0 or p.x > vp.x + 190.0:
			_solitaire_cards.remove_at(i)


func _step_riffle(dt: float, _vp: Vector2, host: Node, deck_mode: String) -> void:
	_riffle_accum += dt
	if _riffle_accum >= 0.062 and phase_time > 0.30 and phase_time < 6.2:
		_riffle_accum = 0.0
		var pick: Dictionary = _pick_suit_and_rank(deck_mode, _rng.randi_range(0, 60), host)
		_riffle_cards.append({
			"p": 0.0,
			"dir": 1.0 if (_rng.randi() % 2 == 0) else -1.0,
			"speed": _rng.randf_range(1.08, 1.42),
			"arc": _rng.randf_range(165.0, 265.0),
			"suit": pick["suit"],
			"rank": pick["rank"],
		})
	for i in range(_riffle_cards.size() - 1, -1, -1):
		_riffle_cards[i]["p"] = float(_riffle_cards[i]["p"]) + float(_riffle_cards[i]["speed"]) * dt
		if float(_riffle_cards[i]["p"]) >= 1.05:
			_riffle_cards.remove_at(i)


func _step_meteors(dt: float, vp: Vector2, host: Node, deck_mode: String, mir: bool) -> void:
	if _meteors.size() < 22 and phase_time < 6.1 and _rng.randf() < (dt * 7.5):
		var pick: Dictionary = _pick_suit_and_rank(deck_mode, _rng.randi_range(0, 60), host)
		var dir_x: float = -1.0 if mir else 1.0
		var start_x: float = _rng.randf_range(vp.x * 0.15, vp.x * 1.1) if mir else _rng.randf_range(-100.0, vp.x * 0.85)
		_meteors.append({
			"pos": Vector2(start_x, -90.0),
			"vel": Vector2(dir_x * _rng.randf_range(260.0, 460.0), _rng.randf_range(320.0, 520.0)),
			"rot": dir_x * 0.48,
			"flip": _rng.randf_range(0.0, TAU),
			"suit": pick["suit"],
			"rank": pick["rank"],
		})
	for m: Dictionary in _meteors:
		m["pos"] = (m["pos"] as Vector2) + (m["vel"] as Vector2) * dt
		m["flip"] = float(m["flip"]) + dt * 4.0
	for i in range(_meteors.size() - 1, -1, -1):
		var mp: Vector2 = _meteors[i]["pos"]
		if mp.y > vp.y + 150.0:
			_meteors.remove_at(i)


func _step_fireworks(dt: float, vp: Vector2, host: Node, deck_mode: String) -> void:
	if _fireworks.size() < 36 and phase_time < 6.0 and _rng.randf() < (dt * 8.5):
		var burst_origin := Vector2(vp.x * _rng.randf_range(0.18, 0.82), vp.y * _rng.randf_range(0.20, 0.58))
		var base_seed: int = _rng.randi_range(0, 60)
		for k in range(6):
			var ang: float = float(k) * (TAU / 6.0) + _rng.randf_range(-0.22, 0.22)
			var pick: Dictionary = _pick_suit_and_rank(deck_mode, base_seed + k, host)
			_fireworks.append({
				"pos": burst_origin,
				"vel": Vector2(cos(ang), sin(ang)) * _rng.randf_range(160.0, 320.0),
				"age": 0.0,
				"life": _rng.randf_range(1.1, 1.8),
				"rot": ang,
				"suit": pick["suit"],
				"rank": pick["rank"],
			})
	for fw: Dictionary in _fireworks:
		fw["age"] = float(fw["age"]) + dt
		var v: Vector2 = fw["vel"]
		v.y += 220.0 * dt
		v *= (1.0 - minf(0.45, dt * 0.8))
		fw["vel"] = v
		fw["pos"] = (fw["pos"] as Vector2) + v * dt
		fw["rot"] = float(fw["rot"]) + dt * 2.2
	for i in range(_fireworks.size() - 1, -1, -1):
		if float(_fireworks[i]["age"]) >= float(_fireworks[i]["life"]):
			_fireworks.remove_at(i)


func _draw_card(host: Node, pos: Vector2, size: Vector2, rot: float, flip_cos: float, pick: Dictionary, alpha: float) -> void:
	host.call("_draw_lobby_card", pos, size, rot, flip_cos, pick["suit"], str(pick["rank"]), alpha)


func draw(canvas: Control, host: Node, w: float, h: float, fade: float, card_sz: Vector2) -> void:
	if canvas == null or host == null or fade <= 0.01:
		return
	var eng: String = str(current_choreo.get("engine", "astrolabe"))
	var accent: Color = current_choreo.get("accent", Color(0.95, 0.78, 0.34)) as Color
	var spd: float = float(current_choreo.get("speed", 1.0))
	var mir: bool = bool(current_choreo.get("mirror", false))
	var mir_s: float = -1.0 if mir else 1.0
	var cnt: int = int(current_choreo.get("count", 20))
	var deck_mode: String = str(current_choreo.get("deck_mode", "mixed"))
	var t: float = phase_time * spd
	var cen := Vector2(w * 0.5, h * 0.50)

	if UiMotion.is_reduced_motion():
		# Calm symmetric static woodcut tableau when Reduced Motion is active (zero spin/streak/bounce).
		var static_cnt := mini(10, maxi(6, int(cnt / 2)))
		var spread_w := w * 0.68
		for i in range(static_cnt):
			var u := float(i) / float(maxi(1, static_cnt - 1))
			var ang := (u - 0.5) * 0.42
			var px := cen.x + (u - 0.5) * spread_w
			var py := h * 0.52 + absf(u - 0.5) * h * 0.14
			_draw_card(host, Vector2(px, py), card_sz * 0.92, ang, 1.0, _pick_suit_and_rank(deck_mode, i, host), 0.90 * fade)
		return

	match eng:
		"solitaire":
			for c: Dictionary in _solitaire_cards:
				var sc: float = lerpf(0.86, 1.12, clampf(float(c["age"]) / 0.65, 0.0, 1.0))
				var tr: Array = c.get("trail", [])
				for ti in range(tr.size()):
					var snap: Dictionary = tr[ti] as Dictionary
					var u: float = float(ti + 1) / float(maxi(1, tr.size() + 1))
					host.call("_draw_lobby_card", snap["pos"], card_sz * (sc * lerpf(0.90, 0.99, u)), float(snap["rot"]), float(snap["flip_cos"]), c["suit"], str(c["rank"]), 0.24 * u * fade)
				host.call("_draw_lobby_card", c["pos"], card_sz * sc, float(c["rot"]), cos(float(c["flip"])), c["suit"], str(c["rank"]), 0.96 * fade)

		"riffle":
			var enter: float = ease(clampf(phase_time / 0.55, 0.0, 1.0), 0.4) * ease(clampf((PHASE_DUR - phase_time) / 0.55, 0.0, 1.0), 0.4)
			var ly: float = h * 0.76 + sin(t * 14.0) * 6.5
			var ry: float = h * 0.76 + cos(t * 14.0) * 6.5
			var lx: float = lerpf(-170.0, w * 0.135, enter)
			var rx: float = lerpf(w + 170.0, w * 0.865, enter)
			for st_k in range(4):
				var off: float = float(st_k) * 3.5
				var p1: Dictionary = _pick_suit_and_rank(deck_mode, st_k, host)
				var p2: Dictionary = _pick_suit_and_rank(deck_mode, st_k + 4, host)
				_draw_card(host, Vector2(lx + 24.0 + off, ly - 24.0 - off * 0.6), card_sz, -0.22 + sin(t * 15.0 + float(st_k) * 0.4) * 0.04, -1.0, p1, 0.96 * fade)
				_draw_card(host, Vector2(rx - 24.0 - off, ry - 24.0 - off * 0.6), card_sz, 0.22 - cos(t * 15.0 + float(st_k) * 0.4) * 0.04, -1.0, p2, 0.96 * fade)
			for rc: Dictionary in _riffle_cards:
				var p: float = clampf(float(rc["p"]), 0.0, 1.0)
				var dir: float = float(rc["dir"])
				var sx: float = lx + 42.0 if dir > 0.0 else rx - 42.0
				var ex: float = rx - 42.0 if dir > 0.0 else lx + 42.0
				var px: float = lerpf(sx, ex, p)
				var py: float = lerpf(ly - 28.0, ry - 28.0, p) - sin(p * PI) * float(rc["arc"])
				canvas.draw_circle(Vector2(px - dir * 18.0, py + 6.0), 3.6, Color(accent.r, accent.g, accent.b, 0.42 * fade))
				host.call("_draw_lobby_card", Vector2(px, py), card_sz * 0.96, sin(p * PI * 2.0) * 0.38 * dir, cos(p * PI * 3.0), rc["suit"], str(rc["rank"]), fade)
			host.call("_draw_stylized_gloved_hand", Vector2(lx, ly), 1.0, fade, phase_time)
			host.call("_draw_stylized_gloved_hand", Vector2(rx, ry), -1.0, fade, phase_time + 1.1)

		"astrolabe":
			canvas.draw_arc(cen, w * 0.42, 0.0, TAU, 64, Color(accent.r, accent.g, accent.b, 0.20 * fade), 2.0)
			var items: Array[Dictionary] = []
			for i in range(cnt):
				var ang: float = mir_s * t * 0.55 + float(i) * (TAU / float(maxi(1, cnt)))
				var ring: int = i % 2
				var rx: float = w * (0.44 if ring == 0 else 0.35)
				var ry: float = h * (0.40 if ring == 0 else 0.26)
				var depth: float = sin(ang)
				items.append({
					"depth": depth,
					"pos": Vector2(cen.x + cos(ang) * rx, cen.y + sin(ang) * ry + sin(t * 2.2 + float(i)) * 14.0),
					"scale": lerpf(0.76, 1.14, (depth + 1.0) * 0.5),
					"flip": sin(t * 1.6 + float(i) * 0.85),
					"rot": cos(ang) * 0.28,
					"pick": _pick_suit_and_rank(deck_mode, i, host),
				})
			items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["depth"]) < float(b["depth"]))
			for it: Dictionary in items:
				var alp: float = lerpf(0.58, 0.98, (float(it["depth"]) + 1.0) * 0.5) * fade
				_draw_card(host, it["pos"] as Vector2, card_sz * float(it["scale"]), float(it["rot"]), float(it["flip"]), it["pick"] as Dictionary, alp)

		"dealer_fan":
			var corners: Array[Vector2] = [Vector2(w * 0.14, h * 0.22), Vector2(w * 0.86, h * 0.22), Vector2(w * 0.15, h * 0.80), Vector2(w * 0.85, h * 0.80)]
			for k in range(cnt):
				var local_t: float = clampf((phase_time - float(k) * 0.10) / 0.85, 0.0, 1.0)
				if local_t <= 0.01:
					continue
				var seat: Vector2 = corners[k % 4]
				var idx_seat: int = int(k / 4)
				var dest: Vector2 = seat + Vector2((float(idx_seat) - 2.5) * 42.0, sin(float(idx_seat) * 0.6) * 14.0)
				var e: float = ease(local_t, 0.35)
				var pos: Vector2 = Vector2(cen.x, h * 0.44).lerp(dest, e) + Vector2(0.0, -sin(e * PI) * 55.0)
				_draw_card(host, pos, card_sz * lerpf(0.75, 1.02, e), (float(idx_seat) - 2.5) * 0.13 * e, cos((1.0 - e) * PI * 1.5), _pick_suit_and_rank(deck_mode, k + 3, host), 0.95 * fade)

		"gale_wave":
			for i in range(cnt):
				var u: float = fmod(t * (0.22 + fmod(float(i) * 0.073, 0.18)) + float(i) * 0.14, 1.18) - 0.09
				var px: float = lerpf(-140.0, w + 140.0, 1.0 - u if mir else u)
				var py: float = lerpf(h * 0.12, h * 0.90, fmod(float(i) * 0.29, 1.0)) + sin(u * TAU * 1.4 + float(i)) * 46.0
				_draw_card(host, Vector2(px, py), card_sz * (0.82 + 0.35 * sin(u * PI)), cos(u * PI) * 0.35 * mir_s, cos(t * 2.4 + float(i) * 0.9), _pick_suit_and_rank(deck_mode, i + 7, host), 0.92 * fade)

		"jump_duel":
			var d_idx: int = clampi(int(current_choreo.get("duel_idx", 0)), 0, DUEL_VARIANTS.size() - 1)
			var dv: Dictionary = DUEL_VARIANTS[d_idx]
			var suits: Array = host.get("LOBBY_SUITS") if host != null and host.get("LOBBY_SUITS") != null else []
			if suits.size() >= 4:
				var sheet_map: Dictionary = {
					"king": host.get("lobby_king_sheet_tex"),
					"halberdier": host.get("lobby_halberdier_sheet_tex"),
					"jester": host.get("lobby_jester_sheet_tex"),
					"phoenix": host.get("lobby_phoenix_sheet_tex"),
				}
				host.call("_draw_lobby_card_jump_duel", w, h, phase_time, fade, card_sz,
					suits[int(dv["l_suit"])], str(dv["l_rk"]), str(dv["l_ov"]),
					suits[int(dv["r_suit"])], str(dv["r_rk"]), str(dv["r_ov"]),
					sheet_map.get(str(dv["l_sh"])), sheet_map.get(str(dv["r_sh"])),
					dv["c_l"], dv["c_r"], dv["sl"])

		"double_helix":
			for i in range(cnt):
				var u: float = fmod(float(i) / float(maxi(1, cnt)) + t * 0.08 * mir_s, 1.0)
				if u < 0.0:
					u += 1.0
				var ph: float = u * TAU * 2.2 + (PI if (i % 2 == 1) else 0.0)
				var px: float = lerpf(w * 0.08, w * 0.92, u)
				var py: float = cen.y + sin(ph) * (h * 0.30)
				var depth: float = cos(ph)
				_draw_card(host, Vector2(px, py), card_sz * lerpf(0.70, 1.08, (depth + 1.0) * 0.5), cos(ph) * 0.25, sin(ph), _pick_suit_and_rank(deck_mode, i, host), lerpf(0.45, 0.96, (depth + 1.0) * 0.5) * fade)

		"clockwork_gears":
			var centers: Array[Vector2] = [Vector2(w * 0.24, h * 0.48), Vector2(w * 0.76, h * 0.48), Vector2(w * 0.50, h * 0.24)]
			for gi in range(centers.size()):
				var gc: Vector2 = centers[gi]
				var rad: float = h * (0.28 if gi < 2 else 0.21)
				var dir_g: float = (-1.0 if gi == 1 else 1.0) * mir_s
				canvas.draw_arc(gc, rad, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.22 * fade), 2.2)
				var per_gear: int = 8 if gi < 2 else 6
				for k in range(per_gear):
					var a: float = t * 0.65 * dir_g + float(k) * (TAU / float(per_gear))
					var pos: Vector2 = gc + Vector2(cos(a), sin(a)) * rad
					_draw_card(host, pos, card_sz * 0.84, a + PI * 0.5, cos(t * 1.4 + float(k)), _pick_suit_and_rank(deck_mode, gi * 10 + k, host), 0.90 * fade)

		"cathedral_rose":
			canvas.draw_arc(cen, h * 0.40, 0.0, TAU, 48, Color(accent.r, accent.g, accent.b, 0.24 * fade), 2.4)
			canvas.draw_arc(cen, h * 0.26, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.18 * fade), 1.6)
			for i in range(cnt):
				var petal: float = float(i) * (TAU / float(maxi(1, cnt))) + t * 0.42 * mir_s
				var r_pulse: float = h * (0.24 + 0.17 * sin(float(i) * 2.0 + t * 1.8))
				var pos: Vector2 = cen + Vector2(cos(petal) * r_pulse * 1.32, sin(petal) * r_pulse)
				_draw_card(host, pos, card_sz * 0.88, petal + PI * 0.5, sin(t * 2.0 + float(i)), _pick_suit_and_rank(deck_mode, i, host), 0.90 * fade)

		"maelstrom_funnel":
			for i in range(cnt):
				var u: float = fmod(float(i) / float(maxi(1, cnt)) + t * 0.14, 1.0)
				var ang: float = u * TAU * 3.0 * mir_s + t * 1.6
				var rad: float = lerpf(w * 0.46, w * 0.10, u)
				var pos := Vector2(cen.x + cos(ang) * rad, cen.y + sin(ang) * (rad * 0.64))
				_draw_card(host, pos, card_sz * lerpf(1.06, 0.54, u), ang + 0.3, cos(u * TAU * 2.0), _pick_suit_and_rank(deck_mode, i, host), sin(u * PI) * 0.96 * fade)

		"domino_wave":
			for i in range(cnt):
				var u: float = float(i) / float(maxi(1, cnt - 1))
				var wave: float = sin(t * 3.4 - u * TAU * 1.4)
				var px: float = lerpf(w * 0.08, w * 0.92, u)
				var py: float = h * 0.78 - maxf(0.0, wave) * (h * 0.26)
				_draw_card(host, Vector2(px, py), card_sz * 0.90, wave * 0.42 * mir_s, cos(wave * 1.4), _pick_suit_and_rank(deck_mode, i, host), 0.94 * fade)

		"pharaoh_pyramid":
			var rows: Array[int] = [6, 5, 4, 3, 2, 1]
			var idx_c: int = 0
			for r in range(rows.size()):
				var rc: int = rows[r]
				var stagger: float = clampf((phase_time - float(5 - r) * 0.28) / 0.65, 0.0, 1.0)
				for k in range(rc):
					var tx: float = cen.x + (float(k) - float(rc - 1) * 0.5) * (card_sz.x * 1.04)
					var ty: float = h * 0.84 - float(r) * (card_sz.y * 0.56)
					var pos: Vector2 = Vector2(cen.x, -120.0).lerp(Vector2(tx, ty), ease(stagger, 0.35))
					_draw_card(host, pos, card_sz * 0.82, sin(t * 2.0 + float(idx_c)) * 0.05, cos(maxf(0.0, stagger - 0.5) * PI) if stagger < 1.0 else 1.0, _pick_suit_and_rank(deck_mode, idx_c, host), 0.92 * fade)
					idx_c += 1

		"meteor_rain":
			for m: Dictionary in _meteors:
				var mp: Vector2 = m["pos"] as Vector2
				canvas.draw_line(mp, mp - (m["vel"] as Vector2).normalized() * 88.0, Color(accent.r, accent.g, accent.b, 0.36 * fade), 4.0)
				host.call("_draw_lobby_card", mp, card_sz * 0.88, float(m["rot"]), cos(float(m["flip"])), m["suit"], str(m["rank"]), 0.94 * fade)

		"pendulum_cradle":
			var pivot := Vector2(cen.x, -40.0)
			var swing_a: float = sin(t * 2.2) * 0.68 * mir_s
			for i in range(10):
				var frac: float = float(i - 4.5) * 0.12
				var a: float = PI * 0.5 + swing_a + sin(t * 2.8 + float(i) * 0.35) * 0.14 + frac
				var radius: float = lerpf(h * 0.42, h * 0.86, float(i % 5) / 4.0)
				var pos: Vector2 = pivot + Vector2(cos(a), sin(a)) * radius
				canvas.draw_line(pivot, pos, Color(accent.r, accent.g, accent.b, 0.14 * fade), 1.4)
				_draw_card(host, pos, card_sz * 0.86, a - PI * 0.5, cos(t * 1.5 + float(i)), _pick_suit_and_rank(deck_mode, i, host), 0.92 * fade)

		"ouroboros_infinity":
			for i in range(cnt):
				var u: float = fmod(float(i) / float(maxi(1, cnt)) + t * 0.11 * mir_s, 1.0)
				var th: float = u * TAU
				var denom: float = 1.0 + pow(sin(th), 2.0)
				var lx: float = (cos(th) / denom) * (w * 0.42)
				var ly: float = (sin(th) * cos(th) / denom) * (h * 0.54)
				_draw_card(host, cen + Vector2(lx, ly), card_sz * (0.78 + 0.24 * absf(sin(th))), sin(th) * 0.45, cos(th * 2.0), _pick_suit_and_rank(deck_mode, i, host), 0.94 * fade)

		"mirror_portal":
			var lx: float = w * 0.18
			var rx: float = w * 0.82
			canvas.draw_arc(Vector2(lx, cen.y), 115.0, 0.0, TAU, 36, Color(0.54, 0.88, 1.0, 0.35 * fade), 3.0)
			canvas.draw_arc(Vector2(rx, cen.y), 115.0, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.35 * fade), 3.0)
			for i in range(cnt):
				var u: float = fmod(float(i) / float(maxi(1, cnt)) + t * 0.24, 1.0)
				var px: float = lerpf(rx if mir else lx, lx if mir else rx, u)
				var py: float = cen.y + sin(u * PI * 2.0 + float(i)) * (h * 0.22)
				_draw_card(host, Vector2(px, py), card_sz * sin(u * PI) * 1.08, u * TAU * mir_s, cos(u * PI * 3.0), _pick_suit_and_rank(deck_mode, i, host), clampf(sin(u * PI) * 1.6, 0.0, 1.0) * fade)

		"tavern_river":
			for lane in range(3):
				var dir_l: float = (1.0 if lane % 2 == 0 else -1.0) * mir_s
				var base_y: float = h * (0.20 + float(lane) * 0.30)
				for k in range(8):
					var u: float = fmod(float(k) / 8.0 + t * 0.14 * dir_l, 1.0)
					if u < 0.0:
						u += 1.0
					var px: float = lerpf(-110.0, w + 110.0, u)
					var py: float = base_y + sin(u * TAU * 1.5 + float(lane)) * 34.0
					_draw_card(host, Vector2(px, py), card_sz * 0.88, sin(u * TAU) * 0.22, cos(u * PI * 2.0 + float(k)), _pick_suit_and_rank(deck_mode, lane * 8 + k, host), 0.90 * fade)

		"solar_orrery":
			for orbit in range(3):
				var rad_x: float = w * (0.18 + float(orbit) * 0.14)
				var rad_y: float = h * (0.14 + float(orbit) * 0.12)
				canvas.draw_arc(cen, rad_y, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.16 * fade), 1.6)
				var orb_n: int = 5 + orbit * 3
				for k in range(orb_n):
					var ang: float = t * (0.9 - float(orbit) * 0.22) * (1.0 if orbit % 2 == 0 else -1.0) * mir_s + float(k) * (TAU / float(orb_n))
					var pos := Vector2(cen.x + cos(ang) * rad_x, cen.y + sin(ang) * rad_y)
					_draw_card(host, pos, card_sz * (0.72 + float(orbit) * 0.12), ang * 0.4, sin(ang), _pick_suit_and_rank(deck_mode, orbit * 10 + k, host), 0.92 * fade)

		"kaleidoscope":
			var spokes: int = 8
			for s_i in range(spokes):
				var a_base: float = float(s_i) * (TAU / float(spokes)) + t * 0.32 * mir_s
				for ring in range(2):
					var dist: float = h * (0.24 + float(ring) * 0.18) + sin(t * 2.4 + float(ring)) * 28.0
					var pos: Vector2 = cen + Vector2(cos(a_base) * dist * 1.35, sin(a_base) * dist)
					_draw_card(host, pos, card_sz * (0.76 + float(ring) * 0.16), a_base + PI * 0.5, cos(t * 2.2 + float(ring)), _pick_suit_and_rank(deck_mode, s_i + ring * 8, host), 0.88 * fade)

		"waterfall_rain":
			for i in range(cnt):
				var col_x: float = lerpf(w * 0.08, w * 0.92, fmod(float(i) * 0.19, 1.0))
				var u: float = fmod(t * (0.28 + float(i % 4) * 0.06) + float(i) * 0.13, 1.2) - 0.1
				var py: float = lerpf(-120.0, h + 120.0, u if not mir else 1.0 - u)
				_draw_card(host, Vector2(col_x + sin(u * PI * 2.0) * 18.0, py), card_sz * 0.86, sin(t + float(i)) * 0.18, cos(t * 3.0 + float(i)), _pick_suit_and_rank(deck_mode, i, host), 0.90 * fade)

		"boomerang_volley":
			for i in range(14):
				var side_x: float = -80.0 if (i % 2 == 0) else w + 80.0
				var u: float = fmod(t * 0.34 + float(i) * 0.14, 1.0)
				var reach: float = sin(u * PI)
				var px: float = lerpf(side_x, w * (0.44 if (i % 2 == 0) else 0.56), reach)
				var py: float = lerpf(h * 0.25, h * 0.75, float(int(i / 2)) / 6.0) - sin(u * TAU) * 44.0
				_draw_card(host, Vector2(px, py), card_sz * (0.78 + 0.26 * reach), u * TAU * 2.0, cos(u * TAU), _pick_suit_and_rank(deck_mode, i, host), clampf(reach * 1.8, 0.0, 1.0) * fade)

		"constellation":
			var pts: Array[Vector2] = []
			for i in range(10):
				var a: float = float(i) * (TAU / 10.0) + t * 0.18 * mir_s
				var r_x: float = w * (0.28 + 0.14 * sin(float(i) * 1.7 + t * 0.7))
				var r_y: float = h * (0.24 + 0.15 * cos(float(i) * 1.3 + t * 0.6))
				pts.append(cen + Vector2(cos(a) * r_x, sin(a) * r_y))
			for i in range(pts.size()):
				var p1: Vector2 = pts[i]
				var p2: Vector2 = pts[(i + 1) % pts.size()]
				canvas.draw_line(p1, p2, Color(accent.r, accent.g, accent.b, 0.28 * fade), 2.0)
			for i in range(pts.size()):
				_draw_card(host, pts[i], card_sz * 0.90, sin(t + float(i)) * 0.2, cos(t * 1.2 + float(i)), _pick_suit_and_rank(deck_mode, i * 5, host), 0.94 * fade)

		"power_parade":
			for i in range(15):
				var u: float = fmod(float(i) / 15.0 + t * 0.09 * mir_s, 1.0)
				if u < 0.0:
					u += 1.0
				var px: float = lerpf(w * 0.08, w * 0.92, u)
				var py: float = h * (0.22 if (i % 2 == 0) else 0.78) + sin(u * TAU + t) * 24.0
				_draw_card(host, Vector2(px, py), card_sz * 0.96, sin(u * TAU) * 0.16, cos(t * 1.5 + float(i)), _pick_suit_and_rank("power", i, host), sin(u * PI) * 0.96 * fade)

		"era_tableau":
			var hubs: Array[Vector2] = [Vector2(w * 0.16, h * 0.24), Vector2(w * 0.84, h * 0.24), Vector2(w * 0.16, h * 0.76), Vector2(w * 0.84, h * 0.76), Vector2(w * 0.50, h * 0.16)]
			for hi in range(hubs.size()):
				var hc: Vector2 = hubs[hi]
				for k in range(3):
					var ang: float = (float(k) - 1.0) * 0.34 + sin(t * 1.8 + float(hi)) * 0.14
					var pos: Vector2 = hc + Vector2(sin(ang) * 44.0, -cos(ang) * 18.0)
					_draw_card(host, pos, card_sz * 0.84, ang, cos(t * 1.3 + float(hi + k)), _pick_suit_and_rank(deck_mode, hi * 3 + k, host), 0.90 * fade)

		"juggling_fountain":
			var base_pt := Vector2(cen.x, h * 0.92)
			for i in range(16):
				var u: float = fmod(t * 0.42 + float(i) / 16.0, 1.0)
				var arc_dir: float = -1.0 if (i % 2 == 0) else 1.0
				var spread: float = lerpf(w * 0.18, w * 0.44, float(i % 4) / 3.0) * arc_dir * mir_s
				var px: float = base_pt.x + sin(u * PI) * spread
				var py: float = base_pt.y - sin(u * PI) * (h * 0.74)
				_draw_card(host, Vector2(px, py), card_sz * 0.88, u * TAU * arc_dir, cos(u * PI * 3.0), _pick_suit_and_rank(deck_mode, i, host), sin(u * PI) * 0.98 * fade)

		"card_fireworks":
			for fw: Dictionary in _fireworks:
				var u: float = clampf(float(fw["age"]) / float(fw["life"]), 0.0, 1.0)
				var alp: float = (1.0 - u) * fade
				canvas.draw_circle(fw["pos"] as Vector2, 5.0 * (1.0 - u), Color(accent.r, accent.g, accent.b, alp * 0.6))
				host.call("_draw_lobby_card", fw["pos"], card_sz * lerpf(0.55, 0.95, 1.0 - u), float(fw["rot"]), cos(u * PI * 2.0), fw["suit"], str(fw["rank"]), alp)
