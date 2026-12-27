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

const ROOTS_EACH := 8

static var _tuft: ArrayMesh

var _grass_material := ShaderMaterial.new()
var _flower_material := ShaderMaterial.new()
var _ground: ShaderMaterial
var _roots: Image
var _has_scree := false
## Pollen discs on tall meadow daisies. Same seeded poses as the flower shader.
var daisies: Array[Vector3] = []
var _map: MapData
var _patches: Array[MultiMeshInstance3D] = []


func build(map: MapData, ground: ShaderMaterial = null) -> void:
	_ground = ground
	if _ground:
		_roots = Image.create_empty(map.size * ROOTS_EACH, map.size * ROOTS_EACH, false, Image.FORMAT_R8)
	_map = map
	_has_scree = map.land.get("grounds", {}).has("scree")
	_grass_material.shader = GRASS_SHADER
	_grass_material.set_shader_parameter("ground_size", float(map.size))
	if _ground:
		_grass_material.set_shader_parameter("contacts", _ground.get_shader_parameter("contacts"))
	_grass_material.set_shader_parameter("fade_distance", DRAW_DISTANCE)
	var clover := GardenKit.mesh(CLOVER)
	var tuft := _tuft_mesh()
	var flower := GardenKit.mesh(DAISY)
	_flower_material.shader = FLOWER_SHADER
	_flower_material.set_shader_parameter("ground_size", float(map.size))

	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var steps := ceili(_map.outer * 2.0 / PATCH)
	for iz in steps:
		for ix in steps:
			var corner := Vector2(ix, iz) * PATCH - Vector2.ONE * _map.outer
			if _is_out_of_reach(corner):
				continue
			_add_grass(map, corner, tuft, clover, rng)
			_add_flowers(map, corner, flower, _flower_material, rng)
	if not map.approach_kind.is_empty():
		_lawn_flowers(flower)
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
	PieceModel.stone_finish().set_shader_parameter("gnomes", positions)
	if _ground:
		_ground.set_shader_parameter("gnomes", positions)


## Where beds and paths keep the grass away.
func set_built(built: Texture2D) -> void:
	_grass_material.set_shader_parameter("built", built)
	_flower_material.set_shader_parameter("built", built)


## Where decorations stand, as a picture of the whole land.
func set_stood(stood: Texture2D) -> void:
	for material: ShaderMaterial in [_grass_material, _flower_material]:
		material.set_shader_parameter("stood", stood)


## Whether a patch of a bigger garden lies past its edge or under the sea.
func _is_out_of_reach(corner: Vector2) -> bool:
	if not _map.land.has("grounds"):
		return false
	var middle := corner + Vector2.ONE * PATCH / 2.0
	if middle.length() > _map.outer + PATCH * 0.75:
		return true
	for x in 5:
		for y in 5:
			if _map.is_dry(corner + Vector2(x, y) * PATCH / 4.0):
				return false
	return true


func _add_grass(map: MapData, corner: Vector2, mesh: Mesh, clover: Mesh, rng: RandomNumberGenerator) -> void:
	var leaves: Array[Transform3D] = []
	var tints: Array[Color] = []
	var transforms: Array[Transform3D] = []
	var extras: Array[Color] = []
	# A bigger garden has long stretches without lawn, which need no dice for its extra tufts.
	var share := 1.0
	var middle := corner + Vector2.ONE * PATCH / 2.0
	if map.land.has("grounds") and MapData.garden_distance(middle) > PATCH * 0.75:
		share = MEADOW_TUFTS / LAWN_TUFTS
	for i in roundi(PATCH * PATCH * LAWN_TUFTS * share):
		var point := corner + Vector2(rng.randf(), rng.randf()) * PATCH
		var roll := rng.randf() * share
		var garden := MapData.garden_distance(point)
		var is_lawn := garden < 0.0
		if not is_lawn and roll > MEADOW_TUFTS / LAWN_TUFTS:
			continue
		if point.length() >= _map.outer:
			continue
		var path := _map.path_distance(point)
		if path <= 1.05 or not _is_free_ground(point):
			continue
		# Match the ground wash through the fence line. Keep a single random
		# sample so changes in blade height leave flower and clover positions alone.
		var lawn := 1.0 - smoothstep(-0.62, 0.89, garden)
		var growth := rng.randf()
		var tall := lerpf(0.26, 0.55, growth) * float(_map.land.get("meadow_height", 1.0))
		# Group long blades in drifts so the lawn has both hollows and ridges.
		var drift_height := sin(point.x * 3.6 + sin(point.y * 4.8)) * cos(point.y * 2.7 + point.x)
		var height := lerpf(tall, lerpf(0.112, 0.235, growth) * (1.0 + 0.35 * drift_height), lawn)
		# Grass thins out and shortens beside paths, water and the cottage.
		height *= clampf((path - 0.8) * 0.8, 0.4, 1.0)
		# Taller banks form in pockets along the path, separated by mown gaps.
		var verge := (1.0 - smoothstep(1.48, 2.47, path)) * (1.0 - lawn)
		var bank := smoothstep(-0.25, 0.71, sin(point.x * 1.51) + cos(point.y * 1.39))
		height *= 1.0 + 0.57 * verge * bank
		# One texel per tuft. Filtering blends nearby roots into a shared pool of shade.
		if _roots:
			var pixel := Vector2i((point + Vector2.ONE * _map.half) * ROOTS_EACH)
			if pixel.x >= 0 and pixel.y >= 0 and pixel.x < _roots.get_width() and pixel.y < _roots.get_height():
				_roots.set_pixelv(pixel, Color.WHITE)
		var spread := rng.randf_range(0.8, 1.25)
		var angle := rng.randf() * TAU
		var phase := rng.randf()
		if is_lawn and roll < 0.09 + 0.075 * sin(point.x * 3.0 + sin(point.y * 4.0)):
			var size := Vector3(spread, height, spread)
			leaves.append(Transform3D(Basis(Vector3.UP, angle).scaled(size), map.on_ground(point) - Vector3.UP * 0.02))
			tints.append(Color(lawn, phase, 0.0))
			continue
		var basis := Basis(Vector3.UP, angle).scaled(Vector3(spread, height, spread))
		transforms.append(Transform3D(basis, map.on_ground(point) - Vector3(0.0, 0.02, 0.0)))
		extras.append(Color(lawn, phase, 0.0))
		# Short shoots grow beside the oldest tufts. Derive them from existing
		# samples to keep flowers and clover stable as the density changes.
		var companion := is_lawn and phase < 0.58 + 0.29 * drift_height
		# Extra shoots close the bare strip where the meadow meets the path.
		var filler := not is_lawn and path < 3.8 and phase < 0.62
		if path > 1.16 and (companion or filler or phase < 0.78 * verge * bank):
			var shoot := point + Vector2.from_angle(angle) * (0.095 + 0.18 * phase)
			var size := Vector3(spread * 0.72, height * (0.55 + 0.34 * phase), spread * 0.72)
			var drift := Basis(Vector3.UP, angle + 2.31).scaled(size)
			transforms.append(Transform3D(drift, map.on_ground(shoot) - Vector3.UP * 0.009))
			extras.append(Color(lawn, 1.0 - phase, 0.0))
	var patch := _add_patch(mesh, transforms, extras, _grass_material)
	if patch:
		_patches.append(patch)
	patch = _add_patch(clover, leaves, tints, _grass_material)
	if patch:
		_patches.append(patch)


# Loose islands of oxeyes and buttercups flank the open working aisle.
# The flower shader already retires each stem as a square is developed.
func _lawn_flowers(mesh: Mesh) -> void:
	var poses: Array[Transform3D] = []
	var colors: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 347
	for center: Vector2 in [Vector2(-8, -7.1), Vector2(6.87, -5.2), Vector2(-11, -1),
			Vector2(9, 2), Vector2(-7.8, 6.3), Vector2(5.1, 8.1), Vector2(12.1, -7.6)]:
		var turn := center.x * 0.8
		for i in 57:
			var radius := sqrt(rng.randf())
			var delta := Vector2.from_angle(i * 2.4) * radius * Vector2(2.53, 1.04)
			var point := center + delta.rotated(turn)
			if absf(point.x) < 5.28 and point.y < -1.0:
				continue
			var size := (1.0 - 0.57 * radius) * rng.randf_range(1.16, 2.35)
			var pose := Basis(Vector3.UP, i * 1.87).scaled(Vector3.ONE * size)
			poses.append(Transform3D(pose, _map.on_ground(point)))
			colors.append(Palette.CREAM if sin(turn + delta.x * 2.7) > -0.46 else Palette.BUTTER)
	_add_patch(mesh, poses, colors, _flower_material)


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
			if MapData.garden_distance(point) < 0.6:
				# Short daisies in the clover. Keep the surrounding meadow's seed sequence.
				if j < 3 and _can_grow(point, 1.2):
					var turn := point.x * 17.0 + point.y * 31.0
					var scale := 0.39 + 0.13 * sin(turn)
					transforms.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * scale), map.on_ground(point)))
					extras.append(Palette.BUTTER if j == 2 else Palette.CREAM)
					# Small, irregular companions grow beside some established daisies.
					if j == 0 and sin(turn) > -0.45:
						for k in 2:
							var next := point + Vector2.from_angle(turn + 2.27 * k) * (0.13 + 0.09 * k)
							if _can_grow(next, 1.2):
								var bud := Basis(Vector3.UP, turn + k).scaled(Vector3.ONE * scale * (0.61 + 0.19 * k))
								transforms.append(Transform3D(bud, map.on_ground(next)))
								extras.append(Palette.CREAM if k else Palette.BUTTER)
				continue
			if not _can_grow(point, 1.2):
				continue
			var size := rng.randf_range(0.75, 1.25)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			var pose := Transform3D(basis, map.on_ground(point))
			transforms.append(pose)
			if size > 1.04 and point.length() < MapData.EDGE_RADIUS - 2.0:
				daisies.append(pose * (Vector3.UP * 0.535))
			extras.append(color)
	_verge_flowers(corner, transforms, extras)
	_add_patch(mesh, transforms, extras, material)


# Plant short ribbons in the space between the mown path and taller grass.
# Use an independent seed per patch so changing the verge cannot reshuffle
# the rest of the meadow. Reuse its seasonal flower mesh and draw call.
func _verge_flowers(corner: Vector2, transforms: Array[Transform3D], extras: Array[Color]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(int(corner.x), 173, int(corner.y)))
	for sample in 24:
		var center := corner + Vector2(rng.randf(), rng.randf()) * PATCH
		if MapData.garden_distance(center) < 0.94 or center.length() >= _map.outer:
			continue
		var path := _map.path_distance(center)
		var bank := _map.pond_distance(center)
		if not ((path > 1.22 and path < 2.18) or (bank > 1.18 and bank < 1.92)):
			continue
		var axis := Vector2.from_angle(rng.randf() * TAU)
		var color := FLOWER_COLORS[rng.randi_range(0, FLOWER_COLORS.size() - 1)]
		for i in rng.randi_range(5, 10):
			var offset := axis * rng.randf_range(-0.78, 0.78) + axis.orthogonal() * rng.randf_range(-0.31, 0.31)
			var point := center + offset
			if MapData.garden_distance(point) < 0.46 or not _can_grow(point, 1.08):
				continue
			var size := rng.randf_range(0.57, 1.03) * (1.0 - offset.length() * 0.41)
			var tilt := rng.randf_range(-0.29, 0.29)
			var basis := Basis.from_euler(Vector3(tilt, rng.randf() * TAU, 0.0))
			var scale := Vector3(size, size * rng.randf_range(0.81, 1.18), size)
			transforms.append(Transform3D(basis.scaled_local(scale), _map.on_ground(point)))
			extras.append(color.lerp(Palette.CREAM, rng.randf_range(0.0, 0.32)))


func _can_grow(point: Vector2, path_gap: float) -> bool:
	return point.length() < _map.outer and _is_free_ground(point) and _map.path_distance(point) > path_gap


func _is_free_ground(point: Vector2) -> bool:
	return (not _map.is_in_clearing(point) and _map.is_dry(point)
		and point.distance_to(_map.tunnel) > 2.2
		and _map.pond_distance(point) > 0.9
		and _map.home_distance(point) > 3.0 and point.distance_to(_map.cottage) > MapData.COTTAGE_RADIUS - 0.4
		and (not _has_scree or _map.stoniness(point) <= 0.0))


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
