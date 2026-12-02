extends SceneTree

var _fails := 0

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAIL: " + msg)
		_fails += 1

func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_campaign_g4 exceeded 60s")
		quit(124)
	)
	call_deferred("_run")

func _run() -> void:
	# 1. Full 20-stage progression simulation & monotonic difficulty curve
	var prof := LialoCatalog.get_default_profile()
	var prev_era_boss_traveler := 0
	var prev_era_boss_classic := 0
	for ei in range(LialoCatalog.ERA_ORDER.size()):
		var eid: String = LialoCatalog.ERA_ORDER[ei]
		_assert(LialoCatalog.is_era_unlocked(prof, eid), "Era %s should be unlocked at step %d" % [eid, ei])
		if ei + 1 < LialoCatalog.ERA_ORDER.size():
			var next_eid: String = LialoCatalog.ERA_ORDER[ei + 1]
			_assert(not LialoCatalog.is_era_unlocked(prof, next_eid), "Next era %s must stay locked before %s Boss" % [next_eid, eid])

		var prev_t := 0
		var prev_c := 0
		for st_i in range(4):
			var t_score := LialoCatalog.compute_target_score(eid, st_i, 1, 0, "traveler")
			var c_score := LialoCatalog.compute_target_score(eid, st_i, 1, 0, "classic")
			_assert(t_score > prev_t, "Traveler target must increase (%s st %d: %d <= %d)" % [eid, st_i, t_score, prev_t])
			_assert(c_score > prev_c, "Classic target must increase (%s st %d: %d <= %d)" % [eid, st_i, c_score, prev_c])
			prev_t = t_score
			prev_c = c_score
			LialoCatalog.claim_stage_unlocks(prof, eid, st_i, false)
		_assert(prev_t > prev_era_boss_traveler, "Boss traveler target must increase across eras (%s: %d <= %d)" % [eid, prev_t, prev_era_boss_traveler])
		_assert(prev_c > prev_era_boss_classic, "Boss classic target must increase across eras (%s: %d <= %d)" % [eid, prev_c, prev_era_boss_classic])
		prev_era_boss_traveler = prev_t
		prev_era_boss_classic = prev_c
		prof["era_cleared"][eid] = true

	# All 20 Power Cards & all 13 Relics must be unlocked after clearing all 20 stages
	for pc in LialoCatalog.POWER_CARDS:
		var pid := str(pc.get("id", ""))
		_assert(LialoCatalog.is_power_card_unlocked(prof, pid), "Power Card %s should be unlocked after 20 stages" % pid)
	for rl in LialoCatalog.RELICS:
		var rid := str(rl.get("id", ""))
		_assert(LialoCatalog.is_relic_unlocked(prof, rid), "Relic %s should be unlocked after 20 stages" % rid)

	# 2. Mythic Era shop prestige gating (locked SPEC_ERA_* must never appear in shop offers)
	var fresh := LialoCatalog.get_default_profile()
	for _it in range(40):
		var offers := LialoCatalog.generate_shop_offers(fresh, "en")
		for off in offers:
			var oid := str(off.get("id", ""))
			_assert(not oid.begins_with("SPEC_ERA_"), "Locked Mythic Era card %s leaked into shop!" % oid)

	# 3. City-aware unlock source label
	var lbl_en := LialoCatalog.get_unlock_source_label("SPEC_ERA_RA", "en")
	var lbl_cs := LialoCatalog.get_unlock_source_label("SPEC_ERA_RA", "cs")
	_assert("Giza" in lbl_en and "Boss" in lbl_en, "EN label mismatch: " + lbl_en)
	_assert("Gíza" in lbl_cs and "Bosse" in lbl_cs, "CS label mismatch: " + lbl_cs)

	# 4. RegionalMap25D & PirateOceanMap3D Gold/Progress HUD & deck/shop signals
	var rm := RegionalMap25D.new()
	root.add_child(rm)
	await process_frame
	fresh["gold"] = 345
	fresh["era_stage"]["antika"] = 2
	rm.open_region("antika", fresh, "en")
	_assert(rm._gold_prog_lbl.text == "345g • 3/4", "RegionalMap25D gold/prog label mismatch: " + rm._gold_prog_lbl.text)
	var sig_counts := {"deck": 0, "shop": 0}
	rm.deck_requested.connect(func() -> void: sig_counts["deck"] += 1)
	rm.shop_requested.connect(func() -> void: sig_counts["shop"] += 1)
	rm._deck_btn.emit_signal("pressed")
	rm._shop_btn.emit_signal("pressed")
	_assert(sig_counts["deck"] == 1 and sig_counts["shop"] == 1, "RegionalMap25D deck/shop signals failed")
	rm.queue_free()
	await process_frame

	var pm := PirateOceanMap3D.new()
	root.add_child(pm)
	await process_frame
	fresh["era_cleared"]["objavy"] = true
	pm.open_region("objavy", fresh, "cs")
	_assert(pm._gold_prog_lbl.text == "345g • 4/4 ★", "PirateOceanMap3D gold/prog label mismatch: " + pm._gold_prog_lbl.text)
	pm.deck_requested.connect(func() -> void: sig_counts["deck"] += 1)
	pm.shop_requested.connect(func() -> void: sig_counts["shop"] += 1)
	pm._deck_btn.emit_signal("pressed")
	pm._shop_btn.emit_signal("pressed")
	_assert(sig_counts["deck"] == 2 and sig_counts["shop"] == 2, "PirateOceanMap3D deck/shop signals failed")
	pm.queue_free()
	await process_frame

	if _fails > 0:
		print("VERIFY_CAMPAIGN_G4 FAILED with %d errors" % _fails)
		quit(1)
	else:
		print("VERIFY_CAMPAIGN_G4 PASSED (20-stage simulation, prestige gating, city labels & map HUD OK)")
		quit(0)
