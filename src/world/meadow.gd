class_name Meadow
extends Node3D
## Grass and wildflowers, drawn in square patches so distant or hidden ones cost nothing.

const CLOVER := preload("res://assets/models/scenery/clover.glb")
const TUFT := preload("res://assets/models/scenery/tuft.glb")
const DAISY := preload("res://assets/models/scenery/daisy.glb")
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

const ROOT_SIZE := MapData.SIZE * 8

static var _tuft: ArrayMesh

var _grass_material := ShaderMaterial.new()
var _ground: ShaderMaterial
var _roots: Image
var _map: MapData
var _patches: Array[MultiMeshInstance3D] = []


func build(map: MapData, ground: ShaderMaterial = null) -> void:
	_ground = ground
	if _ground:
		_roots = Image.create_empty(ROOT_SIZE, ROOT_SIZE, false, Image.FORMAT_R8)
	_map = map
	_grass_material.shader = GRASS_SHADER
	if _ground:
		_grass_material.set_shader_parameter("contacts", _ground.get_shader_parameter("contacts"))
		_grass_material.set_shader_parameter("ground_size", float(MapData.SIZE))
	_grass_material.set_shader_parameter("fade_distance", DRAW_DISTANCE)
	var clover := GardenKit.mesh(CLOVER)
	var tuft := _tuft_mesh()
	var flower := GardenKit.mesh(DAISY)
	var flower_material := ShaderMaterial.new()
	flower_material.shader = FLOWER_SHADER

	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var steps := ceili(_map.edge * 2.0 / PATCH)
	for iz in steps:
		for ix in steps:
			var corner := Vector2(ix, iz) * PATCH - Vector2.ONE * _map.edge
			_add_grass(map, corner, tuft, clover, rng)
			_add_flowers(map, corner, flower, flower_material, rng)
	if _ground:
		_roots.generate_mipmaps()
		_ground.set_shader_parameter("grass_roots", ImageTexture.create_from_image(_roots))
		_roots = null
	set_density(Settings.grass_density)


## Reuse the same roots, tips and bend coordinates with fewer cross sections
## when the extra curvature is smaller than a pixel.
static func _tuft_mesh() -> ArrayMesh:
	if _tuft:
		return _tuft
	var arrays := GardenKit.mesh(TUFT).surface_get_arrays(0)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var ribbons: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var grid := PackedInt32Array()
	grid.resize(4 * 7 * 2)
	for i in uv.size():
		var row := roundi(ribbons[i].x * 3) * 7 + roundi(uv[i].y * 6)
		grid[row * 2 + roundi(uv[i].x)] = i
	var coarse := PackedInt32Array()
	for blade in 4:
		var first := blade * 14
		for j in [0, 6]:
			var a: int = first + j
			for offset in [0, 1, 7, 7, 6, 0]:
				coarse.append(grid[a + offset])
	_tuft = ArrayMesh.new()
	_tuft.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {0.009: coarse})
	return _tuft


## Shows a share of the tufts, from 0 to 1.
func set_density(density: float) -> void:
	if _ground:
		_ground.set_shader_parameter("root_strength", density)
	for patch in _patches:
		patch.multimesh.visible_instance_count = roundi(patch.multimesh.instance_count * density)


## Tells the grass where gnomes are standing so it can lean out of the way.
func set_gnomes(positions: PackedVector4Array) -> void:
	_grass_material.set_shader_parameter("gnomes", positions)


## Where beds and paths keep the grass away.
func set_built(built: Texture2D) -> void:
	_grass_material.set_shader_parameter("built", built)


func _add_grass(map: MapData, corner: Vector2, mesh: Mesh, clover: Mesh, rng: RandomNumberGenerator) -> void:
	var leaves: Array[Transform3D] = []
	var tints: Array[Color] = []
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
		# One texel per tuft. Filtering blends nearby roots into a shared pool of shade.
		if _roots:
			var pixel := Vector2i((point / MapData.SIZE + Vector2.ONE * 0.5) * ROOT_SIZE)
			if pixel.x >= 0 and pixel.y >= 0 and pixel.x < ROOT_SIZE and pixel.y < ROOT_SIZE:
				_roots.set_pixelv(pixel, Color.WHITE)
		var spread := rng.randf_range(0.8, 1.25)
		var angle := rng.randf() * TAU
		var phase := rng.randf()
		if is_lawn and roll < 0.09 + 0.075 * sin(point.x * 3.0 + sin(point.y * 4.0)):
			var size := Vector3(spread, height, spread)
			leaves.append(Transform3D(Basis(Vector3.UP, angle).scaled(size), map.on_ground(point) - Vector3.UP * 0.02))
			tints.append(Color(1.0, phase, 0.0))
			continue
		var basis := Basis(Vector3.UP, angle).scaled(Vector3(spread, height, spread))
		transforms.append(Transform3D(basis, map.on_ground(point) - Vector3(0.0, 0.02, 0.0)))
		extras.append(Color(1.0 if is_lawn else 0.0, phase, 0.0))
	var patch := _add_patch(mesh, transforms, extras, _grass_material)
	if patch:
		_patches.append(patch)
	patch = _add_patch(clover, leaves, tints, _grass_material)
	if patch:
		_patches.append(patch)


func _add_flowers(map: MapData, corner: Vector2, mesh: Mesh, material: Material, rng: RandomNumberGenerator) -> void:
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
	_add_patch(mesh, transforms, extras, material)


func _can_grow(point: Vector2, path_gap: float) -> bool:
	return (point.length() < _map.edge
		and _map.path_distance(point) > path_gap
		and _map.is_dry(point)
		and point.distance_to(_map.tunnel) > 2.2
		and _map.pond_distance(point) > 0.9
		and point.distance_to(_map.cottage) > MapData.COTTAGE_RADIUS - 0.4)


func _add_patch(mesh: Mesh, transforms: Array[Transform3D], extras: Array[Color], material: Material) -> MultiMeshInstance3D:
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
	instance.material_override = material
	instance.position = center
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = DRAW_DISTANCE + PATCH
	add_child(instance)
	return instance
