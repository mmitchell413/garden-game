class_name GardenView
extends Node3D
## Shows the beds and what grows in them, always matching Session.garden. BuildView shows
## everything else that has been built.

const SEED_LABEL := preload("res://assets/models/scenery/seed_label.glb")
const LABEL_SHADER := preload("res://shaders/seed_label.gdshader")
static var _labels: Dictionary[String, ShaderMaterial] = {}

const SHOWER := preload("res://src/world/watering.gd")
const HEAP := preload("res://assets/models/structures/stash_heap.glb")
const HEAP_SIZE := 1.7
const POLLEN := preload("res://src/world/pollen.gd")
const BRUSH_HEIGHT := 0.85
const BRUSH_REACH := 0.62
const BRUSH_SIDE := 0.2
## Closer than this, the gnome's own eyes are watching.
const OWN_EYES := 1.2
const CRUMB := preload("res://assets/models/soil/crumb.glb")
const CLIPPING := preload("res://assets/models/scenery/clipping.glb")
const RING_SHADER := preload("res://shaders/spacing.gdshader")
## What a circle on the soil says: where the tool works, room to spare, too little room, and
## the room that plants already here like.
enum Ring { TOOL, ROOM, CLOSE, NEIGHBOR }
const RING_TINTS: Array[Color] = [Color(0.97, 0.92, 0.83), Color(0.8, 0.93, 0.6), Color(1.0, 0.66, 0.3), Color(0.95, 0.9, 0.8, 0.7)]
const RING_HEIGHT := 0.04
## How close to its stem to look with a shovel or trowel, so leaves are not in the way.
const STEM_REACH := 0.3
## The size of the most crowded plants, beside one with room to grow.
const CROWDED_SIZE := 0.7
## Seconds for leaves to lift or sink.
const LEAF_EASE := 1.2
const SETTLED_PER_FRAME := 40
const LOOK_STEP := 0.08
## How far a tall plant leans with nothing to hold it, and after a windy day.
const SPRAWL := 0.3
const BENT := 0.8
## One for each tool, in the order of Garden.Tool.
const TOOL_SOUNDS: Array[String] = ["dig", "till", "plant", "water", "snip", "pick", "chop", "crack", "cast"]
## From the snap of a stem to the thump in the basket.
const BASKET_SECONDS := 0.24

## Bed id -> its view.
var _plots: Dictionary[int, PlotView] = {}
## Plant id -> its node.
var _plants: Dictionary[int, Node3D] = {}
## Plant id -> its leaves, for plants that have sprouted, and how far they droop now and
## should droop.
var _bodies: Dictionary[int, MeshInstance3D] = {}
var _droops: Dictionary[int, float] = {}
## Whether the last change came from a scoop of compost.
var _has_fed := false
var _droop_goals: Dictionary[int, float] = {}
## Plants whose posture may be out of date. A few are seen to each frame, because a shower
## touches every plant at once.
var _unsettled: Dictionary[int, bool] = {}
## Plant id -> (radius, height) of the space it fills, for looking at it.
var _spaces: Dictionary[int, Vector2] = {}
var _rings: Array[MeshInstance3D] = []
var _ring_material := ShaderMaterial.new()

## Where Hazel has buried something.
var _heap: MeshInstance3D


func build() -> void:
	_ring_material.shader = RING_SHADER
	Session.garden_replaced.connect(refresh)
	Session.garden_changed.connect(_on_garden_changed)
	Session.tool_used.connect(_on_tool_used)
	add_child(POLLEN.new())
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
	_show_stash()


func _refresh_roots() -> void:
	for id in _plots:
		_plots[id].refresh_roots()


## The "spot" and "plant" that a line of sight meets first, or an empty dictionary.
func look_at_soil(from: Vector3, direction: Vector3, tool := Garden.Tool.CAN) -> Dictionary:
	var garden := Session.garden
	var nearby: Array[int] = []
	var widest := STEM_REACH if tool in [Garden.Tool.SHOVEL, Garden.Tool.TROWEL] else INF
	for id in _plants:
		# Seed labels are no obstacle to the soil behind them.
		if widest == STEM_REACH and not _bodies.has(id):
			continue
		var offset := _plants[id].position - from
		if Vector2(offset.x, offset.z).length() < MapData.REACH + _spaces[id].x:
			nearby.append(id)
	var at := from
	for i in ceili(MapData.REACH / LOOK_STEP):
		at += direction * LOOK_STEP
		for id in nearby:
			var offset := at - _plants[id].position
			var is_beside := Vector2(offset.x, offset.z).length() < minf(_spaces[id].x, widest)
			if is_beside and offset.y > 0.0 and offset.y < _spaces[id].y:
				return {"spot": garden.plants[id]["spot"], "plant": id}
		var spot := MapData.spot_at(at)
		if garden.has_spot(spot) and at.y <= soil_height(spot):
			spot = garden.inside_bed(spot)
			var plant := garden.plant_at(spot)
			return {"spot": garden.plants[plant]["spot"] if plant else spot, "plant": plant}
		if at.y < 0.0:
			break
	return {}


## The top of the soil at a spot, or the lawn outside a bed.
static func soil_height(spot: Vector2) -> float:
	var layout := Session.garden.layout
	var bed := layout.bed_at(Garden.square_of(spot))
	return layout.kind_of(bed).height if bed else 0.0


static func work_point(spot: Vector2) -> Vector3:
	return MapData.spot_position(spot, soil_height(spot))


## Draws circles on the soil. Each is [spot, radius in squares, Ring].
func mark(circles: Array[Array], is_allowed := true) -> void:
	while _rings.size() < circles.size():
		_rings.append(_make_ring())
	for i in _rings.size():
		_rings[i].visible = i < circles.size()
		if not _rings[i].visible:
			continue
		var spot: Vector2 = circles[i][0]
		var radius: float = circles[i][1] * MapData.SQUARE
		var ring: Ring = circles[i][2]
		var side := radius * 2.0 + 0.2
		var tint := RING_TINTS[ring]
		if not is_allowed and ring == Ring.ROOM:
			tint.a *= 0.5
		_rings[i].position = MapData.spot_position(spot, soil_height(spot) + RING_HEIGHT + 0.002 * (Ring.NEIGHBOR - ring))
		_rings[i].scale = Vector3(side, 1.0, side)
		_rings[i].set_instance_shader_parameter("radius", radius)
		_rings[i].set_instance_shader_parameter("side", side)
		_rings[i].set_instance_shader_parameter("tint", tint)
		_rings[i].set_instance_shader_parameter("dashed", 1.0 if ring in [Ring.ROOM, Ring.NEIGHBOR] else 0.0)
		var bed := Session.garden.layout.area_of(Session.garden.bed_under(spot))
		var first := MapData.spot_position(Vector2(bed.position))
		var last := MapData.spot_position(Vector2(bed.end))
		_rings[i].set_instance_shader_parameter("bounds", Vector4(first.x, first.z, last.x, last.z))


func _make_ring() -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE
	ring.mesh = tile
	ring.material_override = _ring_material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	return ring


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


## Just above the highest flowers of a plant.
static func top_of(garden: Garden, id: int) -> Vector3:
	var middle := MapData.spot_position(garden.plants[id]["spot"])
	var height := PlantShapes.height_of(garden.species_of(id), PlantShapes.look_of(garden, id))
	return Vector3(middle.x, garden.bed_of(id).height + height + 0.1, middle.z)


func _on_garden_changed(patch: Dictionary) -> void:
	_has_fed = patch.has("fed")
	for id: int in patch.get("pieces", {}):
		if _plots.has(id):
			_remove_plot(id)
		if id in Session.garden.layout.beds():
			_show_plot(id)
	for id: int in patch.get("plants", {}):
		_remove_plant(id)
		if Session.garden.plants.has(id):
			_show_plant(id)
	if patch.has("brushed") and Session.garden.plants.has(patch["brushed"]["plant"]):
		# As high up as a gnome can reach.
		var at := top_of(Session.garden, patch["brushed"]["plant"])
		var soil := soil_height(Session.garden.plants[patch["brushed"]["plant"]]["spot"])
		at.y = minf(at.y, soil + BRUSH_HEIGHT)
		# On the gnome's side of the leaves, by the right hand with the brush.
		var world := get_parent() as World
		var gardener := world.gnome(patch["brushed"].get("by", 0)) if world else null
		if gardener:
			var away := (at - gardener.position) * Vector3(1.0, 0.0, 1.0)
			at -= away - away.limit_length(BRUSH_REACH)
			var camera := get_viewport().get_camera_3d()
			if camera and camera.global_position.distance_to(at) > OWN_EYES:
				at += away.normalized().cross(Vector3.UP) * BRUSH_SIDE
		Sounds.play_at("brush", at)
		POLLEN.puff(self, at)
	if patch.has("market") or patch.has("plants") or patch.has("pieces"):
		_show_stash()
	if patch.has("plants") or patch.has("pieces"):
		_refresh_roots()
	elif patch.has("holes"):
		# The garden accepts the click immediately. Open or fill the visible
		# hole when the blade lands, using the latest state of the bed.
		create_tween().tween_callback(_refresh_roots).set_delay(ToolModel.HIT_SECONDS)
	if patch.has("pieces"):
		for id in _bodies:
			_unsettled[id] = true
	var soil: Dictionary = patch.get("soil", {})
	if soil.is_empty():
		return
	for id in _bodies:
		if Session.garden.squares_under(id).any(func(square: Vector2i) -> bool: return soil.has(square)):
			_unsettled[id] = true


## The pinecones that Hazel leaves where she has buried something.
func _show_stash() -> void:
	var garden := Session.garden
	var stash: Dictionary = garden.market.stashes.get(Place.here.id, {})
	if stash and not _heap:
		_heap = GardenKit.part(self, HEAP, GardenKit.Finish.JOINERY, Color.WHITE)
		_heap.material_override = PieceModel.painted_finish()
	if not _heap:
		return
	# Whatever is planted there since has pushed it aside.
	_heap.visible = not stash.is_empty() and garden.bed_under(stash.spot) != 0 and garden._is_free(stash.spot)
	if _heap.visible:
		# On top of the clods.
		_heap.position = work_point(stash.spot) + Vector3.UP * 0.04
		_heap.scale = Vector3.ONE * HEAP_SIZE
		_heap.rotation.y = stash.spot.x * 7.0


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
	var spot: Vector2 = garden.plants[id]["spot"]
	node.position = MapData.spot_position(spot, soil_height(spot) + 0.03)
	add_child(node)
	_plants[id] = node
	if garden.stage_of(id) == Garden.Stage.SEED or (species.is_bulb() and garden.plants[id]["growth"] <= 0.0):
		_add_seed_mound(node, species)
		_spaces[id] = Vector2(0.25, 0.3)
		return
	var look := PlantShapes.look_of(garden, id)
	var body := MeshInstance3D.new()
	body.mesh = PlantShapes.mesh_for(species, look, id)
	pose_crop(body, species.id, id, Vector2(node.position.x, node.position.z))
	# Crowded plants stay small.
	var vigor := lerpf(CROWDED_SIZE, 1.0, inverse_lerp(Garden.LEAST_ROOM, 1.0, garden.room_of(id)))
	body.scale *= vigor * PlantShapes.girth_of(garden, id)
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
	_spaces[id] = Vector2(PlantShapes.radius_of(species, look) * 0.7 * vigor, PlantShapes.height_of(species, look) * body.scale.y)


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


func _on_tool_used(id: int, tool: Garden.Tool, spot: Vector2) -> void:
	var delay := 0.09 if tool == Garden.Tool.CAN else ToolModel.HIT_SECONDS
	var sound := "compost" if _has_fed and tool == Garden.Tool.HOE else TOOL_SOUNDS[tool]
	var at := work_point(spot)
	create_tween().tween_callback(_impact.bind(id, tool, at, sound)).set_delay(delay)
	if tool == Garden.Tool.BASKET:
		# What was picked lands in the basket.
		create_tween().tween_callback(Sounds.play_at.bind("basket", at, -5.0)).set_delay(delay + BASKET_SECONDS)


func _impact(id: int, tool: Garden.Tool, at: Vector3, sound: String) -> void:
	Sounds.play_at(sound, at)
	var world := get_parent() as World
	var gardener := world.gnome(id) if world else null
	match tool:
		Garden.Tool.CAN:
			add_child(SHOWER.new(gardener.watering_can() if gardener else null, at))
		Garden.Tool.SHOVEL, Garden.Tool.HOE, Garden.Tool.TROWEL:
			var size := 0.028 if tool == Garden.Tool.TROWEL else 0.052
			# The shovel casts soil to the left. The hoe draws it towards the boots.
			var direction := Vector3.UP
			if gardener and tool == Garden.Tool.SHOVEL:
				direction -= gardener.basis.x * 0.64
			elif gardener and tool == Garden.Tool.HOE:
				direction += gardener.basis.z * 0.55
			burst(self, at, CRUMB, Palette.WET_SOIL.lightened(0.08), 16, size, 2.16, direction.normalized())
		_:
			at.y += 0.5
			burst(self, at, CLIPPING, Color.WHITE, 9, 0.079, 1.48)


## A handful of bits thrown up from something that was worked on.
static func burst(parent: Node3D, at: Vector3, scene: PackedScene, color: Color, amount: int,
		size: float, upward: float, direction := Vector3.UP) -> void:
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
	bits.direction = direction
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

