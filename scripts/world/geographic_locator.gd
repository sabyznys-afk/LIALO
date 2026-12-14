class_name GeographicLocator
extends RefCounted
## Pure spherical geographic math and extensible region coordinate registry
## for LIALO's 3D Global World Globe (Y-up sphere, Prime Meridian at +Z).

static var REGION_GEO_SPECS: Dictionary = {
	"antika": {
		"id": "antika",
		"act": "I",
		"order": 0,
		"year": "c. 1250 BCE",
		"lat": 26.8,
		"lon": 30.8,
		"title_en": "Ancient Egypt & Greece",
		"title_cs": "Starověký Egypt a Řecko",
		"sub_en": "Nile Sanctums • Alexandria",
		"sub_cs": "Nilské svatyně • Alexandrie",
		"accent": Color(0.96, 0.76, 0.28),
		"medallion_path": "res://assets/maps/era_medallion_antika.png",
		"tex_path": "res://assets/maps/region_antika.png",
	},
	"rim": {
		"id": "rim",
		"act": "II",
		"order": 1,
		"year": "c. 44 BCE",
		"lat": 41.9,
		"lon": 12.5,
		"title_en": "Imperial Rome",
		"title_cs": "Římská říše",
		"sub_en": "Bosporus • Londinium • Roma",
		"sub_cs": "Bospor • Londinium • Řím",
		"accent": Color(0.88, 0.34, 0.28),
		"medallion_path": "res://assets/maps/era_medallion_rim.png",
		"tex_path": "res://assets/maps/region_rim.png",
	},
	"stredovek": {
		"id": "stredovek",
		"act": "III",
		"order": 2,
		"year": "c. 1357 CE",
		"lat": 50.1,
		"lon": 14.4,
		"title_en": "Medieval Bohemia & Europe",
		"title_cs": "Středověká Evropa a Čechy",
		"sub_en": "Paris • Venice • Kutná Hora • Prague",
		"sub_cs": "Paříž • Benátky • Kutná Hora • Praha",
		"accent": Color(0.92, 0.72, 0.30),
		"medallion_path": "res://assets/maps/era_medallion_stredovek.png",
		"tex_path": "res://assets/maps/region_stredovek.png",
	},
	"objavy": {
		"id": "objavy",
		"act": "IV",
		"order": 3,
		"year": "c. 1718 CE",
		"lat": 18.5,
		"lon": -72.3,
		"title_en": "Age of Piracy & Caribbean",
		"title_cs": "Věk pirátů a Karibiku",
		"sub_en": "Nassau • Tortuga • Port Royal",
		"sub_cs": "Nassau • Tortuga • Port Royal",
		"accent": Color(0.32, 0.74, 0.82),
		"medallion_path": "res://assets/maps/era_medallion_objavy.png",
		"tex_path": "res://assets/maps/region_objavy.png",
	},
	"prohibicia": {
		"id": "prohibicia",
		"act": "V",
		"order": 4,
		"year": "c. 1929 CE",
		"lat": 41.9,
		"lon": -87.6,
		"title_en": "1920s Prohibition America",
		"title_cs": "Prohibice USA (1929)",
		"sub_en": "Brooklyn • Chicago • Alcatraz • Palm Island",
		"sub_cs": "Brooklyn • Chicago • Alcatraz • Palm Island",
		"accent": Color(0.76, 0.56, 0.86),
		"medallion_path": "res://assets/maps/era_medallion_prohibicia.png",
		"tex_path": "res://assets/maps/region_prohibicia.png",
	},
}


## Converts geographic latitude/longitude (degrees) to a 3D point on a Y-up sphere.
## North Pole = +Y, Prime Meridian (0 deg) = +Z, East (+90 deg) = +X.
static func lat_lon_to_vec3(lat_deg: float, lon_deg: float, radius: float = 1.0) -> Vector3:
	var lat_rad := deg_to_rad(clampf(lat_deg, -90.0, 90.0))
	var lon_rad := deg_to_rad(lon_deg)
	var cos_lat := cos(lat_rad)
	return Vector3(
		cos_lat * sin(lon_rad),
		sin(lat_rad),
		cos_lat * cos(lon_rad)
	) * radius


## Converts a 3D position on or near a Y-up sphere back to Vector2(lat_deg, lon_deg).
static func vec3_to_lat_lon(v: Vector3) -> Vector2:
	if v.length_squared() <= 1e-10:
		return Vector2.ZERO
	var n := v.normalized()
	var lat_deg := rad_to_deg(asin(clampf(n.y, -1.0, 1.0)))
	var lon_deg := rad_to_deg(atan2(n.x, n.z))
	return Vector2(lat_deg, lon_deg)


## Returns an orthonormal tangent Basis at a surface normal (Y = outward normal, X = East, Z = South).
static func get_tangent_basis(normal: Vector3) -> Basis:
	var up_n := normal.normalized()
	if up_n.length_squared() <= 1e-10:
		up_n = Vector3.UP
	var ref_up := Vector3.UP
	if absf(up_n.dot(ref_up)) > 0.995:
		ref_up = Vector3.FORWARD
	var east := ref_up.cross(up_n).normalized()
	var south := east.cross(up_n).normalized()
	return Basis(east, up_n, south).orthonormalized()


## Great-circle angular distance in radians between two Vector2(lat_deg, lon_deg) points.
static func great_circle_distance_rad(a_lat_lon: Vector2, b_lat_lon: Vector2) -> float:
	var va := lat_lon_to_vec3(a_lat_lon.x, a_lat_lon.y, 1.0)
	var vb := lat_lon_to_vec3(b_lat_lon.x, b_lat_lon.y, 1.0)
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


## Returns the region dictionary for era_id (or empty Dictionary if unknown).
static func get_region_spec(era_id: String) -> Dictionary:
	return REGION_GEO_SPECS.get(era_id, {})


## Returns all registered region IDs sorted by chronological order.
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


## Convenience: returns the 3D surface position for a registered region ID.
static func get_region_vec3(era_id: String, radius: float = 1.0) -> Vector3:
	var sp := get_region_spec(era_id)
	if sp.is_empty():
		return Vector3(0.0, 0.0, radius)
	return lat_lon_to_vec3(float(sp.get("lat", 0.0)), float(sp.get("lon", 0.0)), radius)
