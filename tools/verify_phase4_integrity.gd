extends SceneTree
## Phase 4 Runtime Integrity, Official Suit Identity, Prehistoric 5x Expansion & Rome Polish Verifier.

const BuildId := preload("res://scripts/core/build_identity.gd")
const SuitReg := preload("res://scripts/core/suit_identity_registry.gd")
const Catalog := preload("res://scripts/lialo_catalog.gd")
const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const Rig3D := preload("res://scripts/battle/character_rig_3d.gd")
const Diorama := preload("res://scripts/ui/regional_env_diorama_25d.gd")
const BridgeBuilder := preload("res://scripts/world/regional_river_bridge_builder.gd")
const RouteNet := preload("res://scripts/world/campaign_route_network.gd")
const Wildlife := preload("res://scripts/world/campaign_ambient_wildlife.gd")

var _pass := 0
var _fail := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("PASS: ", label)
	else:
		_fail += 1
		push_error("FAIL: " + label)

func _init() -> void:
	create_timer(45.0).timeout.connect(func(): quit(124))
	call_deferred("_run")

func _run() -> void:
	var dev_on := Catalog.is_dev_unlock_all_campaigns_enabled()
	print("=== verify_phase4_integrity (dev_unlock=%s) ===" % str(dev_on))

	# 1. Build identity manifest
	var banner := BuildId.format_banner(dev_on)
	_check("LIALO BUILD |" in banner and "GL_COMPATIBILITY" in banner, "BuildIdentity banner valid: " + banner)
	var m := BuildId.get_manifest()
	_check(str(m.get("short_commit", "")).length() >= 7, "Build manifest has short_commit")

	# 2. Official 4 suit emblems & 32 card faces & lobby logo
	for sid in ["CERVEN", "ZELEN", "ZALUD", "GULA"]:
		var hi := SuitReg.get_emblem_path(sid, true)
		var ui := SuitReg.get_emblem_path(sid, false)
		_check(FileAccess.file_exists(hi), "Official 512px suit PNG exists: %s" % hi)
		_check(ResourceLoader.exists(ui), "UI suit PNG exists: %s" % ui)
		_check(SuitReg.get_emblem_tex(sid, false) != null, "SuitIdentityRegistry loads texture for %s" % sid)
		for rk in ["7", "8", "9", "10", "D", "H", "K", "E"]:
			var cp := "res://assets/cards/%s_%s.png" % [sid, rk]
			_check(FileAccess.file_exists(cp), "Card face exists: %s" % cp)
	_check(FileAccess.file_exists("res://assets/lobby/title_lialo.png"), "Lobby title_lialo.png exists")

	# 3. All 10 locales scrubbed of stale '2027'
	var locales := ["en", "cs", "de", "es", "fr", "pt_BR", "ru", "ja", "ko", "zh_CN"]
	for loc in locales:
		var sp := "res://assets/i18n/%s/story.json" % loc
		var txt := FileAccess.get_file_as_string(sp)
		_check(not ("2027" in txt), "Locale %s story.json free of '2027'" % loc)

	# 4. Prehistoric Ukraine 5x expansion, 5 encounters, rock textures, earthy water_bed, sculpted 3D birds
	var prv_encs := Atlas.get_era_encounters("pravek_ua")
	_check(prv_encs.size() == 5, "pravek_ua has 5 functional encounters")
	_check(is_equal_approx(Diorama.PRAVEK_WORLD_W, 100.0) and is_equal_approx(Diorama.PRAVEK_WORLD_D, 66.0), "pravek_ua expanded to 100x66")
	var pal_prv: Dictionary = Diorama.ERA_TERRAIN_PALETTES.get("pravek_ua", {})
	var wb: Color = pal_prv.get("water_bed", Color.BLACK)
	_check(wb.r >= wb.b, "pravek_ua water_bed is earthy loam (not blue marsh): %s" % str(wb))
	_check(ResourceLoader.exists("res://assets/textures/terrain/pravek_steppe_rock_albedo.png"), "pravek_steppe_rock_albedo.png imported")
	_check(ResourceLoader.exists("res://assets/textures/terrain/pravek_steppe_rock_normal.png"), "pravek_steppe_rock_normal.png imported")
	_check(ResourceLoader.exists("res://assets/models/wildlife/prv_steppe_hawk.glb"), "prv_steppe_hawk.glb exists")
	_check(ResourceLoader.exists("res://assets/models/wildlife/prv_woodland_bird.glb"), "prv_woodland_bird.glb exists")

	var w_root := Node3D.new()
	root.add_child(w_root)
	var birds := Wildlife.populate_for_era("pravek_ua", w_root, func(_x, _z): return 0.3, func(_z): return -21.0, [])
	_check(birds.size() >= 8, "pravek_ua spawns >= 8 sculpted wildlife actors (got %d)" % birds.size())
	var hawk_ok := false
	var wbird_ok := false
	for a in birds:
		var n := a.get("node") as Node3D
		if n != null and "prv_steppe_hawk" in n.name:
			hawk_ok = true
		if n != null and "prv_woodland_bird" in n.name:
			wbird_ok = true
	_check(hawk_ok and wbird_ok, "Both prv_steppe_hawk and prv_woodland_bird spawned in pravek_ua")
	w_root.queue_free()

	# 5. Imperial Rome opponent GLBs, completed bridge deck, camera sync method
	var p_flavius := Rig3D.get_profile("rim_flavius")
	var p_caesar := Rig3D.get_profile("rim_caesar")
	_check(str(p_flavius.get("model_glb", "")) == "res://assets/models/opponents/rim_centurion.glb", "rim_flavius uses rim_centurion.glb")
	_check(str(p_caesar.get("model_glb", "")) == "res://assets/models/opponents/rim_caesar.glb", "rim_caesar uses rim_caesar.glb")
	_check(FileAccess.file_exists("res://assets/models/opponents/rim_centurion.glb"), "rim_centurion.glb exists on disk")
	_check(FileAccess.file_exists("res://assets/models/opponents/rim_caesar.glb"), "rim_caesar.glb exists on disk")

	# CompletedBridge must stay visible even when unlocked_max_idx=0 and era_cleared=false
	var br_host := Node3D.new()
	br_host.set_meta("unlock_stage_idx", 9)
	var br_comp := Node3D.new(); br_comp.name = "CompletedBridge"; br_comp.visible = false
	var br_ucon := Node3D.new(); br_ucon.name = "UnderConstructionBridge"; br_ucon.visible = true
	br_host.add_child(br_comp)
	br_host.add_child(br_ucon)
	BridgeBuilder.apply_bridge_progress(br_host, 0, false)
	_check(br_comp.visible == true and br_ucon.visible == false, "CompletedBridge always visible on Rome crossing")
	br_host.free()

	var d_inst := Diorama.new()
	_check(d_inst.has_method("sync_camera_now"), "RegionalEnvDiorama25D exposes sync_camera_now()")
	d_inst.free()

	# 6. Direct Dev Unlock verification on fresh profile (never mutates profile!)
	var fresh := {"era_cleared": {}, "era_encounter_idx": {}}
	var snap := str(fresh)
	if dev_on:
		_check(Catalog.is_demo_era_unlocked(fresh, "antika") == true, "[DEV ON] fresh save unlocks Egypt")
		_check(Catalog.is_demo_era_unlocked(fresh, "rim") == true, "[DEV ON] fresh save unlocks Rome")
		_check(Atlas.is_encounter_unlocked(fresh, "antika", 5) == true, "[DEV ON] Egypt mid-encounter unlocked")
		_check(Atlas.is_encounter_unlocked(fresh, "rim", 9) == true, "[DEV ON] Rome boss encounter unlocked")
	else:
		_check(Catalog.is_demo_era_unlocked(fresh, "pravek_ua") == true, "[DEV OFF] fresh save unlocks Prehistory")
		_check(Catalog.is_demo_era_unlocked(fresh, "antika") == false, "[DEV OFF] fresh save locks Egypt")
		_check(Catalog.is_demo_era_unlocked(fresh, "rim") == false, "[DEV OFF] fresh save locks Rome")
	_check(str(fresh) == snap, "Unlock check never mutates fresh profile")

	# 7. Opening comic audio guard + tall console ref
	_check(FileAccess.file_exists("res://assets/story/design/time_machine_observatory_ref.png"), "Tall time machine ref exists")
	var cp_txt := FileAccess.get_file_as_string("res://scripts/ui/comic_cutscene_player.gd")
	_check("vo_candidates" in cp_txt and "_is_fullscreen_cinema" in cp_txt, "ComicCutscenePlayer has VO discovery & fullscreen SFX guard")

	print("PHASE4_INTEGRITY_VERIFY: passed=%d failed=%d dev_unlock=%s" % [_pass, _fail, str(dev_on)])
	quit(0 if _fail == 0 else 1)
