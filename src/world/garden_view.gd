class_name GardenView
extends Node3D
## Shows the beds and what grows in them, always matching Session.garden. BuildView shows
## everything else that has been built.

const SEED_LABEL := preload("res://assets/models/scenery/seed_label.glb")
const LABEL_SHADER := preload("res://shaders/seed_label.gdshader")
static var _labels: Dictionary[String, ShaderMaterial] = {}

const SHOWER := preload("res://src/world/watering.gd")
const CRUMB := preload("res://assets/models/soil/crumb.glb")
const CLIPPING := preload("res://assets/models/scenery/clipping.glb")
const MARKER_SHADER := preload("res://shaders/marker.gdshader")
## Seconds for leaves to lift or sink.
const LEAF_EASE := 1.2
const SETTLED_PER_FRAME := 40
const LOOK_STEP := 0.08
## How far a tall plant leans with nothing to hold it, and after a windy day.
const SPRAWL := 0.3
const BENT := 0.8
## One for each tool, in the order of Garden.Tool.
const TOOL_SOUNDS: Array[String] = ["dig", "till", "plant", "water", "snip", "pick", "chop", "crack"]

## Bed id -> its view.
var _plots: Dictionary[int, PlotView] = {}
## Plant id -> its node.
var _plants: Dictionary[int, Node3D] = {}
## Plant id -> its leaves, for plants that have sprouted, and how far they droop now and
## should droop.
var _bodies: Dictionary[int, MeshInstance3D] = {}
var _droops: Dictionary[int, float] = {}
var _droop_goals: Dictionary[int, float] = {}
## Plants whose posture may be out of date. A few are seen to each frame, because a shower
## touches every plant at once.
var _unsettled: Dictionary[int, bool] = {}
## Plant id -> (radius, height) of the space it fills, for looking at it.
var _spaces: Dictionary[int, Vector2] = {}
var _marker := MeshInstance3D.new()
var _marker_material := ShaderMaterial.new()


func build() -> void:
	_add_marker()
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(_on_garden_changed)
	Session.tool_used.connect(_on_tool_used)
	refresh()


func refresh() -> void:
	var beds := Session.garden.layout.beds()
	for id: int in _plots.keys():
		if not id in beds or _plots[id].area != Session.garden.layout.area_of(id):
			_remove_plot(id)
	for id in beds:
		_show_plot(id)
	for id: int in _plants.keys():
		_remove_plant(id)
	for id in Session.garden.plants:
		_show_plant(id)
	_refresh_roots()


func _refresh_roots() -> void:
	for id in _plots:
		_plots[id].refresh_roots()


## The slot and plant that a line of sight meets first, or an empty dictionary.
func look_at_soil(from: Vector3, direction: Vector3) -> Dictionary:
	var garden := Session.garden
	var nearby: Array[int] = []
	for id in _plants:
		var offset := _plants[id].position - from
		if Vector2(offset.x, offset.z).length() < MapData.REACH + _spaces[id].x:
			nearby.append(id)
	var at := from
	for i in ceili(MapData.REACH / LOOK_STEP):
		at += direction * LOOK_STEP
		for id in nearby:
			var offset := at - _plants[id].position
			var is_beside := Vector2(offset.x, offset.z).length() < _spaces[id].x
			if is_beside and offset.y > 0.0 and offset.y < _spaces[id].y:
				return {"slot": garden.plants[id]["slot"], "plant": id}
		var slot := MapData.slot_at(at)
		if garden.has_slot(slot) and at.y <= soil_height(slot):
			return {"slot": slot, "plant": garden.plant_at(slot)}
		if at.y < 0.0:
			break
	return {}


## The top of the soil at a slot, or the lawn outside a bed.
static func soil_height(slot: Vector2i) -> float:
	var layout := Session.garden.layout
	var bed := layout.bed_at(Garden.square_of(slot))
	return layout.kind_of(bed).height if bed else 0.0


## Outlines the slots a tool would touch.
func mark(slots: Rect2i, is_allowed: bool) -> void:
	_marker.visible = slots.has_area()
	if not _marker.visible:
		return
	var size := Vector2(slots.size) * MapData.SLOT
	var middle := (Vector2(slots.position) + Vector2(slots.size) / 2.0) * MapData.SLOT - MapData.GRID_HALF
	_marker.position = Vector3(middle.x, soil_height(slots.position) + 0.13, middle.y)
	_marker.scale = Vector3(size.x, 1.0, size.y)
	_marker_material.set_shader_parameter("size", size)
	_marker_material.set_shader_parameter("strength", 1.0 if is_allowed else 0.35)


func _process(delta: float) -> void:
	_settle_plants()
	var leaf_ease := 1.0 - exp(-LEAF_EASE * delta)
	for id in _bodies:
		if not is_equal_approx(_droops[id], _droop_goals[id]):
			_droops[id] = lerpf(_droops[id], _droop_goals[id], leaf_ease)
			_bodies[id].set_instance_shader_parameter("droop", _droops[id])


func _droop_of(id: int) -> float:
	var garden := Session.garden
	if garden.stage_of(id) == Garden.Stage.SPENT:
		return 0.45
	var needs := garden.needs(id, Session.today())
	var is_resting: bool = needs["warmth"] < Garden.RESTING_WARMTH or garden.is_resting(id, Session.clock.day)
	var thirst: float = 0.0 if is_resting else 1.0 - needs["water"] / Garden.THIRSTY
	var tired: float = 0.12 * garden.plants[id]["stress"]
	# Cool-season plants flag in the heat of the day, even with wet feet.
	var is_hot: bool = garden.high_for(id, Session.today()) > garden.species_of(id).best_high
	var wilt: float = (1.0 - needs["warmth"]) * 0.5 if is_hot else 0.0
	return clampf(maxf(maxf(thirst, tired), wilt), 0.0, 1.0)


func _lean_of(id: int) -> float:
	if not Session.garden.lacks_support(id):
		return 0.0
	return BENT if Session.garden.plants[id]["bent"] > 0 else SPRAWL


## Brings plants' posture in line with their soil, bed and supports.
func _settle_plants() -> void:
	var left := SETTLED_PER_FRAME
	for id: int in _unsettled.keys():
		if left == 0:
			break
		left -= 1
		_unsettled.erase(id)
		if _bodies.has(id):
			_droop_goals[id] = _droop_of(id)
			_bodies[id].set_instance_shader_parameter("lean", _lean_of(id))


func _show_plot(id: int) -> void:
	if _plots.has(id):
		return
	_plots[id] = PlotView.new()
	add_child(_plots[id])
	_plots[id].build(Session.garden.layout.kind_of(id), Session.garden.layout.area_of(id))


func _remove_plot(id: int) -> void:
	_plots[id].queue_free()
	_plots.erase(id)


func _on_garden_changed(patch: Dictionary) -> void:
	for id: int in patch.get("pieces", {}):
		if _plots.has(id):
			_remove_plot(id)
		if id in Session.garden.layout.beds():
			_show_plot(id)
	for id: int in patch.get("plants", {}):
		_remove_plant(id)
		if Session.garden.plants.has(id):
			_show_plant(id)
	if patch.has("plants") or patch.has("pieces"):
		_refresh_roots()
	if patch.has("pieces"):
		for id in _bodies:
			_unsettled[id] = true
	for square: Vector2i in patch.get("soil", {}):
		for slot in Layout.squares_in(Garden.slots_of(Rect2i(square, Vector2i.ONE))):
			var plant := Session.garden.plant_at(slot)
			if plant:
				_unsettled[plant] = true


func _remove_plant(id: int) -> void:
	if _plants.has(id):
		_plants[id].queue_free()
		_plants.erase(id)
		_bodies.erase(id)
		_droops.erase(id)
		_droop_goals.erase(id)
		_spaces.erase(id)


# Vary shoulder height independently of spread, keeping the root on the soil.
static func pose_crop(body: MeshInstance3D, species: String, id: int, middle: Vector2) -> void:
	body.rotation.y = id * 2.4
	if species in ["radish", "lettuce", "cabbage"]:
		var phase := float(id) * 1.71 + middle.x * 7.1 - middle.y * 3.7
		body.scale = Vector3(1.0 + 0.064 * sin(phase), 0.98 + 0.134 * cos(phase), 1.0 - 0.054 * sin(phase))
		body.rotation.z = 0.092 * sin(phase * 1.72)


func _show_plant(id: int) -> void:
	var garden := Session.garden
	var species := garden.species_of(id)
	var node := Node3D.new()
	var slots := Garden.area(garden.plants[id]["slot"], species)
	var middle := (Vector2(slots.position) + Vector2(slots.size) / 2.0) * MapData.SLOT - MapData.GRID_HALF
	node.position = Vector3(middle.x, soil_height(slots.position) + 0.03, middle.y)
	add_child(node)
	_plants[id] = node
	if garden.stage_of(id) == Garden.Stage.SEED or (species.is_bulb() and garden.plants[id]["growth"] <= 0.0):
		_add_seed_mound(node, species)
		_spaces[id] = Vector2(0.25, 0.3)
		return
	var look := PlantShapes.look_of(garden, id)
	var body := MeshInstance3D.new()
	body.mesh = PlantShapes.mesh_for(species, look, id)
	pose_crop(body, species.id, id, middle)
	node.add_child(body)
	_bodies[id] = body
	_droops[id] = _droop_of(id)
	_droop_goals[id] = _droops[id]
	body.set_instance_shader_parameter("lean", _lean_of(id))
	# Room for the shader to lean it over.
	body.extra_cull_margin = 2.0
	body.set_instance_shader_parameter("droop", _droops[id])
	body.set_instance_shader_parameter("yellowing",
		clampf((garden.plants[id]["stress"] - Garden.YELLOWING_STRESS + 1) / 4.0, 0.0, 1.0))
	for mark: String in ["frosted", "bruised"]:
		body.set_instance_shader_parameter(mark, garden.plants[id][mark] / float(Garden.MARKED_NIGHTS))
	_spaces[id] = Vector2(PlantShapes.radius_of(species, look) * 0.7, PlantShapes.height_of(species, look) * body.scale.y)


## PlotView shapes the seed mound. Add a marker with a picture of what is coming.
func _add_seed_mound(node: Node3D, species: Species) -> void:
	if not _labels.has(species.id):
		var material := ShaderMaterial.new()
		material.shader = LABEL_SHADER
		var art := ToolIcons.plant(species, 128).get_image()
		art.fix_alpha_edges()
		art.generate_mipmaps()
		material.set_shader_parameter("illustration", ImageTexture.create_from_image(art))
		_labels[species.id] = material
	var label := MeshInstance3D.new()
	label.mesh = GardenKit.mesh(SEED_LABEL)
	label.material_override = _labels[species.id]
	# Use the planted location so a refresh never changes the angle.
	var phase := node.position.x * 9.7 + node.position.z * 5.2
	label.position = Vector3(0.17, 0.009 * cos(phase), 0.0)
	label.rotation = Vector3(-0.034, 0.11 * sin(phase), 0.065 * cos(phase))
	node.add_child(label)


func _on_tool_used(id: int, tool: Garden.Tool, slot: Vector2i) -> void:
	var at := MapData.slot_position(slot, soil_height(slot))
	Sounds.play_at(TOOL_SOUNDS[tool], at)
	match tool:
		Garden.Tool.CAN:
			var world := get_parent() as World
			var gardener := world.gnome(id) if world else null
			add_child(SHOWER.new(gardener.watering_can() if gardener else null, at))
		Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.TROWEL:
			var size := 0.028 if tool == Garden.Tool.TROWEL else 0.052
			burst(self, at, CRUMB, Palette.WET_SOIL.lightened(0.08), 16, size, 2.16)
		_:
			at.y += 0.5
			burst(self, at, CLIPPING, Color.WHITE, 9, 0.079, 1.48)


## A handful of bits thrown up from something that was worked on.
static func burst(parent: Node3D, at: Vector3, scene: PackedScene, color: Color, amount: int, size: float, upward: float) -> void:
	var bits := CPUParticles3D.new()
	bits.mesh = GardenKit.mesh(scene)
	bits.material_override = Paint.toon(color)
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.amount = amount
	bits.one_shot = true
	bits.explosiveness = 0.86
	bits.lifetime = 0.56
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = 0.19
	bits.direction = Vector3.UP
	bits.spread = 39.0
	bits.initial_velocity_min = upward * 0.62
	bits.initial_velocity_max = upward * 1.16
	bits.gravity = Vector3(0.0, -7.0, 0.0)
	bits.particle_flag_rotate_y = true
	bits.angle_max = 360.0
	bits.angular_velocity_min = -490.0
	bits.angular_velocity_max = 490.0
	bits.scale_amount_min = size * 0.44
	bits.scale_amount_max = size
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(0.65, 1))
	fade.add_point(Vector2(1, 0))
	bits.scale_amount_curve = fade
	bits.position = at
	bits.finished.connect(bits.queue_free)
	parent.add_child(bits)
	bits.emitting = true


func _add_marker() -> void:
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE
	_marker_material.shader = MARKER_SHADER
	_marker.mesh = tile
	_marker.material_override = _marker_material
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)
