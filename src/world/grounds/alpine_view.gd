extends "res://src/world/grounds_view.gd"
## The high meadow, the scree slope and the mountain lake of Alpine Ledge. The snowfield in the
## meadow is one sheet over the ground, which is laid again each morning along the snow line.

const ALPINE := preload("res://src/world/grounds/alpine_models.gd")
const VISITOR_SIZE := 1.9
const CAIRN_SIZE := 1.5
const CAIRNS: Array[Vector2] = [Vector2(0.0, -0.9), Vector2(-2.5, -0.1), Vector2(2.5, -0.3)]
const PEBBLES := 1700
## The snowfield covers these angles, in degrees, and ends on the slopes behind the edge.
const SNOW_FROM := 142.0
const SNOW_TO := 235.0
const SNOW_END := 86.0
const SNOW_COLUMNS := 96
const SNOW_ROWS := 44
const SNOW_DEEP := 0.34
## Where people walk, the snow is trodden down.
const SNOW_TRODDEN := 0.2
const HOP := 0.85
const HOP_TIME := 0.17
const RINGS := 14
## Dead pines, for woodpeckers, owls and beetles.
const SNAGS: Array[Vector2] = [Vector2(-56.0, 8.6), Vector2(-48.6, -17.6), Vector2(-60.4, -12.2), Vector2(-49.6, 29.4), Vector2(-58.6, 24.8), Vector2(-45.6, 6.0), Vector2(46.6, -14.4), Vector2(-25.0, -49.8)]

var _visitors: Dictionary[String, Node3D] = {}
var _heaps: Dictionary[String, Node3D] = {}
var _cairns: Array[Node3D] = []
var _snow := MeshInstance3D.new()
var _snow_shown := INF
var _drifts := FastNoiseLite.new()
var _pebble: Node3D
var _rings: Array[Node3D] = []
var _throws := -1
var _flight: Tween
var _cleft := Node3D.new()
var _ice := StaticBody3D.new()
var _prints := MeshInstance3D.new()
var _snags: Array[MeshInstance3D] = []
var _seats: Array[Vector3] = []


func _furnish() -> void:
	_drifts.seed = 11
	_drifts.frequency = 0.09
	add_child(_snow)
	add_child(_prints)
	for sheet in [_snow, _prints]:
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# It is snow already.
		sheet.set_instance_shader_parameter("sheltered", 1.0)
	for what: String in _work.SPOTS:
		if what == "cairn":
			continue
		var home := Node3D.new()
		var at := _spot(what)
		home.position = _map.on_ground(at)
		home.rotation.y = _toward(at, _nearest_walk(at))
		add_child(home)
		if "/" in what:
			_visitors[what] = home
		elif what in ["stones", "cones"]:
			_welcome(home, {"stones": "stone_heap", "cones": "cone_heap"}[what], 1.7)
			_heaps[what] = home
		else:
			if what == "skip":
				_welcome(home, "skipping_stones", 1.5)
			else:
				home.add_child(_cleft)
				_add_block(home, Vector3(3.0, 1.6, 1.2))
	for offset in CAIRNS:
		var home := Node3D.new()
		home.position = _map.on_ground(_spot("cairn") + offset)
		add_child(home)
		_cairns.append(home)
		_add_block(home, Vector3(1.4, 2.4, 1.4))
	_add_pebbles()
	_add_snags()
	_add_ice()
	_add_throw()


func _add_block(home: Node3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	home.add_child(body)
	Props.add_box(body, size, Vector3.UP * size.y * 0.4)


## Trunks that a storm broke off long ago, gray and bare, with a few stubs of branches.
func _add_snags() -> void:
	var arms := FindMesh.new()
	for i in SNAGS.size():
		var foot := _map.on_ground(SNAGS[i])
		var tall := 4.3 + 0.9 * sin(i * 2.3)
		var lean := Vector3(sin(i * 1.7), 0.0, cos(i * 2.9)) * 0.22
		var m := FindMesh.new()
		m.skin([Vector3(0, -0.3, 0), lean * 0.1 + Vector3.UP * 0.35, lean * 0.4 + Vector3.UP * tall * 0.5, lean + Vector3.UP * tall, lean * 1.02 + Vector3.UP * (tall + 0.10)], [0.52, 0.33, 0.27, 0.20, 0.17],
			func(along: float, around: float) -> Color:
				var grain := smoothstep(0.1, 0.9, sin(around * TAU * 9.0 + 2.5 * sin(along * 7.0 + i)))
				var bark := smoothstep(0.25, 0.5, sin(around * TAU + i * 2.0) + 0.6 * sin(along * 9.0 + i) - 0.4)
				return Color("a59b8c").lerp(Color("7d7468"), 0.7 * grain).lerp(Color("6b5545").darkened(0.15 * grain), bark), 1.0, Vector3.BACK, 24, 60)
		# Long splinters stand where the wind tore the crown off, highest on one side.
		for k in 9:
			var turn := TAU * k / 9.0 + 0.3 * sin(k * 2.7 + i)
			var out := Vector3(cos(turn), 0, sin(turn))
			var high := 0.05 + 0.40 * pow(0.5 + 0.5 * cos(turn - i * 1.9), 3.0) + 0.20 * pow(absf(sin(k * 3.7 + i * 1.3)), 2.0)
			var root := lean + Vector3.UP * (tall - 0.12) + out * 0.13
			m.limb([root, root + Vector3.UP * (0.12 + high * 0.55) + out * 0.015, root + Vector3.UP * (0.14 + high) + out * 0.03 * sin(k * 1.7)], [0.105, 0.075 - 0.03 * absf(sin(k * 1.9)), 0.006], Color("8b8072"), Color("c2ab8a"), 0.8, out, 6, 6)
		var body := StaticBody3D.new()
		body.position = foot
		add_child(body)
		var wood := MeshInstance3D.new()
		wood.mesh = m.finish(GardenKit.painted(GardenKit.Finish.BARK, Color.WHITE))
		body.add_child(wood)
		_snags.append(wood)
		Props.add_box(body, Vector3(0.6, tall, 0.6), Vector3.UP * tall * 0.5)
		for k in 3:
			# One stub looks into the garden, the others go to the sides.
			var way := Vector3(-foot.x, 0, -foot.z).normalized().rotated(Vector3.UP, [0.7, -1.2, 2.6][k] + 0.3 * sin(i * 3.1))
			var up: float = [0.42, 0.60, 0.76][k] * tall
			_seats.append(Foliage.fork(arms, foot + lean * up / tall + Vector3.UP * up, way, [1.25, 1.0, 0.8][k], Color("93897b")))
	var part := MeshInstance3D.new()
	part.mesh = arms.finish(GardenKit.painted(GardenKit.Finish.BARK, Color.WHITE))
	add_child(part)


func trunks() -> Array[MeshInstance3D]:
	return _snags


## Where a bird can sit on them.
func seats() -> Array[Vector3]:
	return _seats


## A floor on the frozen lake.
func _add_ice() -> void:
	var lake := _map.streams[0]
	var disc := CylinderShape3D.new()
	disc.radius = lake.width + 0.8
	disc.height = 0.4
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = disc
	_ice.add_child(floor_shape)
	_ice.position = Vector3(lake.line[0].x, lake.level - 0.2, lake.line[0].y)
	add_child(_ice)


## Loose stones in streams down the scree.
func _add_pebbles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var scree: Dictionary = _map.land["grounds"]["scree"]
	for i in PEBBLES * 4:
		if _stones.size() >= PEBBLES:
			break
		var turn := rng.randf_range(scree["from"] + 2.0, scree["to"] - 2.0)
		var at := Vector2.from_angle(deg_to_rad(turn)) * rng.randf_range(47.5, 74.0)
		if _map.stoniness(at) < 0.1 or not _is_clear(at, 0.95):
			continue
		var size := lerpf(0.13, 0.55, pow(rng.randf(), 2.4))
		var lean := Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4)))
		_stones.append(Transform3D(lean.scaled_local(Vector3(1.25, 0.8, 1.0) * size), _map.on_ground(at) + Vector3.UP * size * 0.1))
		_tints.append(Color("b3b0b4").lerp(Color("85868f"), rng.randf()))


func _is_clear(at: Vector2, margin: float) -> bool:
	if _map.path_distance(at) < margin:
		return false
	return _work.SPOTS.values().all(func(spot: Array) -> bool: return at.distance_to(spot[1]) > margin + 0.5)


# --- The snowfield --------------------------------------------------------------------------------

## How deep the snow lies at a place. Below zero there is none.
func _depth(at: Vector2, line: float) -> float:
	var away := at.length()
	var turn := fposmod(rad_to_deg(at.angle()), 360.0)
	# It thins out toward the rocks on both sides.
	var beside := minf(turn - SNOW_FROM, SNOW_TO - turn) * away * PI / 180.0
	var share := minf((away - line + 1.7 * _drifts.get_noise_2dv(at)) / 5.0, (beside - 0.7) / 2.5)
	var deep := lerpf(SNOW_TRODDEN, SNOW_DEEP, smoothstep(0.9, 2.2, _map.path_distance(at)))
	return deep * smoothstep(0.0, 1.0, share) if share > 0.0 else maxf(share, -1.0) * 0.3


func _lay_snow(line: float) -> void:
	var sheet := FindMesh.new()
	var begin := line - 2.0
	var place := func(out: float, around: float) -> Vector2:
		return Vector2.from_angle(deg_to_rad(lerpf(SNOW_FROM, SNOW_TO, around))) * lerpf(begin, SNOW_END, out)
	var depths := {}
	sheet.surface(SNOW_ROWS, SNOW_COLUMNS, func(out: float, around: float) -> Vector3:
			var at: Vector2 = place.call(out, around)
			var deep := _depth(at, line)
			depths[Vector2(out, around)] = deep
			return _map.on_ground(at) + Vector3.UP * deep,
		func(out: float, around: float) -> Color:
			var deep: float = depths[Vector2(out, around)]
			var at: Vector2 = place.call(out, around)
			return ALPINE.SNOW.lerp(ALPINE.SNOW_SHADE, 0.3 * smoothstep(0.3, 0.02, deep) + 0.1 * _drifts.get_noise_2dv(at * 1.8)), false)
	_snow.mesh = sheet.finish(PlantShapes.material())
	# The grass and the flowers under it stay down.
	var toward := Vector2.from_angle(deg_to_rad((SNOW_FROM + SNOW_TO) / 2.0))
	RenderingServer.global_shader_parameter_set("snowfield", Vector4(toward.x, toward.y, cos(deg_to_rad((SNOW_TO - SNOW_FROM) / 2.0)), line))


## Plain prints across the snow, from one patch of tracks to the next.
func _press_prints(line: float) -> void:
	var dents := FindMesh.new()
	for i in _work.TRAIL.size() - 1:
		var from := _spot("melt/%d" % _work.TRAIL[i])
		var to := _spot("melt/%d" % _work.TRAIL[i + 1])
		var way := from.direction_to(to)
		var steps := floori((from.distance_to(to) - 4.4) / 1.1)
		for step in steps:
			# Nobody walks quite straight.
			var at := from + way * (2.3 + 1.1 * step) + way.orthogonal() * (0.9 * sin(PI * step / steps) * (1.0 if i % 2 else -1.0))
			for side: float in [-1.0, 1.0]:
				var foot := at + way.orthogonal() * side * 0.13 + way * side * 0.09
				dents.lump(_map.on_ground(foot) + Vector3.UP * _depth(foot, line), Vector3(0.085, 0.03, 0.12), ALPINE.SNOW_SHADE, ALPINE.SNOW_SHADE, 0.1, Basis(Vector3.UP, _toward(from, to)), 8)
	_prints.mesh = dents.finish(PlantShapes.material())


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("snowfield", Vector4(1.0, 0.0, 2.0, 0.0))


# --- A stone over the lake ------------------------------------------------------------------------

func _add_throw() -> void:
	_pebble = Node3D.new()
	var m := FindMesh.new()
	ALPINE._stone(m, Vector3.ZERO, Vector3(0.13, 0.04, 0.11), ALPINE.SLATE, 0.0)
	m.show_in(_pebble)
	_pebble.visible = false
	add_child(_pebble)
	for i in RINGS:
		var ring := Node3D.new()
		var line := FindMesh.new()
		line.surface(4, 40, func(across: float, around: float) -> Vector3:
				return Vector3(cos(TAU * around) * (1.0 + 0.09 * (across - 0.5)), 0.02 * sin(PI * across), sin(TAU * around) * (1.0 + 0.09 * (across - 0.5))),
			func(_across: float, _around: float) -> Color: return Color("b9cbd0"))
		line.show_in(ring)
		(ring.get_child(0) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		add_child(ring)
		_rings.append(ring)


func _throw(throw: int, is_frozen: bool) -> void:
	var lake := _map.streams[0]
	var from := _spot("skip")
	var way := from.direction_to(lake.line[0]).rotated(0.12 * sin(throw * 2.3))
	var start := _map.on_ground(from) + Vector3.UP * 0.8
	var shore := from.distance_to(lake.line[0]) - lake.width + 1.0
	var spot := func(far: float, high: float) -> Vector3:
		var at := from + way * far
		return Vector3(at.x, lake.level + high, at.y)
	_pebble.visible = true
	_pebble.position = start
	if _flight:
		_flight.kill()
	_flight = create_tween()
	var tween := _flight
	tween.tween_property(_pebble, "position", spot.call(shore, 0.06), 0.3)
	if is_frozen:
		tween.tween_property(_pebble, "position", spot.call(shore + 11.0, 0.06), 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	else:
		var hops: int = _work.hops_of(throw)
		var far := shore
		_spread(tween, 0, spot.call(far, 0.04), 0.4)
		for hop in hops:
			# Each hop is lower and shorter than the one before.
			var share := 1.0 - float(hop) / (hops + 1.0)
			var long := HOP * (0.35 + 1.0 * share)
			tween.tween_property(_pebble, "position", spot.call(far + long * 0.5, 0.08 + 0.34 * share), HOP_TIME * (0.45 + 0.3 * share)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			far += long
			tween.tween_property(_pebble, "position", spot.call(far, 0.05), HOP_TIME * (0.45 + 0.3 * share)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			_spread(tween, hop + 1, spot.call(far, 0.04), 0.25 + 0.25 * share)
		tween.tween_property(_pebble, "position", spot.call(far + 0.15, -0.3), 0.25)
	tween.tween_callback(func() -> void: _pebble.visible = false)


## A ring runs out over the water where the stone touched it.
func _spread(tween: Tween, number: int, at: Vector3, size: float) -> void:
	if number >= RINGS:
		return
	var ring := _rings[number]
	tween.tween_callback(func() -> void:
		ring.position = at
		ring.scale = Vector3(0.08, 1.0, 0.08)
		ring.visible = true
		var spread := create_tween()
		spread.tween_property(ring, "scale", Vector3(size, 1.0, size) * Vector3(2.0, 0.2, 2.0), 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		spread.tween_callback(func() -> void: ring.visible = false))


# --- What changes ---------------------------------------------------------------------------------

func _show(day: int, hour: float, market: Market) -> void:
	var line: float = _work.snow_line(day)
	if line != _snow_shown:
		_snow_shown = line
		_lay_snow(line)
	_prints.visible = _work.is_deep(day)
	if _prints.visible and not _prints.mesh:
		_press_prints(line)
	var is_frozen: bool = _work.is_frozen(day)
	_ice.process_mode = Node.PROCESS_MODE_INHERIT if is_frozen else Node.PROCESS_MODE_DISABLED
	_set_ice(1.0 if is_frozen else 0.0)
	_welcome(_cleft, "crystal_cleft" if _work.is_offered("cleft", day, hour, market) else "empty_cleft", 2.0)
	for what in _visitors:
		_welcome(_visitors[what], _work.visitor(what, day, market), VISITOR_SIZE)
		if what.begins_with("melt/"):
			var at := _spot(what)
			_visitors[what].position = _map.on_ground(at) + Vector3.UP * maxf(_depth(at, line) - 0.06, 0.0)
			# Tracks point the way that their maker went.
			var step: int = _work.TRAIL.find(int(what.get_slice("/", 1)))
			var is_track: bool = _prints.visible and step >= 0 and step < _work.TRAIL.size() - 1
			_visitors[what].rotation.y = _toward(at, _spot("melt/%d" % _work.TRAIL[step + 1])) + PI if is_track else _toward(at, _nearest_walk(at))
	for what in _heaps:
		_heaps[what].visible = not _work.is_done(what, day, hour, market)
	var stacked: int = _work.stacked(market)
	for i in _cairns.size():
		var count := clampi(stacked - i * _work.CAIRN, 0, _work.CAIRN)
		if _cairns[i].get_meta("stones", -1) == count:
			continue
		_cairns[i].set_meta("stones", count)
		if _cairns[i].has_node("Stones"):
			_cairns[i].get_node("Stones").free()
		var pile := ALPINE.cairn(count)
		pile.name = "Stones"
		pile.scale = Vector3.ONE * CAIRN_SIZE
		_cairns[i].add_child(pile)
		Paint.shelter(pile)
		(_cairns[i].get_child(0) as Node3D).process_mode = Node.PROCESS_MODE_INHERIT if count > 0 else Node.PROCESS_MODE_DISABLED
	var throws: int = maxi(_work.mark(_work.GARDEN, "throws", market), 0)
	if _throws >= 0 and throws > _throws and not Settings.less_motion:
		_throw(throws, is_frozen)
	_throws = throws
