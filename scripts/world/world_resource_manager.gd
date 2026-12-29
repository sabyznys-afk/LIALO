class_name WorldResourceManager
extends RefCounted
## LIALO World Overhaul — Tiered World Streaming, Non-Blocking Async Loader & Memory Telemetry.
## Manages 4 cache tiers with deterministic LRU eviction under memory budgets,
## batch-tracked threaded ResourceLoader preloading, and strict zero-blocking guarantees.

const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")
const CharacterRenaissanceRig := preload("res://scripts/battle/character_renaissance_rig.gd")

const TIER_1_ESSENTIAL := 1      ## Globe, core UI, fonts, shaders, audio (never LRU evicted)
const TIER_2_ACTIVE_REGION := 2  ## Active region terrain texture, era GLB kits, shaders
const TIER_3_ENCOUNTER := 3      ## Specific encounter 2.5D/3D characters, battle props
const TIER_4_LRU_WARM := 4       ## Recently visited region assets kept warm until budget ceiling

const DEFAULT_MEMORY_BUDGET_MB := 224.0
const DEFAULT_LOAD_TIMEOUT_SEC := 18.0
const MIN_ASSET_BYTES := 65536

const ERA_ENV_KITS := {
	"antika": [
		"res://assets/models/env_kits/env_egypt_lighthouse.glb",
		"res://assets/models/env_kits/env_egypt_pyramid.glb",
		"res://assets/models/env_kits/env_egypt_temple.glb",
		"res://assets/models/env_kits/env_egypt_village.glb",
		"res://assets/models/env_kits/env_palm_tree.glb",
		"res://assets/models/env_kits/env_sandstone_mesa.glb",
		"res://assets/models/env_kits/egypt/egypt_residential_house.glb",
		"res://assets/models/env_kits/egypt/egypt_admin_palace.glb",
		"res://assets/models/env_kits/egypt/egypt_temple_complex.glb",
		"res://assets/models/env_kits/egypt/egypt_pyramid_complex.glb",
		"res://assets/models/env_kits/egypt/egypt_step_pyramid.glb",
		"res://assets/models/env_kits/egypt/egypt_obelisk_precinct.glb",
		"res://assets/models/env_kits/egypt/egypt_tomb_complex.glb",
		"res://assets/models/env_kits/egypt/egypt_marketplace.glb",
		"res://assets/models/env_kits/egypt/egypt_granary_complex.glb",
		"res://assets/models/env_kits/egypt/egypt_fortress_tower.glb",
		"res://assets/models/env_kits/egypt/egypt_oasis_settlement.glb",
		"res://assets/models/env_kits/egypt/egypt_river_port.glb",
		"res://assets/models/env_kits/egypt/egypt_monumental_gateway.glb",
		"res://assets/models/environments/egypt_stage1/egypt_palm_a_lod0.glb",
		"res://assets/models/environments/egypt_stage1/egypt_palm_b_lod0.glb",
		"res://assets/models/environments/egypt_stage1/egypt_reeds.glb",
		"res://assets/models/environments/egypt_stage1/egypt_acacia_scrub.glb",
		"res://assets/models/environments/egypt_stage1/egypt_cloud_bank.glb",
	],
	"rim": [
		"res://assets/models/env_kits/env_rome_aqueduct.glb",
		"res://assets/models/env_kits/env_rome_colosseum.glb",
		"res://assets/models/env_kits/env_rome_temple.glb",
		"res://assets/models/env_kits/env_rome_villa.glb",
		"res://assets/models/env_kits/env_cypress_tree.glb",
		"res://assets/models/env_kits/env_bohemia_oak.glb",
		"res://assets/models/env_kits/env_alpine_crag.glb",
		"res://assets/models/env_kits/rome/rome_colosseum_arena.glb",
		"res://assets/models/env_kits/rome/rome_capitoline_temple.glb",
		"res://assets/models/env_kits/rome/rome_pantheon_rotunda.glb",
		"res://assets/models/env_kits/rome/rome_aqueduct_span.glb",
		"res://assets/models/env_kits/rome/rome_triumphal_arch.glb",
		"res://assets/models/env_kits/rome/rome_forum_basilica.glb",
		"res://assets/models/env_kits/rome/rome_imperial_palace.glb",
		"res://assets/models/env_kits/rome/rome_tuscan_villa.glb",
		"res://assets/models/env_kits/rome/rome_harbor_port.glb",
		"res://assets/models/env_kits/rome/rome_castrum_fort.glb",
		"res://assets/models/env_kits/rome/rome_stone_bridge.glb",
		"res://assets/models/env_kits/rome/rome_insulae_market.glb",
		"res://assets/models/env_kits/rome/rome_thermae_baths.glb",
		"res://assets/models/environments/egypt_stage1/egypt_reeds.glb",
		"res://assets/models/environments/egypt_stage1/egypt_cloud_bank.glb",
	],
	"stredovek": [
		"res://assets/models/env_kits/env_medieval_bridge.glb",
		"res://assets/models/env_kits/env_medieval_castle.glb",
		"res://assets/models/env_kits/env_medieval_mine.glb",
		"res://assets/models/env_kits/env_medieval_village.glb",
		"res://assets/models/env_kits/env_bohemia_oak.glb",
		"res://assets/models/env_kits/env_bohemia_pine.glb",
		"res://assets/models/env_kits/env_alpine_crag.glb",
	],
	"vikings": [
		"res://assets/models/globe_diorama/globe_forest_conifer_alpine_a.glb",
		"res://assets/models/globe_diorama/globe_forest_conifer_taiga_b.glb",
		"res://assets/models/globe_diorama/globe_mtn_highland_crag.glb",
		"res://assets/models/globe_diorama/globe_landmark_viking_stave.glb",
		"res://assets/models/globe_diorama/globe_ship_caravel.glb",
	],
	"objavy": [
		"res://assets/models/env_kits/env_pirate_fort.glb",
		"res://assets/models/env_kits/env_pirate_harbor.glb",
		"res://assets/models/env_kits/env_pirate_island.glb",
		"res://assets/models/env_kits/env_palm_tree.glb",
	],
	"prohibicia": [
		"res://assets/models/env_kits/env_chicago_rail_bridge.glb",
		"res://assets/models/env_kits/env_chicago_speakeasy.glb",
		"res://assets/models/env_kits/env_chicago_tower.glb",
		"res://assets/models/env_kits/env_chicago_warehouse.glb",
	],
}

const TIER1_ESSENTIAL_PATHS := [
	"res://assets/ui/loading_fallback_woodcut.png",
	"res://assets/maps/globe_woodcut_albedo.png",
	"res://assets/maps/globe_woodcut_mask.png",
	"res://assets/maps/globe_woodcut_normal.png",
	"res://assets/maps/world_chronicle_map_2d.png",
	"res://assets/maps/chronicle_atlas_papyrus.png",
	"res://assets/map/woodcut_storm_cloud.png",
	"res://assets/fonts/LialoDisplay.ttf",
	"res://assets/fonts/LialoBody.ttf",
]

static var _shared_instance: WorldResourceManager = null

## path -> { "resource": Resource, "tier": int, "ref_count": int, "bytes": int, "last_used_seq": int, "era_id": String }
var _registry: Dictionary = {}
## path -> { "tier": int, "era_id": String, "started_msec": int, "batches": Array[String], "critical": bool, "headless_sync": bool }
var _pending_loads: Dictionary = {}
## batch_id -> { "paths": Array[String], "critical_paths": Dictionary, "tier": int, "era_id": String, "started_msec": int, "timeout_sec": float, "cancelled": bool, "completed_paths": Dictionary, "failed_paths": Dictionary, "max_progress": float }
var _batches: Dictionary = {}
## path -> String (reason)
var _failed_paths: Dictionary = {}

var _budget_mb: float = DEFAULT_MEMORY_BUDGET_MB
var _timeout_sec: float = DEFAULT_LOAD_TIMEOUT_SEC
var _active_era_id: String = ""
var _lru_seq: int = 0
var _batch_seq: int = 0

var _hits: int = 0
var _misses: int = 0
var _evictions: int = 0
var _completed_loads: int = 0
var _failed_loads: int = 0
var _blocked_fallbacks_prevented: int = 0
var _last_cold_load_ms: float = 0.0
var _last_cached_load_ms: float = 0.0
var _cold_load_total_ms: float = 0.0
var _cached_load_total_ms: float = 0.0
var _shader_warmup_ms: float = 0.0
var _region_switch_memory_log: Array[Dictionary] = []
var _last_finalize_frame: int = -1
var _finalized_in_frame: int = 0
var _finalize_elapsed_us_in_frame: int = 0
var _evicted_in_frame: int = -1

# Deterministic test simulation hooks (never used in production unless explicitly injected)
var _debug_simulated_delay_ms: int = 0
var _debug_pending_paths: Dictionary = {}  ## path -> release_after_msec (int)
var _debug_failed_paths: Dictionary = {}   ## path -> bool


static func shared() -> WorldResourceManager:
	if _shared_instance == null:
		_shared_instance = WorldResourceManager.new()
	return _shared_instance


func set_memory_budget_mb(mb: float) -> void:
	_budget_mb = maxf(0.1, mb)
	evict_lru_to_budget()


func get_memory_budget_mb() -> float:
	return _budget_mb


func set_load_timeout_sec(sec: float) -> void:
	_timeout_sec = maxf(0.2, sec)


func get_load_timeout_sec() -> float:
	return _timeout_sec


func get_active_era_id() -> String:
	return _active_era_id


func has_cached(path: String) -> bool:
	return _registry.has(path) and _registry[path].get("resource") != null


func is_pending(path: String) -> bool:
	return _pending_loads.has(path.strip_edges())


func get_ref_count(path: String) -> int:
	if not _registry.has(path):
		return 0
	return int(_registry[path].get("ref_count", 0))


## Non-blocking O(1) lookup of an already cached resource; returns null if not cached.
func get_cached(path: String, bump_ref: bool = false, tier: int = -1) -> Resource:
	var clean_path := path.strip_edges()
	if clean_path == "" or not _registry.has(clean_path):
		return null
	var t0_hit := Time.get_ticks_usec()
	var entry: Dictionary = _registry[clean_path]
	var res_hit: Resource = entry.get("resource", null)
	if res_hit == null:
		return null
	_hits += 1
	_lru_seq += 1
	entry["last_used_seq"] = _lru_seq
	if bump_ref:
		entry["ref_count"] = int(entry.get("ref_count", 0)) + 1
	if tier != -1:
		var eff_tier := clampi(tier, TIER_1_ESSENTIAL, TIER_4_LRU_WARM)
		if eff_tier < int(entry.get("tier", TIER_4_LRU_WARM)):
			entry["tier"] = eff_tier
	var dt_hit := float(Time.get_ticks_usec() - t0_hit) / 1000.0
	_last_cached_load_ms = dt_hit
	_cached_load_total_ms += dt_hit
	return res_hit


## Strict non-blocking acquisition: returns cached resource or queues async load and returns null.
func acquire_non_blocking(path: String, tier: int = TIER_2_ACTIVE_REGION, era_id: String = "") -> Resource:
	var cached := get_cached(path, true, tier)
	if cached != null:
		return cached
	request_async(path, tier, era_id, false, "")
	return null


## Acquires a resource if cached or completes an already-finished threaded load.
## NEVER calls a blocking ResourceLoader.load() fallback when a threaded request is still pending.
func acquire(path: String, tier: int = TIER_2_ACTIVE_REGION, allow_sync_if_unrequested: bool = true) -> Resource:
	var clean_path := path.strip_edges()
	if clean_path == "":
		return null
	var eff_tier := clampi(tier, TIER_1_ESSENTIAL, TIER_4_LRU_WARM)

	var hit := get_cached(clean_path, true, eff_tier)
	if hit != null:
		if eff_tier == TIER_2_ACTIVE_REGION and _active_era_id != "":
			_registry[clean_path]["era_id"] = _active_era_id
		return hit

	# Check failed debug hook or previously pending request first — NEVER block on a pending request.
	if _debug_failed_paths.has(clean_path):
		_misses += 1
		_record_failure(clean_path, "debug_injected_failure")
		return null

	if _pending_loads.has(clean_path):
		# Simulated delay / pending guard
		if _debug_pending_paths.has(clean_path):
			var rel_ms := int(_debug_pending_paths[clean_path])
			if Time.get_ticks_msec() < rel_ms:
				_blocked_fallbacks_prevented += 1
				return null
		var st := ResourceLoader.load_threaded_get_status(clean_path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var t0_fin := Time.get_ticks_usec()
			var res := ResourceLoader.load_threaded_get(clean_path)
			_pending_loads.erase(clean_path)
			if res != null:
				_register_resource(clean_path, res, eff_tier, 1, _active_era_id if eff_tier == TIER_2_ACTIVE_REGION else "")
				_completed_loads += 1
				var dt_fin := float(Time.get_ticks_usec() - t0_fin) / 1000.0
				_last_cold_load_ms = dt_fin
				_cold_load_total_ms += dt_fin
				evict_lru_to_budget()
				return res
			_record_failure(clean_path, "threaded_get_null")
			return null
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_pending_loads.erase(clean_path)
			_record_failure(clean_path, "threaded_load_failed")
			return null
		else:
			# Still THREAD_LOAD_IN_PROGRESS: do NOT erase and do NOT fall back to blocking load!
			_blocked_fallbacks_prevented += 1
			return null

	_misses += 1
	if not allow_sync_if_unrequested:
		request_async(clean_path, eff_tier, _active_era_id if eff_tier == TIER_2_ACTIVE_REGION else "", false, "")
		return null

	var t0_miss := Time.get_ticks_usec()
	var loaded: Resource = null
	if ResourceLoader.exists(clean_path):
		loaded = ResourceLoader.load(clean_path)

	var dt_miss := float(Time.get_ticks_usec() - t0_miss) / 1000.0
	_last_cold_load_ms = dt_miss
	_cold_load_total_ms += dt_miss

	if loaded == null:
		_record_failure(clean_path, "sync_load_null")
		return null

	_register_resource(clean_path, loaded, eff_tier, 1, _active_era_id if eff_tier == TIER_2_ACTIVE_REGION else "")
	evict_lru_to_budget()
	return loaded


func release(path: String, tier: int = -1) -> bool:
	var clean_path := path.strip_edges()
	if not _registry.has(clean_path):
		return false
	var entry: Dictionary = _registry[clean_path]
	if tier != -1 and int(entry.get("tier", -1)) != tier:
		return false
	var rc := maxi(0, int(entry.get("ref_count", 0)) - 1)
	entry["ref_count"] = rc
	_lru_seq += 1
	entry["last_used_seq"] = _lru_seq
	var cur_tier := int(entry.get("tier", TIER_4_LRU_WARM))
	if rc == 0 and (cur_tier == TIER_2_ACTIVE_REGION or cur_tier == TIER_3_ENCOUNTER):
		entry["tier"] = TIER_4_LRU_WARM
	evict_lru_to_budget()
	return true


func evict_lru_to_budget() -> int:
	var budget_bytes := int(_budget_mb * 1024.0 * 1024.0)
	var total_bytes := _compute_total_bytes()
	if total_bytes <= budget_bytes:
		return 0

	var candidates: Array[Dictionary] = []
	for path_v in _registry.keys():
		var p := String(path_v)
		var entry: Dictionary = _registry[p]
		var t := int(entry.get("tier", TIER_4_LRU_WARM))
		var rc := int(entry.get("ref_count", 0))
		if t == TIER_1_ESSENTIAL:
			continue
		# Never evict any resource that still has an active scene reference (ref_count > 0)
		if rc <= 0:
			candidates.append({
				"path": p,
				"seq": int(entry.get("last_used_seq", 0)),
				"bytes": int(entry.get("bytes", MIN_ASSET_BYTES)),
			})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(a["seq"])
		var sb := int(b["seq"])
		if sa != sb:
			return sa < sb
		return String(a["path"]) < String(b["path"])
	)

	var evicted := 0
	for cand in candidates:
		if total_bytes <= budget_bytes:
			break
		var p := String(cand["path"])
		if _registry.has(p):
			total_bytes -= int(cand["bytes"])
			_registry.erase(p)
			_evictions += 1
			evicted += 1
	return evicted


## Queues a single resource asynchronously; optionally associates it with a batch_id.
func request_async(path: String, tier: int = TIER_2_ACTIVE_REGION, era_id: String = "", critical: bool = false, batch_id: String = "") -> bool:
	var clean_path := path.strip_edges()
	if clean_path == "":
		return false
	var eff_tier := clampi(tier, TIER_1_ESSENTIAL, TIER_4_LRU_WARM)

	if _debug_failed_paths.has(clean_path):
		_record_failure(clean_path, "debug_injected_failure")
		if batch_id != "" and _batches.has(batch_id):
			(_batches[batch_id]["failed_paths"] as Dictionary)[clean_path] = "debug_injected_failure"
		return false

	if _registry.has(clean_path):
		var entry: Dictionary = _registry[clean_path]
		_lru_seq += 1
		entry["last_used_seq"] = _lru_seq
		if eff_tier < int(entry.get("tier", TIER_4_LRU_WARM)):
			entry["tier"] = eff_tier
		if eff_tier == TIER_2_ACTIVE_REGION and era_id != "":
			entry["era_id"] = era_id
		_hits += 1
		if batch_id != "" and _batches.has(batch_id):
			(_batches[batch_id]["completed_paths"] as Dictionary)[clean_path] = true
		return false

	if _pending_loads.has(clean_path):
		var meta: Dictionary = _pending_loads[clean_path]
		if eff_tier < int(meta.get("tier", TIER_4_LRU_WARM)):
			meta["tier"] = eff_tier
		if critical:
			meta["critical"] = true
		var batches: Array = meta.get("batches", [])
		if batch_id != "" and not (batch_id in batches):
			batches.append(batch_id)
			meta["batches"] = batches
		return true

	return _queue_threaded_load(clean_path, eff_tier, era_id, critical, batch_id)


## Queues a batch of resources for non-blocking background preparation with progress & failure tracking.
func request_batch_async(
	batch_id: String,
	paths: Array[String],
	tier: int = TIER_2_ACTIVE_REGION,
	era_id: String = "",
	critical_paths: Array[String] = [],
	timeout_sec: float = -1.0,
) -> Dictionary:
	var bid := batch_id.strip_edges()
	if bid == "":
		_batch_seq += 1
		bid = "batch_%d" % _batch_seq

	var clean_paths: Array[String] = []
	var crit_map: Dictionary = {}
	for cp in critical_paths:
		var cclean := cp.strip_edges()
		if cclean != "":
			crit_map[cclean] = true

	for p in paths:
		var cp := p.strip_edges()
		if cp != "" and not (cp in clean_paths):
			clean_paths.append(cp)

	var eff_timeout := _timeout_sec if timeout_sec <= 0.0 else maxf(0.2, timeout_sec)
	_batches[bid] = {
		"paths": clean_paths,
		"critical_paths": crit_map,
		"tier": clampi(tier, TIER_1_ESSENTIAL, TIER_4_LRU_WARM),
		"era_id": era_id,
		"started_msec": Time.get_ticks_msec(),
		"timeout_sec": eff_timeout,
		"cancelled": false,
		"completed_paths": {},
		"failed_paths": {},
		"max_progress": 0.0,
	}

	var queued := 0
	var already_cached := 0
	for p in clean_paths:
		var is_crit := crit_map.has(p)
		if _registry.has(p) and not _debug_failed_paths.has(p):
			already_cached += 1
			(_batches[bid]["completed_paths"] as Dictionary)[p] = true
		elif request_async(p, tier, era_id, is_crit, bid):
			queued += 1
		else:
			if _registry.has(p):
				already_cached += 1
				(_batches[bid]["completed_paths"] as Dictionary)[p] = true
			else:
				# Optional missing asset or injected failure
				(_batches[bid]["failed_paths"] as Dictionary)[p] = "unavailable_or_failed"

	var st := get_batch_status(bid)
	st["batch_id"] = bid
	st["queued"] = queued
	st["cached"] = already_cached
	return st


func get_batch_status(batch_id: String) -> Dictionary:
	poll_threaded_loads()
	if not _batches.has(batch_id):
		return {
			"batch_id": batch_id,
			"exists": false,
			"ready": true,
			"progress": 1.0,
			"pending": 0,
			"total": 0,
			"completed": 0,
			"failed": 0,
			"critical_failed": false,
			"timed_out": false,
			"cancelled": false,
			"failed_paths": [],
			"critical_failed_paths": [],
			"elapsed_sec": 0.0,
		}

	var b: Dictionary = _batches[batch_id]
	var paths: Array = b["paths"]
	var total := paths.size()
	var comp_map: Dictionary = b["completed_paths"]
	var fail_map: Dictionary = b["failed_paths"]
	var crit_map: Dictionary = b["critical_paths"]
	var cancelled := bool(b.get("cancelled", false))

	var done_cnt := 0
	var pending_cnt := 0
	var pending_sum := 0.0
	var failed_list: Array[String] = []
	var crit_failed_list: Array[String] = []

	for p_v in paths:
		var p := String(p_v)
		if comp_map.has(p) or (_registry.has(p) and not _debug_failed_paths.has(p)):
			comp_map[p] = true
			done_cnt += 1
		elif fail_map.has(p):
			failed_list.append(p)
			if crit_map.has(p):
				crit_failed_list.append(p)
		elif _pending_loads.has(p):
			pending_cnt += 1
			if _debug_pending_paths.has(p) and Time.get_ticks_msec() < int(_debug_pending_paths[p]):
				pending_sum += 0.25
			else:
				var prog_arr := []
				ResourceLoader.load_threaded_get_status(p, prog_arr)
				var ip := float(prog_arr[0]) if not prog_arr.is_empty() else 0.0
				pending_sum += clampf(ip, 0.0, 0.99)
		else:
			# Neither cached nor pending -> treat as failed/missing
			fail_map[p] = "missing"
			failed_list.append(p)
			if crit_map.has(p):
				crit_failed_list.append(p)

	var elapsed_sec := float(Time.get_ticks_msec() - int(b.get("started_msec", Time.get_ticks_msec()))) / 1000.0
	var timeout_sec := float(b.get("timeout_sec", _timeout_sec))
	var timed_out := (not cancelled) and pending_cnt > 0 and (elapsed_sec >= timeout_sec)
	var crit_failed := not crit_failed_list.is_empty()

	var raw_prog := 1.0 if (total == 0 or pending_cnt == 0) else clampf((float(done_cnt) + pending_sum) / float(total), 0.0, 0.99)
	var prev_prog := float(b.get("max_progress", 0.0))
	var mono_prog := maxf(prev_prog, raw_prog)
	b["max_progress"] = mono_prog

	var is_ready := (not cancelled) and (not timed_out) and (not crit_failed) and (pending_cnt == 0)
	return {
		"batch_id": batch_id,
		"exists": true,
		"ready": is_ready,
		"progress": mono_prog,
		"pending": pending_cnt,
		"total": total,
		"completed": done_cnt,
		"failed": failed_list.size(),
		"critical_failed": crit_failed,
		"timed_out": timed_out,
		"cancelled": cancelled,
		"failed_paths": failed_list,
		"critical_failed_paths": crit_failed_list,
		"elapsed_sec": elapsed_sec,
	}


func cancel_batch(batch_id: String) -> void:
	if not _batches.has(batch_id):
		return
	var b: Dictionary = _batches[batch_id]
	b["cancelled"] = true
	for p_v in _pending_loads.keys():
		var p := String(p_v)
		var meta: Dictionary = _pending_loads[p]
		var batches: Array = meta.get("batches", [])
		if batch_id in batches:
			batches.erase(batch_id)
			meta["batches"] = batches


## Non-blocking asynchronous region switch. Demotes previous Tier 2/3 assets to Tier 4 LRU Warm
## and queues the destination's regional terrain & GLB kits in the background.
func switch_active_region_async(era_id: String, batch_id: String = "") -> Dictionary:
	var clean_era := era_id.strip_edges().to_lower()
	var pre_static_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	for path_v in _registry.keys():
		var p := String(path_v)
		var entry: Dictionary = _registry[p]
		var t := int(entry.get("tier", TIER_4_LRU_WARM))
		if t == TIER_2_ACTIVE_REGION or t == TIER_3_ENCOUNTER:
			entry["tier"] = TIER_4_LRU_WARM
			entry["ref_count"] = 0

	_active_era_id = clean_era
	var paths := _build_era_asset_paths(clean_era)
	var existing_paths: Array[String] = []
	for p in paths:
		if ResourceLoader.exists(p) or _debug_pending_paths.has(p) or _debug_failed_paths.has(p):
			existing_paths.append(p)

	var critical_paths: Array[String] = []
	var terrain_p := "res://assets/maps/terrain_%s.png" % clean_era
	var region_p := "res://assets/maps/region_%s.png" % clean_era
	if terrain_p in existing_paths:
		critical_paths.append(terrain_p)
	elif region_p in existing_paths:
		critical_paths.append(region_p)

	var bid := batch_id if batch_id != "" else ("region_%s_%d" % [clean_era, _batch_seq + 1])
	var batch_info := request_batch_async(bid, existing_paths, TIER_2_ACTIVE_REGION, clean_era, critical_paths)
	var evicted := evict_lru_to_budget()
	var post_static_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	_record_region_switch_delta(clean_era, pre_static_mb, post_static_mb, evicted)
	return {
		"era_id": clean_era,
		"batch_id": String(batch_info.get("batch_id", bid)),
		"queued": int(batch_info.get("queued", 0)),
		"cached": int(batch_info.get("cached", 0)),
		"pending": int(batch_info.get("pending", 0)),
		"evicted": evicted,
		"telemetry": get_telemetry(),
	}


## Backward-compatible region switch helper; never performs blocking fallback on pending loads.
func switch_active_region(era_id: String) -> Dictionary:
	var clean_era := era_id.strip_edges().to_lower()
	var pre_static_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)

	for path_v in _registry.keys():
		var p := String(path_v)
		var entry: Dictionary = _registry[p]
		var t := int(entry.get("tier", TIER_4_LRU_WARM))
		if t == TIER_2_ACTIVE_REGION or t == TIER_3_ENCOUNTER:
			entry["tier"] = TIER_4_LRU_WARM
			entry["ref_count"] = 0

	_active_era_id = clean_era
	var acquired_paths: Array[String] = []
	var queued_async := 0
	for p in _build_era_asset_paths(clean_era):
		if ResourceLoader.exists(p):
			if _registry.has(p) or (DisplayServer.get_name() == "headless" and not _pending_loads.has(p)):
				var res := acquire(p, TIER_2_ACTIVE_REGION, DisplayServer.get_name() == "headless")
				if res != null:
					acquired_paths.append(p)
			else:
				if request_async(p, TIER_2_ACTIVE_REGION, clean_era, false, ""):
					queued_async += 1

	var evicted := evict_lru_to_budget()
	var post_static_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	_record_region_switch_delta(clean_era, pre_static_mb, post_static_mb, evicted)
	return {
		"era_id": clean_era,
		"acquired": acquired_paths.size(),
		"queued": queued_async,
		"evicted": evicted,
		"telemetry": get_telemetry(),
	}


func preload_tier1_globe() -> int:
	var queued := 0
	for p in TIER1_ESSENTIAL_PATHS:
		if request_async(p, TIER_1_ESSENTIAL, "", true, ""):
			queued += 1
	return queued


func preload_era_predictive(era_id: String, batch_id: String = "") -> int:
	var clean_era := era_id.strip_edges().to_lower()
	var queued := 0
	for p in _build_era_asset_paths(clean_era):
		if request_async(p, TIER_2_ACTIVE_REGION, clean_era, false, batch_id):
			queued += 1
	return queued


func preload_character_renaissance(char_id: String, include_lod1: bool = false, batch_id: String = "") -> int:
	var key := char_id.strip_edges().to_lower()
	if not CharacterRenaissanceRig.has_prototype(key):
		return 0
	var queued := 0
	var paths := CharacterRenaissanceRig.get_preload_paths(key, include_lod1)
	for p in paths:
		if request_async(p, TIER_3_ENCOUNTER, "", false, batch_id):
			queued += 1
	return queued


func preload_encounter(era_id: String, encounter_idx: int, batch_id: String = "") -> int:
	var clean_era := era_id.strip_edges().to_lower()
	var enc := Atlas.get_encounter(clean_era, encounter_idx)
	if enc.is_empty():
		return 0
	var char_25d := String(enc.get("char_25d_id", enc.get("char_id", "")))
	var queued := 0
	if char_25d != "":
		var base_dir := "res://assets/characters/25d_multi/%s/" % char_25d
		for fname in ["L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"]:
			if request_async(base_dir + fname, TIER_3_ENCOUNTER, clean_era, false, batch_id):
				queued += 1
		if CharacterRenaissanceRig.has_prototype(char_25d):
			queued += preload_character_renaissance(char_25d, false, batch_id)
	var opp_glb := "res://assets/models/opponents/opp_%s.glb" % clean_era
	if request_async(opp_glb, TIER_3_ENCOUNTER, clean_era, false, batch_id):
		queued += 1
	return queued


func preload_card_faces_async(paths: Array[String], batch_id: String = "card_faces") -> String:
	var info := request_batch_async(batch_id, paths, TIER_1_ESSENTIAL, "", [])
	return String(info.get("batch_id", batch_id))


func poll_threaded_loads(max_finalize_per_frame: int = 2, budget_ms: float = 2.5) -> Dictionary:
	var cur_frame := Engine.get_process_frames()
	var is_headless := (DisplayServer.get_name() == "headless")
	if cur_frame != _last_finalize_frame or is_headless:
		_last_finalize_frame = cur_frame
		_finalized_in_frame = 0
		_finalize_elapsed_us_in_frame = 0

	var keys := _pending_loads.keys()
	if keys.is_empty():
		return {"progress": 1.0, "pending": 0, "completed": _completed_loads, "failed": _failed_loads}

	var sum_progress := 0.0
	var still_pending := 0
	var now_msec := Time.get_ticks_msec()
	var finalized_this_call := false

	for path_v in keys:
		var p := String(path_v)
		var meta: Dictionary = _pending_loads[p]
		var batches: Array = meta.get("batches", [])

		if _debug_failed_paths.has(p):
			_pending_loads.erase(p)
			_record_failure(p, "debug_injected_failure")
			for bid in batches:
				if _batches.has(bid):
					(_batches[bid]["failed_paths"] as Dictionary)[p] = "debug_injected_failure"
			continue

		if _debug_pending_paths.has(p) and now_msec < int(_debug_pending_paths[p]):
			still_pending += 1
			sum_progress += 0.25
			continue

		var progress_arr := []
		var status := ResourceLoader.load_threaded_get_status(p, progress_arr)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var is_scene_asset := p.ends_with(".glb") or p.ends_with(".tscn")
			var deps_arr: Array = meta.get("deps", [])
			var deps_pending := false
			for dp in deps_arr:
				if _pending_loads.has(String(dp)):
					deps_pending = true
					break
			if deps_pending:
				still_pending += 1
				sum_progress += 0.96
				continue
			if (is_scene_asset and _finalized_in_frame > 0) or _finalized_in_frame >= max_finalize_per_frame or (_finalized_in_frame > 0 and (float(_finalize_elapsed_us_in_frame) / 1000.0) >= budget_ms):
				still_pending += 1
				sum_progress += 0.98
				continue
			var t_fin0 := Time.get_ticks_usec()
			var res := ResourceLoader.load_threaded_get(p)
			_finalize_elapsed_us_in_frame += maxi(0, Time.get_ticks_usec() - t_fin0)
			_finalized_in_frame += 1
			finalized_this_call = true
			_pending_loads.erase(p)
			if res != null:
				var req_tier := int(meta.get("tier", TIER_2_ACTIVE_REGION))
				var req_era := String(meta.get("era_id", ""))
				var eff_tier := req_tier
				var rc := 1
				if req_tier == TIER_2_ACTIVE_REGION and _active_era_id != "" and req_era != _active_era_id:
					eff_tier = TIER_4_LRU_WARM
					rc = 0
				_register_resource(p, res, eff_tier, rc, req_era)
				_completed_loads += 1
				for bid in batches:
					if _batches.has(bid):
						(_batches[bid]["completed_paths"] as Dictionary)[p] = true
			else:
				_record_failure(p, "threaded_get_null")
				for bid in batches:
					if _batches.has(bid):
						(_batches[bid]["failed_paths"] as Dictionary)[p] = "threaded_get_null"
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_pending_loads.erase(p)
			_record_failure(p, "threaded_load_failed")
			for bid in batches:
				if _batches.has(bid):
					(_batches[bid]["failed_paths"] as Dictionary)[p] = "threaded_load_failed"
		else:
			still_pending += 1
			var item_prog := float(progress_arr[0]) if not progress_arr.is_empty() else 0.0
			sum_progress += clampf(item_prog, 0.0, 0.99)

	if finalized_this_call and (_evicted_in_frame != cur_frame or is_headless):
		_evicted_in_frame = cur_frame
		evict_lru_to_budget()

	var total_prog := 1.0 if still_pending == 0 else clampf(sum_progress / float(still_pending), 0.0, 0.99)
	return {
		"progress": total_prog,
		"pending": still_pending,
		"completed": _completed_loads,
		"failed": _failed_loads,
	}


func record_shader_warmup_ms(ms: float) -> void:
	_shader_warmup_ms += maxf(0.0, ms)


func get_telemetry() -> Dictionary:
	var tier_counts := {
		TIER_1_ESSENTIAL: 0,
		TIER_2_ACTIVE_REGION: 0,
		TIER_3_ENCOUNTER: 0,
		TIER_4_LRU_WARM: 0,
	}
	var total_bytes := 0
	var ref_sum := 0
	for path_v in _registry.keys():
		var entry: Dictionary = _registry[path_v]
		var t := int(entry.get("tier", TIER_4_LRU_WARM))
		tier_counts[t] = int(tier_counts.get(t, 0)) + 1
		total_bytes += int(entry.get("bytes", 0))
		ref_sum += int(entry.get("ref_count", 0))

	return {
		"hits": _hits,
		"misses": _misses,
		"evictions": _evictions,
		"completed_loads": _completed_loads,
		"failed_loads": _failed_loads,
		"failed_paths": _failed_paths.duplicate(),
		"blocked_fallbacks_prevented": _blocked_fallbacks_prevented,
		"active_ref_count_sum": ref_sum,
		"cold_load_ms": _last_cold_load_ms,
		"cached_load_ms": _last_cached_load_ms,
		"avg_cold_load_ms": (_cold_load_total_ms / float(_misses)) if _misses > 0 else 0.0,
		"avg_cached_load_ms": (_cached_load_total_ms / float(_hits)) if _hits > 0 else 0.0,
		"tier_counts": tier_counts,
		"estimated_mb": float(total_bytes) / (1024.0 * 1024.0),
		"process_static_mb": float(OS.get_static_memory_usage()) / (1024.0 * 1024.0),
		"process_peak_mb": float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0),
		"vram_mb": float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0),
		"budget_mb": _budget_mb,
		"shader_warmup_ms": _shader_warmup_ms,
		"active_era_id": _active_era_id,
		"pending_loads": _pending_loads.size(),
		"region_switch_memory_log": _region_switch_memory_log.duplicate(true),
	}


func release_by_prefix(prefix: String) -> int:
	var freed := 0
	for path_v in _registry.keys():
		var p := String(path_v)
		if p.begins_with(prefix):
			var entry: Dictionary = _registry[p]
			if int(entry.get("tier", TIER_4_LRU_WARM)) == TIER_1_ESSENTIAL:
				continue
			_registry.erase(p)
			_evictions += 1
			freed += 1
	return freed


func release_tier(tier: int) -> int:
	var freed := 0
	for path_v in _registry.keys():
		var p := String(path_v)
		var entry: Dictionary = _registry[p]
		if int(entry.get("tier", -1)) == tier:
			entry["tier"] = TIER_4_LRU_WARM
			entry["ref_count"] = 0
			freed += 1
	evict_lru_to_budget()
	return freed


func set_debug_simulated_delay_ms(delay_ms: int) -> void:
	_debug_simulated_delay_ms = maxi(0, delay_ms)


func inject_debug_pending_path(path: String, hold_ms: int = 1500) -> void:
	var clean_path := path.strip_edges()
	if clean_path == "":
		return
	_debug_pending_paths[clean_path] = Time.get_ticks_msec() + maxi(50, hold_ms)


func inject_debug_failed_path(path: String) -> void:
	var clean_path := path.strip_edges()
	if clean_path != "":
		_debug_failed_paths[clean_path] = true


func clear_debug_hooks() -> void:
	_debug_simulated_delay_ms = 0
	_debug_pending_paths.clear()
	_debug_failed_paths.clear()


func clear_all_for_test() -> void:
	_registry.clear()
	_pending_loads.clear()
	_batches.clear()
	_failed_paths.clear()
	_budget_mb = DEFAULT_MEMORY_BUDGET_MB
	_timeout_sec = DEFAULT_LOAD_TIMEOUT_SEC
	_active_era_id = ""
	_lru_seq = 0
	_batch_seq = 0
	_hits = 0
	_misses = 0
	_evictions = 0
	_completed_loads = 0
	_failed_loads = 0
	_blocked_fallbacks_prevented = 0
	_last_cold_load_ms = 0.0
	_last_cached_load_ms = 0.0
	_cold_load_total_ms = 0.0
	_cached_load_total_ms = 0.0
	_shader_warmup_ms = 0.0
	_region_switch_memory_log.clear()
	_last_finalize_frame = -1
	_finalized_in_frame = 0
	_finalize_elapsed_us_in_frame = 0
	_evicted_in_frame = -1
	clear_debug_hooks()


static func reset_shared_for_test() -> void:
	if _shared_instance != null:
		_shared_instance.clear_all_for_test()
		_shared_instance = null


func _build_era_asset_paths(era_id: String) -> Array[String]:
	var paths: Array[String] = []
	if era_id == "":
		return paths
	paths.append("res://assets/maps/terrain_%s.png" % era_id)
	paths.append("res://assets/maps/era_medallion_%s.png" % era_id)
	paths.append("res://assets/maps/region_%s.png" % era_id)
	paths.append("res://assets/models/map/landmark_%s.glb" % era_id)
	if era_id == "pravek_ua":
		paths.append("res://shaders/campaign_terrain_3d.gdshader")
		paths.append("res://assets/campaigns/pravek_ua/environment/buildings/prv_river_timber_bridge.glb")
		paths.append("res://assets/textures/terrain/pravek_steppe_rock_albedo.png")
		paths.append("res://assets/textures/terrain/pravek_steppe_rock_normal.png")
		paths.append("res://assets/models/env_kits/env_alpine_crag.glb")
		paths.append("res://assets/models/environments/egypt_stage1/egypt_cloud_bank.glb")
		var prv_reg := preload("res://scripts/world/campaign_asset_registry.gd")
		var m_prv: Dictionary = prv_reg.get_manifest("pravek_ua")
		for cat in ["trees", "buildings", "rocks", "vegetation"]:
			var arr_v: Variant = m_prv.get(cat, [])
			if arr_v is Array:
				for ap in arr_v:
					var sp := String(ap)
					if sp != "" and not (sp in paths):
						paths.append(sp)
		var gr_v: Variant = m_prv.get("ground", {})
		if gr_v is Dictionary:
			for gk in (gr_v as Dictionary).keys():
				var gp := String((gr_v as Dictionary)[gk])
				if gp != "" and not (gp in paths):
					paths.append(gp)
	elif era_id == "antika":
		paths.append("res://shaders/egypt_campaign_terrain.gdshader")
	elif era_id == "rim":
		paths.append("res://shaders/rome_campaign_terrain.gdshader")
	var kits: Array = ERA_ENV_KITS.get(era_id, [])
	for kit_p in kits:
		paths.append(String(kit_p))
	var reg_textures: Dictionary = {
		"antika": [
			"res://assets/textures/regional_env/egypt_sandstone_frieze_albedo.png",
			"res://assets/textures/regional_env/egypt_sandstone_frieze_normal.png",
			"res://assets/textures/regional_env/egypt_limestone_blocks_albedo.png",
			"res://assets/textures/regional_env/egypt_limestone_blocks_normal.png",
			"res://assets/textures/regional_env/egypt_mudbrick_albedo.png",
			"res://assets/textures/regional_env/egypt_mudbrick_normal.png",
			"res://assets/textures/regional_env/egypt_nile_fertile_albedo.png",
			"res://assets/textures/regional_env/egypt_nile_fertile_normal.png",
			"res://assets/textures/regional_env/egypt_desert_sand_albedo.png",
			"res://assets/textures/regional_env/egypt_desert_sand_normal.png",
			"res://assets/textures/environments/egypt_stage1/egypt_dune_sand_albedo.png",
			"res://assets/textures/environments/egypt_stage1/egypt_dune_sand_normal.png",
			"res://assets/textures/environments/egypt_stage1/egypt_bedrock_strata_albedo.png",
			"res://assets/textures/environments/egypt_stage1/egypt_bedrock_strata_normal.png",
			"res://assets/textures/environments/egypt_stage1/egypt_wet_silt_albedo.png",
			"res://assets/textures/environments/egypt_stage1/egypt_wet_silt_normal.png",
			"res://assets/textures/environments/egypt_stage1/egypt_nile_fertile_albedo.png",
			"res://assets/textures/environments/egypt_stage1/egypt_nile_fertile_normal.png",
			"res://assets/textures/environments/egypt_stage1/egypt_limestone_ashlar_albedo.png",
			"res://assets/textures/environments/egypt_stage1/egypt_limestone_ashlar_normal.png",
			"res://assets/textures/environments/egypt_stage1/egypt_mudbrick_adobe_albedo.png",
			"res://assets/textures/environments/egypt_stage1/egypt_mudbrick_adobe_normal.png",
		],
		"rim": [
			"res://assets/textures/regional_env/rome_travertine_albedo.png",
			"res://assets/textures/regional_env/rome_travertine_normal.png",
			"res://assets/textures/regional_env/rome_via_appia_cobble_albedo.png",
			"res://assets/textures/regional_env/rome_via_appia_cobble_normal.png",
			"res://assets/textures/regional_env/rome_marble_fluted_albedo.png",
			"res://assets/textures/regional_env/rome_marble_fluted_normal.png",
			"res://assets/textures/regional_env/rome_terracotta_roof_albedo.png",
			"res://assets/textures/regional_env/rome_terracotta_roof_normal.png",
			"res://assets/textures/regional_env/rome_brick_opus_albedo.png",
			"res://assets/textures/regional_env/rome_brick_opus_normal.png",
			"res://assets/textures/regional_env/rome_tuscan_grass_albedo.png",
			"res://assets/textures/regional_env/rome_tuscan_grass_normal.png",
			"res://assets/textures/environments/egypt_stage1/egypt_bedrock_strata_albedo.png",
			"res://assets/textures/environments/egypt_stage1/egypt_bedrock_strata_normal.png",
			"res://assets/textures/environments/egypt_stage1/egypt_wet_silt_albedo.png",
			"res://assets/textures/environments/egypt_stage1/egypt_wet_silt_normal.png",
		],
		"stredovek": [
			"res://assets/textures/regional_env/bohemia_masonry_albedo.png",
			"res://assets/textures/regional_env/bohemia_masonry_normal.png",
			"res://assets/textures/regional_env/bohemia_slate_roof_albedo.png",
			"res://assets/textures/regional_env/bohemia_slate_roof_normal.png",
		],
		"prohibicia": [
			"res://assets/textures/regional_env/chicago_artdeco_stone_albedo.png",
			"res://assets/textures/regional_env/chicago_artdeco_stone_normal.png",
			"res://assets/textures/regional_env/chicago_brick_facade_albedo.png",
			"res://assets/textures/regional_env/chicago_brick_facade_normal.png",
		],
	}
	for rt_path in reg_textures.get(era_id, []):
		paths.append(String(rt_path))
	return paths


func _queue_threaded_load(path: String, tier: int, era_id: String, critical: bool = false, batch_id: String = "") -> bool:
	if path == "":
		return false
	if _debug_failed_paths.has(path):
		_record_failure(path, "debug_injected_failure")
		return false
	if _registry.has(path):
		var entry: Dictionary = _registry[path]
		_lru_seq += 1
		entry["last_used_seq"] = _lru_seq
		if tier < int(entry.get("tier", TIER_4_LRU_WARM)):
			entry["tier"] = tier
		_hits += 1
		return false
	if _pending_loads.has(path):
		var meta: Dictionary = _pending_loads[path]
		var batches: Array = meta.get("batches", [])
		if batch_id != "" and not (batch_id in batches):
			batches.append(batch_id)
			meta["batches"] = batches
		return true

	# Allow synthetic debug pending paths even without real file existence for test harnesses
	var is_debug_pending := _debug_pending_paths.has(path)
	if not is_debug_pending and not ResourceLoader.exists(path):
		return false

	if _debug_simulated_delay_ms > 0 and not _debug_pending_paths.has(path):
		_debug_pending_paths[path] = Time.get_ticks_msec() + _debug_simulated_delay_ms

	# Godot's headless dummy renderer is not thread-safe for concurrent GLB DummyMesh RIDs.
	if DisplayServer.get_name() == "headless" and path.ends_with(".glb") and not is_debug_pending:
		var sync_res := ResourceLoader.load(path)
		if sync_res != null:
			var eff_tier := tier
			var rc := 1
			if tier == TIER_2_ACTIVE_REGION and _active_era_id != "" and era_id != _active_era_id:
				eff_tier = TIER_4_LRU_WARM
				rc = 0
			_register_resource(path, sync_res, eff_tier, rc, era_id)
			_completed_loads += 1
			if batch_id != "" and _batches.has(batch_id):
				(_batches[batch_id]["completed_paths"] as Dictionary)[path] = true
			return true
		_record_failure(path, "headless_glb_load_null")
		return false

	var dep_paths: Array[String] = []
	if DisplayServer.get_name() != "headless" and not is_debug_pending and (path.ends_with(".glb") or path.ends_with(".tscn")):
		dep_paths = _extract_texture_dependencies(path)
		for dp in dep_paths:
			_queue_threaded_load(dp, tier, era_id, false, "")

	var batches_init: Array = [batch_id] if batch_id != "" else []
	if is_debug_pending and not ResourceLoader.exists(path):
		_pending_loads[path] = {
			"tier": tier,
			"era_id": era_id,
			"started_msec": Time.get_ticks_msec(),
			"batches": batches_init,
			"critical": critical,
			"deps": dep_paths,
		}
		return true

	var use_sub_threads := (DisplayServer.get_name() != "headless")
	var err := ResourceLoader.load_threaded_request(path, "", use_sub_threads)
	if err == OK:
		_pending_loads[path] = {
			"tier": tier,
			"era_id": era_id,
			"started_msec": Time.get_ticks_msec(),
			"batches": batches_init,
			"critical": critical,
			"deps": dep_paths,
		}
		return true
	_record_failure(path, "threaded_request_err_%d" % err)
	return false


func _extract_texture_dependencies(path: String) -> Array[String]:
	var out: Array[String] = []
	if not (path.ends_with(".glb") or path.ends_with(".tscn")):
		return out
	for raw_dep in ResourceLoader.get_dependencies(path):
		var dep_path := String(raw_dep)
		if "::" in dep_path:
			for part in dep_path.split("::"):
				if part.begins_with("res://"):
					dep_path = part
					break
		var low := dep_path.to_lower()
		if (low.ends_with(".png") or low.ends_with(".jpg") or low.ends_with(".jpeg") or low.ends_with(".webp")) and not _registry.has(dep_path):
			if ResourceLoader.exists(dep_path) and not (dep_path in out):
				out.append(dep_path)
	return out


func _record_failure(path: String, reason: String) -> void:
	_failed_loads += 1
	_failed_paths[path] = reason


func _record_region_switch_delta(era_id: String, pre_mb: float, post_mb: float, evicted: int) -> void:
	_region_switch_memory_log.append({
		"era_id": era_id,
		"pre_static_mb": pre_mb,
		"post_static_mb": post_mb,
		"delta_mb": post_mb - pre_mb,
		"evicted": evicted,
		"registry_count": _registry.size(),
	})
	if _region_switch_memory_log.size() > 32:
		_region_switch_memory_log.remove_at(0)


func _register_resource(path: String, res: Resource, tier: int, ref_count: int, era_id: String) -> void:
	_lru_seq += 1
	_registry[path] = {
		"resource": res,
		"tier": tier,
		"ref_count": ref_count,
		"bytes": _estimate_resource_bytes(res, path),
		"last_used_seq": _lru_seq,
		"era_id": era_id,
	}


func _estimate_resource_bytes(res: Resource, path: String) -> int:
	if res is Texture2D:
		var tex := res as Texture2D
		var w := maxi(1, int(tex.get_width()))
		var h := maxi(1, int(tex.get_height()))
		# Account for RGBA8 + mipmaps (~1.33x) for closer GPU decoded memory accounting
		return maxi(MIN_ASSET_BYTES, int(float(w * h * 4) * 1.33))
	if res is PackedScene:
		var fsize := _file_bytes(path)
		# Decoded meshes + embedded textures occupy significantly more RAM/VRAM than compressed GLB size
		return maxi(MIN_ASSET_BYTES * 4, fsize * 3)
	var raw_sz := _file_bytes(path)
	if raw_sz > 0:
		return maxi(MIN_ASSET_BYTES, raw_sz * 2)
	return MIN_ASSET_BYTES * 4


func _file_bytes(path: String) -> int:
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var sz := int(f.get_length())
			f.close()
			return sz
	return 0


func _compute_total_bytes() -> int:
	var total := 0
	for path_v in _registry.keys():
		total += int(_registry[path_v].get("bytes", 0))
	return total
