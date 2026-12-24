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
const HILL_RISE := 4.6
const HILL_RADIUS := 13.0


static func grounds(map: MapData, point: Vector2, inner: float, rise: float, openness: float, village: float) -> float:
	var height := inner + rise * village
	match map.land["home"]:
		"villa":
			return _seaside(map, point, inner, rise, openness, village)
		"farmhouse":
			height += _hill(point, map.land["grounds"]["windmill"]["top"], 5.6, 17.0)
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
