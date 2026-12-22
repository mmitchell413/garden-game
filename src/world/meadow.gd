class_name Meadow
extends Node3D
## Grass and wildflowers, drawn in square patches so distant or hidden ones cost nothing.

const GRASS_SHADER := preload("res://shaders/grass.gdshader")
const FLOWER_SHADER := preload("res://shaders/flower.gdshader")
const PATCH := 8.0
const MEADOW_TUFTS := 13.0
const LAWN_TUFTS := 17.0
const FLOWERS := 0.32
const DRAW_DISTANCE := 48.0
const FLOWER_COLORS: Array[Color] = [
	Palette.CREAM, Palette.BUTTER, Color("dd8a9a"), Color("9a86c4"), Palette.CREAM,
]

var _grass_material := ShaderMaterial.new()
var _map: MapData
var _patches: Array[MultiMeshInstance3D] = []


func build(map: MapData) -> void:
	_map = map
	_grass_material.shader = GRASS_SHADER
	_grass_material.set_shader_parameter("fade_distance", DRAW_DISTANCE)
	var tuft := _make_tuft()
	tuft.surface_set_material(0, _grass_material)
	var flower_material := ShaderMaterial.new()
	flower_material.shader = FLOWER_SHADER
	var flower := _make_flower()
	flower.surface_set_material(0, flower_material)

	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var steps := ceili(_map.edge * 2.0 / PATCH)
	for iz in steps:
		for ix in steps:
			var corner := Vector2(ix, iz) * PATCH - Vector2.ONE * _map.edge
			_add_grass(map, corner, tuft, rng)
			_add_flowers(map, corner, flower, rng)
	set_density(Settings.grass_density)


## Shows a share of the tufts, from 0 to 1.
func set_density(density: float) -> void:
	for patch in _patches:
		patch.multimesh.visible_instance_count = roundi(patch.multimesh.instance_count * density)


## Tells the grass where gnomes are standing so it can lean out of the way.
func set_gnomes(positions: PackedVector4Array) -> void:
	_grass_material.set_shader_parameter("gnomes", positions)


## Where beds and paths keep the grass away.
func set_built(built: Texture2D) -> void:
	_grass_material.set_shader_parameter("built", built)


func _add_grass(map: MapData, corner: Vector2, mesh: Mesh, rng: RandomNumberGenerator) -> void:
	var transforms: Array[Transform3D] = []
	var extras: Array[Color] = []
	for i in roundi(PATCH * PATCH * LAWN_TUFTS):
		var point := corner + Vector2(rng.randf(), rng.randf()) * PATCH
		var roll := rng.randf()
		var garden := MapData.garden_distance(point)
		var is_lawn := garden < 0.0
		if not is_lawn and roll > MEADOW_TUFTS / LAWN_TUFTS:
			continue
		if not _can_grow(point, 1.05):
			continue
		var height := rng.randf_range(0.10, 0.17) if is_lawn else rng.randf_range(0.26, 0.55) * float(_map.land.get("meadow_height", 1.0))
		# Grass thins out and shortens beside paths, water and the cottage.
		height *= clampf((_map.path_distance(point) - 0.8) * 0.55, 0.3, 1.0)
		var spread := rng.randf_range(0.8, 1.25)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(spread, height, spread))
		transforms.append(Transform3D(basis, map.on_ground(point) - Vector3(0.0, 0.02, 0.0)))
		extras.append(Color(1.0 if is_lawn else 0.0, rng.randf(), 0.0))
	var patch := _add_patch(mesh, transforms, extras)
	if patch:
		_patches.append(patch)


func _add_flowers(map: MapData, corner: Vector2, mesh: Mesh, rng: RandomNumberGenerator) -> void:
	var transforms: Array[Transform3D] = []
	var extras: Array[Color] = []
	for i in roundi(PATCH * PATCH * FLOWERS):
		# Flowers grow in loose drifts of one colour.
		var middle := corner + Vector2(rng.randf(), rng.randf()) * PATCH
		if rng.randf() > 0.3:
			continue
		var color := FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()]
		for j in rng.randi_range(2, 6):
			var point := middle + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.1, 1.1)
			if MapData.garden_distance(point) < 0.6 or not _can_grow(point, 1.2):
				continue
			var size := rng.randf_range(0.75, 1.25)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			transforms.append(Transform3D(basis, map.on_ground(point)))
			extras.append(color)
	_add_patch(mesh, transforms, extras)


func _can_grow(point: Vector2, path_gap: float) -> bool:
	return (point.length() < _map.edge
		and _map.path_distance(point) > path_gap
		and _map.is_dry(point)
		and point.distance_to(_map.tunnel) > 2.2
		and _map.pond_distance(point) > 0.9
		and point.distance_to(_map.cottage) > MapData.COTTAGE_RADIUS - 0.4)


func _add_patch(mesh: Mesh, transforms: Array[Transform3D], extras: Array[Color]) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	# Without instance colours the Compatibility renderer turns vertex colours black.
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	# Placing the patch at its own centre lets distance culling measure from there.
	var center := Vector3.ZERO
	for transform_3d in transforms:
		center += transform_3d.origin / transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i].translated(-center))
		multimesh.set_instance_color(i, Color.WHITE)
		multimesh.set_instance_custom_data(i, extras[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.position = center
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = DRAW_DISTANCE + PATCH
	add_child(instance)
	return instance


## Five curved blades fanned around a point, one unit tall.
func _make_tuft() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 5:
		var angle := TAU * blade / 5.0 + 0.4 * (blade % 2)
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-out.z, 0.0, out.x) * 0.028
		var root := out * 0.048
		var middle := out * 0.087 + Vector3.UP * (0.65 - 0.08 * (blade % 3))
		var tip := out * (0.158 + 0.025 * (blade % 3)) + Vector3.UP * (1.0 - 0.13 * (blade % 3))
		var corners: Array[Vector3] = [
			root - side, root + side, middle - side * 0.69,
			root + side, middle + side * 0.69, middle - side * 0.69,
			middle - side * 0.69, middle + side * 0.69, tip,
		]
		for corner in corners:
			surface.set_normal(Vector3.UP)
			surface.set_uv(Vector2(0.0, corner.y))
			surface.add_vertex(corner)
	surface.index()
	return surface.commit()


## A stem with a leaf and a small open flower. UV.x is 1 on petals.
func _make_flower() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color("5d8f3a")
	var yellow := Color("f2b632")
	var head := Vector3(0.0, 0.5, 0.0)
	for turn: Vector3 in [Vector3(0.018, 0.0, 0.0), Vector3(0.0, 0.0, 0.018)]:
		_flower_triangle(surface, -turn, turn, head, green, 0.0)
	_flower_triangle(surface, Vector3.ZERO, Vector3(0.14, 0.16, 0.03), Vector3(0.05, 0.22, -0.02), green, 0.0)
	const PETALS := 7
	for i in PETALS:
		var left := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i - 0.42) / PETALS)
		var middle := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / PETALS)
		var right := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 0.42) / PETALS)
		var lift := Vector3(0.0, 0.03, 0.0)
		_flower_triangle(surface, head, head + left * 0.085 + lift, head + middle * 0.12 + lift, Color.WHITE, 1.0)
		_flower_triangle(surface, head, head + middle * 0.12 + lift, head + right * 0.085 + lift, Color.WHITE, 1.0)
	const CENTER_SIDES := 6
	for i in CENTER_SIDES:
		var from := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / CENTER_SIDES) * 0.04
		var to := Vector3.FORWARD.rotated(Vector3.UP, TAU * (i + 1) / CENTER_SIDES) * 0.04
		var raised := head + Vector3(0.0, 0.03, 0.0)
		_flower_triangle(surface, head + Vector3(0.0, 0.05, 0.0), raised + from, raised + to, yellow, 0.0)
	return surface.commit()


func _flower_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, petal: float) -> void:
	for corner: Vector3 in [a, b, c]:
		surface.set_color(color)
		surface.set_normal(Vector3.UP)
		surface.set_uv(Vector2(petal, 0.0))
		surface.add_vertex(corner)
