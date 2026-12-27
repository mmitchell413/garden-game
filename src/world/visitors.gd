extends Node3D
## Residents of player-built shelters. Wild pollinators move independently of the shelters.

const BEE := preload("res://assets/models/wildlife/bee.glb")
const BEE_WING := preload("res://assets/models/wildlife/bee_wing.glb")
const BUTTERFLY := preload("res://assets/models/wildlife/butterfly.glb")
const BUTTERFLY_WING := preload("res://assets/models/wildlife/butterfly_wing.glb")
const FROG := preload("res://assets/models/wildlife/frog.glb")
const LADYBUG := preload("res://assets/models/wildlife/ladybug.glb")
## How many plants the bee goes round.
const BLOSSOMS := 5
const SNAIL := preload("res://assets/models/wildlife/snail.glb")

var bird_perch := Vector3.INF
var _frog: MeshInstance3D
var _ladybug: MeshInstance3D
var _log := Vector3.INF
var _fliers: Array[Node3D] = []
var _stops: Dictionary[int, Vector3] = {}
var _snail: MeshInstance3D
var _time := 0.0
var _stone: Vector3


static func flier(parent: Node3D, bee: bool) -> MeshInstance3D:
	var body := GardenKit.part(parent, BEE if bee else BUTTERFLY, GardenKit.Finish.WILDLIFE, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		var wing := GardenKit.part(body, BEE_WING if bee else BUTTERFLY_WING, GardenKit.Finish.WILDLIFE, Color.WHITE)
		wing.position.y = 0.028 if bee else 0.006
		wing.scale.x = side
	return body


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
				_stops[0] = pose * Vector3(0, 0.85, 0.54)
			"butterfly_dish":
				_stops[1] = pose * (Vector3.UP * 0.69)
			"birdhouse":
				bird_perch = pose * Vector3(0, 1.073, 0.645)
			"ladybug_logs":
				_log = pose * Vector3(0.16, 0.652, 0.1)
			"pond":
				var half := Vector2(garden.layout.area_of(spots[habitat]).size) * MapData.SQUARE * 0.5
				_frog.position = pose * Vector3(half.x + 0.12, 0.42, half.y + 0.12)
				_frog.show()
	if not _stops.has(0) and Garden.insects_fly(Session.today()):
		for id in garden.layout.pieces:
			if garden.layout.pieces[id]["kind"] == "beehive" and not garden.layout.pieces[id].get("inside", false):
				_stops[0] = garden.layout.place_of(id) + Vector3.UP * 1.1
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


func _process(delta: float) -> void:
	if not Settings.less_motion:
		_time += delta
	# Match shelter visitors on clients even when a gardener joins mid-day.
	var time := Session.clock.hour * DayClock.REAL_SECONDS_PER_DAY / (DayClock.DAY_END_HOUR - DayClock.DAY_START_HOUR) if Session.is_active() else _time
	if _frog.visible:
		_frog.rotation.y = -0.5 + 0.24 * sin(_time * 0.83)
		_frog.scale.y = 1.0 + 0.032 * sin(_time * 3.7)
	if _ladybug.visible:
		var turn := time * 0.93
		_ladybug.position = _log + Vector3(0.058 * cos(turn), -0.01, 0.135 * sin(turn))
		_ladybug.rotation.y = atan2(-0.058 * sin(turn), 0.135 * cos(turn))
	if _snail.visible:
		var angle := _time * 0.37
		_snail.position = _stone + Vector3(cos(angle), 0.0, sin(angle)) * 0.137
		_snail.rotation.y = PI - angle
		_snail.scale.z = 1.0 + 0.065 * sin(_time * 1.9)
		_snail.rotation.x = 0.035 * sin(_time * 1.9 + 0.6)
		return
	for i in _fliers.size():
		var bee := i % 2 == 0
		var body := _fliers[i]
		var t := time * (1.2 if bee else 0.78) + 2.2 * i
		# Slow down at each end of the path, hovering over a blossom.
		var arc := t + 0.41 * sin(2.0 * t)
		var flap := 0.0 if Settings.less_motion else sin(t * (16.0 if bee else 9.0))
		var lift := 0.14 * cos(arc * 2.0) + 0.046 * sin(t * 4.0)
		if not _stops.has(i):
			continue
		body.position = _stops[i] + Vector3(0.31 * sin(arc), lift, 0.12 * sin(2.0 * arc))
		body.rotation.y = atan2(-0.31 * cos(arc), -0.24 * cos(2.0 * arc))
		body.rotation.z = 0.15 * sin(arc)
		for j in 2:
			var wing := body.get_child(j) as Node3D
			wing.rotation.z = (-1.0 if j == 0 else 1.0) * (0.54 + 0.69 * flap)
