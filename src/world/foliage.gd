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

## Position on the map, height, and whether the tree is in blossom.
const TREES: Array[Array] = [
	[Vector2(-25.0, -14.0), 8.5, false],
	[Vector2(-4.0, -29.0), 7.5, false],
	[Vector2(19.0, -23.0), 10.5, false],
	[Vector2(30.0, -11.0), 6.5, true],
	[Vector2(-29.0, 6.0), 7.0, true],
	[Vector2(-23.0, 32.0), 9.0, false],
	[Vector2(8.0, 29.0), 8.0, false],
	[Vector2(27.0, 25.0), 9.5, false],
	[Vector2(-37.0, -6.0), 9.0, false],
	[Vector2(37.0, 2.0), 7.5, false],
]

var _puffs: Array[Transform3D] = []
var _tints: Array[Color] = []
## For the foliage shader: turns in autumn, which color, blossoms, drops its leaves.
var _habits: Array[Color] = []
var _rng := RandomNumberGenerator.new()


func build(map: MapData) -> void:
	_rng.seed = 23
	for tree in TREES:
		_add_tree(map.on_ground(tree[0]), tree[1], tree[2])
	_add_hedge(map)
	_add_bushes(map)
	_draw_puffs()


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


func _add_stick(from: Vector3, to: Vector3, thick: float, thin: float) -> void:
	var length := from.distance_to(to)
	var stick := Paint.part(self, Paint.tube(thick, thin, length, 7), BARK, (from + to) / 2.0)
	stick.quaternion = Quaternion(Vector3.UP, (to - from) / length)


func _add_hedge(map: MapData) -> void:
	const COUNT := 118
	for i in COUNT:
		var angle := TAU * i / COUNT
		var point := Vector2.from_angle(angle) * (MapData.EDGE_RADIUS + _rng.randf_range(-0.3, 0.9))
		var size := _rng.randf_range(1.5, 2.3)
		_add_puff(map.on_ground(point) + Vector3(0.0, size * 0.55, 0.0), size, HEDGE_GREENS[i % 3])
	# Woods on the hills behind, so the edge of the world never shows.
	for i in 90:
		var point := Vector2.from_angle(TAU * i / 90.0) * _rng.randf_range(50.0, 60.0)
		var size := _rng.randf_range(2.6, 4.4)
		_add_puff(map.on_ground(point) + Vector3(0.0, size * 0.6, 0.0), size, TREE_GREENS[_rng.randi() % 4],
			Color(1.0 if i % 3 else 0.0, _rng.randf(), 0.0, 0.0))


	# Slim cypresses break up the skyline.
	for i in 16:
		var point := Vector2.from_angle(TAU * i / 16.0 + _rng.randf_range(-0.12, 0.12)) * _rng.randf_range(49.0, 56.0)
		var height := _rng.randf_range(6.0, 10.0)
		var basis := Basis.from_scale(Vector3(height * 0.13, height * 0.5, height * 0.13))
		_puffs.append(Transform3D(basis, map.on_ground(point) + Vector3(0.0, height * 0.42, 0.0)))
		_tints.append(CYPRESS)
		_habits.append(Color(0.0, 0.0, 0.0, 0.0))


func _add_bushes(map: MapData) -> void:
	var spots: Array[Vector2] = [
		Vector2(-18.6, -21.0), Vector2(-18.0, -18.8), Vector2(-7.6, -22.0), Vector2(-7.0, -24.4),
		Vector2(35.4, 6.0), Vector2(33.6, 13.8), Vector2(29.0, 17.0), Vector2(-33.0, 20.0),
		Vector2(14.0, 21.0), Vector2(-16.0, 14.5), Vector2(24.0, -14.0), Vector2(-30.0, -24.0),
	]
	for spot in spots:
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


## Puffs are grouped by area so the ones out of view, or out of a shadow's reach, are skipped.
func _draw_puffs() -> void:
	var material := ShaderMaterial.new()
	material.shader = FOLIAGE_SHADER
	var mesh := _make_puff()
	mesh.surface_set_material(0, material)
	var areas: Dictionary[Vector2i, PackedInt32Array] = {}
	for i in _puffs.size():
		var at := _puffs[i].origin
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
			multimesh.set_instance_transform(i, _puffs[members[i]])
			multimesh.set_instance_color(i, _tints[members[i]])
			multimesh.set_instance_custom_data(i, _habits[members[i]])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		add_child(instance)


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
