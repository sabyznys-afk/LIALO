extends SceneTree

const OUT_DIR := "res://screenshots/v040_expansion"

const Catalog := preload("res://scripts/lialo_catalog.gd")
const LialoI18n := preload("res://scripts/core/lialo_i18n.gd")
const LoreCodexData := preload("res://scripts/campaign/lore_codex_data.gd")
const ChronicleCodexPanel := preload("res://scripts/ui/chronicle_codex_panel.gd")
const TavernEventModal := preload("res://scripts/ui/tavern_event_modal.gd")
const RegionalMap25D := preload("res://scripts/ui/regional_map_25d.gd")
const MpLobbyOverlay := preload("res://scripts/mp/mp_lobby_overlay.gd")
const MpNetworkScript := preload("res://scripts/mp/mp_network.gd")
const LialoTheme := preload("res://scripts/ui/lialo_theme.gd")

func _init() -> void:
	create_timer(110.0).timeout.connect(func(): quit(124))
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

func _build_rich_profile() -> Dictionary:
	var p := Catalog.get_default_profile()
	p["gold"] = 250
	p["tutorial_done"] = true
	p["era_stage"] = {"antika": 2, "rim": 2, "stredovek": 1, "objavy": 1}
	p["city_stars"] = {
		"antika_0": [true, true, false],
		"antika_1": [true, false, false],
		"rim_0": [true, false, false],
	}
	p["unlocked_lore"] = [
		"LORE_ZERO_INK", "LORE_IRON_QUILL", "LORE_ALEXANDRIA_ASH",
		"LORE_KARNAK_LEDGER", "LORE_SUBURRA_CHALK", "LORE_PRAGUE_BARGE",
	]
	p["faction_reputation"] = {
		"FAC_IRON_QUILL": 35,
		"FAC_GUILD_CARTOGRAPHERS": 42,
		"FAC_OUROBOROS_SYNDICATE": -15,
		"FAC_KORSARS": 20,
		"FAC_SCRIBE_BROTHERHOOD": 10,
	}
	p["unlocked_achievements"] = ["ACH_FIRST_SEAL", "ACH_LORE_SEEKER", "ACH_RULE_BREAKER", "ACH_MP_VETERAN"]
	p["completed_side_missions"] = ["SIDE_ANTIKA_LEDGER"]
	p["campaign_events_seen"] = ["EVT_ANTIKA_ASH_LIBRARIAN"]
	p["npc_memory"] = {"barnabas_deal": "golden_tributary", "vaelen_met": "settled_fairly"}
	return p

func _run_captures() -> void:
	root.size = Vector2i(1366, 768)
	LialoI18n.set_language("en")
	var prof := _build_rich_profile()

	# 1. Chronicle Codex Panel (4 tabs, Factions & Character Dossiers active)
	var codex_wrap := PanelContainer.new()
	codex_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	LialoTheme.apply_panel(codex_wrap, Color(0.06, 0.045, 0.035, 1.0), LialoTheme.BORDER_GOLD, 3, 0, 28, 22)
	root.add_child(codex_wrap)
	var codex_scroll := ScrollContainer.new()
	codex_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	codex_wrap.add_child(codex_scroll)
	var codex := ChronicleCodexPanel.new()
	codex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_scroll.add_child(codex)
	codex.populate(prof, "en")
	codex.set_active_tab(2)
	await _snap("01_codex_factions_and_lore.png")
	codex_wrap.queue_free()
	await process_frame

	# 2. Tavern Event Modal (Barnabas on the Swan Barge with live NPC memory callback)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.055, 0.04, 0.032, 1.0)
	root.add_child(bg)
	var modal := TavernEventModal.new()
	root.add_child(modal)
	modal.open_event("EVT_STREDOVEK_SWAN_BARGE", prof, "en")
	await _snap("02_tavern_event_barnabas.png")
	modal.queue_free()
	bg.queue_free()
	await process_frame

	# 3. Regional Map 2.5D with Side Contracts Drawer open
	var rm := RegionalMap25D.new()
	root.add_child(rm)
	rm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rm.open_region("antika", prof, "en")
	rm._toggle_contracts_drawer()
	await _snap("03_regional_map_side_contracts.png")
	rm.queue_free()
	await process_frame

	# 4. MP Lobby Overlay with 3rd Rules Row & Friends/Bounties/Titles Popover open
	var mp_net = MpNetworkScript.new()
	root.add_child(mp_net)
	mp_net.host_room(24799, "Theodorik", {})
	mp_net.add_test_bot()
	mp_net.add_test_bot()
	mp_net.add_test_bot()
	var ml := MpLobbyOverlay.new()
	ml.configure(mp_net)
	root.add_child(ml)
	if ml.get("_social_panel") is Control:
		ml.call("_refresh_social_popover")
		ml.get("_social_panel").visible = true
	await create_timer(0.30).timeout
	await _snap("04_mp_lobby_modes_and_social.png")
	mp_net.leave_room(false)
	ml.queue_free()
	mp_net.queue_free()
	await process_frame

	print("CAPTURE_V040_QA_DONE")
	quit(0)
