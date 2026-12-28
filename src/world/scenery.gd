class_name Scenery
extends Node3D
## Fixed scenery around the garden. Keep model origins at the existing physics anchors.

## Where lily pads float, from the middle of a pond.
const LILY_SPOTS: Array[Vector3] = [Vector3(1.8, 0.0, 1.3), Vector3(2.7, 0.0, 0.4), Vector3(-2.2, 0.0, -2.0), Vector3(-1.4, 0.0, -3.0),
	Vector3(0.4, 0.0, 3.2), Vector3(-3.4, 0.0, 1.4)]
const GARDEN_SIGN := preload("res://assets/models/market/garden_sign.glb")
const WHEELBARROW := preload("res://assets/models/scenery/wheelbarrow.glb")
const SOIL := preload("res://assets/models/scenery/soil.glb")
const BARREL := preload("res://assets/models/scenery/barrel.glb")
const RAINWATER := preload("res://assets/models/scenery/rainwater.glb")
const MOSS := preload("res://assets/models/wildlife/moss.glb")
const TWIG := preload("res://assets/models/wildlife/twig.glb")
const NECTAR := preload("res://assets/models/structures/nectar.glb")
const SPIKES := preload("res://assets/models/wildlife/border_spikes.glb")
const SORREL := preload("res://assets/models/wildlife/wood_sorrel.glb")
const LITTER := preload("res://assets/models/landscape/litter.glb")
const SEDGE := preload("res://assets/models/landscape/sedge.glb")
const SHINGLE := preload("res://assets/models/landscape/shingle.glb")
const BANK := preload("res://assets/models/scenery/bank.glb")
const BOULDER := preload("res://assets/models/scenery/boulder.glb")
const REED := preload("res://assets/models/scenery/reed.glb")
const CATTAIL := preload("res://assets/models/scenery/cattail.glb")
const PAD := preload("res://assets/models/scenery/pad.glb")
const LILY := preload("res://assets/models/scenery/lily.glb")
const STEM := preload("res://assets/models/scenery/stem.glb")
const CAPS := [
	preload("res://assets/models/scenery/cap.glb"),
	preload("res://assets/models/scenery/apricot.glb"),
	preload("res://assets/models/scenery/chestnut.glb"),
]

static var _granite_finish: ShaderMaterial
var perches: Array[Vector3] = []
var flower_tips: Array[Vector3] = []
## The feet of the tall spikes of flowers in the borders.
var spires: Array[Vector3] = []
var rocks: Array[Vector3] = []
var crags: Array[MeshInstance3D] = []
var _snail_spot := Vector3.ZERO
var _easel: StaticBody3D
var _print: Sprite3D
var _mail_flag: Node3D
var _letter: Node3D
var _festival := Node3D.new()
var _map: MapData
var _rooms: Dictionary[String, Node3D] = {}
var _rng := RandomNumberGenerator.new()
var _lamps: Array[OmniLight3D] = []
var _glass: ShaderMaterial
var _kit: Dictionary
var _cap_material := ShaderMaterial.new()
var _caps := Paint.toon(Color.WHITE, Color("45edce")).duplicate() as ShaderMaterial
var _tails: Array[ShaderMaterial] = []
var _bugs: Array[MeshInstance3D] = []
var _pools: Array[OmniLight3D] = []
var _fireflies: CPUParticles3D
var _pollen: CPUParticles3D
var _visitors := preload("res://src/world/visitors.gd").new()


func build(map: MapData, water: ShaderMaterial = null) -> void:
	_map = map
	_rng.seed = 31
	# A material of its own, because its glow changes through the day.
	_glass = Paint.toon(Color("807568")).duplicate()
	_glass.set_shader_parameter("glow", Palette.BUTTER)
	_glass.set_shader_parameter("glazed", true)
	_kit = BoundaryKit.REGIONS[map.land["home"]]
	var home := Home.new()
	home.position = map.on_ground(map.cottage)
	home.rotation.y = map.cottage_turn
	add_child(home)
	home.build(map.land["home"], _glass)
	_add_village()
	add_to_group("village_rooms")
	_rooms[""] = preload("res://src/world/interior.gd").new()
	add_child(_rooms[""])
	_add_mailbox()
	add_child(_festival)
	Session.garden_replaced.connect(_refresh_festival)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("festival_stops"):
			_refresh_festival())
	_refresh_festival()
	var road := MoleRoad.new()
	add_child(road)
	road.build(map, _glass)
	if map.land.has("landmark"):
		var landmark := Landmark.new()
		add_child(landmark)
		landmark.build(map, _glass)
	_add_fence()
	_add_flower_borders()
	var approach := preload("res://src/world/garden_walk.gd").new()
	add_child(approach)
	approach.build(map, home)
	_add_stones()
	for spot: Array in map.land["lanterns"]:
		_add_lantern(MapData.point_of(spot))
	_add_mushrooms()
	_add_mooncaps()
	_add_pond_life(water)
	_add_garden_corner()
	_add_tiny_life()
	add_child(_visitors)
	_visitors.build(_snail_spot)
	_add_drift()
	_add_woodland_floor()


## Fireflies come out on warm nights, and pollen drifts on dry, warm days.
func set_life(night: float, high: float, falling: float) -> void:
	_update_mooncaps(night)
	_visitors.set_weather(night, high, falling)
	_glass.set_shader_parameter("glow_strength", night * 1.5)
	var camera := get_viewport().get_camera_3d()
	for room in _rooms.values():
		room.visible = camera != null and absf(camera.global_position.y - room.position.y) < 5.0
		if room.visible:
			room.set_night(night)
	for lamp in _lamps:
		lamp.light_energy = night * 2.2
		lamp.visible = night > 0.01
	_fireflies.emitting = night > 0.6 and high > 66.0 and falling < 0.1
	_pollen.emitting = night < 0.2 and high > 50.0 and falling < 0.1


func _add_mooncaps() -> void:
	var abdomen := Paint.ball(0.064)
	for j in 3:
		_tails.append(Paint.toon(Color("ffe368"), Color("ffbf31")).duplicate())
	for spot in _map.mooncaps:
		var patch := Paint.part(self, GardenKit.mesh(preload("res://assets/models/structures/mooncap.glb")),
			Color.WHITE, _map.on_ground(spot))
		patch.material_override = _caps
		var lamp := OmniLight3D.new()
		lamp.position.y = 0.94
		lamp.light_color = Color("caefd7")
		lamp.omni_range = 3.4
		patch.add_child(lamp)
		_pools.append(lamp)
		for j in 3:
			var bug := Paint.part(patch, GardenKit.mesh(preload("res://assets/models/structures/glowbug.glb")), Color.WHITE)
			var tail := Paint.part(bug, abdomen, Color.WHITE)
			tail.scale.z = 1.4
			tail.material_override = _tails[j]
			_bugs.append(bug)


func _update_mooncaps(night: float) -> void:
	var active := Session.clock.hour >= Market.FIREFLY_HOUR
	_caps.set_shader_parameter("glow_strength", night * 0.29)
	var t := 0.0 if Settings.less_motion else Time.get_ticks_msec() * 0.001
	if active:
		for j in 3:
			_tails[j].set_shader_parameter("glow_strength", 1.55 + 0.65 * sin(t * 2.8 + j * 2))
	for i in _pools.size():
		var waiting := active and not (Session.garden.market.fireflies & (1 << i))
		var outing := Session.garden.outing
		var dancing := active and outing.parade(Session.garden.market) and i == (outing.variant + outing.stage) % 3
		waiting = waiting or dancing
		_pools[i].visible = night > 0.01
		_pools[i].light_energy = night * (1.1 if waiting else 0.4)
		for j in 3:
			var bug := _bugs[3 * i + j]
			bug.visible = waiting
			if waiting:
				var a := t * 0.77 + j * TAU / 3.0 + i
				bug.position = Vector3(0.59 * cos(a), 1.24 + 0.21 * sin(a * 3.0 + j), 0.47 * sin(a))
				if dancing and outing.done:
					bug.position = Vector3(0.9 * sin(2 * a), 1.45 + 0.42 * cos(a), 0.55 * sin(a))
				bug.rotation.y = PI - a


func _refresh_festival() -> void:
	for old in _festival.get_children():
		old.queue_free()
	var day := Session.garden.current_day
	if not GardenCalendar.festival_open(day):
		return
	var prize: String = GardenCalendar.PRIZES[GardenCalendar.season_of(day)]
	for i in _map.festival_stops.size():
		if Session.garden.festival_stops & (1 << i):
			continue
		var display := Node3D.new()
		_festival.add_child(display)
		display.position = _map.on_ground(_map.festival_stops[i])
		var toward := -_map.cottage.sign()
		display.rotation.y = atan2(toward.x, toward.y)
		GardenKit.part(display, PieceModel.PRIZE_MODELS[prize], GardenKit.Finish.JOINERY, Color.WHITE)
		GardenKit.part(display, preload("res://assets/models/structures/festival_flag.glb"),
			GardenKit.Finish.JOINERY, Color.WHITE, Vector3(0.34, 0, -0.15))


func frame_photo(image: Texture2D) -> void:
	if not image:
		if _easel:
			_easel.queue_free()
			_easel = null
		return
	if not _easel:
		_easel = StaticBody3D.new()
		add_child(_easel)
		var outward := Vector2(sin(_map.cottage_turn), cos(_map.cottage_turn))
		_easel.position = _map.on_ground(_map.door + outward * 1.62 - outward.orthogonal() * 2.58)
		_easel.rotation.y = _map.cottage_turn + 0.26
		Props.add_box(_easel, Vector3(1.23, 1.36, 0.32), Vector3(0, 0.68, -0.04))
		GardenKit.part(_easel, preload("res://assets/models/structures/photo_easel.glb"), GardenKit.Finish.JOINERY, Color.WHITE)
		_print = Sprite3D.new()
		_print.position = Vector3(0, 0.927, 0.079)
		_print.double_sided = false
		_print.transparent = false
		_easel.add_child(_print)
	_print.pixel_size = 0.99 / image.get_width()
	_print.texture = image


# Only build the furnished room when this computer visits it.
func visit_home(id: String) -> void:
	if not _rooms.has(id):
		var room := preload("res://src/world/neighbor_home.gd").new(id)
		_rooms[id] = room
		add_child(room)


func _add_village() -> void:
	for id in _map.homes:
		var spot := _map.homes[id]
		var facing := _map.home_facing(id)
		var house := Home.new()
		house.name = id.capitalize() + "House"
		house.position = _map.on_ground(spot)
		house.rotation.y = atan2(facing.x, facing.y)
		house.scale = Vector3.ONE * 0.72
		add_child(house)
		house.build(Home.RESIDENCES[id], _glass)
		var resident := Neighbor.find(id)
		var sill: Vector2 = Home.THRESHOLDS[Home.RESIDENCES[id]]
		var lintel := Vector3(0, sill.y + 2.26, sill.x + 0.405)
		GardenKit.part(house, preload("res://assets/models/house/name_board.glb"), GardenKit.Finish.JOINERY, Color(resident.look.hat_color), lintel)
		var plaque := Label3D.new()
		plaque.text = resident.title
		plaque.font = CozyTheme.SCRIPT
		plaque.font_size = 62
		plaque.pixel_size = 0.00365
		plaque.modulate = Color("fff1c6")
		plaque.outline_modulate = Color("492d22")
		plaque.position = lintel + Vector3(0, 0, 0.075)
		house.add_child(plaque)


func _add_mailbox() -> void:
	var box := StaticBody3D.new()
	add_child(box)
	box.position = _map.on_ground(_map.mailbox)
	box.rotation.y = _map.cottage_turn
	Props.add_box(box, Vector3(0.62, 1.22, 0.53), Vector3.UP * 0.61)
	GardenKit.part(box, preload("res://assets/models/structures/mailbox.glb"), GardenKit.Finish.JOINERY, Color.WHITE)
	_mail_flag = GardenKit.part(box, preload("res://assets/models/structures/mail_flag.glb"),
		GardenKit.Finish.JOINERY, Color.WHITE, Vector3(0.315, 0.879, 0))
	_letter = GardenKit.part(box, preload("res://assets/models/structures/mail_letter.glb"),
		GardenKit.Finish.JOINERY, Color.WHITE, Vector3(0, 0.991, 0.318), Vector3(-0.22, 0, -0.08))
	Session.garden_replaced.connect(_refresh_mail)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("market") or patch.has("post"):
			_refresh_mail())
	_refresh_mail()


func _refresh_mail() -> void:
	_letter.visible = Session.garden.market.post.is_unread or not Session.garden.market.post.pending.is_empty()
	_mail_flag.rotation.z = -0.23 if _letter.visible else -2.82


## Group tall spikes and low cream flowers against the fence, with open
## stretches between groups. Stay outside the build grid and both gateways.
func _add_flower_borders() -> void:
	var clumps: Array[Transform3D] = []
	for at in _map.nectar:
		clumps.append(Transform3D(Basis.IDENTITY, _map.on_ground(at)))
	var spikes: Array[Transform3D] = []
	var sorrel: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3481
	for normal: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var along := normal.orthogonal()
		var half := MapData.GARDEN_HALF
		var span := absf(along.dot(half))
		for t: float in [-0.79, -0.41, 0.35, 0.74]:
			var center := normal * half + along * (span * t + rng.randf_range(-0.57, 0.57))
			for j in range(-2, 3):
				var at := center + along * (j * 0.45) + normal * rng.randf_range(-0.13, 0.21)
				if not _map.is_dry(at) or _map.path_distance(at) < 1.4 or _map.pond_distance(at) < 0.9:
					continue
				var scale_by := rng.randf_range(0.84, 1.16)
				var pose := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale_by)
				var plant := Transform3D(pose, _map.on_ground(at))
				if j == 0 or j == 1:
					spikes.append(plant)
				elif j == -2:
					clumps.append(plant)
				elif j == -1:
					# Keep the sorrel beside the landing flowers low.
					sorrel.append(plant)
				else:
					sorrel.append(Transform3D(pose.scaled(Vector3.ONE * 1.43), plant.origin))
	# Turn a tall flower toward the lawn, clear of the other petals. The
	# two opposite stems are 3 and 7 in tools/models/butterflies.py.
	for i in clumps.size():
		var clump := clumps[i]
		var tip := Vector3(-0.255, 0.675, 0.212) if i % 2 else Vector3(0.255, 0.675, -0.212)
		var inward := -Vector2(clump.origin.x, clump.origin.z)
		var turn := atan2(tip.z, tip.x) - inward.angle() + sin(i * 2.4) * 0.37
		clump.basis = Basis(Vector3.UP, turn).scaled(clump.basis.get_scale())
		clumps[i] = clump
		flower_tips.append(clump * tip)
	spires.assign(spikes.map(func(plant: Transform3D) -> Vector3: return plant.origin))
	_scatter(NECTAR, clumps)
	_scatter(SPIKES, spikes)
	_scatter(SORREL, sorrel)


## A paling fence around the garden with openings where paths meet it.
func _add_fence() -> void:
	var half := MapData.GARDEN_HALF + Vector2(0.6, 0.6)
	var corners: Array[Vector2] = [
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y),
	]
	var rails: Array[Transform3D] = []
	var pickets: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var along := (to - from).normalized()
		var turn := Basis(Vector3.UP, -along.angle())
		var length := from.distance_to(to)
		var body := StaticBody3D.new()
		add_child(body)
		# The walking obstacle extends well above the tops of the pickets.
		body.add_to_group(&"garden_fence")
		var gaps := [length / 2.0 - 1.5, length / 2.0 + 1.5] if i % 2 == 0 else [length, length]
		for span: Vector2 in [Vector2(0.0, gaps[0]), Vector2(gaps[1], length)]:
			var span_length := span.y - span.x
			if span_length <= 0.0:
				continue
			var middle := from + along * (span.x + span.y) / 2.0
			for rail_height: float in [0.35, 0.72]:
				var basis := turn.scaled_local(Vector3(span_length, 0.88, 0.66))
				rails.append(Transform3D(basis, Vector3(middle.x, rail_height, middle.y)))
			Props.add_box(body, Vector3(span_length, 2.4, 0.3), Vector3(middle.x, 1.2, middle.y), turn)
			var count := roundi(span_length / 0.5)
			for j in count + 1:
				var at := from + along * lerpf(span.x, span.y, float(j) / count)
				var jitter := _rng.randf_range(-0.08, 0.08)
				var lean := turn * Basis(Vector3.BACK, _rng.randf_range(-0.067, 0.067))
				# Vary the sawn widths without moving perches or changing the random stream.
				lean = lean.scaled_local(Vector3(1.0 + 0.105 * sin(j * 2.37 + i), 1.0, 1.0))
				var shade := _rng.randf() * 0.18
				# Sample even at shared corners and gate posts to keep later scenery seeded.
				var gate_post := i % 2 == 0 and (absf(at.x) < 1.8 or absf(absf(at.x) - 3.0) < 0.15)
				if j == count or gate_post:
					continue
				pickets.append(Transform3D(lean, Vector3(at.x, 0.44 + jitter, at.y)))
				tints.append(Color.WHITE.darkened(shade))
	# Match each perch to the closest actual post, including its lean and height.
	var tip := GardenKit.mesh(_kit.picket).get_aabb().end.y
	for target in Robin.PERCHES:
		var nearest := Vector3.INF
		for pose in pickets:
			var candidate := pose * (Vector3.UP * (tip - 0.012))
			if candidate.distance_squared_to(target) < nearest.distance_squared_to(target):
				nearest = candidate
		perches.append(nearest)
	BoundaryKit.batch(self, _kit.picket, pickets, tints)
	BoundaryKit.batch(self, _kit.rail, rails)
	var vines := ShaderMaterial.new()
	vines.shader = BoundaryKit.VINES
	for z: float in [-half.y, half.y]:
		var gate := Paint.part(self, GardenKit.mesh(_kit.gate), Color.WHITE, Vector3(0.0, 0.0, z))
		gate.material_override = PieceModel.painted_finish()
		var garland := MeshInstance3D.new()
		garland.mesh = GardenKit.mesh(_kit.vines)
		garland.material_override = vines
		gate.add_child(garland)


## Where each stone of the paths lies, with the box round its mesh.
var flagstones: Array[Array] = []


func _add_stones() -> void:
	var stones: Array[Array] = []
	for scene in PieceModel.STEPS:
		var poses: Array[Transform3D] = []
		stones.append(poses)
	var index := 0
	for path in _map.paths:
		for i in path.size() - 1:
			var count := maxi(1, roundi(path[i].distance_to(path[i + 1]) / 1.15))
			for j in count:
				var point := path[i].lerp(path[i + 1], float(j) / count)
				point += Vector2(_rng.randf_range(-0.14, 0.14), _rng.randf_range(-0.14, 0.14))
				var size := _rng.randf_range(0.73, 0.96)
				if _map.stream_distance(point) < 0.68 or _map.is_on_boards(point) or _map.height_at(point.x, point.y) < _map.sea:
					continue
				var turn := Basis(Vector3.UP, _rng.randf() * TAU)
				# The hut landing replaces the stone directly under its door.
				if _map.approach_kind == "lagoon" and point.distance_to(_map.door) < 0.8:
					continue
				# Leave a full flagstone radius clear at both bridge abutments.
				if _map.has_brook and (point * _map.cottage.sign()).distance_to(MapData.CROSSING) < 2.64:
					continue
				var basis := _slope_at(point) * turn.scaled(Vector3(size, 0.95, size))
				var pose := Transform3D(basis, _map.on_ground(point))
				if _snail_spot == Vector3.ZERO and j == 1:
					var top := GardenKit.mesh(PieceModel.STEPS[index]).get_aabb().end.y
					_snail_spot = pose * (Vector3.UP * (top - 0.008))
				stones[index].append(pose)
				flagstones.append([pose, GardenKit.mesh(PieceModel.STEPS[index]).get_aabb()])
				index = (index + 1) % stones.size()
	for i in stones.size():
		if not stones[i].is_empty():
			var mesh := GardenKit.mesh(PieceModel.STEPS[i])
			var group := Props.draw_many(self, mesh, Color.WHITE, stones[i])
			group.material_override = PieceModel.stone_finish()


# Sample across a slab's footprint so both edges settle into sloping paths.
func _slope_at(point: Vector2) -> Basis:
	var across := _map.on_ground(point + Vector2.RIGHT * 0.5) - _map.on_ground(point - Vector2.RIGHT * 0.5)
	var along := _map.on_ground(point + Vector2.DOWN * 0.5) - _map.on_ground(point - Vector2.DOWN * 0.5)
	return Basis(Quaternion(Vector3.UP, along.cross(across).normalized()))


func _paint_many(scene: PackedScene, finish: GardenKit.Finish, poses: Array[Transform3D], tints: Array[Color] = []) -> void:
	var group := Props.draw_many(self, GardenKit.mesh(scene), Color.WHITE, poses, tints)
	group.material_override = GardenKit.painted(finish, Color.WHITE)
	if scene == BANK:
		group.set_instance_shader_parameter("bank_stone", 1.0)


func _add_lantern(spot: Vector2) -> void:
	var lantern := StaticBody3D.new()
	lantern.position = _map.on_ground(spot)
	lantern.rotation.y = _rng.randf() * TAU
	add_child(lantern)
	Props.add_box(lantern, Vector3(0.3, 4.0, 0.3), Vector3(0.0, 2.0, 0.0))
	Paint.part(lantern, GardenKit.mesh(_kit.support), Color.WHITE).material_override = PieceModel.painted_finish()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.38, 1.34, 0.0)
	BoundaryKit.lantern(lantern, _kit, _glass, lamp.position)
	lamp.light_color = Palette.BUTTER
	lamp.omni_range = 7.0
	lamp.omni_attenuation = 1.3
	lantern.add_child(lamp)
	_lamps.append(lamp)


## Springy enough to bounce on.
func _add_mushrooms() -> void:
	_cap_material.shader = Home.ORGANIC_ROOF
	for spot: Array in _map.land["mushrooms"]:
		var cluster := MapData.point_of(spot)
		if _map.home_distance(cluster) < 4.6:
			continue
		for i in _rng.randi_range(3, 5):
			var mushroom := StaticBody3D.new()
			mushroom.add_to_group(Gnome.BOUNCY)
			var point := cluster + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.2, 1.1)
			mushroom.position = _map.on_ground(point)
			mushroom.rotation = Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf() * TAU, _rng.randf_range(-0.12, 0.12))
			mushroom.scale = Vector3.ONE * _rng.randf_range(0.6, 1.7)
			add_child(mushroom)
			var shape := CollisionShape3D.new()
			var cylinder := CylinderShape3D.new()
			cylinder.radius = 0.44
			cylinder.height = 0.92
			shape.shape = cylinder
			shape.position.y = 0.46
			mushroom.add_child(shape)
			GardenKit.part(mushroom, STEM, GardenKit.Finish.BOTANICAL, Color.WHITE)
			var cap := MeshInstance3D.new()
			cap.mesh = GardenKit.mesh(CAPS[_rng.randi() % CAPS.size()])
			cap.material_override = _cap_material
			mushroom.add_child(cap)


# Use a separate stream so extra details never move lanterns or flowers.
func _add_drift() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 415
	var leaves: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	for tree: Array in _map.land["trees"]:
		for i in 6:
			var point := MapData.point_of(tree) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.55, 2.2)
			if MapData.garden_distance(point) > 0.4 and _map.is_dry(point):
				leaves.append(_drift_pose(point, rng))
	for path in _map.paths:
		for i in path.size() - 1:
			var span := path[i + 1] - path[i]
			for j in ceili(span.length() * 3.0):
				var offset := span.normalized().orthogonal() * rng.randf_range(0.51, 0.98)
				var point := path[i] + span * rng.randf() + (offset if j % 2 else -offset)
				if j % 5 == 0:
					leaves.append(_drift_pose(point, rng))
				else:
					stones.append(_drift_pose(point, rng))
	var rushes: Array[Transform3D] = []
	# Extend pebble drifts into the shallows, between the large rim stones.
	for i in 182:
		var point := _map.pond + Vector2.from_angle(rng.randf() * TAU) * (_map.pond_radius + rng.randf_range(-1.43, 0.55))
		stones.append(_drift_pose(point, rng))
	for i in 24:
		var angle := rng.randf() * TAU
		for j in 4:
			var point := _map.pond + Vector2.from_angle(angle + rng.randf_range(-0.07, 0.07)) * (_map.pond_radius + rng.randf_range(-0.74, 0.1))
			rushes.append(_drift_pose(point, rng))
	if _map.land.has("sea"):
		# Small, uneven strands follow the tide line, including on the sloping terrace.
		for i in 172:
			var angle := TAU * i / 172.0
			var reach := _map.reach_towards(angle)
			var point := Vector2.from_angle(angle) * reach
			if absf(_map.height_at(point.x, point.y) - _map.sea) > 0.65 or rng.randf() > 0.55:
				continue
			for j in rng.randi_range(2, 6):
				var sample := Vector2.from_angle(angle + rng.randf_range(-0.024, 0.024)) * (reach - rng.randf_range(0.15, 1.94))
				stones.append(_drift_pose(sample, rng))
	_draw_drift(SEDGE, rushes)
	_draw_drift(SHINGLE, stones)
	_draw_drift(LITTER, leaves)


# Small groups leave the lawn and the routes between beds clear.
func _add_woodland_floor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 481
	var moss: Array[Transform3D] = []
	var twigs: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	for tree: Array in _map.land["trees"]:
		var trunk := MapData.point_of(tree)
		var kind := str(tree[4]) if tree.size() > 4 else str(_map.land.get("tree", ""))
		for i in 4:
			var angle := i * 1.64 + rng.randf_range(-0.36, 0.36)
			var direction := Vector2.from_angle(angle)
			var point := trunk + direction * (float(tree[2]) * 0.09 + rng.randf_range(0.08, 0.31))
			if not _map.is_dry(point) or _map.path_distance(point) < 1.2 or _map.pond_distance(point) < 0.4:
				continue
			if i % 2 == 0:
				twigs.append(_drift_pose(point + direction * 0.41, rng))
			if kind == "palm":
				continue
			if i < 2:
				moss.append(_drift_pose(point, rng))
			if i % 2:
				flowers.append(_drift_pose(point + direction.orthogonal() * 0.3, rng))
	_scatter(MOSS, moss)
	_scatter(TWIG, twigs)
	_scatter(SORREL, flowers)


func _scatter(scene: PackedScene, poses: Array[Transform3D]) -> void:
	if poses.is_empty():
		return
	var patch := Props.draw_many(self, GardenKit.mesh(scene), Color.WHITE, poses)
	patch.material_override = GardenKit.painted(GardenKit.Finish.BARK if scene == TWIG else GardenKit.Finish.BOTANICAL, Color.WHITE)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if scene == SORREL or scene == SPIKES:
		patch.set_instance_shader_parameter("flutter", 4.0)


func _drift_pose(point: Vector2, rng: RandomNumberGenerator) -> Transform3D:
	var turn := Basis(Vector3.UP, rng.randf() * TAU)
	var scale_by := rng.randf_range(0.55, 1.19)
	return Transform3D(_slope_at(point) * turn.scaled(Vector3.ONE * scale_by), _map.on_ground(point))


func _draw_drift(scene: PackedScene, poses: Array[Transform3D]) -> void:
	if poses.is_empty():
		return
	var group := Props.draw_many(self, GardenKit.mesh(scene), Color.WHITE, poses)
	group.material_override = PieceModel.path_finish()
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_pond_life(water: ShaderMaterial) -> void:
	var pads := PackedVector3Array()
	var center := Vector3(_map.pond.x, MapData.WATER_LEVEL + 0.045, _map.pond.y)
	for spot: Vector3 in LILY_SPOTS:
		var size := _rng.randf_range(0.8, 1.4)
		pads.append(Vector3(spot.x, spot.z, size * 0.53))
		var pad := GardenKit.part(self, PAD, GardenKit.Finish.BOTANICAL, Color.WHITE, center + spot,
			Vector3(0.0, rad_to_deg(atan2(spot.z, spot.x)), 0.0), Vector3.ONE * size)
		pad.set_instance_shader_parameter("lily_pad", 1.0)
	for spot: Vector3 in [Vector3(1.8, 0.008, 1.3), Vector3(-2.2, 0.008, -2.0)]:
		GardenKit.part(self, LILY, GardenKit.Finish.BOTANICAL, Color.WHITE, center + spot)
	# A ring of flat stones, open where the path arrives.
	var rim: Array[Transform3D] = []
	var rim_tints: Array[Color] = []
	var path := _map.paths[1]
	var arrival := (path[path.size() - 1] - _map.pond).angle()
	for i in 38:
		var angle := TAU * i / 38.0
		if absf(angle_difference(angle, arrival)) < 0.3:
			continue
		var point := _map.pond + Vector2.from_angle(angle) * (_map.pond_radius + 0.55 + _rng.randf_range(-0.12, 0.12))
		var turn := Basis(Vector3.UP, -angle + _rng.randf_range(-0.2, 0.2))
		rim.append(Transform3D(turn.scaled_local(Vector3(_rng.randf_range(0.74, 0.95), _rng.randf_range(0.5, 0.68), _rng.randf_range(0.86, 1.02))), _map.on_ground(point)))
		rim_tints.append(Color.WHITE.lerp(Color("dac8bb"), _rng.randf()))
	_paint_many(BANK, GardenKit.Finish.MASONRY, rim, rim_tints)
	# Reeds around the far shore, and a few boulders.
	var reeds: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	for i in 46:
		var angle := arrival + PI + _rng.randf_range(-1.4, 1.4)
		var point := _map.pond + Vector2.from_angle(angle) * (_map.pond_radius + _rng.randf_range(-0.7, 0.5))
		var height := _rng.randf_range(0.8, 1.8)
		var lean := Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), 0.0, _rng.randf_range(-0.12, 0.12)))
		var foot := _map.on_ground(point)
		reeds.append(Transform3D(lean.scaled_local(Vector3(1.0, height, 1.0)), foot + lean.y * height / 2.0))
		if i % 3 == 0:
			heads.append(Transform3D(lean, foot + lean.y * height))
	_paint_many(REED, GardenKit.Finish.BOTANICAL, reeds)
	_paint_many(CATTAIL, GardenKit.Finish.BOTANICAL, heads)
	if water:
		water.set_shader_parameter("pads", pads)
		water.set_shader_parameter("bank_profile", _bank_profile(center, rim, reeds))
	for boulder: Array in _map.land["boulders"]:
		_add_boulder(MapData.point_of(boulder), boulder[2])


## Unwrap the bank into a narrow strip. Each texel records the stone or reed
## height above water at that angle, softened by filtering in the pond shader.
static func _bank_profile(center: Vector3, rim: Array[Transform3D], reeds: Array[Transform3D]) -> ImageTexture:
	const WIDTH := 1024
	var strip := Image.create_empty(WIDTH, 1, false, Image.FORMAT_RGF)
	for stone in rim:
		var offset := stone.origin - center
		var x := roundi(atan2(offset.z, offset.x) * WIDTH / TAU)
		var span := ceili(WIDTH * 0.52 / (offset.length() * TAU))
		for i in range(-span, span + 1):
			var top := offset.y + 0.19 * sqrt(1.0 - pow(float(i) / span, 2.0))
			strip.set_pixel(posmod(x + i, WIDTH), 0, Color(top, 0.0, 0.0))
	for reed in reeds:
		var offset := reed.origin - center
		var x := posmod(roundi(atan2(offset.z, offset.x) * WIDTH / TAU), WIDTH)
		var top := offset.y + reed.basis.y.y * 0.5
		var sample := strip.get_pixel(x, 0)
		sample.g = maxf(top, sample.g)
		strip.set_pixel(x, 0, sample)
	return ImageTexture.create_from_image(strip)


static func _granite() -> ShaderMaterial:
	if _granite_finish == null:
		_granite_finish = ShaderMaterial.new()
		_granite_finish.shader = preload("res://shaders/boundary.gdshader")
	return _granite_finish


func _add_boulder(point: Vector2, radius: float) -> void:
	var body := StaticBody3D.new()
	body.position = _map.on_ground(point)
	add_child(body)
	# In the mountains they are of the same gray rock as the slopes.
	var is_granite: bool = _map.land.get("rock", false)
	var turn := Vector3(10.0, _rng.randf() * 360.0, 6.0)
	var size := Vector3(1.3, 0.85, 1.05) if is_granite else Vector3(1.2, 0.72, 0.95)
	var pose := Transform3D(Basis.from_euler(turn * PI / 180.0).scaled_local(size * radius), Vector3.UP * radius * 0.2)
	var mesh := GardenKit.mesh(Foliage.GRANITE if is_granite else BOULDER)
	if is_granite:
		Props.draw_many(body, mesh, Color.WHITE, [pose] as Array[Transform3D], [Color("a7a5ad").lerp(Color("85868f"), fposmod(point.x * 0.7, 1.0))] as Array[Color]).material_override = _granite()
	else:
		GardenKit.part(body, BOULDER, GardenKit.Finish.MASONRY, Color.WHITE).transform = pose
	# The tilted rock's actual top, not the round obstacle used for walking.
	var top := Vector3.ZERO
	for vertex: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var surface := pose * vertex
		if surface.y > top.y:
			top = surface
	rocks.append(body.position + top)
	if is_granite and radius > Haunts.CRAG:
		# Not drawn: the shape of the rock, for whoever climbs it.
		var crag := MeshInstance3D.new()
		crag.mesh = mesh
		crag.visible = false
		crag.set_meta(&"crag", true)
		body.add_child(crag)
		crag.transform = pose
		crags.append(crag)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius * 0.95
	shape.shape = sphere
	body.add_child(shape)


## A corner of tools that hints at the gardening to come.
func _add_garden_corner() -> void:
	var barrel := StaticBody3D.new()
	barrel.position = _map.on_ground(MapData.point_of(_map.land["barrel"]))
	add_child(barrel)
	Props.add_box(barrel, Vector3(1.1, 1.2, 1.1), Vector3(0.0, 0.6, 0.0))
	# Aim the tap into the clearing, leaving the collider axis-aligned.
	var toward := _map.spawn - MapData.point_of(_map.land["barrel"])
	var cooperage := GardenKit.part(barrel, BARREL, GardenKit.Finish.JOINERY, Color.WHITE)
	cooperage.rotation.y = atan2(toward.x, toward.y)
	GardenKit.part(barrel, RAINWATER, GardenKit.Finish.TIN, Color.WHITE)

	var barrow := StaticBody3D.new()
	barrow.position = _map.on_ground(MapData.point_of(_map.land["barrow"]))
	barrow.rotation.y = _map.land["barrow"][2]
	add_child(barrow)
	Props.add_box(barrow, Vector3(1.0, 1.0, 2.1), Vector3(0.0, 0.5, 0.2))
	GardenKit.part(barrow, WHEELBARROW, GardenKit.Finish.TOOL, Color.WHITE)
	GardenKit.part(barrow, SOIL, GardenKit.Finish.MASONRY, Color.WHITE)

	# A packet left beside the barrow, with two more in the trug.
	var supplies := Node3D.new()
	supplies.position = Vector3(0.72, 0.0, 0.08)
	supplies.rotation.y = 0.85
	barrow.add_child(supplies)
	GardenKit.part(supplies, ToolModel.BASKET, GardenKit.Finish.WICKER, Color.WHITE,
		Vector3(0.0, 0.415, 0.086), Vector3.ZERO, Vector3.ONE * 1.31)
	const PACKET := preload("res://assets/models/landmarks/packet.glb")
	for side: float in [-1.0, 1.0]:
		GardenKit.part(supplies, PACKET, GardenKit.Finish.JOINERY, Color.WHITE,
			Vector3(0.074 * side, 0.224, 0.052 * side), Vector3(-11.0, side * 13.0, -19.0 * side))
	GardenKit.part(supplies, PACKET, GardenKit.Finish.JOINERY, Color.WHITE,
		Vector3(0.07, 0.024, 0.389), Vector3(-90.0, -24.0, 0.0))

	var sign_post := StaticBody3D.new()
	sign_post.position = _map.on_ground(MapData.point_of(_map.land["sign"]))
	# Turned to greet gnomes stepping off the path from the cottage.
	sign_post.rotation.y = _map.land["sign"][2]
	add_child(sign_post)
	Props.add_box(sign_post, Vector3(1.5, 3.0, 0.3), Vector3(0.0, 1.5, 0.0))
	GardenKit.part(sign_post, GARDEN_SIGN, GardenKit.Finish.JOINERY, Color.WHITE)
	for face: float in [-1.0, 1.0]:
		var words := Label3D.new()
		words.text = Place.here.title
		words.font = CozyTheme.SCRIPT
		words.font_size = 64
		words.pixel_size = 0.0028
		words.outline_size = 0
		words.modulate = Palette.CREAM
		words.shaded = false
		words.double_sided = false
		words.position = Vector3(0.0, 1.1, 0.154 * face)
		words.rotation_degrees = Vector3(0.0, 90.0 - 90.0 * face, 0.0)
		sign_post.add_child(words)


func _add_tiny_life() -> void:
	_fireflies = _make_drifters(70, 0.035, Color("f6f29a"), 7.0, 2.5)
	_pollen = _make_drifters(60, 0.018, Palette.CREAM, 9.0)


func _make_drifters(amount: int, size: float, color: Color, lifetime: float, glow := 0.0) -> CPUParticles3D:
	var drifters := CPUParticles3D.new()
	drifters.amount = amount
	drifters.lifetime = lifetime
	drifters.randomness = 1.0
	var mote := QuadMesh.new()
	mote.size = Vector2.ONE * size * 4.0
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/drifter.gdshader")
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("glow", glow)
	mote.material = material
	drifters.mesh = mote
	drifters.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drifters.emission_box_extents = Vector3(32.0, 0.9, 30.0)
	drifters.position.y = 1.5
	drifters.gravity = Vector3.ZERO
	drifters.direction = Vector3(1.0, 0.2, 0.3)
	drifters.spread = 180.0
	drifters.initial_velocity_min = 0.2
	drifters.initial_velocity_max = 0.6
	drifters.tangential_accel_min = -0.2
	drifters.tangential_accel_max = 0.2
	var pulse := Curve.new()
	for i in 9:
		pulse.add_point(Vector2(i / 8.0, 1.0 if i % 2 == 1 else (0.0 if i in [0, 8] else 0.35)))
	drifters.scale_amount_curve = pulse
	drifters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drifters)
	return drifters
