class_name BedView
extends Node3D
## Shows the garden bed: its boards, soil and plants, always matching Session.garden.

const MARKER_SHADER := preload("res://shaders/marker.gdshader")
const SOIL_SHADER := preload("res://shaders/soil.gdshader")
const BOARD := 0.16
const RIM := 0.36
const SOIL_DETAIL := 14
## Seconds for wet soil to darken, and for leaves to lift or sink.
const SOIL_EASE := 3.0
const LEAF_EASE := 1.2
const LOOK_STEP := 0.08

var _map: MapData
var _soil_material := ShaderMaterial.new()
var _soil_image := Image.create_empty(Garden.SQUARES.x, Garden.SQUARES.y, false, Image.FORMAT_RGBAF)
var _soil_texture: ImageTexture
var _shown_soil: Array[Color] = []
## Plant id -> its node.
var _plants: Dictionary[int, Node3D] = {}
## Plant id -> its leaves, for plants that have sprouted, and how far they droop.
var _bodies: Dictionary[int, MeshInstance3D] = {}
var _droops: Dictionary[int, float] = {}
## Plant id -> (radius, height) of the space it fills, for looking at it.
var _spaces: Dictionary[int, Vector2] = {}
var _marker := MeshInstance3D.new()
var _marker_material := ShaderMaterial.new()


func build(map: MapData) -> void:
	_map = map
	position = map.on_ground(MapData.BED)
	_add_boards()
	_add_soil()
	_add_collision()
	_add_marker()
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(_on_garden_changed)
	Session.tool_used.connect(_on_tool_used)
	refresh()
	_ease_soil(INF)


func refresh() -> void:
	for id: int in _plants.keys():
		_remove_plant(id)
	for id in Session.garden.plants:
		_show_plant(id)


## The slot and plant that a line of sight meets first, or an empty dictionary.
func look_at_bed(from: Vector3, direction: Vector3) -> Dictionary:
	var at := from
	for i in ceili(MapData.REACH / LOOK_STEP):
		at += direction * LOOK_STEP
		if MapData.bed_distance(Vector2(at.x, at.z)) > 1.0:
			continue
		for id in _plants:
			var offset := at - _plants[id].global_position
			var is_beside := Vector2(offset.x, offset.z).length() < _spaces[id].x
			if is_beside and offset.y > 0.0 and offset.y < _spaces[id].y:
				return {"slot": Session.garden.plants[id]["slot"], "plant": id}
		if at.y <= position.y + MapData.SOIL_HEIGHT:
			var slot := MapData.slot_at(at)
			return {"slot": slot, "plant": Session.garden.plant_at(slot)} if Garden.has_slot(slot) else {}
	return {}


## Outlines the slots a tool would touch.
func mark(slots: Rect2i, is_allowed: bool) -> void:
	_marker.visible = slots.has_area()
	if not _marker.visible:
		return
	var size := Vector2(slots.size) * MapData.SLOT
	var corner := Vector2(slots.position) * MapData.SLOT - MapData.BED_HALF
	_marker.position = Vector3(corner.x + size.x / 2.0, MapData.SOIL_HEIGHT + 0.13, corner.y + size.y / 2.0)
	_marker.scale = Vector3(size.x, 1.0, size.y)
	_marker_material.set_shader_parameter("size", size)
	_marker_material.set_shader_parameter("strength", 1.0 if is_allowed else 0.35)


func _process(delta: float) -> void:
	_ease_soil(delta)
	var leaf_ease := 1.0 - exp(-LEAF_EASE * delta)
	for id in _bodies:
		_droops[id] = lerpf(_droops[id], _droop_of(id), leaf_ease)
		_bodies[id].set_instance_shader_parameter("droop", _droops[id])


func _ease_soil(delta: float) -> void:
	var share := 1.0 - exp(-SOIL_EASE * delta)
	var has_changed := false
	for i in Session.garden.soil.size():
		var square := Session.garden.soil[i]
		var target := Color(square["moisture"], square["ground"] / 2.0, square["nutrients"])
		if _shown_soil.size() <= i:
			_shown_soil.append(target)
			has_changed = true
		elif not _shown_soil[i].is_equal_approx(target):
			_shown_soil[i] = _shown_soil[i].lerp(target, share)
			has_changed = true
		_soil_image.set_pixel(i % Garden.SQUARES.x, i / Garden.SQUARES.x, _shown_soil[i])
	if has_changed:
		_soil_texture.update(_soil_image)


func _droop_of(id: int) -> float:
	if not Session.garden.plants.has(id):
		return 0.0
	var garden := Session.garden
	if garden.stage_of(id) == Garden.Stage.SPENT:
		return 0.45
	var needs := garden.needs(id, Session.today())
	var is_resting: bool = needs["warmth"] < Garden.RESTING_WARMTH
	var thirst: float = 0.0 if is_resting else 1.0 - needs["water"] / Garden.THIRSTY
	var tired: float = 0.12 * garden.plants[id]["stress"]
	# Cool-season plants flag in the heat of the day, even with wet feet.
	var is_hot: bool = Session.today().high > garden.species_of(id).best_high
	var wilt: float = (1.0 - needs["warmth"]) * 0.5 if is_hot else 0.0
	return clampf(maxf(maxf(thirst, tired), wilt), 0.0, 1.0)


func _on_garden_changed(patch: Dictionary) -> void:
	for id: int in patch.get("plants", {}):
		_remove_plant(id)
		if Session.garden.plants.has(id):
			_show_plant(id)


func _remove_plant(id: int) -> void:
	if _plants.has(id):
		_plants[id].queue_free()
		_plants.erase(id)
		_bodies.erase(id)
		_droops.erase(id)
		_spaces.erase(id)


func _show_plant(id: int) -> void:
	var garden := Session.garden
	var species := garden.species_of(id)
	var node := Node3D.new()
	var slots := Garden.area(garden.plants[id]["slot"], species)
	var middle := (Vector2(slots.position) + Vector2(slots.size) / 2.0) * MapData.SLOT - MapData.BED_HALF
	node.position = Vector3(middle.x, MapData.SOIL_HEIGHT + 0.03, middle.y)
	add_child(node)
	_plants[id] = node
	if garden.stage_of(id) == Garden.Stage.SEED:
		_add_seed_mound(node, species)
		_spaces[id] = Vector2(0.25, 0.3)
		return
	var look := PlantShapes.look_of(garden, id)
	var body := MeshInstance3D.new()
	body.mesh = PlantShapes.mesh_for(species, look, id)
	body.rotation.y = id * 2.4
	node.add_child(body)
	_bodies[id] = body
	_droops[id] = _droop_of(id)
	body.set_instance_shader_parameter("droop", _droops[id])
	body.set_instance_shader_parameter("yellowing",
		clampf((garden.plants[id]["stress"] - Garden.YELLOWING_STRESS + 1) / 4.0, 0.0, 1.0))
	for mark: String in ["frosted", "bruised"]:
		body.set_instance_shader_parameter(mark, garden.plants[id][mark] / float(Garden.MARKED_NIGHTS))
	_spaces[id] = Vector2(PlantShapes.radius_of(species, look) * 0.7, PlantShapes.height_of(species, look))


## A little heap of soil and a marker with a picture of what is coming.
func _add_seed_mound(node: Node3D, species: Species) -> void:
	Paint.part(node, Paint.ball(0.13), Color("7d5642"), Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
	Paint.part(node, Paint.box(Vector3(0.035, 0.3, 0.025)), Palette.HONEY_OAK, Vector3(0.17, 0.12, 0.0))
	for face: float in [0.0, 180.0]:
		var plaque := Node3D.new()
		plaque.position = Vector3(0.17, 0.32, 0.0)
		plaque.rotation_degrees.y = face
		node.add_child(plaque)
		Paint.part(plaque, Paint.rounded(Vector3(0.21, 0.19, 0.03), 0.25), Palette.CREAM)
		_add_picture(plaque, species)


func _add_picture(plaque: Node3D, species: Species) -> void:
	var leaf := Palette.MEADOW.darkened(0.15)
	var flat := Vector3(1.0, 1.0, 0.3)
	match species.id:
		"radish":
			Paint.part(plaque, Paint.ball(0.045), species.color, Vector3(0.0, -0.025, 0.015), Vector3.ZERO, flat)
			Paint.part(plaque, Paint.tube(0.004, 0.012, 0.05, 6), species.color, Vector3(0.0, -0.075, 0.018), Vector3(180.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				Paint.part(plaque, Paint.ball(0.03), leaf, Vector3(0.02 * side, 0.045, 0.015), Vector3(0.0, 0.0, -28.0 * side), Vector3(0.55, 1.3, 0.3))
		"lettuce":
			for i in 5:
				var angle := PI * i / 4.0
				Paint.part(plaque, Paint.ball(0.038), species.color, Vector3(cos(angle) * 0.045, sin(angle) * 0.04 - 0.015, 0.015), Vector3.ZERO, flat)
			Paint.part(plaque, Paint.ball(0.04), species.color.lightened(0.25), Vector3(0.0, -0.01, 0.022), Vector3.ZERO, flat)
		"pea":
			Paint.part(plaque, Paint.ball(0.08), leaf, Vector3(0.0, 0.0, 0.012), Vector3(0.0, 0.0, 25.0), Vector3(1.0, 0.42, 0.2))
			for i in 3:
				Paint.part(plaque, Paint.ball(0.02), species.color.lightened(0.3), Vector3((i - 1) * 0.038, (i - 1) * 0.018, 0.024), Vector3.ZERO, flat)
		"tomato":
			Paint.part(plaque, Paint.ball(0.062), species.color, Vector3(0.0, -0.01, 0.015), Vector3.ZERO, Vector3(1.1, 0.95, 0.3))
			for turn: float in [-55.0, 0.0, 55.0]:
				Paint.part(plaque, Paint.ball(0.024), leaf, Vector3(-turn * 0.0004, 0.045, 0.028), Vector3(0.0, 0.0, turn), Vector3(0.4, 1.2, 0.3))
		"marigold":
			for i in 7:
				Paint.part(plaque, Paint.ball(0.026), species.color, Vector3(cos(TAU * i / 7.0) * 0.04, sin(TAU * i / 7.0) * 0.04, 0.014), Vector3.ZERO, flat)
			Paint.part(plaque, Paint.ball(0.028), Palette.TERRACOTTA, Vector3(0.0, 0.0, 0.02), Vector3.ZERO, flat)


func _on_tool_used(_id: int, tool: Garden.Tool, slot: Vector2i) -> void:
	var at := MapData.slot_position(slot) - position
	match tool:
		Garden.Tool.CAN:
			at.y += 1.1
			_burst(at, Color("cfe6ea"), 40, 0.016, -0.6)
		Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.TROWEL:
			_burst(at, Palette.WET_SOIL.lightened(0.08), 16, 0.03, 1.8)
		_:
			at.y += 0.5
			_burst(at, Palette.MEADOW, 7, 0.05, 1.4)


## A few drops or crumbs that clear themselves away.
func _burst(at: Vector3, color: Color, amount: int, size: float, upward: float) -> void:
	var burst := CPUParticles3D.new()
	var speck := Paint.ball(size)
	speck.radial_segments = 6
	speck.rings = 3
	speck.material = Paint.toon(color)
	burst.mesh = speck
	burst.amount = amount
	burst.one_shot = true
	burst.explosiveness = 0.75
	burst.lifetime = 0.55
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 0.32
	burst.direction = Vector3.UP * signf(upward)
	burst.spread = 40.0
	burst.initial_velocity_min = absf(upward) * 0.6
	burst.initial_velocity_max = absf(upward) * 1.2
	burst.gravity = Vector3(0.0, -7.0, 0.0)
	burst.position = at
	burst.finished.connect(burst.queue_free)
	add_child(burst)
	burst.emitting = true


func _add_boards() -> void:
	var half := MapData.BED_HALF + Vector2.ONE * BOARD / 2.0
	for side: float in [-1.0, 1.0]:
		for layer in 2:
			var height := RIM * (0.25 + 0.5 * layer)
			var tone := Palette.HONEY_OAK.darkened(0.08 * (1 - layer))
			Paint.part(self, Paint.rounded(Vector3(half.x * 2.0 + 0.1, RIM * 0.54, BOARD), 0.12), tone,
				Vector3(0.03 * side, height, half.y * side), Vector3(0.0, 0.0, 0.15 * side))
			Paint.part(self, Paint.rounded(Vector3(BOARD, RIM * 0.54, half.y * 2.0 + 0.1), 0.12), tone,
				Vector3(half.x * side, height, 0.02 * side))
		for end: float in [-1.0, 1.0]:
			Paint.part(self, Paint.rounded(Vector3(0.3, RIM + 0.16, 0.3), 0.25), Palette.DARK_OAK,
				Vector3(half.x * side, (RIM + 0.1) / 2.0, half.y * end), Vector3(0.0, 4.0 * side, 0.0))


func _add_soil() -> void:
	var plane := PlaneMesh.new()
	plane.size = MapData.BED_HALF * 2.0
	plane.subdivide_width = Garden.SQUARES.x * SOIL_DETAIL
	plane.subdivide_depth = Garden.SQUARES.y * SOIL_DETAIL
	_soil_texture = ImageTexture.create_from_image(_soil_image)
	_soil_material.shader = SOIL_SHADER
	_soil_material.set_shader_parameter("squares", _soil_texture)
	_soil_material.set_shader_parameter("grid", Vector2(Garden.SQUARES))
	var soil := MeshInstance3D.new()
	soil.mesh = plane
	soil.material_override = _soil_material
	soil.position.y = MapData.SOIL_HEIGHT
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(soil)


## Gently sloped edges let gnomes stroll straight onto the soil without hopping.
func _add_collision() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for level: Vector2 in [Vector2(0.6, -0.05), Vector2(0.05, MapData.SOIL_HEIGHT)]:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				points.append(Vector3((MapData.BED_HALF.x + level.x) * x, level.y, (MapData.BED_HALF.y + level.x) * z))
	hull.points = points
	shape.shape = hull
	body.add_child(shape)
	add_child(body)


func _add_marker() -> void:
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE
	_marker_material.shader = MARKER_SHADER
	_marker.mesh = tile
	_marker.material_override = _marker_material
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)
