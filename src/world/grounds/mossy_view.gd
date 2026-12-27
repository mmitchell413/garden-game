extends "res://src/world/grounds_view.gd"
## The fern gully, the mushroom glade and the fallen giant of Mossy Wood. The giant is one hollow
## trunk that lies on level ground. Its top has rotted away in the middle, so there is light inside.

const VISITOR_SIZE := 1.9
const LOG_SIZE := 2.1
const GLADE := Vector2(-57.0, 8.0)
const FERNS := 150
const FERNS_FAR := 60.0
## How far the fronds of a fern of size 1 hide what is under them.
const FERN_REACH := 0.55
## A strip beside the water stays free for frogs and dippers, measured from the middle of the stream.
const BANK := 3.3
## The giant is this thick at its broken tip and at its roots.
const TIP := 2.9
const FOOT := 3.7
const SHELL := 0.42
## How far its middle lies above the ground, so that the floor inside is the forest floor.
const LIFT := 0.9
const BARK := Color("6f5d4c")
const HEART := Color("96694a")
const MOSS := Color("73864a")
const ROOTS := 19

var _visitors: Dictionary[String, Node3D] = {}
var _ferns: Array = []
var _logs: Dictionary[String, Node3D] = {}
var _heaps: Dictionary[String, Node3D] = {}
var _tip := Vector3.ZERO
var _along := Vector3.ZERO
var _long := 0.0


func _furnish() -> void:
	for what: String in _work.SPOTS:
		var home := Node3D.new()
		var at := _spot(what)
		home.position = _map.on_ground(at)
		home.rotation.y = _toward(at, _nearest_walk(at))
		add_child(home)
		if what.begins_with("log/"):
			# The logs stand round the glade and face its middle.
			home.rotation.y = _toward(at, GLADE)
			_logs[what] = home
			var body := StaticBody3D.new()
			body.position = home.position
			body.rotation = home.rotation
			add_child(body)
			Props.add_box(body, Vector3(2.2, 1.2, 0.6), Vector3.UP * 0.5)
		elif "/" in what:
			_visitors[what] = home
		else:
			_welcome(home, {"litter": "leaf_heap", "branches": "branch_pile", "cones": "hemlock_cones"}[what], 1.7)
			_heaps[what] = home
	# Visitors to the inside of the giant look toward its open end.
	_visitors["giant/1"].rotation.y = _toward(Vector2.ZERO, MapData.point_of(_map.land["grounds"]["giant"]["log"][0]) - MapData.point_of(_map.land["grounds"]["giant"]["log"][1]))
	_add_bridge()
	_add_ferns()
	_add_giant()


## A split log over the stream.
func _add_bridge() -> void:
	var from := Vector2(46.2, 37.0)
	var to := Vector2(50.4, 42.6)
	var a := _map.on_ground(from) + Vector3.UP * 0.02
	var b := _map.on_ground(to) + Vector3.UP * 0.02
	var body := StaticBody3D.new()
	body.position = a.lerp(b, 0.5)
	body.basis = Basis.looking_at(b - a, Vector3.UP)
	add_child(body)
	var model := MODELS.build("log_bridge")
	model.scale = Vector3(1.0, 1.0, a.distance_to(b) + 1.0)
	body.add_child(model)
	Props.add_box(body, Vector3(1.8, 0.4, a.distance_to(b) + 0.8), Vector3.DOWN * 0.2)


## Sword ferns stand thick above both banks of the stream.
func _add_ferns() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var poses: Array[Transform3D] = []
	var tints: Array[Color] = []
	var line := _map.streams[0].line
	for i in FERNS * 4:
		if poses.size() == FERNS:
			break
		var k := rng.randi_range(1, line.size() - 3)
		var side := (line[k + 1] - line[k]).normalized().orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		var at := line[k].lerp(line[k + 1], rng.randf()) + side * (BANK + 6.2 * rng.randf() * rng.randf())
		if at.length() > _map.edge - 2.0 or not _is_clear(at, 1.5) or _map.stream_distance(at) < 0.5:
			continue
		poses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.2, 2.1)), _map.on_ground(at)))
		tints.append(Color.WHITE.darkened(rng.randf() * 0.2))
	var ferns := _draw_plants(_mesh_of("sword_fern"), poses, tints)
	for pose in poses:
		_ferns.append([Vector2(pose.origin.x, pose.origin.z), FERN_REACH * pose.basis.get_scale().x])
	ferns.visibility_range_end = FERNS_FAR


func thickets() -> Array:
	return _ferns


func _is_clear(at: Vector2, margin: float) -> bool:
	if _map.path_distance(at) < margin:
		return false
	return _work.SPOTS.values().all(func(spot: Array) -> bool: return at.distance_to(spot[1]) > margin + 0.4)


# --- The fallen giant -----------------------------------------------------------------------------

func _add_giant() -> void:
	var ends: Array = _map.land["grounds"]["giant"]["log"]
	_tip = _map.on_ground(MapData.point_of(ends[0])) + Vector3.UP * LIFT
	var foot := _map.on_ground(MapData.point_of(ends[1])) + Vector3.UP * LIFT
	_long = _tip.distance_to(foot)
	_along = _tip.direction_to(foot)
	var trunk := FindMesh.new()
	# "layer" is 0 on the bark and 1 on the hollow inside.
	trunk.surface(120, 168, func(share: float, around: float) -> Vector3: return _shell(share, around, 0.0),
		func(share: float, around: float) -> Color: return _bark(share, around), false)
	trunk.surface(90, 120, func(share: float, around: float) -> Vector3: return _shell(share, 1.0 - around, 1.0),
		func(share: float, around: float) -> Color: return _heartwood(share, 1.0 - around), false)
	for side: float in [0.0, 1.0]:
		trunk.surface(120, 3, func(share: float, across: float) -> Vector3: return _shell(share, side, across if side > 0.5 else 1.0 - across),
			func(_share: float, _across: float) -> Color: return HEART.lightened(0.12), false)
		trunk.surface(168, 3, func(around: float, across: float) -> Vector3: return _shell(side, around, 1.0 - across if side > 0.5 else across),
			func(around: float, across: float) -> Color: return HEART.lightened(0.16 + 0.08 * sin(across * 9.0 + around * 40.0)), false)
	var view := MeshInstance3D.new()
	view.mesh = trunk.finish(PlantShapes.material())
	add_child(view)
	var body := StaticBody3D.new()
	add_child(body)
	var shape := CollisionShape3D.new()
	var walls: ConcavePolygonShape3D = view.mesh.create_trimesh_shape()
	walls.backface_collision = true
	shape.shape = walls
	body.add_child(shape)
	_add_roots(foot)
	_add_nursery()


## A point of the trunk. "around" runs from one edge of the opening in its top to the other.
func _shell(share: float, around: float, layer: float) -> Vector3:
	var gap := 0.15 * smoothstep(0.3, 0.42, share) * (1.0 - smoothstep(0.68, 0.78, share))
	gap *= 1.0 + 0.16 * sin(share * 61.0 + 2.0 * around) + 0.1 * sin(share * 137.0)
	var turn := TAU * (0.75 + gap + around * (1.0 - 2.0 * gap))
	var girth := lerpf(TIP, FOOT, share * share) * (1.0 + 0.028 * sin(turn * 4.0 + share * 9.0) + 0.03 * absf(sin(turn * 10.0 + 2.0 * sin(share * 16.0))) + 0.012 * sin(turn * 27.0 + share * 40.0))
	# The bark flares where the roots begin.
	girth += 1.0 * smoothstep(0.86, 1.0, share) * (0.6 + 0.4 * sin(turn * 5.0))
	girth -= layer * (SHELL + 0.1 * sin(turn * 3.0 + share * 30.0))
	# Its tip broke off in long splinters.
	var ragged := (0.9 * absf(sin(turn * 5.5 + 1.0)) + 0.5 * absf(sin(turn * 13.0))) * smoothstep(0.06, 0.0, share)
	var side := _along.cross(Vector3.UP).normalized()
	return _tip + _along * (share * _long - ragged) + (side * cos(turn) - Vector3.UP * sin(turn)) * girth


func _bark(share: float, around: float) -> Color:
	var turn := TAU * (0.75 + around)
	# Long ridges with dark furrows between them, broken into plates here and there.
	var ridge := absf(sin(turn * 10.0 + 2.0 * sin(share * 16.0)))
	var crack := smoothstep(0.8, 1.0, sin(share * 150.0 + 4.0 * sin(turn * 10.0))) * smoothstep(0.2, 0.6, ridge)
	var color := BARK.darkened(0.34 * smoothstep(0.38, 0.05, ridge) + 0.16 * crack).lightened(0.1 * smoothstep(0.6, 1.0, ridge))
	# Moss lies thick on its upper side.
	var over := cos(TAU * around)
	return color.lerp(MOSS.darkened(0.1 * sin(share * 70.0 + around * 30.0)), 0.92 * smoothstep(0.42, 0.78, over + 0.12 * ridge + 0.22 * sin(share * 37.0 + turn * 2.0) + 0.12 * sin(share * 90.0 - turn * 5.0)))


func _heartwood(share: float, around: float) -> Color:
	return HEART.darkened(0.16 + 0.1 * sin(around * 44.0 + 2.0 * sin(share * 30.0)) + 0.06 * sin(share * 45.0 + around * 12.0))


## The plate of roots that came out of the ground with it.
func _add_roots(foot: Vector3) -> void:
	var roots := FindMesh.new()
	var side := _along.cross(Vector3.UP).normalized()
	for i in ROOTS:
		var turn := TAU * (i + 0.3 * sin(i * 2.1)) / ROOTS
		var out := side * cos(turn) + Vector3.UP * sin(turn)
		var reach := 2.3 + 0.9 * sin(i * 3.7)
		var bend := out.cross(_along) * 0.8 * sin(i * 5.1)
		var start := foot - _along * 1.4 + out * (FOOT + 0.5)
		roots.limb([start, foot + out * (FOOT + 0.8) + _along * 0.1, foot + out * (FOOT + 0.7 + reach * 0.6) + _along * 0.6 + bend * 0.6, foot + out * (FOOT + reach) + _along * (0.7 + 0.6 * sin(i * 1.9)) + bend * 1.6],
			[0.6, 0.46, 0.27, 0.14, 0.04], BARK, BARK.lightened(0.1), 0.85, _along, 12, 18)
		var fork := foot + out * (FOOT + 0.7 + reach * 0.55) + _along * 0.55 + bend * 0.5
		roots.limb([fork, fork + out * 0.6 - bend * 0.7 + _along * 0.4, fork + out * 1.2 - bend * 1.5 + _along * 0.3], [0.2, 0.12, 0.04], BARK, BARK.lightened(0.1), 1.0, _along, 8, 10)
		var low := foot + out * (FOOT + 0.7 + reach * 0.25) + _along * 0.35 + bend * 0.2
		roots.limb([low, low + out * 0.45 + bend * 0.9 + _along * 0.5, low + out * 0.8 + bend * 1.7 + _along * 0.6], [0.16, 0.09, 0.03], BARK, BARK.lightened(0.1), 1.0, _along, 8, 10)
	var view := MeshInstance3D.new()
	view.mesh = roots.finish(PlantShapes.material())
	add_child(view)


## Young hemlocks and ferns in a row along its back.
func _add_nursery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for id: String in ["hemlock_seedling", "sword_fern"]:
		var poses: Array[Transform3D] = []
		for i in 22:
			var share := rng.randf_range(0.07, 0.95)
			var is_open := share > 0.3 and share < 0.78
			var around := rng.randf_range(0.02, 0.1)
			var at := _shell(share, around if rng.randf() < 0.5 else 1.0 - around, 0.0)
			var size := rng.randf_range(0.8, 1.2) if id == "sword_fern" else rng.randf_range(1.1, 2.6) * (0.7 if is_open else 1.0)
			poses.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), at - Vector3.UP * 0.06))
		_draw_plants(_mesh_of(id), poses)


# --- What changes ---------------------------------------------------------------------------------

func _show(day: int, hour: float, market: Market) -> void:
	for what in _visitors:
		_welcome(_visitors[what], _work.visitor(what, day, market), VISITOR_SIZE)
	for what in _logs:
		_welcome(_logs[what], _log_look(int(what.get_slice("/", 1)), day, market), LOG_SIZE)
	for what in _heaps:
		_heaps[what].visible = not _work.is_done(what, day, hour, market)


func _log_look(log: int, day: int, market: Market) -> String:
	match _work.log_state(log, day, market):
		_work.Log.NONE:
			return "log_stand"
		_work.Log.RIPE:
			return _work.kind(log)
		_work.Log.SPENT:
			return "old_log"
	return "sealed_log"
