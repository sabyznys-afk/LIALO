class_name CampaignRouteNetwork
extends RefCounted
## Data-Driven Historical Campaign Route Network & Progression Evaluator.
## Connects LIALO's 5 campaign eras via geographically coherent land and maritime
## waypoints interpolated with great-circle slerp_surface math, deriving destination
## and route states directly from saved SaveStore/LialoCatalog progression.

const GeographicLocator := preload("res://scripts/world/geographic_locator.gd")
const LialoCatalog := preload("res://scripts/lialo_catalog.gd")
const CampaignEncounterAtlas := preload("res://scripts/campaign/campaign_encounter_atlas.gd")

enum DestState {
	LOCKED,
	AVAILABLE,
	SELECTED,
	VISITED,
	COMPLETED,
}

enum RouteState {
	LOCKED,
	NEWLY_UNLOCKED,
	UNLOCKED,
	COMPLETED,
}

## Geographically accurate overland / sea-lane waypoints [lat_deg, lon_deg]
const ROUTE_SPECS: Array[Dictionary] = [
	{
		"id": "antika_to_rim",
		"from": "antika",
		"to": "rim",
		"mode": "maritime",
		"waypoints": [
			Vector2(26.8, 29.6),   # Nile Western Oasis / Approach
			Vector2(31.2, 29.5),   # Alexandria West Harbor (clear of Giza plateau)
			Vector2(35.1, 23.4),   # Cretan Sea
			Vector2(37.6, 17.5),   # Ionian Sea
			Vector2(38.2, 15.6),   # Strait of Messina
			Vector2(41.9, 12.5),   # Roma
		],
	},
	{
		"id": "rim_to_stredovek",
		"from": "rim",
		"to": "stredovek",
		"mode": "overland",
		"waypoints": [
			Vector2(41.9, 12.5),   # Roma
			Vector2(45.1, 11.4),   # Po Valley
			Vector2(47.0, 11.5),   # Brenner Alpine Pass
			Vector2(48.6, 13.4),   # Danube Corridor
			Vector2(50.1, 14.4),   # Prague (Bohemia)
		],
	},
	{
		"id": "stredovek_to_objavy",
		"from": "stredovek",
		"to": "objavy",
		"mode": "maritime",
		"waypoints": [
			Vector2(50.1, 14.4),   # Prague
			Vector2(48.8, 2.3),    # Paris
			Vector2(38.7, -9.2),   # Lisbon Atlantic Departure
			Vector2(27.8, -24.0),  # Canary Current
			Vector2(22.0, -48.5),  # Mid-Atlantic Trade Winds
			Vector2(18.5, -72.3),  # Hispaniola / Caribbean
		],
	},
	{
		"id": "objavy_to_prohibicia",
		"from": "objavy",
		"to": "prohibicia",
		"mode": "maritime_river",
		"waypoints": [
			Vector2(18.5, -72.3),  # Hispaniola
			Vector2(20.4, -74.6),  # Windward Passage
			Vector2(23.8, -81.4),  # Straits of Florida
			Vector2(29.8, -89.9),  # Mississippi Delta / Gulf
			Vector2(36.2, -89.5),  # Mississippi Valley
			Vector2(41.9, -87.6),  # Chicago
		],
	},
]


static func get_route_specs() -> Array[Dictionary]:
	return ROUTE_SPECS


static func get_route_spec(route_id: String) -> Dictionary:
	for sp in ROUTE_SPECS:
		if String(sp.get("id", "")) == route_id:
			return sp
	return {}


## Samples surface-hugging 3D points along a geographic route up to progress max_t in [0, 1].
static func sample_route_points(
	route_id: String,
	max_t: float = 1.0,
	base_radius: float = 2.238,
	arc_lift: float = 0.036,
	total_samples: int = 44,
) -> PackedVector3Array:
	var sp := get_route_spec(route_id)
	var out := PackedVector3Array()
	if sp.is_empty():
		return out
	var wps: Array = sp.get("waypoints", [])
	if wps.size() < 2:
		return out

	# Compute cumulative angular length per leg so progress velocity stays geographically uniform
	var leg_vecs: Array[Vector3] = []
	for wp in wps:
		var ll := wp as Vector2
		leg_vecs.append(GeographicLocator.lat_lon_to_vec3(ll.x, ll.y, 1.0))

	var leg_lens: Array[float] = []
	var total_len := 0.0
	for i in range(leg_vecs.size() - 1):
		var ang := acos(clampf(leg_vecs[i].dot(leg_vecs[i + 1]), -1.0, 1.0))
		var seg_l := maxf(0.005, ang)
		leg_lens.append(seg_l)
		total_len += seg_l

	var ct := clampf(max_t, 0.0, 1.0)
	if ct <= 0.001:
		return out

	var steps := maxi(2, int(ceil(float(total_samples) * ct)))
	for s_i in range(steps + 1):
		var u := (float(s_i) / float(steps)) * ct
		var target_d := u * total_len
		var acc := 0.0
		var seg_idx := 0
		var local_t := 0.0
		for i in range(leg_lens.size()):
			var ll_len := leg_lens[i]
			if target_d <= acc + ll_len or i == leg_lens.size() - 1:
				seg_idx = i
				local_t = clampf((target_d - acc) / maxf(1e-5, ll_len), 0.0, 1.0)
				break
			acc += ll_len
		var lift := sin(u * PI) * arc_lift
		var p1 := leg_vecs[seg_idx]
		var p2 := leg_vecs[seg_idx + 1]
		var p0 := leg_vecs[maxi(0, seg_idx - 1)]
		var p3 := leg_vecs[mini(leg_vecs.size() - 1, seg_idx + 2)]
		if seg_idx == 0 and leg_vecs.size() >= 2:
			p0 = (p1 * 2.0 - p2).normalized()
		if seg_idx + 1 >= leg_vecs.size() - 1 and leg_vecs.size() >= 2:
			p3 = (p2 * 2.0 - p1).normalized()
		var t2 := local_t * local_t
		var t3 := t2 * local_t
		var cr := 0.5 * (
			(2.0 * p1)
			+ (-p0 + p2) * local_t
			+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
			+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
		)
		var pt := cr.normalized() * (base_radius + lift)
		out.append(pt)
	return out


## Evaluates destination & route states directly from saved player progression.
static func evaluate_network(prof: Dictionary, selected_era_id: String = "") -> Dictionary:
	var era_ids := GeographicLocator.get_all_region_ids()
	var ec: Dictionary = prof.get("era_cleared", {}) if prof.get("era_cleared", {}) is Dictionary else {}
	var revealed_raw = prof.get("revealed_routes", [])
	var revealed: Array = revealed_raw if revealed_raw is Array else []
	var visited_raw = prof.get("visited_eras", ["antika"])
	var visited: Array = visited_raw if visited_raw is Array else ["antika"]

	var destinations: Dictionary = {}
	for eid in era_ids:
		var unlocked := LialoCatalog.is_era_unlocked(prof, eid)
		var completed := bool(ec.get(eid, false))
		var is_visited := (eid in visited) or completed or (CampaignEncounterAtlas.get_era_completion_count(prof, eid) > 0)
		var is_selected := (eid == selected_era_id)
		var st := DestState.LOCKED
		if completed:
			st = DestState.COMPLETED
		elif is_selected and unlocked:
			st = DestState.SELECTED
		elif is_visited and unlocked:
			st = DestState.VISITED
		elif unlocked:
			st = DestState.AVAILABLE
		destinations[eid] = {
			"era_id": eid,
			"state": st,
			"unlocked": unlocked,
			"completed": completed,
			"visited": is_visited,
			"selected": is_selected,
			"done_count": CampaignEncounterAtlas.get_era_completion_count(prof, eid),
		}

	var routes: Array[Dictionary] = []
	var newly_unlocked_routes: Array[String] = []
	for sp in ROUTE_SPECS:
		var rid := String(sp["id"])
		var from_id := String(sp["from"])
		var to_id := String(sp["to"])
		var to_unlocked := LialoCatalog.is_era_unlocked(prof, to_id)
		var from_done := bool(ec.get(from_id, false))
		var to_done := bool(ec.get(to_id, false))
		var r_state := RouteState.LOCKED
		if not to_unlocked:
			r_state = RouteState.LOCKED
		elif from_done and to_done:
			r_state = RouteState.COMPLETED
		elif not (rid in revealed):
			r_state = RouteState.NEWLY_UNLOCKED
			newly_unlocked_routes.append(rid)
		else:
			r_state = RouteState.UNLOCKED
		routes.append({
			"id": rid,
			"from": from_id,
			"to": to_id,
			"mode": String(sp.get("mode", "overland")),
			"state": r_state,
			"unlocked": to_unlocked,
			"completed": (r_state == RouteState.COMPLETED),
			"newly_unlocked": (r_state == RouteState.NEWLY_UNLOCKED),
		})

	return {
		"destinations": destinations,
		"routes": routes,
		"newly_unlocked_routes": newly_unlocked_routes,
	}


static func mark_route_revealed(prof: Dictionary, route_id: String) -> bool:
	var rid := route_id.strip_edges()
	if rid == "":
		return false
	var arr: Array = prof.get("revealed_routes", []) if prof.get("revealed_routes", []) is Array else []
	if rid in arr:
		return false
	arr.append(rid)
	prof["revealed_routes"] = arr
	return true
