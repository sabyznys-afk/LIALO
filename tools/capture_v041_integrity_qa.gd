extends SceneTree

## Real-GPU OpenGL 3.3 Visual QA Capture for LIALO v0.4.1 (5 checks at 1366x768)
const OUT_DIR := "res://screenshots/v041_integrity"

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const CampaignExpansionData := preload("res://scripts/campaign/campaign_expansion_data.gd")
const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const BattleInspectorScript := preload("res://scripts/battle/battle_inspector_overlay.gd")
const ChronicleToastScript := preload("res://scripts/ui/chronicle_toast_manager.gd")
const ActViEpilogueScript := preload("res://scripts/ui/act_vi_epilogue_modal.gd")
const MpLobbyOverlay := preload("res://scripts/mp/mp_lobby_overlay.gd")
const MpNetworkScript := preload("res://scripts/mp/mp_network.gd")
const MpBattleTable3DScript := preload("res://scripts/mp/mp_battle_table_3d.gd")
const MpConfig := preload("res://scripts/mp/mp_config.gd")

func _init() -> void:
	create_timer(115.0).timeout.connect(func(): quit(124))
	call_deferred("_run_captures")

func _snap(file_name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for _i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	if img != null:
		var abs_path := ProjectSettings.globalize_path(OUT_DIR + "/" + file_name)
		img.save_png(abs_path)
		print("SAVED: " + abs_path)

func _run_captures() -> void:
	root.size = Vector2i(1366, 768)
	LialoI18n.set_language("en")
	var prof := Catalog.get_default_profile()
	prof["gold"] = 280
	prof["faction_reputation"] = {"FAC_BOHEMIAN_GUILD": 70, "FAC_BLACK_LEDGER": 30, "FAC_IRON_CURIA": 35}

	# 1. BattleTable3D Egypt Alternate-Objective HUD (no bar/subtitle clipping!) + Toast notification
	var bt := BattleTable3DScript.new()
	root.add_child(bt)
	var era_eg := {"id": "antika", "name": "Ancient Egypt", "suit": "GULA", "target": 180}
	var deck := {"id": "CERVEN", "name": "Hearts", "back_tex": "res://assets/table/card_back.png"}
	var st_eg := CampaignExpansionData.get_contract("SIDE_ANTIKA_LEDGER")
	st_eg["stage_idx"] = 1
	bt.start_3d_battle(era_eg, deck, false, {"stage_data": st_eg, "target_score": 180, "profile": prof, "language": "en"})
	var toast := ChronicleToastScript.new()
	root.add_child(toast)
	toast._spawn_toast("FACTION STANDING", "The Black Ledger Syndicate (+15 -> +45, Favored)", Color(0.52, 0.92, 0.56))
	await _snap("01_battle_egypt_hud_fixed_and_toast.png")
	toast.queue_free()

	# 2. Act VI Cellar Atmosphere & Post-Boss Epilogue Modal
	var ep := ActViEpilogueScript.new()
	root.add_child(ep)
	ep.open_epilogue(prof, "en")
	await _snap("02_act_vi_epilogue_modal.png")
	ep.queue_free()

	# 3. Post-Match Chronicle Breakdown Overlay (Score, Rule Mod, Telemetry & Net Florins)
	var insp := BattleInspectorScript.new()
	root.add_child(insp)
	insp.show_match_summary(true, {
		"score": 215, "ai_score": 112, "target_score": 180, "best_slam": 74,
		"objective_type": "COMBO_CONTRACT", "objective_completed": true,
		"turns": 6, "combos_played": 3, "bribes_used": 1, "net_gold_delta": 96,
		"rep_deltas": {"FAC_BLACK_LEDGER": 10},
		"lore_unlocked": ["LORE_25"],
		"telemetry_summary": "Turns: 6 | Combos: 3 | Best Slam: 74 pts | Bribes: 1",
		"breakdown": {"base_pts": 92, "class_pts": 48, "resonance_pts": 15, "relic_pts": 22, "infusion_pts": 18, "rule_pts": 20, "mvp_card": "CERVEN_E", "mvp_pts": 64},
	}, "en")
	await _snap("03_post_match_chronicle_breakdown.png")
	insp.queue_free()
	bt.queue_free()
	await process_frame

	# 4. MP Lobby Overlay with Centered Social Modal & Clean [BOT] Badges
	var net := MpNetworkScript.new()
	root.add_child(net)
	net.host_room(24797, "Theodorik", {"cosmetic_title": "Grand Archivist"})
	net.add_test_bot()
	net.add_test_bot()
	net.add_test_bot()
	var ml := MpLobbyOverlay.new()
	ml.configure(net)
	root.add_child(ml)
	ml._render_4_seats(net.lobby_seats, net.room_settings)
	if ml.get("_social_backdrop") is Control:
		ml.call("_refresh_social_popover")
		ml.get("_social_backdrop").visible = true
	await _snap("04_mp_lobby_centered_social_and_bots.png")
	ml.queue_free()

	# 5. MP 3D Arena with Woodcut Shaded Opponents, Raised Labels, King Crown & Centered Card Badges
	var arena := MpBattleTable3DScript.new()
	arena.configure(net)
	root.add_child(arena)
	arena._on_public_state({
		"turn_seat": 1,
		"active_suit": "CERVEN",
		"round_num": 4,
		"pending_draw_stack": 0,
		"turn_timer": 28.0,
		"turn_timeout_sec": 35.0,
		"rule_mode": MpConfig.RULE_CAMPAIGN_VAULT,
		"game_mode": MpConfig.GAME_MODE_KING,
		"crown_seat": 1,
		"crown_turns_held": 3,
		"chaos_invert_turns": 2,
		"seats": [
			{"seat_idx": 0, "peer_id": 1, "name": "Theodorik", "cosmetic_title": "Grand Archivist", "team_id": 0, "is_king": false, "alive": true, "hp": 110, "max_hp": 120, "shields": 15, "gold": 40, "hand_count": 5, "deck_count": 26, "character_id": "CHAR_GUILLOTINE", "sword_skin": "SWORD_RUNE", "color": Color(0.92, 0.34, 0.34), "mist_cloaked": false, "revealed_cards": []},
			{"seat_idx": 1, "peer_id": -1, "name": "Baron Černý", "cosmetic_title": "Arena Victor", "team_id": 1, "is_king": true, "alive": true, "hp": 102, "max_hp": 120, "shields": 15, "gold": 55, "hand_count": 4, "deck_count": 28, "character_id": "CHAR_MONARCH", "sword_skin": "SWORD_SOLAR", "color": Color(0.95, 0.78, 0.28), "mist_cloaked": false, "revealed_cards": []},
			{"seat_idx": 2, "peer_id": -2, "name": "Sestra Mlh", "cosmetic_title": "Storm Corsair", "team_id": 2, "is_king": false, "alive": true, "hp": 96, "max_hp": 120, "shields": 10, "gold": 32, "hand_count": 5, "deck_count": 25, "character_id": "CHAR_MISTBLADE", "sword_skin": "SWORD_ABYSS", "color": Color(0.55, 0.42, 0.92), "mist_cloaked": false, "revealed_cards": []},
		],
	})
	arena._on_private_hand(0, [
		{"suit": "CERVEN", "rank": "7", "pts": 7, "edition": "KNIGHT"},
		{"suit": "GULA", "rank": "E", "pts": 20, "edition": "MAGE"},
		{"suit": "ZELEN", "rank": "K", "pts": 18, "edition": "THIEF"},
		{"suit": "ZALUD", "rank": "D", "pts": 12, "edition": "MERCHANT"},
	], [], {})
	await _snap("05_mp_arena_woodcut_king_and_badges.png")
	net.leave_room(false)
	arena.queue_free()
	net.queue_free()
	await process_frame

	print("CAPTURE_V041_QA_DONE")
	quit(0)
