extends Node3D
## The parts of a bigger garden beyond its old wall: the wall and its gates, the rock pools, the
## olive terraces, the lavender rows, and the sea that rises and falls. See grounds.gd.

const GROUNDS := preload("res://src/garden/grounds.gd")
const MODELS := preload("res://src/world/find_model.gd")
const WICKER := preload("res://assets/models/basket.glb")
const BOUNDARY := preload("res://shaders/boundary.gdshader")
const STONE := Color("d8c8a8")
const OLD_STONE := Color("b5a58a")
const MOTE := Color("fff2b8")
const NOTICE := 26.0
const GAP := 1.5
const STONE_LENGTH := 1.1
const BASKET_SIZE := 1.9
const POOL_SIZE := 2.2
## The hour can jump by a whole night, and the sea should not leap along with it.
const TIDE_SPEED := 1.5
## Where the side walls between two grounds have a gate, measured from the middle.
const SIDE_GATE := 56.0
## Side walls as [angle, the ground on each side, whether there is a gate].
const SIDES := [[28.0, "beach", "pools", true], [82.0, "pools", "olives", false], [202.0, "olives", "lavender", true], [302.0, "lavender", "beach", true]]

var _map: MapData
var _ground: ShaderMaterial
var _backdrop: Backdrop
var _kit: Dictionary
var _rng := RandomNumberGenerator.new()
var _stones: Array[Transform3D] = []
var _tints: Array[Color] = []
var _walls := StaticBody3D.new()
## Gate -> the grounds that must be open before it opens.
var _gates: Dictionary[Node3D, Array] = {}
var _pools: Array[Node3D] = []
var _bushes: Array[MultiMeshInstance3D] = []
var _marks: Dictionary[String, Node3D] = {}
var _fruit: Node3D
var _prunings: Node3D
var _shown := ""
var _time := 0.0
var _rise := INF


func build(map: MapData, ground: ShaderMaterial, backdrop: Backdrop) -> void:
	_map = map
	_ground = ground
	_backdrop = backdrop
	_kit = BoundaryKit.REGIONS[map.land["home"]]
	_rng.seed = 77
	add_child(_walls)
	_add_old_wall()
	for side: Array in SIDES:
		_add_side_wall(side)
	_add_terraces()
	_draw_stones()
	_add_shelf()
	_add_lavender()
	for i in GROUNDS.POOLS.size():
		var pool := Node3D.new()
		pool.position = map.on_ground(GROUNDS.POOLS[i])
		pool.rotation.y = _toward(GROUNDS.POOLS[i], Vector2.ZERO)
		add_child(pool)
		_pools.append(pool)
		_add_mark("pool/%d" % i, GROUNDS.POOLS[i], 1.7)
	for job: String in GROUNDS.JOBS:
		_add_mark(job, GROUNDS.JOBS[job], 0.9)
	var basket := GardenKit.part(self, WICKER, GardenKit.Finish.WICKER, Color.WHITE, map.on_ground(GROUNDS.JOBS["olives"]) + Vector3.UP * 0.32 * BASKET_SIZE)
	basket.scale = Vector3.ONE * BASKET_SIZE
	_fruit = Node3D.new()
	basket.add_child(_fruit)
	for i in 22:
		var at := Vector2.from_angle(i * 2.4) * 0.13 * sqrt(i / 22.0)
		Paint.part(_fruit, Paint.ball(0.038), Color("5b4a63") if i % 3 else Color("8a9a4c"), Vector3(at.x, -0.07 + 0.015 * (i % 3), at.y))
	_prunings = NodesView.make_material("wood")
	_prunings.position = map.on_ground(GROUNDS.JOBS["olives"] + Vector2(0.9, 0.3))
	_prunings.scale = Vector3.ONE * 1.6
	add_child(_prunings)
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("market"):
			refresh())
	refresh()


## The turn that makes +Z look from one place toward another.
static func _toward(from: Vector2, to: Vector2) -> float:
	return atan2(to.x - from.x, to.y - from.y)


# --- Walls and gates ----------------------------------------------------------------------------

func _add_old_wall() -> void:
	var gates := {}
	for id: String in _map.land["grounds"]:
		if _map.land["grounds"][id]["cost"] > 0:
			gates[id] = deg_to_rad(_map.land["grounds"][id]["gate"])
	# Whole runs of stones from one gate to the next, so that no gap is left beside a post.
	var beside := (GAP + 0.1) / MapData.EDGE_RADIUS
	var from := deg_to_rad(SIDES[0][0])
	var angles := gates.values()
	angles.sort()
	for gate: float in angles + [deg_to_rad(SIDES[-1][0]) + beside]:
		var to := gate - beside
		var count := roundi((to - from) * MapData.EDGE_RADIUS / STONE_LENGTH)
		for i in count:
			var angle := lerpf(from, to, (i + 0.5) / count)
			_lay_stones(Vector2.from_angle(angle) * MapData.EDGE_RADIUS, angle, (to - from) * MapData.EDGE_RADIUS / count)
		from = gate + beside
	for id: String in gates:
		_add_gate(Vector2.from_angle(gates[id]) * MapData.EDGE_RADIUS, gates[id], [id])


func _add_side_wall(side: Array) -> void:
	var angle := deg_to_rad(side[0])
	var out := Vector2.from_angle(angle)
	var reach := _map.edge + 3.0
	var runs := [Vector2(MapData.EDGE_RADIUS, SIDE_GATE - GAP - 0.1), Vector2(SIDE_GATE + GAP + 0.1, reach)] if side[3] else [Vector2(MapData.EDGE_RADIUS, reach)]
	for run: Vector2 in runs:
		var count := roundi((run.y - run.x) / STONE_LENGTH)
		for i in count:
			_lay_stones(out * lerpf(run.x, run.y, (i + 0.5) / count), angle + PI / 2.0, (run.y - run.x) / count)
	if side[3]:
		_add_gate(out * SIDE_GATE, angle + PI / 2.0, [side[1], side[2]])


## One length of dry-stone wall. "angle" is the direction the wall faces.
func _lay_stones(point: Vector2, angle: float, length: float) -> void:
	var along := Vector2.from_angle(angle).orthogonal()
	# One more row below fills the steps where the wall runs down a slope.
	for row in range(-1, 3):
		var at := point + along * (absi(row) % 2 - 0.5) * length * 0.4 + Vector2.from_angle(angle) * _rng.randf_range(-0.07, 0.07)
		var turn := Foliage.lean_along(_map, point, along) * Basis(Vector3.UP, -angle + _rng.randf_range(-0.1, 0.1))
		_stones.append(Transform3D(turn.scaled_local(Vector3(_rng.randf_range(0.5, 0.66), 0.43, length * _rng.randf_range(1.0, 1.2))), _map.on_ground(at) + Vector3.UP * (0.14 + row * 0.36)))
		_tints.append(STONE.lerp(OLD_STONE, _rng.randf()))
	# Taller than it looks, so that nobody hops over from a slope.
	Props.add_box(_walls, Vector3(0.5, 4.4, length * 1.08), _map.on_ground(point) + Vector3.UP * 1.2, Basis(Vector3.UP, -angle))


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
			GardenKit.part(door, _kit.rail, GardenKit.Finish.JOINERY, Color.WHITE, Vector3(-side * width * 0.5, height, 0.03), Vector3.ZERO, Vector3(width, 0.9, 0.7))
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


# --- What grows and lies there --------------------------------------------------------------------

## Dry-stone risers hold up each step, with a gap where the path climbs.
func _add_terraces() -> void:
	var olives: Dictionary = _map.land["grounds"]["olives"]
	for away: float in MapData.TERRACES:
		var from := deg_to_rad(olives["from"] + 9.0)
		var to := deg_to_rad(olives["to"] - 9.0)
		var count := roundi((to - from) * away / 1.3)
		for i in count:
			var angle := lerpf(from, to, (i + 0.5) / count)
			if absf(angle_difference(angle, deg_to_rad(olives["gate"]))) * away < 5.2:
				continue
			var out := Vector2.from_angle(angle)
			var low := _map.height_at(out.x * (away - 0.3), out.y * (away - 0.3))
			var high := _map.height_at(out.x * (away + 1.6), out.y * (away + 1.6))
			if high - low < 0.5:
				continue
			for row in 3:
				var at := out * (away + 0.35 + row * 0.1) + out.orthogonal() * (row % 2 - 0.5) * 0.5
				var turn := Basis(Vector3.UP, -angle + _rng.randf_range(-0.08, 0.08))
				_stones.append(Transform3D(turn.scaled_local(Vector3(0.62, 0.47, _rng.randf_range(1.3, 1.55))), Vector3(at.x, lerpf(low + 0.14, high - 0.2, row / 2.0), at.y)))
				_tints.append(STONE.lerp(OLD_STONE, _rng.randf()).darkened(0.08))
			var middle := out * (away + 0.75)
			Props.add_box(_walls, Vector3(1.2, high - low, 1.4), Vector3(middle.x, (low + high) / 2.0, middle.y), Basis(Vector3.UP, -angle))


## Rocks and weed on the shelf, and a line of weed along the beach where the last tide turned.
func _add_shelf() -> void:
	var weed: Array[Transform3D] = []
	var greens: Array[Color] = []
	var pools: Dictionary = _map.land["grounds"]["pools"]
	var is_clear := func(at: Vector2, gap: float) -> bool:
		return _map.path_distance(at) > gap and GROUNDS.POOLS.all(func(pool: Vector2) -> bool: return pool.distance_to(at) > gap + 1.0)
	for i in 34:
		var angle := deg_to_rad(_rng.randf_range(pools["from"] + 3.0, pools["to"] - 3.0))
		var at := Vector2.from_angle(angle) * _rng.randf_range(51.0, 71.0)
		var size := _rng.randf_range(0.35, 1.05)
		if not is_clear.call(at, 1.0 + size):
			continue
		var body := StaticBody3D.new()
		body.position = _map.on_ground(at)
		body.rotation.y = _rng.randf() * TAU
		add_child(body)
		GardenKit.part(body, MODELS.BANK, GardenKit.Finish.MASONRY, Color("d9cbb4").darkened(_rng.randf() * 0.14), Vector3.UP * size * 0.12, Vector3.ZERO, Vector3(1.4, 0.95, 1.1) * size)
		if size > 0.5:
			Props.add_box(body, Vector3(1.9, 0.9, 1.5) * size, Vector3.UP * size * 0.3)
	for i in 230:
		var on_shelf := i % 2 == 0
		var angle := deg_to_rad(_rng.randf_range(pools["from"] + 3.0, pools["to"] - 3.0) if on_shelf else _rng.randf_range(-55.0, 25.0))
		var at := Vector2.from_angle(angle) * (_rng.randf_range(51.0, 68.0) if on_shelf else 55.0 + 0.8 * sin(angle * 23.0) + _rng.randf_range(-0.4, 0.4))
		if not is_clear.call(at, 0.9):
			continue
		weed.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.1, 2.0)), _map.on_ground(at)))
		greens.append(Color.WHITE.darkened(_rng.randf() * 0.25))
	var strand := FindMesh.new()
	for i in 3:
		MODELS._strap(strand, Vector3(-0.2 + 0.12 * i, 0.02, -0.18), Vector3(-0.12 + 0.2 * i, 0.02, 0.2), 0.05)
	_draw_plants(strand.finish(PlantShapes.material()), weed, greens)


func _draw_plants(mesh: Mesh, poses: Array[Transform3D], tints: Array[Color] = []) -> MultiMeshInstance3D:
	var group := Props.draw_many(self, mesh, Color.WHITE, poses, tints)
	group.material_override = PlantShapes.material()
	return group


## Clipped rows round the hill. They flower in summer, and are silver-green for the rest of the year.
func _add_lavender() -> void:
	var top := MapData.point_of(_map.land["grounds"]["lavender"]["top"])
	var poses: Array[Transform3D] = []
	for ring in 5:
		var away := 4.2 + 1.75 * ring
		var count := roundi(TAU * away / 0.78)
		for i in count:
			var at := top + Vector2.from_angle(TAU * i / count) * away
			if _map.path_distance(at) < 1.25 or at.length() < MapData.EDGE_RADIUS + 1.4 or at.length() > _map.edge - 1.8 or _map.ground_at(at) != "lavender":
				continue
			if _map.land["trees"].any(func(tree: Array) -> bool: return MapData.point_of(tree).distance_to(at) < 1.4):
				continue
			poses.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.15, 1.5)), _map.on_ground(at)))
	for id: String in ["lavender_bush", "lavender_flowers"]:
		var model: Node3D = MODELS.build(id)
		_bushes.append(_draw_plants((model.get_child(0) as MeshInstance3D).mesh, poses))
		model.free()
	# A seat at the top, turned to the sea.
	var seat := StaticBody3D.new()
	seat.position = _map.on_ground(top + Vector2(-1.4, -0.6))
	seat.rotation.y = -PI / 2.0
	add_child(seat)
	GardenKit.part(seat, Landmark.BENCH, GardenKit.Finish.JOINERY, Color.WHITE)
	Props.add_box(seat, Vector3(2.4, 0.6, 0.9), Vector3(0.0, 0.3, 0.05))
	Props.add_box(seat, Vector3(2.4, 1.3, 0.15), Vector3(0.0, 0.65, 0.48))


# --- What changes ---------------------------------------------------------------------------------

func _add_mark(id: String, point: Vector2, wide: float) -> void:
	var mark := Node3D.new()
	mark.position = _map.on_ground(point)
	add_child(mark)
	for i in 5:
		Paint.part(mark, Paint.ball(0.045), MOTE).material_override = Paint.toon(MOTE, MOTE, 0.9)
	mark.set_meta("wide", wide)
	_marks[id] = mark


## What is on show depends on the market book, the tide and the season.
func refresh() -> void:
	if _map != Place.here.map():
		return
	var market := Session.garden.market
	var hour := Session.clock.hour
	var place := Place.here
	var first := _shown == ""
	for gate in _gates:
		_swing(gate, _gates[gate].all(func(id: String) -> bool: return GROUNDS.is_open(place, id, market)), first)
	for i in _pools.size():
		var id := GROUNDS.life(market.nights, hour, i)
		if _pools[i].get_meta("life", "") != id:
			_pools[i].set_meta("life", id)
			for old in _pools[i].get_children():
				old.queue_free()
			var model := MODELS.build(id)
			model.scale = Vector3.ONE * POOL_SIZE
			_pools[i].add_child(model)
			Paint.shelter(model)
	var in_flower: bool = GROUNDS._in_flower(Session.clock.day)
	_bushes[0].visible = not in_flower
	_bushes[1].visible = in_flower
	_fruit.visible = GROUNDS._in_fruit(Session.clock.day) and GROUNDS.is_done(place, "olives", market)
	_prunings.visible = not GROUNDS._in_fruit(Session.clock.day) and not GROUNDS.is_done(place, "olives", market)
	var waiting := GROUNDS._choices(place, hour, market).filter(func(choice: Array) -> bool: return not GROUNDS.is_done(place, choice[0].trim_prefix("land/"), market, hour)).map(func(choice: Array) -> String: return choice[0].trim_prefix("land/").trim_prefix("do/"))
	for id in _marks:
		_marks[id].visible = Session.is_active() and id in waiting
	_shown = _state()


static func _state() -> String:
	var nights := Session.garden.market.nights
	var hour := Session.clock.hour
	return "%d %d %s" % [nights, GROUNDS.low_water(nights, hour), GROUNDS.pools_open(nights, hour)]


func _process(delta: float) -> void:
	if _map != Place.here.map():
		return
	if _state() != _shown:
		refresh()
	var rise := GROUNDS.rise(Session.garden.market.nights, Session.clock.hour)
	_rise = rise if _rise == INF else lerpf(_rise, rise, 1.0 - exp(-TIDE_SPEED * delta))
	_backdrop.sea_view.position.y = _map.sea + _rise
	_ground.set_shader_parameter("sea_level", _map.sea + _rise)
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
