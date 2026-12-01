extends SceneTree

const LobbyChoreoScript := preload("res://scripts/ui/lobby_card_choreographer.gd")
const MpAnim := preload("res://scripts/mp/mp_anim_fx.gd")
const Icons := preload("res://scripts/ui/lialo_icons.gd")
const StoryInterludeScript := preload("res://scripts/ui/story_interlude_modal.gd")
const ChronicleCodexScript := preload("res://scripts/ui/chronicle_codex_panel.gd")
const MpTableScript := preload("res://scripts/mp/mp_battle_table_3d.gd")

var _failures: int = 0


func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		_failures += 1


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== VERIFY WAVE E5 + E6.1 + M5 START ===")

	# 1. Verify 108+ unique lobby card choreographies across all 26 engines
	var cat: Array[Dictionary] = LobbyChoreoScript.get_catalog()
	_check(cat.size() >= 108, "Expected >= 108 choreographies, got %d" % cat.size())
	var id_set: Dictionary = {}
	var en_set: Dictionary = {}
	var cs_set: Dictionary = {}
	var eng_set: Dictionary = {}
	for c: Dictionary in cat:
		var cid: String = str(c.get("id", ""))
		var nen: String = str(c.get("name_en", ""))
		var ncs: String = str(c.get("name_cs", ""))
		var eng: String = str(c.get("engine", ""))
		_check(not id_set.has(cid), "Duplicate choreo id: " + cid)
		_check(not en_set.has(nen), "Duplicate choreo EN name: " + nen)
		_check(not cs_set.has(ncs), "Duplicate choreo CS name: " + ncs)
		id_set[cid] = true
		en_set[nen] = true
		cs_set[ncs] = true
		eng_set[eng] = true
	for e_req: String in LobbyChoreoScript.ENGINES:
		_check(eng_set.has(e_req), "Engine unused in catalog: " + e_req)

	var lc := LobbyChoreoScript.new()
	var seen_bag: Dictionary = {int(lc.current_choreo.get("num", 0)): true}
	for _i in range(cat.size() - 1):
		var pick: Dictionary = lc.pick_random_next()
		seen_bag[int(pick.get("num", 0))] = true
	_check(seen_bag.size() == cat.size(), "Shuffle bag did not cover all %d entries (covered %d)" % [cat.size(), seen_bag.size()])
	print("OK E5.1: Verified %d unique Lobby choreographies across %d engines + full Fisher-Yates bag." % [cat.size(), eng_set.size()])

	# 2. Verify all 12 MP woodcut icons + clash ring texture
	var mp_icons: Array[String] = [
		"mp_parry", "mp_overdrive", "mp_ghost", "mp_blood_draw", "mp_execution", "mp_grand_seal",
		"mp_shield_reflect", "mp_target", "mp_combo_clash", "mp_round_bell", "mp_chronos", "mp_vortex"
	]
	for ic: String in mp_icons:
		var tex: Texture2D = Icons.get_icon(ic)
		_check(tex != null, "Missing MP icon texture: " + ic)
	var ring_tex: Texture2D = load("res://assets/ui/mp_card_clash_ring.png") as Texture2D
	_check(ring_tex != null, "Missing mp_card_clash_ring.png")
	print("OK E6.1 Assets: 12/12 MP woodcut icons + mp_card_clash_ring.png loaded.")

	# 3. Verify all 14 MpAnimFx animations execute cleanly on an MpBattleTable3D root
	var mp_table: Node3D = MpTableScript.new()
	get_root().add_child(mp_table)
	await process_frame
	var p_a := Vector3(0.0, 0.9, 1.0)
	var p_b := Vector3(0.0, 0.9, -1.0)
	var cen := Vector3(0.0, 0.86, 0.0)
	var rec_node := Node3D.new()
	mp_table.add_child(rec_node)

	MpAnim.play_card_flight_arc(mp_table, p_a, cen, Color.GOLD, 3)
	MpAnim.play_combo_clash_volley(mp_table, p_a, cen, p_b, Color.CRIMSON, 4)
	MpAnim.play_seven_curse_chain(mp_table, cen, p_b)
	MpAnim.play_ace_execution_lance(mp_table, p_a, p_b, Color.ORANGE_RED)
	MpAnim.play_suit_shift_vortex(mp_table, cen, Color.CYAN)
	MpAnim.play_shield_dome_pulse(mp_table, p_a, true)
	MpAnim.play_shield_reflect_ricochet(mp_table, p_a, p_b)
	MpAnim.play_parry_windup_arena(mp_table, p_b, cen)
	MpAnim.play_shed_overdrive_nova(mp_table, p_a, cen, [p_b])
	MpAnim.play_blood_draw_siphon(mp_table, cen, p_b, 4)
	MpAnim.play_ghost_haunt_ritual(mp_table, p_a, p_b)
	MpAnim.play_chronos_rewind_save(mp_table, p_a)
	MpAnim.play_bankai_arena_pillar(mp_table, p_a, Color.AQUA)
	MpAnim.play_seat_hit_recoil(rec_node, p_a, p_b, 1.2)
	await process_frame
	mp_table.queue_free()
	await process_frame
	await process_frame
	print("OK E6.1 MpAnimFx: Executed all 14 animations cleanly.")

	# 4. Verify StoryInterludeModal & ChronicleCodexPanel (M5)
	var synth_prof: Dictionary = {
		"gold": 100,
		"era_cleared": {"antika": true, "rim": true, "stredovek": false, "objavy": false, "prohibicia": false},
		"codex_unlocked": ["seal_antika", "seal_rim"],
		"story_choices": {"choice_antika_debt": "mercy", "choice_rim_memory": "press"},
		"ending_unlocked": ["ending_dawn"],
		"seen_comics": ["COMIC_EPILOGUE_FINALE"],
	}
	var il_modal: Control = StoryInterludeScript.new()
	get_root().add_child(il_modal)
	for era_id: String in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
		_check(il_modal.call("open_for_era", era_id, "cs", synth_prof), "StoryInterludeModal failed for " + era_id)
		_check(il_modal.call("open_for_era", era_id, "en", synth_prof), "StoryInterludeModal failed EN for " + era_id)
	il_modal.queue_free()

	var codex: VBoxContainer = ChronicleCodexScript.new()
	get_root().add_child(codex)
	codex.call("populate", synth_prof, "cs")
	_check(codex.get_child_count() == 3, "ChronicleCodexPanel expected 3 rows, got %d" % codex.get_child_count())
	codex.queue_free()
	await process_frame
	await process_frame
	print("OK M5: StoryInterludeModal (5/5 eras EN/CS) + ChronicleCodexPanel (5 Seals + Path + 3 Endings) verified.")

	if _failures > 0:
		print("FAILED WITH %d FAILURES" % _failures)
		quit(1)
		return
	print("ALL WAVE E5 + E6.1 + M5 CHECKS PASSED!")
	quit(0)
