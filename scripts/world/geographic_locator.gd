class_name GeographicLocator
extends RefCounted
## Pure spherical geographic math and extensible region coordinate registry
## for LIALO's 3D Global World Globe (Y-up sphere, Prime Meridian at +Z),
## with bijective Europe-expanding stylized cartographic projection.

const WARP_LON_C: float = 14.0
const WARP_LAT_N: int = 721
const WARP_LAT_STEP: float = 0.25
const WARP_LON_N: int = 721
const WARP_LON_STEP: float = 0.5

static var _warp_tables_ready: bool = false
static var _w_lat_table: PackedFloat64Array = PackedFloat64Array()
static var _f_lon_table: PackedFloat64Array = PackedFloat64Array()

static var REGION_GEO_SPECS: Dictionary = {
	"pravek_ua": {
		"id": "pravek_ua",
		"act": "1",
		"order": 0,
		"playable": true,
		"year": "c. 15,000 BCE",
		"lat": 51.8,
		"lon": 33.1,
		"title_en": "Prehistory • Ukraine",
		"title_cs": "Pravěk • Ukrajina",
		"sub_en": "Mammoth Steppe • Mezin",
		"sub_cs": "Mamutí step • Mezin",
		"accent": Color(0.68, 0.84, 0.96),
		"medallion_path": "",
		"tex_path": "",
	},
	"antika": {
		"id": "antika",
		"act": "2",
		"order": 1,
		"playable": true,
		"year": "c. 1250 BCE",
		"lat": 26.8,
		"lon": 30.8,
		"title_en": "Ancient Egypt",
		"title_cs": "Starověký Egypt",
		"sub_en": "Nile Sanctums • Alexandria",
		"sub_cs": "Nilské svatyně • Alexandrie",
		"accent": Color(0.96, 0.76, 0.28),
		"medallion_path": "res://assets/maps/era_medallion_antika.png",
		"tex_path": "res://assets/maps/region_antika.png",
	},
	"rim": {
		"id": "rim",
		"act": "3",
		"order": 2,
		"playable": true,
		"year": "c. 44 BCE",
		"lat": 41.9,
		"lon": 12.5,
		"title_en": "Imperial Rome",
		"title_cs": "Antický Řím",
		"sub_en": "Bosporus • Londinium • Roma",
		"sub_cs": "Bospor • Londinium • Řím",
		"accent": Color(0.88, 0.34, 0.28),
		"medallion_path": "res://assets/maps/era_medallion_rim.png",
		"tex_path": "res://assets/maps/region_rim.png",
	},
	"vikings": {
		"id": "vikings",
		"act": "4",
		"order": 3,
		"playable": true,
		"year": "c. 900 CE",
		"lat": 60.4,
		"lon": 5.3,
		"title_en": "Vikings • North Sea",
		"title_cs": "Vikingové • Severní moře",
		"sub_en": "Western Fjords • Longship Lanes",
		"sub_cs": "Norské fjordy • Severní moře",
		"accent": Color(0.54, 0.78, 0.92),
		"medallion_path": "res://assets/maps/era_medallion_vikings.png",
		"tex_path": "",
	},
	"stredovek": {
		"id": "stredovek",
		"act": "5",
		"order": 4,
		"playable": true,
		"year": "1271–1357 CE",
		"lat": 50.1,
		"lon": 14.4,
		"title_en": "Medieval • Marco Polo & Bohemia",
		"title_cs": "Středověk • Marco Polo & Čechy",
		"sub_en": "Silk Road • Prester John • Prague",
		"sub_cs": "Hedvábná stezka • Kněz Jan • Praha",
		"accent": Color(0.92, 0.72, 0.30),
		"medallion_path": "res://assets/maps/era_medallion_stredovek.png",
		"tex_path": "res://assets/maps/region_stredovek.png",
	},
	"inca": {
		"id": "inca",
		"act": "6",
		"order": 5,
		"playable": false,
		"year": "c. 1460 CE",
		"lat": -13.16,
		"lon": -72.54,
		"title_en": "Inca Empire • Andes",
		"title_cs": "Incká říše • Andy",
		"sub_en": "Sacred Valley • Machu Picchu",
		"sub_cs": "Posvátné údolí • Machu Picchu",
		"accent": Color(0.94, 0.78, 0.26),
		"medallion_path": "",
		"tex_path": "",
	},
	"objavy": {
		"id": "objavy",
		"act": "7",
		"order": 6,
		"playable": true,
		"year": "1492–1720 CE",
		"lat": 18.5,
		"lon": -72.3,
		"title_en": "Caribbean • Columbus & Piracy",
		"title_cs": "Karibik • Kolumbus & Pirátství",
		"sub_en": "San Salvador • Tortuga • Port Royal",
		"sub_cs": "San Salvador • Tortuga • Port Royal",
		"accent": Color(0.32, 0.74, 0.82),
		"medallion_path": "res://assets/maps/era_medallion_objavy.png",
		"tex_path": "res://assets/maps/region_objavy.png",
	},
	"samurai": {
		"id": "samurai",
		"act": "8",
		"order": 7,
		"playable": false,
		"year": "c. 1600 CE",
		"lat": 35.0,
		"lon": 135.8,
		"title_en": "Samurai • Feudal Japan",
		"title_cs": "Samurajové • Feudální Japonsko",
		"sub_en": "Kyoto • Mountain Shrines",
		"sub_cs": "Kjóto • Horské svatyně",
		"accent": Color(0.90, 0.42, 0.48),
		"medallion_path": "",
		"tex_path": "",
	},
	"pacific": {
		"id": "pacific",
		"act": "9",
		"order": 8,
		"playable": false,
		"year": "c. 1770 CE",
		"lat": -38.1,
		"lon": 176.2,
		"title_en": "Maori & Pacific • Aotearoa",
		"title_cs": "Maorové & Pacifik • Aotearoa",
		"sub_en": "Polynesia • Starlight Wayfinding",
		"sub_cs": "Polynésie • Hvězdná navigace",
		"accent": Color(0.36, 0.82, 0.72),
		"medallion_path": "",
		"tex_path": "",
	},
	"england_industrial": {
		"id": "england_industrial",
		"act": "10",
		"order": 9,
		"playable": false,
		"year": "c. 1850 CE",
		"lat": 51.5,
		"lon": -0.1,
		"title_en": "Industrial Revolution • England",
		"title_cs": "Průmyslová revoluce • Anglie",
		"sub_en": "London • Steam & Chronometers",
		"sub_cs": "Londýn • Pára a chronometry",
		"accent": Color(0.78, 0.64, 0.44),
		"medallion_path": "",
		"tex_path": "",
	},
	"prohibicia": {
		"id": "prohibicia",
		"act": "11",
		"order": 10,
		"playable": true,
		"year": "1929 CE",
		"lat": 41.9,
		"lon": -87.6,
		"title_en": "Chicago • Prohibition",
		"title_cs": "Chicago • Prohibice",
		"sub_en": "Brooklyn • Chicago • Palm Island",
		"sub_cs": "Brooklyn • Chicago • Palm Island",
		"accent": Color(0.76, 0.56, 0.86),
		"medallion_path": "res://assets/maps/era_medallion_prohibicia.png",
		"tex_path": "res://assets/maps/region_prohibicia.png",
	},
	"japan_1945": {
		"id": "japan_1945",
		"act": "12",
		"order": 11,
		"playable": false,
		"year": "Summer 1945",
		"lat": 34.4,
		"lon": 132.5,
		"title_en": "World War II • Japan",
		"title_cs": "2. světová válka • Japonsko",
		"sub_en": "Seto Inland Sea • Summer 1945",
		"sub_cs": "Vnitřní moře • Léto 1945",
		"accent": Color(0.78, 0.46, 0.42),
		"medallion_path": "",
		"tex_path": "",
	},
	"usa_2027": {
		"id": "usa_2027",
		"act": "13",
		"order": 12,
		"playable": false,
		"year": "2027 CE",
		"lat": 37.4,
		"lon": -122.1,
		"title_en": "Observatory-Temple • Time Machine",
		"title_cs": "Observatoř-chrám • Stroj času",
		"sub_en": "Chapter 1 Finale • Epicenter",
		"sub_cs": "Finále Kapitoly 1 • Epicentrum",
		"accent": Color(0.46, 0.86, 0.98),
		"medallion_path": "",
		"tex_path": "",
	},
}

## Future World-Map Expansion Destinations (P8-19, P8-20).
## Kept separate from REGION_GEO_SPECS so Chapter 1's 13-era ordering and
## active CampaignRouteNetwork progression remain completely untouched.
static var EXPANSION_GEO_SPECS: Dictionary = {
	"siberia": {
		"id": "siberia",
		"act": "—",
		"order": 100,
		"playable": false,
		"visible_by_default": true,
		"status": "coming_soon",
		"year": "Coming Soon",
		"lat": 62.0,
		"lon": 105.0,
		"title_en": "Siberia",
		"title_cs": "Sibiř",
		"sub_en": "Boreal Taiga • Coming Soon",
		"sub_cs": "Tajga • Připravuje se",
		"accent": Color(0.66, 0.78, 0.88),
		"medallion_path": "",
		"tex_path": "",
	},
	"agartha_secret": {
		"id": "agartha_secret",
		"act": "?",
		"order": 101,
		"playable": false,
		"visible_by_default": false,
		"secret_flag": "secret_agartha_revealed",
		"status": "secret",
		"year": "???",
		"lat": -82.0,
		"lon": 0.0,
		"title_en": "Agartha",
		"title_cs": "Agartha",
		"sub_en": "Hidden Polar Sanctuary",
		"sub_cs": "Skrytá polární svatyně",
		"accent": Color(0.70, 0.86, 0.90),
		"medallion_path": "",
		"tex_path": "",
	},
}

## Off-globe Celestial Destinations (P8-21).
static var CELESTIAL_DESTINATION_SPECS: Dictionary = {
	"moon": {
		"id": "moon",
		"celestial": true,
		"playable": false,
		"status": "locked",
		"title_en": "The Moon",
		"title_cs": "Měsíc",
		"sub_en": "Locked",
		"sub_cs": "Zamčeno",
		"accent": Color(0.78, 0.80, 0.83),
	},
}


static func _ensure_warp_tables() -> void:
	if _warp_tables_ready:
		return
	_w_lat_table.resize(WARP_LAT_N)
	var rho_lat := PackedFloat64Array()
	rho_lat.resize(WARP_LAT_N)
	for i in range(WARP_LAT_N):
		var y: float = -90.0 + float(i) * WARP_LAT_STEP
		var a: float = (y - 48.0) / 15.0
		var b: float = (y - 2.0) / 22.0
		rho_lat[i] = 1.0 + 0.95 * exp(-a * a) - 0.44 * exp(-b * b)
	var cum_lat := PackedFloat64Array()
	cum_lat.resize(WARP_LAT_N)
	cum_lat[0] = 0.0
	for i in range(1, WARP_LAT_N):
		cum_lat[i] = cum_lat[i - 1] + 0.5 * (rho_lat[i - 1] + rho_lat[i]) * WARP_LAT_STEP
	var total_lat: float = cum_lat[WARP_LAT_N - 1]
	for i in range(WARP_LAT_N):
		_w_lat_table[i] = -90.0 + 180.0 * (cum_lat[i] / total_lat)
	_w_lat_table[0] = -90.0
	_w_lat_table[WARP_LAT_N - 1] = 90.0

	_f_lon_table.resize(WARP_LON_N)
	var rho_lon := PackedFloat64Array()
	rho_lon.resize(WARP_LON_N)
	for i in range(WARP_LON_N):
		var dx: float = -180.0 + float(i) * WARP_LON_STEP
		var a: float = dx / 26.0
		var b: float = (absf(dx) - 105.0) / 45.0
		rho_lon[i] = 1.0 + 0.88 * exp(-a * a) - 0.25 * exp(-b * b)
	var cum_lon := PackedFloat64Array()
	cum_lon.resize(WARP_LON_N)
	cum_lon[0] = 0.0
	for i in range(1, WARP_LON_N):
		cum_lon[i] = cum_lon[i - 1] + 0.5 * (rho_lon[i - 1] + rho_lon[i]) * WARP_LON_STEP
	var total_lon: float = cum_lon[WARP_LON_N - 1]
	for i in range(WARP_LON_N):
		_f_lon_table[i] = -180.0 + 360.0 * (cum_lon[i] / total_lon)
	_f_lon_table[0] = -180.0
	_f_lon_table[360] = 0.0
	_f_lon_table[WARP_LON_N - 1] = 180.0
	_warp_tables_ready = true


static func _wrap_180(deg: float) -> float:
	return fposmod(deg + 180.0, 360.0) - 180.0


static func _warp_lat(geo_lat: float) -> float:
	_ensure_warp_tables()
	var c_lat: float = clampf(geo_lat, -90.0, 90.0)
	var pos: float = (c_lat + 90.0) / WARP_LAT_STEP
	var i0: int = clampi(int(floor(pos)), 0, WARP_LAT_N - 2)
	var t: float = pos - float(i0)
	var v0: float = _w_lat_table[i0]
	return v0 + (_w_lat_table[i0 + 1] - v0) * t


static func _unwarp_lat(w_lat: float) -> float:
	_ensure_warp_tables()
	var c_w: float = clampf(w_lat, -90.0, 90.0)
	var lo: int = 0
	var hi: int = WARP_LAT_N - 1
	while lo + 1 < hi:
		var mid: int = (lo + hi) >> 1
		if _w_lat_table[mid] <= c_w:
			lo = mid
		else:
			hi = mid
	var v0: float = _w_lat_table[lo]
	var denom: float = _w_lat_table[lo + 1] - v0
	var t: float = (c_w - v0) / denom if denom > 1e-12 else 0.0
	return -90.0 + (float(lo) + t) * WARP_LAT_STEP


static func _eval_f_lon(dlon: float) -> float:
	_ensure_warp_tables()
	var c_d: float = clampf(dlon, -180.0, 180.0)
	var pos: float = (c_d + 180.0) / WARP_LON_STEP
	var i0: int = clampi(int(floor(pos)), 0, WARP_LON_N - 2)
	var t: float = pos - float(i0)
	var v0: float = _f_lon_table[i0]
	return v0 + (_f_lon_table[i0 + 1] - v0) * t


## Warps real geographic (geo_lat, geo_lon) to stylized sphere-angle Vector2(w_lat, w_lon).
static func stylize_lat_lon(geo_lat: float, geo_lon: float) -> Vector2:
	var c_lat: float = clampf(geo_lat, -90.0, 90.0)
	var w_lat: float = _warp_lat(c_lat)
	var dlon: float = _wrap_180(geo_lon - WARP_LON_C)
	var eu_arg: float = (c_lat - 48.0) / 30.0
	var eu_w: float = exp(-eu_arg * eu_arg)
	var blend: float = 0.18 + 0.82 * eu_w
	var w_dlon: float = dlon + (_eval_f_lon(dlon) - dlon) * blend
	var w_lon: float = _wrap_180(WARP_LON_C + w_dlon)
	return Vector2(w_lat, w_lon)


## Inverts stylized sphere-angle (w_lat, w_lon) back to real geographic Vector2(geo_lat, geo_lon).
static func unstylize_lat_lon(w_lat: float, w_lon: float) -> Vector2:
	var geo_lat: float = _unwarp_lat(w_lat)
	var eu_arg: float = (geo_lat - 48.0) / 30.0
	var eu_w: float = exp(-eu_arg * eu_arg)
	var blend: float = 0.18 + 0.82 * eu_w
	var target: float = _wrap_180(w_lon - WARP_LON_C)
	var lo: float = -180.0
	var hi: float = 180.0
	for _i in range(22):
		var mid: float = 0.5 * (lo + hi)
		var val: float = mid + (_eval_f_lon(mid) - mid) * blend
		if val < target:
			lo = mid
		else:
			hi = mid
	var dlon: float = 0.5 * (lo + hi)
	var geo_lon: float = _wrap_180(WARP_LON_C + dlon)
	return Vector2(geo_lat, geo_lon)


## Converts sphere-angle coordinates (w_lat, w_lon) in degrees directly to a 3D point on a Y-up sphere.
## North Pole = +Y, Prime Meridian (0 deg) = +Z, East (+90 deg) = +X.
static func sphere_angles_to_vec3(w_lat: float, w_lon: float, radius: float = 1.0) -> Vector3:
	if not is_finite(w_lat) or not is_finite(w_lon) or not is_finite(radius):
		return Vector3(0.0, 0.0, 1.0)
	var lat_rad := deg_to_rad(clampf(w_lat, -90.0, 90.0))
	var lon_rad := deg_to_rad(w_lon)
	var cos_lat := cos(lat_rad)
	var res := Vector3(
		cos_lat * sin(lon_rad),
		sin(lat_rad),
		cos_lat * cos(lon_rad)
	) * radius
	if not res.is_finite():
		return Vector3(0.0, 0.0, radius)
	return res


## Converts real geographic latitude/longitude (degrees) to a 3D point on the stylized Y-up sphere.
static func lat_lon_to_vec3(lat_deg: float, lon_deg: float, radius: float = 1.0) -> Vector3:
	if not is_finite(lat_deg) or not is_finite(lon_deg) or not is_finite(radius):
		return Vector3(0.0, 0.0, 1.0)
	var w := stylize_lat_lon(lat_deg, lon_deg)
	return sphere_angles_to_vec3(w.x, w.y, radius)


## Converts a 3D position on or near the stylized Y-up sphere back to real geographic Vector2(lat_deg, lon_deg).
static func vec3_to_lat_lon(v: Vector3) -> Vector2:
	if not v.is_finite() or v.length_squared() <= 1e-10:
		return Vector2.ZERO
	var n := v.normalized()
	if not n.is_finite():
		return Vector2.ZERO
	var w_lat := rad_to_deg(asin(clampf(n.y, -1.0, 1.0)))
	var w_lon := rad_to_deg(atan2(n.x, n.z))
	return unstylize_lat_lon(w_lat, w_lon)


## Returns an orthonormal tangent Basis at a surface normal (Y = outward normal, X = East, Z = South).
## Polar-safe: guards zero-length, non-finite normals and collinear UP poles (|lat| -> 90).
static func get_tangent_basis(normal: Vector3) -> Basis:
	var up_n := Vector3.UP
	if normal.is_finite() and normal.length_squared() > 1e-10:
		up_n = normal.normalized()
	if not up_n.is_finite() or up_n.length_squared() <= 1e-10:
		up_n = Vector3.UP
	var ref_up := Vector3.UP
	if absf(up_n.dot(ref_up)) > 0.99:
		ref_up = Vector3.FORWARD
	var east_raw := ref_up.cross(up_n)
	if not east_raw.is_finite() or east_raw.length_squared() <= 1e-10:
		ref_up = Vector3.RIGHT
		east_raw = ref_up.cross(up_n)
	var east := east_raw.normalized()
	var south_raw := east.cross(up_n)
	var south := south_raw.normalized() if (south_raw.is_finite() and south_raw.length_squared() > 1e-10) else Vector3.FORWARD
	return Basis(east, up_n, south).orthonormalized()


## Great-circle angular distance in radians between two Vector2(lat_deg, lon_deg) points.
static func great_circle_distance_rad(a_lat_lon: Vector2, b_lat_lon: Vector2) -> float:
	var va := sphere_angles_to_vec3(a_lat_lon.x, a_lat_lon.y, 1.0)
	var vb := sphere_angles_to_vec3(b_lat_lon.x, b_lat_lon.y, 1.0)
	return acos(clampf(va.dot(vb), -1.0, 1.0))


## Spherical linear interpolation along the surface of a sphere of given radius.
static func slerp_surface(a: Vector3, b: Vector3, t: float, radius: float = 1.0) -> Vector3:
	var na := a.normalized()
	var nb := b.normalized()
	if na.length_squared() <= 1e-10:
		return nb * radius
	if nb.length_squared() <= 1e-10:
		return na * radius
	var dot_val := clampf(na.dot(nb), -1.0, 1.0)
	var omega := acos(dot_val)
	if omega < 1e-5:
		return na.lerp(nb, clampf(t, 0.0, 1.0)).normalized() * radius
	if PI - omega < 1e-4:
		var ortho := get_tangent_basis(na).x
		var q := Quaternion(ortho, omega * clampf(t, 0.0, 1.0))
		return (q * na).normalized() * radius
	var sin_omega := sin(omega)
	var ct := clampf(t, 0.0, 1.0)
	var w0 := sin((1.0 - ct) * omega) / sin_omega
	var w1 := sin(ct * omega) / sin_omega
	return (na * w0 + nb * w1).normalized() * radius


## Registers or updates a region specification dynamically.
static func register_region(era_id: String, spec: Dictionary) -> void:
	var copy := spec.duplicate(true)
	copy["id"] = era_id
	if not copy.has("order"):
		copy["order"] = REGION_GEO_SPECS.size()
	REGION_GEO_SPECS[era_id] = copy


## Returns the region dictionary for era_id across Chapter 1, expansion, and celestial registries.
static func get_region_spec(era_id: String) -> Dictionary:
	if REGION_GEO_SPECS.has(era_id):
		return REGION_GEO_SPECS.get(era_id, {})
	if EXPANSION_GEO_SPECS.has(era_id):
		return EXPANSION_GEO_SPECS.get(era_id, {})
	if CELESTIAL_DESTINATION_SPECS.has(era_id):
		return CELESTIAL_DESTINATION_SPECS.get(era_id, {})
	return {}


## Returns true if era_id belongs to the future expansion registry (P8-19 / P8-20).
static func is_expansion_region(era_id: String) -> bool:
	return EXPANSION_GEO_SPECS.has(era_id)


## Returns whether an expansion/region pin is visible by default on a fresh save.
static func is_region_visible_by_default(era_id: String) -> bool:
	var sp := get_region_spec(era_id)
	if sp.is_empty():
		return false
	return bool(sp.get("visible_by_default", true))


## Returns all registered Chapter 1 region IDs sorted by chronological order.
static func get_all_region_ids() -> Array[String]:
	var items: Array[Dictionary] = []
	for k in REGION_GEO_SPECS.keys():
		var d: Dictionary = REGION_GEO_SPECS[k]
		items.append(d)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("order", 999)) < int(b.get("order", 999))
	)
	var out: Array[String] = []
	for d in items:
		out.append(str(d.get("id", "")))
	return out


## Returns all registered expansion region IDs sorted by order (P8-19, P8-20).
static func get_expansion_region_ids() -> Array[String]:
	var items: Array[Dictionary] = []
	for k in EXPANSION_GEO_SPECS.keys():
		var d: Dictionary = EXPANSION_GEO_SPECS[k]
		items.append(d)
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("order", 999)) < int(b.get("order", 999))
	)
	var out: Array[String] = []
	for d in items:
		out.append(str(d.get("id", "")))
	return out


## Returns all globe surface pin IDs: Chapter 1 regions followed by expansion destinations.
static func get_globe_pin_region_ids() -> Array[String]:
	var out: Array[String] = get_all_region_ids()
	for eid in get_expansion_region_ids():
		out.append(eid)
	return out


## Returns all registered celestial destination IDs (P8-21).
static func get_all_celestial_ids() -> Array[String]:
	var out: Array[String] = []
	for k in CELESTIAL_DESTINATION_SPECS.keys():
		out.append(str(k))
	return out


## Returns the celestial destination metadata dictionary (or empty Dictionary if unknown).
static func get_celestial_destination_spec(dest_id: String) -> Dictionary:
	return CELESTIAL_DESTINATION_SPECS.get(dest_id, {})


## Convenience: returns the 3D surface position for a registered region ID.
static func get_region_vec3(era_id: String, radius: float = 1.0) -> Vector3:
	var sp := get_region_spec(era_id)
	if sp.is_empty():
		return Vector3(0.0, 0.0, radius)
	return lat_lon_to_vec3(float(sp.get("lat", 0.0)), float(sp.get("lon", 0.0)), radius)
