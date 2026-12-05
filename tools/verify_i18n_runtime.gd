extends SceneTree

const PeddlerScript := preload("res://scripts/ui/peddler_stall_3d.gd")
const MpBattleScript := preload("res://scripts/mp/mp_battle_table_3d.gd")

var _passed := 0
var _fails: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed, msg])
	else:
		_fails.append(msg)
		push_error("FAIL: " + msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_i18n_runtime exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _first_cjk_fallback_path(fallbacks: Array[Font]) -> String:
	for f in fallbacks:
		if f == null:
			continue
		var p := f.resource_path
		if "NotoSerifSC" in p or "NotoSerifJP" in p or "NotoSerifKR" in p:
			return p
	return ""


func _has_fallback_substring(fallbacks: Array[Font], needle: String) -> bool:
	for f in fallbacks:
		if f != null and needle in f.resource_path:
			return true
	return false


func _read_json_dict(res_path: String) -> Dictionary:
	var txt := FileAccess.get_file_as_string(res_path)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed as Dictionary
	return {}


func _run() -> void:
	print("=== VERIFY DAY 4 I18N RUNTIME & FONT STACK ===")

	# 1. Language roster checks
	var codes := LialoI18n.get_language_codes()
	_check(LialoI18n.SUPPORTED_LANGUAGES.size() == 10, "SUPPORTED_LANGUAGES has 10 entries (got %d)" % LialoI18n.SUPPORTED_LANGUAGES.size())
	_check(codes.has("zh_CN") and codes.has("ru") and codes.has("cs") and codes.has("en"), "Roster includes zh_CN, ru, cs, en")
	_check(not codes.has("uk"), "Roster excludes Ukrainian (uk)")
	_check(LialoI18n.normalize_language("uk") == "en", "normalize_language('uk') falls back to 'en'")
	_check(LialoI18n.normalize_language("zh-hans") == "zh_CN", "normalize_language('zh-hans') resolves to 'zh_CN'")

	# 2. Pack loading & 1:1 count parity between EN and CS
	LialoI18n.reload_packs()
	LialoI18n.set_language("en")
	var en_cnt := LialoI18n.get_pack_key_count("en")
	LialoI18n.set_language("cs")
	var cs_cnt := LialoI18n.get_pack_key_count("cs")
	_check(en_cnt >= 1580, "EN pack loads >= 1580 keys (got %d)" % en_cnt)
	_check(en_cnt == cs_cnt, "CS pack count (%d) matches EN pack count (%d)" % [cs_cnt, en_cnt])

	# 3. Keyed interpolation in EN and CS
	LialoI18n.set_language("en")
	_check(LialoI18n.tr_key("ui.peddler.coins", {"coins": 42}) == "42 Florins", "tr_key ui.peddler.coins in EN")
	var v_en := LialoI18n.tr_key("ui.mp_battle.victory_header", {
		"outcome": LialoI18n.tr_key("ui.mp_battle.outcome_win"),
		"name": "Ada",
		"rounds": 5,
	})
	_check("Ada" in v_en and "(5 Turns)" in v_en, "tr_key ui.mp_battle.victory_header in EN")
	_check(LialoI18n.tr_key("ui.cards.format", {"rank": LialoI18n.tr_key("ui.cards.rank.K"), "suit": LialoI18n.tr_key("ui.cards.suit.hearts")}) == "King of Hearts", "tr_key ui.cards.format in EN")

	LialoI18n.set_language("cs")
	_check(LialoI18n.tr_key("ui.peddler.coins", {"coins": 42}) == "42 Zlaťáků", "tr_key ui.peddler.coins in CS")
	var v_cs := LialoI18n.tr_key("ui.mp_battle.victory_header", {
		"outcome": LialoI18n.tr_key("ui.mp_battle.outcome_win"),
		"name": "Ada",
		"rounds": 5,
	})
	_check("Šampion: Ada (5 kol)" in v_cs, "tr_key ui.mp_battle.victory_header in CS")
	_check(LialoI18n.tr_key("ui.cards.format", {"rank": LialoI18n.tr_key("ui.cards.rank.K"), "suit": LialoI18n.tr_key("ui.cards.suit.hearts")}) == "Srdce Král", "tr_key ui.cards.format in CS")

	# 4. CLDR Plural checks (1, 2, 5)
	_check(LialoI18n.tr_plural("ui.plural.cards", 1, {}, "cs") == "1 karta", "CS plural 1 karta")
	_check(LialoI18n.tr_plural("ui.plural.cards", 2, {}, "cs") == "2 karty", "CS plural 2 karty")
	_check(LialoI18n.tr_plural("ui.plural.cards", 5, {}, "cs") == "5 karet", "CS plural 5 karet")
	_check(LialoI18n.tr_plural("ui.plural.cards", 1, {}, "en") == "1 card", "EN plural 1 card")
	_check(LialoI18n.tr_plural("ui.plural.cards", 2, {}, "en") == "2 cards", "EN plural 2 cards")
	_check(LialoI18n.tr_plural("ui.plural.cards", 5, {}, "en") == "5 cards", "EN plural 5 cards")

	# 5. Reverse EN -> target lookup across ui, catalog, story & hoisted % template
	_check(LialoI18n.tr_text("+%d LEAD", "", "cs") == "+%d NÁSKOK", "Reverse lookup works for hoisted %% template '+%%d LEAD'")
	var cat_en := _read_json_dict("res://assets/i18n/en/catalog.json")
	var cat_cs := _read_json_dict("res://assets/i18n/cs/catalog.json")
	if not cat_en.is_empty():
		var ck := str(cat_en.keys()[0])
		_check(LialoI18n.tr_text(str(cat_en[ck]), "", "cs") == str(cat_cs.get(ck, "")), "Reverse lookup matches catalog entry (%s)" % ck)
	var st_en := _read_json_dict("res://assets/i18n/en/story.json")
	var st_cs := _read_json_dict("res://assets/i18n/cs/story.json")
	if not st_en.is_empty():
		var sk := str(st_en.keys()[0])
		_check(LialoI18n.tr_text(str(st_en[sk]), "", "cs") == str(st_cs.get(sk, "")), "Reverse lookup matches story entry (%s)" % sk)

	# 6. LialoTheme locale-ordered CJK fallbacks & NotoSansSymbols2
	LialoTheme.clear_cache()
	var body_f := LialoTheme.body_font() as FontFile
	_check(body_f != null, "LialoTheme.body_font() returns FontFile")
	if body_f != null:
		LialoTheme.refresh_font_fallbacks("ja")
		_check(_first_cjk_fallback_path(body_f.fallbacks) == LialoTheme.FONT_FALLBACK_JP_PATH, "ja puts NotoSerifJP first in CJK fallbacks")
		LialoTheme.refresh_font_fallbacks("ko")
		_check(_first_cjk_fallback_path(body_f.fallbacks) == LialoTheme.FONT_FALLBACK_KR_PATH, "ko puts NotoSerifKR first in CJK fallbacks")
		LialoTheme.refresh_font_fallbacks("zh_CN")
		_check(_first_cjk_fallback_path(body_f.fallbacks) == LialoTheme.FONT_FALLBACK_SC_PATH, "zh_CN puts NotoSerifSC first in CJK fallbacks")
		_check(_has_fallback_substring(body_f.fallbacks, "NotoSansSymbols2-Regular.ttf"), "NotoSansSymbols2-Regular.ttf attached to body font fallbacks")

	# 7. Smoke instantiate refactored 3D scripts
	var peddler: Node = PeddlerScript.new()
	var mp_table: Node = MpBattleScript.new()
	_check(peddler != null and mp_table != null, "PeddlerStall3D and MpBattleTable3D instantiate cleanly")
	if peddler != null:
		peddler.free()
	if mp_table != null:
		mp_table.free()

	LialoI18n.set_language("cs")
	print("=== VERIFY I18N SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
