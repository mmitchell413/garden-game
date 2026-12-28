extends Node3D
## The parts of a bigger garden beyond its old edge that every garden has: the old wall, hedge or
## fence with its gates, and the motes where there is something to do. Each garden adds its own
## in src/world/grounds. See grounds.gd.

const GROUNDS := preload("res://src/garden/grounds.gd")
const MODELS := preload("res://src/world/find_model.gd")
const BOUNDARY := preload("res://shaders/boundary.gdshader")
const POST := preload("res://assets/models/boundaries/field_post.glb")
const RAIL := preload("res://assets/models/boundaries/field_rail.glb")
const STONE := Color("d8c8a8")
const OLD_STONE := Color("b5a58a")
const DRIFTWOOD := Color("9c8468")
const ROPE := Color("c9b48a")
const FLOATS: Array[Color] = [Color("c4704f"), Color("5f8f93"), Color("d6b25e")]
const MOTE := Color("fff2b8")
const NOTICE := 26.0
const GAP := 1.5
## How long one stone of a wall or one bay of a fence is.
const LENGTHS := {"wall": 1.1, "rail": 2.6, "hedge": 2.2, "rocks": 1.5, "none": 2.4}
const VIEWS := {
	"alpine": "res://src/world/grounds/alpine_view.gd",
	"hollow": "res://src/world/grounds/hollow_view.gd",
	"lagoon": "res://src/world/grounds/lagoon_view.gd",
	"mossy": "res://src/world/grounds/mossy_view.gd",
	"prairie": "res://src/world/grounds/prairie_view.gd",
	"seaside": "res://src/world/grounds/seaside_view.gd",
}

var _map: MapData
var _ground: ShaderMaterial
var _backdrop: Backdrop
var _kit: Dictionary
var _work: Script
var _rng := RandomNumberGenerator.new()
var _stones: Array[Transform3D] = []
var _tints: Array[Color] = []
var _posts: Array[Transform3D] = []
var _rails: Array[Transform3D] = []
var _hedge := PackedVector2Array()
var _rocks := PackedVector2Array()
var _rope: FindMesh
var _walls := StaticBody3D.new()
## The water of the streams and lakes beyond the old edge.
var waters: Array[ShaderMaterial] = []
## Where the gnomes stand, with 1 as the last number, or 0 where there is nobody.
var walkers := PackedVector4Array()
## Gate -> the grounds that must be open before it opens.
var _gates: Dictionary[Node3D, Array] = {}
var _marks: Dictionary[String, Node3D] = {}
var _shown := ""
var _time := 0.0


func build(map: MapData, ground: ShaderMaterial, backdrop: Backdrop) -> void:
	_map = map
	_ground = ground
	_backdrop = backdrop
	_kit = BoundaryKit.REGIONS[map.land["home"]]
	_work = GROUNDS.WORK[Place.here.id]
	_rng.seed = 77
	add_child(_walls)
	_add_old_edge()
	for side: Array in map.land["sides"]:
		_add_side(side)
	_furnish()
	_draw_stones()
	if not _posts.is_empty():
		BoundaryKit.batch(self, POST, _posts)
		BoundaryKit.batch(self, RAIL, _rails)
	if _rope:
		_rope.show_in(self)
	if not _hedge.is_empty():
		var hedge := Foliage.new()
		add_child(hedge)
		hedge.build_hedge(_map, _hedge)
	if not _rocks.is_empty():
		var rocks := Foliage.new()
		add_child(rocks)
		rocks.build_rocks(_map, _rocks)
	for what: String in _work.SPOTS:
		_add_mark(what, _mark_at(what), _mark_width(what))
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("market"):
			refresh())
	refresh()


## The turn that makes +Z look from one place toward another.
static func _toward(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


## The closest point of any path, which is where people come from.
func _nearest_walk(at: Vector2) -> Vector2:
	var best := Vector2.INF
	for walk in _map.paths:
		for i in walk.size() - 1:
			var closest := Geometry2D.get_closest_point_to_segment(at, walk[i], walk[i + 1])
			if at.distance_squared_to(closest) < at.distance_squared_to(best):
				best = closest
	return best


## Shows a model at a place, in the stead of the one before. "" clears the place.
func _welcome(home: Node3D, id: String, size: float) -> void:
	if home.get_meta("life", "") == id:
		return
	home.set_meta("life", id)
	for old in home.get_children():
		old.queue_free()
	if id == "":
		return
	var model := MODELS.build(id)
	model.scale = Vector3.ONE * size
	home.add_child(model)
	Paint.shelter(model)


## Freezes the water of the grounds with 1, and thaws it with 0.
func _set_ice(share: float) -> void:
	for finish in waters:
		finish.set_shader_parameter("iced", share)


# --- What each garden adds ------------------------------------------------------------------------

func _furnish() -> void:
	pass


## The wood of its trees, for the animals that climb them.
func trunks() -> Array[MeshInstance3D]:
	return []


## Where plants would hide an animal, as [middle, radius].
func thickets() -> Array:
	return []


## More places to land on: dead branches, or the tops of tall flowers.
func seats() -> Array[Vector3]:
	return []


## Everything that depends on the market book, the day and the hour.
func _show(_day: int, _hour: float, _market: Market) -> void:
	pass


## Changes whenever _show has to run again, apart from changes to the market book.
func _state() -> String:
	return "%d %d" % [Session.garden.market.nights, Session.clock.day]


func _animate(_delta: float) -> void:
	pass


func _spot(what: String) -> Vector2:
	return _work.SPOTS[what][1]


func _mark_at(what: String) -> Vector2:
	return _spot(what)


## How far from the middle of a spot its motes float.
func _mark_width(_what: String) -> float:
	return 0.9


# --- Walls and gates ----------------------------------------------------------------------------

func _add_old_edge() -> void:
	var gates := {}
	var free: Dictionary = {}
	for id: String in _map.land["grounds"]:
		var ground: Dictionary = _map.land["grounds"][id]
		if ground["cost"] == 0:
			free = ground
			continue
		gates[id] = deg_to_rad(ground["gate"])
		if _map.land["edge"] == "none":
			# Deep water parts the grounds, so each has a fence of its own.
			_add_run(deg_to_rad(ground["from"]), deg_to_rad(ground["to"]), [gates[id]])
	if _map.land["edge"] != "none":
		_add_run(deg_to_rad(free["to"]), deg_to_rad(free["from"] + 360.0), gates.values())
	for id: String in gates:
		_add_gate(Vector2.from_angle(gates[id]) * MapData.EDGE_RADIUS, gates[id], [id])


## The old edge between two angles. Whole runs from one gate to the next, so that no gap is left
## beside a post.
func _add_run(from: float, end: float, gates: Array) -> void:
	var beside := (GAP + 0.1) / MapData.EDGE_RADIUS
	var angles := gates.map(func(gate: float) -> float: return from + fposmod(gate - from, TAU))
	angles.sort()
	for gate: float in angles + [end + beside]:
		var to := gate - beside
		var count := roundi((to - from) * MapData.EDGE_RADIUS / LENGTHS[_map.land["edge"]])
		for i in count:
			var angle := lerpf(from, to, (i + 0.5) / count)
			_lay_edge(Vector2.from_angle(angle) * MapData.EDGE_RADIUS, angle, (to - from) * MapData.EDGE_RADIUS / count)
		from = gate + beside


func _add_side(side: Array) -> void:
	var angle := deg_to_rad(side[0])
	var out := Vector2.from_angle(angle)
	var reach := maxf(_map.edge_at(angle - 0.02), _map.edge_at(angle + 0.02)) + 3.0
	var runs := [Vector2(MapData.EDGE_RADIUS, GROUNDS.SIDE_GATE - GAP - 0.1), Vector2(GROUNDS.SIDE_GATE + GAP + 0.1, reach)] if side[3] else [Vector2(MapData.EDGE_RADIUS, reach)]
	for run: Vector2 in runs:
		var count := roundi((run.y - run.x) / LENGTHS[_map.land["edge"]])
		for i in count:
			_lay_edge(out * lerpf(run.x, run.y, (i + 0.5) / count), angle + PI / 2.0, (run.y - run.x) / count)
	if side[3]:
		_add_gate(out * GROUNDS.SIDE_GATE, angle + PI / 2.0, [side[1], side[2]])


## One length of the old edge, in the style of the garden. "angle" is the direction it faces.
func _lay_edge(point: Vector2, angle: float, length: float) -> void:
	var along := Vector2.from_angle(angle).orthogonal()
	match _map.land["edge"]:
		"wall":
			_lay_stones(point, angle, along, length)
		"rail":
			_lay_rails(point, angle, along, length)
		"hedge":
			_hedge.append(point)
		"rocks":
			_rocks.append(point)
		"none":
			_lay_rope(point, along, length)
	# Taller than it looks, so that nobody hops over from a slope.
	Props.add_box(_walls, Vector3(0.5, 4.4, length * 1.08), _map.on_ground(point) + Vector3.UP * 1.2, Basis(Vector3.UP, -angle))


func _lay_stones(point: Vector2, angle: float, along: Vector2, length: float) -> void:
	# One more row below fills the steps where the wall runs down a slope.
	for row in range(-1, 3):
		var at := point + along * (absi(row) % 2 - 0.5) * length * 0.4 + Vector2.from_angle(angle) * _rng.randf_range(-0.07, 0.07)
		var turn := Foliage.lean_along(_map, point, along) * Basis(Vector3.UP, -angle + _rng.randf_range(-0.1, 0.1))
		_stones.append(Transform3D(turn.scaled_local(Vector3(_rng.randf_range(0.5, 0.66), 0.43, length * _rng.randf_range(1.0, 1.2))), _map.on_ground(at) + Vector3.UP * (0.14 + row * 0.36)))
		_tints.append(STONE.lerp(OLD_STONE, _rng.randf()))


func _lay_rails(point: Vector2, angle: float, along: Vector2, length: float) -> void:
	var from := _map.on_ground(point - along * length / 2.0)
	var to := _map.on_ground(point + along * length / 2.0)
	_posts.append(Transform3D(Basis(Vector3.UP, -angle).scaled_local(Vector3(1.0, 1.5, 1.5)), from + Vector3.UP * 0.7))
	for height: float in [0.55, 1.15]:
		var span := to - from + Vector3.UP * _rng.randf_range(-0.05, 0.05)
		_rails.append(Transform3D(Basis(Quaternion(Vector3.RIGHT, span.normalized())).scaled_local(Vector3(span.length(), 1.0, 1.0)), from + Vector3.UP * height + span * 0.5))


## A net rope with floats between two posts, for a fence that stands in the water.
func _lay_rope(point: Vector2, along: Vector2, length: float) -> void:
	if not _rope:
		_rope = FindMesh.new()
	var from := _map.on_ground(point - along * length / 2.0)
	var to := _map.on_ground(point + along * length / 2.0)
	for foot: Vector3 in [from, to]:
		var lean := Vector3(_rng.randf_range(-0.05, 0.05), 0.0, _rng.randf_range(-0.05, 0.05))
		_rope.limb([foot + Vector3.DOWN * 0.4, foot + Vector3.UP * 0.7, foot + Vector3.UP * 1.5 + lean], [0.1, 0.09, 0.085], DRIFTWOOD, DRIFTWOOD.lightened(0.1), 1.0, Vector3.RIGHT, 10)
	for height: float in [0.62, 1.22]:
		var middle := (from + to) / 2.0 + Vector3.UP * (height - 0.16)
		_rope.limb([from + Vector3.UP * height, middle, to + Vector3.UP * height], [0.028, 0.028], ROPE, ROPE, 1.0, Vector3.UP, 8, 14)
		if height > 1.0:
			_rope.lump(middle, Vector3(0.12, 0.14, 0.12), FLOATS[_rng.randi() % FLOATS.size()], Color("e8dcc0"), 0.03)


## Grouped by direction, so that the walls behind your back are not drawn.
func _draw_stones() -> void:
	var stone := ShaderMaterial.new()
	stone.shader = BOUNDARY
	for part in 10:
		var poses: Array[Transform3D] = []
		var tints: Array[Color] = []
		for i in _stones.size():
			if int(fposmod(atan2(_stones[i].origin.z, _stones[i].origin.x), TAU) / TAU * 10.0) == part:
				poses.append(_stones[i])
				tints.append(_tints[i])
		if not poses.is_empty():
			Props.draw_many(self, GardenKit.mesh(Foliage.LIMESTONE), Color.WHITE, poses, tints).material_override = stone


## Two posts and a pair of little picket doors, which swing outward once the ground is open.
func _add_gate(point: Vector2, angle: float, grounds: Array) -> void:
	var gate := Node3D.new()
	gate.position = _map.on_ground(point)
	# The gate stands across its own X.
	gate.rotation.y = PI / 2.0 - angle
	add_child(gate)
	for side: float in [-1.0, 1.0]:
		var foot := gate.transform * Vector3(side * GAP, 0, 0)
		var low := _map.height_at(foot.x, foot.z) - gate.position.y
		GardenKit.part(gate, GardenKit.POST, GardenKit.Finish.JOINERY, Color("b98454"), Vector3(side * GAP, low + 0.65, 0), Vector3.ZERO, Vector3(0.3, 1.75, 0.3))
		Props.add_box(_walls, Vector3(0.5, 4.4, 0.5), foot + Vector3.UP * (low + 1.2))
		var door := AnimatableBody3D.new()
		door.name = "Left" if side < 0.0 else "Right"
		door.sync_to_physics = false
		door.position = Vector3(side * (GAP - 0.1), low * 0.5, 0)
		gate.add_child(door)
		var width := GAP - 0.14
		for i in 4:
			var tall := 1.15 + 0.06 * i
			var picket := GardenKit.part(door, _kit.picket, GardenKit.Finish.PICKET, Color.WHITE, Vector3(-side * width * (i + 0.6) / 4.0, 0.55, 0))
			picket.scale = Vector3(1.3, tall, 1.0)
		for height: float in [0.38, 0.86]:
			var bar := Paint.part(door, GardenKit.mesh(_kit.rail), Color.WHITE, Vector3(-side * width * 0.5, height, 0.03), Vector3.ZERO, Vector3(width, 0.9, 0.7))
			bar.material_override = PieceModel.painted_finish()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(width + 0.1, 3.4, 0.3)
		shape.shape = box
		shape.position = Vector3(-side * width * 0.5, 1.0, 0)
		door.add_child(shape)
	_gates[gate] = grounds


func _swing(gate: Node3D, is_open: bool, at_once: bool) -> void:
	for side: float in [-1.0, 1.0]:
		var door: Node3D = gate.get_node("Left" if side < 0.0 else "Right")
		# Nobody should be shoved about by a door on its way.
		(door.find_children("*", "CollisionShape3D", false, false)[0] as CollisionShape3D).set_deferred("disabled", is_open)
		var turn := side * 1.75 if is_open else 0.0
		if at_once or Settings.less_motion:
			door.rotation.y = turn
		elif not is_equal_approx(door.rotation.y, turn):
			door.create_tween().tween_property(door, "rotation:y", turn, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Shared parts ---------------------------------------------------------------------------------

func _draw_plants(mesh: Mesh, poses: Array[Transform3D], tints: Array[Color] = []) -> MultiMeshInstance3D:
	var group := Props.draw_many(self, mesh, Color.WHITE, poses, tints)
	group.material_override = PlantShapes.material()
	return group


## The mesh of a model that is a single plant, to draw many times over.
static func _mesh_of(id: String) -> Mesh:
	var model: Node3D = MODELS.build(id)
	var mesh := (model.get_child(-1) as MeshInstance3D).mesh
	model.free()
	return mesh


# --- What changes ---------------------------------------------------------------------------------

func _add_mark(id: String, point: Vector2, wide: float) -> void:
	var mark := Node3D.new()
	mark.position = _map.on_ground(point)
	add_child(mark)
	for i in 5:
		Paint.part(mark, Paint.ball(0.045), MOTE).material_override = Paint.toon(MOTE, MOTE, 0.9)
	mark.set_meta("wide", wide)
	_marks[id] = mark


## What is on show depends on the market book, the day and the hour.
func refresh() -> void:
	if _map != Place.here.map():
		return
	var market := Session.garden.market
	var hour := Session.clock.hour
	var day := Session.clock.day
	var place := Place.here
	var first := _shown == ""
	for gate in _gates:
		_swing(gate, _gates[gate].all(func(id: String) -> bool: return GROUNDS.is_open(place, id, market)), first)
	_show(day, hour, market)
	var open := GROUNDS.open_spots(place, market)
	for what in _marks:
		_marks[what].visible = Session.is_active() and what in open and _work.is_offered(what, day, hour, market) and not _work.is_done(what, day, hour, market)
	_shown = _state()


func _process(delta: float) -> void:
	if _map != Place.here.map():
		return
	if _state() != _shown:
		refresh()
	_animate(delta)
	if not Settings.less_motion:
		_time += delta
	var eye := get_viewport().get_camera_3d()
	for mark: Node3D in _marks.values():
		if not mark.visible:
			continue
		var is_near := eye != null and eye.global_position.distance_to(mark.global_position) < NOTICE
		for i in mark.get_child_count():
			var angle := _time * 0.7 + TAU * i / 5.0
			var mote := mark.get_child(i) as Node3D
			mote.visible = is_near
			mote.position = Vector3(cos(angle) * mark.get_meta("wide"), 1.1 + 0.28 * sin(angle * 2.0 + i), sin(angle) * mark.get_meta("wide"))
