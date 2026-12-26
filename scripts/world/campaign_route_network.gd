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
## Chapter 1 (13-Era Master Timeline, Act I-III + Finale with branching Act II).
const ROUTE_SPECS: Array[Dictionary] = [
	{
		"id": "pravek_to_antika",
		"from": "pravek_ua",
		"to": "antika",
		"mode": "overland",
		"waypoints": [
			Vector2(51.8, 33.1),   # Mezin Mammoth Steppe (Ukraine)
			Vector2(45.5, 33.5),   # Crimean Steppe
			Vector2(41.0, 29.0),   # Bosporus Crossing
			Vector2(36.2, 33.0),   # Cilician Coast
			Vector2(31.2, 29.9),   # Nile Delta
			Vector2(26.8, 30.8),   # Ancient Egypt
		],
	},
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
		"id": "rim_to_vikings",
		"from": "rim",
		"to": "vikings",
		"mode": "maritime",
		"waypoints": [
			Vector2(41.9, 12.5),   # Roma
			Vector2(45.5, 9.2),    # Northern Italy
			Vector2(48.8, 2.3),    # Gaul Corridor
			Vector2(53.5, 4.5),    # North Sea Approach
			Vector2(60.4, 5.3),    # Western Norway Fjords
		],
	},
	{
		"id": "vikings_to_stredovek",
		"from": "vikings",
		"to": "stredovek",
		"mode": "overland",
		"waypoints": [
			Vector2(60.4, 5.3),    # Western Norway
			Vector2(55.7, 12.6),   # Danish Straits
			Vector2(53.5, 10.0),   # Elbe River
			Vector2(50.1, 14.4),   # Prague (Bohemia)
		],
	},
	{
		"id": "stredovek_to_inca",
		"from": "stredovek",
		"to": "inca",
		"mode": "maritime",
		"waypoints": [
			Vector2(50.1, 14.4),   # Prague
			Vector2(38.7, -9.2),   # Lisbon
			Vector2(18.0, -34.0),  # Mid-Atlantic
			Vector2(2.0, -52.0),   # South American Coast
			Vector2(-13.16, -72.54), # Machu Picchu / Andes
		],
	},
	{
		"id": "inca_to_objavy",
		"from": "inca",
		"to": "objavy",
		"mode": "maritime",
		"waypoints": [
			Vector2(-13.16, -72.54), # Andes
			Vector2(-1.0, -79.5),    # Pacific Coast
			Vector2(9.0, -79.5),     # Isthmus Crossing
			Vector2(18.5, -72.3),    # Hispaniola / Caribbean
		],
	},
	{
		"id": "stredovek_to_samurai",
		"from": "stredovek",
		"to": "samurai",
		"mode": "overland",
		"waypoints": [
			Vector2(50.1, 14.4),   # Prague
			Vector2(41.0, 48.0),   # Caspian Steppe
			Vector2(40.0, 75.0),   # Silk Road Pamir
			Vector2(35.0, 108.0),  # Central China
			Vector2(35.0, 135.8),  # Kyoto (Feudal Japan)
		],
	},
	{
		"id": "samurai_to_pacific",
		"from": "samurai",
		"to": "pacific",
		"mode": "maritime",
		"waypoints": [
			Vector2(35.0, 135.8),  # Kyoto
			Vector2(18.0, 144.0),  # Western Pacific
			Vector2(-10.0, 162.0), # Melanesian Sea
			Vector2(-38.1, 176.2), # Aotearoa / Pacific
		],
	},
	{
		"id": "objavy_to_england",
		"from": "objavy",
		"to": "england_industrial",
		"mode": "maritime",
		"waypoints": [
			Vector2(18.5, -72.3),  # Caribbean
			Vector2(28.0, -55.0),  # Gulf Stream
			Vector2(42.0, -30.0),  # North Atlantic
			Vector2(51.5, -0.1),   # London (Industrial England)
		],
	},
	{
		"id": "pacific_to_england",
		"from": "pacific",
		"to": "england_industrial",
		"mode": "maritime",
		"waypoints": [
			Vector2(-38.1, 176.2), # Aotearoa
			Vector2(-35.0, 115.0), # Southern Indian Ocean
			Vector2(-34.0, 18.4),  # Cape of Good Hope
			Vector2(14.0, -18.0),  # Cape Verde
			Vector2(51.5, -0.1),   # London
		],
	},
	{
		"id": "england_to_prohibicia",
		"from": "england_industrial",
		"to": "prohibicia",
		"mode": "maritime_river",
		"waypoints": [
			Vector2(51.5, -0.1),   # London
			Vector2(52.0, -28.0),  # North Atlantic Crossing
			Vector2(46.8, -71.2),  # St. Lawrence
			Vector2(41.9, -87.6),  # Chicago
		],
	},
	{
		"id": "prohibicia_to_japan1945",
		"from": "prohibicia",
		"to": "japan_1945",
		"mode": "maritime",
		"waypoints": [
			Vector2(41.9, -87.6),  # Chicago
			Vector2(37.8, -122.4), # San Francisco
			Vector2(26.0, -158.0), # Mid-Pacific
			Vector2(30.0, 155.0),  # Western Pacific
			Vector2(34.4, 132.5),  # Seto Inland Sea (Japan 1945)
		],
	},
	{
		"id": "japan1945_to_usa2027",
		"from": "japan_1945",
		"to": "usa_2027",
		"mode": "maritime",
		"waypoints": [
			Vector2(34.4, 132.5),  # Japan 1945
			Vector2(42.0, 165.0),  # North Pacific
			Vector2(44.0, -155.0), # Aleutian Current
			Vector2(37.4, -122.1), # America 2027 Epicenter
		],
	},
]

## Dormant future expansion route hooks (P8-19).
## Not active in ROUTE_SPECS or evaluate_network() until expansion content is authored.
const DORMANT_EXPANSION_ROUTE_HOOKS: Array[Dictionary] = [
	{
		"id": "pravek_to_siberia_hook",
		"from": "pravek_ua",
		"to": "siberia",
		"mode": "overland",
		"playable": false,
		"dormant": true,
		"waypoints": [
			Vector2(51.8, 33.1),   # Mezin Mammoth Steppe (Ukraine)
			Vector2(56.5, 60.6),   # Ural Foothills
			Vector2(60.0, 82.0),   # West Siberian Plain
			Vector2(62.0, 105.0),  # Central Siberian Plateau (Siberia)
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
		var unlocked := LialoCatalog.is_demo_era_unlocked(prof, eid) if (eid in LialoCatalog.DEMO_CAMPAIGN_ORDER) else LialoCatalog.is_era_unlocked(prof, eid)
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
		var to_unlocked := LialoCatalog.is_demo_era_unlocked(prof, to_id) if (to_id in LialoCatalog.DEMO_CAMPAIGN_ORDER) else LialoCatalog.is_era_unlocked(prof, to_id)
		var from_done := bool(ec.get(from_id, false))
		var to_done := bool(ec.get(to_id, false))
		var r_state := RouteState.LOCKED
		if not to_unlocked:
			r_state = RouteState.LOCKED
		elif from_done and to_done:
			r_state = RouteState.COMPLETED
		elif not from_done and (to_id in LialoCatalog.DEMO_CAMPAIGN_ORDER) and (LialoCatalog.is_demo_build() or LialoCatalog.is_dev_unlock_all_campaigns_enabled()):
			# Pre-unlocked for Demo / dev access: render open immediately without replaying
			# a reveal cutscene or mutating `revealed_routes` in the player's save file.
			r_state = RouteState.UNLOCKED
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
