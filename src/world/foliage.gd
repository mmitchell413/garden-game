class_name Foliage
extends Node3D
## Trees, bushes and the boundary hedge, all built from one leafy puff drawn many times.

const FOLIAGE_SHADER := preload("res://shaders/foliage.gdshader")
const LEAVES_PER_PUFF := 420
const AREA := 16.0
const TREE_GREENS: Array[Color] = [Color("6d9450"), Color("8aa659"), Palette.KALE, Color("9cae60")]
const HEDGE_GREENS: Array[Color] = [Palette.KALE, Color("557f4c"), Color("4a6f4a")]
const CYPRESS := Color("4d7049")
const BARK := Color("8d6b50")

const FIR := Color("41694c")
const PINE := Color("55794f")
const OLIVE := Color("93a383")
const PALM := Color("6fa04a")
const PALM_BARK := Color("a98d68")

var _map: MapData
var _puffs: Array[Transform3D] = []
var _tints: Array[Color] = []
var _firs: Array[Transform3D] = []
var _fir_tints: Array[Color] = []
var _fronds: Array[Transform3D] = []
var _frond_tints: Array[Color] = []
## For the foliage shader: turns in autumn, which color, blossoms, drops its leaves.
var _habits: Array[Color] = []
var _rng := RandomNumberGenerator.new()


func build(map: MapData) -> void:
	_map = map
	_rng.seed = 23
	for tree: Array in map.land["trees"]:
		var at := map.on_ground(MapData.point_of(tree))
		var in_blossom: bool = tree.size() > 3 and tree[3] == 1.0
		match str(tree[4]) if tree.size() > 4 else str(map.land.get("tree", "")):
			"fir", "pine":
				_add_fir(at, tree[2], FIR if map.land["tree"] == "fir" else PINE)
			"olive":
				_add_olive(at, tree[2])
			"cypress":
				_add_body(at, tree[2] * 0.1, tree[2])
				_add_cypress(at, tree[2] * 1.25)
			"palm":
				_add_palm(at, tree[2])
			_:
				_add_tree(at, tree[2], in_blossom)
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
	_draw(_puffs, _tints, _habits, _make_puff())
	_draw(_firs, _fir_tints, [], _make_fir())
	_draw(_fronds, _frond_tints, [], _make_frond())


## Tiers of drooping branches around a straight trunk.
func _add_fir(at: Vector3, height: float, tint: Color) -> void:
	_add_body(at, height * 0.05, height)
	Paint.part(self, Paint.tube(height * 0.045, height * 0.02, height * 0.8, 10), BARK.darkened(0.2), at + Vector3.UP * height * 0.35)
	_plant_fir(at + Vector3.UP * height * 0.1, height * 0.92, tint)


func _plant_fir(at: Vector3, height: float, tint: Color) -> void:
	var width := height * _rng.randf_range(0.92, 1.12)
	_firs.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(width, height, width)), at))
	_fir_tints.append(tint.lightened(_rng.randf_range(0.0, 0.12)))


## A short, twisted trunk under a silvery crown.
func _add_olive(at: Vector3, height: float) -> void:
	_add_body(at, height * 0.09, height)
	var bend := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
	var from := at - Vector3.UP * 0.2
	for i in 4:
		var to := at + Vector3.UP * height * 0.14 * (i + 1) + bend.rotated(Vector3.UP, i * 1.9) * height * 0.05
		_add_stick(from, to, height * (0.085 - 0.013 * i), height * (0.072 - 0.013 * i))
		from = to
	var crown := at + Vector3.UP * height * 0.72
	for i in 8:
		var out := Vector3(cos(i * 2.4), _rng.randf_range(-0.25, 0.4), sin(i * 2.4)) * height * _rng.randf_range(0.16, 0.27)
		_add_puff(crown + out, height * _rng.randf_range(0.13, 0.19), OLIVE)
		_add_stick(from, crown + out * 0.7, height * 0.025, height * 0.01)


## A leaning trunk with a crown of long fronds and a few coconuts.
func _add_palm(at: Vector3, height: float) -> void:
	_add_body(at, 0.35, height)
	var lean := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * height * _rng.randf_range(0.10, 0.24)
	const PIECES := 9
	var from := at - Vector3.UP * 0.2
	for i in PIECES:
		var share := (i + 1.0) / PIECES
		var to := at + Vector3.UP * height * share + lean * share * share
		_add_stick(from, to, lerpf(0.36, 0.2, share), lerpf(0.29, 0.17, share), PALM_BARK.darkened(0.08 * (i % 2)))
		from = to
	for i in 13:
		var turn := TAU * i / 13.0 + _rng.randf_range(-0.15, 0.15)
		var tilt := _rng.randf_range(-0.55, 0.35)
		var size := height * _rng.randf_range(0.42, 0.52)
		_fronds.append(Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt)).scaled(Vector3.ONE * size), from))
		_frond_tints.append(PALM.lightened(_rng.randf_range(0.0, 0.14)))
	for i in 4:
		Paint.part(self, Paint.ball(0.2), Color("7a5638"), from + Vector3(cos(i * 1.6), -0.9, sin(i * 1.6)) * 0.28)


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
	# Flared roots, then a gentle taper.
	var bark := Paint.lathe([
		Vector2(girth * 2.0, -0.3), Vector2(girth * 1.35, 0.25), Vector2(girth, 0.9),
		Vector2(girth * 0.8, trunk_height * 0.6), Vector2(girth * 0.6, trunk_height * 1.15),
	], 14)
	Paint.part(trunk, bark, BARK)
	for i in 3:
		var branch := Paint.part(trunk, Paint.tube(girth * 0.42, girth * 0.2, height * 0.3, 10), BARK)
		var direction := Vector3(0.75, 1.0, 0.0).normalized().rotated(Vector3.UP, TAU * i / 3.0 + 0.5)
		branch.position = Vector3(0.0, trunk_height * (0.75 + 0.1 * i), 0.0) + direction * height * 0.12
		branch.quaternion = Quaternion(Vector3.UP, direction)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = girth * 1.2
	cylinder.height = trunk_height
	shape.shape = cylinder
	shape.position.y = trunk_height / 2.0
	trunk.add_child(shape)

	var tint := TREE_GREENS[_rng.randi() % TREE_GREENS.size()]
	var habit := Color(1.0, _rng.randf(), 1.0 if in_blossom else 0.0, 1.0)
	var fork := at + Vector3(0.0, trunk_height * 0.8, 0.0)
	var crown := at + Vector3(0.0, height * 0.72, 0.0)
	_add_puff(crown, height * 0.27, tint, habit)
	for i in 6:
		var angle := TAU * i / 6.0 + _rng.randf_range(-0.3, 0.3)
		var reach := height * _rng.randf_range(0.20, 0.26)
		var offset := Vector3(cos(angle) * reach, height * _rng.randf_range(-0.10, 0.04), sin(angle) * reach)
		_add_puff(crown + offset, height * _rng.randf_range(0.15, 0.20), tint, habit)
		_add_limb(fork, crown + offset * 1.25 + Vector3.UP * height * 0.06, girth * 0.3)
	_add_puff(crown + Vector3(0.0, height * 0.18, 0.0), height * 0.19, tint, habit)
	_add_limb(fork, crown + Vector3(0.0, height * 0.24, 0.0), girth * 0.45)


## A bough with a few twigs, hidden by leaves until they fall.
func _add_limb(from: Vector3, to: Vector3, thickness: float) -> void:
	_add_stick(from, to, thickness, thickness * 0.35)
	for i in 3:
		var start := from.lerp(to, 0.5 + 0.15 * i)
		var side := (to - from).normalized().rotated(Vector3.UP, 0.9 if i % 2 == 0 else -0.9) + Vector3.UP * 0.35
		_add_stick(start, start + side.normalized() * from.distance_to(to) * 0.38, thickness * 0.42, thickness * 0.15)


func _add_stick(from: Vector3, to: Vector3, thick: float, thin: float, color := BARK) -> void:
	var length := from.distance_to(to)
	var stick := Paint.part(self, Paint.tube(thick, thin, length, 7), color, (from + to) / 2.0)
	stick.quaternion = Quaternion(Vector3.UP, (to - from) / length)


func _add_hedge() -> void:
	const COUNT := 118
	for i in COUNT:
		var angle := TAU * i / COUNT
		var point := Vector2.from_angle(angle) * (_map.edge + _rng.randf_range(-0.3, 0.9))
		var size := _rng.randf_range(1.5, 2.3)
		_add_puff(_map.on_ground(point) + Vector3(0.0, size * 0.55, 0.0), size, HEDGE_GREENS[i % 3])


## Split rails around the field.
func _add_rail_fence() -> void:
	const COUNT := 84
	const WOOD := Color("9c8468")
	for i in COUNT:
		var from := _map.on_ground(Vector2.from_angle(TAU * i / COUNT) * _map.edge)
		var to := _map.on_ground(Vector2.from_angle(TAU * (i + 1) / COUNT) * _map.edge)
		_add_stick(from - Vector3.UP * 0.2, from + Vector3.UP * 1.5, 0.13, 0.11, WOOD.darkened(0.15))
		for height: float in [0.55, 1.15]:
			_add_stick(from + Vector3.UP * height, to + Vector3.UP * (height + _rng.randf_range(-0.08, 0.08)), 0.08, 0.06, WOOD.lightened(_rng.randf() * 0.1))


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
		for row in 3:
			var point := Vector2.from_angle(angle + row * TAU / COUNT * 0.5) * (reach + _rng.randf_range(-0.08, 0.08))
			var turn := Basis(Vector3.UP, -angle + _rng.randf_range(-0.12, 0.12))
			stones.append(Transform3D(turn.scaled_local(Vector3(_rng.randf_range(0.5, 0.7), 0.42, _rng.randf_range(0.8, 1.05))), _map.on_ground(point) + Vector3.UP * (0.15 + row * 0.36)))
			tints.append(Color("d8c8a8").lerp(Color("b5a58a"), _rng.randf()))
	Props.draw_many(self, Paint.rounded(Vector3.ONE, 0.4), Color.WHITE, stones, tints)


func _add_rocks() -> void:
	var stones: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in 150:
		var angle := TAU * i / 150.0
		var point := Vector2.from_angle(angle) * (_map.edge + _rng.randf_range(-0.4, 1.6))
		var size := _rng.randf_range(1.0, 2.4)
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))
		stones.append(Transform3D(turn.scaled_local(Vector3(1.2, 0.85, 1.0) * size), _map.on_ground(point) + Vector3.UP * size * 0.15))
		tints.append(Color("a7a5ad").lerp(Color("85868f"), _rng.randf()))
	Props.draw_many(self, Paint.rounded(Vector3.ONE, 0.45), Color.WHITE, stones, tints)


## Woods on the hills behind, so the edge of the world never shows.
func _add_woods(kind: String) -> void:
	match kind:
		"fir":
			for i in 230:
				var point := Vector2.from_angle(TAU * i / 230.0) * _rng.randf_range(48.5, 61.0)
				_plant_fir(_map.on_ground(point) - Vector3.UP * 0.5, _rng.randf_range(13.0, 24.0), FIR.lerp(Color("5d8456"), _rng.randf() * 0.6))
		"pine":
			for i in 170:
				var point := Vector2.from_angle(TAU * i / 170.0) * _rng.randf_range(49.0, 62.0)
				if _is_open(point):
					continue
				_plant_fir(_map.on_ground(point) - Vector3.UP * 0.5, _rng.randf_range(6.0, 13.0), PINE.lerp(FIR, _rng.randf()))
		"cypress":
			for i in 90:
				var point := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(48.0, 61.0)
				if _is_open(point) or not _map.is_dry(point):
					continue
				if i % 3 == 0:
					_add_cypress(_map.on_ground(point), _rng.randf_range(6.0, 11.0))
				else:
					var size := _rng.randf_range(1.6, 3.0)
					_add_puff(_map.on_ground(point) + Vector3.UP * size * 0.5, size, OLIVE.lerp(HEDGE_GREENS[0], _rng.randf() * 0.7))
		"":
			for i in 90:
				var point := Vector2.from_angle(TAU * i / 90.0) * _rng.randf_range(50.0, 60.0)
				var size := _rng.randf_range(2.6, 4.4)
				_add_puff(_map.on_ground(point) + Vector3(0.0, size * 0.6, 0.0), size, TREE_GREENS[_rng.randi() % 4],
					Color(1.0 if i % 3 else 0.0, _rng.randf(), 0.0, 0.0))
			# Slim cypresses break up the skyline.
			for i in 16:
				var point := Vector2.from_angle(TAU * i / 16.0 + _rng.randf_range(-0.12, 0.12)) * _rng.randf_range(49.0, 56.0)
				_add_cypress(_map.on_ground(point), _rng.randf_range(6.0, 10.0))


## Whether something tall here would block the view.
func _is_open(point: Vector2) -> bool:
	if not _map.land.has("open"):
		return false
	var open: Dictionary = _map.land["open"]
	return absf(angle_difference(point.angle(), deg_to_rad(open["toward"]))) < deg_to_rad(open["width"] * 0.5 + 6.0)


func _add_cypress(at: Vector3, height: float) -> void:
	var basis := Basis.from_scale(Vector3(height * 0.13, height * 0.5, height * 0.13))
	_puffs.append(Transform3D(basis, at + Vector3(0.0, height * 0.42, 0.0)))
	_tints.append(CYPRESS)
	_habits.append(Color(0.0, 0.0, 0.0, 0.0))


func _add_bushes(map: MapData) -> void:
	for pair: Array in map.land["bushes"]:
		var spot := MapData.point_of(pair)
		if not map.is_dry(spot):
			continue
		_add_bush_body(map.on_ground(spot))
		for i in 3:
			var point := spot + Vector2.from_angle(TAU * i / 3.0 + _rng.randf()) * 0.6
			var size := _rng.randf_range(0.6, 1.0)
			_add_puff(map.on_ground(point) + Vector3(0.0, size * 0.55, 0.0), size, HEDGE_GREENS[i % 3])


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


func _add_puff(at: Vector3, radius: float, tint: Color, habit := Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var basis := Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0.0))
	_puffs.append(Transform3D(basis.scaled(Vector3(1.0, 0.88, 1.0) * radius), at))
	_tints.append(tint.lightened(_rng.randf_range(0.0, 0.10)))
	_habits.append(habit)


## Draws one leafy shape in many places. They are grouped by area, so the ones out of view,
## or out of a shadow's reach, are skipped.
func _draw(places: Array[Transform3D], tints: Array[Color], habits: Array[Color], mesh: ArrayMesh) -> void:
	var material := ShaderMaterial.new()
	material.shader = FOLIAGE_SHADER
	mesh.surface_set_material(0, material)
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
			multimesh.set_instance_color(i, tints[members[i]])
			multimesh.set_instance_custom_data(i, habits[members[i]] if members[i] < habits.size() else Color(0.0, 0.0, 0.0, 0.0))
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		add_child(instance)


## Seven skirts of pointed branches, one unit tall.
func _make_fir() -> ArrayMesh:
	const TIERS := 7
	const POINTS := 11
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_color(Color.WHITE)
	for tier in TIERS:
		var share := float(tier) / TIERS
		var top := Vector3.UP * (0.30 + 0.70 * (tier + 1.0) / TIERS)
		var radius := lerpf(0.24, 0.06, share)
		var low := 0.86 * share
		for i in POINTS:
			var angle := TAU * (i + 0.5 * (tier % 2)) / POINTS
			var out := Vector3(cos(angle), 0.0, sin(angle))
			var before := Vector3(cos(angle - PI / POINTS), 0.0, sin(angle - PI / POINTS))
			var after := Vector3(cos(angle + PI / POINTS), 0.0, sin(angle + PI / POINTS))
			var tip := out * radius * rng.randf_range(0.92, 1.12) + Vector3.UP * (low + rng.randf_range(-0.015, 0.015))
			var notch := Vector3.UP * (low + 0.045)
			var shade := rng.randf_range(0.2, 0.8)
			for corner: Array in [
				[top, out], [before * radius * 0.7 + notch, before], [tip, out], [top, out], [tip, out], [after * radius * 0.7 + notch, after],
			]:
				var facing: Vector3 = corner[1]
				_leaf_vertex(surface, corner[0], (facing + Vector3.UP * 0.75).normalized(), shade)
	return surface.commit()


## One palm frond, reaching along -Z and arching down, one unit long.
func _make_frond() -> ArrayMesh:
	const STEPS := 15
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_color(Color.WHITE)
	var spine: Array[Vector3] = []
	for i in STEPS + 1:
		var share := float(i) / STEPS
		spine.append(Vector3(0.0, 0.30 * share - 0.62 * share * share * share, -share * (1.0 - 0.16 * share * share)))
	for i in STEPS:
		var width := Vector3.RIGHT * 0.012
		for corner: Vector3 in [spine[i] - width, spine[i] + width, spine[i + 1], spine[i] + width, spine[i + 1] + width, spine[i + 1]]:
			_leaf_vertex(surface, corner, Vector3.UP, 0.9)
		var share := (i + 0.5) / STEPS
		var reach := 0.27 * sin(PI * clampf(share * 0.86 + 0.12, 0.0, 1.0))
		for side: float in [-1.0, 1.0]:
			var root := spine[i]
			var next := spine[i + 1]
			var tip := root.lerp(next, 0.5) + Vector3(side * reach, -reach * 0.42, -reach * 0.55)
			var normal := Vector3(side * 0.35, 1.0, 0.0).normalized()
			var shade := rng.randf_range(0.2, 0.8)
			for corner: Vector3 in [root, root.lerp(next, 0.85), tip]:
				_leaf_vertex(surface, corner, normal, shade)
	return surface.commit()


## A ball covered in overlapping leaves. Leaves keep the ball's normals so it shades as
## one soft shape.
func _make_puff() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_color(Color.WHITE)
	var core := Paint.ball(0.86)
	core.radial_segments = 14
	core.rings = 7
	var arrays := core.get_mesh_arrays()
	var core_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		_leaf_vertex(surface, core_vertices[index], core_vertices[index].normalized(), 0.0)
	for i in LEAVES_PER_PUFF:
		# A golden-angle spiral spreads leaves evenly over the ball.
		var y := 1.0 - 2.0 * (i + 0.5) / LEAVES_PER_PUFF
		var ring := sqrt(1.0 - y * y)
		var angle := i * 2.39996
		var normal := Vector3(cos(angle) * ring, y, sin(angle) * ring)
		var tangent := normal.cross(Vector3.UP if absf(y) < 0.95 else Vector3.RIGHT).normalized()
		tangent = tangent.rotated(normal, rng.randf() * TAU)
		var side := normal.cross(tangent)
		var root := normal * rng.randf_range(0.80, 0.92)
		var tip := root + (tangent + normal * rng.randf_range(0.35, 0.8)).normalized() * rng.randf_range(0.20, 0.30)
		var middle := root.lerp(tip, 0.45)
		var left := middle - side * 0.075
		var right := middle + side * 0.075
		var shade := rng.randf()
		for corner: Vector3 in [root, left, tip, root, tip, right]:
			_leaf_vertex(surface, corner, normal, shade)
	return surface.commit()


func _leaf_vertex(surface: SurfaceTool, at: Vector3, normal: Vector3, shade: float) -> void:
	surface.set_normal(normal)
	surface.set_uv(Vector2(shade, 1.0))
	surface.add_vertex(at)
