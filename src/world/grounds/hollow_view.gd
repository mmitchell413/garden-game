extends "res://src/world/grounds_view.gd"
## The old orchard, the hazel wood and the water meadow of Cottage Hollow. The leaves on its
## trees are the same as on every other tree, so they turn, fall and blossom with the seasons.

const TREES := preload("res://src/world/grounds/hollow_models.gd")
const VISITOR_SIZE := 1.9
const TREE_SIZE := 6.4
const WILLOW_SIZE := 6.6
const FRUIT_GREENS := {"apple": Color("7f9a4c"), "pear": Color("8a9f58"), "plum": Color("71904c"), "cherry": Color("86984a")}
const HAZEL := Color("86a24e")
const WILLOW := Color("8fa468")
## How large a stool stands once it is grown, and how it gets there.
const STOOL_SIZE := 5.2
## Half of a strip of hay, across and along.
const STRIP := Vector2(2.7, 4.7)
const SPACING := 0.68
const FAR := 70.0
const FLOOD := Color("a9cbd6")

var _visitors: Dictionary[String, Node3D] = {}
var _trees: Array[Node3D] = []
var _stools: Array[Node3D] = []
var _strips: Array[Node3D] = []
var _willows: Array[Node3D] = []
var _heaps: Dictionary[String, Node3D] = {}
var _sluice: Node3D
var _flood: MeshInstance3D
var _meshes: Dictionary[String, Mesh] = {}


func _furnish() -> void:
	for what: String in _work.SPOTS:
		var home := Node3D.new()
		var at := _spot(what)
		home.position = _map.on_ground(at)
		home.rotation.y = _toward(at, _nearest_walk(at))
		add_child(home)
		match what.get_slice("/", 0):
			"tree":
				_add_tree(home)
			"stool":
				_stools.append(home)
				_stand(home, 0.75)
			"hay":
				home.rotation.y = -at.angle()
				_strips.append(home)
			"willow":
				_add_willow(home)
			"sluice":
				_sluice = home
				_set_sluice()
			"windfall", "sticks", "clay":
				_heaps[what] = home
			_:
				_visitors[what] = home
				# Its patch of turf follows the slope and lies a little into it.
				home.basis = Basis(Quaternion(Vector3.UP, _slope(at))) * home.basis
				home.position.y -= 0.035
	_add_bridge()
	_add_flood()
	_place_things()


func _slope(at: Vector2) -> Vector3:
	var reach := 0.7
	return Vector3(_map.height_at(at.x - reach, at.y) - _map.height_at(at.x + reach, at.y), 2.0 * reach, _map.height_at(at.x, at.y - reach) - _map.height_at(at.x, at.y + reach)).normalized()


## Something solid to walk round.
func _stand(home: Node3D, radius: float) -> void:
	var body := StaticBody3D.new()
	home.add_child(body)
	body.set_meta("stays", true)
	var shape := CollisionShape3D.new()
	var round := CylinderShape3D.new()
	round.radius = radius
	round.height = 5.0
	shape.shape = round
	shape.position.y = 1.5
	body.add_child(shape)


func _model(id: String, parent: Node3D, size := 1.0) -> Node3D:
	var model := MeshInstance3D.new()
	model.mesh = _mesh(id)
	model.material_override = PlantShapes.material()
	model.scale = Vector3.ONE * size
	parent.add_child(model)
	return model


## Each mesh is made once, however many trees share it.
func _mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		_meshes[id] = _mesh_of(id)
	return _meshes[id]


func _add_tree(home: Node3D) -> void:
	var tree := _trees.size()
	_trees.append(home)
	home.rotation.y = tree * 1.7
	_stand(home, 0.55)
	var size := TREE_SIZE * (1.0 + 0.09 * sin(tree * 2.3))
	_model("fruit_trunk", home, size)
	var kind: String = _work.kind(tree)
	var crowns := []
	for crown: Array in TREES.fruit_crowns():
		crowns.append([crown[0] * size, crown[1] * size, (FRUIT_GREENS[kind] as Color).darkened(0.05 * (crowns.size() % 3)), Color(1.0, 0.35 + 0.07 * tree, 1.0, 1.0)])
	_add_leaves(home, crowns)
	for part: String in ["water_shoots", kind + "_fruit"]:
		_model(part, home, size).name = "Shoots" if part == "water_shoots" else "Fruit"


func trunks() -> Array[MeshInstance3D]:
	var wood: Array[MeshInstance3D] = []
	for tree in _trees + _willows:
		for part in tree.get_children():
			if part is MeshInstance3D and part.mesh in [_mesh("fruit_trunk"), _mesh("willow_trunk")]:
				wood.append(part)
	return wood


func _add_leaves(home: Node3D, crowns: Array, scene := Foliage.CROWN_MODEL, tall := 1.0) -> void:
	var leaves := Foliage.new()
	leaves.name = "Leaves"
	home.add_child(leaves)
	leaves.build_crowns(crowns, scene, tall)


func _add_willow(home: Node3D) -> void:
	_willows.append(home)
	_stand(home, 0.55)
	_model("willow_trunk", home, WILLOW_SIZE)
	_model("willow_rods", home, WILLOW_SIZE).name = "Rods"
	var crowns := []
	for i in 23:
		var head: Array = TREES.willow_heads()[i * 2]
		var way := Vector3(head[1].x, 0.0, head[1].z)
		for high: float in [0.45 + 0.1 * sin(i * 2.3), 0.85 + 0.1 * sin(i * 1.7)]:
			crowns.append([(head[0] + way * 0.21 * high + Vector3.UP * 0.48 * high) * WILLOW_SIZE, WILLOW_SIZE * (0.05 - 0.014 * high), WILLOW.lightened(0.05 * (i % 3)), Color(1.0, 0.05, 0.0, 1.0)])
	_add_leaves(home, crowns, Foliage.HEDGE_MODEL, 2.7)


## A split log over the stream.
func _add_bridge() -> void:
	var a := _map.on_ground(Vector2(60.6, -4.0)) + Vector3.UP * 0.05
	var b := _map.on_ground(Vector2(67.4, -4.6)) + Vector3.UP * 0.12
	var body := StaticBody3D.new()
	body.position = a.lerp(b, 0.5)
	body.basis = Basis.looking_at(b - a, Vector3.UP)
	add_child(body)
	var model := _model("log_bridge", body)
	model.scale = Vector3(1.0, 1.0, a.distance_to(b) + 0.6)
	Props.add_box(body, Vector3(1.8, 0.4, a.distance_to(b) + 0.5), Vector3.DOWN * 0.2)


## The sluice stands in the stream and lets the water out over the near bank.
func _set_sluice() -> void:
	var line := _map.streams[0].line
	var at := _spot("sluice")
	var ahead := Vector2.RIGHT
	var middle := at
	var best := INF
	for i in line.size() - 1:
		var closest := Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])
		if closest.distance_to(at) < best:
			best = closest.distance_to(at)
			middle = closest
			ahead = line[i].direction_to(line[i + 1])
	_sluice.position = Vector3(middle.x, _map.streams[0].level + 0.25, middle.y)
	_sluice.rotation.y = atan2(ahead.x, ahead.y)
	var body := StaticBody3D.new()
	body.position = _sluice.position
	body.rotation = _sluice.rotation
	add_child(body)
	Props.add_box(body, Vector3(3.2, 3.6, 0.5), Vector3.UP * 0.7)


## A thin sheet of moving water over the strips of hay.
func _add_flood() -> void:
	var sheet := FindMesh.new()
	for strip in _strips:
		var turn := Basis(Vector3.UP, strip.rotation.y)
		var first := sheet.count()
		sheet.surface(26, 34, func(along: float, across: float) -> Vector3:
				var spot := Vector2(across * 2.0 - 1.0, along * 2.0 - 1.0)
				# Rounded, uneven edges that slip under the turf.
				spot *= 1.0 - 0.17 * spot.x * spot.x * spot.y * spot.y
				var at := strip.position + turn * Vector3(spot.x * (STRIP.x + 0.5), 0.0, spot.y * (STRIP.y + 0.7))
				var rim := maxf(absf(spot.x), absf(spot.y))
				return Vector3(at.x, _map.height_at(at.x, at.z) + lerpf(0.085, -0.03, smoothstep(0.8 + 0.08 * sin(at.x * 1.7 + at.z * 1.3), 1.0, rim)), at.z),
			func(along: float, across: float) -> Color:
				var ripple := smoothstep(0.55, 0.95, sin(along * 47.0 + 3.0 * sin(across * 9.0)) * sin(across * 15.0 + 2.0 * sin(along * 13.0)))
				return FLOOD.darkened(0.08 * sin(along * 9.0 + across * 5.0)).lerp(Color("d3dcd2"), 0.5 * ripple), false)
		# The meadow shows through where it runs out.
		sheet.overgrow(first, func(at: Vector3) -> float:
			var spot := (at - strip.position) * turn
			var rim := maxf(absf(spot.x) / (STRIP.x + 0.5), absf(spot.z) / (STRIP.y + 0.7))
			return lerpf(FindMesh.BARE, 1.0, smoothstep(0.62, 0.93, rim + 0.04 * sin(at.x * 5.0 + 2.0 * sin(at.z * 4.0)))))
		_add_channel(sheet, Vector2(strip.position.x, strip.position.z))
	_flood = MeshInstance3D.new()
	_flood.mesh = sheet.finish(PlantShapes.material())
	_flood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flood)


## A shallow ditch brings the water over from the stream, under the stepping stones.
func _add_channel(sheet: FindMesh, to: Vector2) -> void:
	var line := _map.streams[0].line
	var from := line[0]
	for i in line.size() - 1:
		var closest := Geometry2D.get_closest_point_to_segment(to, line[i], line[i + 1])
		if closest.distance_to(to) < from.distance_to(to):
			from = closest
	var side := from.direction_to(to).orthogonal()
	sheet.surface(30, 8, func(along: float, across: float) -> Vector3:
			var spot := across * 2.0 - 1.0
			var wide := 0.55 + 0.1 * sin(along * 13.0) + 0.5 * smoothstep(0.6, 1.0, along)
			var at := from.lerp(to, along) + side * (spot * wide + 0.35 * sin(along * 7.0))
			return Vector3(at.x, _map.height_at(at.x, at.y) + lerpf(0.07, -0.03, smoothstep(0.75, 1.0, absf(spot))), at.y),
		func(along: float, across: float) -> Color: return FLOOD.lerp(Color("d3dcd2"), 0.4 * smoothstep(0.5, 0.95, sin(along * 60.0 + 4.0 * sin(across * 7.0)))), false)


## Tools and stores that stand about all year.
func _place_things() -> void:
	for thing: Array in [["fruit_ladder", Vector2(-47.2, -11.6), 1.35, 1.0, Vector3(1.4, 3.0, 1.6)], ["bee_skeps", Vector2(-12.0, -63.2), 0.2, 1.1, Vector3(2.4, 2.0, 0.8)],
			["rod_stack", Vector2(-36.6, 55.2), 2.4, 1.0, Vector3(2.5, 1.2, 0.8)], ["hurdle", Vector2(-0.6, 53.6), 0.25, 1.0, Vector3(2.6, 1.6, 0.2)],
			["hurdle", Vector2(1.9, 48.9), 1.45, 1.0, Vector3(2.6, 1.6, 0.2)]]:
		var body := StaticBody3D.new()
		body.position = _map.on_ground(thing[1])
		body.rotation.y = thing[2]
		if thing[0] == "hurdle":
			# A panel follows the slope.
			var ends := [-1.2, 1.2].map(func(x: float) -> Vector3: return _map.on_ground(thing[1] + Vector2(x, 0.0).rotated(-thing[2])))
			body.rotation.z = asin(clampf((ends[1].y - ends[0].y) / 2.4, -0.4, 0.4))
			body.position.y = (ends[0].y + ends[1].y) / 2.0
		add_child(body)
		_model(thing[0], body, thing[3])
		Props.add_box(body, thing[4], Vector3.UP * thing[4].y * 0.5)


# --- What changes ---------------------------------------------------------------------------------

func _state() -> String:
	return "%s %s" % [super(), GardenCalendar.season_of(Session.clock.day)]


func _show(day: int, hour: float, market: Market) -> void:
	for what in _visitors:
		_welcome(_visitors[what], _work.visitor(what, day, market), VISITOR_SIZE)
	for tree in _trees.size():
		_trees[tree].get_node("Fruit").visible = _work.has_fruit(tree, day, market)
		# The shoots only show once the leaves are down, and while the tree waits for the shears.
		_trees[tree].get_node("Shoots").visible = _work.wants_pruning(tree, day, market) or (GardenCalendar.season_of(day) == GardenCalendar.Season.WINTER and not _work.is_well_kept(tree, market))
	for stool in _stools.size():
		_grow(_stools[stool], _work.stool_age(stool, market))
		_dress(_stools[stool], _work.stool_age(stool, market) >= _work.TALL and _is_catkin_time(day), _work.has_nuts(stool, day, market))
	for strip in _strips.size():
		_plant(strip, _look(strip, day, market))
	for willow in _willows.size():
		var is_cut: bool = _work._since("willow/%d" % willow, market) < _work.PRUNE_REST
		for part: String in ["Rods", "Leaves"]:
			_willows[willow].get_node(part).visible = not is_cut
	_welcome(_sluice, "sluice_open" if _work.is_under_water(day, market) else "sluice_shut", 1.0)
	_sluice.scale = Vector3(1.55, 1.15, 1.15)
	_flood.visible = _work.is_under_water(day, market)
	_welcome(_heaps["windfall"], "windfall_heap" if _work._has_windfalls(day) else "twig_heap", 1.5)
	_welcome(_heaps["sticks"], "stick_heap", 1.5)
	_welcome(_heaps["clay"], "clay_bank", 1.9)
	for what: String in ["windfall", "sticks"]:
		_heaps[what].visible = not _work.is_done(what, day, hour, market)


## The catkins hang from midwinter until the leaves come.
static func _is_catkin_time(day: int) -> bool:
	var date := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	return date >= 92 or date <= 6


## A stool grows a little every few nights.
func _grow(home: Node3D, age: int) -> void:
	var step := 0 if age < _work.YOUNG else mini((age - _work.YOUNG) / 10 + 1, 14)
	if home.get_meta("step", -1) == step:
		return
	home.set_meta("step", step)
	for old in home.get_children():
		if not old.has_meta("stays"):
			home.remove_child(old)
			old.queue_free()
	var crowns := []
	if step == 0:
		_model("hazel_stump", home, 1.15)
		for i in 6:
			crowns.append([Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * 0.45 * (0.4 + 0.12 * i) + Vector3.UP * (0.5 + 0.06 * (i % 3)), 0.27, HAZEL.lightened(0.06 * (i % 2)), Color(1.0, 0.1, 0.0, 1.0)])
		_add_leaves(home, crowns, Foliage.HEDGE_MODEL)
		return
	var size := lerpf(2.1, STOOL_SIZE, step / 14.0)
	home.set_meta("size", size)
	_model("hazel_rods", home, size)
	for crown: Array in TREES.hazel_crowns():
		crowns.append([crown[0] * size, crown[1] * size, HAZEL.darkened(0.05 * (crowns.size() % 3)), Color(1.0, 0.12, 0.0, 1.0)])
	_add_leaves(home, crowns, Foliage.HEDGE_MODEL)


func _dress(home: Node3D, has_tassels: bool, has_nuts: bool) -> void:
	for part: Array in [["Tassels", "hazel_tassels", has_tassels], ["Nuts", "hazel_nuts", has_nuts]]:
		var old := home.get_node_or_null(NodePath(part[0]))
		if part[2] and not old:
			_model(part[1], home, home.get_meta("size", STOOL_SIZE)).name = part[0]
		elif old and not part[2]:
			home.remove_child(old)
			old.queue_free()


func _look(strip: int, day: int, market: Market) -> String:
	var season := GardenCalendar.season_of(day)
	match _work.strip_state(strip, day, market):
		_work.Strip.MOWN:
			return "swathe_green"
		_work.Strip.DRY:
			return "swathe_dry"
		_work.Strip.SHORT:
			return "short"
		_work.Strip.RIPE:
			return "meadow_ripe"
	return ["meadow_young", "meadow_flowers", "meadow_ripe", "short"][season]


func _plant(number: int, look: String) -> void:
	var strip := _strips[number]
	if strip.get_meta("look", "") == look:
		return
	strip.set_meta("look", look)
	for old in strip.get_children():
		old.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = number + 3
	if look.begins_with("swathe"):
		# Three rows, as three passes of the scythe leave them.
		var rows: Array[Transform3D] = []
		for x in ([0, 2] if look == "swathe_dry" else [0, 1, 2]):
			for z in 6:
				rows.append(_on_strip(strip, Vector2((x - 1) * 1.75 + rng.randf_range(-0.1, 0.1), (z - 2.5) * 1.5), PI / 2.0 + rng.randf_range(-0.08, 0.08) + PI * (z % 2), rng.randf_range(1.2, 1.45)))
		_cover(strip, look, rows)
	if look == "swathe_dry":
		# Raked into cocks, ready to fetch.
		_cover(strip, "haycock", [_on_strip(strip, Vector2(0.3, -2.2), 0.4, 1.35), _on_strip(strip, Vector2(-0.4, 1.9), 1.9, 1.2)] as Array[Transform3D])
	var is_short := look == "short" or look.begins_with("swathe")
	var poses: Array[Transform3D] = []
	var tints: Array[Color] = []
	var steps := Vector2i(ceili(STRIP.x / SPACING), ceili(STRIP.y / SPACING))
	for x in range(-steps.x, steps.x + 1):
		for z in range(-steps.y, steps.y + 1):
			var at := (Vector2(x, z) + Vector2(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.4, 0.4))) * SPACING
			var turn := rng.randf() * TAU
			var size := rng.randf_range(0.82, 1.14)
			var rim := maxf(absf(at.x) / STRIP.x, absf(at.y) / STRIP.y)
			if rim > 1.0 + 0.06 * sin(at.x * 2.0 + at.y * 3.0):
				continue
			poses.append(_on_strip(strip, at, turn, size * (1.35 if is_short else 1.65) * lerpf(1.0, 0.8, smoothstep(0.8, 1.0, rim))))
			tints.append(Color.WHITE.darkened(rng.randf() * 0.14))
	_cover(strip, "short_grass" if is_short else look, poses, tints)


## A place on a strip, with its own height, seen from the middle of the strip.
func _on_strip(strip: Node3D, at: Vector2, turn: float, size: float) -> Transform3D:
	var away := strip.transform * Vector3(at.x, 0.0, at.y)
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(at.x, _map.height_at(away.x, away.z) - strip.position.y, at.y))


func _cover(strip: Node3D, id: String, poses: Array[Transform3D], tints: Array[Color] = []) -> void:
	var group := Props.draw_many(strip, _mesh(id), Color.WHITE, poses, tints)
	group.material_override = PlantShapes.material()
	group.visibility_range_end = FAR
	if tints:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Motes over the sluice float above its near bank.
func _mark_width(what: String) -> float:
	return {"tree": 1.3, "stool": 1.4, "hay": 2.2, "willow": 1.2}.get(what.get_slice("/", 0), 0.9)
