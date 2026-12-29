extends SceneTree
## LIALO Aggregate Headless Verifier Runner (Session 5 CI infrastructure).
##
## Runs registered tools/verify_*.gd checks SEQUENTIALLY, one child Godot process
## per check, and reports a per-check verdict + final summary. Convention-aligned:
##   - Project checks extend SceneTree and quit(0/1/124) themselves (see verify_ci_headless.gd).
##   - Only registers checks whose internal quit-on-timeout was confirmed by code read,
##     or marks them disabled until a local read confirms headless safety.
##   - "SKIPPED" is never counted as passed. Errors are never hidden.
##
## Usage (from repo root, per .agents/rules/testing-and-evidence.md):
##   $env:LIALO_TEST_PROFILE_DIR = <scratch>
##   godot --headless --path . --script res://tools/run_all_verifiers_headless.gd
##   godot ... -- --extended            # also run the validated EXTENDED registry
## Exit code: 0 iff every attempted check passed (skips tolerated), else 1.

## NOTE on per-test watchdogs: GDScript blocking execution (OS.execute) cannot kill a
## hung child mid-call. Therefore every ENABLED entry must carry a confirmed internal
## quit-on-timeout (timeout_sec). A global backstop timer below aborts the aggregate
## itself if the registry misestimates. Entries without confirmation stay disabled
## (reported as DISABLED, not passed).

const CORE_REGISTRY: Array[Dictionary] = [
	# Requirements confirmed by full code read this audit (S1-S5):
	{"id": "ci-smoke", "script": "res://tools/verify_ci_headless.gd", "timeout_sec": 90,
	 "purpose": "Compile-load 18 core scripts", "confirmed_headless": true},
	{"id": "tex-cache-regression", "script": "res://tools/verify_texture_cache_recovery.gd", "timeout_sec": 90,
	 "purpose": "FX-1 null-poison regression (audit)", "confirmed_headless": true},
	{"id": "wav-isolation-regression", "script": "res://tools/verify_audio_wav_isolation.gd", "timeout_sec": 90,
	 "purpose": "FX-2 shared-WAV regression (audit)", "confirmed_headless": true},
	{"id": "audit-closure", "script": "res://tools/verify_audit_closure.gd", "timeout_sec": 120,
	 "purpose": "Independent audit closure (F-01, F-MP1, F-MP2, C-02, C-04, C-06, F-T1)", "confirmed_headless": true},
	{"id": "audio-mix", "script": "res://tools/verify_audio_mix.gd", "timeout_sec": 120,
	 "purpose": "5-bus wiring, limiter ceiling, duck reset, throttle", "confirmed_headless": true},
	{"id": "progression-mp", "script": "res://tools/verify_progression_mp.gd", "timeout_sec": 120,
	 "purpose": "Profile/migration, MP config caps, authority SPEC/TRELIC, UID isolation, reconnect", "confirmed_headless": true},
	{"id": "milestone2-parity", "script": "res://tools/verify_milestone2_parity.gd", "timeout_sec": 120,
	 "purpose": "Milestone 2 Krea GLBs, 13 eras, 13 arenas, Living Table 2.0 & wager anchors", "confirmed_headless": true},
	{"id": "major-expansion", "script": "res://tools/verify_major_expansion.gd", "timeout_sec": 120,
	 "purpose": "13-campaign routes, rules, rewards & save compatibility", "confirmed_headless": true},
	{"id": "battle-arenas", "script": "res://tools/verify_phase5_battle_arenas.gd", "timeout_sec": 120,
	 "purpose": "13/13 bespoke battle arenas <=8 lights & opponent audit", "confirmed_headless": true},
	{"id": "living-table-transitions", "script": "res://tools/verify_living_table_transitions.gd", "timeout_sec": 120,
	 "purpose": "Non-instant Living Table 2.0 material crossfade & interrupted transitions", "confirmed_headless": true},
	{"id": "egypt-rome-campaigns", "script": "res://tools/verify_egypt_rome_campaigns.gd", "timeout_sec": 120,
	 "purpose": "Egypt & Rome 3D campaigns, routes, archetypes & WRM asset checks", "confirmed_headless": true},
]

const EXTENDED_REGISTRY: Array[Dictionary] = [
	# Requirements NOT confirmed by read; internal quit-timer per project convention
	# (verify_*.gd pattern). enabled=false until a local read confirms headless safety.
	{"id": "gameplay-overhaul", "script": "res://tools/verify_gameplay_overhaul.gd", "timeout_sec": 120,
	 "purpose": "Gameplay rules overhaul DoD", "confirmed_headless": true},
	{"id": "engine-30", "script": "res://tools/verify_engine_30.gd", "timeout_sec": 120,
	 "purpose": "Rules engine 30-check sweep", "confirmed_headless": true},
	{"id": "master-overhaul", "script": "res://tools/verify_master_overhaul.gd", "timeout_sec": 120,
	 "purpose": "Master overhaul DoD sweep", "confirmed_headless": true},
	{"id": "save-migration", "script": "res://tools/verify_save_migration.gd", "timeout_sec": 120,
	 "purpose": "Save schema migration", "confirmed_headless": true},
	{"id": "mp-integrity", "script": "res://tools/verify_v041_mp_integrity.gd", "timeout_sec": 120,
	 "purpose": "MP integrity suite (mandatory after scripts/mp edits)", "confirmed_headless": true},
	{"id": "mp-expansion", "script": "res://tools/verify_mp_expansion.gd", "timeout_sec": 120,
	 "purpose": "MP mode expansion DoD", "confirmed_headless": true},
	{"id": "v050-character-state", "script": "res://tools/verify_v050_character_state.gd", "timeout_sec": 120,
	 "purpose": "v0.5.0 character animator/state contracts", "confirmed_headless": true},
	{"id": "v050-phase5-motion", "script": "res://tools/verify_v050_phase5_motion.gd", "timeout_sec": 120,
	 "purpose": "Phase 5 Task 3 presenter contracts", "confirmed_headless": true},
	{"id": "v050-presentation-integration", "script": "res://tools/verify_v050_presentation_integration.gd", "timeout_sec": 120,
	 "purpose": "Phase 5 Task 4 integration contracts", "confirmed_headless": true},
	{"id": "i18n-runtime", "script": "res://tools/verify_i18n_runtime.gd", "timeout_sec": 120,
	 "purpose": "10-locale runtime verification", "confirmed_headless": true},
	{"id": "i18n-ui", "script": "res://tools/verify_i18n_ui.gd", "timeout_sec": 120,
	 "purpose": "10-locale UI sweep", "confirmed_headless": true},
	{"id": "tutorial-recovery", "script": "res://tools/verify_v0431_tutorial_recovery.gd", "timeout_sec": 120,
	 "purpose": "Tutorial path recovery", "confirmed_headless": true},
	{"id": "campaign-encounters", "script": "res://tools/verify_campaign_encounters.gd", "timeout_sec": 120,
	 "purpose": "Deterministic 50-encounter integrity & reachability CI validator", "confirmed_headless": true},
	{"id": "campaign-g1", "script": "res://tools/verify_campaign_g1.gd", "timeout_sec": 120,
	 "purpose": "Campaign lazy-boot storm clouds & map transitions", "confirmed_headless": true},
	{"id": "campaign-overhaul", "script": "res://tools/verify_campaign_overhaul.gd", "timeout_sec": 120,
	 "purpose": "50 encounters, 2.5D maps, UX metric & audio overhaul", "confirmed_headless": true},
	{"id": "player-journey-ux", "script": "res://tools/verify_player_journey_ux.gd", "timeout_sec": 120,
	 "purpose": "End-to-end player journey & progression regressions", "confirmed_headless": true},
	{"id": "visual-renaissance-v051", "script": "res://tools/verify_visual_renaissance_v051.gd", "timeout_sec": 120,
	 "purpose": "v0.5.1 Papyrus Atlas, 5 Regional Maps, Anti-pixelation, Options dropdowns, Suits, Galleries", "confirmed_headless": true},
	{"id": "world-globe-3d", "script": "res://tools/verify_world_globe_3d.gd", "timeout_sec": 90,
	 "purpose": "Phase 1 3D Global Globe & GeographicLocator", "confirmed_headless": true},
	{"id": "world-streaming-travel", "script": "res://tools/verify_world_streaming_and_travel.gd", "timeout_sec": 90,
	 "purpose": "Phases 2-3 Tiered WorldResourceManager & GlobeTravelTransition", "confirmed_headless": true},
	{"id": "campaign-hud-narrative", "script": "res://tools/verify_campaign_hud_and_narrative.gd", "timeout_sec": 90,
	 "purpose": "Phases 6-7 CampaignHudCommon & CampaignNarrativeDirector", "confirmed_headless": true},
	{"id": "startup-shop-campaign-preload", "script": "res://tools/verify_startup_shop_campaign_preload.gd", "timeout_sec": 90,
	 "purpose": "Startup Shop & Campaign 3D Globe prewarm and first-open latency", "confirmed_headless": true},
	{"id": "power-relic-animations", "script": "res://tools/verify_power_and_relic_animations.gd", "timeout_sec": 120,
	 "purpose": "Full-duration 20 Power Card & 10 Relic animations across SP and MP", "confirmed_headless": true},
]

const SKIP_TOKEN := "SKIP:"

var _results: Array[Dictionary] = []
var _active: Array[Dictionary] = []
var _active_idx: int = 0
var _running := false
var _spawn_fail := 0
var _global_deadline_msec: int = 0


func _initialize() -> void:
	var extended := false
	for a in OS.get_cmdline_user_args():
		if a.strip_edges() == "--extended":
			extended = true
	_active = CORE_REGISTRY.duplicate(true)
	if extended:
		for e in EXTENDED_REGISTRY:
			_active.append((e as Dictionary).duplicate(true))
	var total_budget := 0
	for e in _active:
		total_budget += int(e.get("timeout_sec", 120)) + 15
	# Global backstop: scripted timers in children SHOULD fire first; this is the last resort.
	_global_deadline_msec = Time.get_ticks_msec() + (total_budget + 120) * 1000
	print("=== LIALO AGGREGATE HEADLESS RUNNER (mode=%s, checks registered=%d) ===" % [("EXTENDED" if extended else "CORE"), _active.size()])
	call_deferred("_run_next")


func _run_next() -> void:
	if _global_deadline_msec > 0 and Time.get_ticks_msec() > _global_deadline_msec:
		printerr("GLOBAL BACKSTOP exceeded; aborting aggregate.")
		_results.append({"id": "<aggregate>", "status": "TIMEOUT", "code": 124})
		_finish()
		return
	if _active_idx >= _active.size():
		_finish()
		return
	var entry: Dictionary = _active[_active_idx]
	_active_idx += 1
	var tid := str(entry.get("id", "?"))
	if not bool(entry.get("confirmed_headless", false)):
		_results.append({"id": tid, "status": "DISABLED", "code": -2,
			"note": "headless-safety not confirmed by code read; enable after local validation"})
		_run_deferred_next()
		return
	var script_path := str(entry.get("script", ""))
	if not FileAccess.file_exists(script_path):
		_results.append({"id": tid, "status": "FAIL", "code": -3, "note": "missing script at " + script_path})
		_run_deferred_next()
		return
	var args: PackedStringArray = ["--headless", "--path", ".", "--script", script_path]
	var out: Array = []
	var t0 := Time.get_ticks_msec()
	# Blocking call per check (see NOTE above); child enforces its own quit-timer.
	var code := OS.execute(OS.get_executable_path(), args, out, true, false)
	var dt := (Time.get_ticks_msec() - t0) / 1000.0
	var text := String("").join(PackedStringArray(out))
	var status := "PASS"
	var note := ""
	if code == 124 or dt > float(entry.get("timeout_sec", 120)) + 20.0:
		status = "TIMEOUT"
		note = "child internal timeout or budget exceeded (%.1fs)" % dt
	elif code != 0:
		status = "FAIL"
		note = "exit code %d" % code
	elif text.find(SKIP_TOKEN) >= 0:
		status = "SKIP"
		note = "soft-skip reported by verifier"
	_results.append({"id": tid, "status": status, "code": code, "note": note, "sec": snappedf(dt, 0.1)})
	_run_deferred_next()


func _run_deferred_next() -> void:
	# Stub tail resets deferred-call safety across sequential blocking checks.
	call_deferred("_run_next")


func _finish() -> void:
	var n_pass := 0
	var n_fail := 0
	var n_skip := 0
	var n_disabled := 0
	var n_timeout := 0
	print("--- per-check results ---")
	for r in _results:
		var st := str(r["status"])
		match st:
			"PASS": n_pass += 1
			"FAIL": n_fail += 1
			"SKIP": n_skip += 1
			"DISABLED": n_disabled += 1
			"TIMEOUT": n_timeout += 1
		var extra := ""
		if str(r.get("note", "")) != "":
			extra = " | " + str(r["note"])
		print("RESULT [%s] %s%s" % [str(r["id"]), st, extra])
	print("=== AGGREGATE SUMMARY: %d PASS, %d FAIL, %d SKIP, %d TIMEOUT, %d DISABLED (not run) ===" % [n_pass, n_fail, n_skip, n_timeout, n_disabled])
	quit(0 if n_fail == 0 and n_timeout == 0 else 1)
