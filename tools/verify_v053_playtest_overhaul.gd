extends SceneTree

## LIALO v0.5.3 Owner Playtest Visual & Gameplay Overhaul Verification Suite
## Validates:
## 1. Phase A HUD & YOUR TURN purity (zero sun/counters/instruction clutter)
## 2. Phase B 6-Zone Battle Table transformed-AABB clearance & wager ring anchoring
## 3. Phase B WS6-A/B/C BATTLE MIST real illustrated card art & 3D card medallions
## 4. Phase B PowerCardVfxShowcase durations (battle_fx vs fpv_preview vs Reduced Motion) & SPEC_VAMPIRE pour/drain
## 5. Phase C Illuminated Codex Spread integration in LobbyOptions3D
## 6. Phase D Strictly 2D Connected World Atlas + compact elevated AtlasEraDossier

const BattleTableScript := preload("res://scripts/battle_table_3d.gd")
const ShowcaseScript := preload("res://scripts/battle/power_card_vfx_showcase.gd")
const OptionsScript := preload("res://scripts/lobby_options_3d.gd")
const AtlasScript := preload("res://scripts/ui/global_campaign_atlas_2d.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const UiMotion := preload("res://scripts/ui/ui_motion.gd")
const TavernShiftScript := preload("res://scripts/battle/tavern_reality_shift.gd")

var _passed := 0
var _failed := 0
var _fails: Array[String] = []


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("PASS [%02d]: %s" % [_passed + _failed, label])
	else:
		_failed += 1
		_fails.append(label)
		printerr("FAIL [%02d]: %s" % [_passed + _failed, label])


func _collect_table_local_aabb(node: Node3D, table_inv: Transform3D) -> AABB:
	var result := AABB()
	var has_aabb := false
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var nm := str(mi.name)
			if nm == "ContactShadow" or nm.ends_with("Shadow"):
				continue
			if mi.mesh != null and mi.visible:
				var maabb := mi.mesh.get_aabb()
				var xf := table_inv * mi.global_transform
				var corners: Array[Vector3] = [
					maabb.position,
					maabb.position + Vector3(maabb.size.x, 0, 0),
					maabb.position + Vector3(0, maabb.size.y, 0),
					maabb.position + Vector3(0, 0, maabb.size.z),
					maabb.position + Vector3(maabb.size.x, maabb.size.y, 0),
					maabb.position + Vector3(maabb.size.x, 0, maabb.size.z),
					maabb.position + Vector3(0, maabb.size.y, maabb.size.z),
					maabb.position + maabb.size,
				]
				for c in corners:
					var wc: Vector3 = xf * c
					if not has_aabb:
						result = AABB(wc, Vector3.ZERO)
						has_aabb = true
					else:
						result = result.expand(wc)
		for ch in cur.get_children():
			stack.append(ch)
	return result


func _init() -> void:
	create_timer(60.0).timeout.connect(func():
		printerr("TIMEOUT: verify_v053_playtest_overhaul exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== VERIFY LIALO v0.5.3 PLAYTEST OVERHAUL ===")
	UiMotion.set_reduced_motion(false)

	# 1. BattleTable3D checks (Phase A + Phase B)
	var bt := BattleTableScript.new()
	root.add_child(bt)
	bt.opts_language = "en"
	var era_d := {"id": "stredovek", "boss": "Iron Knight", "border_col": Color(0.76, 0.62, 0.30), "glove_col": Color(0.35, 0.26, 0.20)}
	var test_deck := {"name": "Traveler's Deck", "use_iron": false, "glove_col": Color(0.45, 0.30, 0.18), "border_col": Color(0.85, 0.68, 0.26)}
	bt.call("start_3d_battle", era_d, test_deck, false, {
		"player_gold": 120,
		"wager_type": "GOLD",
		"campaign_difficulty": "traveler",
		"active_relics": ["REL_ROYAL"],
		"active_table_relics": ["TRELIC_EMBER"],
		"stage_data": {"stage_idx": 0, "stage_name": "Kutna Hora"},
	})
	await process_frame
	await process_frame

	# Phase A HUD purity
	bt.call("_flash_turn_toast", "YOUR TURN", "", Color(1.0, 0.84, 0.34), 1.5, false)
	_check(bt.turn_banner_lbl != null and bt.turn_banner_lbl.text == "YOUR TURN", "Turn toast displays strictly YOUR TURN")
	_check(bt.turn_banner_sub_lbl == null or not bt.turn_banner_sub_lbl.visible, "Turn banner sub-counters hidden on YOUR TURN")
	_check(bt._turn_emblem_icon == null or not bt._turn_emblem_icon.visible, "Sun emblem hidden from YOUR TURN banner")
	_check(bt.turn_ornament_ctrl == null or not bt.turn_ornament_ctrl.visible, "Bisecting ornament line hidden from YOUR TURN banner")
	_check(bt.bottom_left_status_pill != null and bt.bottom_left_status_pill.anchor_bottom == 0.0 and bt.bottom_left_status_pill.offset_top >= 150.0, "Status pill relocated out of bottom-left corner")
	_check(bt.quick_play_btn != null and bt.quick_play_btn.text == "[W]", "Play action button stripped of redundant tutorial prose")
	_check(bt.quick_draw_btn != null and bt.quick_draw_btn.text == "[S]", "Draw action button stripped of redundant tutorial prose")
	_check(bt.quick_peek_btn != null and bt.quick_peek_btn.text == "", "Peek action button uses compact icon without prose")

	# Phase B lighting sanity
	_check(bt.gfx_env != null and bt.gfx_env.ambient_light_energy >= 0.55, "Tavern world ambient energy lifted (>= 0.55)")
	_check(bt.find_child("TavernRightArchFillLight", true, false) != null, "TavernRightArchFillLight spawned cleanly")

	# Phase B 6-Zone transformed AABB tabletop collision check
	var era_props := bt.get_node_or_null("EraStoryPropsRoot")
	_check(era_props == null or era_props.get_child_count() == 0, "EraStoryPropsRoot spawns zero colliding primitive props")

	var prop_defs := [
		{"id": "draw_deck", "node": bt.draw_deck_root},
		{"id": "discard", "node": bt.discard_pile_root},
		{"id": "puf_phial", "node": bt.magic_puf_bottle},
		{"id": "player_sword", "node": bt.player_sword_root},
		{"id": "opp_sword", "node": bt.opp_sword_root},
		{"id": "opp_phial", "node": bt.opp_phial_node},
		{"id": "opp_relic", "node": bt.opp_relic_node},
		{"id": "coins", "node": bt.tavern_coins_root},
		{"id": "dice", "node": bt.tavern_dice_root},
		{"id": "mug", "node": bt.tavern_mug_root},
		{"id": "bell", "node": bt.tavern_bell_root},
		{"id": "pot_chips", "node": bt.table_pot_chips_root},
		{"id": "tray", "node": bt.get_node_or_null("RelicAltarTray")},
	]
	var table_inv := bt.global_transform.affine_inverse()
	var aabbs := {}
	for pd in prop_defs:
		var nd := pd["node"] as Node3D
		if is_instance_valid(nd) and nd.visible:
			aabbs[str(pd["id"])] = _collect_table_local_aabb(nd, table_inv)

	var support_whitelist := {
		"coins|tray": true, "tray|coins": true,
		"dice|tray": true, "tray|dice": true,
		"coins|dice": false,
	}
	var collisions: Array[String] = []
	var keys := aabbs.keys()
	for i in range(keys.size()):
		for j in range(i + 1, keys.size()):
			var ka := str(keys[i])
			var kb := str(keys[j])
			var pair := ka + "|" + kb
			if bool(support_whitelist.get(pair, false)):
				continue
			var a: AABB = aabbs[ka]
			var b: AABB = aabbs[kb]
			# Shrink slightly by 4mm tolerance for grazing bounds
			var a_s := a.grow(-0.004)
			var b_s := b.grow(-0.004)
			if a_s.size.x > 0 and b_s.size.x > 0 and a_s.intersects(b_s):
				collisions.append("%s(%s..%s) vs %s(%s..%s)" % [ka, a.position, a.end, kb, b.position, b.end])
	_check(collisions.is_empty(), "Zero unintended tabletop AABB intersections (%s)" % [", ".join(collisions)])

	# Wager ring anchoring check
	bt.set_duel_wager("GOLD", true)
	if is_instance_valid(bt.wager_3d_ring) and is_instance_valid(bt.tavern_coins_root):
		var d_gold := bt.wager_3d_ring.position.distance_to(bt.tavern_coins_root.position)
		_check(d_gold < 0.06, "Wager ring anchors under tavern_coins_root on GOLD bet (d=%.3f)" % d_gold)
	bt.set_duel_wager("SWORD", true)
	if is_instance_valid(bt.wager_3d_ring) and is_instance_valid(bt.player_sword_root):
		var d_sword := bt.wager_3d_ring.position.distance_to(bt.player_sword_root.position)
		_check(d_sword < 0.06, "Wager ring anchors under player_sword_root on SWORD bet (d=%.3f)" % d_sword)

	# WS6-A BATTLE MIST real card art check
	bt.call("_open_mist_guess_modal", {"suit": "CERVEN", "rank": "K"})
	var mist_ok := (bt.mist_guess_btn_rows.size() == 4)
	for row in bt.mist_guess_btn_rows:
		var art := row.get("art") as TextureRect
		if art == null or art.texture == null:
			mist_ok = false
	_check(mist_ok, "BATTLE MIST modal mounts real illustrated playing card textures on all 4 options")

	bt.queue_free()
	await process_frame

	# 2. PowerCardVfxShowcase checks (timings, Reduced Motion, SPEC_VAMPIRE pour/drain, cleanup)
	var sh := ShowcaseScript.new()
	var rs := TavernShiftScript.new()
	sh.set_reality_shift_controller(rs)
	root.add_child(sh)
	sh.setup_battle_fx(Vector3.ZERO, Vector3(0, 0, -1), "SPEC_VAMPIRE", false)
	var b_dur := float(sh.get_active_duration())
	_check(b_dur >= 1.70 and b_dur <= 2.10, "battle_fx duration compressed cleanly to %.2fs [1.70..2.10]" % b_dur)

	sh.call("_apply_animation_state", b_dur * 0.45) # Pour stage (~2.75s base_t)
	var v_tilt := sh._hero_3d_root.rotation_degrees.x if is_instance_valid(sh._hero_3d_root) else 0.0
	var fill_mid := float(sh._fluid_mat.get_shader_parameter("fill_amount")) if sh._fluid_mat != null else -1.0
	_check(v_tilt >= 45.0, "SPEC_VAMPIRE physically tilts chalice to pour (x=%.1f deg)" % v_tilt)
	_check(fill_mid >= 0.0 and fill_mid < 0.85, "SPEC_VAMPIRE fluid level drains during pour (fill=%.2f)" % fill_mid)
	_check(sh._siphon_orbs.size() > 0 and sh._bats.size() > 0 and sh._siphon_ribbons_mesh != null, "SPEC_VAMPIRE preserves siphon orbs, bats & siphon ribbons")

	sh.call("_apply_animation_state", b_dur * 0.90)
	var fill_end := float(sh._fluid_mat.get_shader_parameter("fill_amount")) if sh._fluid_mat != null else 1.0
	_check(fill_end <= 0.15, "SPEC_VAMPIRE empties chalice by resolution (fill=%.2f)" % fill_end)

	UiMotion.set_reduced_motion(true)
	var rm_dur := float(sh.get_active_duration())
	_check(rm_dur <= 0.65, "Reduced Motion compresses showcase duration to %.2fs (<= 0.65s)" % rm_dur)
	UiMotion.set_reduced_motion(false)

	sh.setup_fpv_preview(null, null, false, "SPEC_ORACLE")
	var fpv_dur := float(sh.get_active_duration())
	_check(fpv_dur >= 5.80 and fpv_dur <= 6.40, "FPV preview preserves cinematic %.2fs showcase [5.80..6.40]" % fpv_dur)

	sh.queue_free()
	await process_frame

	# 3. LobbyOptions3D Codex spread check
	var LialoTheme := preload("res://scripts/ui/lialo_theme.gd")
	var opts := OptionsScript.new()
	root.add_child(opts)
	opts.setup(LialoTheme.display_font(), LialoTheme.body_font())
	opts.open_3d()
	await process_frame
	var codex_book := opts.find_child("MedievalCodexBook", true, false) as Control
	_check(is_instance_valid(codex_book) and codex_book.custom_minimum_size == Vector2(1040, 516), "LobbyOptions3D mounts 1040x516 MedievalCodexBook")
	_check(opts._codex_spread_tex != null, "LobbyOptions3D loaded codex_open_spread.png cleanly")
	opts.queue_free()
	await process_frame

	# 4. GlobalCampaignAtlas2D strictly-2D world map check
	var atlas := AtlasScript.new()
	root.add_child(atlas)
	atlas.size = Vector2(1366, 768)
	atlas.open_atlas(Catalog.get_default_profile(), "en")
	await process_frame
	var has_3d := false
	var st_nodes: Array[Node] = [atlas]
	while not st_nodes.is_empty():
		var cur := st_nodes.pop_back() as Node
		if cur is Node3D or cur is SubViewport:
			has_3d = true
			break
		for c in cur.get_children():
			st_nodes.append(c)
	_check(not has_3d, "GlobalCampaignAtlas2D contains zero Node3D/SubViewport nodes (strictly 2D)")
	var tex_path := str(atlas.get_meta("parchment_source_path", atlas._parchment_tex.resource_path if atlas._parchment_tex != null else ""))
	_check(atlas._parchment_tex != null and tex_path.ends_with("world_chronicle_map_2d.png"), "GlobalCampaignAtlas2D uses world_chronicle_map_2d.png (%s)" % tex_path)
	var dos := atlas._dossier_panel
	_check(dos != null and dos.custom_minimum_size.y <= 92.0 and absf(dos.offset_bottom) >= 36.0, "AtlasEraDossier is compact (h=%.0f) and elevated (bottom=%.0f)" % [dos.custom_minimum_size.y if dos else 0.0, dos.offset_bottom if dos else 0.0])
	_check(atlas._dossier_desc_lbl != null and not atlas._dossier_desc_lbl.visible, "AtlasEraDossier hides multi-line description prose")
	_check(atlas._era_btns.size() == 5, "GlobalCampaignAtlas2D mounts 5 geographic Era pins")
	atlas.queue_free()
	await process_frame

	print("=== VERIFY v0.5.3 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
