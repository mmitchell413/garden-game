class_name Haunts
extends RefCounted
## Where wandering animals can walk, land, climb and hide in the garden that is drawn now.
## Everything here follows from the land, so all players' computers find the same places. What
## players build is left out of it: animals keep off the lawn and out of the beds.

## Posts to land on, where the open ground has no bough.
const POSTS := {
	"hollow": {
		"orchard": [Vector2(-53.4, -19.2), Vector2(-59.8, 2.4), Vector2(-41.4, -43.2)],
		"meadow": [Vector2(46.6, -8.4), Vector2(54.6, -24.6), Vector2(50.4, 21.6), Vector2(44.4, -40.0)],
	},
	"prairie": {
		"posts": [Vector2(31.0, -6.0), Vector2(27.0, 24.0), Vector2(-9.0, 36.0), Vector2(-31.0, 14.0), Vector2(-30.0, -24.0), Vector2(6.0, -35.0)],
		"tallgrass": [Vector2(49.0, -29.0), Vector2(55.0, -6.5), Vector2(60.0, 13.0), Vector2(49.5, 29.0), Vector2(33.0, 53.0)],
		"hill": [Vector2(-22.0, -52.0), Vector2(-4.0, -61.0), Vector2(-24.0, -60.0), Vector2(6.0, -53.0), Vector2(-15.0, -48.5)],
	},
	"seaside": {
		"posts": [Vector2(50.5, -22.0), Vector2(57.0, -10.5), Vector2(58.5, 7.0), Vector2(51.5, 14.5), Vector2(43.5, -28.5)],
	},
	"lagoon": {
		"posts": [Vector2(42.0, -14.5), Vector2(58.6, 2.2), Vector2(63.5, 14.5), Vector2(45.0, 27.5), Vector2(49.0, 10.5), Vector2(60.5, -8.5)],
		"mangrove_posts": [Vector2(4.0, -68.0), Vector2(12.5, -69.5), Vector2(-3.2, -65.0), Vector2(18.8, -47.6)],
	},
}
## Open water in the sea or a lake: the part of the garden that it lies in, and for some of it the
## middle and how far around that.
const WATERS := {"beach_sea": ["beach"], "reef_sea": ["reef"], "mangrove_sea": ["mangroves", Vector2(6.5, -58.0), 12.0],
	"mangrove_deep": ["mangroves", Vector2(7.6, -70.5), 7.0], "lake_sea": ["lake"]}
## One spot with a view, and how far around it they stay.
const LOOKOUTS := {"lookout": [Vector2(-10.6, 39.0), 4.5]}
## These parts of the garden are a beach, where animals go right down to the water. The number is
## how far above the sea it stays dry at high tide.
const SHORES := {"beach": 0.40, "reef": 0.14}
## The sand of a beach ends this far above the sea.
const SAND := 1.25
## Rocks this wide are worth climbing.
const CRAG := 1.15
const POST := preload("res://assets/models/oak_post.glb")
const POST_HEIGHT := 2.3
const THICKET := 4.6
const CELL := 1.3
## An animal keeps this far from walls and trunks.
const ROOM := 0.4
const BODY_HEIGHT := 0.8
const GRASS := Vector2(20.0, 41.0)
## Along the paths.
const BARE: Array[String] = ["path", "trail", "meadow_path"]
const VERGE := Vector2(0.8, 1.1)
const TRIES := 60
## The square of how far the leaves of a clump reach, for a clump of size 1.
const CLUMP := 1.7
## How wide the skirt of a fir spreads and how far it hangs down there, for a fir of size 1.
const SKIRT := Vector2(0.33, 0.40)
## How much of a glide may brush through boughs.
const MOST_HIDDEN := 0.13
## Boughs this low hide whoever stands under them.
const LOW_BOUGH := 0.9
## Whoever stands under the tips of the boughs is hidden too.
const BESIDE: Array[Vector3] = [Vector3.ZERO, Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, -0.8)]
## A trunk is worth climbing when this much of it is bare.
const BARE_TRUNK := 1.9
## How much room the largest bird needs to each side and upward.
const BIRD := Vector2(0.45, 1.4)
## Gates across the water that nobody can swim through.
const SLUICES := {"hollow": [Vector2(59.2, -14.2)]}

var map: MapData
var place_id := ""
var branches: Array[Vector3] = []
var rocks: Array[Vector3] = []
var flowers: Array[Vector3] = []
var trunks: Array[MeshInstance3D] = []
## Rough gray rocks with steep sides.
var crags: Array[MeshInstance3D] = []
## Kind of place -> tips of reeds and tops of posts.
var perches: Dictionary[String, Array] = {}
var _root: Node3D
var _streams: Dictionary[String, PackedVector2Array] = {}
var _gates: Array[Vector2] = []
## Patches of grass and ferns taller than most animals, as [middle, radius].
var _thickets: Array = []
## Which birds sit where and when today: for every perch a list of [from, to] in seconds.
var booked: Dictionary[Vector3i, Array] = {}
## Square metre -> the stones of the paths that touch it.
var _flagstones: Dictionary[Vector2i, Array] = {}
var _leaves: Array[Transform3D] = []
var _needles: Dictionary[MeshInstance3D, Transform3D] = {}
var _boughs: Dictionary[MeshInstance3D, Array] = {}
static var _shapes: Dictionary[Mesh, TriangleMesh] = {}


func build(root: Node3D, from: MapData, place: String, foliage: Foliage, scenery: Scenery, extra_trunks: Array[MeshInstance3D], thickets: Array, seats: Array[Vector3]) -> void:
	_root = root
	map = from
	place_id = place
	branches = foliage.branches
	rocks.assign(scenery.rocks.filter(func(rock: Vector3) -> bool: return flat(rock).length() < MapData.EDGE_RADIUS))
	flowers.assign(scenery.flower_tips.filter(func(tip: Vector3) -> bool: return flat(tip).length() < MapData.EDGE_RADIUS - 2.0))
	# Among the tall spikes nobody would see a ladybug.
	var open := flowers.filter(func(tip: Vector3) -> bool: return not scenery.spires.any(func(foot: Vector3) -> bool: return flat(foot).distance_to(flat(tip)) < 0.85))
	if open.size() >= 8:
		flowers.assign(open)
	trunks.assign(foliage.trunks.filter(func(wood: MeshInstance3D) -> bool: return is_inside(flat(wood.global_position))))
	trunks.append_array(extra_trunks)
	crags.assign(scenery.crags)
	perches.clear()
	_boughs.clear()
	_streams.clear()
	_thickets = thickets.duplicate()
	_flagstones.clear()
	_add_flagstones(scenery.flagstones)
	_leaves = foliage.clumps.duplicate()
	_needles.clear()
	for wood in foliage.needles:
		_needles[wood] = foliage.needles[wood].affine_inverse()
	for wood in extra_trunks:
		var crown := wood.get_parent().get_node_or_null(^"Leaves") as Foliage
		if crown:
			for clump in crown.clumps:
				_leaves.append(crown.global_transform * clump)
	for i in _leaves.size():
		_leaves[i] = _leaves[i].affine_inverse()
	for ground: String in POSTS.get(place, {}):
		perches[ground] = []
		for spot: Vector2 in POSTS[place][ground]:
			_add_post(spot, ground)
	if place == "hollow":
		_add_reeds("meadow_reeds", "meadow", 9)
		for ground: String in ["orchard", "wood"]:
			_add_boughs(ground, 10)
	elif place == "prairie":
		for what: String in Market.GROUNDS.WORK[place].SPOTS:
			if what.begins_with("patch/"):
				_thickets.append([Market.GROUNDS.WORK[place].SPOTS[what][1], THICKET])
		_add_stems("stems", "milkweed")
	elif place == "mossy":
		for ground: String in ["gully", "glade", "giant"]:
			_add_boughs(ground, 9)
	elif place == "seaside":
		_add_boughs("olives", 12)
		_add_tall_grass("lavender_stems", _beside_rows(), 0.4)
	elif place == "alpine":
		perches["meadow_boughs"] = seats
		_add_reeds("lake_reeds", "lake", 9)
	elif place == "lagoon":
		_add_boughs("vanilla", 14, 3.0)
		perches["vanilla_flowers"] = seats


static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


func is_inside(point: Vector2) -> bool:
	return point.length() < _edge_at(point.angle()) - 1.5


## How far out the land goes. On an island people wade on past the shore.
func _edge_at(angle: float) -> float:
	return float(map.land["reach"]) if map.edge < MapData.EDGE_RADIUS and map.land.has("grounds") else map.edge_at(angle)


func _add_post(spot: Vector2, ground: String) -> void:
	var body := StaticBody3D.new()
	body.position = map.on_ground(spot)
	_root.add_child(body)
	var post := GardenKit.part(body, POST, GardenKit.Finish.JOINERY, Color("b58a5c"))
	var box := post.mesh.get_aabb()
	# One that stands in the sea is longer by as much as the water is deep.
	var tall := POST_HEIGHT * (1.0 + 0.08 * sin(spot.x)) + maxf(map.sea - body.position.y, 0.0)
	post.scale = Vector3(0.30 / box.size.x, (tall + 0.3) / box.size.y, 0.30 / box.size.z)
	post.position = Vector3(-box.get_center().x * post.scale.x, -box.position.y * post.scale.y - 0.3, -box.get_center().z * post.scale.z)
	post.rotation.y = 0.0
	body.rotation = Vector3(0.03 * sin(spot.y), spot.x, 0.04 * cos(spot.x))
	Props.add_box(body, Vector3(0.3, tall, 0.3), Vector3.UP * tall * 0.5)
	perches[ground].append(body.transform * Vector3(0, tall, 0))


## Old bare limbs that reach out under the leaves, where a bird can be seen. "higher" lifts them,
## for whoever hangs below one.
func _add_boughs(haunt: String, count: int, higher := 0.0) -> void:
	var limbs := FindMesh.new()
	var ground := ground_of(haunt)
	var found: Array = perches.get_or_add(haunt, [])
	for wood in trunks_in(haunt):
		if count <= 0:
			break
		if wood.has_meta(&"palm"):
			continue
		var foot := wood.global_position
		var from := atan2(-foot.z, -foot.x)
		var left := 1 if higher == 0.0 else 2
		for i in 60:
			var is_high := higher > 0.0 and left == 2
			var way := Vector3.RIGHT.rotated(Vector3.UP, -from + (i % 12) * 2.4)
			var length: float = [1.5, 1.8, 2.1, 1.5, 1.9][i / 12] * (1.25 if is_high else 1.0)
			var rise: float = [1.6, 1.4, 1.2, 1.0, 0.9][i / 12]
			var root := foot + Vector3.UP * (rise + (higher - 1.6 if is_high else 0.0))
			var seat := root + way * length + Vector3.UP * 0.6
			if not is_in_view(seat) or not has_room(wood, seat) or (higher == 0.0 and not map.is_dry(flat(seat))) or map.path_distance(flat(seat)) < 0.8 or map.ground_at(flat(seat)) != ground:
				continue
			found.append(Foliage.fork(limbs, root, way, length, Color("876044")))
			count -= 1
			left -= 1
			if left == 0:
				break
	if not limbs.is_empty():
		var part := MeshInstance3D.new()
		part.mesh = limbs.finish(GardenKit.painted(GardenKit.Finish.BARK, Color.WHITE))
		_root.add_child(part)


## Reed stems along the water, for damselflies.
func _add_reeds(haunt: String, ground: String, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var stems := FindMesh.new()
	perches[haunt] = []
	for i in count:
		var at := on_bank(ground, rng, 0.15)
		if not at.is_finite():
			continue
		for k in 5:
			var foot := map.on_ground(at + Vector2.from_angle(k * 2.4 + i) * 0.13 * sqrt(k))
			var lean := Vector3(sin(k * 1.7 + i), 0, cos(k * 2.3 + i)) * 0.16
			var tall := 0.95 + 0.16 * sin(k * 2.9 + i)
			var tip := foot + Vector3.UP * tall + lean
			stems.limb([foot - Vector3.UP * 0.1, foot + Vector3.UP * tall * 0.55 + lean * 0.35, tip], [0.022, 0.016, 0.007], Color("7e9a55"), Color("a9b665"))
			if k < 2:
				perches[haunt].append(tip - Vector3.UP * 0.04)
	if not stems.is_empty():
		var reeds := MeshInstance3D.new()
		reeds.mesh = stems.finish(PlantShapes.material())
		_root.add_child(reeds)


## Tall single stems with a head of seeds at the edge of the long grass, for whoever climbs, and
## a few milkweeds between them.
func _add_stems(haunt: String, milkweed: String) -> void:
	var stems := FindMesh.new()
	var found := []
	var weeds := []
	for thicket: Array in _thickets:
		var middle: Vector2 = thicket[0]
		# On the side that the path passes.
		var turn := (-middle).angle()
		for i in 7:
			var at := middle + Vector2.from_angle(turn + (i - 3) * 0.13) * (float(thicket[1]) + 0.35 + 0.22 * sin(i * 2.6))
			if not is_walkable(at, ground_of(haunt)) or map.path_distance(at) < 1.0:
				continue
			var foot := map.on_ground(at)
			var lean := Vector3(sin(i * 1.9 + middle.x), 0, cos(i * 2.7 + middle.y)) * 0.10
			if i in [2, 4]:
				weeds.append(_milkweed(stems, foot, lean * 0.6, i))
				continue
			var tip := foot + Vector3.UP * (1.15 + 0.14 * sin(i * 2.9)) + lean
			_grass_stem(stems, foot, tip, lean, i)
			found.append(tip + lean * 0.8 + Vector3.UP * 0.25)
	perches[haunt] = found
	perches[milkweed] = weeds
	if not stems.is_empty():
		var part := MeshInstance3D.new()
		part.mesh = stems.finish(PlantShapes.material())
		_root.add_child(part)


## Between the rows of lavender, a little way off the path.
func _beside_rows() -> PackedVector2Array:
	var spots := PackedVector2Array()
	var top := MapData.point_of(map.land["grounds"]["lavender"]["top"])
	for i in 40:
		var at := top + Vector2.from_angle(i * 2.4) * (5.0 + 1.75 * (i % 4))
		if map.path_distance(at) < 1.0 or map.path_distance(at) > 4.0 or spots.size() > 24 or spots.has(at):
			continue
		for k in 4:
			var beside := at + Vector2.from_angle(i + k * 1.6) * (0.45 + 0.12 * k)
			if is_walkable(beside, "lavender") and map.path_distance(beside) > 0.9:
				spots.append(beside)
	return spots


## Single stems of dry grass with a head of seeds, for whoever climbs.
func _add_tall_grass(haunt: String, spots: PackedVector2Array, higher := 0.0) -> void:
	var stems := FindMesh.new()
	var found := []
	for i in spots.size():
		var foot := map.on_ground(spots[i])
		var lean := Vector3(sin(i * 1.9), 0, cos(i * 2.7)) * 0.10
		var tip := foot + Vector3.UP * (1.15 + higher + 0.14 * sin(i * 2.9)) + lean
		_grass_stem(stems, foot, tip, lean, i)
		found.append(tip + lean * 0.8 + Vector3.UP * 0.25)
	perches[haunt] = found
	if not stems.is_empty():
		var part := MeshInstance3D.new()
		part.mesh = stems.finish(PlantShapes.material())
		_root.add_child(part)


static func _grass_stem(stems: FindMesh, foot: Vector3, tip: Vector3, lean: Vector3, i: int) -> void:
	stems.limb([foot - Vector3.UP * 0.1, foot + Vector3.UP * 0.6 + lean * 0.4, tip], [0.024, 0.018, 0.011], Color("8d9a55"), Color("b7a263"))
	for k in 3:
		stems.leaf(foot + Vector3.UP * (0.14 + 0.13 * k), i + k * 2.4, 0.95, -0.35, 0.42 - 0.06 * k, 0.03, [0.7, 1.0, 0.7, 0.05], Color("8d9a55"))
	stems.limb([tip - Vector3.UP * 0.03, tip + lean * 0.4 + Vector3.UP * 0.14, tip + lean * 0.8 + Vector3.UP * 0.25], [0.034, 0.042, 0.010], Color("a9824f"), Color("c8a468"))


## A thick stem with pairs of broad leaves and round heads of pink flowers.
static func _milkweed(mesh: FindMesh, foot: Vector3, lean: Vector3, seed_number: int) -> Vector3:
	var green := Color("86a066")
	var tip := foot + Vector3.UP * (1.18 + 0.06 * sin(seed_number * 2.0)) + lean
	mesh.limb([foot - Vector3.UP * 0.1, foot + Vector3.UP * 0.6 + lean * 0.4, tip], [0.034, 0.028, 0.018], green.darkened(0.12), green)
	for k in 5:
		for side in 2:
			mesh.leaf(foot.lerp(tip, 0.22 + 0.16 * k), seed_number + k * PI * 0.5 + side * PI, 0.55, 0.35, 0.36 - 0.03 * k, 0.13, [0.55, 1.0, 0.95, 0.10], green.lightened(0.05 * (k % 2)))
	for k in 3:
		var head := tip + Vector3(cos(k * 2.1 + seed_number), 0.5 + 0.2 * k, sin(k * 2.1 + seed_number)) * 0.09
		mesh.limb([tip - Vector3.UP * 0.05, head], [0.008, 0.006], green, green)
		for i in 14:
			var y := 1.0 - 2.0 * (i + 0.5) / 14.0
			var out := Vector3(sqrt(1.0 - y * y) * cos(i * 2.4), y, sqrt(1.0 - y * y) * sin(i * 2.4))
			mesh.limb([head, head + out * 0.055, head + out * 0.075], [0.005, 0.017, 0.006], Color("c98aa0"), Color("e3b3bd"))
	return tip


# --- Ground ---------------------------------------------------------------------------------------

## The part of the garden that a kind of place lies in, or "" for the old garden.
static func ground_of(haunt: String) -> String:
	return WATERS[haunt][0] if haunt in WATERS else Fauna.GATED.get(haunt, "")


## Whether an animal can stand here. Two parts of the garden never touch: a hedge runs between.
func is_walkable(point: Vector2, ground: String) -> bool:
	var is_dry := map.height_at(point.x, point.y) > map.sea + float(SHORES[ground]) if ground in SHORES else map.is_dry(point)
	if not is_inside(point) or not is_dry or map.ground_at(point) != ground:
		return false
	if absf(point.length() - MapData.EDGE_RADIUS) < 2.0 and map.land.has("grounds"):
		return false
	if map.pond_distance(point) < 0.5 or map.stream_distance(point) < 0.6 or MapData.garden_distance(point) < 1.8 or map.side_distance(point) < 1.6:
		return false
	if point.distance_to(map.cottage) < 5.0 or map.home_distance(point) < 4.2 or map.market_distance(point) < 0.6:
		return false
	return _is_clear(map.on_ground(point) + Vector3.UP * BODY_HEIGHT)


func _is_clear(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = ROOM
	query.shape = ball
	query.transform.origin = at
	query.collision_mask = Gnome.WORLD_LAYER
	return _root.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## A random spot to walk to in a kind of place, or INF when there is none.
func open_ground(haunt: String, rng: RandomNumberGenerator) -> Vector2:
	var ground := ground_of(haunt)
	if haunt.ends_with("_stream"):
		return on_bank(ground, rng, 0.8)
	if haunt in LOOKOUTS:
		for i in TRIES:
			var point: Vector2 = LOOKOUTS[haunt][0] + Vector2.from_angle(rng.randf() * TAU) * float(LOOKOUTS[haunt][1]) * sqrt(rng.randf())
			if fits(point, haunt):
				return point
		return Vector2.INF
	var span := GRASS if haunt != "rim" else Vector2(38.0, 43.0)
	var from := 0.0
	var to := 360.0
	if ground != "":
		from = map.land["grounds"][ground]["from"]
		to = map.land["grounds"][ground]["to"]
		span = Vector2(MapData.EDGE_RADIUS + (1.0 if ground in SHORES else 4.0), _edge_at(deg_to_rad((from + to) * 0.5)) - 4.0)
	for i in TRIES * (8 if haunt in BARE else 1):
		var point := Vector2.from_angle(deg_to_rad(rng.randf_range(from, to))) * rng.randf_range(span.x, span.y)
		if fits(point, haunt):
			return point
	return Vector2.INF


## Bare warm ground is along the paths, and the rest of the animals keep off them.
func fits(point: Vector2, haunt: String) -> bool:
	var far := map.path_distance(point)
	if is_thick(point) or (ground_of(haunt) in SHORES and map.height_at(point.x, point.y) > map.sea + SAND):
		return false
	return (far > VERGE.x and far < VERGE.y if haunt in BARE else far > 1.4) and is_walkable(point, ground_of(haunt))


## Whether tall grass, ferns or the lowest boughs of a fir would hide whoever stands here.
func is_thick(point: Vector2) -> bool:
	var above := map.on_ground(point) + Vector3.UP * LOW_BOUGH
	return BESIDE.any(func(way: Vector3) -> bool: return _is_in_needles(above + way)) or _is_overgrown(point)


func _is_overgrown(point: Vector2) -> bool:
	return _thickets.any(func(thicket: Array) -> bool: return point.distance_to(thicket[0]) < thicket[1])


## A spot beside running water in one of the grounds.
func on_bank(ground: String, rng: RandomNumberGenerator, away: float) -> Vector2:
	for i in TRIES:
		var at := along_stream(ground, rng.randf())
		if not at.is_finite():
			continue
		var line := map.streams[0]
		var way := Vector2.from_angle(rng.randf() * TAU)
		# Step out from the middle until the bank is reached.
		for step in 24:
			var point := at + way * step * 0.5
			if line.distance(point) >= away:
				if map.ground_at(point) == ground and is_inside(point) and map.path_distance(point) > 1.2 and (away < 0.5 or is_walkable(point, ground)):
					return point
				break
	return Vector2.INF


## The middle of the stream, this share of the way through one of the grounds.
func along_stream(ground: String, share: float) -> Vector2:
	var inside := stream_line(ground)
	return inside[mini(int(share * inside.size()), inside.size() - 1)] if not inside.is_empty() else Vector2.INF


## Points down the middle of the water in one of the grounds.
func stream_line(ground: String) -> PackedVector2Array:
	if _streams.has(ground):
		return _streams[ground]
	var inside := PackedVector2Array()
	if map.streams.is_empty():
		return inside
	var line := map.streams[0].line
	if line.size() == 1 and map.ground_at(line[0]) == ground:
		# A round lake.
		inside.append(line[0])
	for i in line.size() - 1:
		for k in 8:
			var point := line[i].lerp(line[i + 1], k / 8.0)
			if map.ground_at(point) == ground and is_inside(point) and point.length() > MapData.EDGE_RADIUS + 3.0:
				inside.append(point)
	_streams[ground] = inside
	return inside


## How high the water stands in one of the open waters.
func surface(haunt: String) -> float:
	return map.streams[0].level if haunt == "lake_sea" else map.sea


func depth_at(point: Vector2, haunt: String) -> float:
	return surface(haunt) - map.height_at(point.x, point.y)


## A spot in open water of about this depth, near another one if that is given, or INF.
func in_water(haunt: String, rng: RandomNumberGenerator, least: float, most: float, near := Vector2.INF, reach := 0.0) -> Vector2:
	var water: Array = WATERS[haunt]
	var ground: Dictionary = map.land["grounds"][water[0]]
	for i in TRIES * 6:
		var point := Vector2.from_angle(deg_to_rad(rng.randf_range(ground["from"], ground["to"]))) * rng.randf_range(MapData.EDGE_RADIUS + 1.0, _edge_at(deg_to_rad(ground["from"])))
		if near.is_finite():
			point = near + Vector2.from_angle(rng.randf() * TAU) * reach * sqrt(rng.randf_range(0.08, 1.0))
		elif water.size() > 1:
			point = water[1] + Vector2.from_angle(rng.randf() * TAU) * float(water[2]) * sqrt(rng.randf())
		elif haunt == "lake_sea":
			point = map.streams[0].line[0] + Vector2.from_angle(rng.randf() * TAU) * map.streams[0].width * sqrt(rng.randf())
		if is_wet(point, haunt, least, most):
			return point
	return Vector2.INF


func is_wet(point: Vector2, haunt: String, least: float, most: float) -> bool:
	var deep := depth_at(point, haunt)
	if deep < least or deep > most or map.ground_at(point) != WATERS[haunt][0] or map.path_distance(point) < 1.3 or _is_overgrown(point):
		return false
	if WATERS[haunt].size() > 1 and point.distance_to(WATERS[haunt][1]) > float(WATERS[haunt][2]) + 1.0:
		return false
	return point.length() < _edge_at(point.angle()) + 4.0 and _is_clear(Vector3(point.x, surface(haunt) + BODY_HEIGHT * 0.5, point.y))


func is_shut(point: Vector2) -> bool:
	if _gates.is_empty():
		for spot: Vector2 in SLUICES.get(place_id, []):
			# The gate stands in the middle of the water beside its spot.
			var line := map.streams[0].line
			var best := Vector2.INF
			for i in line.size() - 1:
				var near := Geometry2D.get_closest_point_to_segment(spot, line[i], line[i + 1])
				if near.distance_squared_to(spot) < best.distance_squared_to(spot):
					best = near
			_gates.append(best)
	return _gates.any(func(gate: Vector2) -> bool: return gate.distance_to(point) < 1.8)


## The edge of the pond, in the shallows.
func pond_edge(rng: RandomNumberGenerator, near := Vector2.INF) -> Vector2:
	for i in TRIES:
		var angle := rng.randf() * TAU
		if near.is_finite():
			angle = (near - map.pond).angle() + rng.randf_range(0.12, 0.35) * (1.0 if rng.randf() < 0.5 else -1.0)
		var point := map.pond + Vector2.from_angle(angle) * (map.pond_radius - 0.35)
		if _is_clear(map.on_ground(point) + Vector3.UP * 1.0):
			return point
	return Vector2.INF


## A map of where to walk around a place. One is made for each animal.
func paths_around(middle: Vector2, reach: float, ground: String) -> AStarGrid2D:
	var cell := CELL if reach < 14.0 else CELL * 1.4
	var grid := AStarGrid2D.new()
	var half := ceili(reach / cell)
	grid.region = Rect2i(-half, -half, half * 2 + 1, half * 2 + 1)
	grid.cell_size = Vector2.ONE * cell
	grid.offset = middle
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-half, half + 1):
		for y in range(-half, half + 1):
			var id := Vector2i(x, y)
			if not is_walkable(grid.get_point_position(id), ground):
				grid.set_point_solid(id)
	return grid


## A rounded walk over the ground from one spot to another, or nothing when there is no way.
func walk(grid: AStarGrid2D, from: Vector2, to: Vector2) -> PackedVector3Array:
	var start := _open_cell(grid, from)
	var end := _open_cell(grid, to)
	var found := PackedVector3Array()
	if start.x == 9999 or end.x == 9999:
		return found
	var line := grid.get_point_path(start, end)
	if line.is_empty():
		return found
	line = _straighten(grid, line)
	line[0] = from
	var last := grid.get_point_position(end)
	if grid.region.has_point(_cell(grid, to)) and not grid.is_point_solid(_cell(grid, to)) and map.is_dry(to):
		last = to
	if line.size() > 1:
		line[-1] = last
	elif from.distance_to(last) > 0.2:
		line.append(last)
	else:
		return found
	for pass_number in 3:
		line = _round_off(line)
	for point in line:
		found.append(map.on_ground(point))
	return found


static func _cell(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	return Vector2i(((point - grid.offset) / grid.cell_size).round())


static func _open_cell(grid: AStarGrid2D, point: Vector2) -> Vector2i:
	var middle := _cell(grid, point)
	var best := Vector2i(9999, 0)
	var nearest := INF
	for x in range(-2, 3):
		for y in range(-2, 3):
			var id := middle + Vector2i(x, y)
			if grid.region.has_point(id) and not grid.is_point_solid(id):
				var gap := grid.get_point_position(id).distance_squared_to(point)
				if gap < nearest:
					nearest = gap
					best = id
	return best


## Leaves out the corners of the grid that a straight walk can skip.
static func _straighten(grid: AStarGrid2D, line: PackedVector2Array) -> PackedVector2Array:
	var kept := PackedVector2Array([line[0]])
	var i := 0
	while i < line.size() - 1:
		var j := line.size() - 1
		while j > i + 1 and not _sees(grid, line[i], line[j]):
			j -= 1
		kept.append(line[j])
		i = j
	return kept


static func _sees(grid: AStarGrid2D, from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / (grid.cell_size.x * 0.4))
	for i in range(1, steps):
		if grid.is_point_solid(_cell(grid, from.lerp(to, float(i) / steps))):
			return false
	return true


static func _round_off(line: PackedVector2Array) -> PackedVector2Array:
	var eased := PackedVector2Array([line[0]])
	for i in line.size() - 1:
		eased.append(line[i].lerp(line[i + 1], 0.25))
		eased.append(line[i].lerp(line[i + 1], 0.75))
	eased.append(line[-1])
	return eased


## Remembers the stones of the paths by the square metre that they touch.
func _add_flagstones(stones: Array[Array]) -> void:
	for stone in stones:
		var box: AABB = (stone[0] as Transform3D) * (stone[1] as AABB)
		box = box.grow(0.1)
		for x in range(floori(box.position.x), floori(box.end.x) + 1):
			for z in range(floori(box.position.z), floori(box.end.z) + 1):
				_flagstones.get_or_add(Vector2i(x, z), []).append(stone)


## How far a stone of the path lifts whoever walks here, easing up over its edge.
func step_up(at: Vector3) -> float:
	var most := 0.0
	for stone: Array in _flagstones.get(Vector2i(floori(at.x), floori(at.z)), []):
		var box: AABB = stone[1]
		var from := (stone[0] as Transform3D).affine_inverse() * at - box.get_center()
		var out := Vector2(from.x / box.size.x, from.z / box.size.z).length() * 2.0
		most = maxf(most, box.end.y * smoothstep(1.12, 0.84, out))
	return most


func slope(at: Vector3, reach := 0.5) -> Vector3:
	return Vector3(map.height_at(at.x - reach, at.z) - map.height_at(at.x + reach, at.z), 2.0 * reach,
		map.height_at(at.x, at.z - reach) - map.height_at(at.x, at.z + reach)).normalized()


# --- Trees ----------------------------------------------------------------------------------------

func trunks_in(haunt: String) -> Array[MeshInstance3D]:
	if haunt == "crags":
		return crags.filter(func(rock: MeshInstance3D) -> bool: return map.ground_at(flat(rock.global_position)) == "scree")
	var ground := ground_of(haunt)
	var found: Array[MeshInstance3D] = []
	for wood in trunks:
		var at := flat(wood.global_position)
		if map.ground_at(at) == ground and (ground != "" or MapData.garden_distance(at) > 0.8) and bare_height(wood) > BARE_TRUNK:
			found.append(wood)
	return found


## How far up a trunk can be seen before the boughs of a fir hide it.
func bare_height(wood: MeshInstance3D) -> float:
	if not _needles.has(wood):
		return INF
	return (_needles[wood].affine_inverse() * Vector3.ZERO).y - wood.global_position.y - 0.7


## Whether a glide stays under the boughs of the firs and clear of the ground.
func is_open_air(line: PackedVector3Array) -> bool:
	var hidden := 0
	for point in line:
		if point.y < map.height_at(point.x, point.z) + 0.5:
			return false
		hidden += int(_is_in_needles(point))
	return hidden <= line.size() * MOST_HIDDEN


func _is_in_needles(at: Vector3) -> bool:
	for wood in _needles:
		var local := _needles[wood] * at
		var far := Vector2(local.x, local.z).length()
		if local.y < 1.0 and far < SKIRT.x * (1.0 - maxf(local.y, 0.0)) and local.y > -0.02 - SKIRT.y * far:
			return true
	return false


static func _shape(mesh: Mesh) -> TriangleMesh:
	if not _shapes.has(mesh):
		_shapes[mesh] = mesh.generate_triangle_mesh()
	return _shapes[mesh]


static func hit(wood: MeshInstance3D, from: Vector3, way: Vector3) -> Dictionary:
	var inverse := wood.global_transform.affine_inverse()
	var found := _shape(wood.mesh).intersect_ray(inverse * from, (inverse.basis * way).normalized())
	if found.is_empty():
		return {}
	return {"at": wood.global_transform * (found["position"] as Vector3), "out": (wood.global_transform.basis.inverse().transposed() * (found["normal"] as Vector3)).normalized()}


## The bark at this height, seen from this side.
static func bark(wood: MeshInstance3D, height: float, turn: float) -> Dictionary:
	var foot := wood.global_position
	var way := Vector3(cos(turn), 0, sin(turn))
	var axis := foot + Vector3.UP * height
	# A trunk may lean, so aim at where its middle is.
	var a := hit(wood, axis + way * 3.0, -way)
	if a.is_empty():
		return {}
	var out: Vector3 = a["out"]
	if wood.has_meta(&"crag"):
		return a if out.y < 0.75 and out.y > -0.3 else {}
	out = Vector3(out.x, 0, out.z).normalized()
	a["out"] = out if out.dot(way) > 0.2 else way
	return a


## Places to sit on the lower limbs of a tree, out from the trunk.
func boughs(wood: MeshInstance3D) -> Array:
	if _boughs.has(wood):
		return _boughs[wood]
	var found := []
	var foot := wood.global_position
	var tall := wood.mesh.get_aabb().end.y * wood.global_basis.get_scale().y
	for i in 28:
		var way := Vector3(cos(i * TAU / 28.0), 0, sin(i * TAU / 28.0))
		for reach: float in [0.10, 0.15, 0.20, 0.26]:
			var spot := hit(wood, foot + way * tall * reach + Vector3.UP * minf(tall * 0.8, 6.0), Vector3.DOWN)
			if spot.is_empty() or (spot["out"] as Vector3).y < 0.72:
				continue
			var height := (spot["at"] as Vector3).y - foot.y
			if height > 1.5 and height < 5.5 and has_room(wood, spot["at"]) and is_in_view(spot["at"]) and found.all(func(other: Vector3) -> bool: return other.distance_to(spot["at"]) > 0.8):
				found.append(spot["at"])
	_boughs[wood] = found
	return found


## Whether the head of a bird on this bough is out of the leaves.
func is_in_view(at: Vector3) -> bool:
	if _is_in_needles(at + Vector3.UP * 0.8) or _is_in_needles(at + Vector3.UP * 0.35):
		return false
	return not _leaves.any(func(clump: Transform3D) -> bool: return (clump * (at + Vector3.UP * 0.8)).length_squared() < CLUMP or (clump * (at + Vector3.UP * 0.35)).length_squared() < CLUMP)


## Whether a bird can sit here with none of the tree's other limbs in its feathers.
static func has_room(wood: MeshInstance3D, at: Vector3) -> bool:
	if not _is_free(wood, at + Vector3.UP * 0.12, Vector3.UP, BIRD.y):
		return false
	for up: float in [0.35, 0.7, 1.05]:
		for i in 8:
			if not _is_free(wood, at + Vector3.UP * up, Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0), BIRD.x):
				return false
	return true


static func _is_free(wood: MeshInstance3D, from: Vector3, way: Vector3, reach: float) -> bool:
	var spot := hit(wood, from, way)
	return spot.is_empty() or from.distance_to(spot["at"]) > reach


## Everything a bird can land on in a kind of place.
func landings(haunt: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	match haunt:
		"branches":
			found.assign(branches.filter(func(seat: Vector3) -> bool: return _needles.is_empty() or is_in_view(seat)))
		"flowers":
			found.assign(flowers)
		"rocks":
			found.assign(rocks.filter(func(rock: Vector3) -> bool: return rock.y > map.height_at(rock.x, rock.z) + 0.45))
		_:
			found.assign(perches.get(haunt, []))
			if haunt in ["orchard", "wood", "olives", "vanilla"]:
				for wood in trunks_in(haunt):
					found.append_array(boughs(wood))
	return found


static func _key(perch: Vector3) -> Vector3i:
	return Vector3i((perch * 4.0).round())


func book(perch: Vector3, from: float, to: float) -> void:
	booked.get_or_add(_key(perch), []).append([from, to, perch])


## The seconds from now until somebody else comes to a perch: 0 while it is taken.
func free_for(perch: Vector3, now: float) -> float:
	var free := INF
	for stay: Array in booked.get(_key(perch), []):
		if stay[1] > now:
			free = minf(free, maxf(stay[0] - now, 0.0))
	return free


## Whether nobody else stands within "room" of a place in the next while.
func is_clear(place: Vector3, room: float, from: float, to: float) -> bool:
	for stays: Array in booked.values():
		for stay: Array in stays:
			if stay[0] < to and stay[1] > from and place.distance_to(stay[2]) < room:
				return false
	return true


## Whether nothing solid stands between two places in the air.
func sees(from: Vector3, to: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, to, Gnome.WORLD_LAYER)
	return _root.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
