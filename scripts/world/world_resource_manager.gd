class_name WorldResourceManager
extends RefCounted
## LIALO World Overhaul — Tiered World Streaming, Ref-Counted Cache & Predictive Loader.
## Manages 4 cache tiers with deterministic LRU eviction under memory budgets and
## threaded ResourceLoader preloading for GlobalWorldGlobe3D and regional 3D maps.

const Atlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")

const TIER_1_ESSENTIAL := 1      ## Globe, core UI, fonts, audio (never LRU evicted)
const TIER_2_ACTIVE_REGION := 2  ## Active region terrain texture, era GLB kits, shaders
const TIER_3_ENCOUNTER := 3      ## Specific encounter 2.5D character portraits, battle props
const TIER_4_LRU_WARM := 4       ## Recently visited region assets kept warm until budget ceiling

const DEFAULT_MEMORY_BUDGET_MB := 256.0
const MIN_ASSET_BYTES := 65536

const ERA_ENV_KITS := {
	"antika": [
		"res://assets/models/env_kits/env_egypt_lighthouse.glb",
		"res://assets/models/env_kits/env_egypt_pyramid.glb",
		"res://assets/models/env_kits/env_egypt_temple.glb",
		"res://assets/models/env_kits/env_egypt_village.glb",
		"res://assets/models/env_kits/env_palm_tree.glb",
		"res://assets/models/env_kits/env_sandstone_mesa.glb",
	],
	"rim": [
		"res://assets/models/env_kits/env_rome_aqueduct.glb",
		"res://assets/models/env_kits/env_rome_colosseum.glb",
		"res://assets/models/env_kits/env_rome_temple.glb",
		"res://assets/models/env_kits/env_rome_villa.glb",
		"res://assets/models/env_kits/env_cypress_tree.glb",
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
	"res://assets/maps/globe_woodcut_albedo.png",
	"res://assets/maps/globe_woodcut_mask.png",
	"res://assets/maps/world_chronicle_map_2d.png",
	"res://assets/maps/chronicle_atlas_papyrus.png",
	"res://assets/map/woodcut_storm_cloud.png",
	"res://assets/fonts/LialoDisplay.ttf",
	"res://assets/fonts/LialoBody.ttf",
]

static var _shared_instance: WorldResourceManager = null

## path -> { "resource": Resource, "tier": int, "ref_count": int, "bytes": int, "last_used_seq": int, "era_id": String }
var _registry: Dictionary = {}
## path -> { "tier": int, "era_id": String }
var _pending_loads: Dictionary = {}

var _budget_mb: float = DEFAULT_MEMORY_BUDGET_MB
var _active_era_id: String = ""
var _lru_seq: int = 0

var _hits: int = 0
var _misses: int = 0
var _evictions: int = 0
var _completed_loads: int = 0
var _last_cold_load_ms: float = 0.0
var _last_cached_load_ms: float = 0.0
var _cold_load_total_ms: float = 0.0
var _cached_load_total_ms: float = 0.0


static func shared() -> WorldResourceManager:
	if _shared_instance == null:
		_shared_instance = WorldResourceManager.new()
	return _shared_instance


func set_memory_budget_mb(mb: float) -> void:
	_budget_mb = maxf(0.1, mb)
	evict_lru_to_budget()


func get_memory_budget_mb() -> float:
	return _budget_mb


func get_active_era_id() -> String:
	return _active_era_id


func has_cached(path: String) -> bool:
	return _registry.has(path) and _registry[path].get("resource") != null


func get_ref_count(path: String) -> int:
	if not _registry.has(path):
		return 0
	return int(_registry[path].get("ref_count", 0))


func acquire(path: String, tier: int = TIER_2_ACTIVE_REGION) -> Resource:
	var clean_path := path.strip_edges()
	if clean_path == "":
		return null
	var eff_tier := clampi(tier, TIER_1_ESSENTIAL, TIER_4_LRU_WARM)

	if _registry.has(clean_path):
		var t0_hit := Time.get_ticks_usec()
		var entry: Dictionary = _registry[clean_path]
		var res_hit: Resource = entry.get("resource", null)
		if res_hit != null:
			_hits += 1
			_lru_seq += 1
			entry["last_used_seq"] = _lru_seq
			entry["ref_count"] = int(entry.get("ref_count", 0)) + 1
			var cur_tier := int(entry.get("tier", TIER_4_LRU_WARM))
			if eff_tier < cur_tier:
				entry["tier"] = eff_tier
			if eff_tier == TIER_2_ACTIVE_REGION and _active_era_id != "":
				entry["era_id"] = _active_era_id
			var dt_hit := float(Time.get_ticks_usec() - t0_hit) / 1000.0
			_last_cached_load_ms = dt_hit
			_cached_load_total_ms += dt_hit
			return res_hit

	_misses += 1
	var t0_miss := Time.get_ticks_usec()
	var loaded: Resource = null

	if _pending_loads.has(clean_path):
		var st := ResourceLoader.load_threaded_get_status(clean_path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			loaded = ResourceLoader.load_threaded_get(clean_path)
		_pending_loads.erase(clean_path)

	if loaded == null and ResourceLoader.exists(clean_path):
		loaded = ResourceLoader.load(clean_path)

	var dt_miss := float(Time.get_ticks_usec() - t0_miss) / 1000.0
	_last_cold_load_ms = dt_miss
	_cold_load_total_ms += dt_miss

	if loaded == null:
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
		if t == TIER_4_LRU_WARM or rc <= 0:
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


func switch_active_region(era_id: String) -> Dictionary:
	var clean_era := era_id.strip_edges().to_lower()

	# Demote previous Tier 2 & Tier 3 assets to Tier 4 LRU Warm so they remain
	# cached until the memory budget ceiling triggers deterministic LRU eviction.
	for path_v in _registry.keys():
		var p := String(path_v)
		var entry: Dictionary = _registry[p]
		var t := int(entry.get("tier", TIER_4_LRU_WARM))
		if t == TIER_2_ACTIVE_REGION or t == TIER_3_ENCOUNTER:
			entry["tier"] = TIER_4_LRU_WARM
			entry["ref_count"] = 0

	_active_era_id = clean_era
	var acquired_paths: Array[String] = []
	for p in _build_era_asset_paths(clean_era):
		if ResourceLoader.exists(p):
			var res := acquire(p, TIER_2_ACTIVE_REGION)
			if res != null:
				acquired_paths.append(p)

	var evicted := evict_lru_to_budget()
	return {
		"era_id": clean_era,
		"acquired": acquired_paths.size(),
		"evicted": evicted,
		"telemetry": get_telemetry(),
	}


func preload_tier1_globe() -> int:
	var queued := 0
	for p in TIER1_ESSENTIAL_PATHS:
		if _queue_threaded_load(p, TIER_1_ESSENTIAL, ""):
			queued += 1
	return queued


func preload_era_predictive(era_id: String) -> int:
	var clean_era := era_id.strip_edges().to_lower()
	var queued := 0
	for p in _build_era_asset_paths(clean_era):
		if _queue_threaded_load(p, TIER_2_ACTIVE_REGION, clean_era):
			queued += 1
	return queued


func preload_encounter(era_id: String, encounter_idx: int) -> int:
	var clean_era := era_id.strip_edges().to_lower()
	var enc := Atlas.get_encounter(clean_era, encounter_idx)
	if enc.is_empty():
		return 0
	var char_25d := String(enc.get("char_25d_id", enc.get("char_id", "")))
	var queued := 0
	if char_25d != "":
		var base_dir := "res://assets/characters/25d_multi/%s/" % char_25d
		for fname in ["L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"]:
			if _queue_threaded_load(base_dir + fname, TIER_3_ENCOUNTER, clean_era):
				queued += 1
	var opp_glb := "res://assets/models/opponents/opp_%s.glb" % clean_era
	if _queue_threaded_load(opp_glb, TIER_3_ENCOUNTER, clean_era):
		queued += 1
	return queued


func poll_threaded_loads() -> Dictionary:
	var keys := _pending_loads.keys()
	if keys.is_empty():
		return {"progress": 1.0, "pending": 0, "completed": _completed_loads}

	var sum_progress := 0.0
	var still_pending := 0
	for path_v in keys:
		var p := String(path_v)
		var meta: Dictionary = _pending_loads[p]
		var progress_arr := []
		var status := ResourceLoader.load_threaded_get_status(p, progress_arr)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var res := ResourceLoader.load_threaded_get(p)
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
				evict_lru_to_budget()
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_pending_loads.erase(p)
		else:
			still_pending += 1
			var item_prog := float(progress_arr[0]) if not progress_arr.is_empty() else 0.0
			sum_progress += clampf(item_prog, 0.0, 1.0)

	var total_prog := 1.0 if still_pending == 0 else clampf(sum_progress / float(still_pending), 0.0, 0.99)
	return {
		"progress": total_prog,
		"pending": still_pending,
		"completed": _completed_loads,
	}


func get_telemetry() -> Dictionary:
	var tier_counts := {
		TIER_1_ESSENTIAL: 0,
		TIER_2_ACTIVE_REGION: 0,
		TIER_3_ENCOUNTER: 0,
		TIER_4_LRU_WARM: 0,
	}
	var total_bytes := 0
	for path_v in _registry.keys():
		var entry: Dictionary = _registry[path_v]
		var t := int(entry.get("tier", TIER_4_LRU_WARM))
		tier_counts[t] = int(tier_counts.get(t, 0)) + 1
		total_bytes += int(entry.get("bytes", 0))

	return {
		"hits": _hits,
		"misses": _misses,
		"evictions": _evictions,
		"cold_load_ms": _last_cold_load_ms,
		"cached_load_ms": _last_cached_load_ms,
		"avg_cold_load_ms": (_cold_load_total_ms / float(_misses)) if _misses > 0 else 0.0,
		"avg_cached_load_ms": (_cached_load_total_ms / float(_hits)) if _hits > 0 else 0.0,
		"tier_counts": tier_counts,
		"estimated_mb": float(total_bytes) / (1024.0 * 1024.0),
		"budget_mb": _budget_mb,
		"active_era_id": _active_era_id,
		"pending_loads": _pending_loads.size(),
	}


func release_by_prefix(prefix: String) -> int:
	var freed := 0
	for path_v in _registry.keys():
		var p := String(path_v)
		if p.begins_with(prefix):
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


func clear_all_for_test() -> void:
	_registry.clear()
	_pending_loads.clear()
	_budget_mb = DEFAULT_MEMORY_BUDGET_MB
	_active_era_id = ""
	_lru_seq = 0
	_hits = 0
	_misses = 0
	_evictions = 0
	_completed_loads = 0
	_last_cold_load_ms = 0.0
	_last_cached_load_ms = 0.0
	_cold_load_total_ms = 0.0
	_cached_load_total_ms = 0.0


func _build_era_asset_paths(era_id: String) -> Array[String]:
	var paths: Array[String] = []
	if era_id == "":
		return paths
	paths.append("res://assets/maps/terrain_%s.png" % era_id)
	paths.append("res://assets/maps/era_medallion_%s.png" % era_id)
	paths.append("res://assets/maps/region_%s.png" % era_id)
	paths.append("res://assets/models/map/landmark_%s.glb" % era_id)
	var kits: Array = ERA_ENV_KITS.get(era_id, [])
	for kit_p in kits:
		paths.append(String(kit_p))
	return paths


func _queue_threaded_load(path: String, tier: int, era_id: String) -> bool:
	if path == "":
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
		return true
	if not ResourceLoader.exists(path):
		return false
	# Godot's headless dummy renderer is not thread-safe for concurrent GLB DummyMesh RIDs.
	if DisplayServer.get_name() == "headless" and path.ends_with(".glb"):
		var sync_res := ResourceLoader.load(path)
		if sync_res != null:
			var eff_tier := tier
			var rc := 1
			if tier == TIER_2_ACTIVE_REGION and _active_era_id != "" and era_id != _active_era_id:
				eff_tier = TIER_4_LRU_WARM
				rc = 0
			_register_resource(path, sync_res, eff_tier, rc, era_id)
			_completed_loads += 1
			return true
		return false
	var err := ResourceLoader.load_threaded_request(path)
	if err == OK:
		_pending_loads[path] = {"tier": tier, "era_id": era_id}
		return true
	return false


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
		return maxi(MIN_ASSET_BYTES, w * h * 4)
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var sz := int(f.get_length())
			f.close()
			return maxi(MIN_ASSET_BYTES, sz * 2)
	return MIN_ASSET_BYTES * 4


func _compute_total_bytes() -> int:
	var total := 0
	for path_v in _registry.keys():
		total += int(_registry[path_v].get("bytes", 0))
	return total
