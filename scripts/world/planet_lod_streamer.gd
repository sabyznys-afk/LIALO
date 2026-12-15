class_name PlanetLodStreamer
extends Node3D
## LIALO Planet LOD Streamer — 3-Tier World Streaming, CPU Country LUT Picking & Level 3 Relief Patch.
## Manages non-blocking async tile streaming via WorldResourceManager with strict LRU eviction,
## CPU Country ID LUT lookup, shader uniform interpolation, and a curved 48x48 Level 3 local terrain mesh.

const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const WorldResourceManager := preload("res://scripts/world/world_resource_manager.gd")

const LOD_GLOBAL: int = 1
const LOD_REGIONAL: int = 2
const LOD_LOCAL: int = 3

const DIST_REGIONAL_THRESHOLD: float = 44.0
const DIST_LOCAL_THRESHOLD: float = 34.5
const MAX_CACHED_TILES: int = 4

const MANIFEST_PATH: String = "res://assets/maps/planet_lod/planet_lod_manifest.json"
const CATALOG_PATH: String = "res://assets/maps/planet_lod/countries_catalog.json"
const LUT_PATH: String = "res://assets/maps/planet_lod/country_id_lut.png"

const TILE_SEARCH_RADIUS_DEG: float = 26.0
const LOCAL_PATCH_GRID_SIZE: int = 72
const LOCAL_PATCH_HALF_SPAN_DEG: float = 6.0
const LOCAL_PATCH_BASE_OFFSET: float = 0.08
const LOCAL_PATCH_ELEV_SCALE: float = 0.72
const LOCAL_PATCH_RECENTER_THRESHOLD_DEG: float = 1.25

var _earth_mat: ShaderMaterial = null
var _earth_radius: float = 27.0

var _tiles: Array[Dictionary] = []
var _tiles_by_id: Dictionary = {}          ## tile_id -> Dictionary
var _countries_by_id: Dictionary = {}      ## int -> Dictionary
var _countries_by_iso: Dictionary = {}     ## String (UPPER) -> Dictionary
var _lut_image: Image = null
var _lut_width: int = 0
var _lut_height: int = 0

var _active_lod: int = LOD_GLOBAL
var _active_tile_id: String = ""
var _last_evaluated_tile_id: String = ""
var _pending_tile_id: String = ""
var _pending_batch_id: String = ""
var _pending_paths: Dictionary = {}        ## tile_id -> { "albedo": String, "elev": String, "batch_id": String }

var _tile_cache: Dictionary = {}           ## tile_id -> { "tile": Dictionary, "albedo_tex": Texture2D, "elev_tex": Texture2D, "elev_image": Image, "last_used_seq": int }
var _lru_seq: int = 0

var _cache_hits: int = 0
var _cache_misses: int = 0
var _evictions: int = 0
var _cancelled_requests: int = 0

var _border_visibility: float = 0.15
var _regional_blend: float = 0.0
var _selected_country_id: int = 0
var _hovered_country_id: int = 0
var _last_update_usec: int = 0

var _local_patch_mesh_inst: MeshInstance3D = null
var _local_patch_mat: ShaderMaterial = null
var _local_patch_active: bool = false
var _local_patch_max_disp: float = 0.0
var _patch_built_tile_id: String = ""
var _patch_built_center_lat: float = 999.0
var _patch_built_center_lon: float = 999.0
var _local_patch_alpha: float = 0.0
var _patch_prewarm_ticks: int = 0


func setup(earth_mat: ShaderMaterial, earth_radius: float = 27.0) -> void:
	_earth_mat = earth_mat
	_earth_radius = maxf(0.1, earth_radius)
	_ensure_local_patch_node()
	_load_manifest()
	_load_countries_catalog()
	_load_country_lut()
	if _earth_mat != null:
		_earth_mat.set_shader_parameter("border_visibility", _border_visibility)
		_earth_mat.set_shader_parameter("regional_blend", 0.0)
		_earth_mat.set_shader_parameter("selected_country_id", float(_selected_country_id))
		_earth_mat.set_shader_parameter("hovered_country_id", float(_hovered_country_id))


func set_selected_country_id(country_id: int) -> void:
	_selected_country_id = maxi(0, country_id)
	if _earth_mat != null:
		_earth_mat.set_shader_parameter("selected_country_id", float(_selected_country_id))


func set_hovered_country_id(country_id: int) -> void:
	_hovered_country_id = maxi(0, country_id)
	if _earth_mat != null:
		_earth_mat.set_shader_parameter("hovered_country_id", float(_hovered_country_id))


func get_active_lod() -> int:
	return _active_lod


func get_countries_count() -> int:
	return _countries_by_id.size()


func get_tiles_count() -> int:
	return _tiles.size()


func get_local_patch_mesh_instance() -> MeshInstance3D:
	return _local_patch_mesh_inst


func lookup_country_at_lat_lon(geo_lat: float, geo_lon: float) -> Dictionary:
	if _lut_image == null or _lut_width <= 0 or _lut_height <= 0:
		return {}
	var w_ll: Vector2 = GeographicLocator.stylize_lat_lon(geo_lat, geo_lon)
	var u: float = clampf(fposmod((w_ll.y + 180.0) / 360.0, 1.0), 0.0, 0.999999)
	var v: float = clampf((90.0 - w_ll.x) / 180.0, 0.0, 0.999999)
	var px: int = clampi(int(floor(u * float(_lut_width))), 0, _lut_width - 1)
	var py: int = clampi(int(floor(v * float(_lut_height))), 0, _lut_height - 1)
	var col: Color = _lut_image.get_pixel(px, py)
	var cid: int = int(col.r8) + int(col.g8) * 256
	if cid == 0 or not _countries_by_id.has(cid):
		return {}
	var entry: Dictionary = _countries_by_id[cid]
	return entry.duplicate(true)


func get_country_by_iso(iso_a3: String) -> Dictionary:
	var key: String = iso_a3.strip_edges().to_upper()
	if key == "" or not _countries_by_iso.has(key):
		return {}
	var entry: Dictionary = _countries_by_iso[key]
	return entry.duplicate(true)


func update_lod(
	cam_dist: float,
	focus_lat: float,
	focus_lon: float,
	predictive_lat: float = 999.0,
	predictive_lon: float = 999.0
) -> void:
	var dt: float = _compute_step_dt()
	var smooth_rate: float = clampf(dt * 8.5, 0.0, 1.0)

	if cam_dist < DIST_LOCAL_THRESHOLD:
		_active_lod = LOD_LOCAL
	elif cam_dist < DIST_REGIONAL_THRESHOLD:
		_active_lod = LOD_REGIONAL
	else:
		_active_lod = LOD_GLOBAL

	var zoom_t: float = clampf(inverse_lerp(DIST_REGIONAL_THRESHOLD + 8.0, DIST_LOCAL_THRESHOLD, cam_dist), 0.0, 1.0)
	var target_border_vis: float = lerpf(0.15, 0.78, zoom_t)
	_border_visibility = lerpf(_border_visibility, target_border_vis, smooth_rate)
	if _earth_mat != null:
		_earth_mat.set_shader_parameter("border_visibility", _border_visibility)

	var wrm: WorldResourceManager = WorldResourceManager.shared()
	wrm.poll_threaded_loads()
	_collect_ready_pending_tiles(wrm)

	var w_focus: Vector2 = GeographicLocator.stylize_lat_lon(focus_lat, focus_lon)
	var w_focus_lat: float = w_focus.x
	var w_focus_lon: float = w_focus.y
	var w_pred_lat: float = 999.0
	var w_pred_lon: float = 999.0
	if absf(predictive_lat) <= 90.0 and absf(predictive_lon) <= 360.0:
		var w_pred: Vector2 = GeographicLocator.stylize_lat_lon(predictive_lat, predictive_lon)
		w_pred_lat = w_pred.x
		w_pred_lon = w_pred.y

	var in_regional_band: bool = cam_dist < (DIST_REGIONAL_THRESHOLD + 6.0)
	var desired_tile_id: String = ""
	if in_regional_band:
		desired_tile_id = _find_best_matching_tile_id(w_focus_lat, w_focus_lon, w_pred_lat, w_pred_lon)
	var prefetch_id: String = _find_predictive_tile_id(w_pred_lat, w_pred_lon)
	if prefetch_id != "" and prefetch_id != desired_tile_id and _tile_cache.size() < MAX_CACHED_TILES:
		_request_tile_if_needed(prefetch_id, wrm, false)

	if desired_tile_id != _last_evaluated_tile_id:
		_last_evaluated_tile_id = desired_tile_id
		if desired_tile_id != "":
			if _tile_cache.has(desired_tile_id):
				_cache_hits += 1
				_touch_cached_tile(desired_tile_id)
			else:
				_cache_misses += 1
				_cancel_stale_pending_requests(desired_tile_id, wrm)
				_request_tile_if_needed(desired_tile_id, wrm, true)
		else:
			_cancel_stale_pending_requests("", wrm)
	elif desired_tile_id != "" and not _tile_cache.has(desired_tile_id):
		_request_tile_if_needed(desired_tile_id, wrm, true)

	# Re-collect immediately in case WorldResourceManager already had the tile cached
	_collect_ready_pending_tiles(wrm)

	if desired_tile_id != "" and _tile_cache.has(desired_tile_id):
		_active_tile_id = desired_tile_id
		_touch_cached_tile(desired_tile_id)
	elif desired_tile_id == "":
		_active_tile_id = ""
	elif not _tile_cache.has(_active_tile_id):
		_active_tile_id = ""

	var target_blend: float = 0.0
	if _active_tile_id != "" and _tile_cache.has(_active_tile_id) and cam_dist < (DIST_REGIONAL_THRESHOLD + 4.0):
		var blend_t: float = clampf(inverse_lerp(DIST_REGIONAL_THRESHOLD + 4.0, DIST_REGIONAL_THRESHOLD - 2.0, cam_dist), 0.0, 1.0)
		target_blend = blend_t
		_apply_active_tile_to_earth_shader(_active_tile_id)

	_regional_blend = lerpf(_regional_blend, target_blend, smooth_rate)
	if target_blend <= 0.001 and _regional_blend < 0.005:
		_regional_blend = 0.0
	if _earth_mat != null:
		_earth_mat.set_shader_parameter("regional_blend", _regional_blend)

	_update_local_terrain_patch(cam_dist, w_focus_lat, w_focus_lon, smooth_rate)


func get_telemetry() -> Dictionary:
	var cached_ids: Array[String] = []
	for k_v in _tile_cache.keys():
		cached_ids.append(String(k_v))
	cached_ids.sort()
	return {
		"active_lod": _active_lod,
		"active_tile_id": _active_tile_id,
		"cached_tile_ids": cached_ids,
		"cache_hits": _cache_hits,
		"cache_misses": _cache_misses,
		"evictions": _evictions,
		"cancelled_requests": _cancelled_requests,
		"local_patch_active": _local_patch_active,
		"local_patch_max_disp": _local_patch_max_disp,
		"countries_count": _countries_by_id.size(),
	}


func _compute_step_dt() -> float:
	var now_usec: int = Time.get_ticks_usec()
	if _last_update_usec <= 0:
		_last_update_usec = now_usec
		return 1.0 / 60.0
	var dt: float = float(now_usec - _last_update_usec) / 1000000.0
	_last_update_usec = now_usec
	return clampf(dt, 0.004, 0.1)


func _load_manifest() -> void:
	_tiles.clear()
	_tiles_by_id.clear()
	if not FileAccess.file_exists(MANIFEST_PATH):
		return
	var raw_text: String = FileAccess.get_file_as_string(MANIFEST_PATH)
	if raw_text.strip_edges() == "":
		return
	var parsed: Variant = JSON.parse_string(raw_text)
	var raw_list: Array = []
	if parsed is Dictionary:
		var root_dict: Dictionary = parsed as Dictionary
		var tiles_v: Variant = root_dict.get("tiles", [])
		if tiles_v is Array:
			raw_list = tiles_v as Array
		elif tiles_v is Dictionary:
			var tiles_dict: Dictionary = tiles_v as Dictionary
			for k_v in tiles_dict.keys():
				var entry_v: Variant = tiles_dict[k_v]
				if entry_v is Dictionary:
					var copy_d: Dictionary = (entry_v as Dictionary).duplicate(true)
					if not copy_d.has("tile_id") and not copy_d.has("id"):
						copy_d["tile_id"] = String(k_v)
					raw_list.append(copy_d)
	elif parsed is Array:
		raw_list = parsed as Array

	for item_v in raw_list:
		if item_v is Dictionary:
			var norm: Dictionary = _normalize_tile_entry(item_v as Dictionary)
			var tid: String = str(norm.get("tile_id", ""))
			if tid != "":
				_tiles.append(norm)
				_tiles_by_id[tid] = norm


func _normalize_tile_entry(raw: Dictionary) -> Dictionary:
	var tid: String = str(raw.get("tile_id", raw.get("id", ""))).strip_edges()
	var era_id: String = str(raw.get("era_id", "")).strip_edges()
	var albedo_path: String = str(raw.get("albedo_path", "")).strip_edges()
	var elev_path: String = str(raw.get("elev_path", raw.get("elevation_path", raw.get("height_path", "")))).strip_edges()

	var lon_min: float = float(raw.get("lon_min", 0.0))
	var lat_min: float = float(raw.get("lat_min", 0.0))
	var lon_max: float = float(raw.get("lon_max", 0.0))
	var lat_max: float = float(raw.get("lat_max", 0.0))

	var bounds_v: Variant = raw.get("bounds", raw.get("bbox", null))
	if bounds_v is Array:
		var barr: Array = bounds_v as Array
		if barr.size() >= 4:
			lon_min = float(barr[0])
			lat_min = float(barr[1])
			lon_max = float(barr[2])
			lat_max = float(barr[3])
	elif bounds_v is Dictionary:
		var bd: Dictionary = bounds_v as Dictionary
		lon_min = float(bd.get("lon_min", lon_min))
		lat_min = float(bd.get("lat_min", lat_min))
		lon_max = float(bd.get("lon_max", lon_max))
		lat_max = float(bd.get("lat_max", lat_max))

	var lon_span: float = lon_max - lon_min
	if lon_span < 0.0:
		lon_span += 360.0
	var center_lat: float = float(raw.get("center_lat", raw.get("lat", (lat_min + lat_max) * 0.5)))
	var default_clon: float = _wrap_lon_180(lon_min + lon_span * 0.5)
	var center_lon: float = float(raw.get("center_lon", raw.get("lon", default_clon)))

	return {
		"tile_id": tid,
		"era_id": era_id,
		"albedo_path": albedo_path,
		"elev_path": elev_path,
		"lon_min": lon_min,
		"lat_min": lat_min,
		"lon_max": lon_max,
		"lat_max": lat_max,
		"center_lat": center_lat,
		"center_lon": center_lon,
	}


func _load_countries_catalog() -> void:
	_countries_by_id.clear()
	_countries_by_iso.clear()
	if not FileAccess.file_exists(CATALOG_PATH):
		return
	var raw_text: String = FileAccess.get_file_as_string(CATALOG_PATH)
	if raw_text.strip_edges() == "":
		return
	var parsed: Variant = JSON.parse_string(raw_text)
	var items: Array = []
	if parsed is Dictionary:
		var root_d: Dictionary = parsed as Dictionary
		var c_v: Variant = root_d.get("countries_by_id", root_d.get("countries", null))
		if c_v is Array:
			items = c_v as Array
		elif c_v is Dictionary:
			var cd: Dictionary = c_v as Dictionary
			for k_v in cd.keys():
				var ev: Variant = cd[k_v]
				if ev is Dictionary:
					var copy_d: Dictionary = (ev as Dictionary).duplicate(true)
					if not copy_d.has("id") and String(k_v).is_valid_int():
						copy_d["id"] = int(String(k_v))
					items.append(copy_d)
		else:
			for k_v in root_d.keys():
				var ev2: Variant = root_d[k_v]
				if ev2 is Dictionary:
					var copy_d2: Dictionary = (ev2 as Dictionary).duplicate(true)
					if not copy_d2.has("id") and String(k_v).is_valid_int():
						copy_d2["id"] = int(String(k_v))
					items.append(copy_d2)
	elif parsed is Array:
		items = parsed as Array

	for item_v in items:
		if item_v is Dictionary:
			var raw_c: Dictionary = item_v as Dictionary
			var cid: int = int(raw_c.get("id", 0))
			if cid <= 0:
				continue
			var iso: String = str(raw_c.get("iso_a3", "")).strip_edges().to_upper()
			var cname: String = str(raw_c.get("name", "")).strip_edges()
			var era_id: String = str(raw_c.get("era_id", "")).strip_edges()
			var clat: float = float(raw_c.get("centroid_lat", raw_c.get("lat", 0.0)))
			var clon: float = float(raw_c.get("centroid_lon", raw_c.get("lon", 0.0)))
			var w_fallback: Vector2 = GeographicLocator.stylize_lat_lon(clat, clon)
			var wlat: float = float(raw_c.get("warped_lat", w_fallback.x))
			var wlon: float = float(raw_c.get("warped_lon", w_fallback.y))
			var bbox_v: Variant = raw_c.get("bbox", [])
			var entry: Dictionary = {
				"id": cid,
				"iso_a3": iso,
				"name": cname,
				"era_id": era_id,
				"centroid_lat": clat,
				"centroid_lon": clon,
				"warped_lat": wlat,
				"warped_lon": wlon,
				"bbox": bbox_v.duplicate(true) if (bbox_v is Array or bbox_v is Dictionary) else bbox_v,
			}
			_countries_by_id[cid] = entry
			if iso != "":
				_countries_by_iso[iso] = entry


func _load_country_lut() -> void:
	_lut_image = null
	_lut_width = 0
	_lut_height = 0
	if not FileAccess.file_exists(LUT_PATH):
		if _earth_mat != null:
			_earth_mat.set_shader_parameter("country_lut_enabled", 0.0)
		return

	var img: Image = null
	var gpu_tex: Texture2D = null
	var abs_lut: String = ProjectSettings.globalize_path(LUT_PATH)
	if FileAccess.file_exists(abs_lut):
		var direct_img: Image = Image.load_from_file(abs_lut)
		if direct_img != null and not direct_img.is_empty():
			img = direct_img

	if ResourceLoader.exists(LUT_PATH):
		var loaded_res: Resource = ResourceLoader.load(LUT_PATH)
		if loaded_res is Texture2D:
			gpu_tex = loaded_res as Texture2D
			if img == null:
				var tex_img: Image = gpu_tex.get_image()
				if tex_img != null:
					if tex_img.is_compressed():
						tex_img.decompress()
					img = tex_img

	if img != null and not img.is_empty():
		_lut_image = img
		_lut_width = img.get_width()
		_lut_height = img.get_height()
		if gpu_tex == null:
			gpu_tex = ImageTexture.create_from_image(img)

	if _earth_mat != null:
		if gpu_tex != null:
			_earth_mat.set_shader_parameter("country_lut_tex", gpu_tex)
			_earth_mat.set_shader_parameter("country_lut_enabled", 1.0)
		else:
			_earth_mat.set_shader_parameter("country_lut_enabled", 0.0)


func _find_predictive_tile_id(predictive_lat: float, predictive_lon: float) -> String:
	if _tiles.is_empty():
		return ""
	if absf(predictive_lat) > 90.0 or absf(predictive_lon) > 360.0:
		return ""
	var best_id: String = ""
	var best_dist: float = 1e9
	for tile in _tiles:
		if _is_point_in_tile_bounds(predictive_lat, predictive_lon, tile):
			var d: float = _great_circle_deg(predictive_lat, predictive_lon, float(tile["center_lat"]), float(tile["center_lon"]))
			if d < best_dist:
				best_dist = d
				best_id = str(tile["tile_id"])
	return best_id


func _find_best_matching_tile_id(
	focus_lat: float,
	focus_lon: float,
	predictive_lat: float,
	predictive_lon: float
) -> String:
	if _tiles.is_empty():
		return ""

	var best_inside_id: String = ""
	var best_inside_dist: float = 1e9
	var best_near_id: String = ""
	var best_near_dist: float = 1e9

	for tile in _tiles:
		var tid: String = str(tile["tile_id"])
		var clat: float = float(tile["center_lat"])
		var clon: float = float(tile["center_lon"])
		var d_deg: float = _great_circle_deg(focus_lat, focus_lon, clat, clon)
		if _is_point_in_tile_bounds(focus_lat, focus_lon, tile):
			if d_deg < best_inside_dist:
				best_inside_dist = d_deg
				best_inside_id = tid
		elif d_deg <= TILE_SEARCH_RADIUS_DEG:
			if d_deg < best_near_dist:
				best_near_dist = d_deg
				best_near_id = tid

	if best_inside_id != "":
		return best_inside_id
	if best_near_id != "":
		return best_near_id
	return _find_predictive_tile_id(predictive_lat, predictive_lon)


func _is_point_in_tile_bounds(lat_deg: float, lon_deg: float, tile: Dictionary) -> bool:
	var lat_min: float = float(tile["lat_min"])
	var lat_max: float = float(tile["lat_max"])
	if lat_deg < lat_min or lat_deg > lat_max:
		return false
	var lon_min: float = _wrap_lon_180(float(tile["lon_min"]))
	var lon_max: float = _wrap_lon_180(float(tile["lon_max"]))
	var w_lon: float = _wrap_lon_180(lon_deg)
	if lon_min <= lon_max:
		return w_lon >= lon_min and w_lon <= lon_max
	# Antimeridian-crossing tile
	return w_lon >= lon_min or w_lon <= lon_max


func _request_tile_if_needed(tile_id: String, wrm: WorldResourceManager, set_as_pending: bool) -> void:
	if tile_id == "" or _tile_cache.has(tile_id) or _pending_paths.has(tile_id):
		return
	if not _tiles_by_id.has(tile_id):
		return
	var tile: Dictionary = _tiles_by_id[tile_id]
	var albedo_path: String = str(tile.get("albedo_path", ""))
	var elev_path: String = str(tile.get("elev_path", ""))
	var era_id: String = str(tile.get("era_id", ""))
	var paths: Array[String] = []
	if albedo_path != "":
		paths.append(albedo_path)
	if elev_path != "" and elev_path != albedo_path:
		paths.append(elev_path)
	if paths.is_empty():
		return

	var batch_id: String = "planet_lod_" + tile_id
	wrm.request_batch_async(batch_id, paths, WorldResourceManager.TIER_2_ACTIVE_REGION, era_id)
	_pending_paths[tile_id] = {
		"albedo": albedo_path,
		"elev": elev_path,
		"batch_id": batch_id,
	}
	if set_as_pending:
		_pending_tile_id = tile_id
		_pending_batch_id = batch_id


func _cancel_stale_pending_requests(keep_tile_id: String, wrm: WorldResourceManager) -> void:
	var to_cancel: Array[String] = []
	for tid_v in _pending_paths.keys():
		var tid: String = String(tid_v)
		if tid != keep_tile_id:
			to_cancel.append(tid)
	for tid in to_cancel:
		var meta: Dictionary = _pending_paths[tid]
		var bid: String = str(meta.get("batch_id", ""))
		if bid != "":
			wrm.cancel_batch(bid)
		_pending_paths.erase(tid)
		_cancelled_requests += 1
		if _pending_tile_id == tid:
			_pending_tile_id = ""
			_pending_batch_id = ""


func _collect_ready_pending_tiles(wrm: WorldResourceManager) -> void:
	if _pending_paths.is_empty():
		return
	var completed_ids: Array[String] = []
	var failed_ids: Array[String] = []

	for tid_v in _pending_paths.keys():
		var tid: String = String(tid_v)
		var meta: Dictionary = _pending_paths[tid]
		var bid: String = str(meta.get("batch_id", ""))
		var albedo_path: String = str(meta.get("albedo", ""))
		var elev_path: String = str(meta.get("elev", ""))

		var status_info: Dictionary = wrm.get_batch_status(bid)
		if bool(status_info.get("cancelled", false)):
			failed_ids.append(tid)
			continue

		var albedo_res: Resource = _acquire_if_ready(albedo_path, wrm) if albedo_path != "" else null
		var elev_res: Resource = _acquire_if_ready(elev_path, wrm) if elev_path != "" else null

		var albedo_failed: bool = (albedo_path == "") or (albedo_res == null and not wrm.is_pending(albedo_path) and _is_path_failed_in_batch(albedo_path, status_info))
		var elev_pending: bool = (elev_path != "") and (elev_res == null) and wrm.is_pending(elev_path)
		var albedo_pending: bool = (albedo_path != "") and (albedo_res == null) and wrm.is_pending(albedo_path)

		if albedo_failed:
			failed_ids.append(tid)
			continue

		if not albedo_pending and not elev_pending:
			if albedo_res is Texture2D:
				var albedo_tex: Texture2D = albedo_res as Texture2D
				var elev_tex: Texture2D = elev_res as Texture2D if (elev_res is Texture2D) else null
				var elev_img: Image = _extract_elev_image(elev_tex)
				if _tiles_by_id.has(tid):
					var tile_entry: Dictionary = _tiles_by_id[tid]
					_lru_seq += 1
					_tile_cache[tid] = {
						"tile": tile_entry,
						"albedo_tex": albedo_tex,
						"elev_tex": elev_tex,
						"elev_image": elev_img,
						"last_used_seq": _lru_seq,
					}
					completed_ids.append(tid)
			elif bool(status_info.get("ready", false)) or bool(status_info.get("timed_out", false)):
				failed_ids.append(tid)

	for tid in completed_ids:
		_pending_paths.erase(tid)
		if _pending_tile_id == tid:
			_pending_tile_id = ""
			_pending_batch_id = ""
	for tid in failed_ids:
		_pending_paths.erase(tid)
		if _pending_tile_id == tid:
			_pending_tile_id = ""
			_pending_batch_id = ""

	_evict_tile_cache_to_limit(wrm)


func _acquire_if_ready(path: String, wrm: WorldResourceManager) -> Resource:
	var clean: String = path.strip_edges()
	if clean == "":
		return null
	var cached: Resource = wrm.get_cached(clean, false, WorldResourceManager.TIER_2_ACTIVE_REGION)
	if cached != null:
		return cached
	if wrm.is_pending(clean):
		var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(clean)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			return wrm.acquire(clean, WorldResourceManager.TIER_2_ACTIVE_REGION, false)
	return null


func _is_path_failed_in_batch(path: String, status_info: Dictionary) -> bool:
	var failed_v: Variant = status_info.get("failed_paths", [])
	if failed_v is Array:
		return path in (failed_v as Array)
	return false


func _extract_elev_image(elev_tex: Texture2D) -> Image:
	if elev_tex == null:
		return null
	var img: Image = elev_tex.get_image()
	if img != null and img.is_compressed():
		img.decompress()
	return img


func _touch_cached_tile(tile_id: String) -> void:
	if not _tile_cache.has(tile_id):
		return
	_lru_seq += 1
	var entry: Dictionary = _tile_cache[tile_id]
	entry["last_used_seq"] = _lru_seq


func _evict_tile_cache_to_limit(wrm: WorldResourceManager) -> void:
	while _tile_cache.size() > MAX_CACHED_TILES:
		var oldest_id: String = ""
		var oldest_seq: int = 2147483647
		for tid_v in _tile_cache.keys():
			var tid: String = String(tid_v)
			if tid == _active_tile_id and _tile_cache.size() > 1:
				continue
			var entry: Dictionary = _tile_cache[tid]
			var seq: int = int(entry.get("last_used_seq", 0))
			if seq < oldest_seq:
				oldest_seq = seq
				oldest_id = tid
		if oldest_id == "":
			break
		var victim: Dictionary = _tile_cache[oldest_id]
		var tile: Dictionary = victim.get("tile", {}) as Dictionary
		var ap: String = str(tile.get("albedo_path", ""))
		var ep: String = str(tile.get("elev_path", ""))
		if ap != "":
			wrm.release(ap)
		if ep != "":
			wrm.release(ep)
		_tile_cache.erase(oldest_id)
		_evictions += 1


func _apply_active_tile_to_earth_shader(tile_id: String) -> void:
	if _earth_mat == null or not _tile_cache.has(tile_id):
		return
	var cached: Dictionary = _tile_cache[tile_id]
	var tile: Dictionary = cached.get("tile", {}) as Dictionary
	var bounds_v: Vector4 = Vector4(
		float(tile.get("lon_min", 0.0)),
		float(tile.get("lat_min", 0.0)),
		float(tile.get("lon_max", 1.0)),
		float(tile.get("lat_max", 1.0))
	)
	_earth_mat.set_shader_parameter("regional_bounds", bounds_v)
	var alb: Texture2D = cached.get("albedo_tex", null) as Texture2D
	if alb != null:
		_earth_mat.set_shader_parameter("regional_albedo_tex", alb)
	var elv: Texture2D = cached.get("elev_tex", null) as Texture2D
	if elv != null:
		_earth_mat.set_shader_parameter("regional_elev_tex", elv)


func _ensure_local_patch_node() -> void:
	if is_instance_valid(_local_patch_mesh_inst):
		return
	_local_patch_mesh_inst = MeshInstance3D.new()
	_local_patch_mesh_inst.name = "LocalTerrainReliefPatch"
	_local_patch_mesh_inst.visible = false
	_local_patch_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D patch_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D krea_mountain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_forest_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_detail_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_height_ao_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float krea_patch_enabled = 0.0;
uniform float krea_patch_detail_enabled = 0.0;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float patch_alpha = 1.0;

varying vec3 v_sphere_n;
varying vec3 v_geom_normal;
varying float v_elev_norm;

void vertex() {
	v_sphere_n = normalize(VERTEX);
	v_geom_normal = normalize(NORMAL);
	v_elev_norm = COLOR.r;
}

void fragment() {
	if (v_elev_norm < 0.003) {
		discard;
	}
	vec3 alb = texture(patch_albedo_tex, UV).rgb;
	float ao = 1.0;
	vec3 det_n = vec3(0.5, 0.5, 1.0);
	if (krea_patch_enabled > 0.5) {
		vec3 km = texture(krea_mountain_tex, UV * 3.5).rgb;
		vec3 kf = texture(krea_forest_tex, UV * 3.5).rgb;
		float desert_w = smoothstep(0.14, 0.36, (alb.r - alb.b) - max(0.0, alb.g - alb.r * 0.96));
		vec3 low_detail = mix(kf, vec3(1.06, 0.98, 0.84), desert_w);
		float ridge_w = smoothstep(0.28, 0.72, v_elev_norm);
		vec3 k_blend = mix(low_detail, km, ridge_w);
		float cliff_w = smoothstep(0.08, 0.30, 1.0 - clamp(dot(normalize(v_geom_normal), normalize(v_sphere_n)), 0.0, 1.0));
		k_blend = mix(k_blend, km * vec3(0.84, 0.78, 0.72), cliff_w * 0.75);
		alb = clamp(mix(alb, alb * (0.58 + 0.96 * k_blend), 0.34), vec3(0.0), vec3(1.0));
		alb = mix(alb, vec3(0.90, 0.87, 0.80), smoothstep(0.66, 0.90, v_elev_norm) * (1.0 - cliff_w) * 0.45);
	}
	if (krea_patch_detail_enabled > 0.5) {
		det_n = texture(krea_detail_normal_tex, UV * 4.0).rgb;
		ao = mix(1.0, texture(krea_height_ao_tex, UV * 4.0).a, 0.82);
	}
	NORMAL_MAP = det_n;
	NORMAL_MAP_DEPTH = 1.45;
	vec2 s_xy = (det_n.xy - vec2(0.5)) * 2.0;
	float hill = clamp(dot(normalize(vec3(s_xy * 1.30, 1.0)), normalize(vec3(-0.55, 0.45, 0.72))), 0.62, 1.24);
	vec3 light_n = normalize(mix(normalize(v_sphere_n), normalize(v_geom_normal), 0.45));
	float sun_ndotl = clamp(dot(light_n, normalize(sun_dir)), -1.0, 1.0);
	float day_factor = smoothstep(-0.24, 0.48, sun_ndotl);
	float twilight_band = exp(-pow(sun_ndotl * 4.2, 2.0));
	vec3 twilight_tint = mix(vec3(0.60, 0.68, 0.86), vec3(1.0, 0.96, 0.89), day_factor);
	vec3 col = alb * hill * mix(1.0, ao, 0.65) * mix(0.68, 1.08, day_factor) * twilight_tint + vec3(0.92, 0.52, 0.20) * twilight_band * 0.14;
	ALBEDO = col;
	ROUGHNESS = 0.92;
	METALLIC = 0.02;
	SPECULAR = 0.04;
	EMISSION = col * mix(0.14, 0.22, day_factor);
	ALPHA = clamp(COLOR.a * patch_alpha, 0.0, 1.0);
}
"""
	_local_patch_mat = ShaderMaterial.new()
	_local_patch_mat.shader = sh
	_local_patch_mesh_inst.material_override = _local_patch_mat
	var prewarm_quad := QuadMesh.new()
	prewarm_quad.size = Vector2(0.08, 0.08)
	_local_patch_mesh_inst.mesh = prewarm_quad
	_local_patch_mesh_inst.visible = true
	_local_patch_mat.set_shader_parameter("patch_alpha", 0.01)
	add_child(_local_patch_mesh_inst)


func _update_local_terrain_patch(cam_dist: float, focus_lat: float, focus_lon: float, smooth_rate: float) -> void:
	if not is_instance_valid(_local_patch_mesh_inst):
		return

	var want_local: bool = (cam_dist < DIST_LOCAL_THRESHOLD) and (_active_tile_id != "") and _tile_cache.has(_active_tile_id)
	if not want_local:
		_local_patch_alpha = 0.0
		_local_patch_active = false
		if _patch_prewarm_ticks < 2:
			_patch_prewarm_ticks += 1
			_local_patch_mesh_inst.visible = true
			if _local_patch_mat != null:
				_local_patch_mat.set_shader_parameter("patch_alpha", 0.01)
		else:
			_local_patch_mesh_inst.visible = false
		if _earth_mat != null:
			_earth_mat.set_shader_parameter("local_patch_suppress", 0.0)
		return

	var target_alpha: float = clampf(inverse_lerp(DIST_LOCAL_THRESHOLD, DIST_LOCAL_THRESHOLD - 2.2, cam_dist), 0.0, 1.0)
	_local_patch_alpha = lerpf(_local_patch_alpha, target_alpha, clampf(smooth_rate * 1.5, 0.0, 1.0))

	var cached: Dictionary = _tile_cache[_active_tile_id]
	var tile: Dictionary = cached.get("tile", {}) as Dictionary
	var need_rebuild: bool = (_patch_built_tile_id != _active_tile_id)
	if not need_rebuild:
		var dist_shift: float = _great_circle_deg(focus_lat, focus_lon, _patch_built_center_lat, _patch_built_center_lon)
		if dist_shift >= LOCAL_PATCH_RECENTER_THRESHOLD_DEG:
			need_rebuild = true
	if need_rebuild:
		_rebuild_local_terrain_patch(tile, cached, focus_lat, focus_lon)

	var alb: Texture2D = cached.get("albedo_tex", null) as Texture2D
	if alb != null and _local_patch_mat != null:
		_local_patch_mat.set_shader_parameter("patch_albedo_tex", alb)
	if _earth_mat != null and _local_patch_mat != null:
		var sdir: Variant = _earth_mat.get_shader_parameter("sun_dir")
		if sdir is Vector3:
			_local_patch_mat.set_shader_parameter("sun_dir", sdir)
		var km_v: Variant = _earth_mat.get_shader_parameter("krea_mountain_tex")
		var kf_v: Variant = _earth_mat.get_shader_parameter("krea_forest_tex")
		if km_v is Texture2D and kf_v is Texture2D:
			_local_patch_mat.set_shader_parameter("krea_mountain_tex", km_v)
			_local_patch_mat.set_shader_parameter("krea_forest_tex", kf_v)
			_local_patch_mat.set_shader_parameter("krea_patch_enabled", 1.0)
		var kn_v: Variant = _earth_mat.get_shader_parameter("krea_detail_normal_tex")
		var kha_v: Variant = _earth_mat.get_shader_parameter("krea_height_ao_tex")
		if kn_v is Texture2D and kha_v is Texture2D:
			_local_patch_mat.set_shader_parameter("krea_detail_normal_tex", kn_v)
			_local_patch_mat.set_shader_parameter("krea_height_ao_tex", kha_v)
			_local_patch_mat.set_shader_parameter("krea_patch_detail_enabled", 1.0)

	if _local_patch_mat != null:
		_local_patch_mat.set_shader_parameter("patch_alpha", _local_patch_alpha)
	_local_patch_active = (_local_patch_mesh_inst.mesh != null)
	_local_patch_mesh_inst.visible = _local_patch_active
	if _earth_mat != null:
		_earth_mat.set_shader_parameter("local_patch_suppress", _local_patch_alpha if _local_patch_active else 0.0)


func _rebuild_local_terrain_patch(tile: Dictionary, cached: Dictionary, focus_lat: float, focus_lon: float) -> void:
	var t_lon_min: float = float(tile["lon_min"])
	var t_lat_min: float = float(tile["lat_min"])
	var t_lon_max: float = float(tile["lon_max"])
	var t_lat_max: float = float(tile["lat_max"])
	var t_lon_span: float = t_lon_max - t_lon_min
	if t_lon_span <= 0.001:
		t_lon_span += 360.0
	var t_lat_span: float = maxf(0.01, t_lat_max - t_lat_min)

	var p_lat_min: float = t_lat_min
	var p_lat_max: float = t_lat_max
	if t_lat_span > LOCAL_PATCH_HALF_SPAN_DEG * 2.0:
		var c_lat: float = clampf(focus_lat, t_lat_min + LOCAL_PATCH_HALF_SPAN_DEG, t_lat_max - LOCAL_PATCH_HALF_SPAN_DEG)
		p_lat_min = c_lat - LOCAL_PATCH_HALF_SPAN_DEG
		p_lat_max = c_lat + LOCAL_PATCH_HALF_SPAN_DEG

	var p_lon_offset_min: float = 0.0
	var p_lon_offset_max: float = t_lon_span
	if t_lon_span > LOCAL_PATCH_HALF_SPAN_DEG * 2.0:
		var rel_focus_lon: float = fposmod(focus_lon - t_lon_min + 360.0, 360.0)
		var c_off: float = clampf(rel_focus_lon, LOCAL_PATCH_HALF_SPAN_DEG, t_lon_span - LOCAL_PATCH_HALF_SPAN_DEG)
		p_lon_offset_min = c_off - LOCAL_PATCH_HALF_SPAN_DEG
		p_lon_offset_max = c_off + LOCAL_PATCH_HALF_SPAN_DEG

	var elev_img: Image = cached.get("elev_image", null) as Image
	var ew: int = elev_img.get_width() if elev_img != null else 0
	var eh: int = elev_img.get_height() if elev_img != null else 0

	var n_grid: int = LOCAL_PATCH_GRID_SIZE
	var vert_count: int = n_grid * n_grid
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	verts.resize(vert_count)
	norms.resize(vert_count)
	uvs.resize(vert_count)
	colors.resize(vert_count)

	var max_disp: float = 0.0
	var base_r: float = _earth_radius + LOCAL_PATCH_BASE_OFFSET

	for iy in range(n_grid):
		var ty: float = float(iy) / float(n_grid - 1)
		var lat_deg: float = lerpf(p_lat_max, p_lat_min, ty)
		var tile_v: float = clampf((t_lat_max - lat_deg) / t_lat_span, 0.0, 1.0)
		var edge_y: float = smoothstep(0.0, 0.18, ty) * (1.0 - smoothstep(0.82, 1.0, ty))

		for ix in range(n_grid):
			var tx: float = float(ix) / float(n_grid - 1)
			var lon_off: float = lerpf(p_lon_offset_min, p_lon_offset_max, tx)
			var lon_deg: float = _wrap_lon_180(t_lon_min + lon_off)
			var tile_u: float = clampf(lon_off / t_lon_span, 0.0, 1.0)
			var edge_x: float = smoothstep(0.0, 0.18, tx) * (1.0 - smoothstep(0.82, 1.0, tx))
			var edge_w: float = edge_x * edge_y

			var elev_val: float = _sample_elev_bilinear(elev_img, ew, eh, tile_u, tile_v)
			var disp: float = pow(clampf(elev_val, 0.0, 1.0), 0.85) * LOCAL_PATCH_ELEV_SCALE
			var land_t: float = clampf((elev_val - 0.002) / 0.036, 0.0, 1.0)
			land_t = land_t * land_t * (3.0 - 2.0 * land_t)
			var full_r: float = lerpf(_earth_radius - 0.06, _earth_radius + 0.015 + 0.095 * land_t + disp, land_t)
			var seam_r: float = _earth_radius + 0.004
			var final_r: float = lerpf(seam_r, full_r, edge_w)
			var feathered_disp: float = disp * edge_w
			if elev_val > 0.015 and feathered_disp > max_disp:
				max_disp = feathered_disp

			var unit_n: Vector3 = GeographicLocator.sphere_angles_to_vec3(lat_deg, lon_deg, 1.0)
			var idx: int = iy * n_grid + ix
			verts[idx] = unit_n * final_r
			norms[idx] = unit_n
			uvs[idx] = Vector2(tile_u, tile_v)
			colors[idx] = Color(elev_val, 1.0, 1.0, edge_w)

	# Compute smooth surface normals from displaced neighbor differences
	for iy in range(n_grid):
		var iy_u: int = maxi(0, iy - 1)
		var iy_d: int = mini(n_grid - 1, iy + 1)
		for ix in range(n_grid):
			var ix_l: int = maxi(0, ix - 1)
			var ix_r: int = mini(n_grid - 1, ix + 1)
			var p_l: Vector3 = verts[iy * n_grid + ix_l]
			var p_r: Vector3 = verts[iy * n_grid + ix_r]
			var p_u: Vector3 = verts[iy_u * n_grid + ix]
			var p_d: Vector3 = verts[iy_d * n_grid + ix]
			var tangent_e: Vector3 = p_r - p_l
			var tangent_n: Vector3 = p_u - p_d
			var sn: Vector3 = tangent_e.cross(tangent_n)
			if sn.length_squared() > 1e-8:
				var idx_n: int = iy * n_grid + ix
				if sn.dot(norms[idx_n]) < 0.0:
					sn = -sn
				norms[idx_n] = sn.normalized()

	var indices := PackedInt32Array()
	indices.resize((n_grid - 1) * (n_grid - 1) * 6)
	var k: int = 0
	for iy in range(n_grid - 1):
		for ix in range(n_grid - 1):
			var i00: int = iy * n_grid + ix
			var i10: int = i00 + 1
			var i01: int = i00 + n_grid
			var i11: int = i01 + 1
			# Clockwise front-face winding for Godot ArrayMesh
			indices[k] = i00
			indices[k + 1] = i10
			indices[k + 2] = i11
			indices[k + 3] = i00
			indices[k + 4] = i11
			indices[k + 5] = i01
			k += 6

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_local_patch_mesh_inst.mesh = mesh

	_local_patch_max_disp = max_disp
	_patch_built_tile_id = str(tile.get("tile_id", ""))
	_patch_built_center_lat = (p_lat_min + p_lat_max) * 0.5
	_patch_built_center_lon = _wrap_lon_180(t_lon_min + (p_lon_offset_min + p_lon_offset_max) * 0.5)


static func _sample_elev_bilinear(elev_img: Image, ew: int, eh: int, u: float, v: float) -> float:
	if elev_img == null or ew <= 0 or eh <= 0:
		return 0.0
	var fx: float = clampf(u, 0.0, 1.0) * float(ew - 1)
	var fy: float = clampf(v, 0.0, 1.0) * float(eh - 1)
	var x0: int = clampi(int(floor(fx)), 0, ew - 1)
	var y0: int = clampi(int(floor(fy)), 0, eh - 1)
	var x1: int = mini(ew - 1, x0 + 1)
	var y1: int = mini(eh - 1, y0 + 1)
	var tx: float = fx - float(x0)
	var ty: float = fy - float(y0)
	var e00: float = elev_img.get_pixel(x0, y0).r
	var e10: float = elev_img.get_pixel(x1, y0).r
	var e01: float = elev_img.get_pixel(x0, y1).r
	var e11: float = elev_img.get_pixel(x1, y1).r
	return lerpf(lerpf(e00, e10, tx), lerpf(e01, e11, tx), ty)


static func _wrap_lon_180(lon_deg: float) -> float:
	return fposmod(lon_deg + 180.0, 360.0) - 180.0


static func _great_circle_deg(lat_a: float, lon_a: float, lat_b: float, lon_b: float) -> float:
	return rad_to_deg(GeographicLocator.great_circle_distance_rad(Vector2(lat_a, lon_a), Vector2(lat_b, lon_b)))
