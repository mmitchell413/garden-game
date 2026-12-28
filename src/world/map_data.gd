class_name MapData
extends RefCounted
## The shape of one garden's land: ground height, paths, pond and garden lawn. See Place.
##
## Built only from fixed numbers and a seeded noise, so every player's computer makes the
## same land. One unit is roughly the height of a gnome. The lawn is alike everywhere.

## The ground is a square of this many units, centred on the origin. A bigger garden has more.
const USUAL_SIZE := 128
## Players stay inside this circle unless the shore is nearer. The hedge stands on it.
const EDGE_RADIUS := 46.0
## Round hay bales in the fields of Prairie Rise.
const BALES: Array[Vector2] = [Vector2(25.0, -19.0), Vector2(27.4, -18.2), Vector2(-24.0, 19.0), Vector2(33.0, 9.0), Vector2(-9.0, 26.0)]
const GARDEN_HALF := Vector2(15.0, 11.0)
const COTTAGE_RADIUS := 5.0
const WATER_LEVEL := -0.35
const CANOE_TURN := 0.9
## One square of the building grid, which is centered on the flat lawn.
const SQUARE := 1.6
const GRID_HALF := Vector2(Layout.SQUARES) * SQUARE / 2.0
## How far a gnome can use a tool, measured from the eyes.
const REACH := 3.6
## From the middle of the cottage to where you stand to enter.
const TO_DOOR := 2.83
# Below the terrain, outside all outdoor interaction zones, within the co-op pose bounds.
const ROOM := Vector3(0, -25, 34)
# Separate floors let friends visit different houses at the same time.
const FLOORS := {"bramble": -35.0, "pip": -45.0, "burdock": -55.0, "wren": -65.0}
## These sites mirror with the cottage. The Places page uses them before any terrain is built.
const HOME_SITES: Dictionary[String, Vector2] = {
	"pip": Vector2(26, 4), "burdock": Vector2(-1, 32),
	"wren": Vector2(-20, -22), "bramble": Vector2(4, -31),
}
const BELL_SITE := Vector2(12, -16)
const SHAPE := preload("res://src/world/land_shape.gd")
const BED := Vector3(-2.95, 0, -1.78)
const EXIT := Vector3(0, 0, 3.0)
var homes: Dictionary[String, Vector2] = {}
## Each lane runs from the doorstep to a junction on a main path.
var lanes: Dictionary[String, PackedVector2Array] = {}
const MAIL_REACH := 1.9
const MARKET_RADIUS := 6.6
const TALK_DISTANCE := 2.1
## From there to the neighbor behind the counter.
const TO_NEIGHBOR := 2.15
## Samples of the distance fields to one unit.
const FIELD_DETAIL := 2
const FAR := 16.0
## Half as wide as a boardwalk.
const BOARDS_HALF := 1.1
## Land this far above the sea is dry enough for grass.
const BEACH := 1.1
## Past the edge there is room to paddle, where the land slips under the sea.
const PADDLING := 10.0
## How far below the middle of the tides gnomes can walk there.
const WADING := 0.5

## Water in the grounds beyond the old edge: a stream that runs along a line, or a lake where the
## line is a single point.
class Stream:
	var line := PackedVector2Array()
	var width := 1.0
	var level := 0.0
	var depth := 0.45
	var bank := 2.4
	var _frame := Rect2()

	func _init(from: Dictionary) -> void:
		line = PackedVector2Array(from["line"].map(MapData.point_of))
		width = from["width"]
		level = from.get("level", level)
		depth = from.get("depth", depth)
		bank = from.get("bank", bank)
		_frame = Rect2(line[0], Vector2.ZERO)
		for point in line:
			_frame = _frame.expand(point)

	func distance(point: Vector2) -> float:
		var beside := point.distance_to(point.clamp(_frame.position, _frame.end))
		if beside > width + MapData.FAR:
			return MapData.FAR
		var nearest := point.distance_to(line[0])
		for i in line.size() - 1:
			nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, line[i], line[i + 1])))
		return nearest - width

	## Cuts the bed into the land.
	func carve(point: Vector2, height: float) -> float:
		var gap := distance(point)
		if gap > bank:
			return height
		var bed := level - depth * (1.0 - smoothstep(-width, 0.1, gap) * 0.75)
		return lerpf(bed, height, smoothstep(0.0, bank, gap))


## Everything data/gardens.json says about this land.
var land := {}
var size := USUAL_SIZE
var half := USUAL_SIZE / 2.0
# The crossing is authored in the positive quadrant, then reflected with the garden.
const CROSSING := Vector2(6.0, 14.22)
const WELL := Vector2(6.4, 19.6)
var approach_kind := ""
var has_brook := false
var edge := EDGE_RADIUS
## How far out there is any land, which is more than "edge" where shallows reach out from a beach.
var outer := EDGE_RADIUS
var cottage := Vector2.ZERO
## Which way the cottage faces, in radians.
var cottage_turn := 0.0
## Where to stand to enter the cottage.
var door := Vector2.ZERO
var mailbox := Vector2.ZERO
var keepsakes: Dictionary[String, Vector2] = {}
var botanical := Vector2.ZERO
var nectar := PackedVector2Array()
var mooncaps := PackedVector2Array()
var festival_stops := PackedVector2Array()
var spawn := Vector2.ZERO
var pond := Vector2.ZERO
## Width of a tile, for finding what is near a point.
const TILE := 8.0
const FISH_REACH := 2.65
const CAST_REACH := 6.5
## The bank is also a landmark for pond visits. Cast towards open water beyond it.
var fishing_bank := Vector2.ZERO
var fish_point := Vector2.ZERO
var pond_radius := 7.0
## The market green, at the end of the path from the far gate.
var market := Vector2.ZERO
var ribbon_rack := Vector2.ZERO
var rack_turn := 0.0
## Neighbor id -> where you stand to talk to them, in front of their stall.
var stalls: Dictionary[String, Vector2] = {}
## The round door to the other gardens, and where to stand in front of it.
var tunnel := Vector2.ZERO
var tunnel_stand := Vector2.ZERO
## Each path is a line of points on the ground.
var paths: Array[PackedVector2Array] = []
## The path through each of the grounds beyond the old edge.
var walks: Dictionary[String, PackedVector2Array] = {}
## Streams and lakes in those grounds.
var streams: Array[Stream] = []
## Round places that keep their own plants, with their radius as Z.
var clearings: Array[Vector3] = []
var _boards: Array[PackedVector2Array] = []
## Height of the sea, or far below the land where there is none.
var sea := -INF

var orchard: Array[Transform3D] = []
var orchard_tints: Array[Color] = []
var heights := PackedFloat32Array()
## Distance fields for the shaders: R path, G garden lawn, B pond. A is the height.
var field: Image

## Spots that decorations keep clear, found the first time they are needed.
var kept_clear := PackedVector3Array()
var _noise := FastNoiseLite.new()
## For each tile of the land, the ends of every stretch of path that can be the nearest one to a
## point in it, and the clearings that reach into it.
var _stretches: Array[PackedVector2Array] = []
var _open_spots: Array[PackedVector3Array] = []
## Tiles that no running water comes near.
var _is_waterless: Array[bool] = []


func _init(from_land: Dictionary) -> void:
	land = from_land
	cottage = point_of(land["cottage"])
	cottage_turn = land["turn"]
	var outward := Vector2(sin(cottage_turn), cos(cottage_turn))
	door = cottage + outward * TO_DOOR
	mailbox = door + outward * 2.2 + Vector2(outward.y, -outward.x) * 2.13
	spawn = point_of(land["spawn"])
	pond = point_of(land["pond"])
	pond_radius = land["pond_radius"]
	market = point_of(land["market"])
	for neighbor: String in land["stalls"]:
		stalls[neighbor] = point_of(land["stalls"][neighbor])
	tunnel = point_of(land["tunnel"])
	tunnel_stand = point_of(land["tunnel_stand"])
	for path: Array in land["paths"]:
		paths.append(PackedVector2Array(path.map(point_of)))
	var bank := paths[1][-1]
	fishing_bank = bank - bank.direction_to(pond).orthogonal() * 0.92
	fish_point = pond + pond.direction_to(bank) * minf(4.45, pond_radius - 1.65)
	var approach := (paths[2][-2] - market).normalized()
	var verge := approach.orthogonal() * signf(approach.x * market.y)
	ribbon_rack = market + approach * 6.1 - verge * 2.86
	var face := market + approach * 7.4 - ribbon_rack
	rack_turn = atan2(face.x, face.y)
	# Keep the trail just off the paths, mirrored with the cottage in each garden.
	var side := cottage.sign()
	botanical = BELL_SITE * side
	# Mirror the lanes with the main paths so the same landmarks guide visitors.
	_add_home("pip", [
		Vector2(18, 12) * side, paths[0][1]])
	_add_home("burdock", [
		Vector2(0, 22) * side, paths[1][0].lerp(paths[1][1], 0.25)])
	_add_home("wren", [
		Vector2(-15, -16.5) * side, Vector2(-6, -15) * side, paths[2][0].lerp(paths[2][1], 0.7)])
	_add_home("bramble", [
		Vector2(6.5, -25) * side, paths[2][1].lerp(paths[2][2], 0.55)])
	# A narrow spur leads from the market path to the old bell.
	paths.append(PackedVector2Array([paths[2][1].lerp(paths[2][2], 0.55), botanical]))
	keepsakes["bramble"] = point_of(land["barrow"]) + Vector2(0.9, 3.35) * side
	keepsakes["pip"] = paths[1][-2].lerp(fishing_bank, 0.5) + Vector2(1.12, -0.4) * side
	keepsakes["burdock"] = tunnel_stand + Vector2(-1.95, 0.56) * side
	keepsakes["wren"] = point_of(land["market_sign"]) + Vector2(1.17, -0.95) * side
	# In Market.TRAILS order, on the verges of the three main paths.
	nectar.append(paths[0][2] + Vector2(1.8, 2.0) * side)
	nectar.append(paths[1][2] + Vector2(-2.85, -2.1) * side)
	nectar.append(paths[2][1].lerp(paths[2][2], 0.62) + Vector2(0.93, 1.41) * side)
	mooncaps.append(paths[0][1] + Vector2(1.67, -1.12) * side)
	mooncaps.append(paths[1][2] + Vector2(-1.47, 1.23) * side)
	mooncaps.append(paths[2][1] + Vector2(-1.38, -1.08) * side)
	festival_stops.append(paths[0][1] + Vector2(2.38, 0.48) * side)
	festival_stops.append(tunnel_stand + Vector2(1.68, -0.56) * side)
	festival_stops.append(market + Vector2(-3.85, 1.4) * side)
	approach_kind = land.get("approach", "")
	has_brook = approach_kind in ["mill", "brook", "sluice", "lagoon"]
	_shape_walk(side)
	size = land.get("size", USUAL_SIZE)
	half = size / 2.0
	edge = land.get("shore", land.get("reach", EDGE_RADIUS))
	outer = maxf(edge, land.get("reach", 0.0))
	for ground: String in land.get("grounds", {}):
		walks[ground] = PackedVector2Array(land["grounds"][ground]["walk"].map(point_of))
		paths.append(walks[ground])
	for trail: Array in land.get("trails", []):
		paths.append(PackedVector2Array(trail.map(point_of)))
	for line: Array in land.get("boards", []):
		_boards.append(PackedVector2Array(line.map(point_of)))
	for spot: Array in land.get("clearings", []):
		clearings.append(Vector3(spot[0], spot[1], spot[2]))
	for stream: Dictionary in land.get("streams", []):
		streams.append(Stream.new(stream))
	_sort_into_tiles()
	sea = land.get("sea", -INF)
	_noise.seed = 4207
	_noise.frequency = 0.022
	_noise.fractal_octaves = 3
	var width := size + 1
	var rows := []
	rows.resize(width)
	var task := WorkerThreadPool.add_group_task(func(z: int) -> void: rows[z] = _height_row(z, width), width)
	WorkerThreadPool.wait_for_group_task_completion(task)
	for row: PackedFloat32Array in rows:
		heights.append_array(row)
	_build_field()
	if land["home"] in ["stone", "farmhouse"]:
		_plant_orchards()


# Preserve all quest and porch anchors. Curve the walk between them before
# baking the path field so the flagstones, bare earth and grass agree.
func _shape_walk(side: Vector2) -> void:
	if approach_kind.is_empty():
		return
	# The first three points double as navigation targets for the cottage,
	# festival and nectar trail. Only subdivide the turn into the gate.
	var walk := paths[0]
	walk.insert(3, Vector2(2.5, 13.14) * side)
	walk.insert(4, Vector2(1.34, 12.62) * side)
	paths[0] = walk
	if approach_kind == "well":
		var circle := PackedVector2Array()
		for i in 17:
			circle.append((WELL + Vector2.from_angle(i * TAU / 16.0) * 2.45) * side)
		paths.append(circle)
		paths.append(PackedVector2Array([Vector2(8.15, 14.55) * side, circle[12]]))
		paths.append(PackedVector2Array([circle[8], paths[1][0].lerp(paths[1][1], 0.25)]))
	elif approach_kind == "terrace":
		paths.append(PackedVector2Array([Vector2(11.45, 17.9) * side, Vector2(8, 19) * side,
			Vector2(4, 19.4) * side, Vector2(2, 16) * side, walk[4]]))


func stream_center(z: float) -> float:
	var t := smoothstep(15.0, 21.0, z)
	match approach_kind:
		"lagoon": return 6.0 + 2.43 * t
		"brook": return 6.0 + sin(t * TAU) * 1.42
		"sluice": return 6.0
		_: return 6.0 + t * 1.62


## Negative in running water and in the lakes beyond the old edge.
func stream_distance(point: Vector2) -> float:
	var nearest := brook_distance(point)
	for stream in streams:
		nearest = minf(nearest, stream.distance(point))
	return nearest


## How far off the nearest water is that runs, or that lies still: ponds, lakes and the lagoon.
func water_distance(point: Vector2, runs: bool) -> float:
	var nearest := FAR if runs else pond_distance(point)
	if has_brook and runs == (approach_kind != "lagoon"):
		nearest = minf(nearest, brook_distance(point))
	for stream in streams:
		if runs == (stream.line.size() > 1):
			nearest = minf(nearest, stream.distance(point))
	return nearest


func brook_distance(point: Vector2) -> float:
	if not has_brook:
		return FAR
	var local := point * cottage.sign()
	var z := clampf(local.y, 13.4, 22.0)
	return local.distance_to(Vector2(stream_center(z), z)) - stream_width(z)


func stream_width(z: float) -> float:
	var width := 1.12
	if approach_kind == "lagoon":
		width += smoothstep(15.0, 20.5, z) * 2.04
	elif approach_kind == "mill":
		width += smoothstep(15.0, 18.0, z) * 0.77
	elif approach_kind == "sluice":
		width = 0.89
	return width


func _plant_orchards() -> void:
	# Follow the outer slope in short drifts. Leave gaps onto the skyline
	# and keep the wind pump and village clear.
	var rng := RandomNumberGenerator.new()
	rng.seed = 638
	var groves := roundi(24 * edge / EDGE_RADIUS)
	for i in groves:
		var angle := TAU * i / groves + rng.randf_range(-0.06, 0.06)
		var offset := rng.randf_range(54.0, 61.0) + edge - EDGE_RADIUS
		var tilt := rng.randf_range(-0.92, 0.92)
		for j in range(-2, 3):
			var a := angle + j * 0.034
			var at := Vector2(sin(a), -cos(a)) * (offset + tilt * j + rng.randf_range(-0.8, 0.8))
			if not is_dry(at) or rng.randf() < 0.21:
				continue
			var size := rng.randf_range(0.65, 1.52) * (1.0 - 0.13 * absf(j))
			var basis := Basis(Vector3.UP, -a + rng.randf_range(-0.6, 0.6))
			# Squat, spreading crowns alternate with younger upright trees.
			# Keep the layout seed independent of the silhouette and pigment.
			var spread := 1.0 + 0.17 * sin(at.x * 1.7 + at.y)
			var shape := Vector3(spread, 1.0 / sqrt(spread), spread)
			orchard.append(Transform3D(basis.scaled_local(shape * size), on_ground(at)))
			var warmth := 0.5 + 0.5 * sin(angle * 13.0 + 0.81 * j)
			var leaves := Color("c2e0dc").lerp(Color("fff0ba"), warmth)
			orchard_tints.append(leaves.darkened(rng.randf_range(0.0, 0.105)))


static func point_of(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


## Height of the ground, matching the triangles that are drawn and walked on.
func height_at(x: float, z: float) -> float:
	var gx := clampf(x + half, 0.0, size - 0.001)
	var gz := clampf(z + half, 0.0, size - 0.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var width := size + 1
	var a := heights[iz * width + ix]
	var b := heights[iz * width + ix + 1]
	var c := heights[(iz + 1) * width + ix]
	var d := heights[(iz + 1) * width + ix + 1]
	# Each square is split along the b-c diagonal.
	if fx + fz <= 1.0:
		return a + (b - a) * fx + (c - a) * fz
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


func canoe_spot() -> Vector2:
	if land.has("canoe"):
		return point_of(land["canoe"])
	return Vector2.from_angle(0.35) * (reach_towards(0.35) - 3.5)


func on_ground(point: Vector2) -> Vector3:
	return Vector3(point.x, height_at(point.x, point.y), point.y)


## A spot in the garden, at this height above the lawn.
static func spot_position(spot: Vector2, height := 0.0) -> Vector3:
	var at := spot * SQUARE - GRID_HALF
	return Vector3(at.x, height, at.y)


## The spot under a point, which may lie outside the lawn.
static func spot_at(point: Vector3) -> Vector2:
	return (Vector2(point.x, point.z) + GRID_HALF) / SQUARE


static func square_at(point: Vector3) -> Vector2i:
	return Vector2i(((Vector2(point.x, point.z) + GRID_HALF) / SQUARE).floor())


## The middle of an area of squares, on the ground.
static func area_middle(area: Rect2i) -> Vector3:
	var at := (Vector2(area.position) + Vector2(area.size) / 2.0) * SQUARE - GRID_HALF
	return Vector3(at.x, 0.0, at.y)


func path_distance(point: Vector2) -> float:
	var nearest := FAR
	var ends := _stretches[_tile_at(point)]
	for i in range(0, ends.size(), 2):
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, ends[i], ends[i + 1])))
	# The market is trodden bare, like a path.
	return minf(nearest, maxf(market_distance(point) + 2.4, 0.0))


func is_in_clearing(point: Vector2) -> bool:
	for spot in _open_spots[_tile_at(point)]:
		if point.distance_squared_to(Vector2(spot.x, spot.y)) < spot.z * spot.z:
			return true
	return false


## The last tile stands for everything past the edge of the map.
func _tile_at(point: Vector2) -> int:
	var tiles := ceili(size / TILE)
	var tile := Vector2i(((point + Vector2.ONE * half) / TILE).floor())
	return tile.y * tiles + tile.x if tile.x >= 0 and tile.y >= 0 and tile.x < tiles and tile.y < tiles else tiles * tiles


func _sort_into_tiles() -> void:
	var all := PackedVector2Array()
	for path in paths:
		for i in path.size() - 1:
			all.append(path[i])
			all.append(path[i + 1])
	var tiles := ceili(size / TILE)
	var corner := TILE * sqrt(0.5)
	for z in tiles:
		for x in tiles:
			var middle := (Vector2(x, z) + Vector2.ONE * 0.5) * TILE - Vector2.ONE * half
			var gaps := PackedFloat32Array()
			var nearest := INF
			for i in range(0, all.size(), 2):
				gaps.append(middle.distance_to(Geometry2D.get_closest_point_to_segment(middle, all[i], all[i + 1])))
				nearest = minf(nearest, gaps[-1])
			var near := PackedVector2Array()
			for i in gaps.size():
				if gaps[i] <= nearest + 2.0 * corner + 0.01:
					near.append(all[i * 2])
					near.append(all[i * 2 + 1])
			_stretches.append(near)
			_open_spots.append(PackedVector3Array(clearings.filter(func(spot: Vector3) -> bool: return middle.distance_to(Vector2(spot.x, spot.y)) < spot.z + corner + 0.01)))
			_is_waterless.append(stream_distance(middle) > 2.0 * corner + 0.1)
	_stretches.append(all)
	_is_waterless.append(false)
	_open_spots.append(PackedVector3Array(clearings))


## Negative on the market green.
func market_distance(point: Vector2) -> float:
	return point.distance_to(market) - MARKET_RADIUS


## The neighbor close enough to talk to, or "".
func neighbor_near(point: Vector2) -> String:
	var found := ""
	var nearest := TALK_DISTANCE
	for id in stalls:
		if point.distance_to(stalls[id]) < nearest:
			nearest = point.distance_to(stalls[id])
			found = id
	return found


## Negative inside the garden, positive outside.
static func garden_distance(point: Vector2) -> float:
	var outside := point.abs() - GARDEN_HALF
	return outside.max(Vector2.ZERO).length() + minf(maxf(outside.x, outside.y), 0.0)


static func room_origin(resident: String) -> Vector3:
	return Vector3(ROOM.x, FLOORS.get(resident, ROOM.y), ROOM.z)


static func letter_position(id: String) -> Vector3:
	return Vector3(0, 1.02, -1.65 if id == "bramble" else -2.0)


static func resident_at(height: float) -> String:
	for id: String in FLOORS:
		if absf(height - FLOORS[id]) < 4.0:
			return id
	return ""


func _add_home(id: String, bends: PackedVector2Array) -> void:
	var spot := HOME_SITES[id] * cottage.sign()
	homes[id] = spot
	var lane := PackedVector2Array([spot + spot.direction_to(bends[0]) * 2.0])
	lane.append_array(bends)
	lanes[id] = lane
	paths.append(lane)


func home_facing(id: String) -> Vector2:
	return homes[id].direction_to(lanes[id][0])


func porch(id: String) -> Vector2:
	return homes[id] + home_facing(id) * 2.8


func home_near(point: Vector2) -> String:
	for id in homes:
		if point.distance_to(porch(id)) < 1.35:
			return id
	return ""


func home_distance(point: Vector2) -> float:
	var nearest := INF
	for id in homes:
		nearest = minf(nearest, point.distance_squared_to(homes[id]))
	return sqrt(nearest)


func pond_distance(point: Vector2) -> float:
	return point.distance_to(pond) - pond_radius


## Where Puddle waits to be met: in the shallows, beside the end of the path.
func duck_spot() -> Vector2:
	return pond + pond.direction_to(fish_point).rotated(0.34) * (pond_radius - 1.35)


func facing_fish_point(feet: Vector2, ahead: Vector2) -> bool:
	return feet.distance_to(fish_point) <= CAST_REACH and ahead.dot(feet.direction_to(fish_point)) > 0.65


## Whether grass and trees can stand here.
func is_dry(point: Vector2) -> bool:
	return height_at(point.x, point.y) > sea + BEACH and (_is_waterless[_tile_at(point)] or stream_distance(point) > 0.08)


## Close enough to the round door to use it.
func is_at_tunnel(point: Vector2) -> bool:
	return point.distance_to(tunnel_stand) < TALK_DISTANCE


## How far out gnomes can walk in this direction: to the edge, or into the shallows.
func reach_towards(angle: float) -> float:
	var direction := Vector2.from_angle(angle)
	var reach := GARDEN_HALF.x
	var most := float(land.get("reach", edge + PADDLING)) if land["rim"] < 0.0 else edge_at(angle)
	var lowest := sea - (float(land.get("wading", WADING)) - 0.05 if land.has("grounds") else 0.2)
	while reach < most and height_at(direction.x * reach, direction.y * reach) > lowest:
		reach += 0.5
	return minf(reach, most)


func _height_row(z: int, width: int) -> PackedFloat32Array:
	var row := PackedFloat32Array()
	for x in width:
		row.append(_raw_height(Vector2(x - half, z - half)))
	return row


func _raw_height(point: Vector2) -> float:
	var hills: float = _noise.get_noise_2dv(point) * land["hills"] + 0.35
	# Flat ground where the player builds and where the cottage stands.
	var flatness := smoothstep(0.0, 9.0, garden_distance(point))
	flatness = minf(flatness, smoothstep(COTTAGE_RADIUS, COTTAGE_RADIUS + 6.0, point.distance_to(cottage)))
	flatness = minf(flatness, smoothstep(0.5, 6.0, pond_distance(point)))
	flatness = minf(flatness, smoothstep(0.5, 6.0, market_distance(point)))
	var village := smoothstep(4.1, 7.0, home_distance(point))
	var height := hills * flatness * village
	if has_brook:
		var bank := brook_distance(point)
		# Shallow, wadeable banks. Keep the gate and both bridge abutments level.
		height = lerpf(-0.47 * (1.0 - smoothstep(-0.88, 0.25, bank)), height, smoothstep(0.25, 1.6, bank))
	elif approach_kind in ["well", "terrace"]:
		height *= smoothstep(3.3, 5.7, (point * cottage.sign()).distance_to(WELL))
	if approach_kind in ["terrace", "sluice"]:
		var q := point * cottage.sign()
		var shelf := smoothstep(12.0, 14.0, q.y) * (1.0 - smoothstep(14.0, 16.0, q.y))
		height += 0.56 * shelf * smoothstep(10.8, 13.2, q.x) * (1.0 - smoothstep(17.0, 19.0, q.x))
	height -= (1.0 - smoothstep(-4.0, 1.0, pond_distance(point))) * 1.3
	# Beyond the hedge the land rises into a bowl of hills, or slips under the sea.
	var beyond := maxf(point.length() - edge + 3.0, 0.0)
	var rise: float = land["rim"] * (1.0 - exp(-pow(beyond, 1.4) * 0.012)) * (1.0 + _noise.get_noise_2dv(point * 1.7) * 0.6)
	if not land.has("open"):
		return SHAPE.grounds(self, point, height, rise, 0.0, village) if land.has("grounds") else height + rise * village
	# One side falls away, and leaves the view open.
	var open: Dictionary = land["open"]
	var aside := absf(rad_to_deg(angle_difference(point.angle(), deg_to_rad(open["toward"]))))
	var openness := 1.0 - smoothstep(open["width"] * 0.5 - 14.0, open["width"] * 0.5 + 8.0, aside)
	openness *= smoothstep(0.5, 15.0 if land.has("grounds") else 7.0, market_distance(point)) * smoothstep(0.5, 7.0, pond_distance(point))
	if land.has("grounds"):
		return SHAPE.grounds(self, point, height, rise, openness, village)
	var fall := village * smoothstep(open["start"], EDGE_RADIUS + 12.0, point.length()) * openness
	return height * (1.0 - fall) + rise * village * (1.0 - openness) - open["drop"] * fall


## Which of the grounds beyond the old wall this is, or "" for the garden everyone knows.
func ground_at(point: Vector2) -> String:
	if not land.has("grounds") or point.length() < EDGE_RADIUS:
		return ""
	var turn := rad_to_deg(point.angle())
	for id: String in land["grounds"]:
		var ground: Dictionary = land["grounds"][id]
		if fposmod(turn - ground["from"], 360.0) < ground["to"] - ground["from"]:
			return id
	return ""


## How far the garden reaches this way. "ledge" says between which angles it ends sooner, and where.
func edge_at(angle: float) -> float:
	if land.has("ledge"):
		var ledge: Array = land["ledge"]
		if fposmod(rad_to_deg(angle) - ledge[0], 360.0) < ledge[1] - ledge[0]:
			return ledge[2]
	return edge


## Above zero among the loose stones of a scree slope, as in ground.gdshader.
func stoniness(point: Vector2) -> float:
	if ground_at(point) != "scree":
		return 0.0
	var away := point.length()
	return sin(point.angle() * 41.0 + away * 0.35) + 0.6 * sin(point.angle() * 97.0 - away * 0.2) + 0.5


## How far it is to the nearest fence or row of rocks between two grounds.
func side_distance(point: Vector2) -> float:
	var nearest := INF
	for side: Array in land.get("sides", []):
		var way := Vector2.from_angle(deg_to_rad(side[0]))
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(point, way * EDGE_RADIUS, way * float(land["reach"]))))
	return nearest


## Whether this is on a boardwalk.
func is_on_boards(point: Vector2) -> bool:
	if not land.has("boards") or point.length() < EDGE_RADIUS - 10.0:
		return false
	for line in _boards:
		for i in line.size() - 1:
			if point.distance_to(Geometry2D.get_closest_point_to_segment(point, line[i], line[i + 1])) < BOARDS_HALF:
				return true
	return false


## Whether anyone can walk here without opening a gate first.
func is_free(point: Vector2) -> bool:
	var ground := ground_at(point)
	return ground == "" or land["grounds"][ground]["cost"] == 0


func _build_field() -> void:
	var resolution := size * FIELD_DETAIL
	var rows := []
	rows.resize(resolution)
	# Each row stands alone, so every core can help.
	var task := WorkerThreadPool.add_group_task(func(y: int) -> void: rows[y] = _field_row(y, resolution), resolution)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var values := PackedFloat32Array()
	for row: PackedFloat32Array in rows:
		values.append_array(row)
	field = Image.create_from_data(resolution, resolution, false, Image.FORMAT_RGBAF, values.to_byte_array())
	field.convert(Image.FORMAT_RGBAH)


func _field_row(y: int, resolution: int) -> PackedFloat32Array:
	var row := PackedFloat32Array()
	for x in resolution:
		var point := (Vector2(x, y) + Vector2(0.5, 0.5)) / FIELD_DETAIL - Vector2(half, half)
		var to_pond := pond_distance(point)
		# Only the water asks for the height, so the fine one is kept for the banks.
		var height := _raw_height(point) if to_pond < 3.0 or brook_distance(point) < 3.0 else height_at(point.x, point.y)
		row.append_array([path_distance(point), garden_distance(point), to_pond, height])
	return row
