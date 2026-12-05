extends SceneTree

const Catalog := preload("res://scripts/lialo_catalog.gd")
const ComicPlayerScript := preload("res://scripts/ui/comic_cutscene_player.gd")
const KeyRemapModalScript := preload("res://scripts/ui/key_remap_modal.gd")
const DeckBuilderScript := preload("res://scripts/ui/deck_builder_panel.gd")
const CodexPanelScript := preload("res://scripts/ui/chronicle_codex_panel.gd")
const InterludeModalScript := preload("res://scripts/ui/story_interlude_modal.gd")
const MpLobbyScript := preload("res://scripts/mp/mp_lobby_overlay.gd")
const PeddlerScript := preload("res://scripts/ui/peddler_stall_3d.gd")

const ALL_10_LANGS: Array[String] = ["cs", "en", "zh_CN", "es", "de", "fr", "pt_BR", "ru", "ja", "ko"]
const HARD_LOCALES: Array[String] = ["de", "ru", "zh_CN", "ja", "ko"]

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
		push_error("TIMEOUT: verify_i18n_ui exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _audit_controls_recursive(node: Node, tag: String, issues: Array[String]) -> void:
	if node is Control:
		var c := node as Control
		if c.visible:
			if c.position.x + c.size.x > 1368.0 and c.get_parent() is Window:
				issues.append("%s: top control %s exceeds 1366px width (%.1f)" % [tag, c.name, c.position.x + c.size.x])
			if c is Label:
				var lbl := c as Label
				if lbl.autowrap_mode == TextServer.AUTOWRAP_OFF and lbl.text.length() > 48 and lbl.size.x > 0.0 and lbl.get_minimum_size().x > 1280.0:
					issues.append("%s: long unwrapped Label %s min_x=%.1f ('%s')" % [tag, lbl.name, lbl.get_minimum_size().x, lbl.text.left(40)])
			elif c is Button:
				var btn := c as Button
				if btn.clip_text and btn.size.x > 0.0 and btn.custom_minimum_size.x <= 0.0 and btn.size.x < 40.0 and btn.text.length() > 8:
					issues.append("%s: clipped tiny Button %s size_x=%.1f" % [tag, btn.name, btn.size.x])
	for ch in node.get_children():
		_audit_controls_recursive(ch, tag, issues)


func _run() -> void:
	print("=== VERIFY DAY 5 10-LANG UI OVERFLOW & COMIC CENTERING ===")
	root.size = Vector2i(1366, 768)

	# 1. Verify all 10 locales load identical key count >= 2075
	LialoI18n.reload_packs()
	var en_cnt := LialoI18n.get_pack_key_count("en")
	_check(en_cnt >= 2075, "EN pack count >= 2075 (got %d)" % en_cnt)
	for lang in ALL_10_LANGS:
		var cnt := LialoI18n.get_pack_key_count(lang)
		_check(cnt == en_cnt, "Locale '%s' key count (%d) == EN (%d)" % [lang, cnt, en_cnt])

	# 2. Verify CLDR pluralization runtime across cs, en, ru + all other languages
	_check(LialoI18n.tr_plural("ui.plural.cards", 1, {}, "ru") == "1 карта", "RU plural 1 карта")
	_check(LialoI18n.tr_plural("ui.plural.cards", 2, {}, "ru") == "2 карты", "RU plural 2 карты")
	_check(LialoI18n.tr_plural("ui.plural.cards", 5, {}, "ru") == "5 карт", "RU plural 5 карт")
	_check(LialoI18n.tr_plural("ui.plural.cards", 21, {}, "ru") == "21 карта", "RU plural 21 карта")
	for lang in ALL_10_LANGS:
		var p3 := LialoI18n.tr_plural("ui.plural.cards", 3, {}, lang)
		_check(p3 != "" and "3" in p3 and not ("ui.plural" in p3), "Plural 3 valid in %s: '%s'" % [lang, p3])

	# 3. Verify LialoTheme.format_card_id("CERVEN_K", lang) across all 10 languages
	var card_titles := {}
	for lang in ALL_10_LANGS:
		var cid := LialoTheme.format_card_id("CERVEN_K", lang)
		_check(cid != "" and cid != "CERVEN_K", "format_card_id('CERVEN_K', '%s') -> '%s'" % [lang, cid])
		card_titles[lang] = cid
	_check(card_titles["de"] != card_titles["en"] and card_titles["ja"] != card_titles["en"] and card_titles["zh_CN"] != card_titles["en"] and card_titles["ko"] != card_titles["en"], "CERVEN_K distinct localized titles in DE/JA/ZH_CN/KO")

	# 4. ComicCutscenePlayer centering, anti-overlap, large_text_mode, and DE/RU/CJK text audit
	var cp := ComicPlayerScript.new() as Control
	cp.set_anchors_preset(Control.PRESET_TOP_LEFT)
	cp.position = Vector2.ZERO
	cp.size = Vector2(1366, 768)
	root.add_child(cp)
	await process_frame

	LialoI18n.set_language("de")
	cp.call("play_scene", "COMIC_PROLOGUE_INTRO", "de", false, false, false)
	await create_timer(0.48).timeout

	var stage := cp.get("_stage_area") as Control
	var pnodes: Array = cp.get("_panel_nodes")
	var folio := cp.get("_folio_ornament") as Control
	_check(stage != null and pnodes.size() == 4, "ComicCutscenePlayer built 4 panels in stage area")
	_check(folio != null and folio.visible, "Folio ornament visible around solo panel 0")

	if stage != null and pnodes.size() >= 2:
		var card0 := pnodes[0]["card"] as PanelContainer
		var stage_w := stage.size.x
		var c0_center := card0.position.x + card0.size.x * 0.5
		_check(absf(c0_center - stage_w * 0.5) <= 25.0, "Panel 0 horizontally centered (center=%.1f vs stage=%.1f)" % [c0_center, stage_w * 0.5])
		_check(card0.size.x >= stage_w * 0.48, "Panel 0 hero width >= 48%% of stage (%.1f vs %.1f)" % [card0.size.x, stage_w])

		# Large text scaling test (use first panel with speech balloon + panel 0 caption)
		var blbl_any: Label = null
		for pn in pnodes:
			var candidate := pn.get("bubble_lbl", null) as Label
			if candidate != null:
				blbl_any = candidate
				break
		var clbl0 := pnodes[0].get("caption_lbl", null) as Label
		_check(blbl_any != null and blbl_any.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "Comic speech balloon uses AUTOWRAP_WORD_SMART")
		_check(clbl0 != null and clbl0.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "Panel 0 caption uses AUTOWRAP_WORD_SMART")
		var en_cap := "1348. The tavern of the Ashen Dealer sleeps above Prague's deepest catacombs."
		_check(clbl0 != null and clbl0.text != "" and clbl0.text != en_cap, "Panel 0 caption localized in DE (got '%s')" % (clbl0.text.left(45) if clbl0 != null else ""))

		cp.call("set_large_text_mode", false)
		var norm_c_sz := clbl0.get_theme_font_size("font_size") if clbl0 != null else 0
		var norm_b_sz := blbl_any.get_theme_font_size("font_size") if blbl_any != null else 0
		cp.call("set_large_text_mode", true)
		var lg_c_sz := clbl0.get_theme_font_size("font_size") if clbl0 != null else 0
		var lg_b_sz := blbl_any.get_theme_font_size("font_size") if blbl_any != null else 0
		_check(lg_c_sz > norm_c_sz and lg_b_sz > norm_b_sz, "set_large_text_mode(true) increases caption (%d->%d) and bubble (%d->%d) font sizes" % [norm_c_sz, lg_c_sz, norm_b_sz, lg_b_sz])
		cp.call("set_large_text_mode", false)

		# Advance to panel 1 and verify non-intersecting base rects
		cp.call("advance_or_finish")
		await create_timer(0.48).timeout
		var r0: Rect2 = pnodes[0]["base_rect"]
		var r1: Rect2 = pnodes[1]["base_rect"]
		_check(not r0.intersects(r1), "After advancing to Panel 1, Panel 0 and Panel 1 base_rects do not intersect")

	cp.call("stop_scene")
	cp.queue_free()
	await process_frame

	# 5. Stress-mount key UI panels under 5 hardest locales (de, ru, zh_CN, ja, ko)
	var layout_issues: Array[String] = []
	var opts := Catalog.load_options()
	for lang in HARD_LOCALES:
		LialoI18n.set_language(lang)
		var prof := Catalog.get_default_profile()

		var host := Control.new()
		host.set_anchors_preset(Control.PRESET_TOP_LEFT)
		host.position = Vector2.ZERO
		host.size = Vector2(1366, 768)
		root.add_child(host)

		var km := KeyRemapModalScript.new() as Control
		km.call("configure", lang, opts.get("keybindings", {}))
		host.add_child(km)

		var db := DeckBuilderScript.new() as Control
		host.add_child(db)
		db.call("setup_builder", prof, lang, {})

		var cdx := CodexPanelScript.new() as Control
		host.add_child(cdx)
		cdx.call("populate", prof, lang)

		var im := InterludeModalScript.new() as Control
		host.add_child(im)
		im.call("open_for_era", "antika", lang, prof)

		var mp := MpLobbyScript.new() as Control
		host.add_child(mp)

		var ped := PeddlerScript.new() as Node
		host.add_child(ped)

		await process_frame
		_audit_controls_recursive(host, lang, layout_issues)

		host.queue_free()
		await process_frame

	_check(layout_issues.is_empty(), "Zero UI layout/overflow issues across DE/RU/ZH_CN/JA/KO (%d issues)" % layout_issues.size())
	for iss in layout_issues:
		print("  LAYOUT ISSUE: " + iss)

	LialoI18n.set_language("cs")
	print("=== VERIFY I18N UI SUMMARY: %d passed, %d failed ===" % [_passed, _fails.size()])
	quit(0 if _fails.is_empty() else 1)
