class_name Foliage
extends Node3D
## Trees, bushes and the boundary hedge, with shared meshes grouped by area.

const LIMESTONE := preload("res://assets/models/landmarks/limestone.glb")
const GRANITE := preload("res://assets/models/landmarks/granite.glb")
const FOLIAGE_SHADER := preload("res://shaders/foliage.gdshader")
const OAK_MODEL := preload("res://assets/models/woodland/oak.glb")
const OLIVE_MODEL := preload("res://assets/models/woodland/olive.glb")
const PALM_MODEL := preload("res://assets/models/woodland/palm.glb")
const CROWN_MODEL := preload("res://assets/models/woodland/crown.glb")
const SILVER_MODEL := preload("res://assets/models/woodland/silver.glb")
const SHRUB_MODEL := preload("res://assets/models/woodland/shrub.glb")
const HEDGE_MODEL := preload("res://assets/models/woodland/hedge.glb")
const FIR_MODELS: Array[PackedScene] = [preload("res://assets/models/woodland/fir_full.glb"),
	preload("res://assets/models/woodland/fir_slim.glb"), preload("res://assets/models/woodland/fir_old.glb")]
const FIR_TRUNK := preload("res://assets/models/woodland/fir_trunk.glb")
const PINE_MODELS: Array[PackedScene] = [preload("res://assets/models/woodland/pine_full.glb"),
	preload("res://assets/models/woodland/pine_wide.glb"), preload("res://assets/models/woodland/pine_old.glb")]
const PINE_TRUNK := preload("res://assets/models/woodland/pine_trunk.glb")
const CYPRESS_MODELS: Array[PackedScene] = [preload("res://assets/models/woodland/cypress_slim.glb"),
	preload("res://assets/models/woodland/cypress_full.glb")]
## Lighter shapes for the woods that nobody walks up to.
const FAR_FIRS: Array[PackedScene] = [preload("res://assets/models/woodland/fir_far.glb"), preload("res://assets/models/woodland/fir_far_slim.glb")]
const FAR_PINES: Array[PackedScene] = [preload("res://assets/models/woodland/pine_far.glb"), preload("res://assets/models/woodland/pine_far_wide.glb")]
const FAR_CYPRESSES: Array[PackedScene] = [preload("res://assets/models/woodland/cypress_far.glb")]
const FROND_MODEL := preload("res://assets/models/woodland/frond.glb")
const MODELS := preload("res://src/world/find_model.gd")
const MANGROVE_GREENS: Array[Color] = [Color("6f8f4a"), Color("7f9a4c"), Color("658550")]
const EVERGREEN := Color(0, 0, 0, 0)
const AREA := 16.0
const TREE_GREENS: Array[Color] = [Color("79964a"), Color("93a950"), Color("738d46"), Color("a5af52")]
const HEDGE_GREENS: Array[Color] = [Color("527f4b"), Color("648d4e"), Color("496e4b")]
const CYPRESS := Color("435f4c")

const BARK := Color("8d6b50")
const FIR := Color("3f6a54")
const PINE := Color("547552")
const OLIVE := Color("849d84")
const PALM := Color("619656")

class Cluster:
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	var habits: Array[Color] = []


var branches: Array[Vector3] = []
## The wood of every tree near enough to climb, for woodpeckers and squirrels.
var trunks: Array[MeshInstance3D] = []
## Where each clump of leaves is, as the pose of a ball of radius 1.
var clumps: Array[Transform3D] = []
## The needles of each fir and pine, as wide as it is tall in its own measure.
var needles: Dictionary[MeshInstance3D, Transform3D] = {}
var _map: MapData
var _groups: Dictionary[PackedScene, Cluster] = {}
var _low_leaves := Cluster.new()
var _rng := RandomNumberGenerator.new()
static var _leaves: Dictionary[bool, ShaderMaterial] = {}


func build(map: MapData) -> void:
	_map = map
	_rng.seed = 23
	var boughs := FindMesh.new()
	for tree: Array in map.land["trees"]:
		if map.home_distance(MapData.point_of(tree)) < 4.8:
			continue
		var at := map.on_ground(MapData.point_of(tree))
		var in_blossom: bool = tree.size() > 3 and tree[3] == 1.0
		var kind := str(tree[4]) if tree.size() > 4 else str(map.land.get("tree", ""))
		var lean := Vector3.ZERO
		match kind:
			"fir", "pine":
				_add_conifer(at, tree[2], kind == "pine")
			"olive":
				_add_olive(at, tree[2])
			"cypress":
				_add_body(at, tree[2] * 0.1, tree[2])
				_add_cypress(at, tree[2] * 1.25)
			"palm":
				lean = _add_palm(at, tree[2])
			"mangrove":
				_add_mangrove(at, tree[2])
			_:
				_add_tree(at, tree[2], in_blossom)
		if kind != "cypress" and MapData.point_of(tree).length() < MapData.EDGE_RADIUS - 2.0:
			_add_bough(boughs, at, tree[2], kind, lean)
		_understory(map, Vector2(at.x, at.z), tree[2])
	if not boughs.is_empty():
		var wood := MeshInstance3D.new()
		wood.mesh = boughs.finish(GardenKit.painted(GardenKit.Finish.BARK, Color.WHITE))
		add_child(wood)
	match map.land["edge"]:
		"hedge":
			_add_hedge()
		"rail":
			_add_rail_fence()
		"wall":
			_add_stone_wall()
		"rocks":
			_add_rocks()
	_add_woods(map.land.get("woods", ""))
	_add_bushes(map)
	for scene in _groups:
		_draw(_groups[scene], GardenKit.mesh(scene), leaves_for(scene))
	_groups.clear()
	if not _low_leaves.places.is_empty():
		_draw(_low_leaves, _shade_plant(), PlantShapes.material())
		_low_leaves = Cluster.new()


## Grow a low, forked limb toward the clearing. Its nearly level end leaves
## the bird in view even on the tallest evergreens. Keep the foliage seed intact.
func _add_bough(mesh: FindMesh, foot: Vector3, height: float, kind: String, lean: Vector3) -> void:
	var out := Vector3(-foot.x, 0, -foot.z).normalized().rotated(Vector3.UP, 0.46 * sin(foot.x))
	var length := clampf(0.24 * height, 1.45, 2.65)
	var rise := clampf(height * 0.29, 1.65, 2.45)
	var root := foot + (Vector3.UP + lean) * (rise - 0.55)
	branches.append(fork(mesh, root, out, length, Color("876044") if kind != "olive" else Color("938066")))


## A bare forked limb that starts inside a trunk. Returns where a bird sits on it.
static func fork(mesh: FindMesh, root: Vector3, out: Vector3, length: float, bark: Color) -> Vector3:
	var side := out.cross(Vector3.UP)
	var elbow := root + out * length * 0.52 + Vector3.UP * 0.44 + side * 0.09
	var rest := root + out * length + Vector3.UP * 0.55
	mesh.limb([root, elbow, rest, rest + out * 0.32 + Vector3.UP * 0.09], [0.16, 0.107, 0.052, 0.02], bark, bark.lightened(0.14))
	mesh.limb([elbow, elbow + out * 0.28 + side * 0.26, elbow + out * 0.42 + side * 0.48 + Vector3.UP * 0.22],
		[0.075, 0.046, 0.012], bark, bark.lightened(0.18))
	return rest + Vector3.UP * 0.05


## The paint for the leaves or needles of this model.
static func leaves_for(scene: PackedScene) -> ShaderMaterial:
	var has_needles := false
	for models: Array[PackedScene] in [FIR_MODELS, PINE_MODELS, CYPRESS_MODELS, FAR_FIRS, FAR_PINES, FAR_CYPRESSES]:
		has_needles = has_needles or scene in models
	if not _leaves.has(has_needles):
		var leaves := ShaderMaterial.new()
		leaves.shader = FOLIAGE_SHADER
		leaves.set_shader_parameter("needle", float(has_needles))
		_leaves[has_needles] = leaves
	return _leaves[has_needles]


func _place(scene: PackedScene, pose: Transform3D, tint: Color, habit := EVERGREEN) -> void:
	if not scene in FIR_MODELS + PINE_MODELS + FAR_FIRS + FAR_PINES:
		clumps.append(pose)
	if not _groups.has(scene):
		_groups[scene] = Cluster.new()
	var group := _groups[scene]
	group.places.append(pose)
	group.tints.append(tint)
	group.habits.append(habit)


func _trunk(scene: PackedScene, at: Vector3, height: float, turn := 0.0) -> MeshInstance3D:
	var wood := GardenKit.part(self, scene, GardenKit.Finish.BARK, Color.WHITE, at)
	wood.rotation.y = turn
	wood.set_instance_shader_parameter("flutter", 3.0)
	wood.scale = Vector3.ONE * height
	return wood


## Tiers of drooping boughs around a straight trunk. A pine is wider and bushier than a fir.
func _add_conifer(at: Vector3, height: float, is_pine: bool) -> void:
	_add_body(at, height * 0.05, height)
	var spin := _rng.randf()
	var basis := _conifer_pose(spin, height, 0.025)
	var tint := _needle_tint(PINE if is_pine else FIR, spin)
	var shape := floori(spin * 97.0) % 3
	var wood := _trunk(PINE_TRUNK if is_pine else FIR_TRUNK, at, height)
	wood.basis = basis
	trunks.append(wood)
	# The boughs catch most of the snow before it reaches the bark.
	wood.set_instance_shader_parameter("sheltered", 0.6)
	# Old trees have lost their lowest branches, so there is room to walk and to look below them.
	var clear := lerpf(0.14 if is_pine else 0.1, 0.24, smoothstep(12.0, 20.0, height))
	var crown := Transform3D(basis.scaled_local(Vector3(1.0, 1.02 - clear, 1.0)), at + basis.y * clear)
	needles[wood] = crown
	_place((PINE_MODELS if is_pine else FIR_MODELS)[shape], crown, tint)


## One of the many in the woods behind.
func _add_far_conifer(at: Vector3, height: float, tint: Color, is_pine := false) -> void:
	var spin := _rng.randf()
	var models := FAR_PINES if is_pine else FAR_FIRS
	_place(models[floori(spin * 97.0) % models.size()], Transform3D(_conifer_pose(spin, height, 0.04), at), _needle_tint(tint, spin))


## Turned, leaning a little, and wider or slimmer than its neighbors.
func _conifer_pose(spin: float, height: float, lean: float) -> Basis:
	var width := height * _rng.randf_range(0.84, 1.16)
	return Basis(Vector3.RIGHT.rotated(Vector3.UP, spin * 41.0), lean * sin(spin * 57.0)) \
		* Basis(Vector3.UP, spin * TAU).scaled_local(Vector3(width, height, width))


func _needle_tint(tint: Color, spin: float) -> Color:
	var warm := tint.lerp(Color("6c7f4a") if spin > 0.5 else Color("40685f"), absf(spin - 0.5) * 0.5)
	return warm.lightened(_rng.randf_range(0.0, 0.1))


## A short, twisted trunk under a silvery crown.
func _add_olive(at: Vector3, height: float) -> void:
	_add_body(at, height * 0.09, height)
	trunks.append(_trunk(OLIVE_MODEL, at, height, _rng.randf() * TAU))
	var crown := at + Vector3.UP * height * 0.72
	for i in 8:
		var out := Vector3(cos(i * 2.4), _rng.randf_range(-0.25, 0.4), sin(i * 2.4)) * height * _rng.randf_range(0.16, 0.27)
		_add_cluster(crown + out, height * _rng.randf_range(0.16, 0.21), OLIVE, EVERGREEN, SILVER_MODEL)


## A leaning trunk with a crown of long fronds and a few coconuts.
func _add_palm(at: Vector3, height: float) -> Vector3:
	_add_body(at, 0.35, height)
	var wood := _trunk(PALM_MODEL, at, height, _rng.randf() * TAU)
	wood.set_meta(&"palm", true)
	trunks.append(wood)
	wood.scale.x *= _rng.randf_range(0.83, 1.17)
	var from := wood.transform * Vector3(0.17, 1, 0)
	for i in 13:
		var turn := TAU * i / 13.0 + _rng.randf_range(-0.15, 0.15)
		var tilt := _rng.randf_range(-0.55, 0.35)
		var size := height * _rng.randf_range(0.42, 0.52)
		var pose := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt)
		_place(FROND_MODEL, Transform3D(pose.scaled(Vector3.ONE * size), from), PALM.lightened(_rng.randf_range(0.0, 0.14)))
	return wood.basis.x * 0.17 / height


## A spreading crown on a trunk that stands clear of the mud on arched roots.
func _add_mangrove(at: Vector3, height: float) -> void:
	_add_body(at, height * 0.05, height)
	var wood: Node3D = MODELS.build("mangrove_trunk")
	wood.position = at
	wood.rotation.y = _rng.randf() * TAU
	wood.scale = Vector3.ONE * height
	add_child(wood)
	trunks.append(wood.get_child(0))
	var tint: Color = MANGROVE_GREENS[_rng.randi() % MANGROVE_GREENS.size()]
	var crown := at + Vector3.UP * height * 0.8
	_add_cluster(crown + Vector3.UP * height * 0.07, height * 0.2, tint.lightened(0.05))
	for i in 7:
		var angle := TAU * i / 7.0 + _rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(angle), 0.0, sin(angle)) * height * _rng.randf_range(0.2, 0.33)
		_add_cluster(crown + out + Vector3.UP * height * _rng.randf_range(-0.12, 0.03), height * _rng.randf_range(0.12, 0.18), tint.darkened(0.05 * (i % 3)))


func _add_body(at: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = maxf(radius, 0.3) * 1.2
	cylinder.height = height * 0.6
	shape.shape = cylinder
	shape.position.y = height * 0.3
	body.add_child(shape)
	add_child(body)


func _add_tree(at: Vector3, height: float, in_blossom: bool) -> void:
	var trunk := StaticBody3D.new()
	trunk.position = at
	trunk.rotation.y = _rng.randf() * TAU
	add_child(trunk)
	var girth := height * 0.065
	var trunk_height := height * 0.55
	var wood := GardenKit.part(trunk, OAK_MODEL, GardenKit.Finish.BARK, Color.WHITE)
	wood.scale = Vector3.ONE * height
	trunks.append(wood)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = girth * 1.2
	cylinder.height = trunk_height
	shape.shape = cylinder
	shape.position.y = trunk_height / 2.0
	trunk.add_child(shape)

	var tint := TREE_GREENS[_rng.randi() % TREE_GREENS.size()]
	var habit := Color(1.0, _rng.randf(), 1.0 if in_blossom else 0.0, 1.0)
	var crown := at + Vector3(0.0, height * 0.74, 0.0)
	_add_cluster(crown, height * 0.27, tint, habit)
	for i in 6:
		var angle := TAU * i / 6.0 + _rng.randf_range(-0.3, 0.3)
		var reach := height * _rng.randf_range(0.195, 0.315)
		# Longer branches hang lower, with one side of each tree reaching for light.
		var rise := _rng.randf_range(-0.098, 0.115) + 0.091 * cos(angle + at.x)
		var offset := Vector3(cos(angle) * reach, height * (rise + 0.25) - reach, sin(angle) * reach)
		var shade := tint.darkened(clampf(-offset.y / height * 1.2, 0.0, 0.16))
		var radius := height * _rng.randf_range(0.14, 0.207)
		_add_cluster(crown + offset, radius, shade, habit)
		# Smaller sprays break the contour on opposite shoulders.
		# They share the parent bough's autumn and blossom timing.
		if i == 1 or i == 4:
			var spray := Vector3(cos(angle + 0.44), -0.33, sin(angle + 0.44))
			var axes := Basis(Vector3.UP, -angle).scaled_local(Vector3(0.76, 0.44, 0.56) * radius)
			_place(CROWN_MODEL, Transform3D(axes, crown + offset + spray * radius * 0.88), shade.lightened(0.032), habit)
	_add_cluster(crown + Vector3(0.07 * cos(at.x), 0.134, 0.07 * sin(at.z)) * height, height * 0.20, tint.lightened(0.045), habit)


func _add_hedge() -> void:
	var count := roundi(118 * _map.edge / MapData.EDGE_RADIUS)
	for i in count:
		var angle := TAU * i / count
		var point := Vector2.from_angle(angle) * (_map.edge_at(angle) + _rng.randf_range(-0.3, 0.9))
		var size := _rng.randf_range(1.47, 2.13) * (1.0 + 0.19 * sin(angle * 13.0) + 0.11 * sin(angle * 7.0))
		_add_cluster(_map.on_ground(point) + Vector3(0.0, size * 0.55, 0.0), size, HEDGE_GREENS[i % 3], EVERGREEN, HEDGE_MODEL)


## One hedge along these points, as for the old edge inside a bigger garden.
func build_hedge(map: MapData, points: PackedVector2Array) -> void:
	_map = map
	_rng.seed = 31
	for i in points.size():
		var size := _rng.randf_range(1.35, 1.8)
		_add_cluster(_map.on_ground(points[i]) + Vector3(0.0, size * 0.5, 0.0), size, HEDGE_GREENS[i % 3], EVERGREEN, HEDGE_MODEL)
	for scene in _groups:
		_draw(_groups[scene], GardenKit.mesh(scene), leaves_for(scene))
	_groups.clear()


## Leaves on wood that is drawn elsewhere, as [middle, radius, tint, habit]. "tall" draws them out
## upward.
func build_crowns(crowns: Array, scene := CROWN_MODEL, tall := 1.0) -> void:
	_rng.seed = 7
	for crown: Array in crowns:
		_add_cluster(crown[0], crown[1], crown[2], crown[3], scene)
		var last := _groups[scene].places.size() - 1
		_groups[scene].places[last].basis = Basis.from_scale(Vector3(1.0, tall, 1.0)) * _groups[scene].places[last].basis
	for group in _groups:
		_draw(_groups[group], GardenKit.mesh(group), leaves_for(group))
	_groups.clear()


## Split rails around the field.
func _add_rail_fence() -> void:
	var count := roundi(84 * _map.edge / MapData.EDGE_RADIUS)
	const POST := preload("res://assets/models/boundaries/field_post.glb")
	const RAIL := preload("res://assets/models/boundaries/field_rail.glb")
	var posts: Array[Transform3D] = []
	var rails: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in count:
		var from := _map.on_ground(Vector2.from_angle(TAU * i / count) * _map.edge)
		var to := _map.on_ground(Vector2.from_angle(TAU * (i + 1) / count) * _map.edge)
		var post := Basis(Vector3.UP, -TAU * i / count).scaled_local(Vector3(1.0, 1.5, 1.5))
		posts.append(Transform3D(post, from + Vector3.UP * 0.7))
		for height: float in [0.55, 1.15]:
			var span := to - from + Vector3.UP * _rng.randf_range(-0.08, 0.08)
			var turn := Basis(Quaternion(Vector3.RIGHT, span.normalized()))
			var center := from + Vector3.UP * height + span * 0.5
			rails.append(Transform3D(turn.scaled_local(Vector3(span.length(), 1.0, 1.0)), center))
			tints.append(Color.WHITE.darkened(_rng.randf() * 0.1))
	BoundaryKit.batch(self, POST, posts)
	BoundaryKit.batch(self, RAIL, rails, tints)


## Tips a stone so that a wall follows the slope it runs along.
static func lean_along(map: MapData, point: Vector2, along: Vector2) -> Basis:
	var run := map.on_ground(point + along * 0.6) - map.on_ground(point - along * 0.6)
	return Basis(Quaternion(Vector3(run.x, 0.0, run.z).normalized(), run.normalized()))


## A low wall of dry stones, where there is no water to stop anyone.
func _add_stone_wall() -> void:
	var stones: Array[Transform3D] = []
	var tints: Array[Color] = []
	const COUNT := 330
	for i in COUNT:
		var angle := TAU * i / COUNT
		var reach := _map.reach_towards(angle)
		if reach < _map.edge - 1.0:
			continue
		for row in range(-1 if _map.land.has("grounds") else 0, 3):
			var point := Vector2.from_angle(angle + row * TAU / COUNT * 0.5) * (reach + _rng.randf_range(-0.08, 0.08))
			var turn := Basis(Vector3.UP, -angle + _rng.randf_range(-0.12, 0.12))
			if _map.land.has("grounds"):
				turn = lean_along(_map, point, Vector2.from_angle(angle).orthogonal()) * turn
			stones.append(Transform3D(turn.scaled_local(Vector3(_rng.randf_range(0.5, 0.7), 0.42, _rng.randf_range(0.8, 1.05))), _map.on_ground(point) + Vector3.UP * (0.15 + row * 0.36)))
			tints.append(Color("d8c8a8").lerp(Color("b5a58a"), _rng.randf()))
	_draw_stone(LIMESTONE, stones, tints)


func _add_rocks() -> void:
	var stones: Array[Transform3D] = []
	var tints: Array[Color] = []
	var count := roundi(150 * _map.edge / MapData.EDGE_RADIUS)
	for i in count:
		var angle := TAU * i / count
		var point := Vector2.from_angle(angle) * (_map.edge_at(angle) + _rng.randf_range(-0.4, 1.6))
		var size := _rng.randf_range(1.0, 2.4)
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))
		stones.append(Transform3D(turn.scaled_local(Vector3(1.2, 0.85, 1.0) * size), _map.on_ground(point) + Vector3.UP * size * 0.15))
		tints.append(Color("a7a5ad").lerp(Color("85868f"), _rng.randf()))
	_draw_stone(GRANITE, stones, tints)


## A row of boulders along these points, as for the old edge inside a bigger garden.
func build_rocks(map: MapData, points: PackedVector2Array) -> void:
	_map = map
	_rng.seed = 23
	var stones: Array[Transform3D] = []
	var tints: Array[Color] = []
	for point in points:
		var size := _rng.randf_range(1.15, 1.75)
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))
		stones.append(Transform3D(turn.scaled_local(Vector3(1.2, 0.85, 1.0) * size), _map.on_ground(point) + Vector3.UP * size * 0.15))
		tints.append(Color("a7a5ad").lerp(Color("85868f"), _rng.randf()))
	_draw_stone(GRANITE, stones, tints)


func _draw_stone(scene: PackedScene, poses: Array[Transform3D], tints: Array[Color]) -> void:
	if poses.is_empty():
		return
	var group := Props.draw_many(self, GardenKit.mesh(scene), Color.WHITE, poses, tints)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://shaders/boundary.gdshader")
	group.material_override = stone


## Woods on the hills behind, so the edge of the world never shows.
func _add_woods(kind: String) -> void:
	# A bigger garden pushes them out, and needs more of them to close the ring.
	var out := _map.edge - MapData.EDGE_RADIUS
	var more := _map.edge / MapData.EDGE_RADIUS
	match kind:
		"fir":
			for i in roundi(230 * more):
				var point := Vector2.from_angle(TAU * i / roundi(230 * more)) * (_rng.randf_range(48.5, 61.0) + out)
				# Groves rise and dip, so the skyline is no row of teeth.
				var grove := 0.86 + 0.2 * sin(i * 0.23) + 0.1 * sin(i * 0.61 + 2.0)
				_add_far_conifer(_map.on_ground(point) - Vector3.UP * 0.5, _rng.randf_range(14.0, 24.0) * grove, FIR.lerp(Color("5d8456"), _rng.randf() * 0.6))
		"pine":
			for i in roundi(170 * more):
				var point := Vector2.from_angle(TAU * i / roundi(170 * more)) * (_rng.randf_range(49.0, 62.0) + out)
				if _is_open(point):
					continue
				_add_far_conifer(_map.on_ground(point) - Vector3.UP * 0.5, _rng.randf_range(6.0, 13.0), PINE.lerp(FIR, _rng.randf()), true)
		"cypress":
			for i in 90:
				var point := Vector2.from_angle(_rng.randf() * TAU) * (_rng.randf_range(48.0, 61.0) + out)
				if _is_open(point) or not _map.is_dry(point):
					continue
				if i % 3 == 0:
					_add_cypress(_map.on_ground(point), _rng.randf_range(6.0, 11.0), FAR_CYPRESSES)
				else:
					var size := _rng.randf_range(1.6, 3.0)
					_add_cluster(_map.on_ground(point) + Vector3.UP * size * 0.5, size, OLIVE.lerp(HEDGE_GREENS[0], _rng.randf() * 0.7))
		"":
			for i in roundi(90 * more):
				var point := Vector2.from_angle(TAU * (i + 0.39 * sin(i * 7.97)) / roundi(90 * more)) * (_rng.randf_range(50.0, 60.0) + out)
				# Vary the height in groves, leaving windows onto the distant pasture.
				var grove := smoothstep(-0.75, 0.85, sin(i * 0.56) + 0.45 * cos(i * 1.19))
				var size := _rng.randf_range(2.4, 4.0) * lerpf(0.34, 1.13, grove)
				var tint := TREE_GREENS[_rng.randi() % 4].darkened(0.18 - grove * 0.09)
				_add_cluster(_map.on_ground(point) + Vector3.UP * size * 0.34, size, tint,
					Color(1.0 if i % 3 else 0.0, _rng.randf(), 0.0, 0.0))
			# Slim cypresses break up the skyline.
			for i in 16:
				var point := Vector2.from_angle(TAU * i / 16.0 + _rng.randf_range(-0.12, 0.12)) * (_rng.randf_range(49.0, 56.0) + out)
				_add_cypress(_map.on_ground(point), _rng.randf_range(6.0, 10.0), FAR_CYPRESSES)


## Whether something tall here would block the view.
func _is_open(point: Vector2) -> bool:
	if not _map.land.has("open"):
		return false
	var open: Dictionary = _map.land["open"]
	return absf(angle_difference(point.angle(), deg_to_rad(open["toward"]))) < deg_to_rad(open["width"] * 0.5 + 6.0)


func _add_cypress(at: Vector3, height: float, models := CYPRESS_MODELS) -> void:
	var turn := at.x * 1.17 + at.z * 0.81
	var width := height * (1.0 + 0.15 * sin(turn))
	var basis := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, 0.045 * cos(turn))
	var tint := CYPRESS.lerp(Color("4f6b45"), 0.25 + 0.25 * sin(turn * 2.7))
	_place(models[absi(floori(turn * 97.0)) % models.size()], Transform3D(basis.scaled_local(Vector3(width, height, width)),
		at - Vector3.UP * height * 0.012), tint)


func _add_bushes(map: MapData) -> void:
	for pair: Array in map.land["bushes"]:
		var spot := MapData.point_of(pair)
		if not map.is_dry(spot) or map.home_distance(spot) < 4.0 or map.stream_distance(spot) < 1.2 or map.path_distance(spot) < 1.52:
			continue
		_add_bush_body(map.on_ground(spot))
		for i in 3:
			var point := spot + Vector2.from_angle(TAU * i / 3.0 + _rng.randf()) * 0.6
			var size := _rng.randf_range(0.61, 1.0) * (1.18 if i == 0 else 0.93)
			_add_cluster(map.on_ground(point) + Vector3(0.0, size * 0.55, 0.0), size, HEDGE_GREENS[i % 3], EVERGREEN, SHRUB_MODEL)
			# Low, overlapping skirts inside the existing bush footprint.
			var skirt := spot + (point - spot).rotated(0.64) * 1.62
			var axes := Basis(Vector3.UP, i * 2.4).scaled_local(Vector3(0.52, 0.35, 0.43))
			_plant_skirt(axes, map.on_ground(skirt), HEDGE_GREENS[(i + 1) % 3])


# Small shade-loving clumps at the feet of the larger trees. Keep gaps
# between stands and leave the path, water and buildable lawn unobstructed.
func _understory(map: MapData, center: Vector2, height: float) -> void:
	var turn := center.x * 1.38 + center.y * 2.14
	for side in 2:
		var angle := turn + side * 2.15
		var spot := center + Vector2.from_angle(angle) * (height * 0.16)
		if not map.is_dry(spot) or map.pond_distance(spot) < 1.42 or map.path_distance(spot) < 2.28:
			continue
		if MapData.garden_distance(spot) < 1.42 or spot.distance_to(map.cottage) < MapData.COTTAGE_RADIUS:
			continue
		for i in 3:
			var foot := spot + Vector2.from_angle(angle + 1.39) * (i - 1) * 0.51
			var size := (0.51 if i == 1 else 0.32) * (1.0 + 0.19 * sin(turn + i))
			var axes := Basis(Vector3.UP, turn + i * 2.4).scaled_local(Vector3(1.27, 0.83, 1.0) * size)
			var tint := HEDGE_GREENS[(i + side) % 3].darkened(0.09)
			_plant_skirt(axes, map.on_ground(foot), tint)


func _plant_skirt(axes: Basis, foot: Vector3, tint: Color) -> void:
	_low_leaves.places.append(Transform3D(axes, foot - Vector3.UP * 0.024))
	_low_leaves.tints.append(tint)
	_low_leaves.habits.append(EVERGREEN)


# A low rosette of arching blades. Reuse the crop mesh's midrib, weather
# and reduced grid at distance instead of shrinking a whole woody shrub.
static func _shade_plant() -> ArrayMesh:
	var plant := PlantMesh.new()
	const OUTLINE: Array[float] = [0.056, 0.18, 0.85, 1.0, 0.79, 0.38, 0.015]
	for i in 11:
		var turn := i * 2.4
		var heart := float(i) / 10.0
		var rise := lerpf(0.88, 1.55, heart)
		var fall := lerpf(-1.01, 0.63, heart) + 0.2 * cos(turn)
		var length := 1.09 + 0.13 * sin(turn * 1.33) - 0.24 * heart
		var color := Color("c8c39f").lerp(Color("fff5c6"), heart)
		plant.leaf(Vector3.ZERO, turn, rise, fall, length, length * 0.44, OUTLINE, color,
			{"cup": 0.31, "ruffle": 0.018, "sway": 0.19})
	return plant.finish(PlantShapes.material())


func _add_bush_body(at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.45
	cylinder.height = 3.0
	shape.shape = cylinder
	body.add_child(shape)
	add_child(body)


func _add_cluster(at: Vector3, radius: float, tint: Color, habit := EVERGREEN, scene := CROWN_MODEL) -> void:
	var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.24, 0.24), _rng.randf() * TAU, 0.0))
	var shape := sin(at.x * 2.3 + at.z * 1.1)
	var stretch := Vector3(1.12 + shape * 0.21, 0.91 - shape * 0.19, 1.02) if scene == CROWN_MODEL else Vector3(1.09 + shape * 0.13, 0.91 - shape * 0.13, 1.0)
	_place(scene, Transform3D(basis.scaled_local(stretch * radius), at), tint.lightened(_rng.randf_range(0.0, 0.10)), habit)


## Draws one leafy shape in many places. They are grouped by area, so the ones out of view,
## or out of a shadow's reach, are skipped.
func _draw(group: Cluster, mesh: Mesh, leaves: ShaderMaterial) -> void:
	var places := group.places
	var areas: Dictionary[Vector2i, PackedInt32Array] = {}
	for i in places.size():
		var at := places[i].origin
		var area := Vector2i(floori(at.x / AREA), floori(at.z / AREA))
		if not areas.has(area):
			areas[area] = PackedInt32Array()
		areas[area].append(i)
	for area in areas:
		var members := areas[area]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_colors = true
		multimesh.use_custom_data = true
		multimesh.mesh = mesh
		multimesh.instance_count = members.size()
		for i in members.size():
			multimesh.set_instance_transform(i, places[members[i]])
			multimesh.set_instance_color(i, group.tints[members[i]])
			multimesh.set_instance_custom_data(i, group.habits[members[i]])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		instance.material_override = leaves
		add_child(instance)
