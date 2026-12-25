extends RefCounted
## The shape of the grounds beyond the old edge of each bigger garden. MapData gives the height
## of the land as it was ("inner"), the hills past the edge ("rise") and how open the view is.

## Where the beach of the Seaside Terrace begins, and where the lowest tide leaves it.
const BEACH_TOP := 47.0
const LOW_LINE := 65.0
const TERRACES: Array[float] = [49.0, 56.0, 63.0]
const TERRACE_RISE := 1.25
## Height of the ground around the fallen giant.
const LOG_FLOOR := 0.6
## How far the meadow and the scree of Alpine Ledge climb.
const MEADOW_RISE := 7.0
const SCREE_RISE := 8.5
const HILL_RISE := 4.6
const HILL_RADIUS := 13.0
## How far below the sea the flats beside Lagoon Isle lie, and how high its boardwalk stands.
const REEF_FLAT := 0.66
const MUD_FLAT := 0.3
const POOL_DEPTH := 0.68
const BOARDWALK := 0.24
const CAY := 0.85
const GROVE_TOP := 1.7
## Height of the grass that the stream can be let over in Cottage Hollow.
const MEADOW_FLOOR := 0.15


static func grounds(map: MapData, point: Vector2, inner: float, rise: float, openness: float, village: float) -> float:
	var height := inner + rise * village
	match map.land["home"]:
		"villa":
			return _seaside(map, point, inner, rise, openness, village)
		"chalet":
			return _alpine(map, point, inner, rise, openness, village)
		"hut":
			return _lagoon(map, point, height)
		"farmhouse":
			height += _hill(point, map.land["grounds"]["windmill"]["top"], 5.6, 17.0)
		"stone":
			var meadow: Dictionary = map.land["grounds"]["meadow"]
			var away := point.length()
			var level := _between(point, meadow["from"], meadow["to"], 7.0) * smoothstep(43.0, 49.0, away) * (1.0 - smoothstep(69.0, 76.0, away))
			height = lerpf(height, MEADOW_FLOOR, 0.96 * level * village)
		"stump":
			height = _gully(map, point, height)
			height = _under_the_log(map, point, height)
	for stream in map.streams:
		height = stream.carve(point, height)
	return height


## The banks rise before they drop to the stream.
static func _gully(map: MapData, point: Vector2, height: float) -> float:
	var gap := map.streams[0].distance(point)
	return height + 1.5 * smoothstep(3.5, 8.0, gap) * (1.0 - smoothstep(9.0, 15.0, gap)) * smoothstep(MapData.EDGE_RADIUS - 2.0, 53.0, point.length())


## The meadow and the scree climb toward the peaks, and the lake lies in a hollow between them.
## One side is still the open ledge.
static func _alpine(map: MapData, point: Vector2, inner: float, rise: float, openness: float, village: float) -> float:
	var away := point.length()
	var climb := clampf((away - MapData.EDGE_RADIUS + 3.0) / 29.0, 0.0, 1.0)
	climb = lerpf(climb, climb * climb, 0.4)
	var lands: Dictionary = map.land["grounds"]
	var height := inner + rise * village * (1.0 - openness)
	height += MEADOW_RISE * climb * _between(point, map.land["ledge"][1], lands["meadow"]["to"], 14.0) + SCREE_RISE * climb * _between(point, lands["scree"]["from"], lands["scree"]["to"], 14.0)
	height += map.streams[0].level * smoothstep(40.0, 50.0, away) * _between(point, lands["lake"]["from"], lands["lake"]["to"], 10.0)
	# Level shores.
	var shore := point.distance_to(map.streams[0].line[0]) - map.streams[0].width
	height = lerpf(map.streams[0].level + 0.45, height, smoothstep(2.5, 7.5, shore))
	height = map.streams[0].carve(point, height)
	var fall := village * smoothstep(map.land["open"]["start"], MapData.EDGE_RADIUS + 12.0, away) * openness
	return height * (1.0 - fall) - map.land["open"]["drop"] * fall


## 1 between two angles in degrees and 0 outside, half way down on the line itself.
static func _between(point: Vector2, from: float, to: float, margin: float) -> float:
	var middle := (from + to) / 2.0
	var aside := absf(rad_to_deg(angle_difference(point.angle(), deg_to_rad(middle))))
	return 1.0 - smoothstep(-margin, margin, aside - (to - from) / 2.0)


## Level ground under the fallen giant, so that it can be walked through.
static func _under_the_log(map: MapData, point: Vector2, height: float) -> float:
	var ends: Array = map.land["grounds"]["giant"]["log"]
	var from := MapData.point_of(ends[0])
	var to := MapData.point_of(ends[1])
	return lerpf(LOG_FLOOR, height, smoothstep(6.0, 12.0, point.distance_to(Geometry2D.get_closest_point_to_segment(point, from, to))))


## One round hill, level at the top.
static func _hill(point: Vector2, top: Array, high: float, radius: float) -> float:
	return high * (1.0 - smoothstep(0.12, 1.0, point.distance_to(MapData.point_of(top)) / radius))


## A long slope ends in a wide beach, and each of the other grounds has a shape of its own.
static func _seaside(map: MapData, point: Vector2, inner: float, rise: float, openness: float, village: float) -> float:
	var away := point.length()
	# Down to the dry sand, then almost level to the tide line and on under the waves.
	var down := (map.sea + MapData.BEACH) * smoothstep(19.5, BEACH_TOP, away)
	var sand := clampf((away - BEACH_TOP) / (LOW_LINE - BEACH_TOP), 0.0, 1.0)
	var strand := lerpf(0.0, -MapData.BEACH - MapData.WADING, sand) - 4.0 * smoothstep(LOW_LINE, map.edge + 14.0, away)
	var fall := smoothstep(19.5, BEACH_TOP, away)
	var seaward := inner * (1.0 - fall) + down + strand
	var height := lerpf(inner + rise * village, seaward, openness * village)
	# A low shelf of rock, which the tide covers and leaves again.
	var rocks: Dictionary = map.land["grounds"]["pools"]
	var shelf := map.sea + 0.1 + 0.16 * map._noise.get_noise_2dv(point * 5.0) - 2.6 * smoothstep(66.0, map.edge, away)
	height = lerpf(height, shelf, _within(point, rocks, 7.0) * smoothstep(MapData.EDGE_RADIUS + 1.0, 53.0, away))
	# An even slope under the path that leads down there.
	if _within(point, rocks, 1.0) > 0.0 or point.distance_squared_to(map.market) < 400.0:
		var along := _along_walk(point, map.land["grounds"]["pools"]["walk"])
		height = lerpf(height, lerpf(0.0, map.sea + 0.15, along.y), 1.0 - smoothstep(1.6, 6.0, along.x))
	# Three steps up the slope, with a ramp where the path climbs.
	var olives: Dictionary = map.land["grounds"]["olives"]
	var steps := 0.0
	for i in 3:
		steps += smoothstep(0.0, 1.3, away - TERRACES[i])
	var ramp := smoothstep(MapData.EDGE_RADIUS + 1.0, TERRACES[2] + 4.0, away) * 3.0
	var gate := Vector2.from_angle(deg_to_rad(olives["gate"]))
	var from_ramp := absf(point.dot(gate.orthogonal())) if point.dot(gate) > 0.0 else MapData.FAR
	height += TERRACE_RISE * lerpf(ramp, steps, smoothstep(2.0, 5.0, from_ramp)) * _within(point, olives, 9.0)
	# One round hill.
	height += HILL_RISE * (1.0 - smoothstep(0.0, HILL_RADIUS, point.distance_to(MapData.point_of(map.land["grounds"]["lavender"]["top"]))))
	return height


## How far a point is from a walk, and how far along it that is, from 0 to 1.
static func _along_walk(point: Vector2, walk: Array) -> Vector2:
	var best := Vector2(MapData.FAR, 0.0)
	var passed := 0.0
	for i in walk.size() - 1:
		var a := MapData.point_of(walk[i])
		var b := MapData.point_of(walk[i + 1])
		var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
		if point.distance_to(closest) < best.x:
			best = Vector2(point.distance_to(closest), passed + a.distance_to(closest))
		passed += a.distance_to(b)
	return Vector2(best.x, best.y / passed)


## 1 well inside a ground and 0 outside it, with a margin in degrees.
static func _within(point: Vector2, ground: Dictionary, margin: float) -> float:
	var turn := fposmod(rad_to_deg(point.angle()) - ground["from"], 360.0)
	var width: float = ground["to"] - ground["from"]
	return smoothstep(0.0, margin, turn) * smoothstep(0.0, margin, width - turn) if turn < width else 0.0


## Three shallow places reach out from the beach, with deep water between them. "lobes" are the
## round ends of each, as [x, z, radius].
static func _lagoon(map: MapData, point: Vector2, height: float) -> float:
	var lands: Dictionary = map.land["grounds"]
	var waver := map._noise.get_noise_2dv(point * 3.0)
	var reef := _beyond_lobes(point, lands["reef"]["lobes"]) + waver * 2.4
	var flat := map.sea - REEF_FLAT + 0.07 * waver
	for cay: Array in lands["reef"]["cays"]:
		flat += (CAY + REEF_FLAT) * (1.0 - smoothstep(0.1, 1.0, point.distance_to(MapData.point_of(cay)) / float(cay[2]) + waver * 0.25))
	var mangroves := _beyond_lobes(point, lands["mangroves"]["lobes"]) + waver * 2.4
	var mud := map.sea - MUD_FLAT + 0.3 * waver
	var beside := MapData.FAR
	for boards: Array in map.land["boards"]:
		beside = minf(beside, _along_walk(point, boards).x)
	for pool: Array in lands["mangroves"]["pools"]:
		mud = lerpf(map.sea - POOL_DEPTH, mud, smoothstep(0.8, 2.6, point.distance_to(MapData.point_of(pool))))
	mud = lerpf(map.sea + BOARDWALK, mud, smoothstep(0.9, 2.3, beside))
	var grove := _beyond_lobes(point, lands["vanilla"]["lobes"]) + waver * 2.0
	var knoll := lerpf(map.sea - REEF_FLAT, GROVE_TOP + 0.5 * waver, smoothstep(0.0, 10.0, -grove))
	for lobe: Vector2 in [Vector2(reef, flat), Vector2(mangroves, mud), Vector2(grove, knoll)]:
		height = maxf(height, lerpf(height, lobe.y, (1.0 - smoothstep(-0.5, 5.0, lobe.x)) * smoothstep(37.0, 45.0, point.length())))
	return height


## How far it is to the nearest of some round ends that are joined to the middle of the island.
static func _beyond_lobes(point: Vector2, lobes: Array) -> float:
	var nearest := INF
	for lobe: Array in lobes:
		var end := MapData.point_of(lobe)
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, end * 0.5, end)) - float(lobe[2]))
	return nearest
