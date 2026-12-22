class_name MapData
extends RefCounted
## The shape of Cottage Hollow: ground height, paths, pond and garden lawn.
##
## Built only from fixed numbers and a seeded noise, so every player's computer makes the
## same land. One unit is roughly the height of a gnome.

## The ground is a square of SIZE x SIZE units centred on the origin.
const SIZE := 128
const HALF := SIZE / 2.0
## Players stay inside this circle; the hedge stands on it.
const EDGE_RADIUS := 46.0
const GARDEN_HALF := Vector2(15.0, 11.0)
const COTTAGE := Vector2(-13.0, -23.0)
const COTTAGE_RADIUS := 5.0
const POND := Vector2(27.0, 8.0)
const POND_RADIUS := 7.0
const WATER_LEVEL := -0.35
const SLOT := 0.8
## One square of the building grid, which is centered on the flat lawn.
const SQUARE := SLOT * Garden.SLOTS_PER_SQUARE
const GRID_HALF := Vector2(Layout.SQUARES) * SQUARE / 2.0
## How far a gnome can use a tool, measured from the eyes.
const REACH := 3.6
## Where to stand to go to bed.
const COTTAGE_DOOR := Vector2(-12.6, -20.2)
## The market green, at the end of the path from the far gate.
const MARKET := Vector2(-20.0, 24.5)
const MARKET_RADIUS := 6.6
## Neighbor id -> where you stand to talk to them, in front of their stall.
const STALLS: Dictionary[String, Vector2] = {
	"bramble": Vector2(-19.4, 21.1), "pip": Vector2(-22.8, 23.0), "burdock": Vector2(-22.6, 26.6), "wren": Vector2(-19.0, 28.0),
}
const TALK_DISTANCE := 2.1
## From there to the neighbor behind the counter.
const TO_NEIGHBOR := 2.15
const SPAWN := Vector2(-9.5, -15.0)
const FIELD_RESOLUTION := 256
const FAR := 16.0

## Each path is a line of points on the ground. Not a const, because Godot leaves nested
## packed arrays unconverted in constants and then misreads them.
static var paths: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-12.5, -20.0), Vector2(-10.0, -15.0), Vector2(-4.0, -13.6), Vector2(0.0, -11.0)]),
	PackedVector2Array([Vector2(0.0, -13.0), Vector2(7.0, -15.5), Vector2(15.0, -13.0), Vector2(19.5, -4.0), Vector2(20.5, 3.0)]),
	PackedVector2Array([Vector2(0.0, 11.0), Vector2(-3.0, 18.0), Vector2(-12.0, 24.0), Vector2(-20.0, 25.0)]),
]

static var _shared: MapData

var heights := PackedFloat32Array()
## Distance fields for the ground shader: R path, G garden lawn, B pond.
var field: Image

var _noise := FastNoiseLite.new()


## The land never changes, so every scene shares one copy.
static func shared() -> MapData:
	if _shared == null:
		_shared = MapData.new()
	return _shared


func _init() -> void:
	_noise.seed = 4207
	_noise.frequency = 0.022
	_noise.fractal_octaves = 3
	var width := SIZE + 1
	heights.resize(width * width)
	for z in width:
		for x in width:
			heights[z * width + x] = _raw_height(Vector2(x - HALF, z - HALF))
	_build_field()


## Height of the ground, matching the triangles that are drawn and walked on.
func height_at(x: float, z: float) -> float:
	var gx := clampf(x + HALF, 0.0, SIZE - 0.001)
	var gz := clampf(z + HALF, 0.0, SIZE - 0.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var width := SIZE + 1
	var a := heights[iz * width + ix]
	var b := heights[iz * width + ix + 1]
	var c := heights[(iz + 1) * width + ix]
	var d := heights[(iz + 1) * width + ix + 1]
	# Each square is split along the b-c diagonal.
	if fx + fz <= 1.0:
		return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


func on_ground(point: Vector2) -> Vector3:
	return Vector3(point.x, height_at(point.x, point.y), point.y)


## The middle of a planting slot, at this height above the lawn.
static func slot_position(slot: Vector2i, height := 0.0) -> Vector3:
	var at := (Vector2(slot) + Vector2.ONE * 0.5) * SLOT - GRID_HALF
	return Vector3(at.x, height, at.y)


## The slot under a point, which may lie outside the lawn.
static func slot_at(point: Vector3) -> Vector2i:
	return Vector2i(((Vector2(point.x, point.z) + GRID_HALF) / SLOT).floor())


static func square_at(point: Vector3) -> Vector2i:
	return Vector2i(((Vector2(point.x, point.z) + GRID_HALF) / SQUARE).floor())


## The middle of an area of squares, on the ground.
static func area_middle(area: Rect2i) -> Vector3:
	var at := (Vector2(area.position) + Vector2(area.size) / 2.0) * SQUARE - GRID_HALF
	return Vector3(at.x, 0.0, at.y)


static func path_distance(point: Vector2) -> float:
	var nearest := FAR
	for path in paths:
		for i in path.size() - 1:
			var closest := Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1])
			nearest = minf(nearest, point.distance_to(closest))
	# The market is trodden bare, like a path.
	return minf(nearest, maxf(market_distance(point) + 2.4, 0.0))


## Negative on the market green.
static func market_distance(point: Vector2) -> float:
	return point.distance_to(MARKET) - MARKET_RADIUS


## The neighbor close enough to talk to, or "".
static func neighbor_near(point: Vector2) -> String:
	var found := ""
	var nearest := TALK_DISTANCE
	for id in STALLS:
		if point.distance_to(STALLS[id]) < nearest:
			nearest = point.distance_to(STALLS[id])
			found = id
	return found


## Negative inside the garden, positive outside.
static func garden_distance(point: Vector2) -> float:
	var outside := point.abs() - GARDEN_HALF
	return outside.max(Vector2.ZERO).length() + minf(maxf(outside.x, outside.y), 0.0)


static func pond_distance(point: Vector2) -> float:
	return point.distance_to(POND) - POND_RADIUS


func _raw_height(point: Vector2) -> float:
	var hills := _noise.get_noise_2dv(point) * 2.6 + 0.35
	# Flat ground where the player builds and where the cottage stands.
	var flatness := smoothstep(0.0, 9.0, garden_distance(point))
	flatness = minf(flatness, smoothstep(COTTAGE_RADIUS, COTTAGE_RADIUS + 6.0, point.distance_to(COTTAGE)))
	flatness = minf(flatness, smoothstep(0.5, 6.0, pond_distance(point)))
	flatness = minf(flatness, smoothstep(0.5, 6.0, market_distance(point)))
	var height := hills * flatness
	height -= (1.0 - smoothstep(-4.0, 1.0, pond_distance(point))) * 1.3
	# The land rises into a bowl of hills beyond the hedge.
	var beyond := maxf(point.length() - EDGE_RADIUS + 3.0, 0.0)
	return height + 11.0 * (1.0 - exp(-pow(beyond, 1.4) * 0.012)) * (1.0 + _noise.get_noise_2dv(point * 1.7) * 0.6)


func _build_field() -> void:
	field = Image.create_empty(FIELD_RESOLUTION, FIELD_RESOLUTION, false, Image.FORMAT_RGBAH)
	for y in FIELD_RESOLUTION:
		for x in FIELD_RESOLUTION:
			var point := (Vector2(x, y) + Vector2(0.5, 0.5)) * SIZE / FIELD_RESOLUTION - Vector2(HALF, HALF)
			field.set_pixel(x, y, Color(path_distance(point), garden_distance(point), pond_distance(point)))
