extends SceneTree
## LIALO v0.4.2 World Identity, Campaign Depth & Player Experience Verification Suite.
## Verifies all M1-M5 engineering guarantees across >= 45 assertions.

const CampaignStopProfiles := preload("res://scripts/campaign/campaign_stop_profiles.gd")
const CampaignEventDirector := preload("res://scripts/campaign/campaign_event_director.gd")
const CharacterRelationshipSystem := preload("res://scripts/campaign/character_relationship_system.gd")
const CampaignExpansionData := preload("res://scripts/campaign/campaign_expansion_data.gd")
const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const EncounterRulesEngine := preload("res://scripts/core/encounter_rules_engine.gd")
const EraEnvironmentDirector := preload("res://scripts/battle/era_environment_director.gd")
const ResourceStreamer := preload("res://scripts/core/resource_streamer.gd")
const MpTransport := preload("res://scripts/mp/mp_transport.gd")
const MpTable := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")
const ChronicleCodexPanel := preload("res://scripts/ui/chronicle_codex_panel.gd")
const Toon := preload("res://scripts/toon_style.gd")

var _failures: Array[String] = []
var _checks_run: int = 0


func _check(cond: bool, msg: String) -> void:
	_checks_run += 1
	if not cond:
		_failures.append(msg)
		push_error("[VERIFY_V042 FAIL] " + msg)


func _initialize() -> void:
	print("=== LIALO v0.4.2 World Identity Verification Suite ===")
	var watchdog := create_timer(60.0)
	watchdog.timeout.connect(func():
		push_error("verify_v042_world_identity timed out at 60s")
		quit(2)
	)
	call_deferred("_run_all")


func _run_all() -> void:
	_test_new_encounter_rules()
	_test_stop_profiles_and_expansion_data()
	_test_event_director_and_relationships()
	_test_bespoke_25d_character_assets()
	_test_era_environment_director()
	await _test_mp_nameplate_layout_multi_res()
	_test_mp_transport_and_invite_uri()
	await _test_lazy_boot_and_streamer()
	await _test_codex_search_and_deck_synergy()

	_check(_checks_run >= 45, "Expected >= 45 verification checks (got %d)" % _checks_run)
	await process_frame
	if _failures.is_empty():
		print("ALL_V042_WORLD_IDENTITY_PASS (%d checks, 0 failures)" % _checks_run)
		quit(0)
	else:
		print("V042_WORLD_IDENTITY_FAILED: %d failure(s)" % _failures.size())
		for f in _failures:
			print("  - " + f)
		quit(1)


func _test_new_encounter_rules() -> void:
	_check(EncounterRulesEngine.get_all_rule_ids().size() == 17, "Expected 17 encounter rules in EncounterRulesEngine")

	# 1. NILE_FLOOD_CYCLE: odd Hearts -> +14 chips; even Bells -> +5 Fl
	var r_nile_odd := EncounterRulesEngine.evaluate_play_rules("NILE_FLOOD_CYCLE", [{"suit": "CERVEN", "rank": "7"}], {"round_num": 1})
	_check(int(r_nile_odd["bonus_chips"]) == 14, "NILE_FLOOD_CYCLE odd Hearts grants +14 chips")
	var r_nile_even := EncounterRulesEngine.evaluate_play_rules("NILE_FLOOD_CYCLE", [{"suit": "GULA", "rank": "8"}], {"round_num": 2})
	_check(int(r_nile_even["gold_delta"]) == 5, "NILE_FLOOD_CYCLE even Bells grants +5 Fl")

	# 2. BOSPORUS_TOLL: rotating suit rebates +6 Fl/+18 pts; 3x repeat -> -4 Fl
	var r_bosp_rot := EncounterRulesEngine.evaluate_play_rules("BOSPORUS_TOLL", [{"suit": "ZELEN", "rank": "9"}], {"last_suit": "CERVEN", "repeat_suit_streak": 0})
	_check(int(r_bosp_rot["gold_delta"]) == 6 and int(r_bosp_rot["bonus_chips"]) == 18, "BOSPORUS_TOLL rotation grants +6 Fl and +18 chips")
	var r_bosp_tax := EncounterRulesEngine.evaluate_play_rules("BOSPORUS_TOLL", [{"suit": "CERVEN", "rank": "9"}], {"last_suit": "CERVEN", "repeat_suit_streak": 2})
	_check(int(r_bosp_tax["gold_delta"]) == -4, "BOSPORUS_TOLL 3rd repeated suit levies -4 Fl duty")

	# 3. TOURNEY_CHIVALRY: Jack -> +14 chips & +1 Shield; solo 7 -> -12 chips
	var r_chiv_j := EncounterRulesEngine.evaluate_play_rules("TOURNEY_CHIVALRY", [{"suit": "ZALUD", "rank": "D"}], {"round_num": 1})
	_check(int(r_chiv_j["bonus_chips"]) == 14 and int(r_chiv_j["player_shield_delta"]) == 1, "TOURNEY_CHIVALRY Jack grants +14 Honor & +1 Shield")
	var r_chiv_7 := EncounterRulesEngine.evaluate_play_rules("TOURNEY_CHIVALRY", [{"suit": "CERVEN", "rank": "7"}], {"round_num": 1})
	_check(int(r_chiv_7["bonus_chips"]) == -12, "TOURNEY_CHIVALRY solo 7 penalizes -12 chips")

	# 4. POWDER_KEG_FUSE: 5th card detonates (+28 chips, -1 AI shield, -1 AI HP)
	var r_keg_4 := EncounterRulesEngine.evaluate_play_rules("POWDER_KEG_FUSE", [{"suit": "CERVEN", "rank": "10"}], {"cards_played_total": 3})
	_check(not bool(r_keg_4["keg_detonated"]), "POWDER_KEG_FUSE Card #4 must not detonate")
	var r_keg_5 := EncounterRulesEngine.evaluate_play_rules("POWDER_KEG_FUSE", [{"suit": "CERVEN", "rank": "10"}], {"cards_played_total": 4})
	_check(bool(r_keg_5["keg_detonated"]) and int(r_keg_5["bonus_chips"]) == 28 and int(r_keg_5["ai_shield_delta"]) == -1 and int(r_keg_5["ai_hp_delta"]) == -1, "POWDER_KEG_FUSE Card #5 detonates (+28 chips, -1 AI shield/HP)")

	# 5. SPEAKEASY_CONTRABAND: 8s/THIEF -> +8 Fl/+20 pts; gold > 120 round start -> +1 AI shield
	var r_spk_play := EncounterRulesEngine.evaluate_play_rules("SPEAKEASY_CONTRABAND", [{"suit": "GULA", "rank": "8", "edition": "THIEF"}], {"round_num": 1})
	_check(int(r_spk_play["gold_delta"]) == 8 and int(r_spk_play["bonus_chips"]) == 20, "SPEAKEASY_CONTRABAND 8/THIEF smuggles +8 Fl & +20 chips")
	var r_spk_rnd := EncounterRulesEngine.step_round_rule("SPEAKEASY_CONTRABAND", 1, {"gold": 135})
	_check(int(r_spk_rnd["ai_shield_delta"]) == 1, "SPEAKEASY_CONTRABAND >120 Fl round start triggers +1 T-Man Shield")

	# 6. SCRIBES_MARGINALIA: illuminated rank triggers x1.35 surge +12 chips
	var lit_r1 := EncounterRulesEngine.get_illuminated_rank(1)
	var r_marg := EncounterRulesEngine.evaluate_play_rules("SCRIBES_MARGINALIA", [{"suit": "CERVEN", "rank": lit_r1}], {"round_num": 1})
	_check(absf(float(r_marg["score_mult"]) - 1.35) < 0.01 and int(r_marg["bonus_chips"]) == 12, "SCRIBES_MARGINALIA Illuminated Rank strikes x1.35 +12 chips")


func _test_stop_profiles_and_expansion_data() -> void:
	_check(CampaignStopProfiles.STOP_PROFILES.size() == 20, "CampaignStopProfiles defines all 20 main stops")
	for era_id in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		for st_idx in range(4):
			var prof := CampaignStopProfiles.get_stop_profile(era_id, st_idx)
			_check(not prof.is_empty() and String(prof.get("subtitle_en", "")) != "" and String(prof.get("env_preset", "")) != "", "Stop %s:%d has subtitle & env_preset" % [era_id, st_idx])
	var enriched := CampaignStopProfiles.enrich_stage_data("objavy", 0, {"stage_idx": 0, "name": "Queen Anne"}, "en")
	_check(String(enriched.get("encounter_rule", "")) == "POWDER_KEG_FUSE" and String(enriched.get("subtitle_en", "")) != "", "enrich_stage_data attaches POWDER_KEG_FUSE and subtitle on objavy:0")

	var all_contracts := CampaignExpansionData.SIDE_CONTRACTS + CampaignExpansionData.EXTRA_CONTRACTS
	var all_events := CampaignExpansionData.TAVERN_EVENTS + CampaignExpansionData.EXTRA_EVENTS
	_check(CampaignExpansionData.EXTRA_CONTRACTS.size() == 2 and all_contracts.size() == 12, "CampaignExpansionData has 10 base + 2 extra side contracts (got %d)" % all_contracts.size())
	_check(CampaignExpansionData.EXTRA_EVENTS.size() == 4 and all_events.size() == 14, "CampaignExpansionData has 10 base + 4 extra tavern events (got %d)" % all_events.size())


func _test_event_director_and_relationships() -> void:
	var profile := {"gold": 195, "faction_reputation": {"FAC_IRON_CURIA": -30}, "campaign_events_seen": [], "pending_contextual_events": [], "npc_relations": {}}
	var queued := CampaignEventDirector.evaluate_post_duel_triggers(profile, {"era_id": "antika", "stage_idx": 0}, true)
	_check("EVT_ANTIKA_SPECTACLES" in queued, "Stage victory antika:0 auto-queues EVT_ANTIKA_SPECTACLES")
	_check(not ("EVT_REP_CURIA_SUBPOENA" in queued), "FAC_IRON_CURIA <= -25 does NOT leak EVT_REP_CURIA_SUBPOENA into antika")
	_check(not ("EVT_VAELEN_MARGIN_CALL" in queued), "Gold >= 180 does NOT leak EVT_VAELEN_MARGIN_CALL into antika")
	var queued_prv := CampaignEventDirector.evaluate_post_duel_triggers(profile, {"era_id": "pravek_ua", "stage_idx": 0}, true)
	_check(queued_prv.is_empty(), "pravek_ua never receives foreign-era events even with gold >= 180 and bad Curia rep")
	var queued_rim := CampaignEventDirector.evaluate_post_duel_triggers(profile, {"era_id": "rim", "stage_idx": 0}, true)
	_check("EVT_REP_CURIA_SUBPOENA" in queued_rim, "FAC_IRON_CURIA <= -25 auto-queues EVT_REP_CURIA_SUBPOENA in rim")
	_check(not ("EVT_VAELEN_MARGIN_CALL" in queued_rim), "Gold >= 180 does NOT leak EVT_VAELEN_MARGIN_CALL into rim")
	var queued_med := CampaignEventDirector.evaluate_post_duel_triggers(profile, {"era_id": "stredovek", "stage_idx": 0}, true)
	_check("EVT_VAELEN_MARGIN_CALL" in queued_med, "Gold >= 180 in stredovek auto-queues EVT_VAELEN_MARGIN_CALL")
	var peeked := CampaignEventDirector.peek_next_pending_event(profile, "antika")
	_check(String(peeked.get("id", "")) == "EVT_ANTIKA_SPECTACLES", "peek_next_pending_event returns antika contextual event first")
	_check(CampaignEventDirector.peek_next_pending_event(profile, "pravek_ua").is_empty(), "peek_next_pending_event strictly returns empty for pravek_ua when only foreign events are pending")
	CampaignEventDirector.consume_pending_event(profile, "EVT_ANTIKA_SPECTACLES")
	_check(not ("EVT_ANTIKA_SPECTACLES" in profile["pending_contextual_events"]), "consume_pending_event removes resolved event from queue")

	CharacterRelationshipSystem.adjust_affinity(profile, "WEALTHY_BARON", 30, 1, 1, 0)
	var mod_patron := CharacterRelationshipSystem.get_combat_modifiers(profile, "WEALTHY_BARON")
	_check(absf(float(mod_patron["bribe_cost_mult"]) - 0.75) < 0.01 and String(mod_patron["tier_id"]) == "patron", "Patron relationship sets bribe_cost_mult = 0.75")
	var offer_full := EncounterRulesEngine.get_mid_duel_offer("WEALTHY_BARON", {"gold": 200, "bribe_cost_mult": 1.0}, "en")
	var offer_disc := EncounterRulesEngine.get_mid_duel_offer("WEALTHY_BARON", {"gold": 200, "bribe_cost_mult": 0.75}, "en")
	_check(int(offer_disc["cost"]) < int(offer_full["cost"]), "Patron discount lowers mid-duel bribe gold cost (%d < %d)" % [int(offer_disc["cost"]), int(offer_full["cost"])])

	CharacterRelationshipSystem.adjust_affinity(profile, "BUREAUCRAT_FILIBUSTER", -35, 1, 0, 0)
	var mod_grudge := CharacterRelationshipSystem.get_combat_modifiers(profile, "BUREAUCRAT_FILIBUSTER")
	_check(int(mod_grudge["rival_shield_bonus"]) == 1 and int(mod_grudge["grudge_gold_bounty"]) == 18, "Sworn Grudge adds +1 rival shield and +18 Fl bounty")


func _test_bespoke_25d_character_assets() -> void:
	var exp_ids := [
		"exp_barnabas", "exp_vaelen", "exp_ptolemos", "exp_unnamed_scribe",
		"exp_vexillus", "exp_zdislava", "exp_barnacle_bob", "exp_tommy_twohats",
	]
	var seen_hashes := {}
	for cid in exp_ids:
		var base_dir := ProjectSettings.globalize_path("res://assets/characters/25d_multi/%s" % cid)
		var l1_path := "%s/L1_torso.png" % base_dir
		for f in ["L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"]:
			_check(FileAccess.file_exists("%s/%s" % [base_dir, f]), "Bespoke layer exists: %s/%s" % [cid, f])
		var img := Image.load_from_file(l1_path)
		_check(img != null and img.get_width() == 768 and img.get_height() == 1024, "%s L1_torso.png is 768x1024" % cid)
		if img != null:
			_check(img.get_pixel(0, 0).a <= 0.02, "%s L1_torso.png outer border is transparent (alpha=%.2f)" % [cid, img.get_pixel(0, 0).a])
		var raw := FileAccess.get_file_as_bytes(l1_path)
		var digest := Marshalls.raw_to_base64(raw.slice(0, mini(raw.size(), 64)))
		var sha := FileAccess.get_sha256(l1_path)
		_check(sha != "" and not seen_hashes.has(sha) and digest != "", "%s L1_torso.png has distinct SHA-256 (%s)" % [cid, sha.substr(0, 10)])
		seen_hashes[sha] = cid


func _test_era_environment_director() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var env := Environment.new()
	var rim := DirectionalLight3D.new()
	EraEnvironmentDirector.apply_era_atmosphere(env, rim, null, host, "antika", {"env_preset": "antika_vault"})
	var bg_antika := env.background_color
	var props_1 := host.get_node_or_null("EraStoryPropsRoot")
	_check(is_instance_valid(props_1) and props_1.get_child_count() > 0, "EraEnvironmentDirector spawns EraStoryPropsRoot props for antika")

	EraEnvironmentDirector.apply_era_atmosphere(env, rim, null, host, "objavy", {"env_preset": "objavy_cyclone"})
	var bg_objavy := env.background_color
	EraEnvironmentDirector.apply_era_atmosphere(env, rim, null, host, "act_vi", {"env_preset": "act_vi_vault"})
	var bg_act6 := env.background_color
	_check(not bg_antika.is_equal_approx(bg_objavy) and not bg_objavy.is_equal_approx(bg_act6), "Distinct era background_color per era (antika/objavy/act_vi)")

	host.queue_free()
	rim.queue_free()


func _test_mp_nameplate_layout_multi_res() -> void:
	for res in [Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(3440, 1440)]:
		var svp := SubViewport.new()
		svp.size = res
		svp.render_target_update_mode = SubViewport.UPDATE_ONCE
		root.add_child(svp)

		var tbl := MpTable.new()
		tbl.my_seat = 0
		svp.add_child(tbl)
		var long_seats := [
			{"seat_idx": 0, "peer_id": 1, "name": "Host", "is_bot": false, "deck_cfg": {}},
			{"seat_idx": 1, "peer_id": -1, "name": "Prague Alchemist Master #01", "is_bot": true, "deck_cfg": {}},
			{"seat_idx": 2, "peer_id": -2, "name": "Pražský Alchymista Mistr 02", "is_bot": true, "deck_cfg": {}},
			{"seat_idx": 3, "peer_id": -3, "name": "Alexandrian Scribe Baron #3", "is_bot": true, "deck_cfg": {}},
		]
		await process_frame
		if is_instance_valid(tbl.hud_root):
			tbl.hud_root.size = Vector2(res.x, res.y)
		tbl.call("_rebuild_seats_if_needed", long_seats)
		await process_frame
		for si in [1, 2, 3]:
			tbl.call("_sync_seat_nameplate", si, "%s\n20HP 0S • 0Pt" % String(long_seats[si]["name"]), si == 1, true, true)
		tbl.call("_update_seat_nameplates")
		var top_r: Rect2 = tbl.call("get_top_hud_rect")
		for si in [1, 2, 3]:
			var pr: Rect2 = tbl.call("get_seat_nameplate_rect", si)
			_check(pr.size.x >= 140.0 and pr.position.x >= 15.0 and pr.end.x <= float(res.x) - 14.0, "MP Seat %d nameplate stays inside viewport at %dx%d" % [si, res.x, res.y])
			_check(not pr.intersects(top_r), "MP Seat %d nameplate does not intersect top HUD bar at %dx%d" % [si, res.x, res.y])
		svp.queue_free()
		await process_frame


func _test_mp_transport_and_invite_uri() -> void:
	var uri := MpTransport.encode_invite_uri("192.168.10.42", 24567, "KUTNA")
	_check(uri == "LIALO://192.168.10.42:24567/KUTNA", "encode_invite_uri formats LIALO:// URI cleanly")
	var dec := MpTransport.decode_invite_uri(uri)
	_check(bool(dec["valid"]) and String(dec["ip"]) == "192.168.10.42" and int(dec["port"]) == 24567 and String(dec["room_code"]) == "KUTNA", "decode_invite_uri parses IP, port, and room code")
	var st := MpTransport.get_steam_status()
	_check(st.has("available") and String(st.get("reason", "")) != "", "get_steam_status returns honest diagnostic dictionary")
	var srv := MpTransport.create_enet_server(25678, 4)
	_check(bool(srv.get("ok", false)) and srv.get("peer") != null, "MpTransport.create_enet_server opens loopback host socket cleanly")
	if srv.get("peer") != null:
		(srv["peer"] as ENetMultiplayerPeer).close()


func _test_lazy_boot_and_streamer() -> void:
	var root_script := load("res://scripts/downpour_root.gd")
	var app: Node = root_script.new()
	root.add_child(app)
	await process_frame
	await process_frame
	_check(app.get("_battle_3d_inst") == null, "Lazy init: _battle_3d_inst is null right after boot")
	_check(app.get("_regional_map_25d_inst") == null, "Lazy init: _regional_map_25d_inst is null right after boot")
	_check(app.get("_pirate_ocean_map_3d_inst") == null, "Lazy init: _pirate_ocean_map_3d_inst is null right after boot")
	var snap := ResourceStreamer.capture_memory_snapshot()
	_check(float(snap.get("static_mb", 0.0)) > 0.0 and snap.has("tex_cache_count"), "ResourceStreamer.capture_memory_snapshot reports memory & cache metrics")
	# Verify story texture eviction helper removes injected story keys cleanly
	Toon._tex_cache["res://assets/story/_verify_dummy.png"] = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var evicted := ResourceStreamer.on_comic_finished()
	_check(evicted >= 1 and not ("res://assets/story/_verify_dummy.png" in Toon.get_cached_texture_keys()), "ResourceStreamer.on_comic_finished evicts res://assets/story/ cached textures")
	app.queue_free()
	await process_frame


func _test_codex_search_and_deck_synergy() -> void:
	var panel := ChronicleCodexPanel.new()
	root.add_child(panel)
	panel.populate({"unlocked_lore": ["LORE_01", "LORE_14"], "faction_reputation": {}}, "en")
	panel.set_active_tab(1)
	await process_frame
	var total_all := panel.get_visible_card_count()
	_check(total_all >= 20, "Codex shows all lore cards initially (got %d)" % total_all)
	panel.set_era_filter("unlocked")
	var cnt_unlocked := panel.get_visible_card_count()
	_check(cnt_unlocked == 2, "Codex unlocked filter shows exact 2 unlocked entries (got %d)" % cnt_unlocked)
	panel.set_era_filter("all")
	panel.set_search_query("Theodoric")
	var cnt_search := panel.get_visible_card_count()
	_check(cnt_search >= 1 and cnt_search < total_all, "Codex search query 'Theodoric' narrows visible cards (%d < %d)" % [cnt_search, total_all])
	panel.queue_free()
	await process_frame

	var syn := CampaignStopProfiles.get_deck_synergy_summary({
		"selected_build_id": "KNIGHT_IRON",
		"card_editions": {"a": "KNIGHT", "b": "KNIGHT", "c": "MAGE"},
		"custom_cards": ["A", "B"],
		"active_relics": ["R1"],
	}, "en")
	_check(String(syn.get("top_class", "")) == "KNIGHT" and int(syn.get("top_count", 0)) == 2 and "2" in String(syn.get("short_text", "")), "Deck Synergy summary computes dominant class & relics cleanly")
