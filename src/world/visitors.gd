extends Node3D
## Residents of player-built shelters. Wild pollinators move independently of the shelters.

const BEE := preload("res://assets/models/wildlife/bee.glb")
const BEE_WING := preload("res://assets/models/wildlife/bee_wing.glb")
const BUTTERFLY := preload("res://assets/models/wildlife/butterfly.glb")
const BUTTERFLY_WING := preload("res://assets/models/wildlife/butterfly_wing.glb")
const FROG := preload("res://assets/models/wildlife/frog.glb")
const LADYBUG := preload("res://assets/models/wildlife/ladybug.glb")
const FLIGHT := preload("res://src/world/butterfly_flight.gd")
## How many plants the bee goes round.
const BLOSSOMS := 5
const SNAIL := preload("res://assets/models/wildlife/snail.glb")

var bird_perch := Vector3.INF
var bird_turn := 0.0
var _frog: MeshInstance3D
var _ladybug: MeshInstance3D
var _log := Vector3.INF
var _log_basis := Basis.IDENTITY
var _hotel_basis := Basis.IDENTITY
var _dish_basis := Basis.IDENTITY
var _fliers: Array[MeshInstance3D] = []
var _stops: Dictionary[int, Vector3] = {}
var _snail: MeshInstance3D
var _time := 0.0
var _stone: Vector3


static func flier(parent: Node3D, bee: bool) -> MeshInstance3D:
	return FLIGHT.make_flier(parent, BEE if bee else BUTTERFLY, BEE_WING if bee else BUTTERFLY_WING,
			FLIGHT.Kind.BEE if bee else FLIGHT.Kind.BUTTERFLY)


func build(stone: Vector3) -> void:
	_fliers.append(flier(self, true))
	_fliers.append(flier(self, false))
	_frog = GardenKit.part(self, FROG, GardenKit.Finish.WILDLIFE, Color.WHITE)
	_ladybug = GardenKit.part(self, LADYBUG, GardenKit.Finish.WILDLIFE, Color.WHITE)
	_snail = GardenKit.part(self, SNAIL, GardenKit.Finish.WILDLIFE, Color.WHITE)
	_stone = stone
	_snail.position = stone
	_snail.rotation.y = Place.here.map().cottage_turn + 1.04
	Paint.shelter(self)
	set_weather(1.0, 0.0, 0.0)
	Session.garden_replaced.connect(_find_stops)
	Session.garden_changed.connect(func(patch: Dictionary) -> void:
		if patch.has("pieces") or patch.has("plants"):
			_find_stops())
	_find_stops()


func _find_stops() -> void:
	_stops.clear()
	_hotel_basis = Basis.IDENTITY
	bird_perch = Vector3.INF
	_log = Vector3.INF
	_frog.hide()
	var garden := Session.garden
	var spots := garden.visitor_spots(Session.today())
	for habitat: String in spots:
		var piece := garden.layout.pieces[spots[habitat]]
		# Shelters can stand anywhere and face any way.
		var pose := BuildView.pose_of(piece) if DecorSpots.is_free(piece) else Transform3D(Basis.IDENTITY, garden.layout.place_of(spots[habitat]))
		match habitat:
			"bee_hotel":
				_hotel_basis = pose.basis
				_stops[0] = pose * Vector3(0, 0.85, 0.54)
			"butterfly_dish":
				_dish_basis = pose.basis
				_stops[1] = pose * Vector3(-0.108, 0.446, -0.057)
			"birdhouse":
				bird_perch = pose * Vector3(0, 1.073, 0.645)
				bird_turn = pose.basis.get_euler().y
			"ladybug_logs":
				_log_basis = pose.basis
				_log = pose * Vector3(0.16, 0.652, 0.1)
			"pond":
				var half := Vector2(garden.layout.area_of(spots[habitat]).size) * MapData.SQUARE * 0.5
				_frog.position = pose * Vector3(half.x + 0.12, 0.42, half.y + 0.12)
				_frog.show()
	if not _stops.has(0) and Garden.insects_fly(Session.today()):
		for id in garden.layout.pieces:
			var hive := garden.layout.pieces[id]
			if hive["kind"] == "beehive" and not hive.get("inside", false):
				# Keep the bee in front of the brass tap, clear of the roof.
				var pose := BuildView.pose_of(hive) if DecorSpots.is_free(hive) else Transform3D(Basis.IDENTITY, garden.layout.place_of(id))
				_hotel_basis = pose.basis
				_stops[0] = pose * Vector3(0, 0.86, 0.94)
				break


## A few crops in bloom, first those that still wait for a bee.
static func blossoms(garden: Garden) -> Array[Vector3]:
	var waiting: Array[Vector3] = []
	var others: Array[Vector3] = []
	var ids := garden.plants.keys()
	ids.sort()
	for id: int in ids:
		var in_flower := garden.has_bolted(id) or garden.stage_of(id) == Garden.Stage.FLOWERING or (garden.stage_of(id) == Garden.Stage.RIPE and garden.species_of(id).picture == "flower")
		if not in_flower or garden.cover_of(id) or garden.is_resting(id, garden.current_day):
			continue
		if garden.species_of(id).pollination in ["hand", "night", "midge"]:
			continue
		if garden.species_of(id).pollination in Garden.Pollination.FOR_BEES and not garden.plants[id]["pollinated"]:
			waiting.append(GardenView.top_of(garden, id))
		elif others.size() < BLOSSOMS and not garden.species_of(id).id in Garden.Pollination.NOT_FOR_BEES:
			others.append(GardenView.top_of(garden, id))
		if waiting.size() == BLOSSOMS:
			break
	waiting.append_array(others)
	return waiting.slice(0, BLOSSOMS)


func set_weather(night: float, high: float, falling: float) -> void:
	var flying := night < 0.22 and high > 55.0 and falling < 0.08
	_snail.visible = high > 44.0 and (falling > 0.1 or night > 0.44)
	for i in _fliers.size():
		_fliers[i].visible = flying and _stops.has(i)
	_ladybug.visible = flying and _log.is_finite()
	set_process(flying or _snail.visible or _frog.visible)


## The same throat pulse accompanies the frog's call on the lily pad.
static func frog_pose(frog: MeshInstance3D, time: float, call: float, jump := 0.0, crouch := 0.0) -> void:
	var motion := 0.0 if Settings.less_motion else 1.0
	var breath := 0.5 + 0.5 * sin(time * 3.9 + 0.34 * sin(time))
	var throat := (0.24 * breath + 0.86 * call) * motion
	var blink := 1.0 - smoothstep(0.039, 0.14, absf(fmod(time, 4.71) - 2.3))
	frog.set_instance_shader_parameter("blink", maxf(blink, crouch) * motion)
	frog.set_instance_shader_parameter("frog_pose", Vector2(throat, jump * motion))
	frog.scale.y = 1.0 + (0.025 * breath + 0.043 * call + 0.075 * jump - 0.17 * crouch) * motion


static func walk_ladybug(bug: MeshInstance3D, step: float, speed: float, across := Vector2.ZERO) -> void:
	var stride := 0.0 if Settings.less_motion else speed
	bug.set_instance_shader_parameter("beetle_step", Vector4(0.016 * sin(step) * stride, 0.014 * cos(step) * stride, across.x, across.y))
	bug.rotation.z = 0.054 * sin(step) * stride


func _process(delta: float) -> void:
	if not Settings.less_motion:
		_time += delta
	# Match shelter visitors on clients even when a gardener joins mid-day.
	var time := Session.clock.hour / DayClock.hours_in(1.0, 1) if Session.is_active() else _time
	if _frog.visible:
		var call := pow(maxf(0.0, sin(_time * 10.0)), 2.0) * smoothstep(0.63, 0.91, sin(_time * 1.17))
		_frog.rotation.y = -0.5 + 0.26 * smoothstep(0.3, 0.75, sin(_time * 1.12))
		frog_pose(_frog, _time, call)
	if _ladybug.visible:
		# Slow to inspect a patch of bark. Feet stop when the body does.
		var t := time * 0.68
		var turn := t + 0.5 * sin(2.0 * t)
		var yaw := atan2(-0.048 * sin(turn), 0.135 * cos(turn))
		var tilt := -0.24 * cos(turn)
		_ladybug.position = _log + _log_basis * Vector3(0.048 * cos(turn), -0.005 - 0.1 * tilt * tilt, 0.135 * sin(turn))
		_ladybug.basis = Basis(Vector3.UP, yaw)
		walk_ladybug(_ladybug, 12.0 * turn, smoothstep(0.0, 0.38, 1.0 + cos(2.0 * t)), Vector2.from_angle(yaw))
		_ladybug.basis = _log_basis * Basis(Vector3.BACK, tilt) * _ladybug.basis
	if _snail.visible:
		var wave := _time * 2.24
		var angle := _time * 0.24 - 0.054 * sin(wave)
		_snail.position = _stone + Vector3(cos(angle), 0.0, sin(angle)) * 0.137
		_snail.rotation.y = PI - angle
		var reach := Vector2(0.017 * sin(wave), 0.016 * sin(1.39 * _time))
		_snail.set_instance_shader_parameter("snail_pose", Vector2.ZERO if Settings.less_motion else reach)
	if _fliers[0].visible and _stops.has(0):
		_hover(time)
	if _fliers[1].visible and _stops.has(1):
		_sip(time)


func _hover(time: float) -> void:
	var bee := _fliers[0]
	var t := time * 1.24
	var arc := t + 0.44 * sin(2.0 * t)
	var lift := 0.12 * cos(2.0 * arc) + 0.031 * sin(5.0 * t)
	bee.position = _stops[0] + _hotel_basis * Vector3(0.32 * sin(arc), lift, 0.11 * sin(2.0 * arc))
	var toward := _hotel_basis * Vector3(0.32 * cos(arc), 0, 0.22 * cos(2.0 * arc))
	bee.rotation.y = atan2(-toward.x, -toward.z)
	FLIGHT.pose(bee, FLIGHT.Kind.BEE, _time, 1.0, 0.28 * sin(arc))


## Land on the damp sand and hold still for a sip between loops.
func _sip(time: float) -> void:
	var butterfly := _fliers[1]
	var travel := smoothstep(0.22, 0.89, fmod(time / 6.4, 1.0))
	var angle := TAU * travel
	var lift := sin(PI * travel)
	var height := lift * (0.44 + 0.085 * sin(3.0 * angle))
	butterfly.position = _stops[1] + _dish_basis * Vector3(0.38 * sin(angle), height, 0.17 * (1.0 - cos(angle)))
	var toward := _dish_basis * Vector3(0.38 * cos(angle), 0.0, 0.17 * sin(angle))
	butterfly.rotation.y = atan2(-toward.x, -toward.z)
	FLIGHT.pose(butterfly, FLIGHT.Kind.BUTTERFLY, _time, smoothstep(0.0, 0.21, lift), -0.3, 0.22 * sin(angle))
