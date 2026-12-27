class_name Robin
extends Node3D
## A robin that keeps gardeners company through the cold months. It hops between perches and
## moves along when someone comes close. Where it sits depends on the date and time, so
## friends see it in the same place.

const FIRST_DAY := 72
const LAST_DAY := 12
const SHY_DISTANCE := 2.6
const MAX_FLIGHT_SECONDS := 2.2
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
var model := preload("res://src/world/songbird.gd").new()
var phase := 0.0
var _destination := Vector3.INF
var _from := Vector3.ZERO
var _flight := 1.0
var _launch_yaw := 0.0
var _duration := MAX_FLIGHT_SECONDS


func _ready() -> void:
	const Guide := preload("res://src/garden/field_guide.gd")
	add_child(model)
	model.build(BODY if species < 0 else Guide.BIRD_BODIES[species],
			HEAD if species < 0 else Guide.BIRD_HEADS[species],
			WING if species < 0 else Guide.BIRD_WINGS[species], phase)


static func is_about(day: int, hour: float, today: DayWeather) -> bool:
	var day_of_year := (day - 1) % GardenCalendar.DAYS_PER_YEAR + 1
	var is_cold_season := day_of_year >= FIRST_DAY or day_of_year <= LAST_DAY
	return is_cold_season and today.climate.has_frost() and hour > 6.5 and hour < 19.5 and today.kind != DayWeather.Kind.STORM


func visit(day: int, hour: float, today: DayWeather, gnomes: Array[Vector3], delta: float,
		house := Vector3.INF, house_turn := 0.0) -> void:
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
		fly_to(target)
	_move(delta)
	if _destination == house and _flight >= 1.0:
		rotation.y = lerp_angle(rotation.y, house_turn + PI - deg_to_rad(25.0), 1.0 - exp(-8.0 * delta))


func _is_crowded(perch: Vector3, gnomes: Array[Vector3]) -> bool:
	return gnomes.any(func(at: Vector3) -> bool: return at.distance_to(perch) < SHY_DISTANCE)


func fly_to(target: Vector3) -> void:
	_from = position
	_destination = target
	_launch_yaw = rotation.y
	_duration = clampf(_from.distance_to(target) / 8.5, 0.62, MAX_FLIGHT_SECONDS)
	_flight = 0.0


func _move(delta: float) -> void:
	var bank := 0.0
	if _flight < 1.0:
		_flight = minf(_flight + delta / _duration, 1.0)
		var toward := _destination - _from
		var turn := angle_difference(_launch_yaw, atan2(-toward.x, -toward.z))
		var facing := smoothstep(0.0, 0.26, _flight)
		rotation.y = _launch_yaw + turn * facing
		bank = clampf(turn, -0.48, 0.48) * (1.0 - facing)
		position = _from.lerp(_destination, smoothstep(0.0, 1.0, _flight))
		position.y += 4.0 * _flight * (1.0 - _flight) * minf(1.9, _duration * 1.35)
	model.pose(delta, _flight, bank)
