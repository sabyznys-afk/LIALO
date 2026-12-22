extends SceneTree

## Phase 6 Stage D+E automated verification (headless, fast, zero save mutation).

const BattleTable3DScript := preload("res://scripts/battle_table_3d.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const GraphicsQuality := preload("res://scripts/core/graphics_quality.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const Toon := preload("res://scripts/toon_style.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		push_error("  [FAIL] %s" % msg)


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		push_error("TIMEOUT: verify_phase6_stage_d.gd exceeded 60s")
		quit(124)
	)
	call_deferred("_run")


func _run() -> void:
	print("=== verify_phase6_stage_d.gd ===")
	var bt: BattleTable3D = BattleTable3DScript.new()
	root.add_child(bt)
	await process_frame

	var era_styles := {
		"pravek_ua": 1.0,
		"antika": 2.0,
		"rim": 3.0,
		"stredovek": 0.0,
	}
	for eid in ["pravek_ua", "antika", "rim", "stredovek"]:
		var enc := CampaignEncounterAtlas.get_encounter(eid, 0)
		var era_d := {"id": eid, "name": eid, "boss": "Boss"}
		var loadout := {"stage_data": enc, "target_score": 80, "player_gold": 100, "profile": LialoCatalog.get_default_profile()}
		bt.start_3d_battle(era_d, {"name": "Test Deck", "cards": []}, false, loadout)
		await process_frame
		var expect_key: String = eid if eid in ["pravek_ua", "antika", "rim"] else "tavern"
		_check(bt.active_table_theme_id == expect_key, "Table theme switched to %s (got %s)" % [expect_key, bt.active_table_theme_id])
		var es := float(bt.table_felt_mat.get_shader_parameter("era_style"))
		_check(absf(es - float(era_styles[eid])) < 0.01, "table_felt_mat era_style == %.1f for %s (got %.1f)" % [float(era_styles[eid]), eid, es])

		if eid == "pravek_ua":
			var shell := bt.era_arena_mount.get_node_or_null("ArenaShell_pravek_ua") as Node3D
			_check(shell != null, "Prehistoric arena shell mounted")
			var tav := bt.tavern_arena_shell
			_check(tav != null and not tav.visible, "Tavern shell & medieval rug/floor hidden in Prehistoric arena")
			if shell != null:
				_check(shell.find_child("PravekCampEmbers", true, false) is GPUParticles3D, "PravekCampEmbers GPUParticles3D exists")
				_check(shell.find_child("PravekCampSmoke", true, false) is GPUParticles3D, "PravekCampSmoke GPUParticles3D exists")
				_check(shell.find_child("PravekFireGlowPool", true, false) is MeshInstance3D, "PravekFireGlowPool warm hearth light pool exists")
				bt.apply_graphics_quality(GraphicsQuality.get_preset_config("low"))
				var smoke_low := (shell.find_child("PravekCampSmoke", true, false) as GPUParticles3D).amount
				bt.apply_graphics_quality(GraphicsQuality.get_preset_config("ultra"))
				var smoke_ultra := (shell.find_child("PravekCampSmoke", true, false) as GPUParticles3D).amount
				_check(smoke_ultra > smoke_low and smoke_low >= 6, "Campfire smoke scales with GraphicsQuality (low=%d ultra=%d)" % [smoke_low, smoke_ultra])
				bt.apply_graphics_quality(GraphicsQuality.get_preset_config("high"))

			# Verify green odor wisps (NO white SphereMesh orbs!)
			var fx_root := bt.opp_ambient_fx_root
			var wisp_cnt := 0
			var sphere_cnt := 0
			var green_ok := true
			for ch in fx_root.get_children():
				if ch is MeshInstance3D:
					var mi := ch as MeshInstance3D
					if mi.mesh is SphereMesh:
						sphere_cnt += 1
					elif str(mi.get_meta("fx_kind", "")) == "odor_wisp":
						wisp_cnt += 1
						var sm := mi.material_override as StandardMaterial3D
						if sm == null or not (sm.albedo_color.g > sm.albedo_color.r and sm.albedo_color.g > sm.albedo_color.b):
							green_ok = false
			_check(wisp_cnt >= 8 and sphere_cnt == 0 and green_ok, "Prehistoric opponent spawns green odor wisps (wisps=%d spheres=%d green=%s)" % [wisp_cnt, sphere_cnt, str(green_ok)])

			# Verify rigid-bust CharacterPresenter animates idle -> attack -> hit visibly
			var pres := bt._opp_presenter()
			var torso := bt.opp_silhouette_root.find_child("TorsoPivot", true, false) as Node3D
			_check(torso != null, "Prehistoric opponent has TorsoPivot")
			if torso != null and pres != null:
				var st_enum := preload("res://scripts/presentation/character_presentation_state.gd").State
				var t_sim := 0.1
				pres.tick(0.05, t_sim)
				var r0 := torso.rotation_degrees
				for _i in range(25):
					t_sim += 0.08
					pres.tick(0.08, t_sim)
				var r_idle := torso.rotation_degrees
				pres.request(st_enum.ATTACK, 0.5)
				for _i in range(5):
					t_sim += 0.05
					pres.tick(0.05, t_sim)
				var p_atk := torso.position
				var r_atk := torso.rotation_degrees
				pres.request(st_enum.HIT, 0.6)
				for _i in range(4):
					t_sim += 0.04
					pres.tick(0.04, t_sim)
				var p_hit := torso.position
				_check(r0.distance_to(r_idle) > 0.2, "Prehistoric bust visibly animates idle sway/glance (delta=%.2f deg)" % r0.distance_to(r_idle))
				_check(p_atk.distance_to(p_hit) > 0.02 or r_atk.distance_to(torso.rotation_degrees) > 1.0, "Prehistoric bust visibly lunges on attack & recoils on hit")

	bt.queue_free()
	Toon.clear_caches()
	await process_frame
	await process_frame

	print("=== verify_phase6_stage_d.gd: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
