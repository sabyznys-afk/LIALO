extends SceneTree

const Scoring := preload("res://scripts/scoring_engine.gd")
const ShowcaseScript := preload("res://scripts/battle/power_card_vfx_showcase.gd")

var _fails := 0

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ASSERT FAIL: " + msg)
		_fails += 1

func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_campaign_g3 exceeded 60s")
		quit(124)
	)
	call_deferred("_run")

func _run() -> void:
	var era_cards := ["SPEC_ERA_RA", "SPEC_ERA_AQUILA", "SPEC_ERA_GOLEM", "SPEC_ERA_KRAKEN", "SPEC_ERA_TOMMY"]
	var era_relics := ["REL_ERA_SCARAB", "REL_ERA_LAUREL", "REL_ERA_ASTRONOMICAL", "REL_ERA_COMPASS", "REL_ERA_LEDGER"]

	# 1. Catalog definitions + PNGs + Mythic Era rarity
	_assert(LialoCatalog.POWER_CARDS.size() == 20, "Expected 20 POWER_CARDS, got %d" % LialoCatalog.POWER_CARDS.size())
	_assert(LialoCatalog.RELICS.size() == 13, "Expected 13 RELICS, got %d" % LialoCatalog.RELICS.size())
	for pid in era_cards:
		var pc := LialoCatalog.get_power_card(pid)
		_assert(not pc.is_empty(), "Missing Power Card: " + pid)
		_assert(str(pc.get("rarity", "")) == "Mythic Era", "Card %s must have Mythic Era rarity" % pid)
		var art_p := "res://assets/cards/" + str(pc.get("art_file", ""))
		_assert(ResourceLoader.exists(art_p) and load(art_p) != null, "Card PNG missing/invalid: " + art_p)
	for rid in era_relics:
		var rl := LialoCatalog.get_relic(rid)
		_assert(not rl.is_empty(), "Missing Relic: " + rid)
		var glb_p := str(rl.get("glb", ""))
		_assert(ResourceLoader.exists(glb_p), "Relic GLB missing: " + glb_p)

	# 2. Unlock ladder grants all 5 Mythic Era cards & 5 Era relics
	var prof := LialoCatalog.get_default_profile()
	for eid in LialoCatalog.ERA_ORDER:
		for st_i in range(4):
			LialoCatalog.claim_stage_unlocks(prof, eid, st_i, false)
	for pid in era_cards:
		_assert(LialoCatalog.is_power_card_unlocked(prof, pid), "Ladder should unlock " + pid)
	for rid in era_relics:
		_assert(LialoCatalog.is_relic_unlocked(prof, rid), "Ladder should unlock " + rid)

	# 3. ScoringEngine execution for every new card & relic
	for pid in era_cards:
		var pc := LialoCatalog.get_power_card(pid)
		var card := {"suit": pc["suit"], "rank": "PWR", "power_id": pid, "is_wild": bool(pc.get("wild", false))}
		var ev := Scoring.calculate_hand_score([card], [], [], {"active_suit": "GULA", "lang": "en"})
		_assert(int(ev.get("final_score", 0)) > 0, "ScoringEngine final_score <= 0 for " + pid)
	for rid in era_relics:
		var test_card := {"suit": "GULA", "rank": "K", "power_id": "SPEC_ERA_RA", "is_wild": true}
		var ev := Scoring.calculate_hand_score([test_card, {"suit": "ZELEN", "rank": "10"}], [rid], [], {"active_suit": "ZELEN", "lang": "en"})
		_assert(int(ev.get("final_score", 0)) > 0, "ScoringEngine relic evaluation failed for " + rid)

	# 4. PowerCardVfxShowcase (20/20) & CinematicProfiles (20/20)
	_assert(ShowcaseScript.CARD_META.size() == 20, "CARD_META must have 20 entries")
	_assert(CinematicProfiles.ACTIVE_SPECIAL_CARD_IDS.size() == 20, "ACTIVE_SPECIAL_CARD_IDS must have 20 entries")
	for pid in era_cards:
		_assert(ShowcaseScript.CARD_META.has(pid), "CARD_META missing " + pid)
		_assert(CinematicProfiles.has_special_card_profile(pid), "CinematicProfiles missing " + pid)
		var sh := ShowcaseScript.new()
		root.add_child(sh)
		sh.setup_battle_fx(Vector3.ZERO, Vector3(0.0, 0.0, -2.0), pid)
		await process_frame
		sh.queue_free()
		await process_frame

	if _fails > 0:
		print("VERIFY_CAMPAIGN_G3 FAILED with %d errors" % _fails)
		quit(1)
	else:
		print("VERIFY_CAMPAIGN_G3 PASSED (5 Mythic Era cards, 5 Era relics, Scoring, 20/20 VFX & Cinematics OK)")
		quit(0)
