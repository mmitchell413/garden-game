class_name Robin
extends Node3D
## A robin that keeps gardeners company through the cold months. It hops between perches and
## moves along when someone comes close. Where it sits depends on the date and time, so
## friends see it in the same place.

const FIRST_DAY := 72
const LAST_DAY := 12
const SHY_DISTANCE := 2.6
const FLIGHT_SECONDS := 1.1
const VISITS_PER_HOUR := 1.5
## Approximate perches. Scenery matches each to a real picket.
const PERCHES: Array[Vector3] = [
	Vector3(-6.5, 1.0, -11.6), Vector3(7.0, 1.0, -11.6), Vector3(15.6, 1.0, -5.0), Vector3(-15.6, 1.0, -4.0),
	Vector3(-4.0, 1.0, -11.6), Vector3(4.6, 1.0, -11.6), Vector3(9.0, 1.0, -11.6), Vector3(-9.0, 1.0, -11.6),
]

const BODY := preload("res://assets/models/wildlife/robin.glb")
const HEAD := preload("res://assets/models/wildlife/robin_head.glb")
const WING := preload("res://assets/models/wildlife/robin_wing.glb")

var perches: Array[Vector3] = PERCHES:
	set(value):
		perches = value
		_destination = Vector3.INF
var species := -1
var _body := Node3D.new()
var _head := Node3D.new()
var _wings: Array[Node3D] = []
var _destination := Vector3.INF
var _from := Vector3.ZERO
var _flight := 1.0
var _time := 0.0


func _ready() -> void:
	const Guide := preload("res://src/garden/field_guide.gd")
	add_child(_body)
	GardenKit.part(_body, BODY if species < 0 else Guide.BIRD_BODIES[species], GardenKit.Finish.WILDLIFE, Color.WHITE)
	_head.position = Vector3(0.0, 0.457, -0.09)
	_body.add_child(_head)
	GardenKit.part(_head, HEAD if species < 0 else Guide.BIRD_HEADS[species], GardenKit.Finish.WILDLIFE, Color.WHITE)
	for side: float in [-1.0, 1.0]:
		var wing := GardenKit.part(_body, WING if species < 0 else Guide.BIRD_WINGS[species], GardenKit.Finish.WILDLIFE, Color.WHITE)
		wing.position = Vector3(0.149 * side, 0.321, 0.025)
		wing.scale.x = side
		_wings.append(wing)
	Paint.shelter(self)


static func is_about(day: int, hour: float, today: DayWeather) -> bool:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	var is_cold_season := day_of_year >= FIRST_DAY or day_of_year <= LAST_DAY
	return is_cold_season and today.climate.has_frost() and hour > 6.5 and hour < 19.5 and today.kind != DayWeather.Kind.STORM


func visit(day: int, hour: float, today: DayWeather, gnomes: Array[Vector3], delta: float, house := Vector3.INF) -> void:
	var visiting := house.is_finite() and hour > 6.5 and hour < 19.5
	visible = visiting or is_about(day, hour, today)
	if not visible:
		_destination = Vector3.INF
		return
	var target := house
	if not visiting or _is_crowded(house, gnomes):
		var wanted := absi(hash(Vector2i(day, floori(hour * VISITS_PER_HOUR)))) % perches.size()
		for i in perches.size():
			if not _is_crowded(perches[wanted], gnomes):
				break
			wanted = (wanted + 1) % perches.size()
		target = perches[wanted]
	if not _destination.is_finite():
		position = target
		_destination = target
		_flight = 1.0
	elif target != _destination and _flight >= 1.0:
		_from = position
		_destination = target
		_flight = 0.0
	_move(delta)
	if _destination == house and _flight >= 1.0:
		rotation.y = lerp_angle(rotation.y, PI - deg_to_rad(25.0), 1.0 - exp(-8.0 * delta))


func _is_crowded(perch: Vector3, gnomes: Array[Vector3]) -> bool:
	return gnomes.any(func(at: Vector3) -> bool: return at.distance_to(perch) < SHY_DISTANCE)


func perch(delta: float) -> void:
	animate_flight(delta, 0.0)


func _move(delta: float) -> void:
	var is_flying := _flight < 1.0
	if is_flying:
		_flight = minf(_flight + delta / FLIGHT_SECONDS, 1.0)
		var share := smoothstep(0.0, 1.0, _flight)
		position = _from.lerp(_destination, share) + Vector3.UP * sin(PI * share) * 1.6
		var toward := _destination - _from
		rotation.y = atan2(-toward.x, -toward.z)
	animate_flight(delta, sin(PI * _flight))


## A wild songbird can follow the shared clock while using the same wing and head motion.
func animate_flight(delta: float, lift: float) -> void:
	if not Settings.less_motion:
		_time += delta
	var beat := fmod(_time, 5.0)
	var hop := absf(sin(beat * TAU * 1.6)) if beat < 0.62 and lift < 0.01 else 0.0
	var motion := 0.0 if Settings.less_motion else 1.0
	for i in _wings.size():
		var side := -1.0 if i == 0 else 1.0
		var spread := (1.19 + sin(_time * 32.0) * 0.68 * motion) * smoothstep(0.0, 0.33, lift)
		_wings[i].rotation.z = side * spread
		_wings[i].rotation.y = side * lift * 0.83
	_body.position.y = hop * 0.069 * motion
	_body.rotation.x = 0.41 * lift + 0.035 * sin(_time * 3.0) * motion
	var glance := roundf(sin(_time * 0.9) * 1.4) * 0.6
	_head.rotation.y = lerp_angle(_head.rotation.y, glance * (1.0 - lift) * motion, 1.0 - exp(-13.0 * delta))
	_head.rotation.x = -0.28 * (hop + lift) * motion
