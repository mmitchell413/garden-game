class_name PlotView
extends Node3D
## One bed: its sides, its soil and the slope that lets gnomes walk onto it.

const SOIL_SHADER := preload("res://shaders/soil.gdshader")
const SOIL_DETAIL := 28
# At 2 cm per texel even the smallest crumb spans several samples.
const CONTACT_DETAIL := 80
# Mesh, samples per side of a square, radius in metres, visible distance.
const FRAGMENTS := [
	[preload("res://assets/models/soil/clod.glb"), 4, 0.213, 36.0],
	[preload("res://assets/models/soil/chunk.glb"), 6, 0.112, 24.0],
	[preload("res://assets/models/soil/crumb.glb"), 10, 0.051, 14.0],
]
## Samples along each side of a square, for how plants and holes shape the soil around them.
const ROOT_DETAIL := 16
## How far from the middle that reaches, in squares.
const ROOT_REACH := 0.34
const POND_SHADER := preload("res://shaders/pond.gdshader")
## Seconds for wet soil to darken.
const SOIL_EASE := 3.0
## Kept below the tops of the rim stones, the lowest of which stand 0.10 above the soil.
const WATER_DEPTH := 0.07
## A pond's bed lies lower than a bed's soil, so that no clod breaks the water.
const POND_BED := 0.07

var area := Rect2i()

var _material := ShaderMaterial.new()
var _image: Image
var _texture: ImageTexture
var _roots: ImageTexture
## What the roots were last drawn from.
var _rooted: Array[Vector3] = []
var _shown: Array[Color] = []
var _squares: Array[Vector2i] = []


func build(kind: PieceKind, new_area: Rect2i) -> void:
	area = new_area
	position = MapData.area_middle(area)
	_squares = Layout.squares_in(area)
	add_child(PieceModel.create(kind, area.size))
	_add_soil(kind.height - (POND_BED if kind.is_pond else 0.0))
	if kind.is_pond:
		_add_water(kind.height)
	else:
		_add_fragments(kind.height)
	_add_slope(kind.height)
	_ease_soil(INF)


## Every sample points to the nearest plant or hole. Blue is how strongly it shapes the soil,
## and alpha what it is: 0 a plant, 0.5 a hole and 1 a seed under its mound.
func refresh_roots() -> void:
	var garden := Session.garden
	var rooted: Array[Vector3] = []
	var bed := garden.layout.bed_at(area.position)
	for id in garden.plants_in(bed):
		var is_seed: bool = garden.stage_of(id) == Garden.Stage.SEED or (
			garden.species_of(id).is_bulb() and garden.plants[id]["growth"] <= 0.0)
		rooted.append(_root(garden.plants[id]["spot"], 1.0 if is_seed else 0.0))
	for id in garden.holes:
		if garden.bed_under(garden.holes[id]) == bed:
			rooted.append(_root(garden.holes[id], 0.5))
	if _roots and rooted == _rooted:
		return
	_rooted = rooted
	var size := area.size * ROOT_DETAIL
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBAF)
	for root in rooted:
		var middle := Vector2(root.x, root.y)
		var first := Vector2i(((middle - Vector2.ONE * ROOT_REACH) * ROOT_DETAIL).floor()).clamp(Vector2i.ZERO, size)
		var last := Vector2i(((middle + Vector2.ONE * ROOT_REACH) * ROOT_DETAIL).ceil()).clamp(Vector2i.ZERO, size)
		for y in range(first.y, last.y):
			for x in range(first.x, last.x):
				var point := (Vector2(x, y) + Vector2.ONE * 0.5) / ROOT_DETAIL
				var there := image.get_pixel(x, y)
				if there.b == 0.0 or point.distance_squared_to(middle) < point.distance_squared_to(Vector2(there.r, there.g)):
					image.set_pixel(x, y, Color(middle.x, middle.y, 1.0, root.z))
	if _roots == null:
		_roots = ImageTexture.create_from_image(image)
		_material.set_shader_parameter("roots", _roots)
	else:
		_roots.update(image)


func _root(spot: Vector2, sort: float) -> Vector3:
	return Vector3(spot.x - area.position.x, spot.y - area.position.y, sort)


func _process(delta: float) -> void:
	_ease_soil(delta)


func _ease_soil(delta: float) -> void:
	var share := 1.0 - exp(-SOIL_EASE * delta)
	var has_changed := false
	for i in _squares.size():
		if not Session.garden.soil.has(_squares[i]):
			continue
		var square := Session.garden.soil[_squares[i]]
		var target := Color(square["moisture"], 0.0, square["nutrients"])
		if _shown.size() <= i:
			_shown.append(target)
		elif not _shown[i].is_equal_approx(target):
			_shown[i] = _shown[i].lerp(target, share)
		else:
			continue
		_image.set_pixel(i % area.size.x, i / area.size.x, _shown[i])
		has_changed = true
	if has_changed:
		_texture.update(_image)


func _add_soil(height: float) -> void:
	_image = Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGBAF)
	_texture = ImageTexture.create_from_image(_image)
	_material.shader = SOIL_SHADER
	_material.set_shader_parameter("squares", _texture)
	_material.set_shader_parameter("grid", Vector2(area.size))
	_material.set_shader_parameter("corner", Vector2(area.position))
	var plane := PlaneMesh.new()
	plane.size = Vector2(area.size) * MapData.SQUARE
	plane.subdivide_width = area.size.x * SOIL_DETAIL
	plane.subdivide_depth = area.size.y * SOIL_DETAIL
	var soil := MeshInstance3D.new()
	soil.mesh = plane
	soil.material_override = _material
	soil.position.y = height
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(soil)


# Anchor every group once. Digging, watering and planting change its exposure
# in the shared shader, without rebuilding geometry or disturbing game RNG.
func _add_fragments(height: float) -> void:
	var rng := RandomNumberGenerator.new()
	var half := Vector2(area.size) * 0.5
	var contact := Image.create_empty(area.size.x * CONTACT_DETAIL, area.size.y * CONTACT_DETAIL, false, Image.FORMAT_RGB8)
	for layer in FRAGMENTS.size():
		var spec: Array = FRAGMENTS[layer]
		var count: int = spec[1]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.use_colors = true
		batch.mesh = GardenKit.mesh(spec[0])
		batch.instance_count = _squares.size() * count * count
		var index := 0
		for square in _squares:
			rng.seed = hash(Vector3i(square.x, square.y, layer))
			for row in count:
				for col in count:
					var jitter := Vector2(rng.randf(), rng.randf()) * 0.94 + Vector2.ONE * 0.03
					var cell := Vector2(square - area.position) + (Vector2(col, row) + jitter) / count
					var radius: float = spec[2] * rng.randf_range(0.55, 1.18)
					_stamp_contact(contact, cell, radius, layer)
					var pos := (cell - half) * MapData.SQUARE
					var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * radius)
					batch.set_instance_transform(index, Transform3D(basis, Vector3(pos.x, 0, pos.y)))
					var uv := cell / Vector2(area.size)
					batch.set_instance_color(index, Color.WHITE)
					batch.set_instance_custom_data(index, Color(uv.x, uv.y, radius, rng.randf()))
					index += 1
		var pieces := MultiMeshInstance3D.new()
		pieces.multimesh = batch
		pieces.position.y = height
		pieces.extra_cull_margin = 0.24
		pieces.material_override = _material
		pieces.set_instance_shader_parameter("layer", float(layer + 1))
		pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pieces.visibility_range_end = spec[3]
		add_child(pieces)
	contact.generate_mipmaps()
	_material.set_shader_parameter("contact", ImageTexture.create_from_image(contact))


# Bake the three footprint sizes into separate channels, so a rake can
# soften large shadows while keeping the small crumbs grounded.
static func _stamp_contact(image: Image, cell: Vector2, radius: float, layer: int) -> void:
	var center := cell * CONTACT_DETAIL - Vector2.ONE * 0.5
	var reach := radius * CONTACT_DETAIL * 1.6 / MapData.SQUARE
	for y in range(maxi(0, ceili(center.y - reach)), mini(image.get_height(), floori(center.y + reach) + 1)):
		for x in range(maxi(0, ceili(center.x - reach)), mini(image.get_width(), floori(center.x + reach) + 1)):
			var weight := 1.0 - center.distance_squared_to(Vector2(x, y)) / (reach * reach)
			if weight > 0.0:
				var pixel := image.get_pixel(x, y)
				pixel[layer] = maxf(pixel[layer], weight)
				image.set_pixel(x, y, pixel)


func _add_water(height: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(area.size) * MapData.SQUARE
	var material := ShaderMaterial.new()
	material.shader = POND_SHADER
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.material_override = material
	water.position.y = height + WATER_DEPTH
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


## Gently sloped edges let gnomes stroll straight onto the soil without hopping.
func _add_slope(height: float) -> void:
	var half := Vector2(area.size) * MapData.SQUARE / 2.0
	var points := PackedVector3Array()
	for level: Vector2 in [Vector2(0.35 + height, -0.05), Vector2(0.05, height)]:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				points.append(Vector3((half.x + level.x) * x, level.y, (half.y + level.x) * z))
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var shape := CollisionShape3D.new()
	shape.shape = hull
	var body := StaticBody3D.new()
	body.add_child(shape)
	add_child(body)
