class_name PlotView
extends Node3D
## One bed: its sides, its soil and the slope that lets gnomes walk onto it.

const SOIL_SHADER := preload("res://shaders/soil.gdshader")
const SOIL_DETAIL := 22
const POND_SHADER := preload("res://shaders/pond.gdshader")
## Seconds for wet soil to darken.
const SOIL_EASE := 3.0
const WATER_DEPTH := 0.14

var area := Rect2i()

var _material := ShaderMaterial.new()
var _image: Image
var _texture: ImageTexture
var _roots: ImageTexture
var _shown: Array[Color] = []
var _squares: Array[Vector2i] = []


func build(kind: PieceKind, new_area: Rect2i) -> void:
	area = new_area
	position = MapData.area_middle(area)
	_squares = Layout.squares_in(area)
	add_child(PieceModel.create(kind, area.size))
	_add_soil(kind.height)
	if kind.is_pond:
		_add_water(kind.height)
	_add_slope(kind.height)
	_ease_soil(INF)


## Each occupied slot points to the same centre, even for multi-square crops.
func refresh_roots() -> void:
	var slots := Garden.slots_of(area)
	var image := Image.create_empty(slots.size.x, slots.size.y, false, Image.FORMAT_RGBAF)
	var garden := Session.garden
	for slot in Layout.squares_in(slots):
		var id := garden.plant_at(slot)
		if not id:
			continue
		var footprint := Garden.area(garden.plants[id]["slot"], garden.species_of(id))
		var center := Vector2(footprint.position - slots.position) + Vector2(footprint.size) * 0.5
		center /= Garden.SLOTS_PER_SQUARE
		image.set_pixelv(slot - slots.position, Color(center.x, center.y, 1.0))
	if _roots == null:
		_roots = ImageTexture.create_from_image(image)
		_material.set_shader_parameter("roots", _roots)
	else:
		_roots.update(image)


func _process(delta: float) -> void:
	_ease_soil(delta)


func _ease_soil(delta: float) -> void:
	var share := 1.0 - exp(-SOIL_EASE * delta)
	var has_changed := false
	for i in _squares.size():
		if not Session.garden.soil.has(_squares[i]):
			continue
		var square := Session.garden.soil[_squares[i]]
		var target := Color(square["moisture"], square["ground"] / 2.0, square["nutrients"])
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
