class_name MapData
extends RefCounted
## The shape of one garden's land: ground height, paths, pond and garden lawn. See Place.
##
## Built only from fixed numbers and a seeded noise, so every player's computer makes the
## same land. One unit is roughly the height of a gnome. The lawn is alike everywhere.

## The ground is a square of SIZE x SIZE units centred on the origin.
const SIZE := 128
const HALF := SIZE / 2.0
## Players stay inside this circle unless the shore is nearer. The hedge stands on it.
const EDGE_RADIUS := 46.0
const GARDEN_HALF := Vector2(15.0, 11.0)
const COTTAGE_RADIUS := 5.0
const WATER_LEVEL := -0.35
const CANOE_TURN := 0.9
const SLOT := 0.8
## One square of the building grid, which is centered on the flat lawn.
const SQUARE := SLOT * Garden.SLOTS_PER_SQUARE
const GRID_HALF := Vector2(Layout.SQUARES) * SQUARE / 2.0
## How far a gnome can use a tool, measured from the eyes.
const REACH := 3.6
## From the middle of the cottage to where you stand to enter.
const TO_DOOR := 2.83
# Below the terrain, outside all outdoor interaction zones, within the co-op pose bounds.
const ROOM := Vector3(0, -25, 34)
# Separate floors let friends visit different houses at the same time.
const FLOORS := {"bramble": -35.0, "pip": -45.0, "burdock": -55.0, "wren": -65.0}
const BED := Vector3(-2.95, 0, -1.78)
const EXIT := Vector3(0, 0, 3.0)
const DISPLAYS: Array[Vector3] = [
	Vector3(-3.24, 0, 0.52), Vector3(-2.36, 0, 2.21),
	Vector3(-0.92, 0, -2.25), Vector3(1.05, 0, -2.25),
	Vector3(3.16, 0, -1.56), Vector3(3.16, 0, 1.44)]
var homes: Dictionary[String, Vector2] = {}
## Each lane runs from the doorstep to a junction on a main path.
var lanes: Dictionary[String, PackedVector2Array] = {}
const MAIL_REACH := 1.9
const MARKET_RADIUS := 6.6
const TALK_DISTANCE := 2.1
## From there to the neighbor behind the counter.
const TO_NEIGHBOR := 2.15
const FIELD_RESOLUTION := 256
const FAR := 16.0
## Land this far above the sea is dry enough for grass.
const BEACH := 1.1
## Past the edge there is room to paddle, where the land slips under the sea.
const PADDLING := 10.0

## Everything data/gardens.json says about this land.
var land := {}
# The crossing is authored in the positive quadrant, then reflected with the garden.
const CROSSING := Vector2(6.0, 14.22)
const WELL := Vector2(6.4, 19.6)
var approach_kind := ""
var has_brook := false
var edge := EDGE_RADIUS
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
const FISH_REACH := 2.65
var rod := Vector2.ZERO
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
## Height of the sea, or far below the land where there is none.
var sea := -INF

var orchard: Array[Transform3D] = []
var orchard_tints: Array[Color] = []
var heights := PackedFloat32Array()
## Distance fields for the shaders: R path, G garden lawn, B pond. A is the height.
var field: Image

var _noise := FastNoiseLite.new()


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
	# Set the stand just beside the path so the post doesn't obscure the cork.
	var bank := paths[1][-1]
	rod = bank + (pond - bank).normalized().orthogonal() * -0.92
	var approach := (paths[2][-2] - market).normalized()
	var verge := approach.orthogonal() * signf(approach.x * market.y)
	ribbon_rack = market + approach * 6.1 - verge * 2.86
	var face := market + approach * 7.4 - ribbon_rack
	rack_turn = atan2(face.x, face.y)
	# Keep the trail just off the paths, mirrored with the cottage in each garden.
	var side := cottage.sign()
	botanical = Vector2(12, -16) * side
	# Mirror the lanes with the main paths so the same landmarks guide visitors.
	_add_home("pip", Vector2(26, 4) * side, [
		Vector2(18, 12) * side, paths[0][1]])
	_add_home("burdock", Vector2(-1, 32) * side, [
		Vector2(0, 22) * side, paths[1][0].lerp(paths[1][1], 0.25)])
	_add_home("wren", Vector2(-20, -22) * side, [
		Vector2(-15, -16.5) * side, Vector2(-6, -15) * side, paths[2][0].lerp(paths[2][1], 0.7)])
	_add_home("bramble", Vector2(4, -31) * side, [
		Vector2(6.5, -25) * side, paths[2][1].lerp(paths[2][2], 0.55)])
	# A narrow spur leads from the market path to the old bell.
	paths.append(PackedVector2Array([paths[2][1].lerp(paths[2][2], 0.55), botanical]))
	keepsakes["bramble"] = point_of(land["barrow"]) + Vector2(0.9, 3.35) * side
	keepsakes["pip"] = paths[1][-2].lerp(rod, 0.5) + Vector2(1.12, -0.4) * side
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
	edge = land.get("shore", EDGE_RADIUS)
	sea = land.get("sea", -INF)
	_noise.seed = 4207
	_noise.frequency = 0.022
	_noise.fractal_octaves = 3
	var width := SIZE + 1
	heights.resize(width * width)
	for z in width:
		for x in width:
			heights[z * width + x] = _raw_height(Vector2(x - HALF, z - HALF))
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


func stream_distance(point: Vector2) -> float:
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
	for i in 24:
		var angle := TAU * i / 24.0 + rng.randf_range(-0.06, 0.06)
		var offset := rng.randf_range(54.0, 61.0)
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


func canoe_spot() -> Vector2:
	return Vector2.from_angle(0.35) * (reach_towards(0.35) - 3.5)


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


func path_distance(point: Vector2) -> float:
	var nearest := FAR
	for path in paths:
		for i in path.size() - 1:
			var closest := Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1])
			nearest = minf(nearest, point.distance_to(closest))
	# The market is trodden bare, like a path.
	return minf(nearest, maxf(market_distance(point) + 2.4, 0.0))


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


func _add_home(id: String, spot: Vector2, bends: PackedVector2Array) -> void:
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


## Whether grass and trees can stand here.
func is_dry(point: Vector2) -> bool:
	return height_at(point.x, point.y) > sea + BEACH and stream_distance(point) > 0.08


## Close enough to the round door to use it.
func is_at_tunnel(point: Vector2) -> bool:
	return point.distance_to(tunnel_stand) < TALK_DISTANCE


## How far out gnomes can walk in this direction: to the edge, or into the shallows.
func reach_towards(angle: float) -> float:
	var direction := Vector2.from_angle(angle)
	var reach := GARDEN_HALF.x
	var most := edge + PADDLING if land["rim"] < 0.0 else edge
	while reach < most and height_at(direction.x * reach, direction.y * reach) > sea - 0.2:
		reach += 0.5
	return minf(reach, most)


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
		var bank := stream_distance(point)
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
		return height + rise * village
	# One side falls away, and leaves the view open.
	var open: Dictionary = land["open"]
	var aside := absf(rad_to_deg(angle_difference(point.angle(), deg_to_rad(open["toward"]))))
	var openness := 1.0 - smoothstep(open["width"] * 0.5 - 14.0, open["width"] * 0.5 + 8.0, aside)
	openness *= smoothstep(0.5, 7.0, market_distance(point)) * smoothstep(0.5, 7.0, pond_distance(point))
	var fall := village * smoothstep(open["start"], EDGE_RADIUS + 12.0, point.length()) * openness
	return height * (1.0 - fall) + rise * village * (1.0 - openness) - open["drop"] * fall


func _build_field() -> void:
	field = Image.create_empty(FIELD_RESOLUTION, FIELD_RESOLUTION, false, Image.FORMAT_RGBAH)
	for y in FIELD_RESOLUTION:
		for x in FIELD_RESOLUTION:
			var point := (Vector2(x, y) + Vector2(0.5, 0.5)) * SIZE / FIELD_RESOLUTION - Vector2(HALF, HALF)
			field.set_pixel(x, y, Color(path_distance(point), garden_distance(point), pond_distance(point), _raw_height(point)))
